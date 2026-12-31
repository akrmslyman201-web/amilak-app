import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth.dart';
import 'main.dart' show kBg, kGreen;
import 'push.dart';
import 'settings.dart';

const supabaseUrl = 'https://dcxxvljvffmxlnjvcvjb.supabase.co';
const supabaseKey = 'sb_publishable_igIjHNZb6dbOXsuv0LU4Gw_MAAchmyk';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(url: supabaseUrl, anonKey: supabaseKey);
  await appSettings.load();
  runApp(const AmilakApp());
  initPush();
}

class AmilakApp extends StatelessWidget {
  const AmilakApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'عاملك علينا',
        theme: ThemeData(
          useMaterial3: true,
          brightness: Brightness.dark,
          scaffoldBackgroundColor: kBg,
          colorScheme: const ColorScheme.dark(primary: kGreen),
        ),
        builder: (c, child) => ListenableBuilder(
          listenable: appSettings,
          builder: (context, _) {
            Widget w =
                Directionality(textDirection: TextDirection.rtl, child: child!);
            w = MediaQuery(
              data: MediaQuery.of(context).copyWith(
                  textScaler: TextScaler.linear(appSettings.textScale)),
              child: w,
            );
            final f = appSettings.filter;
            if (f != null) w = ColorFiltered(colorFilter: f, child: w);
            return w;
          },
        ),
        home: const AuthGate(),
      );
}
