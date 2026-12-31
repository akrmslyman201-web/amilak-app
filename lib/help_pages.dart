import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'main.dart' show kBg, kBorder, kCard, kGreen;

// بيانات الدعم: اكتب رقم الواتساب بالأرقام الإنجليزية مع كود الدولة، أو البريد. اتركها فارغة لإخفاء الزر.
const supportWhatsapp = '';
const supportEmail = '';
const appVersion = '1.0.0';

Widget _page(String title, List<Widget> children) => Scaffold(
      appBar: AppBar(title: Text(title), backgroundColor: kBg),
      body: ListView(padding: const EdgeInsets.all(20), children: children),
    );

Widget _title(String t) => Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 6),
      child: Text(t,
          style: const TextStyle(
              fontSize: 17, fontWeight: FontWeight.bold, color: kGreen)),
    );

Widget _text(String t) =>
    Text(t, style: const TextStyle(height: 1.7, color: Colors.white70));

const _faq = <List<String>>[
  [
    'ما هو تطبيق عاملك علينا؟',
    'منصة تربط العملاء بالحرفيين والعمال الموثّقين في السودان: سباكة وكهرباء ونجارة وبناء وغيرها. والتطبيق مجاني.'
  ],
  [
    'كيف أطلب خدمة؟',
    'من تبويب «تصفح» ابحث بالمهنة أو الولاية والمدينة، أو اضغط «الأقرب إليّ» أو «الخريطة». ثم اضغط «اطلب الخدمة» عند الحرفي واكتب وصفاً مختصراً لما تحتاجه وأرسل الطلب.'
  ],
  [
    'لماذا لا أرى رقم الحرفي؟',
    'حمايةً للطرفين، لا يظهر رقم الحرفي وواتسابه إلا بعد أن يقبل طلبك. عندها تظهر أزرار الاتصال والواتساب في صفحة الطلب، ويظهر رقمك للحرفي.'
  ],
  [
    'كم طلباً أستطيع إرساله؟',
    'حتى 3 طلبات معلّقة في نفس الوقت، وطلب واحد معلّق لكل حرفي إلى أن يرد عليه.'
  ],
  [
    'كيف أصبح حرفياً؟',
    'من تبويب «كن حرفياً» إن كان لديك حساب عميل، أو بإنشاء حساب حرفي جديد. تضيف مهنتك وولايتك ومدينتك وصورتك الشخصية ومستنداً واحداً للتوثيق (جواز سفر أو الرقم الوطني أو بطاقة شخصية). تراجع الإدارة المستند، وبعد قبوله يظهر حسابك للعملاء.'
  ],
  [
    'لماذا لا يظهر حسابي للعملاء؟',
    'غالباً لأن مستندك قيد المراجعة أو مرفوض، وتجد حالته في شاشة «حسابي». ولكي تظهر على الخريطة وتترتب بالأقرب، حدد موقع عملك من تبويب «موقعي».'
  ],
  [
    'كيف تعمل الخريطة و«الأقرب إليّ»؟',
    'تحتاج السماح بالوصول للموقع. موقعك أنت لا يُحفظ، ويُستعمل على جوالك فقط لحساب المسافة. أما الحرفي فيحفظ موقع عمله مرة واحدة بدقة تقريبية (حوالي كيلومتر).'
  ],
  [
    'ماذا يعني متاح ومشغول؟',
    'هي حالة يختارها الحرفي بنفسه. وليست تتبعاً لموقعه المباشر.'
  ],
  [
    'نسيت كلمة المرور',
    'من شاشة الدخول اضغط «نسيت كلمة المرور؟» واكتب بريدك الإلكتروني، فيصلك رمز لتغييرها. وإن لم يصلك الرمز فتواصل معنا.'
  ],
  [
    'كيف أغيّر رقم هاتفي أو صورتي؟',
    'من الإعدادات ← البيانات الشخصية.'
  ],
  [
    'كيف أحذف حسابي؟',
    'الحذف من داخل التطبيق قيد الإضافة. وحالياً تواصل معنا وسنحذف حسابك مع كل بياناتك وصورك.'
  ],
  [
    'هل بياناتي آمنة؟',
    'صورة مستند التوثيق خاصة ولا يراها غير الإدارة، وأرقام الهواتف لا تظهر إلا بعد قبول الطلب. اقرأ سياسة الخصوصية للتفاصيل.'
  ],
];

