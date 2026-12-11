import 'package:supabase_flutter/supabase_flutter.dart';

class UserDatasource {

  final SupabaseClient client;

  UserDatasource(this.client);

  Future<List> getUsers() async {

    final response = await client.rpc(
      'get_auth_users',
    );

    return response as List;

  }

  /// Edita nombre, rol, entidad y (opcional) contraseña. Solo admin (validado en la RPC).
  Future<bool> updateUser({
    required String id,
    required String name,
    required String role,
    int? entityId,
    String? password,
  }) async {

    final response = await client.rpc(
      'admin_update_user',
      params: {
        'p_user_id': id,
        'p_name': name,
        'p_role': role,
        'p_entity_id': entityId,
        'p_password': (password == null || password.isEmpty) ? null : password,
      },
    );

    return response as bool;
  }

  /// Elimina un usuario. Solo admin (validado en la RPC).
  Future<bool> deleteUser(String id) async {

    final response = await client.rpc(
      'admin_delete_user',
      params: {'p_user_id': id},
    );

    return response as bool;
  }

}