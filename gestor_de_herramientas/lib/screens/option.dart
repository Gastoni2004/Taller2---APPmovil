import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:gestor_de_herramientas/app_theme.dart';
import 'package:gestor_de_herramientas/screens/_historial.dart';
import 'package:gestor_de_herramientas/screens/reportes.dart';
import 'package:gestor_de_herramientas/screens/herramientas.dart';
import 'package:gestor_de_herramientas/screens/tecnico_inicio.dart';
import 'package:gestor_de_herramientas/screens/staff_inicio.dart';
import 'package:gestor_de_herramientas/user_roles.dart';

class Principal extends StatefulWidget {
  const Principal({super.key});

  @override
  State<Principal> createState() => _PrincipalState();
}

class _PrincipalState extends State<Principal> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final usuario = FirebaseAuth.instance.currentUser;

    if (usuario == null) {
      return const Scaffold(body: Center(child: Text('Debes iniciar sesión')));
    }

    return StreamBuilder<String>(
      stream: UserRoles.streamFor(usuario),
      initialData: UserRoles.trabajador,
      builder: (context, snapshot) {
        final rol = UserRoles.normalize(snapshot.data);

        final esAdminOSupervisor =
            UserRoles.isAdmin(rol) || UserRoles.isSupervisor(rol);
        final esTecnico = UserRoles.isTecnico(rol);

        if (esAdminOSupervisor) {
          return StaffInicio(rolUsuario: rol);
        }

        final paginas = esTecnico
            ? const [Reportes(), TecnicoInicio(), Historial()]
            : const [Reportes(), Herramientas(), Historial()];

        final indiceSeguro = _currentIndex.clamp(0, paginas.length - 1);

        final List<NavigationDestination> botonesMenu = esTecnico
            ? const [
                NavigationDestination(
                  icon: Icon(Icons.assignment_outlined),
                  selectedIcon: Icon(Icons.assignment),
                  label: 'Reportes',
                ),
                NavigationDestination(
                  icon: Icon(Icons.build_outlined),
                  selectedIcon: Icon(Icons.build),
                  label: 'Reparaciones',
                ),
                NavigationDestination(
                  icon: Icon(Icons.history_outlined),
                  selectedIcon: Icon(Icons.history),
                  label: 'Historial',
                ),
              ]
            : const [
                NavigationDestination(
                  icon: Icon(Icons.assignment_outlined),
                  selectedIcon: Icon(Icons.assignment),
                  label: 'Reportes',
                ),
                NavigationDestination(
                  icon: Icon(Icons.inventory_2_outlined),
                  selectedIcon: Icon(Icons.inventory_2),
                  label: 'Herramientas',
                ),
                NavigationDestination(
                  icon: Icon(Icons.history_outlined),
                  selectedIcon: Icon(Icons.history),
                  label: 'Historial',
                ),
              ];

        return Scaffold(
          backgroundColor: AppColors.background,
          body: IndexedStack(index: indiceSeguro, children: paginas),
          bottomNavigationBar: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.surface.withValues(alpha: 0.98),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.border),
                  boxShadow: AppShadows.soft,
                ),
                child: NavigationBar(
                  selectedIndex: indiceSeguro,
                  height: 66,
                  labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
                  onDestinationSelected: (index) {
                    setState(() => _currentIndex = index);
                  },
                  destinations: botonesMenu,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
