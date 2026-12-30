import 'package:flutter/material.dart';

import 'common.dart';
import 'main.dart' show kBg, kBorder, kCard, kGreen;

const roleLabels = {'customer': 'عميل', 'worker': 'حرفي', 'admin': 'إدارة'};
const reqLabels = {
  'pending': 'معلّق',
  'accepted': 'مقبول',
  'rejected': 'مرفوض',
};

Future<bool> askYes(BuildContext context, String title, String body) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(body),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء')),
        FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('تأكيد')),
      ],
    ),
  );
  return r == true;
}

Widget chipRow(
    Map<String, String> labels, String current, ValueChanged<String> onPick) {
  return Wrap(
    spacing: 8,
    children: [
      for (final e in labels.entries)
        ChoiceChip(
          label: Text(e.value),
          selected: current == e.key,
          showCheckmark: false,
          selectedColor: kGreen,
          labelStyle: TextStyle(
              color: current == e.key ? kBg : Colors.white,
              fontWeight: FontWeight.bold),
          onSelected: (_) => onPick(e.key),
        ),
    ],
  );
}

BoxDecoration cardBox() => BoxDecoration(
    color: kCard,
    border: Border.all(color: kBorder),
    borderRadius: BorderRadius.circular(18));

class UsersTab extends StatefulWidget {
  const UsersTab({super.key});

  @override
  State<UsersTab> createState() => _UsersTabState();
}

class _UsersTabState extends State<UsersTab> {
  bool loading = true;
  List<Map<String, dynamic>> all = [];
  String role = '';
  String q = '';

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    setState(() => loading = true);
    try {
      final r = await sb.rpc('admin_users');
      all = List<Map<String, dynamic>>.from(r as List);
    } catch (e) {
      all = [];
      if (mounted) msg(context, 'تعذر التحميل: $e');
    }
    if (mounted) setState(() => loading = false);
  }

  List<Map<String, dynamic>> get shown => all.where((u) {
        if (role.isNotEmpty && u['urole'] != role) return false;
        final s = q.trim();
        if (s.isNotEmpty) {
          final hay = '${u['uname']} ${u['uemail']} ${u['uphone']}';
          if (!hay.contains(s)) return false;
        }
        return true;
      }).toList();

  Future<void> wipeFiles(String uid) async {
    for (final b in ['avatars', 'id-docs', 'receipts']) {
      try {
        final files = await sb.storage.from(b).list(path: uid);
        if (files.isNotEmpty) {
          await sb.storage
              .from(b)
              .remove([for (final f in files) '$uid/${f.name}']);
        }
      } catch (_) {}
    }
  }

  Future<void> remove(Map<String, dynamic> u) async {
    final name = '${u['uname'] ?? ''}';
    final ok = await askYes(context, 'حذف الحساب نهائياً؟',
        'سيُحذف حساب $name وكل بياناته وصوره وطلباته. لا يمكن التراجع.');
    if (!ok) return;
    final uid = u['uid'].toString();
    await wipeFiles(uid);
    try {
      await sb.rpc('admin_delete_user', params: {'target': uid});
      if (mounted) msg(context, 'تم حذف الحساب');
      await load();
    } catch (e) {
      if (mounted) msg(context, 'تعذر الحذف: $e');
    }
  }

  Widget tile(Map<String, dynamic> u) {
    final r = '${u['urole']}';
    final email = '${u['uemail'] ?? ''}';
    final phone = '${u['uphone'] ?? ''}';
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: cardBox(),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${u['uname'] ?? ''}',
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold)),
                Text(roleLabels[r] ?? r,
                    style: const TextStyle(
                        color: kGreen, fontWeight: FontWeight.bold)),
                if (email.isNotEmpty)
                  Text(email,
                      textDirection: TextDirection.ltr,
                      style: const TextStyle(color: Colors.white60)),
                if (phone.isNotEmpty)
                  Text(phone,
                      textDirection: TextDirection.ltr,
                      style: const TextStyle(color: Colors.white60)),
              ],
            ),
          ),
          if (r != 'admin')
            IconButton(
              onPressed: () => remove(u),
              icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final list = shown;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
          child: TextField(
            onChanged: (v) => setState(() => q = v),
            decoration: InputDecoration(
              hintText: 'ابحث بالاسم أو البريد أو الهاتف',
              prefixIcon: const Icon(Icons.search),
              isDense: true,
              filled: true,
              fillColor: kCard,
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(22),
                  borderSide: BorderSide.none),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
          child: Row(
            children: [
              Expanded(
                child: chipRow(
                  {
                    '': 'الكل',
                    'customer': 'عملاء',
                    'worker': 'حرفيون',
                    'admin': 'إدارة',
                  },
                  role,
                  (v) => setState(() => role = v),
                ),
              ),
              IconButton(onPressed: load, icon: const Icon(Icons.refresh)),
            ],
          ),
        ),
        Expanded(
          child: loading
              ? const Center(child: CircularProgressIndicator())
              : list.isEmpty
                  ? const Center(child: Text('لا توجد حسابات'))
                  : ListView(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      children: [for (final u in list) tile(u)],
                    ),
        ),
      ],
    );
  }
}

