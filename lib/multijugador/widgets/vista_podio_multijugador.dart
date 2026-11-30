import 'package:flutter/material.dart';
import '../../niveles/catalogo_niveles.dart';
import '../../rankings/vistas/dialogo_rankings.dart';
import '../../region.dart';
import '../../widgets/mesa_madera_tablero.dart';
import '../dominio/estado_sala_multijugador.dart';
import '../dominio/estados_jugador_sala.dart';
import '../dominio/jugador_multijugador.dart';
import '../dominio/modelos_mapa.dart';
import 'miniatura_mapa_multijugador.dart';

/// Pantalla de cierre de partida multijugador con clasificación de hasta 6 jugadores.
class VistaPodioMultijugador extends StatelessWidget {
  final EstadoSalaMultijugador sala;
  final VoidCallback onVolverMenu;

  const VistaPodioMultijugador({
    super.key,
    required this.sala,
    required this.onVolverMenu,
  });

  String _descripcionMotivo(MotivoFinPartida? motivo) {
    switch (motivo) {
      case MotivoFinPartida.metaPuntosAlcanzada:
        return 'Se alcanzó la meta oficial de ${sala.metaPuntos} puntos.';
      case MotivoFinPartida.concesionRival:
        return 'Victoria por concesión de los demás jugadores.';
      case MotivoFinPartida.abandonoRival:
        return 'Victoria por desconexión definitiva de los rivales.';
      case MotivoFinPartida.sinJugadasRestantes:
        return 'Fin por tableros completos o límite de rondas sin jugadas.';
      case null:
        return 'Partida concluida.';
    }
  }

