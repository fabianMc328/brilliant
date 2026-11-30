import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'juego_bloc.dart';
import 'niveles/catalogo_niveles.dart';
import 'niveles/nivel_definicion.dart';
import 'pantalla_juego.dart';
import 'rankings/infraestructura/servicio_rankings.dart';
import 'region.dart';

// Pantalla para elegir el nivel antes de jugar.
class PantallaSeleccionNivel extends StatefulWidget {
  const PantallaSeleccionNivel({super.key});

  @override
  State<PantallaSeleccionNivel> createState() => _PantallaSeleccionNivelState();
}

class _PantallaSeleccionNivelState extends State<PantallaSeleccionNivel> {
  Map<String, int> _recordsPorNivel = const {};

  @override
  void initState() {
    super.initState();
    _cargarRecords();
  }

  Future<void> _cargarRecords() async {
    final records = await ServicioRankings.obtenerMejoresPuntajesPorNivel();
    if (mounted) {
      setState(() {
        _recordsPorNivel = records;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final niveles = CatalogoNiveles.todos;

    return Scaffold(
      backgroundColor: const Color(0xFFEEF2FF),
      appBar: AppBar(
        title: const Text(
          'Brilliant',
          style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.2),
        ),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.transparent,
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 20.0, vertical: 8.0),
              child: Column(
                children: [
                  const Text(
                    'Selecciona tu Tablero',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Cada tablero ofrece un mapa y restricciones únicas de colocación.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.blueGrey.shade600,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(
                    horizontal: 16.0, vertical: 8.0),
                itemCount: niveles.length,
                separatorBuilder: (context, index) =>
                    const SizedBox(height: 14),
                itemBuilder: (context, index) {
                  final nivel = niveles[index];
                  return _TarjetaNivel(
                    nivel: nivel,
                    mejorPuntaje: _recordsPorNivel[nivel.id] ?? 0,
                    onTap: () async {
                      await Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (context) => BlocProvider(
                            create: (context) => JuegoBloc(),
                            child: PantallaJuego(nivel: nivel),
                          ),
                        ),
                      );
                      await _cargarRecords();
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Tarjeta de cada nivel en la lista.
class _TarjetaNivel extends StatelessWidget {
  final NivelDefinicion nivel;
  final int mejorPuntaje;
  final VoidCallback onTap;

  const _TarjetaNivel({
    required this.nivel,
    this.mejorPuntaje = 0,
    required this.onTap,
  });

  Color _obtenerColorDificultad(String dif) {
    switch (dif.toLowerCase()) {
      case 'fácil':
        return const Color(0xFF10B981);
      case 'intermedio':
        return const Color(0xFFF59E0B);
      case 'avanzado':
        return const Color(0xFFEC4899);
      case 'experto':
        return const Color(0xFF8B5CF6);
      default:
        return Colors.blue;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorDif = _obtenerColorDificultad(nivel.dificultad);
    final estrellasGanadas =
        ServicioRankings.calcularEstrellasNivel(mejorPuntaje);

    return InkWell(
      key: ValueKey('tarjeta_nivel_${nivel.numero}'),
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.white,
              colorDif.withValues(alpha: 0.06),
            ],
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: colorDif.withValues(alpha: 0.45),
            width: 1.8,
          ),
          boxShadow: [
            // Bisel inferior 3D estilo juego móvil (Duolingo / Plato)
            BoxShadow(
              color: colorDif.withValues(alpha: 0.35),
              offset: const Offset(0, 3.5),
              blurRadius: 0,
            ),
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 10,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Row(
          children: [
            // Mini mapa
            _MiniaturaTablero(nivel: nivel),
            const SizedBox(width: 12),

            // Info del nivel
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          nivel.nombre,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: colorDif.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: colorDif, width: 1),
                          ),
                          child: Text(
                            nivel.dificultad,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: colorDif,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Row(
                          key: Key('estrellas_medalla_nivel_${nivel.numero}'),
                          mainAxisSize: MainAxisSize.min,
                          children: List.generate(3, (i) {
                            final activa = i < estrellasGanadas;
                            return Icon(
                              Icons.star_rounded,
                              size: 14,
                              color: activa
                                  ? Colors.amber.shade600
                                  : Colors.blueGrey.shade200,
                            );
                          }),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    nivel.descripcion,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.blueGrey.shade700,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(Icons.layers_outlined,
                          size: 14, color: Colors.blueGrey.shade500),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          mejorPuntaje > 0
                              ? '${nivel.regiones.length} regiones • Récord: $mejorPuntaje pts'
                              : '${nivel.regiones.length} regiones • 6 estrellas',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: mejorPuntaje > 0
                                ? Colors.amber.shade900
                                : Colors.blueGrey.shade600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),

            // Botón para entrar al nivel
            ElevatedButton(
              key: Key('boton_jugar_nivel_${nivel.numero}'),
              onPressed: onTap,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue.shade700,
                foregroundColor: Colors.white,
                shape: const CircleBorder(),
                padding: const EdgeInsets.all(10),
                elevation: 1,
              ),
              child: const Icon(Icons.arrow_forward_rounded, size: 18),
            ),
          ],
        ),
      ),
    );
  }
}

// Dibuja el mini mapa de 7x7 con marco oscuro 3D tipo tablero físico.
class _MiniaturaTablero extends StatelessWidget {
  final NivelDefinicion nivel;

  const _MiniaturaTablero({required this.nivel});

  @override
  Widget build(BuildContext context) {
    final tablero = nivel.crearTablero();
    final estrellas = nivel.casillasIniciales.toSet();

    return Container(
      width: 64,
      height: 64,
      padding: const EdgeInsets.all(3.0),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF1E293B),
            Color(0xFF0F172A),
          ],
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF334155), width: 1.5),
        boxShadow: const [
          BoxShadow(
            color: Color(0xFF020617),
            offset: Offset(0, 2.5),
            blurRadius: 0,
          ),
        ],
      ),
      child: GridView.builder(
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 7,
          crossAxisSpacing: 1.2,
          mainAxisSpacing: 1.2,
        ),
        itemCount: 49,
        itemBuilder: (context, index) {
          final fila = index ~/ 7;
          final columna = index % 7;
          final coord = Coordenada(fila, columna);
          final celda = tablero.celdas[coord];
          final color = celda?.region.tipo.color ?? Colors.grey;
          final esEstrella = estrellas.contains(coord);

          return Container(
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(1.8),
            ),
            alignment: Alignment.center,
            child: esEstrella
                ? const Icon(
                    Icons.star_rounded,
                    size: 5.5,
                    color: Colors.white,
                  )
                : null,
          );
        },
      ),
    );
  }
}
