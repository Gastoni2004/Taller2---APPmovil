import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class UserRoles {
  static const admin = 'admin';
  static const supervisor = 'supervisor';
  static const tecnico = 'tecnico';
  static const trabajador = 'trabajador';
  static const usuario = 'usuario';

  static const roles = [trabajador, tecnico, supervisor, admin];

  static String normalize(dynamic value) {
    final role = value?.toString().trim().toLowerCase();
    if (role == usuario) return trabajador;
    return roles.contains(role) ? role! : trabajador;
  }

  static bool isAdmin(String role) {
    return normalize(role) == admin;
  }

  static bool isSupervisor(String role) {
    return normalize(role) == supervisor;
  }

  static bool isTecnico(String role) {
    return normalize(role) == tecnico;
  }

  static bool canManageTools(String role) {
    final normalized = normalize(role);
    return normalized == admin || normalized == supervisor;
  }

  static bool canManageRoles(String role) {
    return isAdmin(role);
  }

  static bool canViewAllReports(String role) {
    final normalized = normalize(role);
    return normalized == tecnico ||
        normalized == supervisor ||
        normalized == admin;
  }

  static bool canRepairReports(String role) {
    final normalized = normalize(role);
    return normalized == tecnico ||
        normalized == supervisor ||
        normalized == admin;
  }

  static bool canViewAllHistory(String role) {
    final normalized = normalize(role);
    return normalized == tecnico ||
        normalized == supervisor ||
        normalized == admin;
  }

  static String label(String role) {
    switch (normalize(role)) {
      case admin:
        return 'Admin';
      case supervisor:
        return 'Supervisor';
      case tecnico:
        return 'Tecnico';
      default:
        return 'Trabajador';
    }
  }

  static String description(String role) {
    switch (normalize(role)) {
      case admin:
        return 'Administra herramientas, reportes, historial y roles.';
      case supervisor:
        return 'Supervisa reportes, historial y herramientas.';
      case tecnico:
        return 'Revisa reportes y marca herramientas reparadas.';
      default:
        return 'Usa herramientas, reporta problemas y ve sus registros.';
    }
  }

  static Future<void> ensureUserDocument(User user, {String? nombre}) async {
    final ref = FirebaseFirestore.instance.collection('usuarios').doc(user.uid);
    final snapshot = await ref.get();
    final data = snapshot.data();

    final update = <String, dynamic>{
      'uid': user.uid,
      'nombre': nombre ?? data?['nombre'] ?? user.displayName ?? 'Sin nombre',
      'email': user.email,
    };

    if (!snapshot.exists || !(data?.containsKey('rol') ?? false)) {
      update['rol'] = trabajador;
    }

    if (!snapshot.exists || !(data?.containsKey('telefono') ?? false)) {
      update['telefono'] = '';
    }

    await ref.set(update, SetOptions(merge: true));
  }

  static Stream<String> streamFor(User user) {
    return FirebaseFirestore.instance
        .collection('usuarios')
        .doc(user.uid)
        .snapshots()
        .map((snapshot) => normalize(snapshot.data()?['rol']));
  }
}
