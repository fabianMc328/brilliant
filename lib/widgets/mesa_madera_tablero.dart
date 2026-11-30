import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Enmarca una cuadrícula 7x7 sobre una mesa/bandeja de madera tallada con vetas naturales.
class MesaMaderaTablero extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry margin;
  final double paddingExterior;
  final double paddingCavidad;
  final double radioBorde;
  final bool mostrarRemaches;

  const MesaMaderaTablero({
    super.key,
    required this.child,
    this.margin = const EdgeInsets.symmetric(horizontal: 12.0, vertical: 3.0),
    this.paddingExterior = 9.0,
    this.paddingCavidad = 5.0,
    this.radioBorde = 20.0,
    this.mostrarRemaches = true,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: margin,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFA66A38),
            Color(0xFF844E22),
            Color(0xFF633714),
          ],
          stops: [0.0, 0.55, 1.0],
        ),
        borderRadius: BorderRadius.circular(radioBorde),
        border: Border.all(
          color: const Color(0xFF422209),
          width: 2.6,
        ),
        boxShadow: const [
          // Canto inferior sólido 3D de la mesa de madera
          BoxShadow(
            color: Color(0xFF2E1605),
            offset: Offset(0, 4.5),
            blurRadius: 0,
          ),
          // Sombra proyectada sobre el fondo azul
          BoxShadow(
            color: Color(0x40000000),
            blurRadius: 14,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(math.max(0, radioBorde - 2.5)),
        child: CustomPaint(
          painter: const _PintorVetasMadera(),
          child: Stack(
            children: [
              // Brillo superior de barniz en el marco de madera
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: paddingExterior + 4,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          const Color(0xFFFFDDB3).withValues(alpha: 0.28),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.all(paddingExterior),
                child: Container(
                  padding: EdgeInsets.all(paddingCavidad),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0xFF3B1F0B),
                        Color(0xFF4D2A10),
                      ],
                    ),
                    borderRadius:
                        BorderRadius.circular(math.max(6, radioBorde - 7)),
                    border: Border.all(
                      color: const Color(0xFF5E3516),
                      width: 1.8,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x66000000),
                        blurRadius: 4,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: child,
                ),
              ),
              if (mostrarRemaches) ...[
                const Positioned(
                  top: 4.5,
                  left: 4.5,
                  child: _RemacheEsquinaMadera(),
                ),
                const Positioned(
                  top: 4.5,
                  right: 4.5,
                  child: _RemacheEsquinaMadera(),
                ),
                const Positioned(
                  bottom: 4.5,
                  left: 4.5,
                  child: _RemacheEsquinaMadera(),
                ),
                const Positioned(
                  bottom: 4.5,
                  right: 4.5,
                  child: _RemacheEsquinaMadera(),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _RemacheEsquinaMadera extends StatelessWidget {
  const _RemacheEsquinaMadera();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: 5.5,
        height: 5.5,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const RadialGradient(
            colors: [
              Color(0xFFFDE68A),
              Color(0xFFB45309),
            ],
          ),
          border: Border.all(
            color: const Color(0xFF3B1F0B),
            width: 0.8,
          ),
        ),
      ),
    );
  }
}

/// Dibuja vetas y fibras de madera barnizada sobre la superficie del marco.
class _PintorVetasMadera extends CustomPainter {
  const _PintorVetasMadera();

  @override
  void paint(Canvas canvas, Size size) {
    final vetaOscura = Paint()
      ..color = const Color(0xFF3E1F08).withValues(alpha: 0.22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;

    final vetaClara = Paint()
      ..color = const Color(0xFFD99B66).withValues(alpha: 0.16)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;

    // Líneas de vetas horizontales onduladas tipo tablón de roble/nogal
    const int numLineas = 14;
    for (int i = 0; i < numLineas; i++) {
      final yBase = (size.height / numLineas) * (i + 0.5);
      final path = Path()..moveTo(0, yBase);
      final amp = (i % 3 == 0) ? 4.5 : 2.5;
      path.cubicTo(
        size.width * 0.28,
        yBase - amp,
        size.width * 0.68,
        yBase + amp,
        size.width,
        yBase - (amp * 0.4),
      );
      canvas.drawPath(path, i.isEven ? vetaOscura : vetaClara);
    }

    // Juntas de tablones sutiles
    final junta = Paint()
      ..color = const Color(0xFF2D1504).withValues(alpha: 0.26)
      ..strokeWidth = 1.2;
    canvas.drawLine(
      Offset(0, size.height * 0.33),
      Offset(size.width, size.height * 0.33),
      junta,
    );
    canvas.drawLine(
      Offset(0, size.height * 0.67),
      Offset(size.width, size.height * 0.67),
      junta,
    );
  }

  @override
  bool shouldRepaint(covariant _PintorVetasMadera oldDelegate) => false;
}
