import 'package:flutter/material.dart';

/// Tres intensidades de color según el estado de la casilla.
enum EstadoCasilla {
  sinUsar, // Tono ligero
  usado, // Tono medio
  puntuado, // Tono fuerte
}

/// Widget inmutable que mantiene proporción cuadrada (1:1).
class CasillaJuego extends StatelessWidget {
  const CasillaJuego({
    super.key,
    required this.colorBase,
    this.estado = EstadoCasilla.sinUsar,
    this.valor,
    this.anchoBorde = 3.0,
    this.colorBorde,
    this.esAnclaSeleccionada = false,
    this.esAnclaElegible = false,
    this.esLugarValido = false,
    this.valorPreview,
    this.tieneEstrella = false,
    this.bordeSuperiorRegion = false,
    this.bordeInferiorRegion = false,
    this.bordeIzquierdoRegion = false,
    this.bordeDerechoRegion = false,
  })  : assert(
          valor == null || (valor >= 0 && valor <= 9),
          'El valor debe ser de un solo dígito (0 al 9) o null.',
        ),
        assert(anchoBorde >= 0.0, 'El ancho del borde no puede ser negativo.');

  final Color colorBase;
  final EstadoCasilla estado;
  final int? valor;
  final double anchoBorde;
  final Color? colorBorde;
  final bool esAnclaSeleccionada;
  final bool esAnclaElegible;
  final bool esLugarValido;
  final int? valorPreview;
  final bool tieneEstrella;
  final bool bordeSuperiorRegion;
  final bool bordeInferiorRegion;
  final bool bordeIzquierdoRegion;
  final bool bordeDerechoRegion;

  Color _obtenerColorFondo() {
    if (esLugarValido) {
      // Iluminación vibrante y clara para señalar lugares disponibles sin tapar el color base
      return Color.lerp(colorBase, Colors.white, 0.35) ?? colorBase;
    }

    final hsl = HSLColor.fromColor(colorBase);
    final saturacionFuerte = (hsl.saturation + 0.14).clamp(0.0, 1.0);
    switch (estado) {
      case EstadoCasilla.sinUsar:
        return hsl
            .withSaturation(saturacionFuerte)
            .withLightness((hsl.lightness + 0.04).clamp(0.32, 0.62))
            .toColor();
      case EstadoCasilla.usado:
        return hsl
            .withSaturation((hsl.saturation + 0.16).clamp(0.0, 1.0))
            .withLightness((hsl.lightness - 0.07).clamp(0.24, 0.52))
            .toColor();
      case EstadoCasilla.puntuado:
        return hsl
            .withSaturation((hsl.saturation + 0.18).clamp(0.0, 1.0))
            .withLightness((hsl.lightness - 0.18).clamp(0.16, 0.40))
            .toColor();
    }
  }

