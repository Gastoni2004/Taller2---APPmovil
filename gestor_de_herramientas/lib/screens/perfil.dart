import 'dart:convert';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:gestor_de_herramientas/app_theme.dart';
import 'package:gestor_de_herramientas/screens/login_screen.dart';
import 'package:gestor_de_herramientas/screens/usuarios_roles.dart';
import 'package:gestor_de_herramientas/user_roles.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'editarper.dart';

class PerfilUsuario extends StatefulWidget {
  const PerfilUsuario({super.key});

  @override
  State<PerfilUsuario> createState() => _PerfilUsuarioState();
}

class _PerfilUsuarioState extends State<PerfilUsuario> {
  final _db = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  String nombre = '';
  String email = '';
  String telefono = '';
  String rol = UserRoles.trabajador;
  Uint8List? _fotoBytes;

  @override
  void initState() {
    super.initState();
    cargarDatos();
  }

  void cargarDatos() async {
    final user = _auth.currentUser;
    if (user == null) return;

    try {
      final doc = await _db.collection('usuarios').doc(user.uid).get();

      if (!mounted) return;

      final fotoGuardada = doc.data()?['fotoBase64'] as String?;

      setState(() {
        nombre = doc.data()?['nombre'] ?? 'Sin nombre';
        telefono = doc.data()?['telefono'] ?? 'Sin telefono';
        rol = UserRoles.normalize(doc.data()?['rol']);
        email = user.email ?? '';
        _fotoBytes = fotoGuardada != null ? base64Decode(fotoGuardada) : null;
      });
    } catch (e) {
      debugPrint('Error cargando perfil: $e');
    }
  }

