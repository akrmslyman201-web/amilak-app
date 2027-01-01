import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'common.dart';
import 'help_pages.dart';
import 'main.dart' show kBorder, kCard, kGreen;
import 'personal_data.dart';
import 'pw_field.dart';
import 'settings.dart';

class SettingsTab extends StatefulWidget {
  final String name;
  const SettingsTab({super.key, required this.name});

  @override
  State<SettingsTab> createState() => _SettingsTabState();
}

class _SettingsTabState extends State<SettingsTab> {
  String photo = '';

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final uid = sb.auth.currentUser?.id;
    if (uid == null) return;
    var ph = '';
    try {
      final w = await sb
          .from('workers')
          .select('photo_url')
          .eq('id', uid)
          .maybeSingle();
      ph = (w?['photo_url'] ?? '').toString();
    } catch (_) {}
    if (ph.isEmpty) {
      try {
        final p = await sb
            .from('profiles')
            .select('photo_url')
            .eq('id', uid)
            .maybeSingle();
        ph = (p?['photo_url'] ?? '').toString();
      } catch (_) {}
    }
    if (mounted) setState(() => photo = ph);
  }

  Future<void> open(Widget page) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    load();
  }

  Future<void> enableNotifications() async {
    try {
      final fm = FirebaseMessaging.instance;
      final s = await fm.requestPermission();
      if (s.authorizationStatus != AuthorizationStatus.authorized) {
        if (mounted) {
          msg(context,
              'الإشعارات مقفولة. فعّلها من إعدادات الجوال ← التطبيقات ← عاملك علينا ← الإشعارات');
        }
        return;
      }
      final token = await fm.getToken();
      if (token == null) throw Exception('no token');
      await sb.rpc('save_token', params: {'t': token});
      if (mounted) msg(context, 'الإشعارات مفعّلة');
    } catch (_) {
      if (mounted) msg(context, 'تعذر تفعيل الإشعارات، تحقق من الإنترنت');
    }
  }

  Future<void> changePassword() async {
    final a = TextEditingController();
    final b = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تغيير كلمة المرور'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              PasswordField(controller: a, label: 'كلمة المرور الجديدة'),
              PasswordField(controller: b, label: 'أعد كتابتها'),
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
    if (a.text.length < 6) {
      msg(context, 'كلمة المرور لا تقل عن 6 أحرف');
      return;
    }
    if (a.text != b.text) {
      msg(context, 'كلمتا المرور غير متطابقتين');
      return;
    }
    try {
      await sb.auth.updateUser(UserAttributes(password: a.text));
      if (mounted) msg(context, 'تم تغيير كلمة المرور');
    } on AuthException catch (e) {
      if (mounted) msg(context, 'تعذر التغيير: ${e.message}');
    } catch (_) {
      if (mounted) msg(context, 'تعذر الاتصال، تحقق من الإنترنت');
    }
  }

  Future<void> logout() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تسجيل الخروج؟'),
        content: const Text('ستحتاج لتسجيل الدخول مرة أخرى لاستخدام حسابك.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('خروج')),
        ],
      ),
    );
    if (ok != true) return;
    await sb.auth.signOut();
    if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
  }

  Widget row(IconData icon, String title, String sub, VoidCallback? onTap,
      {Color? color}) {
    return ListTile(
      leading: Icon(icon, color: color ?? kGreen),
      title: Text(title,
          style: TextStyle(fontWeight: FontWeight.bold, color: color)),
      subtitle: sub.isEmpty
          ? null
          : Text(sub, style: const TextStyle(color: Colors.white60)),
      trailing: onTap == null ? null : const Icon(Icons.chevron_left),
      enabled: onTap != null,
      onTap: onTap,
    );
  }

  Widget group(String title, List<Widget> rows) {
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Container(
        decoration: BoxDecoration(
            color: kCard,
            border: Border.all(color: kBorder),
            borderRadius: BorderRadius.circular(20)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (title.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 2),
                child: Text(title,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            for (var i = 0; i < rows.length; i++) ...[
              if (i > 0) const Divider(height: 1, color: kBorder),
              rows[i],
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final email = sb.auth.currentUser?.email ?? '';
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const SizedBox(height: 8),
        const Text('الإعدادات',
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
        const SizedBox(height: 12),
        InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => open(PersonalDataPage(name: widget.name)),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
                color: kCard,
                border: Border.all(color: kGreen),
                borderRadius: BorderRadius.circular(20)),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: Colors.white,
                  backgroundImage: photo.isEmpty ? null : NetworkImage(photo),
                  child: photo.isEmpty
                      ? const Icon(Icons.person, color: Colors.black26)
                      : null,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(widget.name,
                          style: const TextStyle(
                              fontSize: 17, fontWeight: FontWeight.bold)),
                      Text(email,
                          textDirection: TextDirection.ltr,
                          style: const TextStyle(color: Colors.white60)),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_left),
              ],
            ),
          ),
        ),
        group('الحساب', [
          row(Icons.person_outline, 'البيانات الشخصية', 'الاسم، الهاتف، الصورة',
              () => open(PersonalDataPage(name: widget.name))),
          row(Icons.lock_outline, 'الأمان وكلمة المرور', 'تغيير كلمة المرور',
              changePassword),
        ]),
        group('الخصوصية', [
          row(Icons.location_on_outlined, 'خصوصية الموقع', 'التحكم في موقعك',
              () => open(const LocationPrivacyPage())),
          row(Icons.phone_outlined, 'خصوصية رقم الهاتف', 'متى يظهر رقمك',
              () => open(const PhonePrivacyPage())),
          row(Icons.shield_outlined, 'سياسة الخصوصية', 'كيف نحمي بياناتك',
              () => open(const PrivacyPolicyPage())),
        ]),
        group('التفضيلات', [
          row(Icons.notifications_none, 'الإشعارات', 'اضغط لتفعيل الإشعارات',
              enableNotifications),
          row(Icons.visibility_outlined, 'راحة العين والمظهر',
              'تعتيم، فلتر دافئ، حجم الخط', () => open(const EyeComfortPage())),
          row(Icons.translate, 'اللغة', 'العربية (الإنجليزية قريباً)', null),
        ]),
        group('المساعدة والدعم', [
          row(Icons.help_outline, 'مركز المساعدة',
              'أسئلة شائعة وطريقة الاستخدام',
              () => open(const HelpCenterPage())),
          row(Icons.support_agent, 'تواصل معنا', '',
              () => open(const ContactPage())),
          row(Icons.info_outline, 'حول التطبيق', 'الإصدار $appVersion',
              () => open(const AboutPage())),
        ]),
        group('', [
          row(Icons.logout, 'تسجيل الخروج', '', logout,
              color: Colors.redAccent),
        ]),
        const SizedBox(height: 20),
      ],
    );
  }
}
