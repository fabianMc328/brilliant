import '../constantes_multijugador.dart';
import 'estado_carrera_region.dart';
import 'estados_jugador_sala.dart';
import 'jugador_multijugador.dart';
import 'modelos_mapa.dart';

/// Snapshot completo e inmutable de la sala/partida adaptado para un jugador concreto.
class EstadoSalaMultijugador {
  final String codigoSala;
  final String miJugadorId;
  final FaseSala fase;
  final String nivelId;
  final List<ResumenJugador> jugadores;
  final int rondaActual;
  final int? dado1;
  final int? dado2;
  final bool esperandoTiroDados;
  final int segundosRestantes;
  final int metaPuntos;
  final Map<PosicionMapa, int> misValoresTablero;
  final Map<String, int> miDesglosePuntos;
  final Map<String, EstadoCarreraRegion> carreraPorRegion;
  final List<String> ganadoresIds;
  final MotivoFinPartida? motivoFin;
  final String? mensajeEventoReciente;
  final bool conLimiteTiempo;
  final bool tableroVisible;

  const EstadoSalaMultijugador({
    required this.codigoSala,
    required this.miJugadorId,
    required this.fase,
    required this.nivelId,
    required this.jugadores,
    this.rondaActual = 0,
    this.dado1,
    this.dado2,
    this.esperandoTiroDados = false,
    this.segundosRestantes = 0,
    this.metaPuntos = ConstantesMultijugador.metaPuntos2Jugadores,
    this.misValoresTablero = const {},
    this.miDesglosePuntos = const {},
    this.carreraPorRegion = const {},
    this.ganadoresIds = const [],
    this.motivoFin,
    this.mensajeEventoReciente,
    this.conLimiteTiempo = true,
    this.tableroVisible = false,
  });

  ResumenJugador? get miResumen {
    for (final j in jugadores) {
      if (j.id == miJugadorId) return j;
    }
    return null;
  }

  bool get soyAnfitrion => miResumen?.esAnfitrion ?? false;

  bool get anfitrionReconectando => jugadores.any(
        (j) =>
            j.esAnfitrion &&
            j.participacion == EstadoParticipacion.reconectando,
      );

  int? get segundosReconexionAnfitrion {
    for (final j in jugadores) {
      if (j.esAnfitrion &&
          j.participacion == EstadoParticipacion.reconectando) {
        return j.segundosReconexionRestantes;
      }
    }
    return null;
  }

  String get nombreAnfitrion {
    for (final j in jugadores) {
      if (j.esAnfitrion) return j.apodo;
    }
    return 'el anfitrión';
  }

  bool get estoyListo => miResumen?.estaListo ?? false;

  bool get yaConcedi =>
      miResumen?.participacion == EstadoParticipacion.concedido;

  bool get yaConfirmeEnRonda => miResumen?.confirmoAccionActual ?? false;

  int get cantidadListos =>
      jugadores.where((j) => j.estaListo && j.participacion.estaConectadoActivo).length;

  bool get todosListosParaIniciar =>
      jugadores.length >= ConstantesMultijugador.minJugadoresPartida &&
      jugadores.length <= ConstantesMultijugador.maxJugadoresSala &&
      jugadores.every(
        (j) => j.participacion.estaConectadoActivo && j.estaListo,
      );

  List<ResumenJugador> get jugadoresEnCompetencia =>
      jugadores.where((j) => j.participacion.sigueEnCompetencia).toList();

  List<ResumenJugador> get clasificacionOrdenada {
    final copia = List<ResumenJugador>.from(jugadores);
    copia.sort((a, b) {
      final aCompite = a.participacion.sigueEnCompetencia ? 1 : 0;
      final bCompite = b.participacion.sigueEnCompetencia ? 1 : 0;
      if (aCompite != bCompite) return bCompite.compareTo(aCompite);
      final cmpPuntos = b.puntuacion.compareTo(a.puntuacion);
      if (cmpPuntos != 0) return cmpPuntos;
      return b.regionesCompletadas.compareTo(a.regionesCompletadas);
    });
    return copia;
  }

