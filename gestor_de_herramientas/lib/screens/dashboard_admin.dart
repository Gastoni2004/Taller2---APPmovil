import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:gestor_de_herramientas/app_theme.dart';

class DashboardAdmin extends StatefulWidget {
  const DashboardAdmin({super.key});

  @override
  State<DashboardAdmin> createState() => _DashboardAdminState();
}

class _DashboardAdminState extends State<DashboardAdmin> {
  bool _cargando = true;
  String? _error;
  List<QueryDocumentSnapshot<Map<String, dynamic>>> _usuarios = [];
  List<QueryDocumentSnapshot<Map<String, dynamic>>> _reportes = [];
  List<QueryDocumentSnapshot<Map<String, dynamic>>> _herramientas = [];
  List<QueryDocumentSnapshot<Map<String, dynamic>>> _enUso = [];
  List<QueryDocumentSnapshot<Map<String, dynamic>>> _historial = [];

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    setState(() {
      _cargando = true;
      _error = null;
    });

    try {
      final db = FirebaseFirestore.instance;
      final datos = await Future.wait([
        db.collection('usuarios').get(),
        db.collection('reportes').get(),
        db.collection('herramientas_catalogo').get(),
        db.collection('herramientas_en_uso').get(),
        db.collection('historial_entregas').get(),
      ]);

      if (!mounted) return;
      setState(() {
        _usuarios = datos[0].docs;
        _reportes = datos[1].docs;
        _herramientas = datos[2].docs;
        _enUso = datos[3].docs;
        _historial = datos[4].docs;
        _cargando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'No se pudieron cargar las estadisticas';
        _cargando = false;
      });
    }
  }

  DateTime _fecha(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return DateTime.now();
  }

  Map<String, int> _contar(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
    String campo,
    String Function(dynamic) normalizar,
  ) {
    final resultado = <String, int>{};
    for (final doc in docs) {
      final key = normalizar(doc.data()[campo]);
      resultado[key] = (resultado[key] ?? 0) + 1;
    }
    return resultado;
  }

  List<_Actividad> _actividadReciente() {
    final lista = <_Actividad>[];

    for (final doc in _reportes) {
      final data = doc.data();
      lista.add(
        _Actividad(
          titulo: 'Reporte: ${data['nombre'] ?? 'Sin nombre'}',
          detalle: data['estado']?.toString() ?? 'Pendiente',
          fecha: _fecha(data['fechaActualizada'] ?? data['fecha']),
        ),
      );
    }

    for (final doc in _historial) {
      final data = doc.data();
      lista.add(
        _Actividad(
          titulo: 'Movimiento: ${data['nombre'] ?? 'Herramienta'}',
          detalle: data['estado']?.toString() ?? 'Actualizado',
          fecha: _fecha(data['fecha']),
        ),
      );
    }

    lista.sort((a, b) => b.fecha.compareTo(a.fecha));
    return lista.take(5).toList();
  }

  String _fechaCorta(DateTime fecha) {
    final dia = fecha.day.toString().padLeft(2, '0');
    final mes = fecha.month.toString().padLeft(2, '0');
    final hora = fecha.hour.toString().padLeft(2, '0');
    final minuto = fecha.minute.toString().padLeft(2, '0');
    return '$dia/$mes $hora:$minuto';
  }

  Widget _metrica(String titulo, int valor, IconData icono, Color color) {
    return Container(
      width: 160,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icono, color: color),
          const SizedBox(height: 10),
          Text(
            valor.toString(),
            style: const TextStyle(
              color: AppColors.text,
              fontSize: 26,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(titulo, style: const TextStyle(color: AppColors.textMuted)),
        ],
      ),
    );
  }

  Widget _bloque(String titulo, Widget child) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            titulo,
            style: const TextStyle(
              color: AppColors.text,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }

  Widget _graficoBarras(Map<String, int> datos) {
    final total = datos.values.fold<int>(0, (a, b) => a + b);
    final colores = [
      AppColors.accent,
      AppColors.warning,
      AppColors.accentBlue,
      AppColors.danger,
      AppColors.textMuted,
    ];

    if (datos.isEmpty) {
      return const Text(
        'Sin datos',
        style: TextStyle(color: AppColors.textMuted),
      );
    }

    return Column(
      children: datos.entries.map((entry) {
        final index = datos.keys.toList().indexOf(entry.key);
        final value = total == 0 ? 0.0 : entry.value / total;
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      entry.key,
                      style: const TextStyle(color: AppColors.text),
                    ),
                  ),
                  Text(
                    entry.value.toString(),
                    style: const TextStyle(color: AppColors.textMuted),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              LinearProgressIndicator(
                value: value,
                minHeight: 10,
                borderRadius: BorderRadius.circular(8),
                color: colores[index % colores.length],
                backgroundColor: AppColors.surfaceLight,
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _estadoSistema(String titulo, String valor, Color color) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Icon(Icons.circle, color: color, size: 12),
          const SizedBox(width: 8),
          Expanded(
            child: Text(titulo, style: const TextStyle(color: AppColors.text)),
          ),
          Text(
            valor,
            style: TextStyle(color: color, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final reportesPorEstado = _contar(
      _reportes,
      'estado',
      (value) =>
          value?.toString().isEmpty ?? true ? 'Pendiente' : value.toString(),
    );
    final pendientes = reportesPorEstado['Pendiente'] ?? 0;
    final actividades = _actividadReciente();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Dashboard Administrativo'),
        actions: [
          IconButton(onPressed: _cargar, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: _cargando
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(
              child: Text(
                _error!,
                style: const TextStyle(color: AppColors.text),
              ),
            )
          : RefreshIndicator(
              onRefresh: _cargar,
              child: ListView(
                padding: const EdgeInsets.all(14),
                children: [
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      _metrica(
                        'Usuarios',
                        _usuarios.length,
                        Icons.people,
                        AppColors.accentBlue,
                      ),
                      _metrica(
                        'Reportes',
                        _reportes.length,
                        Icons.assignment,
                        AppColors.warning,
                      ),
                      _metrica(
                        'Herramientas',
                        _herramientas.length,
                        Icons.inventory_2,
                        AppColors.accent,
                      ),
                      _metrica(
                        'Movimientos',
                        _historial.length,
                        Icons.history,
                        AppColors.textMuted,
                      ),
                    ],
                  ),
                  _bloque(
                    'Reportes por estado',
                    _graficoBarras(reportesPorEstado),
                  ),
                  _bloque(
                    'Estados del sistema',
                    Column(
                      children: [
                        _estadoSistema(
                          'Conexion a Firestore',
                          'Activa',
                          AppColors.accent,
                        ),
                        _estadoSistema(
                          'Reportes pendientes',
                          pendientes.toString(),
                          pendientes == 0
                              ? AppColors.accent
                              : AppColors.warning,
                        ),
                        _estadoSistema(
                          'Herramientas en uso',
                          _enUso.length.toString(),
                          AppColors.accentBlue,
                        ),
                      ],
                    ),
                  ),
                  _bloque(
                    'Actividad reciente',
                    actividades.isEmpty
                        ? const Text(
                            'Sin actividad reciente',
                            style: TextStyle(color: AppColors.textMuted),
                          )
                        : Column(
                            children: actividades.map((item) {
                              return ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: const Icon(
                                  Icons.update,
                                  color: AppColors.accentBlue,
                                ),
                                title: Text(
                                  item.titulo,
                                  style: const TextStyle(color: AppColors.text),
                                ),
                                subtitle: Text(
                                  item.detalle,
                                  style: const TextStyle(
                                    color: AppColors.textMuted,
                                  ),
                                ),
                                trailing: Text(
                                  _fechaCorta(item.fecha),
                                  style: const TextStyle(
                                    color: AppColors.textMuted,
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

class _Actividad {
  final String titulo;
  final String detalle;
  final DateTime fecha;

  const _Actividad({
    required this.titulo,
    required this.detalle,
    required this.fecha,
  });
}
