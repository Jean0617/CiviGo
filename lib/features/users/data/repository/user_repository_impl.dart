import '../../domain/user_repository.dart';
import '../auth_user_model.dart';
import '../remote/users_remote_datasource.dart';

class UserRepositoryImpl implements UserRepository {

  final UserDatasource datasource;

  UserRepositoryImpl(
    this.datasource,
  );

  @override
  Future<List<AuthUserModel>> getUsers() async {
    final response = await datasource.getUsers();
    return response.map( (e) => AuthUserModel.fromJson(e)).toList();
  }

  @override
  Future<bool> updateUser({
    required String id,
    required String name,
    required String role,
    int? entityId,
    String? password,
  }) {
    return datasource.updateUser(
      id: id, name: name, role: role, entityId: entityId, password: password,
    );
  }

  @override
  Future<bool> deleteUser(String id) => datasource.deleteUser(id);

}