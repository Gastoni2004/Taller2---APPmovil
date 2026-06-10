import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:gestor_de_herramientas/app_theme.dart';
import 'package:gestor_de_herramientas/modo_offline.dart';
import 'package:gestor_de_herramientas/screens/perfil.dart';
import 'package:gestor_de_herramientas/screens/widgets_reporte.dart';
import 'package:gestor_de_herramientas/user_roles.dart';

class Reportes extends StatefulWidget {
  const Reportes({super.key});

  @override
  State<Reportes> createState() => _ReportesState();
}

class _ReportesState extends State<Reportes> {
  DateTime _fechaDesde(dynamic value) => value is Timestamp
      ? value
            .toDate() // Si es Timestamp de Firestore lo convierte a DateTime
      : (value is DateTime
            ? value
            : DateTime.now()); // Si ya es DateTime lo usa directo

  // Si el valor existe lo convierte a texto
  String _texto(dynamic value) => value?.toString() ?? '';

  String _fechaCompleta(DateTime fecha) {
    //agrega un cero a la izquierda si el número tiene 1 dígito
    final dia = fecha.day.toString().padLeft(2, '0');
    final mes = fecha.month.toString().padLeft(2, '0');
    final hora = fecha.hour.toString().padLeft(2, '0');
    final minuto = fecha.minute.toString().padLeft(2, '0');
    return '$dia/$mes/${fecha.year} $hora:$minuto';
  }

  String _obtenerEtiquetaFecha(DateTime fecha) {
    final hoy = DateTime.now();
    if (fecha.day == hoy.day &&
        fecha.month == hoy.month &&
        fecha.year == hoy.year) {
      return 'Hoy';
    }
    final ayer = hoy.subtract(const Duration(days: 1));
    if (fecha.day == ayer.day &&
        fecha.month == ayer.month &&
        fecha.year == ayer.year) {
      return 'Ayer';
    }
    const meses = [
      'enero',
      'febrero',
      'marzo',
      'abril',
      'mayo',
      'junio',
      'julio',
      'agosto',
      'septiembre',
      'octubre',
      'noviembre',
      'diciembre',
    ];
    return '${fecha.day} de ${meses[fecha.month - 1]} ${fecha.year}';
  }

