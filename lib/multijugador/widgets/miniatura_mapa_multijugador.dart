import 'package:flutter/material.dart';
import '../../niveles/nivel_definicion.dart';
import '../../region.dart';
import '../../tablero.dart';
import '../../widgets/mesa_madera_tablero.dart';

/// Miniatura 7x7 de solo lectura para previsualizar el mapa compartido o resaltar una región concreta.
class MiniaturaMapaMultijugador extends StatelessWidget {
  final NivelDefinicion nivel;
  final Tablero? tablero;
  final double tamano;
  final bool mostrarEstrellas;
  final String? regionResaltadaId;
  final Set<String>? regionesResaltadasIds;

  const MiniaturaMapaMultijugador({
    super.key,
    required this.nivel,
    this.tablero,
    this.tamano = 56,
    this.mostrarEstrellas = true,
    this.regionResaltadaId,
    this.regionesResaltadasIds,
  });

  @override
  Widget build(BuildContext context) {
    final tableroActivo = tablero ?? nivel.crearTablero();
    final estrellas = nivel.casillasIniciales.toSet();
    final tamanoEstrella = (tamano / 9.5).clamp(5.0, 14.0);

    return SizedBox(
      width: tamano,
      height: tamano,
      child: MesaMaderaTablero(
        margin: EdgeInsets.zero,
        paddingExterior: (tamano * 0.055).clamp(2.5, 6.0),
        paddingCavidad: (tamano * 0.03).clamp(1.5, 4.0),
        radioBorde: (tamano * 0.16).clamp(10.0, 18.0),
        mostrarRemaches: tamano >= 100,
        child: GridView.builder(
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 7,
          crossAxisSpacing: 1.5,
          mainAxisSpacing: 1.5,
        ),
        itemCount: 49,
        itemBuilder: (context, index) {
          final fila = index ~/ 7;
          final columna = index % 7;
          final coord = Coordenada(fila, columna);
          final celda = tableroActivo.celdas[coord];
          final region = celda?.region;
          final colorBase = region?.tipo.color ?? Colors.grey;
          final tieneFiltro = regionResaltadaId != null ||
              (regionesResaltadasIds != null &&
                  regionesResaltadasIds!.isNotEmpty);
          final estaResaltada = !tieneFiltro ||
              region?.id == regionResaltadaId ||
              (regionesResaltadasIds?.contains(region?.id) ?? false);
          final color =
              estaResaltada ? colorBase : Colors.grey.shade300;
          final esEstrella = mostrarEstrellas && estrellas.contains(coord);

          return Container(
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(2.0),
              border: tieneFiltro && estaResaltada
                  ? Border.all(color: const Color(0xFF0F172A), width: 1.1)
                  : null,
            ),
            alignment: Alignment.center,
            child: esEstrella
                ? Icon(
                    Icons.star_rounded,
                    size: tamanoEstrella,
                    color: Colors.white,
                  )
                : null,
          );
        },
      ),
      ),
    );
  }
}
