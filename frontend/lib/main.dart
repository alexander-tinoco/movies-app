import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import 'core/theme.dart';
import 'screens/shell.dart';
import 'screens/welcome_screen.dart';
import 'state/app_state.dart';
import 'widgets/prism.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('es_MX');
  final state = AppState();
  runApp(ChangeNotifierProvider.value(value: state, child: const PrismApp()));
  unawaited(state.bootstrap());
}

class PrismApp extends StatelessWidget {
  const PrismApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Prism',
    debugShowCheckedModeBanner: false,
    theme: prismTheme(),
    locale: const Locale('es', 'MX'),
    supportedLocales: const [Locale('es', 'MX'), Locale('en')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    home: const _Root(),
  );
}

class _Root extends StatelessWidget {
  const _Root();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    if (!state.ready) {
      return const Scaffold(body: Center(child: PrismLogo(size: 88)));
    }
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      child: state.loggedIn ? const Shell(key: ValueKey('shell')) : const WelcomeScreen(key: ValueKey('welcome')),
    );
  }
}
