import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import 'common.dart';
import 'main.dart' show kBg, kBorder, kCard, kGreen;

class RequestPage extends StatefulWidget {
  final String workerId;
  final String name;
  final String job;
  final String place;
  const RequestPage({
    super.key,
    required this.workerId,
    required this.name,
    required this.job,
    required this.place,
  });

  @override
  State<RequestPage> createState() => _RequestPageState();
}

class _RequestPageState extends State<RequestPage>
    with WidgetsBindingObserver {
  final noteC = TextEditingController();
  bool loading = true;
  bool busy = false;
  String? lastId;
  String? lastStatus;
  String? phone;
  String? whatsapp;
  RealtimeChannel? channel;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    load();
    channel = sb
        .channel('cust-req-${DateTime.now().microsecondsSinceEpoch}')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'requests',
          callback: (_) => load(silent: true),
        )
        .subscribe();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (channel != null) sb.removeChannel(channel!);
    noteC.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) load(silent: true);
  }

  Future<void> load({bool silent = false}) async {
    if (!silent && mounted) setState(() => loading = true);
    try {
      final uid = sb.auth.currentUser!.id;
      final r = await sb
          .from('requests')
          .select('id, status, hide_customer')
          .eq('customer_id', uid)
          .eq('worker_id', widget.workerId)
          .order('created_at', ascending: false)
          .limit(1);
      final list = r as List;
      String? id;
      String? status;
      String? ph;
      String? wa;
      if (list.isNotEmpty && list.first['hide_customer'] != true) {
        id = list.first['id'].toString();
        status = list.first['status'] as String?;
      }
      if (status == 'accepted') {
        final c = await sb.rpc('contact_of', params: {'w': widget.workerId});
        final cl = c as List;
        if (cl.isNotEmpty) {
          ph = cl.first['phone']?.toString();
          wa = cl.first['whatsapp']?.toString();
        }
      }
      lastId = id;
      lastStatus = status;
      phone = ph;
      whatsapp = wa;
    } catch (e) {
      if (!silent && mounted) msg(context, 'تعذر التحميل: $e');
    }
    if (mounted) setState(() => loading = false);
  }

  Future<void> send() async {
    setState(() => busy = true);
    try {
      await sb.from('requests').insert({
        'customer_id': sb.auth.currentUser!.id,
        'worker_id': widget.workerId,
        'note': noteC.text.trim(),
        'status': 'pending',
      });
      if (mounted) msg(context, 'تم إرسال طلبك، ننتظر رد الحرفي');
      noteC.clear();
      await load(silent: true);
    } catch (_) {
      if (mounted) {
        msg(context,
            'تعذر إرسال الطلب. ربما عندك 10 طلبات معلّقة، أو عندك طلب معلّق لهذا الحرفي');
      }
    }
    if (mounted) setState(() => busy = false);
  }

  Future<void> remove() async {
    try {
      await sb.rpc('hide_request', params: {'rid': lastId});
      await load(silent: true);
    } catch (_) {
      if (mounted) msg(context, 'تعذر المسح، حاول مرة أخرى');
    }
  }

  Future<void> callOrWa(String url) async {
    try {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (_) {
      if (mounted) msg(context, 'تعذر فتح التطبيق');
    }
  }

  // يحوّل الرقم إلى الصيغة الدولية للسودان: 249XXXXXXXXX
  String intlPhone(String raw) {
    const ar = '٠١٢٣٤٥٦٧٨٩';
    var d = raw
        .replaceAllMapped(RegExp('[٠-٩]'), (m) => '${ar.indexOf(m[0]!)}')
        .replaceAll(RegExp(r'[^0-9]'), '');
    if (d.startsWith('00')) d = d.substring(2);
    if (d.startsWith('249')) d = d.substring(3);
    if (d.startsWith('0')) d = d.substring(1);
    return '249$d';
  }

  @override
  Widget build(BuildContext context) {
    final pending = lastStatus == 'pending';
    final accepted = lastStatus == 'accepted';
    final rejected = lastStatus == 'rejected';
    return Scaffold(
      appBar: AppBar(title: Text(widget.name), backgroundColor: kBg),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(widget.job,
                    style: const TextStyle(
                        color: kGreen,
                        fontSize: 18,
                        fontWeight: FontWeight.bold)),
                Text(widget.place,
                    style: const TextStyle(color: Colors.white60)),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                      color: kCard,
                      border: Border.all(color: kBorder),
                      borderRadius: BorderRadius.circular(20)),
                  child: accepted
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('تم قبول طلبك. تواصل مع الحرفي:',
                                style: TextStyle(fontWeight: FontWeight.bold)),
                            const SizedBox(height: 10),
                            if (phone != null && phone!.isNotEmpty)
                              FilledButton.icon(
                                onPressed: () => callOrWa(
                                    'tel:+${intlPhone(phone!)}'),
                                icon: const Icon(Icons.phone_outlined),
                                label: Text('اتصال ${phone!}'),
                              ),
                            const SizedBox(height: 8),
                            if (whatsapp != null && whatsapp!.isNotEmpty)
                              OutlinedButton.icon(
                                onPressed: () => callOrWa(
                                    'https://wa.me/${intlPhone(whatsapp!)}'),
                                icon: const Icon(Icons.chat_outlined),
                                label: const Text('واتساب'),
                              ),
                          ],
                        )
                      : pending
                          ? const Text(
                              'طلبك بانتظار رد الحرفي. ستظهر أرقامه هنا بعد القبول.')
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (rejected)
                                  const Padding(
                                    padding: EdgeInsets.only(bottom: 10),
                                    child: Text('تم رفض طلبك السابق.',
                                        style: TextStyle(
                                            color: Colors.redAccent)),
                                  ),
                                const Text('اكتب وصفاً مختصراً لما تحتاجه:',
                                    style: TextStyle(
                                        fontWeight: FontWeight.bold)),
                                const SizedBox(height: 10),
                                tf(noteC, 'مثال: تسريب في الحمام، الأحد صباحاً'),
                                FilledButton(
                                  onPressed: busy ? null : send,
                                  style: FilledButton.styleFrom(
                                    backgroundColor: kGreen,
                                    foregroundColor: kBg,
                                    minimumSize: const Size.fromHeight(50),
                                  ),
                                  child: Text(busy
                                      ? 'جاري الإرسال...'
                                      : 'اطلب الخدمة'),
                                ),
                              ],
                            ),
                ),
                if (accepted || rejected)
                  TextButton.icon(
                    onPressed: remove,
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('مسح الطلب المنتهي'),
                    style: TextButton.styleFrom(
                        foregroundColor: Colors.redAccent),
                  ),
                const SizedBox(height: 16),
                const Text(
                  'أرقام الحرفي لا تظهر إلا بعد أن يقبل طلبك.',
                  style: TextStyle(color: Colors.white54, fontSize: 12),
                ),
              ],
            ),
    );
  }
}