class RequestsTab extends StatefulWidget {
  const RequestsTab({super.key});

  @override
  State<RequestsTab> createState() => _RequestsTabState();
}

class _RequestsTabState extends State<RequestsTab> {
  bool loading = true;
  List<Map<String, dynamic>> all = [];
  String status = '';

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    setState(() => loading = true);
    try {
      final r = await sb.rpc('admin_requests');
      all = List<Map<String, dynamic>>.from(r as List);
    } catch (e) {
      all = [];
      if (mounted) msg(context, 'تعذر التحميل: $e');
    }
    if (mounted) setState(() => loading = false);
  }

  Future<void> cancel(Map<String, dynamic> r) async {
    final ok = await askYes(context, 'إلغاء الطلب؟',
        'سيُحذف طلب ${r['customer_name']} إلى ${r['worker_name']}.');
    if (!ok) return;
    try {
      await sb.rpc('admin_delete_request', params: {'rid': r['req_id']});
      if (mounted) msg(context, 'تم إلغاء الطلب');
      await load();
    } catch (e) {
      if (mounted) msg(context, 'تعذر الإلغاء: $e');
    }
  }

  Widget tile(Map<String, dynamic> r) {
    final st = '${r['req_status']}';
    final note = '${r['req_note'] ?? ''}';
    final date = '${r['req_created'] ?? ''}';
    final color = st == 'accepted'
        ? const Color(0xFF12A36B)
        : (st == 'pending' ? const Color(0xFFE08A00) : Colors.redAccent);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: cardBox(),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${r['customer_name'] ?? ''}  ←  ${r['worker_name'] ?? ''}',
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.bold)),
                Text(reqLabels[st] ?? st,
                    style:
                        TextStyle(color: color, fontWeight: FontWeight.bold)),
                if (note.isNotEmpty)
                  Text(note, style: const TextStyle(color: Colors.white70)),
                if (date.length >= 10)
                  Text(date.substring(0, 10),
                      style:
                          const TextStyle(color: Colors.white54, fontSize: 12)),
              ],
            ),
          ),
          IconButton(
            onPressed: () => cancel(r),
            icon: const Icon(Icons.cancel_outlined, color: Colors.redAccent),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final list =
        all.where((r) => status.isEmpty || r['req_status'] == status).toList();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
          child: Row(
            children: [
              Expanded(
                child: chipRow(
                  {
                    '': 'الكل',
                    'pending': 'معلّقة',
                    'accepted': 'مقبولة',
                    'rejected': 'مرفوضة',
                  },
                  status,
                  (v) => setState(() => status = v),
                ),
              ),
              IconButton(onPressed: load, icon: const Icon(Icons.refresh)),
            ],
          ),
        ),
        Expanded(
          child: loading
              ? const Center(child: CircularProgressIndicator())
              : list.isEmpty
                  ? const Center(child: Text('لا توجد طلبات'))
                  : ListView(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      children: [for (final r in list) tile(r)],
                    ),
        ),
      ],
    );
  }
}
