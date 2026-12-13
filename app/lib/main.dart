// BudgetControle - start of the app (= Program.Main). Loads the settings + the phone database, then shows Home.
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'data/app_state.dart';
import 'l10n/strings.dart';
import 'screens/home.dart';
import 'services/notify.dart';
import 'services/photos.dart';

const brand = Color(0xFF3B5BDB); // the blue of the mockup

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting();
  await AppState.i.load();
  await Notify.init();
  Photos.clean(); // old receipt photos, in the background
  runApp(const BudgetApp());
}

class BudgetApp extends StatelessWidget {
  const BudgetApp({super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: AppState.i,
        builder: (context, _) => MaterialApp(
          title: 'BudgetControle',
          debugShowCheckedModeBanner: false,
          locale: Locale(lang),
          supportedLocales: [for (final l in languages) Locale(l)],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(seedColor: brand, primary: brand),
            scaffoldBackgroundColor: const Color(0xFFF4F6FB),
            appBarTheme: const AppBarTheme(backgroundColor: Color(0xFFF4F6FB), surfaceTintColor: Colors.transparent),
            cardTheme: CardThemeData(
              color: Colors.white, elevation: 0, margin: EdgeInsets.zero,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
            inputDecorationTheme: InputDecorationTheme(
              filled: true, fillColor: Colors.white,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFDDE2EC))),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFDDE2EC))),
            ),
            filledButtonTheme: FilledButtonThemeData(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
            ),
          ),
          home: const HomeScreen(),
        ),
      );
}
