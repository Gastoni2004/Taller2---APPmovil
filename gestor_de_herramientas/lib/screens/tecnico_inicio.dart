import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:gestor_de_herramientas/app_theme.dart';
import 'package:gestor_de_herramientas/modo_offline.dart';
import 'package:gestor_de_herramientas/screens/perfil.dart';
import 'package:gestor_de_herramientas/screens/widgets_tecnico.dart';

class TecnicoInicio extends StatefulWidget {
  const TecnicoInicio({super.key});

  @override
  State<TecnicoInicio> createState() => _TecnicoInicioState();
}

class _TecnicoInicioState extends State<TecnicoInicio> {
  final _db = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;
  bool _procesando = false;

  String _str(dynamic valor) => valor?.toString() ?? '';

  String _marca(dynamic valor) {
    final texto = _str(valor).trim();
    return texto.isEmpty ? 'Sin marca' : texto;
  }

  DateTime _fecha(dynamic valor) {
    if (valor is Timestamp) return valor.toDate();
    if (valor is DateTime) return valor;
    return DateTime.now();
  }

  String _fechaCompleta(DateTime fecha) {
    final d = fecha.day.toString().padLeft(2, '0');
    final m = fecha.month.toString().padLeft(2, '0');
    final h = fecha.hour.toString().padLeft(2, '0');
    final min = fecha.minute.toString().padLeft(2, '0');
    return '$d/$m/${fecha.year} $h:$min';
  }

  List<Map<String, dynamic>> _historialDesde(Map<String, dynamic> data) {
    final historial = data['historial'];
    if (historial is List) {
      return historial.whereType<Map>().map((e) {
        return <String, dynamic>{
          'tipo': _str(e['tipo']),
          'descripcion': _str(e['descripcion']),
          'fecha': _fecha(e['fecha']),
        };
      }).toList();
    }
    return [
      {
        'tipo': 'Original',
        'descripcion': _str(data['descripcion']),
        'fecha': _fecha(data['fecha']),
      },
    ];
  }

