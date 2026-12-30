import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/baja_theme.dart';
import '../../shared/widgets/baja_floating_dock.dart';
import '../catalog/screens/route_catalog_screen.dart';
import '../favorites/screens/favorites_screen.dart';
import '../map/providers/transit_providers.dart';
import '../map/screens/transit_home_screen.dart';

/// Contenedor raíz de las 3 pestañas principales con Dock Flotante compartido.
class BajaAppShell extends ConsumerWidget {
  const BajaAppShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeIndex = ref.watch(activeTabIndexProvider);

    return Scaffold(
      backgroundColor: BajaColors.negroCarbon,
      body: Stack(
        children: [
          IndexedStack(
            index: activeIndex,
            children: const [
              TransitHomeScreen(),
              RouteCatalogScreen(),
              FavoritesScreen(),
            ],
          ),
          Positioned(
            left: BajaSpacing.pageMargin,
            right: BajaSpacing.pageMargin,
            bottom: 0,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.only(bottom: BajaSpacing.md),
                child: BajaFloatingDock(
                  activeIndex: activeIndex,
                  onTabSelected: (idx) {
                    ref.read(activeTabIndexProvider.notifier).state = idx;
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
