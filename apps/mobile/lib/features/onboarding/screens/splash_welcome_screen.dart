import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/baja_theme.dart';
import '../../../shared/widgets/baja_components.dart';
import '../../map/providers/transit_providers.dart';
import '../../shell/baja_app_shell.dart';

class SplashWelcomeScreen extends ConsumerWidget {
  const SplashWelcomeScreen({super.key});

  Future<void> _enterApp(BuildContext context, WidgetRef ref) async {
    await ref.read(preferencesServiceProvider).markOnboardingSeen();
    if (!context.mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: BajaDurations.surfaceEnter,
        pageBuilder: (_, _, _) => const BajaAppShell(),
        transitionsBuilder: (_, animation, _, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: BajaColors.negroCarbon,
      body: Stack(
        children: [
          // Patrón geométrico sutil de mapa urbano + trazos luminosos discretos
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _SplashUrbanPatternPainter(),
              ),
            ),
          ),

          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                BajaSpacing.pageMargin,
                32,
                BajaSpacing.pageMargin,
                24,
              ),
              child: Column(
                children: [
                  const Spacer(flex: 2),

                  // Logo oficial ¡Baja! estilo chicha artesanal (sin fondo)
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 280, maxHeight: 165),
                    child: Image.asset(
                      'assets/branding/logo_baja_Sinfondo.png',
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => Text(
                        '¡Baja!',
                        style: BajaTextStyles.headlineLg.copyWith(
                          fontSize: 44,
                          color: BajaColors.amarilloSol,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: BajaSpacing.lg),

                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 300),
                    child: Column(
                      children: [
                        Text(
                          'Tu combi en Cajamarca, sin adivinar.',
                          textAlign: TextAlign.center,
                          style: BajaTextStyles.headlineMd.copyWith(
                            color: BajaColors.blanco,
                          ),
                        ),
                        const SizedBox(height: BajaSpacing.sm),
                        Text(
                          'Rutas, paraderos, tarifas y cómo reconocer cada unidad.',
                          textAlign: TextAlign.center,
                          style: BajaTextStyles.bodyMd.copyWith(
                            color: BajaColors.grisPlata,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const Spacer(flex: 3),

                  BajaPrimaryButton(
                    label: 'Explorar rutas',
                    borderRadius: BajaRadius.lg,
                    onPressed: () => _enterApp(context, ref),
                  ),
                  const SizedBox(height: BajaSpacing.md),
                  Text(
                    'Hecho para Cajamarca · Perú',
                    textAlign: TextAlign.center,
                    style: BajaTextStyles.bodySm.copyWith(
                      color: BajaColors.grisPlata,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SplashUrbanPatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = const Color(0xFF1A1C26).withValues(alpha: 0.7)
      ..strokeWidth = 1.2;

    for (double y = size.height * 0.10; y < size.height; y += size.height * 0.13) {
      canvas.drawLine(Offset(-20, y), Offset(size.width + 20, y - 14), gridPaint);
    }
    for (double x = size.width * 0.18; x < size.width; x += size.width * 0.24) {
      canvas.drawLine(Offset(x, -10), Offset(x - 14, size.height + 10), gridPaint);
    }

    final avenuePaint = Paint()
      ..color = const Color(0xFF202330).withValues(alpha: 0.65)
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      Offset(size.width * 0.1, -10),
      Offset(size.width * 0.75, size.height + 10),
      avenuePaint,
    );
    canvas.drawLine(
      Offset(size.width * 0.92, -10),
      Offset(size.width * 0.28, size.height + 10),
      avenuePaint,
    );

    // Trazos luminosos discretos cian y fucsia
    final cyanPath = Path()
      ..moveTo(-15, size.height * 0.70)
      ..lineTo(size.width * 0.28, size.height * 0.58)
      ..lineTo(size.width * 0.56, size.height * 0.53)
      ..lineTo(size.width * 0.80, size.height * 0.36)
      ..lineTo(size.width + 15, size.height * 0.25);

    canvas.drawPath(
      cyanPath,
      Paint()
        ..color = BajaColors.cianElectrico.withValues(alpha: 0.16)
        ..strokeWidth = 2.6
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    final magentaPath = Path()
      ..moveTo(size.width * 0.20, -15)
      ..lineTo(size.width * 0.35, size.height * 0.26)
      ..lineTo(size.width * 0.64, size.height * 0.48)
      ..lineTo(size.width * 0.88, size.height * 0.72)
      ..lineTo(size.width + 15, size.height * 0.88);

    canvas.drawPath(
      magentaPath,
      Paint()
        ..color = BajaColors.fucsiaChicha.withValues(alpha: 0.14)
        ..strokeWidth = 2.2
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