  void _mostrarInspeccionTableroJugador(
    BuildContext context,
    ResumenJugador jugador,
  ) {
    final nivel = CatalogoNiveles.porId(sala.nivelId);
    final tablero = nivel.crearTablero();
    final esYo = jugador.id == sala.miJugadorId;
    final valoresJugador = (esYo && sala.misValoresTablero.isNotEmpty)
        ? sala.misValoresTablero
        : jugador.valoresTablero;

    final regionesConquistadas = <String>{};
    final lugaresPorRegion = <String, int>{};
    for (final entry in sala.carreraPorRegion.entries) {
      final idx = entry.value.idsJugadoresCompletaron.indexOf(jugador.id);
      if (idx >= 0) {
        regionesConquistadas.add(entry.key);
        lugaresPorRegion[entry.key] = idx + 1;
      }
    }

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            key: Key('dialogo_inspeccion_jugador_${jugador.id}'),
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: Colors.blue.shade50,
                    child: Icon(
                      Icons.grid_on_rounded,
                      color: Colors.blue.shade700,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Tablero de ${jugador.apodo}${esYo ? ' (Tú)' : ''}',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Text(
                          '${jugador.puntuacion} pts • ${jugador.regionesCompletadas} regiones • ${jugador.casillasOcupadas}/49 casillas',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.blueGrey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.of(ctx).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (valoresJugador.isNotEmpty)
                SizedBox(
                  width: 196,
                  height: 196,
                  child: MesaMaderaTablero(
                    margin: EdgeInsets.zero,
                    paddingExterior: 6,
                    paddingCavidad: 3.5,
                    radioBorde: 16,
                    child: GridView.builder(
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 7,
                        crossAxisSpacing: 2,
                        mainAxisSpacing: 2,
                      ),
                      itemCount: 49,
                      itemBuilder: (_, idx) {
                        final f = idx ~/ 7;
                        final c = idx % 7;
                        final coord = Coordenada(f, c);
                        final celda = tablero.celdas[coord];
                        final color = celda?.region.tipo.color ?? Colors.grey;
                        final val = valoresJugador[PosicionMapa(f, c)];
                        return Container(
                          decoration: BoxDecoration(
                            color: val != null
                                ? color
                                : color.withValues(alpha: 0.45),
                            borderRadius: BorderRadius.circular(3.5),
                          ),
                          alignment: Alignment.center,
                          child: val != null
                              ? Text(
                                  '$val',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w900,
                                    color: color.computeLuminance() > 0.45
                                        ? Colors.black87
                                        : Colors.white,
                                  ),
                                )
                              : null,
                        );
                      },
                    ),
                  ),
                )
              else
                MiniaturaMapaMultijugador(
                  nivel: nivel,
                  tablero: tablero,
                  regionesResaltadasIds: regionesConquistadas.isEmpty
                      ? null
                      : regionesConquistadas,
                  tamano: 168,
                  mostrarEstrellas: true,
                ),
              const SizedBox(height: 10),
              Text(
                regionesConquistadas.isEmpty
                    ? 'No registró regiones completadas en la carrera.'
                    : 'Regiones completadas: ${lugaresPorRegion.entries.map((e) => '${e.key.replaceAll('_', ' ')} (${e.value}.º)').join(', ')}',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.blueGrey.shade700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ranking = sala.clasificacionOrdenada;
    final yoGane = sala.ganadoresIds.contains(sala.miJugadorId);
    final nombresGanadores = sala.jugadores
        .where((j) => sala.ganadoresIds.contains(j.id))
        .map((j) => j.apodo)
        .join(' y ');

    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Container(
              key: const Key('vista_podio_multijugador'),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    yoGane ? Icons.emoji_events_rounded : Icons.leaderboard_rounded,
                    size: 54,
                    color: yoGane ? Colors.amber.shade600 : Colors.blue.shade700,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    yoGane ? '¡Victoria Brillante!' : 'Partida Finalizada',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 6),
                  if (nombresGanadores.isNotEmpty)
                    Text(
                      'Ganador(es): $nombresGanadores',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF047857),
                      ),
                    ),
                  const SizedBox(height: 4),
                  Text(
                    _descripcionMotivo(sala.motivoFin),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: Colors.blueGrey.shade600,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ...List.generate(ranking.length, (index) {
                    final j = ranking[index];
                    final esGanador = sala.ganadoresIds.contains(j.id);
                    final esYo = j.id == sala.miJugadorId;
                    String estadoExtra = '';
                    if (j.participacion == EstadoParticipacion.concedido) {
                      estadoExtra = ' • Concedió';
                    } else if (j.participacion == EstadoParticipacion.abandonado) {
                      estadoExtra = ' • Desconectado';
                    }

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: InkWell(
                        key: Key('item_podio_jugador_${j.id}'),
                        borderRadius: BorderRadius.circular(14),
                        onTap: () =>
                            _mostrarInspeccionTableroJugador(context, j),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            color: esGanador
                                ? Colors.amber.shade50
                                : (esYo
                                    ? Colors.blue.shade50
                                    : Colors.grey.shade50),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: esGanador
                                  ? Colors.amber.shade400
                                  : (esYo
                                      ? Colors.blue.shade300
                                      : Colors.grey.shade200),
                            ),
                          ),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 14,
                                backgroundColor: esGanador
                                    ? Colors.amber.shade600
                                    : Colors.blueGrey.shade200,
                                child: Text(
                                  '${index + 1}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: esGanador
                                        ? Colors.white
                                        : Colors.black87,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  '${j.apodo}${esYo ? ' (Tú)' : ''}$estadoExtra',
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              Icon(
                                Icons.grid_view_rounded,
                                size: 15,
                                color: Colors.blueGrey.shade400,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                '${j.puntuacion} pts',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.blue.shade900,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      key: const Key('boton_ver_rankings_podio'),
                      onPressed: () {
                        DialogoRankings.mostrar(
                          context,
                          miApodo: sala.miResumen?.apodo,
                        );
                      },
                      icon: Icon(
                        Icons.emoji_events_rounded,
                        color: Colors.amber.shade800,
                      ),
                      label: const Text('Ver Tabla de Rankings'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.amber.shade900,
                        backgroundColor: Colors.amber.shade50,
                        side: BorderSide(color: Colors.amber.shade400),
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      key: const Key('boton_volver_menu_multijugador'),
                      onPressed: onVolverMenu,
                      icon: const Icon(Icons.home_rounded),
                      label: const Text('Volver al Menú'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue.shade700,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
