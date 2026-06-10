import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:gestor_de_herramientas/app_theme.dart';
import 'package:gestor_de_herramientas/user_roles.dart';

//Convierte un valor base64 almacenado en Firestore a bytes de imagen
//Retorna null si el valor está vacío o si el base64 es inválido
Uint8List? imagenReporte(dynamic value) {
  // Convierte a String, si es null, usa cadena vacía
  final texto = value?.toString() ?? '';
  if (texto.isEmpty) return null;

  try {
    return base64Decode(texto); // Decodifica el base64 a bytes
  } catch (_) {
    return null;
  }
}

Widget filaDetalle(String etiqueta, String valor) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: '$etiqueta: ',
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: AppColors.text,
            ),
          ),
          TextSpan(
            text: valor,
            style: const TextStyle(color: AppColors.text),
          ),
        ],
      ),
    ),
  );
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

Widget itemReporte(
  //snapshot del documento Firestore con los datos del reporte
  QueryDocumentSnapshot<Map<String, dynamic>> documento,
  String rol, {
  required Future<void> Function(QueryDocumentSnapshot<Map<String, dynamic>>)
  onTomarReporte,
  required void Function(
    Map<String, dynamic>,
    QueryDocumentSnapshot<Map<String, dynamic>>,
    String,
  )
  onVerDetalles,
  required Future<void> Function(QueryDocumentSnapshot<Map<String, dynamic>>)
  onEditar,
  required String Function(dynamic) texto, // valores dinámicos a string
  required String Function(DateTime)
  fechaCompleta, // formatea datetime a string
  required DateTime Function(dynamic) fechaDesde, // valor dinamico a datetime
}) {
  final data = documento.data();
  final estado = texto(data['estado']).isEmpty
      ? 'Pendiente'
      : texto(data['estado']);
  final imagen = imagenReporte(data['imagenBase64']);
  final colorEstado = (estado == 'Reparado' || estado == 'Entregado')
      ? AppColors.accent
      : AppColors.warning;
  final esAutorizado =
      UserRoles.isAdmin(rol) ||
      UserRoles.isSupervisor(rol) ||
      rol.toLowerCase() == 'tecnico';

  return Container(
    margin: const EdgeInsets.only(bottom: 10),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: AppColors.border),
    ),
    child: ExpansionTile(
      shape: const Border(),
      collapsedShape: const Border(),
      tilePadding: const EdgeInsets.symmetric(horizontal: 12),
      childrenPadding: const EdgeInsets.all(12),
      leading: Icon(
        (estado == 'Reparado' || estado == 'Entregado')
            ? Icons.check_circle
            : Icons.report_problem,
        color: colorEstado,
      ),
      title: Text(
        texto(data['nombre']),
        style: const TextStyle(
          color: AppColors.text,
          fontWeight: FontWeight.bold,
          fontSize: 15,
        ),
      ),
      subtitle: Row(
        children: [
          _datoEtiqueta(
            Icons.sell_outlined,
            texto(data['idHerramienta']),
            AppColors.accentBlue,
          ),
          const SizedBox(width: 6),
          _datoEtiqueta(Icons.circle, estado, colorEstado),
        ],
      ),
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Fecha: ${fechaCompleta(fechaDesde(data['fechaActualizada'] ?? data['fecha']))}',
              style: const TextStyle(color: AppColors.text, fontSize: 13),
            ),
            const SizedBox(height: 6),
            Text(
              texto(data['descripcion']).isEmpty
                  ? 'Sin descripción'
                  : texto(data['descripcion']),
              style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
            ),
            if (imagen != null) ...[
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.memory(
                  imagen,
                  height: 150,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
            ],
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (estado.toLowerCase() == 'pendiente' && esAutorizado)
                  TextButton.icon(
                    icon: const Icon(
                      Icons.build,
                      size: 18,
                      color: AppColors.warning,
                    ),
                    label: const Text(
                      'Reparar',
                      style: TextStyle(color: AppColors.warning),
                    ),
                    onPressed: () => onTomarReporte(documento),
                  ),
                TextButton.icon(
                  icon: const Icon(Icons.history, size: 18),
                  label: const Text('Ver Detalles'),
                  onPressed: () => onVerDetalles(data, documento, rol),
                ),
                if (UserRoles.isAdmin(rol) || UserRoles.isSupervisor(rol))
                  IconButton(
                    icon: const Icon(
                      Icons.edit,
                      color: AppColors.text,
                      size: 20,
                    ),
                    onPressed: () => onEditar(documento),
                  ),
              ],
            ),
          ],
        ),
      ],
    ),
  );
}
