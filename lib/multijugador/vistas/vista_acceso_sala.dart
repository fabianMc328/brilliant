import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../niveles/catalogo_niveles.dart';
import '../bloc/lobby_bloc.dart';
import '../bloc/lobby_evento.dart';
import '../constantes_multijugador.dart';
import '../infraestructura/descubridor_servidor_local.dart';
import '../widgets/dialogo_selector_mapa_multijugador.dart';
import '../widgets/miniatura_mapa_multijugador.dart';

/// Formulario responsivo para crear sala o unirse mediante código usando el apodo
/// fijo de la cuenta autenticada al conectarse a `servidorBrilliant`.
class VistaAccesoSala extends StatefulWidget {
  final String urlServidorActual;
  final String? mensajeError;
  final String? apodoInicial;
  final Future<String?> Function()? buscadorServidor;
  final bool estaCargando;
  final String? descripcionCarga;

  const VistaAccesoSala({
    super.key,
    required this.urlServidorActual,
    this.mensajeError,
    this.apodoInicial,
    this.buscadorServidor,
    this.estaCargando = false,
    this.descripcionCarga,
  });

  @override
  State<VistaAccesoSala> createState() => _VistaAccesoSalaState();
}

class _VistaAccesoSalaState extends State<VistaAccesoSala> {
  static const String _claveUrlGuardada = 'brilliant_url_servidor_multi_v1';

  final TextEditingController _codigoCtrl = TextEditingController();
  late String _urlServidor;
  String _nivelInicialSeleccionado = 'nivel_1';
  bool _conLimiteTiempo = true;
  bool _tableroVisible = false;
  bool _buscandoServidor = false;
  bool? _servidorDetectadoConExito;

  String get _apodoJugador => widget.apodoInicial?.trim() ?? '';

  @override
  void initState() {
    super.initState();
    _urlServidor = widget.urlServidorActual;
    if (widget.buscadorServidor != null || !_enPruebasWidget) {
      _buscandoServidor = true;
    }
    _inicializarConexion();
  }

  bool get _enPruebasWidget =>
      WidgetsBinding.instance.runtimeType.toString().contains('Test');

  Future<void> _inicializarConexion() async {
    final urlVerificada = await _cargarYVerificarUrlGuardada();
    if (!mounted) return;
    if (urlVerificada != null) {
      setState(() {
        _urlServidor = urlVerificada;
        _buscandoServidor = false;
        _servidorDetectadoConExito = true;
      });
      context.read<LobbyBloc>().add(CambiarUrlServidorLobby(urlVerificada));
      return;
    }
    if (widget.buscadorServidor != null || !_enPruebasWidget) {
      await _buscarServidorAutomaticamente(silencioso: true, forzar: true);
    }
  }

