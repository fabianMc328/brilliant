import 'package:flutter/material.dart';
import '../../niveles/catalogo_niveles.dart';
import '../../region.dart';
import '../../widgets/mesa_madera_tablero.dart';
import '../dominio/estado_sala_multijugador.dart';
import '../dominio/estados_jugador_sala.dart';
import '../dominio/jugador_multijugador.dart';
import '../dominio/modelos_mapa.dart';

/// Marcador compacto y responsivo para visualizar de 2 a 6 jugadores en tiempo real.
class BarraMarcadorJugadores extends StatelessWidget {
  final EstadoSalaMultijugador sala;

  const BarraMarcadorJugadores({
    super.key,
    required this.sala,
  });

  void _mostrarTableroEnVivoJugador(
    BuildContext context,
    ResumenJugador jugador,
  ) {
    final esYo = jugador.id == sala.miJugadorId;
    if (!sala.tableroVisible && !esYo) {
      ScaffoldMessenger.maybeOf(context)
        ?..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'La opción "Tablero visible" no está activa en esta sala.',
            ),
            duration: Duration(seconds: 2),
          ),
        );
      return;
    }

    final nivel = CatalogoNiveles.porId(sala.nivelId);
    final tablero = nivel.crearTablero();
    final estrellas = nivel.casillasIniciales.toSet();
    final valoresJugador = (esYo && sala.misValoresTablero.isNotEmpty)
        ? sala.misValoresTablero
        : jugador.valoresTablero;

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
            key: Key('dialogo_tablero_vivo_${jugador.id}'),
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: Colors.blue.shade50,
                    child: Icon(
                      Icons.visibility_rounded,
                      color: Colors.blue.shade700,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Tablero en vivo de ${jugador.apodo}${esYo ? ' (Tú)' : ''}',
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
              SizedBox(
                width: 220,
                height: 220,
                child: MesaMaderaTablero(
                  margin: EdgeInsets.zero,
                  paddingExterior: 6.5,
                  paddingCavidad: 3.5,
                  radioBorde: 16,
                  child: GridView.builder(
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 7,
                      crossAxisSpacing: 2.2,
                      mainAxisSpacing: 2.2,
                    ),
                    itemCount: 49,
                    itemBuilder: (_, idx) {
                      final f = idx ~/ 7;
                      final c = idx % 7;
                      final coord = Coordenada(f, c);
                      final celda = tablero.celdas[coord];
                      final color = celda?.region.tipo.color ?? Colors.grey;
                      final val = valoresJugador[PosicionMapa(f, c)];
                      final esEstrella = estrellas.contains(coord);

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
                                  fontSize: 12,
                                  fontWeight: FontWeight.w900,
                                  color: color.computeLuminance() > 0.45
                                      ? Colors.black87
                                      : Colors.white,
                                ),
                              )
                            : (esEstrella
                                ? const Icon(
                                    Icons.star_rounded,
                                    size: 10,
                                    color: Colors.white70,
                                  )
                                : null),
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Ronda ${sala.rondaActual} • Meta: ${sala.metaPuntos} pts',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Colors.blueGrey.shade600,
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
    final bool tieneLimite = sala.conLimiteTiempo;
    final bool tiempoCritico = tieneLimite &&
        sala.segundosRestantes > 0 &&
        sala.segundosRestantes <= 10;
    final double fraccionTiempo = tieneLimite
        ? (sala.segundosRestantes / 60.0).clamp(0.0, 1.0)
        : 1.0;
    final Color colorBarraTiempo = tiempoCritico
        ? Colors.red.shade600
        : (sala.segundosRestantes <= 20
            ? Colors.amber.shade700
            : Colors.blue.shade600);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 3.0),
      child: Container(
        key: const Key('barra_marcador_jugadores'),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: tiempoCritico
                ? Colors.red.shade300
                : Colors.blueGrey.shade100,
            width: tiempoCritico ? 1.5 : 1.2,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.emoji_events_rounded,
                            size: 15, color: Colors.amber.shade700),
                        const SizedBox(width: 4),
                        Text(
                          'Meta: ${sala.metaPuntos} pts',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Icon(Icons.casino_outlined,
                            size: 14, color: Colors.blueGrey.shade600),
                        const SizedBox(width: 3),
                        Text(
                          sala.fase == FaseSala.configurandoIniciales
                              ? 'Fase Inicial'
                              : 'Ronda ${sala.rondaActual}',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.blueGrey.shade700,
                          ),
                        ),
                        if (sala.tableroVisible) ...[
                          const SizedBox(width: 8),
                          Icon(
                            Icons.visibility_rounded,
                            size: 13.5,
                            color: Colors.teal.shade700,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            'Tableros visibles',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: Colors.teal.shade800,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: tiempoCritico
                        ? Colors.red.shade50
                        : Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: tiempoCritico
                          ? Colors.red.shade300
                          : Colors.blue.shade200,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        !tieneLimite
                            ? Icons.all_inclusive_rounded
                            : (tiempoCritico
                                ? Icons.alarm_rounded
                                : Icons.timer_outlined),
                        size: 13,
                        color: tiempoCritico
                            ? Colors.red.shade700
                            : Colors.blue.shade700,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        tieneLimite ? '${sala.segundosRestantes}s' : 'Sin límite',
                        key: const Key('texto_reloj_ronda'),
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w900,
                          color: tiempoCritico
                              ? Colors.red.shade700
                              : Colors.blue.shade800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (tieneLimite) ...[
              const SizedBox(height: 4),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  key: const Key('barra_tiempo_ronda'),
                  value: fraccionTiempo,
                  minHeight: 3.0,
                  backgroundColor: Colors.blueGrey.shade100,
                  valueColor: AlwaysStoppedAnimation<Color>(colorBarraTiempo),
                ),
              ),
            ],
            const SizedBox(height: 5),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: sala.clasificacionOrdenada.map((j) {
                  final esYo = j.id == sala.miJugadorId;
                  final maxPts = sala.clasificacionOrdenada
                      .map((e) => e.puntuacion)
                      .fold<int>(0, (a, b) => a > b ? a : b);
                  final vaLider = maxPts > 0 &&
                      j.puntuacion == maxPts &&
                      j.participacion.sigueEnCompetencia;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8.0),
                    child: InkWell(
                      key: Key('chip_marcador_jugador_${j.id}'),
                      borderRadius: BorderRadius.circular(12),
                      onTap: (sala.tableroVisible || esYo)
                          ? () => _mostrarTableroEnVivoJugador(context, j)
                          : null,
                      child: _ChipJugadorMarcador(
                        jugador: j,
                        esYo: esYo,
                        vaLider: vaLider,
                        metaPuntos: sala.metaPuntos,
                        mostrarIconoTableroVisible:
                            sala.tableroVisible || esYo,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChipJugadorMarcador extends StatelessWidget {
  final ResumenJugador jugador;
  final bool esYo;
  final bool vaLider;
  final int metaPuntos;
  final bool mostrarIconoTableroVisible;

  const _ChipJugadorMarcador({
    required this.jugador,
    required this.esYo,
    required this.vaLider,
    required this.metaPuntos,
    this.mostrarIconoTableroVisible = false,
  });

  @override
  Widget build(BuildContext context) {
    final bool retirado =
        jugador.participacion == EstadoParticipacion.concedido ||
        jugador.participacion == EstadoParticipacion.abandonado;
    final bool reconectando =
        jugador.participacion == EstadoParticipacion.reconectando;
    final bool cercaDeMeta = !retirado &&
        metaPuntos > 0 &&
        jugador.puntuacion > 0 &&
        (metaPuntos - jugador.puntuacion) <= 5;
    final double progresoMeta = metaPuntos > 0
        ? (jugador.puntuacion / metaPuntos).clamp(0.0, 1.0)
        : 0.0;

    Color colorBorde = esYo
        ? Colors.blue.shade600
        : (vaLider ? Colors.amber.shade600 : Colors.blueGrey.shade200);
    Color colorFondo = esYo
        ? Colors.blue.shade50
        : (vaLider ? Colors.amber.shade50.withValues(alpha: 0.7) : Colors.grey.shade50);
    if (retirado) {
      colorBorde = Colors.grey.shade300;
      colorFondo = Colors.grey.shade100;
    } else if (reconectando) {
      colorBorde = Colors.amber.shade600;
      colorFondo = Colors.amber.shade50;
    }

    final colorBadgePuntos = retirado
        ? Colors.grey.shade500
        : (esYo
            ? const Color(0xFF1D4ED8)
            : (vaLider ? const Color(0xFFD97706) : const Color(0xFF0F172A)));

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: colorFondo,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: cercaDeMeta && !esYo ? Colors.deepOrange.shade400 : colorBorde,
          width: esYo || vaLider || cercaDeMeta ? 1.7 : 1.0,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (retirado)
                Icon(Icons.flag_rounded, size: 13, color: Colors.red.shade400)
              else if (reconectando)
                Icon(Icons.wifi_off_rounded,
                    size: 13, color: Colors.amber.shade800)
              else if (cercaDeMeta)
                Icon(Icons.local_fire_department_rounded,
                    size: 14, color: Colors.deepOrange.shade600)
              else if (vaLider)
                Icon(Icons.emoji_events_rounded,
                    size: 14, color: Colors.amber.shade700)
              else if (jugador.confirmoAccionActual)
                const Icon(Icons.check_circle,
                    size: 13, color: Color(0xFF059669))
              else
                Icon(Icons.schedule_rounded,
                    size: 13, color: Colors.blueGrey.shade400),
              const SizedBox(width: 5),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    esYo ? '${jugador.apodo} (Tú)' : jugador.apodo,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: esYo ? FontWeight.w900 : FontWeight.w700,
                      decoration: retirado ? TextDecoration.lineThrough : null,
                      color: retirado
                          ? Colors.grey.shade600
                          : const Color(0xFF0F172A),
                    ),
                  ),
                  Text(
                    reconectando
                        ? (jugador.segundosReconexionRestantes != null
                            ? 'Reconectando (${jugador.segundosReconexionRestantes}s)'
                            : 'Reconectando...')
                        : '${jugador.regionesCompletadas} reg.',
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight:
                          reconectando ? FontWeight.w800 : FontWeight.w600,
                      color: reconectando
                          ? Colors.amber.shade900
                          : Colors.blueGrey.shade600,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: colorBadgePuntos,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${jugador.puntuacion} pts',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
              ),
              if (mostrarIconoTableroVisible) ...[
                const SizedBox(width: 4),
                Icon(
                  Icons.visibility_outlined,
                  size: 13,
                  color: Colors.blueGrey.shade500,
                ),
              ],
            ],
          ),
          const SizedBox(height: 4),
          SizedBox(
            width: 112,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(
                key: Key('barra_progreso_meta_${jugador.id}'),
                value: progresoMeta,
                minHeight: 3.0,
                backgroundColor: Colors.blueGrey.shade100,
                valueColor: AlwaysStoppedAnimation<Color>(
                  retirado
                      ? Colors.grey.shade400
                      : (cercaDeMeta
                          ? Colors.deepOrange.shade500
                          : (vaLider
                              ? Colors.amber.shade700
                              : Colors.blue.shade600)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
