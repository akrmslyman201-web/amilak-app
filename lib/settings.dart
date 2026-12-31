import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'main.dart' show kBg, kBorder, kCard, kGreen;

class AppSettings extends ChangeNotifier {
  double dim = 0;
  double warm = 0;
  double textScale = 1.0;

  Future<void> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      dim = p.getDouble('dim') ?? 0;
      warm = p.getDouble('warm') ?? 0;
      textScale = p.getDouble('textScale') ?? 1.0;
    } catch (_) {}
    notifyListeners();
  }

  Future<void> save() async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setDouble('dim', dim);
      await p.setDouble('warm', warm);
      await p.setDouble('textScale', textScale);
    } catch (_) {}
  }

  void setDim(double v) {
    dim = v;
    notifyListeners();
  }

  void setWarm(double v) {
    warm = v;
    notifyListeners();
  }

  void setTextScale(double v) {
    textScale = v;
    notifyListeners();
    save();
  }

  void reset() {
    dim = 0;
    warm = 0;
    textScale = 1.0;
    notifyListeners();
    save();
  }

  void nightReading() {
    dim = 0.2;
    warm = 0.5;
    notifyListeners();
    save();
  }

  ColorFilter? get filter {
    if (dim == 0 && warm == 0) return null;
    final k = 1 - dim;
    final g = k * (1 - 0.12 * warm);
    final b = k * (1 - 0.55 * warm);
    return ColorFilter.matrix(<double>[
      k, 0, 0, 0, 0,
      0, g, 0, 0, 0,
      0, 0, b, 0, 0,
      0, 0, 0, 1, 0,
    ]);
  }
}

final appSettings = AppSettings();

class EyeComfortPage extends StatelessWidget {
  const EyeComfortPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('راحة العين والمظهر'),
        backgroundColor: kBg,
      ),
      body: ListenableBuilder(
        listenable: appSettings,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                  color: kCard,
                  border: Border.all(color: kBorder),
                  borderRadius: BorderRadius.circular(16)),
              child: const Text(
                'التطبيق بمظهر داكن مريح للعين. الوضع الفاتح واللغة الإنجليزية سيضافان لاحقاً. وهذه الإعدادات تُطبّق على كل التطبيق وتُحفظ.',
                style: TextStyle(color: Colors.white70, height: 1.6),
              ),
            ),
            const SizedBox(height: 20),
            const Text('تعتيم الشاشة',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const Text('يخفض سطوع التطبيق فقط، ولا يزيد على سطوع جوالك',
                style: TextStyle(color: Colors.white54, fontSize: 12)),
            Slider(
              value: appSettings.dim,
              min: 0,
              max: 0.6,
              onChanged: appSettings.setDim,
              onChangeEnd: (_) => appSettings.save(),
            ),
            const SizedBox(height: 8),
            const Text('الفلتر الدافئ',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const Text('يقلل الضوء الأزرق، ومناسب للاستعمال في الليل',
                style: TextStyle(color: Colors.white54, fontSize: 12)),
            Slider(
              value: appSettings.warm,
              min: 0,
              max: 1,
              onChanged: appSettings.setWarm,
              onChangeEnd: (_) => appSettings.save(),
            ),
            const SizedBox(height: 8),
            const Text('حجم الخط',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final e in const {
                  0.9: 'صغير',
                  1.0: 'عادي',
                  1.15: 'كبير',
                  1.3: 'كبير جداً',
                }.entries)
                  ChoiceChip(
                    label: Text(e.value),
                    selected: (appSettings.textScale - e.key).abs() < 0.01,
                    showCheckmark: false,
                    selectedColor: kGreen,
                    labelStyle: TextStyle(
                        color: (appSettings.textScale - e.key).abs() < 0.01
                            ? kBg
                            : Colors.white,
                        fontWeight: FontWeight.bold),
                    onSelected: (_) => appSettings.setTextScale(e.key),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            FilledButton.tonal(
              onPressed: appSettings.nightReading,
              child: const Text('وضع القراءة الليلية'),
            ),
            TextButton(
              onPressed: appSettings.reset,
              child: const Text('إعادة الضبط'),
            ),
          ],
        ),
      ),
    );
  }
}
