import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:gestor_de_herramientas/app_theme.dart';
import 'package:gestor_de_herramientas/modo_offline.dart';
import 'package:gestor_de_herramientas/screens/perfil.dart';
import 'package:gestor_de_herramientas/screens/qr.dart';
import 'package:gestor_de_herramientas/screens/widgets_herramientas.dart';
import 'package:gestor_de_herramientas/user_roles.dart';

String idHerramienta = ''; // Variable global para guardar el ID leído por QR

class Herramientas extends StatefulWidget {
  const Herramientas({super.key});

  @override
  State<Herramientas> createState() => _HerramientasState();
}

class _HerramientasState extends State<Herramientas> {
  final _db = FirebaseFirestore.instance; // Conexión a Firestore
  final _auth = FirebaseAuth.instance; // Conexión a autenticación

  // Convierte cualquier valor a string, si es null devuelve vacío
  String _str(dynamic valor) => valor?.toString() ?? '';

  // Si la marca viene vacía devuelve 'Sin marca'
  String _marca(dynamic valor) {
    final texto = _str(valor).trim();
    return texto.isEmpty ? 'Sin marca' : texto;
  }

  String _docId(String id) => id.replaceAll('/', '-');

  Future<void> _guardarHistorial({
    required String id,
    required String nombre,
    required String marca,
    required String estado,
  }) async {
    final usuario = _auth.currentUser!; // Obtiene el usuario autenticado actual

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

  // Calcula el siguiente ID disponible consultando Firestore en el momento
  Future<String> _calcularNuevoId() async {
    final resultado = await _db.collection('herramientas_catalogo').get();
    var maximo = 0;
    for (final doc in resultado.docs) {
      final id = _str(doc.data()['id']);
      if (!id.startsWith('CHI-')) continue;
      final partes = id.split('-');
      if (partes.length == 2) {
        final numero = int.tryParse(partes[1]) ?? 0;
        if (numero > maximo) maximo = numero;
      }
    }
    return 'CHI-${(maximo + 1).toString().padLeft(3, '0')}';
  }

  Future<void> _agregarHerramienta() async {
    final nombreCtrl = TextEditingController();
    final marcaCtrl = TextEditingController();
    final offline = ModoOffline.instance;
    final conectado = await offline.estaConectado();
    final nuevoId = conectado ? await _calcularNuevoId() : 'Sin conexión';

    if (!mounted) return;

    await showDialog(
      context: context,
      builder: (dialogo) => AlertDialog(
        title: const Text('Agregar herramienta'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'ID: $nuevoId',
              style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: nombreCtrl,
              decoration: const InputDecoration(labelText: 'Nombre'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: marcaCtrl,
              decoration: const InputDecoration(labelText: 'Marca'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogo),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () async {
              final nombre = nombreCtrl.text.trim();
              final marca = marcaCtrl.text.trim();

              if (nombre.isEmpty || marca.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Completa todos los campos')),
                );
                return;
              }

              final conectadoAlGuardar = await offline.estaConectado();

              String idFinal;
              if (conectadoAlGuardar) {
                idFinal = await _calcularNuevoId();
              } else {
                idFinal = 'OFF-${DateTime.now().millisecondsSinceEpoch}';
              }

              final herramienta = {
                'id': idFinal,
                'nombre': nombre,
                'marca': marca,
                'eliminado': false,
                'fechaCreacion': DateTime.now(),
                'creadoPor': _auth.currentUser?.uid,
                'creadoPorEmail': _auth.currentUser?.email,
              };

              if (conectadoAlGuardar) {
                await _db
                    .collection('herramientas_catalogo')
                    .doc(_docId(idFinal))
                    .set(herramienta);

                await _guardarHistorial(
                  id: idFinal,
                  nombre: nombre,
                  marca: marca,
                  estado: 'Agregada',
                );
              } else {
                await offline.guardarHerramientaPendiente({
                  'docId': _docId(idFinal),
                  ...herramienta,
                });
              }

              if (dialogo.mounted) Navigator.pop(dialogo);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      conectadoAlGuardar
                          ? 'Herramienta agregada'
                          : 'Guardada localmente, se sincronizará al conectar',
                    ),
                    backgroundColor: conectadoAlGuardar
                        ? Colors.green
                        : AppColors.warning,
                  ),
                );
              }
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
  }

  Future<void> _editarHerramienta(Map<String, dynamic> herramienta) async {
    // Carga los datos actuales de la herraminta en los campos del formulario
    final nombreCtrl = TextEditingController(text: _str(herramienta['nombre']));
    final marcaCtrl = TextEditingController(text: _marca(herramienta['marca']));
    final id = _str(herramienta['id']); // Obtiene el ID de la herramienta

    await showDialog(
      context: context,
      builder: (dialogo) => AlertDialog(
        title: const Text('Editar herramienta'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('ID: $id'),
            const SizedBox(height: 12),
            TextField(
              controller: nombreCtrl,
              decoration: const InputDecoration(labelText: 'Nombre'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: marcaCtrl,
              decoration: const InputDecoration(labelText: 'Marca'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogo),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () async {
              // Elimina espacios al inicio y fin del texto
              final nombre = nombreCtrl.text.trim();
              final marca = marcaCtrl.text.trim();

              // Valida que los campos no estén vacíos
              if (nombre.isEmpty || marca.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Completa todos los campos')),
                );
                return; // Detiene la ejecución si hay campos vacíos
              }

              final offline = ModoOffline.instance;
              final conectado = await offline.estaConectado();

              if (conectado) {
                await _db
                    .collection('herramientas_catalogo')
                    .doc(_docId(id))
                    .update({
                      'nombre': nombre,
                      'marca': marca,
                      'fechaActualizacion': DateTime.now(),
                    });

                // Guarda en historial con estado 'Editada'
                await _guardarHistorial(
                  id: id,
                  nombre: nombre,
                  marca: marca,
                  estado: 'Editada',
                );
              } else {
                await offline.guardarHerramientaPendiente({
                  'accion': 'editar',
                  'docId': _docId(id),
                  'id': id,
                  'nombre': nombre,
                  'marca': marca,
                  'fechaActualizacion': DateTime.now(),
                });
              }

              if (dialogo.mounted) Navigator.pop(dialogo);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      conectado
                          ? 'Herramienta actualizada'
                          : 'Cambios guardados localmente, se sincronizarán al conectar',
                    ),
                    backgroundColor: conectado
                        ? Colors.green
                        : AppColors.warning,
                  ),
                );
              }
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
  }

  Future<void> _usarHerramienta(Map<String, dynamic> herramienta) async {
    // Obtiene el usuario autenticado actualmente
    final usuario = _auth.currentUser;

    // Si no hay usuario autenticado, no hace nada y sale
    if (usuario == null) return;

    // Obtiene el ID de la herramienta
    final id = _str(herramienta['id']);

    // Busca en 'herramientas_en_uso' si ya existe un documento con ese ID
    final resultadoBusqueda = await _db
        .collection('herramientas_en_uso')
        .where('id', isEqualTo: id) // Filtra por el ID de la herramienta
        .limit(1) // Solo necesita encontrar 1 para saber si está en uso
        .get();

    if (!mounted) return;

    // Si encontró algún documento significa que la herramienta ya está en uso
    if (resultadoBusqueda.docs.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Esta herramienta ya está en uso')),
      );
      return; // Sale sin hacer nada más
    }

    // Herramienta se encuentra disponible, registra con datos del usuario
    await _db.collection('herramientas_en_uso').add({
      'id': id,
      'nombre': _str(herramienta['nombre']),
      'marca': _marca(herramienta['marca']),
      'fecha': DateTime.now(),
      'uid': usuario.uid,
      'usuario': usuario.email,
    });

    await _guardarHistorial(
      id: id,
      nombre: _str(herramienta['nombre']),
      marca: _marca(herramienta['marca']),
      estado: 'En uso',
    );

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Herramienta registrada en uso')),
      );
    }
  }

  Future<void> _entregarHerramienta(
    QueryDocumentSnapshot<Map<String, dynamic>> documento,
  ) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (dialogo) => AlertDialog(
        title: const Text('Confirmar entrega'),
        content: const Text('¿Deseas entregar esta herramienta?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogo, false),
            child: const Text('No'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogo, true),
            child: const Text('Sí'),
          ),
        ],
      ),
    );

    if (confirmar != true) return;

    final datos = documento.data();
    final id = _str(datos['id']);
    final nombre = _str(datos['nombre']);
    final marca = _marca(datos['marca']);
    final usuario = _auth.currentUser!;
    final fecha = DateTime.now();
    final offline = ModoOffline.instance;
    final conectado = await offline.estaConectado();

    if (!conectado) {
      await offline.guardarEntregaHerramientaPendiente({
        'accion': 'entregar_herramienta',
        'docEnUsoId': documento.id,
        'docCatalogoId': _docId(id),
        'id': id,
        'nombre': nombre,
        'marca': marca,
        'uid': usuario.uid,
        'usuarioEmail': usuario.email,
        'fecha': fecha,
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Entrega guardada localmente, se sincronizará al conectar',
            ),
            backgroundColor: AppColors.warning,
          ),
        );
      }
      return;
    }

    try {
      final docCatalogo = _db
          .collection('herramientas_catalogo')
          .doc(_docId(id));
      final snap = await docCatalogo.get();

      if (snap.exists) {
        await docCatalogo.update({
          'eliminado': false,
          'fechaActualizacion': fecha,
        });
      } else {
        await docCatalogo.set({
          'id': id,
          'nombre': nombre,
          'marca': marca,
          'eliminado': false,
          'fechaActualizacion': fecha,
        });
      }

      await _guardarHistorial(
        id: id,
        nombre: nombre,
        marca: marca,
        estado: 'Entregada',
      );

      await _db.collection('herramientas_en_uso').doc(documento.id).delete();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Herramienta entregada'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al entregar: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _eliminarDisponible(Map<String, dynamic> herramienta) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (dialogo) => AlertDialog(
        title: const Text('Eliminar herramienta'),
        content: Text(
          '¿Eliminar "${_str(herramienta['nombre'])}" de disponibles?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogo, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogo, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirmar != true) return;

    // Obtiene el ID de la herramienta
    final id = _str(herramienta['id']);
    final offline = ModoOffline.instance;
    final conectado = await offline.estaConectado();

    if (conectado) {
      // No borra el documento, solo cambia a 'eliminado'
      await _db.collection('herramientas_catalogo').doc(_docId(id)).update({
        'eliminado': true,
        'fechaActualizacion': DateTime.now(),
      });

      await _guardarHistorial(
        id: id,
        nombre: _str(herramienta['nombre']),
        marca: _marca(herramienta['marca']),
        estado: 'Eliminada',
      );
    } else {
      await offline.guardarHerramientaPendiente({
        'accion': 'eliminar',
        'docId': _docId(id),
        'id': id,
        'nombre': _str(herramienta['nombre']),
        'marca': _marca(herramienta['marca']),
        'fechaActualizacion': DateTime.now(),
      });
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            conectado
                ? 'Herramienta eliminada'
                : 'Eliminación guardada localmente, se sincronizará al conectar',
          ),
          backgroundColor: conectado ? null : AppColors.warning,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final usuario = _auth.currentUser;
    if (usuario == null) {
      return const Scaffold(body: Center(child: Text('Debes iniciar sesión')));
    }

    return StreamBuilder<String>(
      stream: UserRoles.streamFor(usuario),
      initialData: UserRoles.trabajador,
      builder: (context, rolSnapshot) {
        final rol = UserRoles.normalize(rolSnapshot.data);
        final puedeGestionarHerramientas = UserRoles.canManageTools(rol);

        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            backgroundColor: AppColors.background,
            title: const Text(
              'Herramientas',
              style: TextStyle(
                color: AppColors.text,
                fontWeight: FontWeight.bold,
              ),
            ),
            actions: [
              if (rol != UserRoles.trabajador)
                Container(
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surface.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: AppColors.border.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Text(
                    UserRoles.label(rol),
                    style: const TextStyle(
                      color: AppColors.text,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              IconButton(
                icon: const Icon(Icons.person_outline, color: AppColors.text),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const PerfilUsuario()),
                ),
              ),
            ],
          ),
          floatingActionButton: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              FloatingActionButton.small(
                heroTag: 'qr',
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const MobileScannerSimple(),
                  ),
                ),
                child: const Icon(Icons.qr_code_scanner),
              ),
              if (puedeGestionarHerramientas) ...[
                const SizedBox(height: 10),
                FloatingActionButton(
                  heroTag: 'add',
                  onPressed: _agregarHerramienta,
                  child: const Icon(Icons.add),
                ),
              ],
            ],
          ),
          body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            // Trae TODOS los en uso para calcular disponibles correctamente
            stream: _db.collection('herramientas_en_uso').snapshots(),
            builder: (context, snapshotEnUso) {
              if (snapshotEnUso.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              final todosEnUso = snapshotEnUso.data?.docs ?? [];
              // Para filtrar disponibles se usan todos los IDs en uso
              final idsEnUso = todosEnUso
                  .map((doc) => _str(doc.data()['id']))
                  .toSet();
              // Para la pestaña "En uso" el trabajador solo ve los suyos
              final docsEnUso = puedeGestionarHerramientas
                  ? todosEnUso
                  : todosEnUso
                        .where((doc) => doc.data()['uid'] == usuario.uid)
                        .toList();

              return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: _db.collection('herramientas_catalogo').snapshots(),
                builder: (context, snapshotCatalogo) {
                  if (snapshotCatalogo.connectionState ==
                      ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final disponibles = (snapshotCatalogo.data?.docs ?? [])
                      .where((doc) => doc.data()['eliminado'] != true)
                      // Usa idsEnUso que tiene todos los en uso
                      .where(
                        (doc) => !idsEnUso.contains(_str(doc.data()['id'])),
                      )
                      .map((doc) => doc.data())
                      .toList();

                  return DefaultTabController(
                    length: 2,
                    child: Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            children: [
                              Expanded(
                                child: resumenChipHerramienta(
                                  'Disponibles',
                                  disponibles.length,
                                  Colors.green,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: resumenChipHerramienta(
                                  'En uso',
                                  docsEnUso.length,
                                  Colors.orange,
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
                            Tab(text: 'Disponibles'),
                            Tab(text: 'En uso'),
                          ],
                        ),
                        Expanded(
                          child: TabBarView(
                            children: [
                              disponibles.isEmpty
                                  ? const Center(
                                      child: Text(
                                        'No hay herramientas disponibles',
                                        style: TextStyle(
                                          color: AppColors.textMuted,
                                        ),
                                      ),
                                    )
                                  : ListView.builder(
                                      padding: const EdgeInsets.all(12),
                                      itemCount: disponibles.length,
                                      itemBuilder: (_, i) => cardDisponible(
                                        disponibles[i],
                                        rol,
                                        str: _str,
                                        marca: _marca,
                                        onUsar: _usarHerramienta,
                                        onEditar: _editarHerramienta,
                                        onEliminar: _eliminarDisponible,
                                      ),
                                    ),
                              docsEnUso.isEmpty
                                  ? const Center(
                                      child: Text(
                                        'No hay herramientas en uso',
                                        style: TextStyle(
                                          color: AppColors.textMuted,
                                        ),
                                      ),
                                    )
                                  : ListView.builder(
                                      padding: const EdgeInsets.all(12),
                                      itemCount: docsEnUso.length,
                                      itemBuilder: (_, i) => cardEnUso(
                                        docsEnUso[i],
                                        rol,
                                        context,
                                        str: _str,
                                        marca: _marca,
                                        onEntregar: _entregarHerramienta,
                                        uidActual: usuario.uid,
                                      ),
                                    ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        );
      },
    );
  }
}