  LinearGradient _obtenerGradienteFondo(Color base) {
    final hsl = HSLColor.fromColor(base);
    final arriba = hsl
        .withLightness((hsl.lightness + 0.12).clamp(0.22, 0.78))
        .withSaturation((hsl.saturation + 0.08).clamp(0.0, 1.0))
        .toColor();
    final abajo = hsl
        .withLightness((hsl.lightness - 0.08).clamp(0.10, 0.62))
        .withSaturation((hsl.saturation + 0.12).clamp(0.0, 1.0))
        .toColor();
    return LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [arriba, base, abajo],
      stops: const [0.0, 0.52, 1.0],
    );
  }

  Color _obtenerColorTexto(Color colorFondo) {
    return colorFondo.computeLuminance() > 0.50 ? const Color(0xFF0F172A) : Colors.white;
  }

  Color _obtenerColorBorde() {
    if (esAnclaSeleccionada) {
      return Colors.amber.shade400;
    }
    if (esLugarValido) {
      return const Color(0xFF34D399);
    }
    if (esAnclaElegible) {
      return Colors.white.withValues(alpha: 0.96);
    }
    if (estado == EstadoCasilla.puntuado) {
      return Colors.amber.shade300;
    }
    if (colorBorde != null) {
      return colorBorde!;
    }
    final hsl = HSLColor.fromColor(colorBase);
    return hsl
        .withLightness((hsl.lightness - 0.24).clamp(0.08, 0.48))
        .toColor();
  }

  double _obtenerAnchoBorde() {
    if (esAnclaSeleccionada || esLugarValido) {
      return 3.2;
    }
    if (esAnclaElegible) {
      return 2.8;
    }
    if (estado == EstadoCasilla.puntuado) {
      return 2.6;
    }
    return 2.2;
  }

  List<BoxShadow> _obtenerSombras() {
    if (esAnclaSeleccionada) {
      return [
        BoxShadow(
          color: Colors.amber.withValues(alpha: 0.9),
          blurRadius: 10.0,
          spreadRadius: 1.8,
        ),
        const BoxShadow(
          color: Color(0x66000000),
          offset: Offset(0, 2.5),
          blurRadius: 0,
        ),
      ];
    }
    if (esLugarValido) {
      return [
        BoxShadow(
          color: const Color(0xFF34D399).withValues(alpha: 0.9),
          blurRadius: 11.0,
          spreadRadius: 2.0,
        ),
        const BoxShadow(
          color: Color(0xFF065F46),
          offset: Offset(0, 2.5),
          blurRadius: 0,
        ),
      ];
    }
    if (esAnclaElegible) {
      return [
        BoxShadow(
          color: Colors.amber.withValues(alpha: 0.65),
          blurRadius: 8.0,
          spreadRadius: 1.4,
        ),
        const BoxShadow(
          color: Color(0x55000000),
          offset: Offset(0, 2.5),
          blurRadius: 0,
        ),
      ];
    }
    final hsl = HSLColor.fromColor(colorBase);
    final colorLabio3D = hsl
        .withLightness((hsl.lightness - 0.34).clamp(0.05, 0.30))
        .toColor();
    return [
      BoxShadow(
        color: colorLabio3D,
        offset: const Offset(0, 2.5),
        blurRadius: 0,
      ),
      const BoxShadow(
        color: Color(0x38000000),
        blurRadius: 4.0,
        offset: Offset(0, 3),
      ),
    ];
  }

  Widget _construirContenidoCentral(
    Color fondo,
    Color colorTexto,
    double bordeAncho,
  ) {
    if (valor != null) {
      final esTextoClaro = colorTexto == Colors.white;
      return AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        transitionBuilder: (child, animation) => ScaleTransition(
          scale: CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutBack,
          ),
          child: child,
        ),
        child: FittedBox(
          key: ValueKey<int>(valor!),
          fit: BoxFit.scaleDown,
          child: Padding(
            padding: EdgeInsets.all(bordeAncho + 1.5),
            child: Text(
              '$valor',
              style: TextStyle(
                color: colorTexto,
                fontWeight: FontWeight.w900,
                fontSize: 32.0,
                shadows: [
                  Shadow(
                    color: esTextoClaro
                        ? Colors.black.withValues(alpha: 0.45)
                        : Colors.white.withValues(alpha: 0.55),
                    offset: const Offset(0, 1.8),
                    blurRadius: 2.5,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    if (esLugarValido) {
      return Container(
        margin: const EdgeInsets.all(2.0),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(4.0),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.92),
            width: 2.0,
          ),
        ),
        alignment: Alignment.center,
        child: Icon(
          Icons.add_rounded,
          size: 26.0,
          color: fondo.computeLuminance() > 0.55
              ? const Color(0xFF065F46)
              : Colors.white,
        ),
      );
    }

    if (tieneEstrella) {
      return const Icon(
        Icons.star_rounded,
        size: 24,
        color: Colors.amber,
      );
    }

    return const SizedBox.shrink();
  }

  @override
  Widget build(BuildContext context) {
    final fondo = _obtenerColorFondo();
    final bordeEfectivo = _obtenerColorBorde();
    final bordeAncho = _obtenerAnchoBorde();
    final colorTexto = _obtenerColorTexto(fondo);
    final tieneContornoRegion = bordeSuperiorRegion ||
        bordeInferiorRegion ||
        bordeIzquierdoRegion ||
        bordeDerechoRegion;

    return AspectRatio(
      aspectRatio: 1.0,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          color: fondo,
          gradient: _obtenerGradienteFondo(fondo),
          borderRadius: BorderRadius.circular(9.0),
          border: Border.all(color: bordeEfectivo, width: bordeAncho),
          boxShadow: _obtenerSombras(),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Brillo especular superior estilo ficha 3D de resina (Block Blast / Sagrada)
            Positioned(
              top: 1.5,
              left: 3.0,
              right: 3.0,
              height: 6.0,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(6.0),
                    ),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.white.withValues(
                          alpha: estado == EstadoCasilla.puntuado ? 0.50 : 0.34,
                        ),
                        Colors.white.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (tieneContornoRegion)
              CustomPaint(
                painter: _PintorContornoRegion(
                  superior: bordeSuperiorRegion,
                  inferior: bordeInferiorRegion,
                  izquierdo: bordeIzquierdoRegion,
                  derecho: bordeDerechoRegion,
                  color: Colors.white.withValues(alpha: 0.42),
                ),
              ),
            Center(
              child: _construirContenidoCentral(fondo, colorTexto, bordeAncho),
            ),
            if (tieneEstrella && valor != null)
              const Positioned(
                top: 2,
                left: 2,
                child: Icon(
                  Icons.star_rounded,
                  size: 10,
                  color: Colors.amber,
                ),
              ),
            if (esAnclaElegible)
              Positioned(
                top: 2.5,
                right: 2.5,
                child: Container(
                  key: const Key('indicador_ancla_elegible'),
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    color: Colors.amber.shade400,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 1.5),
                    boxShadow: const [
                      BoxShadow(
                        color: Colors.black26,
                        blurRadius: 2,
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Remarca discretamente los bordes exteriores de cada región contigua.
class _PintorContornoRegion extends CustomPainter {
  final bool superior;
  final bool inferior;
  final bool izquierdo;
  final bool derecho;
  final Color color;

  const _PintorContornoRegion({
    required this.superior,
    required this.inferior,
    required this.izquierdo,
    required this.derecho,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;

    const margen = 2.0;
    if (superior) {
      canvas.drawLine(
        const Offset(margen, 0.8),
        Offset(size.width - margen, 0.8),
        paint,
      );
    }
    if (inferior) {
      canvas.drawLine(
        Offset(margen, size.height - 0.8),
        Offset(size.width - margen, size.height - 0.8),
        paint,
      );
    }
    if (izquierdo) {
      canvas.drawLine(
        const Offset(0.8, margen),
        Offset(0.8, size.height - margen),
        paint,
      );
    }
    if (derecho) {
      canvas.drawLine(
        Offset(size.width - 0.8, margen),
        Offset(size.width - 0.8, size.height - margen),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _PintorContornoRegion oldDelegate) {
    return superior != oldDelegate.superior ||
        inferior != oldDelegate.inferior ||
        izquierdo != oldDelegate.izquierdo ||
        derecho != oldDelegate.derecho ||
        color != oldDelegate.color;
  }
}
