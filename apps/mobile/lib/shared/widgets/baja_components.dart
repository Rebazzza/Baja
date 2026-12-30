import 'package:flutter/material.dart';
import '../../core/constants/cajamarca.dart';
import '../../core/theme/baja_theme.dart';
import '../../data/models/transit_models.dart';

/// Color principal representativo de una línea para barras laterales y bloques.
Color routeAccentColor(RouteMetadata route) {
  if (route.colores.isNotEmpty) {
    final c = parseHexColor(route.colores.first);
    if (c == BajaColors.blanco && route.colores.length > 1) {
      return parseHexColor(route.colores[1]);
    }
    return c;
  }
  return BajaColors.azulCobalto;
}

/// Extrae el número corto (ej. "Línea 1" -> "01", "Línea 14" -> "14").
String routeShortNumber(RouteMetadata route) {
  final match = RegExp(r'\d+').firstMatch(route.codigo);
  if (match == null) return route.codigo.substring(0, 2).toUpperCase();
  final digits = match.group(0)!;
  return digits.length == 1 ? '0$digits' : digits;
}

/// Color de texto de alto contraste sobre un color de fondo de bloque numérico.
Color contrastOnColor(Color background) {
  return background.computeLuminance() > 0.45
      ? BajaColors.negroCarbon
      : BajaColors.blanco;
}

IconData landmarkCategoryIcon(String category) {
  switch (category.toLowerCase()) {
    case 'universidad':
      return Icons.school_rounded;
    case 'comercial':
      return Icons.storefront_rounded;
    case 'salud':
      return Icons.local_hospital_rounded;
    case 'turismo':
      return Icons.landscape_rounded;
    case 'transporte':
      return Icons.directions_bus_rounded;
    case 'institucional':
      return Icons.account_balance_rounded;
    default:
      return Icons.place_rounded;
  }
}

String landmarkCategoryLabel(String category) {
  switch (category.toLowerCase()) {
    case 'universidad':
      return 'Universidad';
    case 'comercial':
      return 'Comercial';
    case 'salud':
      return 'Salud';
    case 'turismo':
      return 'Turismo';
    case 'transporte':
      return 'Transporte';
    case 'institucional':
      return 'Institucional';
    default:
      return 'Lugar';
  }
}

/// Letrero de parabrisas estilo pantalla LED (#090A0D + texto Amarillo Sol).
class BajaLedBanner extends StatelessWidget {
  const BajaLedBanner({
    super.key,
    required this.text,
    this.compact = false,
  });

  final String text;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 10 : 14,
        vertical: compact ? 6 : 10,
      ),
      decoration: BoxDecoration(
        color: BajaColors.ledNegro,
        borderRadius: BorderRadius.circular(
          compact ? BajaRadius.sm : BajaRadius.md,
        ),
        border: Border.all(
          color: compact
              ? BajaColors.bordeSutil
              : BajaColors.amarilloSol.withValues(alpha: 0.35),
        ),
      ),
      child: Text(
        text.toUpperCase(),
        textAlign: compact ? TextAlign.start : TextAlign.center,
        maxLines: compact ? 1 : 2,
        overflow: TextOverflow.ellipsis,
        style: BajaTextStyles.labelSm.copyWith(
          color: BajaColors.amarilloSol,
          letterSpacing: compact ? 0.5 : 0.8,
        ),
      ),
    );
  }
}

/// Botón CTA principal Fucsia Chicha (#FF2A85) ancho completo.
class BajaPrimaryButton extends StatelessWidget {
  const BajaPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.borderRadius = BajaRadius.card,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final double borderRadius;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: BajaColors.fucsiaChicha,
          foregroundColor: BajaColors.blanco,
          disabledBackgroundColor: BajaColors.grafito,
          disabledForegroundColor: BajaColors.grisPlata,
          elevation: 4,
          shadowColor: BajaColors.fucsiaChicha.withValues(alpha: 0.35),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(borderRadius),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 20),
              const SizedBox(width: 8),
            ],
            Text(
              label,
              style: BajaTextStyles.labelLg.copyWith(
                fontWeight: FontWeight.w700,
                color: BajaColors.blanco,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Botón circular flotante 44x44 en grafito con borde sutil.
class BajaCircleIconButton extends StatelessWidget {
  const BajaCircleIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.iconColor = BajaColors.blanco,
    this.tooltip,
    this.size = 44,
  });

  final IconData icon;
  final VoidCallback onPressed;
  final Color iconColor;
  final String? tooltip;
  final double size;

  @override
  Widget build(BuildContext context) {
    final button = Material(
      color: BajaColors.grafito.withValues(alpha: 0.92),
      shape: const CircleBorder(),
      elevation: 4,
      shadowColor: Colors.black54,
      child: InkWell(
        onTap: onPressed,
        customBorder: const CircleBorder(),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: BajaColors.bordeSutil),
          ),
          child: Icon(icon, color: iconColor, size: 20),
        ),
      ),
    );

    if (tooltip != null) {
      return Tooltip(message: tooltip!, child: button);
    }
    return button;
  }
}