  Map<String, dynamic> toJson() => {
        'codigoSala': codigoSala,
        'miJugadorId': miJugadorId,
        'fase': fase.name,
        'nivelId': nivelId,
        'jugadores': jugadores.map((j) => j.toJson()).toList(),
        'rondaActual': rondaActual,
        'dado1': dado1,
        'dado2': dado2,
        'esperandoTiroDados': esperandoTiroDados,
        'segundosRestantes': segundosRestantes,
        'metaPuntos': metaPuntos,
        'misValoresTablero': {
          for (final e in misValoresTablero.entries) e.key.clave: e.value,
        },
        'miDesglosePuntos': miDesglosePuntos,
        'carreraPorRegion': {
          for (final e in carreraPorRegion.entries) e.key: e.value.toJson(),
        },
        'ganadoresIds': ganadoresIds,
        'motivoFin': motivoFin?.name,
        'mensajeEventoReciente': mensajeEventoReciente,
        'conLimiteTiempo': conLimiteTiempo,
        'tableroVisible': tableroVisible,
      };

  factory EstadoSalaMultijugador.fromJson(Map<String, dynamic> json) {
    final mapaValoresRaw =
        (json['misValoresTablero'] as Map<String, dynamic>?) ?? const {};
    final misValores = <PosicionMapa, int>{};
    for (final entry in mapaValoresRaw.entries) {
      misValores[PosicionMapa.desdeClave(entry.key)] =
          (entry.value as num).toInt();
    }

    final desgloseRaw =
        (json['miDesglosePuntos'] as Map<String, dynamic>?) ?? const {};
    final miDesglose = <String, int>{
      for (final e in desgloseRaw.entries) e.key: (e.value as num).toInt(),
    };

    final carreraRaw =
        (json['carreraPorRegion'] as Map<String, dynamic>?) ?? const {};
    final carrera = <String, EstadoCarreraRegion>{
      for (final e in carreraRaw.entries)
        e.key: EstadoCarreraRegion.fromJson(e.value as Map<String, dynamic>),
    };

    return EstadoSalaMultijugador(
      codigoSala: json['codigoSala'] as String,
      miJugadorId: json['miJugadorId'] as String,
      fase: FaseSala.desdeNombre((json['fase'] as String?) ?? ''),
      nivelId: (json['nivelId'] as String?) ?? 'nivel_1',
      jugadores: ((json['jugadores'] as List<dynamic>?) ?? const [])
          .map((e) => ResumenJugador.fromJson(e as Map<String, dynamic>))
          .toList(),
      rondaActual: (json['rondaActual'] as num?)?.toInt() ?? 0,
      dado1: (json['dado1'] as num?)?.toInt(),
      dado2: (json['dado2'] as num?)?.toInt(),
      esperandoTiroDados: (json['esperandoTiroDados'] as bool?) ?? false,
      segundosRestantes: (json['segundosRestantes'] as num?)?.toInt() ?? 0,
      metaPuntos: (json['metaPuntos'] as num?)?.toInt() ??
          ConstantesMultijugador.metaPuntos2Jugadores,
      misValoresTablero: misValores,
      miDesglosePuntos: miDesglose,
      carreraPorRegion: carrera,
      ganadoresIds: ((json['ganadoresIds'] as List<dynamic>?) ?? const [])
          .map((e) => e.toString())
          .toList(),
      motivoFin:
          MotivoFinPartida.desdeNombreONull(json['motivoFin'] as String?),
      mensajeEventoReciente: json['mensajeEventoReciente'] as String?,
      conLimiteTiempo: (json['conLimiteTiempo'] as bool?) ?? true,
      tableroVisible: (json['tableroVisible'] as bool?) ?? false,
    );
  }
}