  Widget _datoPerfil(IconData icono, String titulo, String valor) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.75)),
      ),
      child: Row(
        children: [
          Icon(icono, color: AppColors.accent),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12,
                  ),
                ),
                Text(
                  valor,
                  style: const TextStyle(
                    color: AppColors.text,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _mensajeErrorContrasena(FirebaseAuthException error) {
    switch (error.code) {
      case 'wrong-password':
      case 'invalid-credential':
        return 'La contraseña actual no es correcta';
      case 'weak-password':
        return 'La nueva contraseña es muy debil';
      case 'requires-recent-login':
        return 'Vuelve a iniciar sesion para cambiar la contraseña';
      default:
        return 'No se pudo cambiar la contraseña';
    }
  }

  Future<void> cambiarContrasena() async {
    final user = _auth.currentUser;
    final messenger = ScaffoldMessenger.of(context);

    if (user == null || user.email == null) {
      messenger.showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.danger,
          content: Text('Debes iniciar sesion nuevamente'),
        ),
      );
      return;
    }

    final usaContrasena = user.providerData.any(
      (provider) => provider.providerId == 'password',
    );

    if (!usaContrasena) {
      messenger.showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.warning,
          content: Text('Esta cuenta usa Google, no contraseña local'),
        ),
      );
      return;
    }

    final formKey = GlobalKey<FormState>();
    final actualController = TextEditingController();
    final nuevaController = TextEditingController();
    final confirmarController = TextEditingController();

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        var guardando = false;
        var verActual = false;
        var verNueva = false;
        var verConfirmar = false;

        return StatefulBuilder(
          builder: (context, setDialogState) {
            Future<void> guardar() async {
              if (!(formKey.currentState?.validate() ?? false)) return;

              final navigator = Navigator.of(dialogContext);
              setDialogState(() => guardando = true);

              try {
                final credential = EmailAuthProvider.credential(
                  email: user.email!,
                  password: actualController.text.trim(),
                );

                await user.reauthenticateWithCredential(credential);
                await user.updatePassword(nuevaController.text.trim());
                await user.reload();

                if (!mounted) return;

                navigator.pop();
                messenger.showSnackBar(
                  const SnackBar(
                    backgroundColor: AppColors.accent,
                    content: Text('Contraseña actualizada'),
                  ),
                );
              } on FirebaseAuthException catch (error) {
                if (!mounted) return;
                messenger.showSnackBar(
                  SnackBar(
                    backgroundColor: AppColors.danger,
                    content: Text(_mensajeErrorContrasena(error)),
                  ),
                );
                setDialogState(() => guardando = false);
              } catch (_) {
                if (!mounted) return;
                messenger.showSnackBar(
                  const SnackBar(
                    backgroundColor: AppColors.danger,
                    content: Text('No se pudo cambiar la contraseña'),
                  ),
                );
                setDialogState(() => guardando = false);
              }
            }

            Widget campoContrasena({
              required TextEditingController controller,
              required String label,
              required bool visible,
              required VoidCallback cambiarVisibilidad,
              required String? Function(String?) validator,
            }) {
              return TextFormField(
                controller: controller,
                enabled: !guardando,
                obscureText: !visible,
                decoration: InputDecoration(
                  labelText: label,
                  prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(
                    tooltip: visible ? 'Ocultar' : 'Mostrar',
                    icon: Icon(
                      visible ? Icons.visibility_off : Icons.visibility,
                    ),
                    onPressed: guardando ? null : cambiarVisibilidad,
                  ),
                ),
                validator: validator,
              );
            }

            return AlertDialog(
              title: const Text('Cambiar contraseña'),
              content: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      campoContrasena(
                        controller: actualController,
                        label: 'Contraseña actual',
                        visible: verActual,
                        cambiarVisibilidad: () {
                          setDialogState(() => verActual = !verActual);
                        },
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Ingresa tu contraseña actual';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      campoContrasena(
                        controller: nuevaController,
                        label: 'Nueva contraseña',
                        visible: verNueva,
                        cambiarVisibilidad: () {
                          setDialogState(() => verNueva = !verNueva);
                        },
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Ingresa una nueva contraseña';
                          }
                          if (value.trim().length < 6) {
                            return 'Minimo 6 caracteres';
                          }
                          if (value.trim() == actualController.text.trim()) {
                            return 'Debe ser distinta a la actual';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      campoContrasena(
                        controller: confirmarController,
                        label: 'Confirmar contraseña',
                        visible: verConfirmar,
                        cambiarVisibilidad: () {
                          setDialogState(() => verConfirmar = !verConfirmar);
                        },
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Confirma la nueva contraseña';
                          }
                          if (value.trim() != nuevaController.text.trim()) {
                            return 'Las contraseñas no coinciden';
                          }
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: guardando
                      ? null
                      : () => Navigator.pop(dialogContext),
                  child: const Text('Cancelar'),
                ),
                ElevatedButton(
                  onPressed: guardando ? null : guardar,
                  child: guardando
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Guardar'),
                ),
              ],
            );
          },
        );
      },
    );

    actualController.dispose();
    nuevaController.dispose();
    confirmarController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = _auth.currentUser;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Perfil')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.border),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.18),
                      blurRadius: 18,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: CircleAvatar(
                        radius: 58,
                        backgroundImage: _fotoBytes != null
                            ? MemoryImage(_fotoBytes!) as ImageProvider
                            : (user?.photoURL != null
                                  ? NetworkImage(user!.photoURL!)
                                  : null),
                        child: _fotoBytes == null && user?.photoURL == null
                            ? const Icon(Icons.person, size: 58)
                            : null,
                      ),
                    ),
                    const SizedBox(height: 22),
                    _datoPerfil(Icons.person_outline, 'Usuario', nombre),
                    _datoPerfil(Icons.email_outlined, 'Email', email),
                    _datoPerfil(Icons.phone_outlined, 'Telefono', telefono),
                    _datoPerfil(
                      Icons.badge_outlined,
                      'Rol',
                      UserRoles.label(rol),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const EditarPerfil(),
                          ),
                        ).then((_) => cargarDatos());
                      },
                      icon: const Icon(Icons.edit_outlined),
                      label: const Text('Editar perfil'),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: cambiarContrasena,
                      icon: const Icon(Icons.lock_outline),
                      label: const Text('Cambiar contraseña'),
                    ),
                    if (UserRoles.canManageRoles(rol)) ...[
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => UsuariosRoles(miRol: rol),
                            ),
                          );
                        },
                        icon: const Icon(Icons.admin_panel_settings_outlined),
                        label: const Text('Administrar roles'),
                      ),
                    ],
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.danger,
                        side: const BorderSide(color: AppColors.danger),
                        minimumSize: const Size(double.infinity, 46),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      onPressed: cerrarSesion,
                      icon: const Icon(Icons.logout),
                      label: const Text('Cerrar sesion'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> cerrarSesion() async {
    final confirmar =
        await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Confirmar'),
            content: const Text('Cerrar sesion?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('No'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Si'),
              ),
            ],
          ),
        ) ??
        false;

    if (!confirmar) return;

    await GoogleSignIn().signOut();
    await _auth.signOut();

    if (mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        PageRouteBuilder(
          pageBuilder: (context, animation, secondaryAnimation) =>
              const MyCustomForm(),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(opacity: animation, child: child);
          },
          transitionDuration: const Duration(milliseconds: 450),
        ),
        (route) => false,
      );
    }
  }
}
