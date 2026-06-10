import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:gestor_de_herramientas/app_theme.dart';

class PantallaObservacion extends StatefulWidget {
  final String nombreHerramienta;
  const PantallaObservacion({super.key, required this.nombreHerramienta});

  @override
  State<PantallaObservacion> createState() => _PantallaObservacionState();
}

class _PantallaObservacionState extends State<PantallaObservacion> {
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Marcar como reparado')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Confirma que "${widget.nombreHerramienta}" ya esta reparada.',
              style: const TextStyle(color: AppColors.text),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _ctrl,
              maxLines: 4,
              style: const TextStyle(color: AppColors.text),
              decoration: const InputDecoration(
                labelText: 'Observacion de la reparacion',
                hintText: 'Ej: Se cambio cable y se probo funcionamiento',
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () => Navigator.pop(context, _ctrl.text.trim()),
              icon: const Icon(Icons.check),
              label: const Text('Confirmar reparacion'),
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: () => Navigator.pop(context, null),
              child: const Text('Cancelar'),
            ),
          ],
        ),
      ),
    );
  }
}

Widget datoEtiqueta(IconData icono, String texto, Color color) {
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
            overflow: TextOverflow.ellipsis,
            maxLines: 1,
            style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
          ),
        ),
      ],
    ),
  );
}

