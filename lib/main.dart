import 'package:schedule_app_front/l10n/app_localizations.dart';
import 'package:schedule_app_front/pages/home_page.dart';
import 'package:schedule_app_front/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'theme_notifier.dart'; // O ThemeNotifier para controlar o tema
import 'locale_provider.dart'; // O LocaleProvider para controlar o idioma
import 'package:schedule_app_front/services/google_auth_service.dart';

Future<void> main() async {
  
  WidgetsFlutterBinding.ensureInitialized();

  await GoogleAuthService
      .instance
      .initialize();
  
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => ThemeNotifier(),
        ), // Provider para o tema
        ChangeNotifierProvider(
          create: (_) => LocaleProvider(),
        ), // Provider para o idioma
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeNotifier = Provider.of<ThemeNotifier>(context);
    final localeProvider = Provider.of<LocaleProvider>(context);

    return MaterialApp(
      title: 'Schedule App',
      debugShowCheckedModeBanner: false,
      home:
          const HomePage(), // Definir diretamente a HomePage como tela inicial
      locale: localeProvider.locale, // Definir o idioma
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      themeMode: themeNotifier.themeMode, // Definir o modo de tema
      theme: AppTheme.light, // Tema claro
      darkTheme: AppTheme.dark, // Tema escuro
    );
  }
}
