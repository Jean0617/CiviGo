import 'package:supabase_flutter/supabase_flutter.dart';

abstract class AuthRepository {
  
  Future<AuthResponse> signUp(Map data, { String? role});

  Future<AuthResponse> signIn(Map data);

  Future<void> signOut();

  /// Actualiza nombre (y contraseña si se envía) del usuario autenticado y devuelve el usuario refrescado.
  Future<User?> updateProfile({required String name, String? password});

  User? get currentUser;

}