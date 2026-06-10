import 'package:flutter/material.dart';
import 'package:gestor_de_herramientas/app_theme.dart';
import 'package:gestor_de_herramientas/screens/herramientas.dart';
import 'package:gestor_de_herramientas/screens/perfil.dart';
import 'package:gestor_de_herramientas/screens/tecnico_inicio.dart';
import 'package:gestor_de_herramientas/screens/reportes.dart';
import 'package:gestor_de_herramientas/screens/_historial.dart';
import 'package:gestor_de_herramientas/screens/dashboard_admin.dart';
import 'package:gestor_de_herramientas/screens/usuarios_roles.dart';

class StaffInicio extends StatelessWidget {
  final String rolUsuario;

  const StaffInicio({super.key, required this.rolUsuario});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Panel Administrativo',
          style: TextStyle(color: AppColors.text, fontWeight: FontWeight.bold),
        ),
        backgroundColor: AppColors.background,
        elevation: 0,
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
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 16),
            _TarjetaModulo(
              titulo: "Dashboard Administrativo",
              subtitulo: "Metricas, graficos y actividad reciente",
              icono: Icons.dashboard_outlined,
              colorIcono: Colors.teal,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const DashboardAdmin(),
                  ),
                );
              },
            ),
            _TarjetaModulo(
              titulo: "Módulo de Reportes",
              subtitulo: "Ver todos los reportes del personal",
              icono: Icons.assignment_outlined,
              colorIcono: Colors.redAccent,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const Reportes()),
                );
              },
            ),
            _TarjetaModulo(
              titulo: "Módulo de Reparaciones",
              subtitulo: "Control de taller y herramientas dañadas",
              icono: Icons.build_outlined,
              colorIcono: Colors.orangeAccent,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const TecnicoInicio(),
                  ),
                );
              },
            ),
            _TarjetaModulo(
              titulo: "Módulo de Herramientas",
              subtitulo: "Ver disponibles y en uso globales",
              icono: Icons.inventory_2_outlined,
              colorIcono: Colors.greenAccent,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const Herramientas()),
                );
              },
            ),
            _TarjetaModulo(
              titulo: "Módulo de Historial",
              subtitulo: "Auditoría completa de movimientos",
              icono: Icons.history_outlined,
              colorIcono: Colors.blueAccent,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const Historial()),
                );
              },
            ),
            _TarjetaModulo(
              titulo: "Módulo de Usuarios",
              subtitulo: "Control de roles y personal authorized",
              icono: Icons.people_alt_outlined,
              colorIcono: Colors.purpleAccent,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => UsuariosRoles(miRol: rolUsuario),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _TarjetaModulo extends StatelessWidget {
  final String titulo;
  final String subtitulo;
  final IconData icono;
  final Color colorIcono;
  final VoidCallback onTap;

  const _TarjetaModulo({
    required this.titulo,
    required this.subtitulo,
    required this.icono,
    required this.colorIcono,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.soft,
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: colorIcono.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icono, color: colorIcono, size: 26),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: const TextStyle(
                    color: AppColors.text,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitulo,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: onTap,
            style: TextButton.styleFrom(padding: EdgeInsets.zero),
            child: const Row(
              children: [
                Text(
                  "Abrir",
                  style: TextStyle(
                    color: Colors.blueAccent,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(width: 4),
                Icon(Icons.arrow_forward, color: Colors.blueAccent, size: 16),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
