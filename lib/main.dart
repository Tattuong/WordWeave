import 'coin_hud.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'config.dart';
import 'wallet.dart';
import 'play.dart';

import 'activity.dart';
import 'ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks([
      'Nunito',
    ], await rootBundle.loadString('assets/OFL.txt'));
  });
  await Hive.initFlutter();
  final w = Wallet(await Hive.openBox('app'));
  await initialize(w);
  final p = Play(w);
  runApp(Root(w, p));
  WidgetsBinding.instance.addPostFrameCallback((_) {
    p.start();
  });
}

class Root extends StatefulWidget {
  final Wallet w;
  final Play p;
  const Root(this.w, this.p, {super.key});
  @override
  State<Root> createState() => _RootState();
}

class _RootState extends State<Root> {
  final messenger = GlobalKey<ScaffoldMessengerState>();

  void notice() {
    final msg = widget.p.notice.value;
    if (msg == null) return;
    widget.p.notice.value = null;
    messenger.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  void initState() {
    super.initState();
    widget.p.notice.addListener(notice);
  }

  @override
  void dispose() {
    widget.p.notice.removeListener(notice);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.w;
    return ListenableBuilder(
      listenable: w,
      builder: (_, child) {
        final color = w.tone;
        const paper = Color(0xfff5f6fe);
        final scheme = ColorScheme.fromSeed(
          seedColor: color,
          primary: color,
          surface: paper,
        );
        return MaterialApp(
          title: appName,
          debugShowCheckedModeBanner: false,
          scaffoldMessengerKey: messenger,
          builder: (_, child) => CoinFeedback(w, child!),
          theme: ThemeData(
            colorScheme: scheme,
            fontFamily: 'Nunito',
            scaffoldBackgroundColor: paper,
            appBarTheme: AppBarTheme(
              backgroundColor: paper,
              scrolledUnderElevation: 0,
              foregroundColor: ink,
              titleTextStyle: txt(24, color, 950),
            ),
            navigationBarTheme: NavigationBarThemeData(
              height: 70,
              backgroundColor: Colors.white,
              indicatorColor: color.withValues(alpha: .14),
              labelTextStyle: WidgetStatePropertyAll(txt(13, color)),
            ),
            filledButtonTheme: FilledButtonThemeData(
              style: FilledButton.styleFrom(
                textStyle: txt(15),
                minimumSize: const Size(48, 46),
              ),
            ),
          ),
          home: Home(w, widget.p),
        );
      },
    );
  }
}
