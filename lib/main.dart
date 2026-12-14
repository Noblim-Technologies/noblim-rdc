import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'home.dart';
import 'store.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await store.load();
  runApp(const NoblimApp());
}

class NoblimApp extends StatelessWidget {
  const NoblimApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Noblim RDC',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          brightness: Brightness.dark,
          scaffoldBackgroundColor: N.bg,
          colorScheme: const ColorScheme.dark(primary: N.violet, secondary: N.mint, surface: N.card),
          textTheme: GoogleFonts.dmSansTextTheme(ThemeData.dark().textTheme),
          snackBarTheme: SnackBarThemeData(
            backgroundColor: N.card,
            behavior: SnackBarBehavior.floating,
            contentTextStyle: N.body(12, c: N.text),
          ),
        ),
        home: const HomePage(),
      );
}
