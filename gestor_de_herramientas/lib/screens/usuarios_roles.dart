import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:gestor_de_herramientas/app_theme.dart';
import 'package:gestor_de_herramientas/user_roles.dart';

class UsuariosRoles extends StatelessWidget {
  final String miRol;

  const UsuariosRoles({super.key, required this.miRol});

  String _texto(dynamic value) => value?.toString() ?? '';

  Future<void> _actualizarRol(
    BuildContext context,
    String uid,
    String nuevoRol,
  ) async {
    final messenger = ScaffoldMessenger.of(context);

    try {
      await FirebaseFirestore.instance.collection('usuarios').doc(uid).update({
        'rol': nuevoRol,
      });

      messenger.showSnackBar(
        SnackBar(
          backgroundColor: AppColors.accent,
          content: Text('Rol actualizado a ${UserRoles.label(nuevoRol)}'),
        ),
      );
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.danger,
          content: Text('No se pudo actualizar el rol'),
        ),
      );
    }
  }

  Widget _usuarioItem(
    BuildContext context,
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();
    final rolActual = UserRoles.normalize(data['rol']);
    final esAdmin = UserRoles.isAdmin(miRol);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.soft,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.person_outline,
                  color: AppColors.accent,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.person,
                          size: 16,
                          color: AppColors.textMuted,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            _texto(data['nombre']).isEmpty
                                ? 'Sin nombre'
                                : _texto(data['nombre']),
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.text,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(
                          Icons.email,
                          size: 16,
                          color: AppColors.textMuted,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            _texto(data['email']).isEmpty
                                ? 'Sin email'
                                : _texto(data['email']),
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: AppColors.textMuted),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(
                          Icons.phone,
                          size: 16,
                          color: AppColors.textMuted,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            _texto(data['telefono']).isEmpty
                                ? 'Sin teléfono'
                                : _texto(data['telefono']),
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: AppColors.textMuted),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: rolActual,
            decoration: const InputDecoration(
              labelText: 'Rol',
              prefixIcon: Icon(Icons.badge_outlined),
            ),
            items: UserRoles.roles
                .map(
                  (rol) => DropdownMenuItem(
                    value: rol,
                    child: Text(UserRoles.label(rol)),
                  ),
                )
                .toList(),
            onChanged: esAdmin
                ? (nuevoRol) {
                    if (nuevoRol == null || nuevoRol == rolActual) return;
                    _actualizarRol(context, doc.id, nuevoRol);
                  }
                : null,
          ),
          const SizedBox(height: 8),
          Text(
            UserRoles.description(rolActual),
            style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Roles de usuarios')),
      body: Container(
        decoration: const BoxDecoration(gradient: AppGradients.page),
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance.collection('usuarios').snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return Center(
                child: Text(
                  'Error: ${snapshot.error}',
                  style: const TextStyle(color: AppColors.danger),
                ),
              );
            }

            final docs = snapshot.data?.docs ?? [];

            if (docs.isEmpty) {
              return const Center(
                child: Text(
                  'No hay usuarios',
                  style: TextStyle(color: AppColors.text),
                ),
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: docs.length,
              itemBuilder: (context, index) =>
                  _usuarioItem(context, docs[index]),
            );
          },
        ),
      ),
    );
  }
}
