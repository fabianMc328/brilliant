import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'autenticacion/bloc/auth_bloc.dart';
import 'autenticacion/bloc/auth_estado.dart';
import 'casilla_juego.dart';
import 'niveles/catalogo_niveles.dart';
import 'niveles/nivel_definicion.dart';
import 'rankings/infraestructura/servicio_rankings.dart';
import 'rankings/vistas/dialogo_rankings.dart';
import 'region.dart';
import 'tablero.dart';
import 'juego_bloc.dart';
import 'juego_evento.dart';
import 'juego_estado.dart';
import 'widgets/panel_puntuacion.dart';
import 'widgets/banner_instruccion.dart';
import 'widgets/dialogo_como_jugar.dart';
import 'widgets/panel_dados.dart';
import 'widgets/selector_valor_inicial_sheet.dart';

// Pantalla donde se juega la partida.
class PantallaJuego extends StatefulWidget {
  final NivelDefinicion? nivel;

  const PantallaJuego({super.key, this.nivel});

  @override
  State<PantallaJuego> createState() => _PantallaJuegoState();
}

class _PantallaJuegoState extends State<PantallaJuego> {
  late final NivelDefinicion nivelActivo;
  late final Tablero tableroRef;
  late final List<List<Color>> coloresTablero;
  late final List<Coordenada> casillasIniciales;
  bool _dialogoFinMostrado = false;
  int _regionesCompletadasPrevias = 0;
  int _puntosPrevios = 0;
  String? _avisoCelebracionRegion;
  Timer? _timerCelebracion;

  @override
  void dispose() {
    _timerCelebracion?.cancel();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    nivelActivo = widget.nivel ?? CatalogoNiveles.nivel1;
    casillasIniciales = nivelActivo.casillasIniciales;

    tableroRef = nivelActivo.crearTablero();

    coloresTablero = List.generate(7, (fila) {
      return List.generate(7, (columna) {
        final celda = tableroRef.celdas[Coordenada(fila, columna)];
        return celda?.region.tipo.color ?? Colors.grey;
      });
    });

    context
        .read<JuegoBloc>()
        .add(IniciarConfiguracionInicial(casillasIniciales, nivel: nivelActivo));
  }

