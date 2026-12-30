import 'package:flutter/material.dart';
import '../../core/theme/baja_theme.dart';

class BajaFloatingDock extends StatelessWidget {
  const BajaFloatingDock({
    super.key,
    required this.activeIndex,
    required this.onTabSelected,
  });

  final int activeIndex;
  final ValueChanged<int> onTabSelected;

  static const _tabs = [
    (
      label: 'Mapa',
      icon: Icons.map_outlined,
      activeIcon: Icons.map_rounded,
    ),
    (
      label: 'Líneas',
      icon: Icons.directions_bus_outlined,
      activeIcon: Icons.directions_bus_rounded,
    ),
    (
      label: 'Favoritos',
      icon: Icons.favorite_border_rounded,
      activeIcon: Icons.favorite_rounded,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: BajaColors.dockOscuro,
        borderRadius: BorderRadius.circular(BajaRadius.card),
        border: Border.all(color: BajaColors.bordeSutil),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.45),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: List.generate(_tabs.length, (index) {
          final tab = _tabs[index];
          final isActive = index == activeIndex;
          return Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onTabSelected(index),
              child: AnimatedContainer(
                duration: BajaDurations.stateChange,
                curve: Curves.easeOut,
                padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                decoration: BoxDecoration(
                  color: isActive ? BajaColors.fucsiaChicha : Colors.transparent,
                  borderRadius: BorderRadius.circular(BajaRadius.full),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      isActive ? tab.activeIcon : tab.icon,
                      size: 18,
                      color: isActive ? BajaColors.blanco : BajaColors.grisPlata,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        tab.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: BajaTextStyles.labelLg.copyWith(
                          color: isActive
                              ? BajaColors.blanco
                              : BajaColors.grisPlata,
                          fontWeight:
                              isActive ? FontWeight.w700 : FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}
