import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

import '../../data/auth_user_model.dart';
import 'user_repository.dart';

part 'users_provider.g.dart';

@riverpod
class Users extends _$Users {

  @override
  Future<List<AuthUserModel>> build() {
    return ref .read(userRepositoryProvider).getUsers();
  }

  Future<void> refresh() async {
    
    state = const AsyncLoading();

    state = await AsyncValue.guard(() async {
      return ref.read(userRepositoryProvider).getUsers();
    });

  }


  /// Devuelve null si todo salió bien, o el mensaje de error para mostrar.
  Future<String?> updateUser({
    required String id,
    required String name,
    required String role,
    int? entityId,
    String? password,
  }) async {
    try {

      final ok = await ref.read(userRepositoryProvider).updateUser(
        id: id, name: name, role: role, entityId: entityId, password: password,
      );

      if (!ok) return 'No se encontró el usuario.';

      if (ref.mounted) await refresh();
      return null;

    } catch (e) {
      debugPrint('Error actualizando usuario $id: $e');
      return _message(e, 'No se pudo actualizar el usuario.');
    }
  }

  /// Devuelve null si todo salió bien, o el mensaje de error para mostrar.
  Future<String?> deleteUser(String id) async {
    try {

      final ok = await ref.read(userRepositoryProvider).deleteUser(id);

      if (!ok) return 'No se encontró el usuario.';

      if (ref.mounted) await refresh();
      return null;

    } catch (e) {
      debugPrint('Error eliminando usuario $id: $e');
      return _message(e, 'No se pudo eliminar el usuario.');
    }
  }

  String _message(Object e, String fallback) {
    if (e is PostgrestException) {
      // 23503 = tiene registros asociados (por ejemplo incidencias)
      if (e.code == '23503') {
        return 'No se puede eliminar: el usuario tiene información asociada (incidencias).';
      }
      if (e.code == 'P0001' && e.message.isNotEmpty) return e.message;
    }
    return fallback;
  }
}
