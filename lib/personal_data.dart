import 'package:flutter/material.dart';

import 'common.dart';
import 'main.dart' show kBg, kBorder, kCard, kGreen;

String _digits(String s) {
  const ar = '٠١٢٣٤٥٦٧٨٩';
  var o = s.trim();
  for (var i = 0; i < ar.length; i++) {
    o = o.replaceAll(ar[i], '$i');
  }
  return o;
}

class PersonalDataPage extends StatefulWidget {
  final String name;
  const PersonalDataPage({super.key, required this.name});

  @override
  State<PersonalDataPage> createState() => _PersonalDataPageState();
}

class _PersonalDataPageState extends State<PersonalDataPage> {
  bool loading = true;
  bool busy = false;
  bool isWorker = false;
  String photo = '';
  String phone = '';
  String whatsapp = '';

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final uid = sb.auth.currentUser?.id;
    if (uid == null) return;
    try {
      final w = await sb
          .from('workers')
          .select('photo_url')
          .eq('id', uid)
          .maybeSingle();
      isWorker = w != null;
      photo = (w?['photo_url'] ?? '').toString();
    } catch (_) {}
    if (photo.isEmpty) {
      try {
        final p = await sb
            .from('profiles')
            .select('photo_url')
            .eq('id', uid)
            .maybeSingle();
        photo = (p?['photo_url'] ?? '').toString();
      } catch (_) {}
    }
    try {
      final c = await sb.rpc('my_contact');
      final l = c as List;
      if (l.isNotEmpty) {
        phone = (l.first['phone'] ?? '').toString();
        whatsapp = (l.first['whatsapp'] ?? '').toString();
      }
    } catch (_) {}
    if (mounted) setState(() => loading = false);
  }

  Future<void> changePhoto() async {
    final f = await pickPhoto(context);
    if (f == null) return;
    setState(() => busy = true);
    try {
      final uid = sb.auth.currentUser!.id;
      final path = await upload('avatars', uid,
          'avatar_${DateTime.now().millisecondsSinceEpoch}', f);
      final url = sb.storage.from('avatars').getPublicUrl(path);
      await sb.from('profiles').update({'photo_url': url}).eq('id', uid);
      if (isWorker) {
        await sb.from('workers').update({'photo_url': url}).eq('id', uid);
      }
      try {
        final files = await sb.storage.from('avatars').list(path: uid);
        final old = [
          for (final x in files)
            if ('$uid/${x.name}' != path) '$uid/${x.name}'
        ];
        if (old.isNotEmpty) await sb.storage.from('avatars').remove(old);
      } catch (_) {}
      photo = url;
      if (mounted) msg(context, 'تم تغيير الصورة');
    } catch (e) {
      if (mounted) msg(context, 'تعذر تغيير الصورة: $e');
    }
    if (mounted) setState(() => busy = false);
  }

  Future<void> editContact() async {
    final pc = TextEditingController(text: phone);
    final wc = TextEditingController(text: whatsapp);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تغيير رقم الهاتف'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              tf(pc, 'رقم الهاتف',
                  icon: Icons.phone_outlined,
                  ltr: true,
                  type: TextInputType.phone,
                  hint: 'مع كود الدولة'),
              if (isWorker)
                tf(wc, 'رقم الواتساب',
                    icon: Icons.chat_outlined,
                    ltr: true,
                    type: TextInputType.phone,
                    hint: 'مع كود الدولة'),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('حفظ')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final re = RegExp(r'^\+?[0-9]{9,15}$');
    final p = _digits(pc.text).replaceAll(' ', '');
    final w = _digits(wc.text).replaceAll(' ', '');
    if (!re.hasMatch(p) || (isWorker && !re.hasMatch(w))) {
      msg(context, 'رقم غير صحيح، اكتبه بالأرقام ومع كود الدولة');
      return;
    }
    try {
      await sb.rpc('update_my_contact',
          params: {'p_phone': p, 'p_whatsapp': isWorker ? w : ''});
      phone = p;
      if (isWorker) whatsapp = w;
      if (mounted) {
        setState(() {});
        msg(context, 'تم حفظ الرقم');
      }
    } catch (e) {
      if (mounted) msg(context, 'تعذر الحفظ: $e');
    }
  }

  Widget tile(IconData icon, String label, String value,
      {VoidCallback? onEdit, String? note}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          color: kCard,
          border: Border.all(color: kBorder),
          borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: [
          Icon(icon, color: kGreen),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style:
                        const TextStyle(color: Colors.white60, fontSize: 12)),
                Text(value.isEmpty ? '—' : value,
                    textDirection:
                        icon == Icons.person_outline ? null : TextDirection.ltr,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold)),
                if (note != null)
                  Text(note,
                      style:
                          const TextStyle(color: Colors.white54, fontSize: 11)),
              ],
            ),
          ),
          if (onEdit != null)
            IconButton(
                onPressed: onEdit, icon: const Icon(Icons.edit_outlined)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('البيانات الشخصية'), backgroundColor: kBg),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Center(
                  child: GestureDetector(
                    onTap: busy ? null : changePhoto,
                    child: Stack(
                      children: [
                        CircleAvatar(
                          radius: 56,
                          backgroundColor: Colors.white,
                          backgroundImage:
                              photo.isEmpty ? null : NetworkImage(photo),
                          child: photo.isEmpty
                              ? const Icon(Icons.person,
                                  size: 56, color: Colors.black26)
                              : null,
                        ),
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: CircleAvatar(
                            radius: 18,
                            backgroundColor: kGreen,
                            child: Icon(
                                busy ? Icons.hourglass_top : Icons.camera_alt,
                                size: 18,
                                color: kBg),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                const Center(
                    child: Text('اضغط على الصورة لتغييرها',
                        style: TextStyle(color: Colors.white54))),
                const SizedBox(height: 20),
                tile(Icons.person_outline, 'الاسم', widget.name,
                    note: 'لتغيير الاسم تواصل معنا (مرتبط بمستند التوثيق)'),
                tile(Icons.phone_outlined, 'رقم الهاتف', phone,
                    onEdit: editContact),
                if (isWorker)
                  tile(Icons.chat_outlined, 'رقم الواتساب', whatsapp,
                      onEdit: editContact),
              ],
            ),
    );
  }
}

