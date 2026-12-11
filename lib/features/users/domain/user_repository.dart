import '../data/auth_user_model.dart';

abstract interface class UserRepository {

  Future<List<AuthUserModel>> getUsers();

  Future<bool> updateUser({
    required String id,
    required String name,
    required String role,
    int? entityId,
    String? password,
  });

  Future<bool> deleteUser(String id);

}