  @override
  void didUpdateWidget(covariant VistaAccesoSala oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.urlServidorActual != oldWidget.urlServidorActual &&
        widget.urlServidorActual.isNotEmpty) {
      _urlServidor = widget.urlServidorActual;
    }
  }

  Future<String?> _cargarYVerificarUrlGuardada() async {
    if (_enPruebasWidget) return null;
    try {
      final prefs = await SharedPreferences.getInstance();
      final guardada = prefs.getString(_claveUrlGuardada)?.trim();
      if (guardada != null && guardada.isNotEmpty) {
        if (kIsWeb && !guardada.startsWith('wss://')) {
          return null;
        }
        final activa =
            await DescubridorServidorLocal.verificarServidorActivo(guardada);
        if (activa) return guardada;
      }
    } catch (_) {}
    return null;
  }

  Future<void> _guardarUrl(String url) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_claveUrlGuardada, url);
    } catch (_) {}
  }

  Future<void> _buscarServidorAutomaticamente({
    bool silencioso = false,
    bool forzar = false,
    bool incluirNube = true,
  }) async {
    if (_buscandoServidor && !forzar) return;
    setState(() {
      _buscandoServidor = true;
      _servidorDetectadoConExito = null;
    });

    final encontrada = widget.buscadorServidor != null
        ? await widget.buscadorServidor!()
        : await DescubridorServidorLocal.buscarServidorEnRed(
            incluirNube: incluirNube,
          );

    if (!mounted) return;
    if (encontrada != null && encontrada.isNotEmpty) {
      setState(() {
        _buscandoServidor = false;
        _urlServidor = encontrada;
        _servidorDetectadoConExito = true;
      });
      context.read<LobbyBloc>().add(CambiarUrlServidorLobby(encontrada));
      _guardarUrl(encontrada);
    } else {
      setState(() {
        _buscandoServidor = false;
        _servidorDetectadoConExito = false;
      });
    }
  }

  @override
  void dispose() {
    _codigoCtrl.dispose();
    super.dispose();
  }

  Future<void> _aplicarUrlYEjecutar(VoidCallback accion) async {
    if (widget.estaCargando) return;
    final esDispositivoIo = !kIsWeb && !_enPruebasWidget;

    final esNube = _urlServidor.startsWith('wss://');
    if (esDispositivoIo &&
        !esNube &&
        (_urlServidor.isEmpty ||
            _urlServidor.contains('localhost') ||
            _servidorDetectadoConExito != true)) {
      await _buscarServidorAutomaticamente(silencioso: true, forzar: true);
      if (!mounted) return;
    }

    if (_urlServidor.isNotEmpty) {
      context.read<LobbyBloc>().add(CambiarUrlServidorLobby(_urlServidor));
      _guardarUrl(_urlServidor);
    }
    accion();
  }

  void _enviarCrearSala() {
    _aplicarUrlYEjecutar(() {
      context.read<LobbyBloc>().add(
            SolicitarCrearSala(
              apodo: _apodoJugador,
              nivelId: _nivelInicialSeleccionado,
              conLimiteTiempo: _conLimiteTiempo,
              tableroVisible: _tableroVisible,
            ),
          );
    });
  }

  Future<void> _mostrarVentanaInfoOpcion({
    required String titulo,
    required String descripcion,
    required IconData icono,
  }) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        key: const Key('dialogo_info_opcion_sala'),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        title: Row(
          children: [
            Icon(icono, color: Colors.blue.shade700, size: 24),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                titulo,
                style: const TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          descripcion,
          style: const TextStyle(
            fontSize: 14,
            height: 1.35,
            color: Color(0xFF1E293B),
          ),
        ),
        actions: [
          ElevatedButton(
            key: const Key('boton_cerrar_info_opcion'),
            onPressed: () => Navigator.of(ctx).pop(),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue.shade700,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text('Entendido'),
          ),
        ],
      ),
    );
  }

  Widget _construirMarcadorOpcionSala({
    required Key keyContenedor,
    required Key keyCheckbox,
    required Key keyBotonInfo,
    required String titulo,
    required String descripcionVentana,
    required IconData icono,
    required bool valor,
    required ValueChanged<bool> onChanged,
  }) {
    return Container(
      key: keyContenedor,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
      decoration: BoxDecoration(
        color: valor
            ? Colors.blue.shade50.withValues(alpha: 0.7)
            : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: valor ? Colors.blue.shade300 : Colors.blueGrey.shade200,
          width: 1.1,
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 22,
            height: 22,
            child: Checkbox(
              key: keyCheckbox,
              value: valor,
              visualDensity: VisualDensity.compact,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              activeColor: Colors.blue.shade700,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(5),
              ),
              onChanged: widget.estaCargando
                  ? null
                  : (nuevo) {
                      if (nuevo != null) {
                        HapticFeedback.selectionClick();
                        onChanged(nuevo);
                      }
                    },
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: InkWell(
              key: keyBotonInfo,
              borderRadius: BorderRadius.circular(8),
              onTap: () => _mostrarVentanaInfoOpcion(
                titulo: titulo,
                descripcion: descripcionVentana,
                icono: icono,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  children: [
                    Icon(
                      icono,
                      size: 15,
                      color: valor
                          ? Colors.blue.shade700
                          : Colors.blueGrey.shade600,
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        titulo,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: valor
                              ? const Color(0xFF0F172A)
                              : Colors.blueGrey.shade800,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.help_outline_rounded,
                      size: 15,
                      color: Colors.blue.shade600,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _enviarUnirseASala() {
    _aplicarUrlYEjecutar(() {
      context.read<LobbyBloc>().add(
            SolicitarUnirseASala(
              codigoSala: _codigoCtrl.text.trim().toUpperCase(),
              apodo: _apodoJugador,
            ),
          );
    });
  }

  String _extraerIpServidor(String url) {
    final uri = Uri.tryParse(url);
    if (uri != null && uri.host.isNotEmpty) {
      return uri.host;
    }
    return url
        .replaceFirst(RegExp(r'^wss?://'), '')
        .split(':')
        .first;
  }

  Future<void> _abrirSelectorMapa() async {
    final elegido = await DialogoSelectorMapaMultijugador.mostrar(
      context,
      nivelActualId: _nivelInicialSeleccionado,
    );
    if (elegido != null && mounted) {
      setState(() => _nivelInicialSeleccionado = elegido);
    }
  }

  String _normalizarEntradaServidor(String entrada) {
    final limpia = entrada.trim();
    if (limpia.isEmpty) return '';
    if (limpia.startsWith('ws://') || limpia.startsWith('wss://')) {
      return limpia;
    }
    if (limpia.startsWith('https://')) {
      return 'wss://${limpia.substring(8)}';
    }
    if (limpia.startsWith('http://')) {
      return 'ws://${limpia.substring(7)}';
    }
    if (limpia.contains('.onrender.com') ||
        limpia.contains('.up.railway.app') ||
        limpia.contains('.fly.dev') ||
        limpia.contains('.koyeb.app')) {
      return 'wss://$limpia';
    }
    return limpia.contains(':')
        ? 'ws://$limpia'
        : 'ws://$limpia:${ConstantesMultijugador.puertoServidorPorDefecto}';
  }

  Future<void> _abrirConfigurarServidor() async {
    final ctrl = TextEditingController(text: _urlServidor);
    final resultado = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Row(
          children: [
            Icon(Icons.cloud_outlined, color: Colors.blue),
            SizedBox(width: 8),
            Expanded(child: Text('Servidor Multijugador')),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Pega la URL de Render (ej. https://tu-servidor.onrender.com) o la IP manual de otra red:',
              style: TextStyle(fontSize: 12.5, color: Colors.black87),
            ),
            const SizedBox(height: 10),
            TextField(
              key: const Key('campo_url_servidor_modal'),
              controller: ctrl,
              keyboardType: TextInputType.url,
              decoration: InputDecoration(
                hintText: 'https://servidor-brilliant.onrender.com',
                isDense: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              _buscarServidorAutomaticamente(
                silencioso: false,
                forzar: true,
                incluirNube: false,
              );
            },
            child: const Text('Buscar en Wi-Fi'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            key: const Key('boton_guardar_servidor_modal'),
            onPressed: () => Navigator.of(ctx).pop(ctrl.text),
            child: const Text('Usar servidor'),
          ),
        ],
      ),
    );
    ctrl.dispose();

    if (resultado == null || !mounted) return;
    final urlNormalizada = _normalizarEntradaServidor(resultado);
    if (urlNormalizada.isEmpty) return;

    setState(() {
      _urlServidor = urlNormalizada;
      _servidorDetectadoConExito = true;
      _buscandoServidor = false;
    });
    context.read<LobbyBloc>().add(CambiarUrlServidorLobby(urlNormalizada));
    _guardarUrl(urlNormalizada);
  }

  @override
  Widget build(BuildContext context) {
    final nivelSeleccionado = CatalogoNiveles.porId(_nivelInicialSeleccionado);
    final ipVisible = _extraerIpServidor(_urlServidor);

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.estaCargando) ...[
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.blue.shade200),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              widget.descripcionCarga ??
                                  'Conectando con el servidor...',
                              style: TextStyle(
                                color: Colors.blue.shade900,
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
              if (widget.mensajeError != null) ...[
                Container(
                  key: const Key('alerta_error_lobby'),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.red.shade300),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.error_outline_rounded,
                        color: Colors.red.shade700,
                        size: 22,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          widget.mensajeError!,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.red.shade900,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],

              // 1. Apodo fijo del jugador (vinculado a su cuenta)
              Container(
                key: const Key('tarjeta_apodo_fijo'),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.blueGrey.shade100),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: const Color(0xFF2563EB).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.verified_user_outlined,
                        color: Color(0xFF2563EB),
                        size: 19,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Tu Nombre de Jugador',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Colors.blueGrey.shade600,
                            ),
                          ),
                          Text(
                            _apodoJugador.isNotEmpty
                                ? _apodoJugador
                                : 'Sin cuenta activa',
                            key: const Key('texto_apodo_multijugador'),
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          Text(
                            'Se usa el apodo de tu cuenta en todos los modos',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: Colors.blueGrey.shade500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.lock_outline_rounded,
                      size: 17,
                      color: Colors.blueGrey.shade400,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),

              // 2. Crear Sala
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.blueGrey.shade100),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Crear Sala (2 a 6 Jugadores)',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      'Elige el mapa inicial que jugarán todos y comparte el código.',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: Colors.blueGrey.shade600,
                      ),
                    ),
                    const SizedBox(height: 5),
                    InkWell(
                      key: const Key('boton_seleccionar_mapa_crear'),
                      onTap: _abrirSelectorMapa,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Colors.blue.shade200,
                            width: 1.2,
                          ),
                        ),
                        child: Row(
                          children: [
                            MiniaturaMapaMultijugador(
                              nivel: nivelSeleccionado,
                              tamano: 40,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Seleccionar mapa',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w900,
                                      color: Color(0xFF0F172A),
                                    ),
                                  ),
                                  Text(
                                    '${nivelSeleccionado.nombre} • ${nivelSeleccionado.dificultad}',
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.blue.shade700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              Icons.grid_view_rounded,
                              color: Colors.blue.shade700,
                              size: 19,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 5),
                    _construirMarcadorOpcionSala(
                      keyContenedor:
                          const Key('opcion_config_limite_tiempo_crear'),
                      keyCheckbox: const Key('checkbox_limite_tiempo_crear'),
                      keyBotonInfo: const Key('boton_info_limite_tiempo'),
                      titulo: 'Límite de tiempo por ronda',
                      descripcionVentana:
                          'Al activar esta casilla los jugadores tendrán un límite de 60 segundos para hacer su jugada.',
                      icono: Icons.timer_outlined,
                      valor: _conLimiteTiempo,
                      onChanged: (v) => setState(() => _conLimiteTiempo = v),
                    ),
                    const SizedBox(height: 4),
                    _construirMarcadorOpcionSala(
                      keyContenedor:
                          const Key('opcion_config_tablero_visible_crear'),
                      keyCheckbox: const Key('checkbox_tablero_visible_crear'),
                      keyBotonInfo: const Key('boton_info_tablero_visible'),
                      titulo: 'Tablero visible',
                      descripcionVentana:
                          'Al activar esta casilla tú y los demás jugadores podrán visualizar sus tableros en partida.',
                      icono: Icons.visibility_outlined,
                      valor: _tableroVisible,
                      onChanged: (v) => setState(() => _tableroVisible = v),
                    ),
                    const SizedBox(height: 6),
                    ElevatedButton.icon(
                      key: const Key('boton_crear_sala'),
                      onPressed: widget.estaCargando ? null : _enviarCrearSala,
                      icon: const Icon(
                        Icons.add_circle_outline_rounded,
                        size: 17,
                      ),
                      label: const Text('Crear Sala Nueva'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue.shade700,
                        foregroundColor: Colors.white,
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),

              // 3. Unirse con Código
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: Colors.blueGrey.shade100),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Unirse con Código de Invitación',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      key: const Key('campo_codigo_invitacion'),
                      controller: _codigoCtrl,
                      maxLength: ConstantesMultijugador.longitudCodigoSala,
                      textCapitalization: TextCapitalization.characters,
                      textInputAction: TextInputAction.done,
                      inputFormatters: [
                        FilteringTextInputFormatter.deny(RegExp(r'\s')),
                      ],
                      onSubmitted: (_) => _enviarUnirseASala(),
                      decoration: InputDecoration(
                        hintText: 'Código de 6 letras (ej. K7M4P9)',
                        counterText: '',
                        prefixIcon: const Icon(Icons.vpn_key_outlined),
                        isDense: true,
                        filled: true,
                        fillColor: Colors.grey.shade50,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    ElevatedButton.icon(
                      key: const Key('boton_unirse_sala'),
                      onPressed:
                          widget.estaCargando ? null : _enviarUnirseASala,
                      icon: const Icon(Icons.login_rounded, size: 18),
                      label: const Text('Entrar a la Sala'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF059669),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),

              // 4. Estado automático de conexión al servidor
              InkWell(
                key: const Key('estado_busqueda_servidor'),
                onTap: _buscandoServidor
                    ? null
                    : () => _buscarServidorAutomaticamente(silencioso: false),
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: _buscandoServidor
                        ? Colors.blue.shade50
                        : (_servidorDetectadoConExito == false
                            ? Colors.amber.shade50
                            : const Color(0xFFD1FAE5)),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: _buscandoServidor
                          ? Colors.blue.shade200
                          : (_servidorDetectadoConExito == false
                              ? Colors.amber.shade300
                              : const Color(0xFF34D399)),
                    ),
                  ),
                  child: Row(
                    children: [
                      if (_buscandoServidor)
                        const SizedBox(
                          width: 15,
                          height: 15,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      else
                        Icon(
                          _servidorDetectadoConExito == false
                              ? Icons.wifi_find_rounded
                              : Icons.wifi_tethering_rounded,
                          size: 18,
                          color: _servidorDetectadoConExito == false
                              ? Colors.amber.shade900
                              : const Color(0xFF065F46),
                        ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _buscandoServidor
                              ? 'Conectando con el servidor...'
                              : (_servidorDetectadoConExito == false
                                  ? 'No se encontró servidor en la red • Toca para reintentar'
                                  : 'Conectado al servidor: $ipVisible'),
                          key: const Key('texto_conectado_servidor'),
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: _buscandoServidor
                                ? Colors.blue.shade900
                                : (_servidorDetectadoConExito == false
                                    ? Colors.amber.shade900
                                    : const Color(0xFF065F46)),
                          ),
                        ),
                      ),
                      if (!_buscandoServidor) ...[
                        Icon(
                          Icons.refresh_rounded,
                          size: 17,
                          color: _servidorDetectadoConExito == false
                              ? Colors.amber.shade900
                              : const Color(0xFF065F46),
                        ),
                        const SizedBox(width: 6),
                        IconButton(
                          key: const Key('boton_servidor_nube'),
                          tooltip: 'Servidor en la nube (Render) / IP',
                          onPressed: _abrirConfigurarServidor,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: 28,
                            minHeight: 28,
                          ),
                          icon: Icon(
                            Icons.cloud_outlined,
                            size: 18,
                            color: _servidorDetectadoConExito == false
                                ? Colors.amber.shade900
                                : const Color(0xFF065F46),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
