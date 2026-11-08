import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'widgets/audience_gate.dart';

void main() {
  runApp(const BedoonKalaamApp());
}

class BedoonKalaamApp extends StatelessWidget {
  const BedoonKalaamApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'بدون كلام',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFFF6B6B)),
        useMaterial3: true,
        scaffoldBackgroundColor: Colors.white,
      ),
      home: const AudienceGate(),
    );
  }
}
