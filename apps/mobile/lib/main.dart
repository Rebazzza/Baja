import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/theme/baja_theme.dart';
import 'features/map/providers/transit_providers.dart';
import 'features/onboarding/screens/splash_welcome_screen.dart';
import 'features/shell/baja_app_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: BajaColors.negroCarbon,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );
  final prefs = await SharedPreferences.getInstance();
  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
      child: const BajaApp(),
    ),
  );
}

class BajaApp extends ConsumerWidget {
  const BajaApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasSeenOnboarding =
        ref.watch(preferencesServiceProvider).hasSeenOnboarding;

    return MaterialApp(
      title: '¡Baja! Cajamarca',
      debugShowCheckedModeBanner: false,
      theme: BajaTheme.darkTheme,
      darkTheme: BajaTheme.darkTheme,
      themeMode: ThemeMode.dark,
      home: hasSeenOnboarding
          ? const BajaAppShell()
          : const SplashWelcomeScreen(),
    );
  }
}