Widget resumenChip(String etiqueta, int cantidad, Color color) {
  return Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: color.withValues(alpha: 0.4)),
    ),
    child: Row(
      children: [
        Icon(Icons.circle, color: color, size: 12),
        const SizedBox(width: 8),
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

Widget cardEnReparacion(
  QueryDocumentSnapshot<Map<String, dynamic>> documento, {
  required String Function(dynamic) str,
  required String Function(dynamic) marca,
  required String Function(DateTime) fechaCompleta,
  required List<Map<String, dynamic>> Function(Map<String, dynamic>)
  historialDesde,
  required Future<void> Function(QueryDocumentSnapshot<Map<String, dynamic>>)
  onMarcarReparado,
}) {
  final datos = documento.data();
  final historial = historialDesde(datos);
  final ultima = historial.last;
  final fechaTomado = fechaCompleta(ultima['fecha'] as DateTime);

  return Container(
    margin: const EdgeInsets.only(bottom: 10),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: AppColors.border),
    ),
    child: Column(
      children: [
        ListTile(
          leading: const Icon(
            Icons.build_outlined,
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
            child: Row(
              children: [
                datoEtiqueta(
                  Icons.sell_outlined,
                  str(datos['idHerramienta']),
                  AppColors.accentBlue,
                ),
                const SizedBox(width: 6),
                if (str(datos['marca']).isNotEmpty)
                  Flexible(
                    child: Tooltip(
                      message: marca(datos['marca']),
                      child: datoEtiqueta(
                        Icons.circle,
                        marca(datos['marca']),
                        Colors.orange,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          trailing: PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert, color: AppColors.textMuted),
            onSelected: (accion) {
              if (accion == 'reparado') onMarcarReparado(documento);
            },
            itemBuilder: (menu) => [
              const PopupMenuItem(
                value: 'reparado',
                child: Text('Marcar reparado'),
              ),
            ],
          ),
        ),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.only(
              bottomLeft: Radius.circular(10),
              bottomRight: Radius.circular(10),
            ),
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Tomado el: $fechaTomado',
                style: const TextStyle(color: AppColors.text, fontSize: 13),
              ),
              Text(
                'Técnico: ${str(datos['tecnicoEmail'])}',
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

Widget cardReparada(
  QueryDocumentSnapshot<Map<String, dynamic>> documento, {
  required String Function(dynamic) str,
  required String Function(dynamic) marca,
  required String Function(DateTime) fechaCompleta,
  required List<Map<String, dynamic>> Function(Map<String, dynamic>)
  historialDesde,
  required Future<void> Function(QueryDocumentSnapshot<Map<String, dynamic>>)
  onEntregar,
}) {
  final datos = documento.data();
  final historial = historialDesde(datos);
  final ultima = historial.last;
  final fechaReparado = fechaCompleta(ultima['fecha'] as DateTime);
  final observacion = str(datos['observacionReparacion']);

  return Container(
    margin: const EdgeInsets.only(bottom: 10),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: AppColors.border),
    ),
    child: Column(
      children: [
        ListTile(
          leading: const Icon(
            Icons.check_circle_outline,
            color: Colors.green,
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
            child: Row(
              children: [
                datoEtiqueta(
                  Icons.sell_outlined,
                  str(datos['idHerramienta']),
                  AppColors.accentBlue,
                ),
                const SizedBox(width: 6),
                if (str(datos['marca']).isNotEmpty)
                  Flexible(
                    child: Tooltip(
                      message: marca(datos['marca']),
                      child: datoEtiqueta(
                        Icons.circle,
                        marca(datos['marca']),
                        Colors.green,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          trailing: PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert, color: AppColors.textMuted),
            onSelected: (accion) {
              if (accion == 'entregar') onEntregar(documento);
            },
            itemBuilder: (menu) => [
              const PopupMenuItem(value: 'entregar', child: Text('Entregar')),
            ],
          ),
        ),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: const BoxDecoration(
            color: AppColors.surfaceLight,
            borderRadius: BorderRadius.only(
              bottomLeft: Radius.circular(10),
              bottomRight: Radius.circular(10),
            ),
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Reparado el: $fechaReparado',
                style: const TextStyle(color: AppColors.text, fontSize: 13),
              ),
              Text(
                'Técnico: ${str(datos['reparadoPor'])}',
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 13,
                ),
              ),
              if (observacion.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  'Observacion: $observacion',
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 13,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    ),
  );
}

Widget cardPendiente(
  QueryDocumentSnapshot<Map<String, dynamic>> documento,
  BuildContext sheetContext, {
  required String Function(dynamic) str,
  required String Function(dynamic) marca,
  required DateTime Function(dynamic) fecha,
  required String Function(DateTime) fechaCompleta,
  required Future<void> Function(QueryDocumentSnapshot<Map<String, dynamic>>)
  onTomarReporte,
}) {
  final datos = documento.data();
  final fechaStr = fechaCompleta(fecha(datos['fecha']));

  return Container(
    margin: const EdgeInsets.only(bottom: 10),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: AppColors.border),
    ),
    child: Column(
      children: [
        ListTile(
          leading: const Icon(
            Icons.report_problem_outlined,
            color: Colors.amber,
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
            child: Row(
              children: [
                datoEtiqueta(
                  Icons.sell_outlined,
                  str(datos['idHerramienta']),
                  AppColors.accentBlue,
                ),
                const SizedBox(width: 6),
                if (str(datos['marca']).isNotEmpty)
                  datoEtiqueta(
                    Icons.circle,
                    marca(datos['marca']),
                    Colors.amber,
                  ),
              ],
            ),
          ),
          trailing: PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert, color: AppColors.textMuted),
            onSelected: (accion) {
              if (accion == 'tomar') {
                Navigator.pop(sheetContext);
                onTomarReporte(documento);
              }
            },
            itemBuilder: (menu) => [
              const PopupMenuItem(
                value: 'tomar',
                child: Text('Tomar para reparación'),
              ),
            ],
          ),
        ),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: const BoxDecoration(
            color: AppColors.surfaceLight,
            borderRadius: BorderRadius.only(
              bottomLeft: Radius.circular(10),
              bottomRight: Radius.circular(10),
            ),
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Reportado: $fechaStr',
                style: const TextStyle(color: AppColors.text, fontSize: 13),
              ),
              const SizedBox(height: 4),
              Text(
                'Descripción: ${str(datos['descripcion'])}',
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