class LocationPrivacyPage extends StatefulWidget {
  const LocationPrivacyPage({super.key});

  @override
  State<LocationPrivacyPage> createState() => _LocationPrivacyPageState();
}

class _LocationPrivacyPageState extends State<LocationPrivacyPage> {
  bool loading = true;
  bool isWorker = false;
  bool hasLoc = false;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final w = await sb
          .from('workers')
          .select('lat, lng')
          .eq('id', sb.auth.currentUser!.id)
          .maybeSingle();
      isWorker = w != null;
      hasLoc = w != null && w['lat'] != null && w['lng'] != null;
    } catch (_) {}
    if (mounted) setState(() => loading = false);
  }

  Future<void> hide() async {
    try {
      await sb
          .from('workers')
          .update({'lat': null, 'lng': null}).eq('id', sb.auth.currentUser!.id);
      hasLoc = false;
      if (mounted) {
        setState(() {});
        msg(context, 'تم إخفاء موقعك من الخريطة');
      }
    } catch (_) {
      if (mounted) msg(context, 'تعذر التنفيذ، حاول مرة أخرى');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('خصوصية الموقع'), backgroundColor: kBg),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const Text(
                  'موقعك الحالي (كعميل) لا يُحفظ في أي مكان، ويُستعمل على جوالك فقط لحساب المسافة وترتيب «الأقرب إليّ».',
                  style: TextStyle(height: 1.7, color: Colors.white70),
                ),
                if (isWorker) ...[
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                        color: kCard,
                        border: Border.all(color: kBorder),
                        borderRadius: BorderRadius.circular(16)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          hasLoc
                              ? 'موقع عملك ظاهر على الخريطة بدقة تقريبية (حوالي كيلومتر).'
                              : 'موقع عملك غير محدد، فلا تظهر على الخريطة.',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        if (hasLoc) ...[
                          const SizedBox(height: 10),
                          OutlinedButton(
                            onPressed: hide,
                            child: const Text('إخفاء موقعي من الخريطة'),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'لتحديده أو تحديثه افتح تبويب «موقعي».',
                    style: TextStyle(color: Colors.white54),
                  ),
                ],
              ],
            ),
    );
  }
}