  void _abrirSelectorValorInicial(
    BuildContext context,
    Coordenada coord,
    JuegoEsperandoValoresIniciales estado,
  ) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SelectorValorInicialSheet(
        valorActual: estado.valoresColocados[coord],
        onNumeroSeleccionado: (numero) {
          context.read<JuegoBloc>().add(ColocarValorInicial(coord, numero));
        },
      ),
    );
  }

  void _mostrarToast(BuildContext context, Offset position, String mensaje) {
    final overlay = Overlay.of(context);
    late OverlayEntry overlayEntry;

    overlayEntry = OverlayEntry(
      builder: (context) {
        final screenWidth = MediaQuery.of(context).size.width;
        double leftPos = position.dx - 110;
        if (leftPos < 10) leftPos = 10;
        if (leftPos + 220 > screenWidth - 10) leftPos = screenWidth - 230;

        return Positioned(
          top: (position.dy - 60).clamp(10, double.infinity),
          left: leftPos,
          child: Material(
            color: Colors.transparent,
            child: Container(
              width: 220,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.85),
                borderRadius: BorderRadius.circular(10),
                boxShadow: const [
                  BoxShadow(
                      color: Colors.black26,
                      blurRadius: 6,
                      offset: Offset(0, 2))
                ],
              ),
              child: Text(
                mensaje,
                style: const TextStyle(
                    color: Colors.white, fontSize: 12, height: 1.2),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        );
      },
    );

    overlay.insert(overlayEntry);
    Future.delayed(const Duration(milliseconds: 1400), () {
      if (overlayEntry.mounted) {
        overlayEntry.remove();
      }
    });
  }

  String? _obtenerApodoAutenticado(BuildContext context) {
    try {
      final authState = context.read<AuthBloc>().state;
      if (authState is AuthAutenticado) {
        return authState.usuario.apodo;
      }
    } catch (_) {}
    return null;
  }

  Future<void> _mostrarDialogoFinSolitario(
    BuildContext context,
    JuegoEnProgreso state,
  ) async {
    final bloc = context.read<JuegoBloc>();
    final apodo = _obtenerApodoAutenticado(context);
    final enPruebas =
        WidgetsBinding.instance.runtimeType.toString().contains('Test');
    if (!enPruebas) {
      ServicioRankings.guardarMejorPuntajePorNivel(
        nivelId: state.nivel.id,
        puntaje: state.puntuacionTotal,
      );
    }
    if (apodo != null && apodo.isNotEmpty && !enPruebas) {
      const ServicioRankings().registrarPuntajeSolitario(
        apodo: apodo,
        puntaje: state.puntuacionTotal,
      );
    }

    await showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: const Row(
            children: [
              Icon(Icons.emoji_events_rounded, color: Colors.amber, size: 28),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  '¡Partida terminada!',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (state.motivoFin != null && state.motivoFin!.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    state.motivoFin!,
                    style: const TextStyle(fontSize: 13.5, color: Colors.black87),
                  ),
                ),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.amber.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.amber.shade200),
                ),
                child: Column(
                  children: [
                    Text(
                      '${state.puntuacionTotal} pts',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                        color: Colors.amber.shade900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Regiones completadas: ${state.regionesCompletadasIds.length}/${state.tablero.regiones.length} · Turnos: ${state.turno}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: Colors.black54,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton.icon(
              key: const Key('boton_ver_rankings_solitario'),
              onPressed: () {
                DialogoRankings.mostrar(context, miApodo: apodo);
              },
              icon: const Icon(Icons.emoji_events_outlined, size: 18),
              label: const Text('Rankings'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                if (context.mounted) {
                  Navigator.of(context).pop();
                }
              },
              child: const Text('Elegir otro tablero'),
            ),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                bloc.add(IniciarNivel(state.nivel));
              },
              icon: const Icon(Icons.replay_rounded, size: 18),
              label: const Text('Volver a jugar'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _confirmarFinalizarPartida(BuildContext context) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        title: const Row(
          children: [
            Icon(Icons.exit_to_app_rounded, color: Colors.orange),
            SizedBox(width: 8),
            Expanded(child: Text('¿Finalizar partida?')),
          ],
        ),
        content: const Text(
          '¿Estás seguro de que quieres salir y finalizar esta partida?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Seguir jugando'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade600,
              foregroundColor: Colors.white,
            ),
            child: const Text('Finalizar partida'),
          ),
        ],
      ),
    );
    if (confirmar == true && context.mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<JuegoBloc, JuegoEstado>(
      listener: (context, state) {
        if (state is JuegoEsperandoValoresIniciales) {
          _dialogoFinMostrado = false;
          _regionesCompletadasPrevias = 0;
          _puntosPrevios = 0;
          _avisoCelebracionRegion = null;
        }
        if (state is JuegoEnProgreso) {
          final nuevasCompletadas = state.regionesCompletadasIds.length;
          if (nuevasCompletadas > _regionesCompletadasPrevias) {
            final deltaPts = state.puntuacionTotal - _puntosPrevios;
            HapticFeedback.mediumImpact();
            _timerCelebracion?.cancel();
            setState(() {
              _avisoCelebracionRegion = deltaPts > 0
                  ? '¡Región completada! +$deltaPts pts'
                  : '¡Región completada!';
            });
            _timerCelebracion = Timer(const Duration(milliseconds: 2200), () {
              if (mounted) {
                setState(() {
                  _avisoCelebracionRegion = null;
                });
              }
            });
          }
          _regionesCompletadasPrevias = nuevasCompletadas;
          _puntosPrevios = state.puntuacionTotal;
        }
        if (state is JuegoEnProgreso &&
            state.partidaTerminada &&
            !_dialogoFinMostrado) {
          _dialogoFinMostrado = true;
          _mostrarDialogoFinSolitario(context, state);
        }
        if (state is JuegoError) {
          showDialog(
            context: context,
            builder: (ctx) => AlertDialog(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20)),
              title: const Row(
                children: [
                  Icon(Icons.warning_amber_rounded,
                      color: Colors.orange, size: 32),
                  SizedBox(width: 12),
                  Text('¡Aviso!',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                ],
              ),
              content: Text(
                state.mensaje,
                style: const TextStyle(fontSize: 16),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Entendido',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          );
        }
      },
      builder: (context, state) {
        if (state is JuegoEnProgreso) {
          return _construirPantallaFase2(context, state);
        }
        return _construirPantallaFase1(context, state);
      },
    );
  }

  // Fase 1: poner los números en las estrellas.
  Widget _construirPantallaFase1(BuildContext context, JuegoEstado state) {
    JuegoEsperandoValoresIniciales? estadoInicial;
    if (state is JuegoEsperandoValoresIniciales) {
      estadoInicial = state;
    } else if (state is JuegoError &&
        state.estadoAnterior is JuegoEsperandoValoresIniciales) {
      estadoInicial = state.estadoAnterior as JuegoEsperandoValoresIniciales;
    }

    final valoresActuales = estadoInicial?.valoresColocados ?? {};
    final bool listoParaAvanzar = estadoInicial?.listosParaAvanzar ?? false;
    final bool requiereConfirmacionSalida = valoresActuales.isNotEmpty;

    return PopScope(
      canPop: !requiereConfirmacionSalida,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && requiereConfirmacionSalida) {
          _confirmarFinalizarPartida(context);
        }
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFEEF2FF),
        appBar: AppBar(
          backgroundColor: const Color(0xFFEEF2FF),
          elevation: 0,
          title: Text(
            'Brilliant - ${nivelActivo.nombre}',
            style: const TextStyle(fontWeight: FontWeight.w900),
          ),
          centerTitle: true,
          leading: Navigator.of(context).canPop()
              ? IconButton(
                  key: const Key('boton_volver_seleccion'),
                  icon: const Icon(Icons.arrow_back),
                  tooltip: 'Elegir otro tablero',
                  onPressed: () {
                    if (requiereConfirmacionSalida) {
                      _confirmarFinalizarPartida(context);
                    } else {
                      Navigator.of(context).pop();
                    }
                  },
                )
              : null,
        actions: [
          IconButton(
            key: const Key('boton_como_jugar_fase1'),
            tooltip: '¿Cómo jugar?',
            icon: const Icon(Icons.help_outline_rounded),
            onPressed: () => DialogoComoJugar.mostrar(context),
          ),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final esPantallaBaja = constraints.maxHeight < 560;

            final contenido = Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14.0, vertical: 6.0),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(16),
                      border:
                          Border.all(color: Colors.blue.shade100, width: 1.5),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.lightbulb_outline,
                            color: Colors.blue.shade700, size: 24),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Fase 1 (Inicialización): Toca las estrellas para colocar los números iniciales (anclas) del 1 al 6 sin repetirlos.',
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.blue.shade900,
                              fontWeight: FontWeight.w600,
                              height: 1.25,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  flex: esPantallaBaja ? 0 : 1,
                  child: Center(
                    child: SizedBox(
                      width: esPantallaBaja ? 280 : null,
                      height: esPantallaBaja ? 280 : null,
                      child: AspectRatio(
                        aspectRatio: 1,
                        child: Container(
                          margin: const EdgeInsets.symmetric(
                              horizontal: 14.0, vertical: 4.0),
                          padding: const EdgeInsets.all(7.0),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                Color(0xFF1E293B),
                                Color(0xFF0F172A),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: const Color(0xFF334155),
                              width: 2.2,
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0xFF020617),
                                offset: Offset(0, 4),
                                blurRadius: 0,
                              ),
                              BoxShadow(
                                color: Color(0x33000000),
                                blurRadius: 12,
                                offset: Offset(0, 7),
                              ),
                            ],
                          ),
                          child: GridView.builder(
                            physics: const NeverScrollableScrollPhysics(),
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 7,
                              crossAxisSpacing: 4.5,
                              mainAxisSpacing: 4.5,
                            ),
                            itemCount: 49,
                            itemBuilder: (context, index) {
                              final fila = index ~/ 7;
                              final columna = index % 7;
                              final coord = Coordenada(fila, columna);
                              final celdaRef = tableroRef.celdas[coord];
                              final regionId = celdaRef?.region.id;
                              final bordeSup = fila > 0 &&
                                  tableroRef
                                          .celdas[Coordenada(fila - 1, columna)]
                                          ?.region
                                          .id !=
                                      regionId;
                              final bordeInf = fila < 6 &&
                                  tableroRef
                                          .celdas[Coordenada(fila + 1, columna)]
                                          ?.region
                                          .id !=
                                      regionId;
                              final bordeIzq = columna > 0 &&
                                  tableroRef
                                          .celdas[Coordenada(fila, columna - 1)]
                                          ?.region
                                          .id !=
                                      regionId;
                              final bordeDer = columna < 6 &&
                                  tableroRef
                                          .celdas[Coordenada(fila, columna + 1)]
                                          ?.region
                                          .id !=
                                      regionId;
                              final esInicial =
                                  casillasIniciales.contains(coord);
                              final valor = valoresActuales[coord];

                              Widget? iconoEstrella;
                              if (esInicial && valor == null) {
                                iconoEstrella = const FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Icon(
                                    Icons.star_rounded,
                                    color: Colors.white70,
                                    size: 24,
                                  ),
                                );
                              }

                              return GestureDetector(
                                key: ValueKey('casilla_${fila}_$columna'),
                                onTapDown: (details) {
                                  if (esInicial && estadoInicial != null) {
                                    HapticFeedback.selectionClick();
                                    _abrirSelectorValorInicial(
                                        context, coord, estadoInicial);
                                  } else if (!esInicial) {
                                    _mostrarToast(
                                      context,
                                      details.globalPosition,
                                      'Casilla no habilitada aún. Toca una estrella.',
                                    );
                                  }
                                },
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    CasillaJuego(
                                      colorBase: coloresTablero[fila][columna],
                                      estado: valor != null
                                          ? EstadoCasilla.usado
                                          : EstadoCasilla.sinUsar,
                                      valor: valor,
                                      bordeSuperiorRegion: bordeSup,
                                      bordeInferiorRegion: bordeInf,
                                      bordeIzquierdoRegion: bordeIzq,
                                      bordeDerechoRegion: bordeDer,
                                    ),
                                    if (iconoEstrella != null) iconoEstrella,
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14.0, vertical: 8.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          ElevatedButton.icon(
                            key: const Key('boton_limpiar'),
                            onPressed: valoresActuales.isNotEmpty
                                ? () => context
                                    .read<JuegoBloc>()
                                    .add(LimpiarValoresIniciales())
                                : null,
                            icon: const Icon(Icons.delete_outline, size: 18),
                            label: const Text('Limpiar'),
                            style: ElevatedButton.styleFrom(
                              foregroundColor: Colors.red.shade700,
                              backgroundColor: Colors.red.shade50,
                              elevation: 0,
                              side: BorderSide(
                                  color: Colors.red.shade200, width: 1.5),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12)),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 8),
                            ),
                          ),
                          ElevatedButton.icon(
                            key: const Key('boton_aleatorio'),
                            onPressed: () => context
                                .read<JuegoBloc>()
                                .add(LlenarValoresAleatorios()),
                            icon: const Icon(Icons.casino, size: 18),
                            label: const Text('Qué flojera, acomódalos tú'),
                            style: ElevatedButton.styleFrom(
                              foregroundColor: Colors.deepPurple.shade700,
                              backgroundColor: Colors.deepPurple.shade50,
                              elevation: 0,
                              side: BorderSide(
                                  color: Colors.deepPurple.shade200,
                                  width: 1.5),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12)),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 8),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ElevatedButton.icon(
                        key: const Key('boton_comenzar_nivel'),
                        onPressed: listoParaAvanzar
                            ? () =>
                                context.read<JuegoBloc>().add(AvanzarJuego())
                            : null,
                        icon: const Icon(Icons.play_arrow),
                        label: const Text('Comenzar Nivel'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue.shade700,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 28, vertical: 12),
                          textStyle: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );

            return SingleChildScrollView(
              physics: esPantallaBaja
                  ? const AlwaysScrollableScrollPhysics()
                  : const NeverScrollableScrollPhysics(),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: IntrinsicHeight(child: contenido),
              ),
            );
          },
        ),
      ),
      ),
    );
  }

  // Fase 2: dados y anclas.
  Widget _construirPantallaFase2(BuildContext context, JuegoEnProgreso state) {
    final bool enCurso = !state.partidaTerminada;

    return PopScope(
      canPop: !enCurso,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && enCurso) {
          _confirmarFinalizarPartida(context);
        }
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFEEF2FF),
        appBar: AppBar(
          backgroundColor: const Color(0xFFEEF2FF),
          elevation: 0,
          title: Text(
            'Brilliant - ${nivelActivo.nombre}',
            style: const TextStyle(fontWeight: FontWeight.w900),
          ),
          centerTitle: true,
          leading: Navigator.of(context).canPop()
              ? IconButton(
                  key: const Key('boton_volver_seleccion'),
                  icon: const Icon(Icons.arrow_back),
                  tooltip: 'Elegir otro tablero',
                  onPressed: () {
                    if (enCurso) {
                      _confirmarFinalizarPartida(context);
                    } else {
                      Navigator.of(context).pop();
                    }
                  },
                )
              : null,
        actions: [
          IconButton(
            key: const Key('boton_como_jugar_fase2'),
            tooltip: '¿Cómo jugar?',
            icon: const Icon(Icons.help_outline_rounded),
            onPressed: () => DialogoComoJugar.mostrar(context),
          ),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final esPantallaBaja = constraints.maxHeight < 560;

            final contenido = Column(
              children: [
                // Puntos y turno
                PanelPuntuacion(state: state),

                // Mensaje de ayuda
                BannerInstruccion(state: state),

                if (_avisoCelebracionRegion != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16.0, vertical: 2.0),
                    child: Container(
                      key: const Key('aviso_celebracion_region_solitario'),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.amber.shade100,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.amber.shade400),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.auto_awesome_rounded,
                              size: 16, color: Colors.amber.shade900),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              _avisoCelebracionRegion!,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                                color: Colors.amber.shade900,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                // Tablero 7x7
                Expanded(
                  flex: esPantallaBaja ? 0 : 1,
                  child: Center(
                    child: SizedBox(
                      width: esPantallaBaja ? 290 : null,
                      height: esPantallaBaja ? 290 : null,
                      child: AspectRatio(
                        aspectRatio: 1,
                        child: Container(
                          margin: const EdgeInsets.symmetric(
                              horizontal: 14.0, vertical: 4.0),
                          padding: const EdgeInsets.all(7.0),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                Color(0xFF1E293B),
                                Color(0xFF0F172A),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: const Color(0xFF334155),
                              width: 2.2,
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0xFF020617),
                                offset: Offset(0, 4),
                                blurRadius: 0,
                              ),
                              BoxShadow(
                                color: Color(0x33000000),
                                blurRadius: 12,
                                offset: Offset(0, 7),
                              ),
                            ],
                          ),
                          child: GridView.builder(
                            physics: const NeverScrollableScrollPhysics(),
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 7,
                              crossAxisSpacing: 4.5,
                              mainAxisSpacing: 4.5,
                            ),
                            itemCount: 49,
                            itemBuilder: (context, index) {
                              final fila = index ~/ 7;
                              final columna = index % 7;
                              final coord = Coordenada(fila, columna);
                              final celda = state.tablero.celdas[coord];
                              final regionId = celda?.region.id;
                              final bordeSup = fila > 0 &&
                                  state.tablero
                                          .celdas[Coordenada(fila - 1, columna)]
                                          ?.region
                                          .id !=
                                      regionId;
                              final bordeInf = fila < 6 &&
                                  state.tablero
                                          .celdas[Coordenada(fila + 1, columna)]
                                          ?.region
                                          .id !=
                                      regionId;
                              final bordeIzq = columna > 0 &&
                                  state.tablero
                                          .celdas[Coordenada(fila, columna - 1)]
                                          ?.region
                                          .id !=
                                      regionId;
                              final bordeDer = columna < 6 &&
                                  state.tablero
                                          .celdas[Coordenada(fila, columna + 1)]
                                          ?.region
                                          .id !=
                                      regionId;

                              final colorBase = celda?.region.tipo.color ??
                                  coloresTablero[fila][columna];
                              final valor = celda?.valor;
                              final bool esAnclaSeleccionada =
                                  coord == state.anclaSeleccionada;
                              final bool esAnclaElegible =
                                  state.anclasElegibles.contains(coord) &&
                                      state.anclaSeleccionada == null &&
                                      state.indiceDadoSeleccionado == null;
                              final bool esLugarValido =
                                  state.casillasValidas.contains(coord);

                              final bool regionCompleta = celda != null &&
                                  state.tablero.esRegionCompleta(celda.region);
                              final estadoCasilla =
                                  celda == null || celda.estaVacia
                                      ? EstadoCasilla.sinUsar
                                      : (regionCompleta
                                          ? EstadoCasilla.puntuado
                                          : EstadoCasilla.usado);

                              return GestureDetector(
                                key: ValueKey('casilla_${fila}_$columna'),
                                onTapDown: (details) {
                                  if (state.partidaTerminada) return;
                                  if (state.debeTirarDados) {
                                    _mostrarToast(
                                      context,
                                      details.globalPosition,
                                      'Presiona "Tirar Dados Obligatorio" para avanzar de turno.',
                                    );
                                  } else if (esLugarValido) {
                                    HapticFeedback.lightImpact();
                                    context
                                        .read<JuegoBloc>()
                                        .add(ColocarNumero(coord));
                                  } else if (state.anclasElegibles
                                      .contains(coord)) {
                                    HapticFeedback.selectionClick();
                                    if (esAnclaSeleccionada) {
                                      context
                                          .read<JuegoBloc>()
                                          .add(DeseleccionarAncla());
                                    } else {
                                      context
                                          .read<JuegoBloc>()
                                          .add(SeleccionarAncla(coord));
                                    }
                                  } else if (celda != null && !celda.estaVacia) {
                                    _mostrarToast(
                                      context,
                                      details.globalPosition,
                                      'Esta ancla tiene valor $valor. Los dados salieron con ${state.dado1} y ${state.dado2}.',
                                    );
                                  } else {
                                    if (state.anclaSeleccionada == null &&
                                        state.indiceDadoSeleccionado == null) {
                                      _mostrarToast(
                                        context,
                                        details.globalPosition,
                                        'Primero toca un dado o un ancla con valor ${state.dado1} o ${state.dado2}.',
                                      );
                                    } else {
                                      _mostrarToast(
                                        context,
                                        details.globalPosition,
                                        'Casilla no válida según las reglas de la región.',
                                      );
                                    }
                                  }
                                },
                                child: CasillaJuego(
                                  colorBase: colorBase,
                                  estado: estadoCasilla,
                                  valor: valor,
                                  esAnclaSeleccionada: esAnclaSeleccionada,
                                  esAnclaElegible: esAnclaElegible,
                                  esLugarValido: esLugarValido,
                                  valorPreview:
                                      esLugarValido ? state.numeroAColocar : null,
                                  tieneEstrella: nivelActivo.casillasIniciales.contains(coord),
                                  bordeSuperiorRegion: bordeSup,
                                  bordeInferiorRegion: bordeInf,
                                  bordeIzquierdoRegion: bordeIzq,
                                  bordeDerechoRegion: bordeDer,
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                // Dados y botones
                PanelDados(
                  state: state,
                  onTirarDados: () =>
                      context.read<JuegoBloc>().add(TirarDados()),
                  onCancelarAncla: () =>
                      context.read<JuegoBloc>().add(DeseleccionarAncla()),
                  onPasarTurno: () =>
                      context.read<JuegoBloc>().add(PasarTurno()),
                  onSeleccionarDado: (indice, valor) => context
                      .read<JuegoBloc>()
                      .add(SeleccionarDado(indiceDado: indice, valor: valor)),
                ),
              ],
            );

            return SingleChildScrollView(
              physics: esPantallaBaja
                  ? const AlwaysScrollableScrollPhysics()
                  : const NeverScrollableScrollPhysics(),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: IntrinsicHeight(child: contenido),
              ),
            );
          },
        ),
      ),
      ),
    );
  }
}
