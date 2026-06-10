import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:gestor_de_herramientas/app_theme.dart';
import 'package:gestor_de_herramientas/screens/form_report.dart';
import 'package:gestor_de_herramientas/user_roles.dart';

/// Widget reutilizable que muestra un ícono + texto dentro de una etiqueta
Widget datoEtiquetaHerramienta(IconData icono, String texto, Color color) {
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
        Flexible(
          child: Text(
            texto,
            overflow:
                TextOverflow.ellipsis, //Corta el texto con "..." si no cabe
            maxLines: 1,
            style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
          ),
        ),
      ],
    ),
  );
}

Widget resumenChipHerramienta(String etiqueta, int cantidad, Color color) {
  return Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: color.withValues(alpha: 0.4)),
    ),
    child: Row(
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$cantidad',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            Text(
              etiqueta,
              style: const TextStyle(fontSize: 12, color: AppColors.text),
            ),
          ],
        ),
      ],
    ),
  );
}

Widget cardDisponible(
  Map<String, dynamic> herramienta,
  String rol, {
  required String Function(dynamic) str,
  required String Function(dynamic) marca,
  required Future<void> Function(Map<String, dynamic>) onUsar,
  required Future<void> Function(Map<String, dynamic>) onEditar,
  required Future<void> Function(Map<String, dynamic>) onEliminar,
}) {
  final puedeGestionar = UserRoles.canManageTools(rol);

  return Container(
    margin: const EdgeInsets.only(bottom: 10),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: AppColors.border),
    ),
    child: ListTile(
      leading: const Icon(
        Icons.inventory_2_outlined,
        color: Colors.green,
        size: 24,
      ),
      title: Text(
        str(herramienta['nombre']),
        style: const TextStyle(
          color: AppColors.text,
          fontWeight: FontWeight.bold,
          fontSize: 15,
        ),
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Row(
          children: [
            datoEtiquetaHerramienta(
              Icons.sell_outlined,
              str(herramienta['id']),
              AppColors.accentBlue,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Tooltip(
                message: marca(herramienta['marca']),
                child: datoEtiquetaHerramienta(
                  Icons.circle,
                  marca(herramienta['marca']),
                  Colors.green,
                ),
              ),
            ),
          ],
        ),
      ),
      // Menú con las acciones disponibles según el rol
      trailing: PopupMenuButton<String>(
        icon: const Icon(Icons.more_vert, color: AppColors.textMuted),
        onSelected: (accion) {
          if (accion == 'usar') onUsar(herramienta);
          if (accion == 'editar') onEditar(herramienta);
          if (accion == 'eliminar') onEliminar(herramienta);
        },
        itemBuilder: (menu) => [
          const PopupMenuItem(value: 'usar', child: Text('Usar')),
          if (puedeGestionar)
            const PopupMenuItem(value: 'editar', child: Text('Editar')),
          if (puedeGestionar)
            const PopupMenuItem(value: 'eliminar', child: Text('Eliminar')),
        ],
      ),
    ),
  );
}

Widget cardEnUso(
  QueryDocumentSnapshot<Map<String, dynamic>> documento,
  String rol,
  BuildContext context, {
  required String Function(dynamic) str,
  required String Function(dynamic) marca,
  required Future<void> Function(QueryDocumentSnapshot<Map<String, dynamic>>)
  onEntregar,
  required String uidActual,
}) {
  final datos = documento.data();
  final esMia = datos['uid'] == uidActual;
  final puedeEntregar = esMia || UserRoles.canManageTools(rol);

  return Container(
    margin: const EdgeInsets.only(bottom: 10),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: AppColors.border),
    ),
    child: ListTile(
      leading: const Icon(
        Icons.handyman_outlined,
        color: Colors.orange,
        size: 24,
      ),
      title: Text(
        str(datos['nombre']),
        style: const TextStyle(
          color: AppColors.text,
          fontWeight: FontWeight.bold,
          fontSize: 15,
        ),
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                datoEtiquetaHerramienta(
                  Icons.sell_outlined,
                  str(datos['id']),
                  AppColors.accentBlue,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Tooltip(
                    message: marca(datos['marca']),
                    child: datoEtiquetaHerramienta(
                      Icons.circle,
                      marca(datos['marca']),
                      Colors.orange,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            datoEtiquetaHerramienta(
              Icons.person_outline,
              str(datos['usuario']),
              AppColors.textMuted,
            ),
          ],
        ),
      ),
      trailing: PopupMenuButton<String>(
        icon: const Icon(Icons.more_vert, color: AppColors.textMuted),
        onSelected: (accion) {
          if (accion == 'reportar') {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => FormRep(
                  idHerramienta: str(datos['id']),
                  nombreHerramienta: str(datos['nombre']),
                  marcaHerramienta: marca(datos['marca']),
                ),
              ),
            );
          }
          if (accion == 'entregar') onEntregar(documento);
        },
        itemBuilder: (menu) => [
          const PopupMenuItem(value: 'reportar', child: Text('Reportar')),
          if (puedeEntregar)
            const PopupMenuItem(value: 'entregar', child: Text('Entregar')),
        ],
      ),
    ),
  );
}
