import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:gestor_de_herramientas/app_theme.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class MobileScannerSimple extends StatefulWidget {
  const MobileScannerSimple({super.key});

  @override
  State<MobileScannerSimple> createState() => _MobileScannerSimpleState();
}

class _MobileScannerSimpleState extends State<MobileScannerSimple> {
  Barcode? _barcode;
  bool _isLoading = false;

  void _handleBarcode(BarcodeCapture barcodes) {
    if (mounted) {
      setState(() {
        _barcode = barcodes.barcodes.firstOrNull;
      });
    }
  }

  Future<void> azar() async {
    setState(() => _isLoading = true);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    final todasSnapshot = await FirebaseFirestore.instance
        .collection('herramientas_catalogo')
        .get();

    final enUsoSnapshot = await FirebaseFirestore.instance
        .collection('herramientas_en_uso')
        .get();

    if (!mounted) return;

    final idsEnUso = enUsoSnapshot.docs
        .map((doc) => doc['id'] as String)
        .toSet();

    final disponibles = todasSnapshot.docs
        .where((doc) => !idsEnUso.contains(doc['id']))
        .toList();

    if (disponibles.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('No hay herramientas disponibles'),
          backgroundColor: Colors.red,
        ),
      );
      setState(() => _isLoading = false);
      return;
    }

    final elegida = disponibles[Random().nextInt(disponibles.length)];
    final data = elegida.data();

    await FirebaseFirestore.instance.collection('herramientas_en_uso').add({
      'id': data['id'],
      'nombre': data['nombre'],
      'marca': data['marca'],
      'fecha': DateTime.now(),
      'uid': FirebaseAuth.instance.currentUser!.uid,
      'usuario': FirebaseAuth.instance.currentUser!.email,
    });

    if (!mounted) return;
    setState(() => _isLoading = false);

    messenger.showSnackBar(
      SnackBar(
        content: Text('${data['nombre']} registrada en uso'),
        backgroundColor: Colors.green,
      ),
    );

    navigator.pop();
  }

  Widget _buildScanOverlay() {
    return Center(
      child: SizedBox(
        width: 250,
        height: 250,
        child: Stack(
          children: [
            Positioned(top: 0, left: 0, child: _corner()),
            Positioned(
              top: 0,
              right: 0,
              child: Transform.rotate(angle: pi / 2, child: _corner()),
            ),
            Positioned(
              bottom: 0,
              left: 0,
              child: Transform.rotate(angle: -pi / 2, child: _corner()),
            ),
            Positioned(
              bottom: 0,
              right: 0,
              child: Transform.rotate(angle: pi, child: _corner()),
            ),
          ],
        ),
      ),
    );
  }

  Widget _corner() {
    return Container(
      width: 28,
      height: 28,
      decoration: const BoxDecoration(
        border: Border(
          top: BorderSide(color: Colors.greenAccent, width: 4),
          left: BorderSide(color: Colors.greenAccent, width: 4),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          MobileScanner(onDetect: _handleBarcode),
          _buildScanOverlay(),
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              decoration: const BoxDecoration(
                color: Color.fromRGBO(16, 24, 22, 0.92),
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    _barcode == null
                        ? Icons.qr_code_scanner
                        : Icons.check_circle_outline,
                    color: _barcode == null
                        ? Colors.white54
                        : Colors.greenAccent,
                    size: 28,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _barcode == null
                        ? 'Apunta la cámara al código QR'
                        : _barcode!.displayValue ?? 'Sin valor',
                    style: TextStyle(
                      color: _barcode == null ? Colors.white54 : Colors.white,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _isLoading ? null : azar,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.greenAccent,
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: _isLoading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.black,
                              ),
                            )
                          : const Icon(Icons.handyman_outlined),
                      label: const Text(
                        'Registrar herramienta',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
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
      ),
    );
  }
}
