import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:llegaya_mobile/data/services/preferences_service.dart';
import 'package:llegaya_mobile/features/map/providers/transit_providers.dart';
import 'package:llegaya_mobile/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('BajaApp muestra la pantalla de bienvenida la primera vez',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const BajaApp(),
      ),
    );

    expect(find.text('Explorar rutas'), findsOneWidget);
  });

  test('PreferencesService persiste favoritos, estilo de mapa y onboarding',
      () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final service = PreferencesService(prefs);

    expect(service.hasSeenOnboarding, isFalse);
    await service.markOnboardingSeen();
    expect(service.hasSeenOnboarding, isTrue);

    await service.saveFavoriteRouteIds({'linea-01'});
    expect(service.loadFavoriteRouteIds(), {'linea-01'});

    expect(service.loadMapStyle(), BajaMapStyle.dark);
    await service.saveMapStyle(BajaMapStyle.light);
    expect(service.loadMapStyle(), BajaMapStyle.light);
  });
}
