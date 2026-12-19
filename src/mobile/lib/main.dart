import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'api.dart';
import 'screens/login_screen.dart';
import 'screens/visit_plan_screen.dart';
import 'submission_queue.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('ar');
  final restored = await Api.instance.restore();
  if (restored) SubmissionQueue.instance.start();
  runApp(KinAuditsApp(loggedIn: restored));
}

class KinAuditsApp extends StatelessWidget {
  final bool loggedIn;
  const KinAuditsApp({super.key, required this.loggedIn});

  @override
  Widget build(BuildContext context) {
    ThemeData theme(Brightness b) {
      final base = ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1565C0), brightness: b),
      );
      return base.copyWith(
        textTheme: GoogleFonts.cairoTextTheme(base.textTheme),
        inputDecorationTheme: const InputDecorationTheme(border: OutlineInputBorder(), isDense: true),
        cardTheme: const CardThemeData(margin: EdgeInsets.symmetric(horizontal: 12, vertical: 6)),
      );
    }

    return MaterialApp(
      title: 'KinAudits',
      debugShowCheckedModeBanner: false,
      theme: theme(Brightness.light),
      darkTheme: theme(Brightness.dark),
      // The field app is Arabic / RTL, as in the legacy app.
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: loggedIn ? const VisitPlanScreen() : const LoginScreen(),
    );
  }
}
