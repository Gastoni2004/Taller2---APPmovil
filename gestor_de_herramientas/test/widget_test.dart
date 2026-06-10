import 'package:flutter_test/flutter_test.dart';
import 'package:gestor_de_herramientas/user_roles.dart';

void main() {
  test('normaliza roles conocidos y antiguos', () {
    expect(UserRoles.normalize('admin'), UserRoles.admin);
    expect(UserRoles.normalize('supervisor'), UserRoles.supervisor);
    expect(UserRoles.normalize('tecnico'), UserRoles.tecnico);
    expect(UserRoles.normalize('usuario'), UserRoles.trabajador);
  });

  test(
    'admin administra roles y supervisor tambien administra herramientas',
    () {
      expect(UserRoles.canManageRoles(UserRoles.admin), isTrue);
      expect(UserRoles.canManageTools(UserRoles.admin), isTrue);
      expect(UserRoles.canManageRoles(UserRoles.supervisor), isFalse);
      expect(UserRoles.canManageTools(UserRoles.supervisor), isTrue);
      expect(UserRoles.canManageRoles(UserRoles.tecnico), isFalse);
      expect(UserRoles.canManageTools(UserRoles.tecnico), isFalse);
      expect(UserRoles.canManageRoles(UserRoles.trabajador), isFalse);
      expect(UserRoles.canManageTools(UserRoles.trabajador), isFalse);
    },
  );
}