  void _mostrarDetalleEspecifico(
    Map<String, dynamic> cambio, // Un item del historial del reporte
    String nombre,
    String marca,
  ) {
    // Muestra un diálogo void porque no necesita devolver nada
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text(
          'Detalles de la Actualización',
          style: TextStyle(
            color: AppColors.text,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            filaDetalle('Herramienta', nombre),

            // Muestra el tipo de acción ya sea En reparacion o Modificado por ejemplo
            if (marca.isNotEmpty) filaDetalle('Marca', marca),
            filaDetalle('Acción/Tipo', _texto(cambio['tipo'])),
            filaDetalle(
              'Fecha y Hora',
              _fechaCompleta(_fechaDesde(cambio['fecha'])),
            ),

            // Busca en 3 campos posibles, si no encuentra ninguno muestra
            //No especificado
            filaDetalle(
              'Usuario',
              _texto(
                cambio['usuario'] ??
                    cambio['tecnicoEmail'] ??
                    'No especificado',
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Descripción del cambio:',
              style: TextStyle(
                color: AppColors.text,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _texto(cambio['descripcion']),
              style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Volver'),
          ),
        ],
      ),
    );
  }

  void _mostrarDetallesHistorial(
    Map<String, dynamic> data, // Datos completos del reporte
    QueryDocumentSnapshot<Map<String, dynamic>>
    documento, // Documento de Firestore
    String rol, // Rol del usuario actual
  ) {
    // Obtiene la lista del historial del reporte y si no hay historial usa lista vacia
    final historial = data['historial'] as List<dynamic>? ?? [];
    final nombre = _texto(data['nombre']);
    final marca = _texto(data['marca']);

    // Intenta obtener la imagen del reporte convertida desde base64
    // Si no hay imagen devuelve null
    final imagen = imagenReporte(data['imagenBase64']);

    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.build_outlined, size: 20),
            const SizedBox(width: 8),
            Text(
              nombre,
              style: const TextStyle(
                color: AppColors.text,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (marca.isNotEmpty) filaDetalle('Marca', marca),
                filaDetalle(
                  'Usuario',
                  _texto(data['email'] ?? data['usuario'] ?? 'No especificado'),
                ),
                filaDetalle(
                  'Fecha',
                  _fechaCompleta(_fechaDesde(data['fecha'])),
                ),
                if (imagen != null) ...[
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.memory(
                      imagen,
                      height: 160,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                const Divider(),
                const Text(
                  'Historial',
                  style: TextStyle(
                    color: AppColors.text,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 8),
                if (historial.isEmpty)
                  const Text(
                    'Sin cambios.',
                    style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                  )
                else
                  // Recorre cada item del historial y lo muestra como ListTile
                  ...historial.map((item) {
                    final cambio = item as Map<String, dynamic>;
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      // Muestra el tipo de cambio, ejemplo: En reparacion
                      title: Text(
                        _texto(cambio['tipo'] ?? 'Modificado'),
                        style: const TextStyle(
                          color: AppColors.text,
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      subtitle: Text(
                        _fechaCompleta(_fechaDesde(cambio['fecha'])),
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 11,
                        ),
                      ),
                      // Flecha a la derecha indicando que es tocable
                      trailing: const Icon(
                        Icons.arrow_forward_ios,
                        size: 12,
                        color: AppColors.textMuted,
                      ),

                      // Al tocar abre _mostrarDetalleEspecifico con ese cambio
                      onTap: () =>
                          _mostrarDetalleEspecifico(cambio, nombre, marca),
                    );
                  }),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
  }

  Future<void> _tomarReporteDirecto(
    QueryDocumentSnapshot<Map<String, dynamic>>
    doc, // Documento del reporte en Firestore
  ) async {
    // Obtiene el usuario autenticado actualmente
    final usuario = FirebaseAuth.instance.currentUser;
    if (usuario == null) return;

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (dialogo) => AlertDialog(
        title: const Text('Tomar herramienta'),
        content: Text(
          '¿Deseas tomar "${_texto(doc.data()['nombre'])}" para reparación?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogo, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogo, true),
            child: const Text('Tomar'),
          ),
        ],
      ),
    );

    // Si el técnico canceló o cerró el diálogo, no hace nada
    if (confirmar != true) return;

    final fecha = DateTime.now();
    final offline = ModoOffline.instance;
    final conectado = await offline.estaConectado();

    if (!conectado) {
      await offline.guardarReparacionPendiente({
        'accion': 'tomar',
        'docId': doc.id,
        'usuarioUid': usuario.uid,
        'usuarioEmail': usuario.email,
        'fecha': fecha,
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Reparacion guardada en SQLite'),
            backgroundColor: AppColors.warning,
          ),
        );
      }
      return;
    }

    // try/catch por si falla la operación en Firestore
    try {
      final data = doc.data();

      // Obtiene el historial actual del reporte
      // y crea una copia para poder modificarla
      final historial = List<dynamic>.from(data['historial'] ?? []);

      // Agrega un nuevo item al historial registrando que el técnico tomó el reporte
      historial.add({
        'tipo': 'En reparación',
        'descripcion': 'Tomado por ${usuario.email}',
        'fecha': fecha,
      });

      // Actualiza el documento del reporte en Firestore
      await FirebaseFirestore.instance
          .collection('reportes')
          .doc(doc.id)
          .update({
            'estado': 'En reparación',
            'tecnicoUid': usuario.uid,
            'tecnicoEmail': usuario.email,
            'fechaTomado': fecha,
            'historial': historial,
            'fechaActualizada': fecha,
          });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Herramienta enviada a reparación'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      debugPrint('Error al tomar reporte: $e');
    }
  }

  Future<void> _editarReporte(
    QueryDocumentSnapshot<Map<String, dynamic>>
    documento, // Documento del reporte en Firestore
  ) async {
    final usuario = FirebaseAuth.instance.currentUser;

    // Carga la descripción actual en el campo de texto
    // Si no existe la descripción usa texto vacío ''
    final controller = TextEditingController(
      text: _texto(documento.data()['descripcion']),
    );

    // Guarda el ID del documento antes de abrir el diálogo
    final idDoc = documento.id;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text(
          'Editar descripción',
          style: TextStyle(color: AppColors.text),
        ),
        content: TextField(
          controller: controller,
          maxLines: 3,
          style: const TextStyle(color: AppColors.text),
          decoration: const InputDecoration(labelText: 'Descripción'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext), // Cierra sin guardar
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () async {
              // Obtiene el texto nuevo sin espacios al inicio y fin
              final nuevaDescripcion = controller.text.trim();
              final historialActual = List<dynamic>.from(
                documento.data()['historial'] ?? [],
              );

              historialActual.add({
                'tipo': 'Modificado',
                'descripcion': nuevaDescripcion,
                'fecha': DateTime.now(),
                'usuario': usuario?.email ?? 'Desconocido',
              });

              Navigator.pop(dialogContext);

              // try/catch por si falla la operación en Firestore
              try {
                await FirebaseFirestore.instance
                    .collection('reportes')
                    .doc(idDoc) // ID guardado antes de abrir el diálogo
                    .update({
                      'descripcion': nuevaDescripcion,
                      'historial': historialActual,
                      'fechaActualizada': DateTime.now(),
                    });

                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Reporte editado'),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              } catch (e) {
                debugPrint('Error: $e');
              }
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final usuario = FirebaseAuth.instance.currentUser;
    if (usuario == null) {
      return const Scaffold(body: Center(child: Text('Debes iniciar sesión')));
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Reportes',
          style: TextStyle(color: AppColors.text, fontWeight: FontWeight.bold),
        ),
        backgroundColor: AppColors.background,
        actions: [
          IconButton(
            icon: const Icon(Icons.person_outline, color: AppColors.text),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const PerfilUsuario()),
            ),
          ),
        ],
      ),
      body: StreamBuilder<String>(
        // Escucha el rol del usuario en tiempo real
        // Si el admin cambia el rol de alguien, la pantalla se actualiza sola
        stream: UserRoles.streamFor(usuario),
        initialData: UserRoles.trabajador, // Rol por defecto mientras carga
        builder: (context, roleSnapshot) {
          // Normaliza el rol para evitar errores
          final rol = UserRoles.normalize(roleSnapshot.data);
          final queryBase = FirebaseFirestore.instance.collection('reportes');

          // Decide qué reportes mostrar según el rol
          final stream = UserRoles.canViewAllReports(rol)
              ? queryBase.snapshots()
              : queryBase.where('uid', isEqualTo: usuario.uid).snapshots();

          //escucha los reportes en tiempo real
          return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: stream,
            builder: (context, snapshot) {
              // Muestra indicador de carga mientras conecta con Firestore
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              // Obtiene los documentos, si no hay devuelve lista vacía
              final docs = snapshot.data?.docs ?? [];

              // Ordena los reportes de más reciente a más antiguo
              docs.sort((a, b) {
                final fechaA = _fechaDesde(a.data()['fecha']);
                final fechaB = _fechaDesde(b.data()['fecha']);
                return fechaB.compareTo(fechaA);
              });
              if (docs.isEmpty) {
                return const Center(
                  child: Text(
                    'No hay reportes',
                    style: TextStyle(color: AppColors.text),
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: docs.length,
                itemBuilder: (context, index) {
                  // Obtiene la fecha del reporte actual
                  final fechaActual = _fechaDesde(docs[index].data()['fecha']);
                  final etiquetaActual = _obtenerEtiquetaFecha(fechaActual);

                  // Decide si mostrar el separador de fecha
                  final mostrarSeparador =
                      index == 0 ||
                      _obtenerEtiquetaFecha(
                            _fechaDesde(docs[index - 1].data()['fecha']),
                          ) !=
                          etiquetaActual; // Fecha anterior diferente a la actual

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (mostrarSeparador)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(4, 12, 0, 8),
                          child: Text(
                            etiquetaActual,
                            style: const TextStyle(
                              color: AppColors.text,
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),

                      // Card del reporte con todas sus acciones
                      itemReporte(
                        docs[index],
                        rol,
                        onTomarReporte: _tomarReporteDirecto,
                        onVerDetalles: _mostrarDetallesHistorial,
                        onEditar: _editarReporte,
                        texto: _texto,
                        fechaCompleta:
                            _fechaCompleta, // Función de formato de fecha
                        fechaDesde:
                            _fechaDesde, // Función de conversión de fecha
                      ),
                    ],
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