  Future<void> _marcarReparado(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) async {
    if (_procesando) return;
    final usuario = _auth.currentUser;
    if (usuario == null) return;
    if (!mounted) return;

    final observacion = await Navigator.push<String?>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            PantallaObservacion(nombreHerramienta: _str(doc.data()['nombre'])),
      ),
    );

    if (observacion == null) return;
    if (!mounted) return;

    setState(() => _procesando = true);
    final messenger = ScaffoldMessenger.of(context);

    try {
      final fecha = DateTime.now();
      final offline = ModoOffline.instance;
      final conectado = await offline.estaConectado();

      if (!conectado) {
        await offline.guardarReparacionPendiente({
          'accion': 'reparado',
          'docId': doc.id,
          'usuarioUid': usuario.uid,
          'usuarioEmail': usuario.email,
          'observacion': observacion,
          'fecha': fecha,
        });

        if (mounted) {
          messenger.showSnackBar(
            const SnackBar(
              content: Text('Reparacion guardada en SQLite'),
              backgroundColor: AppColors.warning,
            ),
          );
        }
      } else {
        await _db.runTransaction((tx) async {
          final snap = await tx.get(doc.reference);
          final data = snap.data() ?? {};
          final historial = _historialDesde(data);
          final descripcion = observacion.isEmpty
              ? 'Reparado por ${usuario.email}'
              : 'Reparado por ${usuario.email}. Observacion: $observacion';

          historial.add({
            'tipo': 'Reparado',
            'descripcion': descripcion,
            'observacion': observacion,
            'usuario': usuario.email,
            'fecha': fecha,
          });

          tx.update(doc.reference, {
            'estado': 'Reparado',
            'fechaReparacion': fecha,
            'reparadoPor': usuario.email,
            'observacionReparacion': observacion,
            'historial': historial,
            'fechaActualizada': fecha,
          });
        });

        if (mounted) {
          messenger.showSnackBar(
            const SnackBar(
              content: Text('Herramienta marcada como reparada'),
              backgroundColor: Colors.green,
            ),
          );
        }
      }
    } catch (e) {
      debugPrint('Error: $e');
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _procesando = false);
    }
  }

  Future<void> _guardarHistorial({
    required String id,
    required String nombre,
    required String marca,
    required String estado,
  }) async {
    final usuario = _auth.currentUser!;
    await _db.collection('historial_entregas').add({
      'id': id,
      'nombre': nombre,
      'marca': marca,
      'estado': estado,
      'fecha': DateTime.now(),
      'uid': usuario.uid,
      'usuario': usuario.email,
      'accionPor': usuario.email,
    });
  }

  Future<void> _entregar(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) async {
    if (_procesando) return;
    final usuario = _auth.currentUser;
    if (usuario == null) return;
    if (!mounted) return;

    final confirmar = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogo) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text(
          'Entregar herramienta',
          style: TextStyle(color: AppColors.text),
        ),
        content: Text(
          '¿Confirmas la entrega de "${_str(doc.data()['nombre'])}"?',
          style: const TextStyle(color: AppColors.text),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogo, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogo, true),
            child: const Text('Entregar'),
          ),
        ],
      ),
    );

    if (confirmar != true) return;
    if (!mounted) return;

    setState(() => _procesando = true);
    final messenger = ScaffoldMessenger.of(context);

    try {
      final datos = doc.data();
      final id = _str(datos['idHerramienta']);
      final nombre = _str(datos['nombre']);
      final marca = _marca(datos['marca']);
      final fecha = DateTime.now();
      final offline = ModoOffline.instance;
      final conectado = await offline.estaConectado();

      if (!conectado) {
        await offline.guardarReparacionPendiente({
          'accion': 'entregar',
          'docId': doc.id,
          'usuarioUid': usuario.uid,
          'usuarioEmail': usuario.email,
          'idHerramienta': id,
          'nombre': nombre,
          'marca': marca,
          'fecha': fecha,
        });

        if (mounted) {
          messenger.showSnackBar(
            const SnackBar(
              content: Text('Entrega guardada en SQLite'),
              backgroundColor: AppColors.warning,
            ),
          );
        }
      } else {
        await _db.runTransaction((tx) async {
          final snap = await tx.get(doc.reference);
          final data = snap.data() ?? {};
          final historial = _historialDesde(data);

          historial.add({
            'tipo': 'Entregado',
            'descripcion': 'Entregado por ${usuario.email}',
            'fecha': fecha,
          });

          tx.update(doc.reference, {
            'estado': 'Entregado',
            'fechaEntrega': fecha,
            'entregadoPor': usuario.email,
            'historial': historial,
            'fechaActualizada': fecha,
          });
        });

        await _guardarHistorial(
          id: id,
          nombre: nombre,
          marca: marca,
          estado: 'Reparada',
        );

        if (mounted) {
          messenger.showSnackBar(
            const SnackBar(
              content: Text('Herramienta entregada'),
              backgroundColor: Colors.green,
            ),
          );
        }
      }
    } catch (e) {
      debugPrint('Error: $e');
      if (mounted) {
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Ocurrio un error'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _procesando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final usuario = _auth.currentUser;
    if (usuario == null) {
      return const Scaffold(body: Center(child: Text('Debes iniciar sesión')));
    }

    return StreamBuilder<DocumentSnapshot>(
      stream: _db.collection('usuarios').doc(usuario.uid).snapshots(),
      builder: (context, rolSnap) {
        final rol = rolSnap.data?.get('rol')?.toString() ?? 'trabajador';
        final soloMias = rol == 'tecnico';
        debugPrint('ROL: "$rol" | soloMias: $soloMias');

        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: soloMias
              ? _db
                    .collection('reportes')
                    .where('tecnicoUid', isEqualTo: usuario.uid)
                    .where('estado', isEqualTo: 'En reparación')
                    .snapshots()
              : _db
                    .collection('reportes')
                    .where('estado', isEqualTo: 'En reparación')
                    .snapshots(),
          builder: (context, snapReparacion) {
            if (snapReparacion.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }

            final docsEnReparacion = snapReparacion.data?.docs ?? [];

            return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: soloMias
                  ? _db
                        .collection('reportes')
                        .where('tecnicoUid', isEqualTo: usuario.uid)
                        .where('estado', isEqualTo: 'Reparado')
                        .snapshots()
                  : _db
                        .collection('reportes')
                        .where('estado', isEqualTo: 'Reparado')
                        .snapshots(),
              builder: (context, snapReparadas) {
                if (snapReparadas.connectionState == ConnectionState.waiting) {
                  return const Scaffold(
                    body: Center(child: CircularProgressIndicator()),
                  );
                }

                final docsReparadas = snapReparadas.data?.docs ?? [];

                return DefaultTabController(
                  length: 2,
                  child: Scaffold(
                    backgroundColor: AppColors.background,
                    appBar: AppBar(
                      backgroundColor: AppColors.background,
                      title: const Text(
                        'Mis reparaciones',
                        style: TextStyle(
                          color: AppColors.text,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      actions: [
                        IconButton(
                          icon: const Icon(
                            Icons.person_outline,
                            color: AppColors.text,
                          ),
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const PerfilUsuario(),
                            ),
                          ),
                        ),
                      ],
                    ),
                    body: Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            children: [
                              Expanded(
                                child: resumenChip(
                                  'En reparación',
                                  docsEnReparacion.length,
                                  Colors.orange,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: resumenChip(
                                  'Reparadas',
                                  docsReparadas.length,
                                  Colors.green,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const TabBar(
                          labelColor: AppColors.text,
                          unselectedLabelColor: AppColors.textMuted,
                          indicatorColor: AppColors.accent,
                          tabs: [
                            Tab(
                              icon: Icon(Icons.build_outlined),
                              text: 'En reparación',
                            ),
                            Tab(
                              icon: Icon(Icons.check_circle_outline),
                              text: 'Reparadas',
                            ),
                          ],
                        ),
                        Expanded(
                          child: TabBarView(
                            children: [
                              docsEnReparacion.isEmpty
                                  ? const Center(
                                      child: Text(
                                        'No tienes herramientas en reparación',
                                        style: TextStyle(
                                          color: AppColors.textMuted,
                                        ),
                                      ),
                                    )
                                  : ListView.builder(
                                      padding: const EdgeInsets.all(12),
                                      itemCount: docsEnReparacion.length,
                                      itemBuilder: (_, i) => cardEnReparacion(
                                        docsEnReparacion[i],
                                        str: _str,
                                        marca: _marca,
                                        fechaCompleta: _fechaCompleta,
                                        historialDesde: _historialDesde,
                                        onMarcarReparado: _marcarReparado,
                                      ),
                                    ),
                              docsReparadas.isEmpty
                                  ? const Center(
                                      child: Text(
                                        'Sin herramientas por entregar',
                                        style: TextStyle(
                                          color: AppColors.textMuted,
                                        ),
                                      ),
                                    )
                                  : ListView.builder(
                                      padding: const EdgeInsets.all(12),
                                      itemCount: docsReparadas.length,
                                      itemBuilder: (_, i) => cardReparada(
                                        docsReparadas[i],
                                        str: _str,
                                        marca: _marca,
                                        fechaCompleta: _fechaCompleta,
                                        historialDesde: _historialDesde,
                                        onEntregar: _entregar,
                                      ),
                                    ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }
}