class HelpCenterPage extends StatelessWidget {
  const HelpCenterPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('مركز المساعدة'), backgroundColor: kBg),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          for (final q in _faq)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                  color: kCard,
                  border: Border.all(color: kBorder),
                  borderRadius: BorderRadius.circular(16)),
              child: Theme(
                data:
                    Theme.of(context).copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  title: Text(q[0],
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                  expandedCrossAxisAlignment: CrossAxisAlignment.start,
                  children: [_text(q[1])],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class ContactPage extends StatelessWidget {
  const ContactPage({super.key});

  Future<void> _open(String url) async {
    try {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final has = supportWhatsapp.isNotEmpty || supportEmail.isNotEmpty;
    return _page('تواصل معنا', [
      _text('عندك سؤال أو مشكلة أو اقتراح؟ نسعد بسماعك.'),
      const SizedBox(height: 20),
      if (supportWhatsapp.isNotEmpty)
        FilledButton.icon(
          onPressed: () => _open('https://wa.me/$supportWhatsapp'),
          icon: const Icon(Icons.chat_outlined),
          label: const Text('تواصل عبر واتساب'),
        ),
      if (supportEmail.isNotEmpty) ...[
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: () => _open('mailto:$supportEmail'),
          icon: const Icon(Icons.email_outlined),
          label: const Text('راسلنا بالبريد'),
        ),
      ],
      if (!has) _text('وسائل التواصل ستُضاف قريباً.'),
    ]);
  }
}

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    return _page('حول التطبيق', [
      const SizedBox(height: 20),
      Center(
        child: Container(
          width: 84,
          height: 84,
          decoration: BoxDecoration(
              color: kGreen, borderRadius: BorderRadius.circular(24)),
          child: const Icon(Icons.build, color: kBg, size: 42),
        ),
      ),
      const SizedBox(height: 14),
      const Center(
          child: Text('عاملك علينا',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900))),
      const Center(
          child: Text('أقرب حرفي إليك',
              style: TextStyle(color: Colors.white60))),
      const SizedBox(height: 6),
      const Center(
          child: Text('الإصدار $appVersion',
              style: TextStyle(color: Colors.white54))),
      const SizedBox(height: 20),
      _text(
          'تطبيق مجاني يسهّل الوصول إلى الحرفيين والعمال الموثّقين في ولايات السودان.'),
    ]);
  }
}

class PhonePrivacyPage extends StatelessWidget {
  const PhonePrivacyPage({super.key});

  @override
  Widget build(BuildContext context) {
    return _page('خصوصية رقم الهاتف', [
      _title('متى يظهر رقمك؟'),
      _text(
          'رقم هاتفك وواتساب الحرفي لا يظهران لأي شخص بمجرد تصفح التطبيق. يظهر رقم الحرفي للعميل فقط بعد أن يقبل الحرفي طلبه، ويظهر رقم العميل للحرفي في الحالة نفسها.'),
      _title('هل تقدر تغيّره؟'),
      _text('نعم، من الإعدادات ← البيانات الشخصية.'),
    ]);
  }
}

class PrivacyPolicyPage extends StatelessWidget {
  const PrivacyPolicyPage({super.key});

  @override
  Widget build(BuildContext context) {
    return _page('سياسة الخصوصية', [
      _text(
          'هذه نسخة أولية من سياسة الخصوصية، وتُراجع وتُنشر في صفحة عامة قبل الإطلاق.'),
      _title('البيانات التي نجمعها'),
      _text(
          'الاسم، والبريد الإلكتروني، ورقم الهاتف، والصورة الشخصية. وللحرفي أيضاً: المهنة، والولاية والمدينة، وواتساب، وموقع العمل التقريبي، وصورة مستند التوثيق. ونحفظ الطلبات بين العملاء والحرفيين.'),
      _title('كيف نستعملها'),
      _text(
          'لتشغيل الحساب، وعرض الحرفيين للعملاء، وتوثيق الحرفيين، وربط العميل بالحرفي بعد قبول الطلب.'),
      _title('الموقع'),
      _text(
          'موقع العميل لا يُحفظ، ويُستعمل على الجهاز لحساب المسافة. أما موقع عمل الحرفي فيُحفظ بدقة تقريبية (حوالي كيلومتر) ليظهر على الخريطة، ويقدر إخفاءه في أي وقت.'),
      _title('المستندات'),
      _text(
          'صورة مستند التوثيق خاصة، ولا يراها إلا فريق الإدارة لغرض التوثيق فقط.'),
      _title('المشاركة'),
      _text(
          'لا نبيع بياناتك. أرقام الهواتف لا تُشارك إلا بين العميل والحرفي بعد قبول الطلب.'),
      _title('الحذف والتحكم'),
      _text(
          'تقدر تعدّل صورتك ورقمك من الإعدادات. ولحذف حسابك مع كل بياناتك وصورك تواصل معنا.'),
      _title('التواصل'),
      _text('لأي استفسار عن بياناتك استعمل صفحة «تواصل معنا».'),
    ]);
  }
}
