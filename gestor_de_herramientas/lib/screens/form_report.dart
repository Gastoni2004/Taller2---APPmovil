import 'dart:convert'; // Para convertir imagen a base64
import 'dart:typed_data'; // Para manejar bytes de la imagen
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:gestor_de_herramientas/app_theme.dart';
import 'package:gestor_de_herramientas/modo_offline.dart';
import 'package:image_picker/image_picker.dart'; // Para abrir cámara o galería

String herramientaEnUso = '';
String marcaHerramienta = '';

class FormRep extends StatefulWidget {
  // Datos que recibe desde la pantalla anterior
  final String idHerramienta;
  final String nombreHerramienta;
  final String marcaHerramienta;

  const FormRep({
    super.key,
    required this.idHerramienta,
    required this.nombreHerramienta,
    required this.marcaHerramienta,
  });

  @override
  State<FormRep> createState() => _FormRepState();
}

class _FormRepState extends State<FormRep> {
  final _formKey = GlobalKey<FormState>(); // Llave para validar el formulario
  bool _isLoading = false;
  // Campo de descripción
  final TextEditingController _descController = TextEditingController();
  Uint8List? _imagenBytes; // Bytes de la imagen para mostrarla en pantalla
  String? _imagenBase64; // Imagen convertida a texto para guardar en Firestore

  Future<void> _seleccionarImagen(ImageSource origen) async {
    // origen puede ser ImageSource.camera o ImageSource.gallery
    final imagen = await ImagePicker().pickImage(
      source: origen,
      maxWidth: 900,
      imageQuality: 60,
    );

    if (imagen == null) return;

    // Lee la imagen como bytes (datos crudos)
    final bytes = await imagen.readAsBytes();
    setState(() {
      _imagenBytes = bytes; // Para mostrar la imagen en pantalla
      _imagenBase64 = base64Encode(
        bytes,
      ); // Para guardar en Firestore como texto
    });
  }

  @override
  void dispose() {
    _descController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(title: const Text('Nuevo reporte')),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Icon(
                            Icons.report_problem_outlined,
                            color: AppColors.warning,
                            size: 54,
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Reporte',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: AppColors.text,
                            ),
                          ),
                          const SizedBox(height: 20),
                          TextFormField(
                            controller: _descController,
                            maxLines: 5,
                            style: const TextStyle(color: AppColors.text),
                            decoration: const InputDecoration(
                              labelText: 'Descripcion del problema',
                              alignLabelWithHint: true,
                              prefixIcon: Icon(Icons.edit_note_outlined),
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Por favor escriba el reporte';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () =>
                                      _seleccionarImagen(ImageSource.camera),
                                  icon: const Icon(Icons.camera_alt_outlined),
                                  label: const Text('Tomar foto'),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () =>
                                      _seleccionarImagen(ImageSource.gallery),
                                  icon: const Icon(Icons.image_outlined),
                                  label: Text(
                                    _imagenBytes == null
                                        ? 'Galeria'
                                        : 'Cambiar',
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (_imagenBytes != null)
                            const Padding(
                              padding: EdgeInsets.only(top: 8),
                              child: Text(
                                'Imagen agregada al reporte',
                                style: TextStyle(
                                  color: AppColors.textMuted,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          // Muestra la imagen seleccionada si existe
                          if (_imagenBytes != null) ...[
                            const SizedBox(height: 10),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.memory(
                                _imagenBytes!, // Vista previa de la imagen
                                height: 150,
                                width: double.infinity,
                                fit: BoxFit.cover,
                              ),
                            ),
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton.icon(
                                onPressed: () {
                                  setState(() {
                                    _imagenBytes = null;
                                    _imagenBase64 = null;
                                  });
                                },
                                icon: const Icon(Icons.delete_outline),
                                label: const Text('Quitar imagen'),
                              ),
                            ),
                          ],
                          const SizedBox(height: 20),
                          ElevatedButton.icon(
                            onPressed: _isLoading
                                ? null
                                : () async {
                                    if (_formKey.currentState?.validate() ??
                                        false) {
                                      _formKey.currentState?.save();
                                      final messenger = ScaffoldMessenger.of(
                                        context,
                                      );
                                      final navigator = Navigator.of(context);

                                      FocusScope.of(context).unfocus();
                                      setState(() => _isLoading = true);
                                      await Future.delayed(
                                        const Duration(seconds: 1),
                                      );

                                      final descripcion = _descController.text
                                          .trim();
                                      final fechaReporte = DateTime.now();

                                      final usuario =
                                          FirebaseAuth.instance.currentUser!;
                                      final reporte = {
                                        'idHerramienta': widget.idHerramienta,
                                        'nombre': widget.nombreHerramienta,
                                        'marca': widget.marcaHerramienta,
                                        'descripcion': descripcion,
                                        'fecha': fechaReporte,
                                        'estado': 'Pendiente',
                                        if (_imagenBase64 != null)
                                          'imagenBase64': _imagenBase64,
                                        'historial': [
                                          {
                                            'tipo': 'Original',
                                            'descripcion': descripcion,
                                            'fecha': fechaReporte,
                                            'usuario': usuario.email,
                                          },
                                        ],
                                        'uid': usuario.uid,
                                        'usuario': usuario.email,
                                      };
                                      final offline = ModoOffline.instance;
                                      final conectado = await offline
                                          .estaConectado();

                                      if (conectado) {
                                        await FirebaseFirestore.instance
                                            .collection('reportes')
                                            .add(reporte);
                                      } else {
                                        await offline.guardarReportePendiente(
                                          reporte,
                                        );
                                      }
                                      // Verifica que la pantalla siga abierta
                                      if (!mounted) return;
                                      // Desactiva el indicador de carga
                                      setState(() => _isLoading = false);

                                      messenger.showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            conectado
                                                ? 'Reporte enviado'
                                                : 'Reporte guardado en SQLite',
                                          ),
                                          backgroundColor: conectado
                                              ? Colors.green
                                              : AppColors.warning,
                                        ),
                                      );
                                      navigator
                                          .pop(); //Vuelve a la pantalla anterior
                                    }
                                  },
                            icon: const Icon(Icons.send_outlined),
                            label: const Text('Enviar'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        if (_isLoading)
          Container(
            color: Colors.black.withValues(alpha: 0.5),
            child: const Center(
              child: SizedBox(
                height: 60,
                width: 60,
                child: CircularProgressIndicator(
                  strokeWidth: 5,
                  color: Colors.white,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
