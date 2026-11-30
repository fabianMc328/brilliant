import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Widget visual para renderizar un dado con puntos (estilo clásico) y animación de agitado al cambiar valor.
class WidgetDado extends StatefulWidget {
  final int valor;
  final bool seleccionado;
  final bool esNumeroAColocar;
  final VoidCallback? onTap;
  final double tamano;

  const WidgetDado({
    super.key,
    required this.valor,
    this.seleccionado = false,
    this.esNumeroAColocar = false,
    this.onTap,
    this.tamano = 62.0,
  }) : assert(valor >= 1 && valor <= 6, 'El valor del dado debe ser entre 1 y 6');

  @override
  State<WidgetDado> createState() => _WidgetDadoState();
}

class _WidgetDadoState extends State<WidgetDado>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controladorGiro;

  @override
  void initState() {
    super.initState();
    _controladorGiro = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    );
  }

  @override
  void didUpdateWidget(covariant WidgetDado oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.valor != widget.valor) {
      _controladorGiro.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _controladorGiro.dispose();
    super.dispose();
  }

  Widget _construirPuntos() {
    final esAzul = widget.esNumeroAColocar;
    final esAmbar = !esAzul && widget.seleccionado;
    final colorPrincipal = esAzul
        ? const Color(0xFF1E3A8A)
        : (esAmbar ? const Color(0xFF78350F) : const Color(0xFF0F172A));
    final colorCentro = esAzul
        ? const Color(0xFF1D4ED8)
        : (esAmbar ? const Color(0xFF92400E) : const Color(0xFF334155));

    // Punto con efecto hundido 3D (inset pip)
    final punto = Container(
      width: widget.tamano * 0.17,
      height: widget.tamano * 0.17,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          center: const Alignment(0.25, 0.25),
          radius: 0.85,
          colors: [colorCentro, colorPrincipal],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.white.withValues(alpha: 0.7),
            offset: const Offset(0, 0.8),
            blurRadius: 0.5,
          ),
        ],
      ),
    );

    // Matriz para colocar los puntos del dado
    switch (widget.valor) {
      case 1:
        return Center(child: punto);
      case 2:
        return Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(mainAxisAlignment: MainAxisAlignment.start, children: [punto]),
            Row(mainAxisAlignment: MainAxisAlignment.end, children: [punto]),
          ],
        );
      case 3:
        return Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(mainAxisAlignment: MainAxisAlignment.start, children: [punto]),
            Center(child: punto),
            Row(mainAxisAlignment: MainAxisAlignment.end, children: [punto]),
          ],
        );
      case 4:
        return Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [punto, punto]),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [punto, punto]),
          ],
        );
      case 5:
        return Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [punto, punto]),
            Center(child: punto),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [punto, punto]),
          ],
        );
      case 6:
        return Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [punto, punto]),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [punto, punto]),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [punto, punto]),
          ],
        );
      default:
        return Center(
          child: Text(
            '${widget.valor}',
            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final esAzul = widget.esNumeroAColocar;
    final esAmbar = !esAzul && widget.seleccionado;

    final List<Color> coloresCara = esAzul
        ? [
            const Color(0xFFEFF6FF),
            const Color(0xFFDBEAFE),
            const Color(0xFFBFDBFE),
          ]
        : (esAmbar
            ? [
                const Color(0xFFFFFBEB),
                const Color(0xFFFEF3C7),
                const Color(0xFFFDE68A),
              ]
            : [
                const Color(0xFFFFFFFF),
                const Color(0xFFF8FAFC),
                const Color(0xFFE2E8F0),
              ]);

    final Color colorBorde = esAzul
        ? const Color(0xFF2563EB)
        : (esAmbar ? const Color(0xFFD97706) : const Color(0xFFCBD5E1));

    final Color colorLabio3D = esAzul
        ? const Color(0xFF1D4ED8)
        : (esAmbar ? const Color(0xFFB45309) : const Color(0xFF94A3B8));

    return AnimatedBuilder(
      animation: _controladorGiro,
      builder: (context, child) {
        final t = _controladorGiro.value;
        final escala = 1.0 + 0.15 * math.sin(t * math.pi);
        final anguloZ = math.sin(t * math.pi * 2) * 0.16;
        final anguloX = math.sin(t * math.pi) * 0.25;
        final matriz = Matrix4.identity()
          ..setEntry(3, 2, 0.002)
          ..rotateX(anguloX)
          ..rotateZ(anguloZ);
        return Transform(
          alignment: Alignment.center,
          transform: matriz,
          child: Transform.scale(
            scale: escala,
            child: child,
          ),
        );
      },
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(16),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          width: widget.tamano,
          height: widget.tamano,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: coloresCara,
            ),
            borderRadius: BorderRadius.circular(15),
            border: Border.all(
              color: colorBorde,
              width: esAzul || esAmbar ? 2.6 : 1.8,
            ),
            boxShadow: [
              // Labio inferior sólido que da grosor de dado 3D
              BoxShadow(
                color: colorLabio3D,
                offset: const Offset(0, 3.2),
                blurRadius: 0,
              ),
              BoxShadow(
                color: esAzul
                    ? Colors.blue.withValues(alpha: 0.38)
                    : (esAmbar
                        ? Colors.amber.withValues(alpha: 0.38)
                        : Colors.black.withValues(alpha: 0.18)),
                blurRadius: esAzul || esAmbar ? 10 : 6,
                offset: const Offset(0, 4.5),
              ),
            ],
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Reflejo especular de laca en la parte superior del dado
              Positioned(
                top: 2,
                left: 4,
                right: 4,
                height: widget.tamano * 0.22,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(11),
                      ),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.white.withValues(alpha: 0.85),
                          Colors.white.withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.all(widget.tamano * 0.18),
                child: _construirPuntos(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
