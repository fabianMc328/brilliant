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
    // Patrón clásico de puntos de dados (1 al 6)
    final punto = Container(
      width: widget.tamano * 0.16,
      height: widget.tamano * 0.16,
      decoration: BoxDecoration(
        color: widget.esNumeroAColocar ? Colors.blue.shade900 : Colors.black87,
        shape: BoxShape.circle,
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
    return AnimatedBuilder(
      animation: _controladorGiro,
      builder: (context, child) {
        final t = _controladorGiro.value;
        final escala = 1.0 + 0.13 * math.sin(t * math.pi);
        final angulo = math.sin(t * math.pi * 2) * 0.12;
        return Transform.rotate(
          angle: angulo,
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
          padding: EdgeInsets.all(widget.tamano * 0.18),
          decoration: BoxDecoration(
            color: widget.esNumeroAColocar ? Colors.blue.shade50 : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: widget.esNumeroAColocar
                  ? Colors.blue.shade600
                  : (widget.seleccionado
                      ? Colors.amber.shade700
                      : Colors.grey.shade300),
              width: widget.esNumeroAColocar || widget.seleccionado ? 3.0 : 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: widget.esNumeroAColocar
                    ? Colors.blue.withValues(alpha: 0.35)
                    : Colors.black.withValues(alpha: 0.12),
                blurRadius: widget.esNumeroAColocar ? 10 : 6,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: _construirPuntos(),
        ),
      ),
    );
  }
}