/// Ilustración minimalista lateral de combi con su franja real de color.
class BajaCombiIllustration extends StatelessWidget {
  const BajaCombiIllustration({
    super.key,
    required this.stripeColor,
    this.secondaryStripeColor,
    this.width = 64,
    this.height = 32,
  });

  final Color stripeColor;
  final Color? secondaryStripeColor;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: CustomPaint(
        painter: _CombiPainter(
          stripeColor: stripeColor,
          secondaryStripeColor: secondaryStripeColor,
        ),
      ),
    );
  }
}

class _CombiPainter extends CustomPainter {
  _CombiPainter({
    required this.stripeColor,
    this.secondaryStripeColor,
  });

  final Color stripeColor;
  final Color? secondaryStripeColor;

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 64;
    final sy = size.height / 32;

    final bodyPath = Path()
      ..moveTo(6 * sx, 23 * sy)
      ..lineTo(6 * sx, 12 * sy)
      ..quadraticBezierTo(6 * sx, 6 * sy, 12 * sx, 6 * sy)
      ..lineTo(45 * sx, 6 * sy)
      ..quadraticBezierTo(51 * sx, 6 * sy, 54.5 * sx, 12 * sy)
      ..lineTo(57.5 * sx, 17 * sy)
      ..quadraticBezierTo(58.5 * sx, 19 * sy, 58.2 * sx, 23 * sy)
      ..quadraticBezierTo(58.2 * sx, 25 * sy, 56.2 * sx, 25 * sy)
      ..lineTo(8 * sx, 25 * sy)
      ..quadraticBezierTo(6 * sx, 25 * sy, 6 * sx, 23 * sy)
      ..close();

    canvas.drawPath(bodyPath, Paint()..color = const Color(0xFFF8FAFC));

    final windowPaint = Paint()..color = const Color(0xFF1E293B);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(10 * sx, 9 * sy, 10 * sx, 6 * sy),
        Radius.circular(1.5 * sx),
      ),
      windowPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(22 * sx, 9 * sy, 11 * sx, 6 * sy),
        Radius.circular(1.5 * sx),
      ),
      windowPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(35 * sx, 9 * sy, 9 * sx, 6 * sy),
        Radius.circular(1.5 * sx),
      ),
      windowPaint,
    );

    final windshield = Path()
      ..moveTo(46 * sx, 9 * sy)
      ..lineTo(49 * sx, 9 * sy)
      ..lineTo(54.2 * sx, 15 * sy)
      ..lineTo(46 * sx, 15 * sy)
      ..close();
    canvas.drawPath(windshield, windowPaint);

    // Franja lateral principal
    canvas.drawRect(
      Rect.fromLTWH(6 * sx, 17.5 * sy, 52 * sx, 3.5 * sy),
      Paint()..color = stripeColor,
    );

    // Franja secundaria opcional (ej. Línea 14 verde + amarillo)
    if (secondaryStripeColor != null) {
      canvas.drawRect(
        Rect.fromLTWH(6 * sx, 21.0 * sy, 52 * sx, 1.5 * sy),
        Paint()..color = secondaryStripeColor!,
      );
    }

    // Faro delantero
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(55 * sx, 19.5 * sy, 3 * sx, 2.2 * sy),
        Radius.circular(1 * sx),
      ),
      Paint()..color = BajaColors.amarilloSol,
    );

    // Ruedas
    final wheelFill = Paint()..color = BajaColors.dockOscuro;
    final wheelStroke = Paint()
      ..color = BajaColors.grisPlata
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5 * sx;

    for (final cx in [16.0, 47.0]) {
      canvas.drawCircle(Offset(cx * sx, 25.5 * sy), 4 * sx, wheelFill);
      canvas.drawCircle(Offset(cx * sx, 25.5 * sy), 4 * sx, wheelStroke);
    }
  }

  @override
  bool shouldRepaint(covariant _CombiPainter oldDelegate) =>
      oldDelegate.stripeColor != stripeColor ||
      oldDelegate.secondaryStripeColor != secondaryStripeColor;
}

/// Estado vacío reutilizable en modo Andino Nocturno.
class BajaEmptyState extends StatelessWidget {
  const BajaEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: BajaColors.grafito,
        borderRadius: BorderRadius.circular(BajaRadius.card),
        border: Border.all(color: BajaColors.bordeSutil),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: BajaColors.fucsiaChicha.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(BajaRadius.lg),
            ),
            child: Icon(icon, color: BajaColors.fucsiaChicha, size: 26),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: BajaTextStyles.titleMd,
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: BajaTextStyles.bodySm,
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 16),
            BajaPrimaryButton(
              label: actionLabel!,
              onPressed: onAction,
            ),
          ],
        ],
      ),
    );
  }
}
