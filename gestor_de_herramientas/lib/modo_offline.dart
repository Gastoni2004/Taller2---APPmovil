import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class ModoOffline {
  ModoOffline._();

  static final instance = ModoOffline._();

  final _connectivity = Connectivity();
  Database? _database;

  Future<Database> get _db async {
    if (_database != null) return _database!;

    final path = join(await getDatabasesPath(), 'gestor_offline.db');
    _database = await openDatabase(
      path,
      version: 2,
      onCreate: (db, version) async {
        await _crearTablas(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('''
            CREATE TABLE reparaciones_pendientes(
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              data TEXT NOT NULL,
              creadoEn TEXT NOT NULL
            )
          ''');
        }
      },
    );

    return _database!;
  }

  Future<void> _crearTablas(Database db) async {
    await db.execute('''
      CREATE TABLE reportes_pendientes(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        data TEXT NOT NULL,
        creadoEn TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE herramientas_pendientes(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        data TEXT NOT NULL,
        creadoEn TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE reparaciones_pendientes(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        data TEXT NOT NULL,
        creadoEn TEXT NOT NULL
      )
    ''');
  }

  Future<bool> estaConectado() async {
    final result = await _connectivity.checkConnectivity();
    return !result.contains(ConnectivityResult.none);
  }

  Stream<bool> estadoConexion() {
    return _connectivity.onConnectivityChanged
        .map((result) => !result.contains(ConnectivityResult.none))
        .distinct();
  }

  // Guardar pendientes

  Future<void> guardarReportePendiente(Map<String, dynamic> reporte) async {
    await _guardar('reportes_pendientes', reporte);
  }

  Future<void> guardarHerramientaPendiente(Map<String, dynamic> data) async {
    await _guardar('herramientas_pendientes', data);
  }

  Future<void> guardarReparacionPendiente(Map<String, dynamic> data) async {
    await _guardar('reparaciones_pendientes', data);
  }

  Future<void> guardarEntregaHerramientaPendiente(
    Map<String, dynamic> data,
  ) async {
    await _guardar('herramientas_pendientes', data);
  }

  // Conteo

  Future<int> contarPendientes() async {
    final db = await _db;
    final reportes = await db.query('reportes_pendientes');
    final herramientas = await db.query('herramientas_pendientes');
    final reparaciones = await db.query('reparaciones_pendientes');
    return reportes.length + herramientas.length + reparaciones.length;
  }

  // Sincronización

  Future<int> sincronizarPendientes() async {
    if (!await estaConectado()) return 0;

    var sincronizados = 0;
    sincronizados += await _sincronizarHerramientas();
    sincronizados += await _sincronizarReportes();
    sincronizados += await _sincronizarReparaciones();
    return sincronizados;
  }

  Future<void> _guardar(String tabla, Map<String, dynamic> data) async {
    final db = await _db;
    await db.insert(tabla, {
      'data': jsonEncode(_prepararParaSqlite(data)),
      'creadoEn': DateTime.now().toIso8601String(),
    });
  }

  Future<int> _sincronizarReportes() async {
    final db = await _db;
    final filas = await db.query('reportes_pendientes', orderBy: 'id ASC');
    var total = 0;

    for (final fila in filas) {
      try {
        final data = _leerDesdeSqlite(fila['data'] as String);
        await FirebaseFirestore.instance.collection('reportes').add(data);
        await db.delete(
          'reportes_pendientes',
          where: 'id = ?',
          whereArgs: [fila['id']],
        );
        total++;
      } catch (e) {
        debugPrint('No se pudo sincronizar reporte: $e');
      }
    }

    return total;
  }

  Future<int> _sincronizarHerramientas() async {
    final db = await _db;
    final filas = await db.query('herramientas_pendientes', orderBy: 'id ASC');
    var total = 0;

    for (final fila in filas) {
      try {
        final data = _leerDesdeSqlite(fila['data'] as String);
        final accion = data['accion']?.toString();

        if (accion == 'entregar_herramienta') {
          final docEnUsoId = data['docEnUsoId']?.toString();
          final docCatalogoId = data['docCatalogoId']?.toString();
          final id = data['id']?.toString();
          final nombre = data['nombre']?.toString();
          final marca = data['marca']?.toString();
          final usuarioEmail = data['usuarioEmail']?.toString();
          final fecha = data['fecha'] is DateTime
              ? data['fecha'] as DateTime
              : DateTime.now();

          if (docEnUsoId != null && docEnUsoId.isNotEmpty) {
            await FirebaseFirestore.instance
                .collection('herramientas_catalogo')
                .doc(docCatalogoId)
                .set({
                  'id': id,
                  'nombre': nombre,
                  'marca': marca,
                  'eliminado': false,
                  'fechaActualizacion': fecha,
                }, SetOptions(merge: true));

            await FirebaseFirestore.instance
                .collection('historial_entregas')
                .add({
                  'id': id,
                  'nombre': nombre,
                  'marca': marca,
                  'estado': 'Entregada',
                  'fecha': fecha,
                  'uid': data['uid'],
                  'usuario': usuarioEmail,
                  'accionPor': usuarioEmail,
                });

            await FirebaseFirestore.instance
                .collection('herramientas_en_uso')
                .doc(docEnUsoId)
                .delete();
          }

          await db.delete(
            'herramientas_pendientes',
            where: 'id = ?',
            whereArgs: [fila['id']],
          );
          total++;
          continue;
        }

        if (accion == 'editar') {
          final docId = data['docId']?.toString();
          if (docId == null || docId.isEmpty) continue;

          await FirebaseFirestore.instance
              .collection('herramientas_catalogo')
              .doc(docId)
              .update({
                'nombre': data['nombre'],
                'marca': data['marca'],
                'fechaActualizacion':
                    data['fechaActualizacion'] ?? DateTime.now(),
              });

          await db.delete(
            'herramientas_pendientes',
            where: 'id = ?',
            whereArgs: [fila['id']],
          );
          total++;
          continue;
        }

        if (accion == 'eliminar') {
          final docId = data['docId']?.toString();
          if (docId == null || docId.isEmpty) continue;

          await FirebaseFirestore.instance
              .collection('herramientas_catalogo')
              .doc(docId)
              .update({
                'eliminado': true,
                'fechaActualizacion':
                    data['fechaActualizacion'] ?? DateTime.now(),
              });

          await db.delete(
            'herramientas_pendientes',
            where: 'id = ?',
            whereArgs: [fila['id']],
          );
          total++;
          continue;
        }

        // Agregar herramienta nueva
        final docId = data.remove('docId')?.toString();
        if (docId == null || docId.isEmpty) continue;

        String idFinal = data['id']?.toString() ?? docId;
        if (idFinal.startsWith('OFF-')) {
          final snapshot = await FirebaseFirestore.instance
              .collection('herramientas_catalogo')
              .get();
          var maximo = 0;
          for (final doc in snapshot.docs) {
            final id = doc.data()['id']?.toString() ?? '';
            final partes = id.split('-');
            if (partes.length == 2 && partes[0] == 'CHI') {
              final numero = int.tryParse(partes[1]) ?? 0;
              if (numero > maximo) maximo = numero;
            }
          }
          idFinal = 'CHI-${(maximo + 1).toString().padLeft(3, '0')}';
          data['id'] = idFinal;
        }

        final docIdFinal = idFinal.replaceAll('/', '-');

        await FirebaseFirestore.instance
            .collection('herramientas_catalogo')
            .doc(docIdFinal)
            .set(data);

        await FirebaseFirestore.instance.collection('historial_entregas').add({
          'id': idFinal,
          'nombre': data['nombre'],
          'marca': data['marca'],
          'estado': 'Agregada',
          'fecha': DateTime.now(),
          'uid': data['creadoPor'],
          'usuario': data['creadoPorEmail'],
          'accionPor': data['creadoPorEmail'],
        });

        await db.delete(
          'herramientas_pendientes',
          where: 'id = ?',
          whereArgs: [fila['id']],
        );
        total++;
      } catch (e) {
        debugPrint('No se pudo sincronizar herramienta: $e');
      }
    }

    return total;
  }

  Future<int> _sincronizarReparaciones() async {
    final db = await _db;
    final filas = await db.query('reparaciones_pendientes', orderBy: 'id ASC');
    var total = 0;

    for (final fila in filas) {
      try {
        final data = _leerDesdeSqlite(fila['data'] as String);
        final docId = data['docId']?.toString();
        final accion = data['accion']?.toString();

        if (docId == null || docId.isEmpty || accion == null) continue;

        final ref = FirebaseFirestore.instance
            .collection('reportes')
            .doc(docId);
        final fecha = data['fecha'] is DateTime
            ? data['fecha'] as DateTime
            : DateTime.now();
        final usuarioEmail = data['usuarioEmail']?.toString();

        await FirebaseFirestore.instance.runTransaction((tx) async {
          final snap = await tx.get(ref);
          final reporte = snap.data() ?? {};
          final historial = List<dynamic>.from(reporte['historial'] ?? []);

          if (accion == 'tomar') {
            historial.add({
              'tipo': 'En reparación',
              'descripcion': 'Tomado por $usuarioEmail',
              'fecha': fecha,
              'usuario': usuarioEmail,
            });
            tx.update(ref, {
              'estado': 'En reparación',
              'tecnicoUid': data['usuarioUid'],
              'tecnicoEmail': usuarioEmail,
              'fechaTomado': fecha,
              'historial': historial,
              'fechaActualizada': fecha,
            });
          }

          if (accion == 'reparado') {
            final observacion = data['observacion']?.toString() ?? '';
            final descripcion = observacion.isEmpty
                ? 'Reparado por $usuarioEmail'
                : 'Reparado por $usuarioEmail. Observacion: $observacion';
            historial.add({
              'tipo': 'Reparado',
              'descripcion': descripcion,
              'observacion': observacion,
              'usuario': usuarioEmail,
              'fecha': fecha,
            });
            tx.update(ref, {
              'estado': 'Reparado',
              'fechaReparacion': fecha,
              'reparadoPor': usuarioEmail,
              'observacionReparacion': observacion,
              'historial': historial,
              'fechaActualizada': fecha,
            });
          }

          if (accion == 'entregar') {
            historial.add({
              'tipo': 'Entregado',
              'descripcion': 'Entregado por $usuarioEmail',
              'fecha': fecha,
              'usuario': usuarioEmail,
            });
            tx.update(ref, {
              'estado': 'Entregado',
              'fechaEntrega': fecha,
              'entregadoPor': usuarioEmail,
              'historial': historial,
              'fechaActualizada': fecha,
            });
          }
        });

        if (accion == 'entregar') {
          await FirebaseFirestore.instance
              .collection('historial_entregas')
              .add({
                'id': data['idHerramienta'],
                'nombre': data['nombre'],
                'marca': data['marca'],
                'estado': 'Reparada',
                'fecha': fecha,
                'uid': data['usuarioUid'],
                'usuario': usuarioEmail,
                'accionPor': usuarioEmail,
              });
        }

        await db.delete(
          'reparaciones_pendientes',
          where: 'id = ?',
          whereArgs: [fila['id']],
        );
        total++;
      } catch (e) {
        debugPrint('No se pudo sincronizar reparacion: $e');
      }
    }

    return total;
  }

  dynamic _prepararParaSqlite(dynamic value) {
    if (value is DateTime) {
      return {'tipoLocal': 'fecha', 'valor': value.toIso8601String()};
    }
    if (value is List) {
      return value.map(_prepararParaSqlite).toList();
    }
    if (value is Map) {
      return value.map(
        (key, item) => MapEntry(key.toString(), _prepararParaSqlite(item)),
      );
    }
    return value;
  }

  Map<String, dynamic> _leerDesdeSqlite(String texto) {
    final data = jsonDecode(texto);
    return Map<String, dynamic>.from(_restaurarDesdeSqlite(data) as Map);
  }

  dynamic _restaurarDesdeSqlite(dynamic value) {
    if (value is List) {
      return value.map(_restaurarDesdeSqlite).toList();
    }
    if (value is Map) {
      if (value['tipoLocal'] == 'fecha') {
        return DateTime.parse(value['valor'].toString());
      }
      return value.map(
        (key, item) => MapEntry(key.toString(), _restaurarDesdeSqlite(item)),
      );
    }
    return value;
  }
}
