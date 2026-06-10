import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:gestor_de_herramientas/app_theme.dart';
import 'package:gestor_de_herramientas/screens/perfil.dart';
import 'package:gestor_de_herramientas/user_roles.dart';

class Historial extends StatefulWidget {
  const Historial({super.key});

  @override
  State<Historial> createState() => _HistorialState();
}

class _HistorialState extends State<Historial> {
  //convierte Timestamp de Firestore a DateTime
  DateTime _fechaDesde(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return DateTime.now();
  }

  String _fechaCompleta(DateTime fecha) {
    final dia = fecha.day.toString().padLeft(2, '0');
    final mes = fecha.month.toString().padLeft(2, '0');
    final hora = fecha.hour.toString().padLeft(2, '0');
    final minuto = fecha.minute.toString().padLeft(2, '0');
    return '$dia/$mes/${fecha.year} $hora:$minuto';
  }

  String _texto(dynamic value) => value?.toString() ?? '';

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

    final meses = [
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

  Widget _datoEtiqueta(IconData icono, String texto, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.background.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icono, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            texto,
            style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _itemHistorial(Map<String, dynamic> data) {
    final fecha = _fechaDesde(data['fecha']);
    final estado = _texto(data['estado']);
    final nombre = _texto(data['nombre']);
    final marca = _texto(data['marca']);
    final accionPor = _texto(data['accionPor']);

    // Si el estado es 'Eliminada' usa color rojo, si no usa el color acento
    final esEliminada = estado == 'Eliminada';
    final colorEstado = esEliminada ? AppColors.danger : AppColors.accent;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                // Ícono según estado
                Icon(
                  esEliminada ? Icons.delete_outline : Icons.check_circle,
                  color: colorEstado,
                  size: 24,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        nombre.isEmpty ? 'Herramienta' : nombre,
                        style: const TextStyle(
                          color: AppColors.text,
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          _datoEtiqueta(
                            Icons.sell_outlined,
                            _texto(data['id']),
                            AppColors.accentBlue,
                          ),
                          const SizedBox(width: 6),
                          _datoEtiqueta(Icons.circle, estado, colorEstado),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(color: AppColors.border, height: 20),
            Text.rich(
              TextSpan(
                children: [
                  const TextSpan(
                    text: 'Fecha: ',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppColors.text,
                    ),
                  ),
                  TextSpan(
                    text: _fechaCompleta(fecha),
                    style: const TextStyle(color: AppColors.text),
                  ),
                ],
              ),
            ),
            if (marca.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text.rich(
                TextSpan(
                  children: [
                    const TextSpan(
                      text: 'Marca: ',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.text,
                      ),
                    ),
                    TextSpan(
                      text: marca,
                      style: const TextStyle(color: AppColors.text),
                    ),
                  ],
                ),
              ),
            ],
            if (accionPor.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text.rich(
                TextSpan(
                  children: [
                    const TextSpan(
                      text: 'Usuario: ',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.text,
                      ),
                    ),
                    TextSpan(
                      text: accionPor,
                      style: const TextStyle(color: AppColors.textMuted),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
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
          'Historial',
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
        //escucha el rol en tiempo real
        stream: UserRoles.streamFor(usuario),
        initialData: UserRoles.trabajador,
        builder: (context, roleSnapshot) {
          final rol = UserRoles.normalize(roleSnapshot.data);

          final queryBase = FirebaseFirestore.instance.collection(
            'historial_entregas',
          );

          // Decide qué historial mostrar según el rol
          final historialStream =
              (rol == UserRoles.admin || rol == UserRoles.supervisor)
              ? queryBase.orderBy('fecha', descending: true).snapshots()
              : queryBase
                    .where('uid', isEqualTo: usuario.uid)
                    .snapshots(); // Técnico/trabajador ven solo el suyo

          return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: historialStream,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              final docs = snapshot.data?.docs ?? [];

              // Ordena por fecha descendente
              docs.sort((a, b) {
                final fechaA = _fechaDesde(a.data()['fecha']);
                final fechaB = _fechaDesde(b.data()['fecha']);
                return fechaB.compareTo(fechaA);
              });

              if (docs.isEmpty) {
                return const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.history_toggle_off,
                        color: AppColors.textMuted,
                        size: 58,
                      ),
                      SizedBox(height: 10),
                      Text(
                        'No hay historial',
                        style: TextStyle(color: AppColors.text),
                      ),
                    ],
                  ),
                );
              }

              // Lista agrupada por fecha
              return ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: docs.length,
                itemBuilder: (context, index) {
                  final dataActual = docs[index].data();
                  final fechaActual = _fechaDesde(dataActual['fecha']);
                  final etiquetaActual = _obtenerEtiquetaFecha(fechaActual);

                  // Muestra separador si es el primero o si cambió el día
                  bool mostrarSeparador =
                      index == 0 ||
                      _obtenerEtiquetaFecha(
                            _fechaDesde(docs[index - 1].data()['fecha']),
                          ) !=
                          etiquetaActual;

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
                      _itemHistorial(dataActual),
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
