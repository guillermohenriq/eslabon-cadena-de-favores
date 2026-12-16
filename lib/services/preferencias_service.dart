import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/categoria_favor.dart';

/// Datos locales guardados con SharedPreferences:
/// tema de la app, avisos activados, filtros favoritos y último correo.
///
/// Es un singleton porque se usa en varias pantallas y debe
/// inicializarse una sola vez en `main()`.
class PreferenciasService {
  PreferenciasService._();

  static final PreferenciasService instancia = PreferenciasService._();

  static const _claveModoTema = 'modo_tema';
  static const _claveNotificaciones = 'notificaciones_activas';
  static const _claveTemaZona = 'tema_zona_push';
  static const _claveZonaFiltro = 'filtro_zona';
  static const _claveCategoriaFiltro = 'filtro_categoria';
  static const _claveUltimoEmail = 'ultimo_email';

  SharedPreferences? _prefs;

  /// La app escucha este valor para cambiar de tema al instante.
  final ValueNotifier<ThemeMode> modoTema = ValueNotifier(ThemeMode.system);

  Future<void> inicializar() async {
    try {
      _prefs = await SharedPreferences.getInstance();
      final guardado = _prefs!.getString(_claveModoTema);
      modoTema.value = ThemeMode.values.firstWhere(
        (m) => m.name == guardado,
        orElse: () => ThemeMode.system,
      );
    } catch (e) {
      // Si falla el almacenamiento local, la app sigue con valores por defecto.
      debugPrint('No se pudieron cargar las preferencias: $e');
    }
  }

  // ---------- Tema ----------

  Future<void> cambiarModoTema(ThemeMode modo) async {
    modoTema.value = modo;
    await _prefs?.setString(_claveModoTema, modo.name);
  }

  // ---------- Notificaciones ----------

  bool get notificacionesActivas =>
      _prefs?.getBool(_claveNotificaciones) ?? true;

  Future<void> cambiarNotificaciones(bool activas) async {
    await _prefs?.setBool(_claveNotificaciones, activas);
  }

  /// Tema de Firebase al que está suscrito este dispositivo por su zona.
  String? get temaZona => _prefs?.getString(_claveTemaZona);

  Future<void> guardarTemaZona(String? tema) async {
    tema == null
        ? await _prefs?.remove(_claveTemaZona)
        : await _prefs?.setString(_claveTemaZona, tema);
  }

  // ---------- Filtros de la pantalla Explorar ----------

  String? get zonaFiltro => _prefs?.getString(_claveZonaFiltro);

  CategoriaFavor? get categoriaFiltro {
    final nombre = _prefs?.getString(_claveCategoriaFiltro);
    return nombre == null ? null : CategoriaFavor.desdeNombre(nombre);
  }

  Future<void> guardarFiltros({String? zona, CategoriaFavor? categoria}) async {
    final prefs = _prefs;
    if (prefs == null) return;
    zona == null
        ? await prefs.remove(_claveZonaFiltro)
        : await prefs.setString(_claveZonaFiltro, zona);
    categoria == null
        ? await prefs.remove(_claveCategoriaFiltro)
        : await prefs.setString(_claveCategoriaFiltro, categoria.name);
  }

  // ---------- Inicio de sesión ----------

  String? get ultimoEmail => _prefs?.getString(_claveUltimoEmail);

  Future<void> guardarUltimoEmail(String email) async {
    await _prefs?.setString(_claveUltimoEmail, email.trim());
  }
}
