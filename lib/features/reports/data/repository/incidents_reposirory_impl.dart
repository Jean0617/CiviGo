import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class IncidentRepository {

  final SupabaseClient _supabase;

  IncidentRepository(this._supabase);

  Future<String> uploadImage(XFile file) async {
    try {

      final fileName = '${DateTime.now().millisecondsSinceEpoch}.jpg';

      // Bytes en lugar de File: funciona en móvil y en web.
      final bytes = await file.readAsBytes();

      await _supabase.storage
          .from('incidencias')
          .uploadBinary(
            fileName,
            bytes,
            fileOptions: const FileOptions(contentType: 'image/jpeg'),
          );

      final publicUrl =
          _supabase.storage
              .from('incidencias')
              .getPublicUrl(fileName);

      return publicUrl;

    } catch (e) {
      throw Exception(
        'No se pudo subir la imagen',
      );
    }
  }

  Future<void> createIncident(Map<String, dynamic> data) async {
    try {
      
      final user = _supabase.auth.currentUser;

      if (user == null) {
        throw Exception('Usuario no autenticado');
      }

      await _supabase.from('incidencias').insert(
        {
          ...data,
          'user_id': user.id,
        }
      );

    } catch (e) {
      throw Exception(
        'No se pudo crear la incidencia',
      );
    }
  }

  Future<List<Map<String, dynamic>>> getIncidents() async {
    try {

      final response = await _supabase.rpc('get_incidents');
          // await _supabase
          //     .from('incidencias')
          //     .select().order('created_at', ascending: false);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      throw Exception(
        'No se pudieron cargar las incidencias',
      );
    }
  }

  /// Nombre y correo de quien creó la incidencia. Solo admin/entidad (lo valida la RPC).
  Future<Map<String, dynamic>?> getIncidentAuthor(int incidentId) async {
    final response = await _supabase.rpc(
      'get_incident_author',
      params: {'p_incident_id': incidentId},
    );

    if (response == null) return null;
    return Map<String, dynamic>.from(response as Map);
  }

  /// Incidencias para el reporte (con autor). El alcance por rol lo aplica la RPC:
  /// admin ve todas; la entidad solo las asignadas a ella.
  Future<List<Map<String, dynamic>>> getIncidentsReport({
    DateTime? from,
    DateTime? toExclusive,
  }) async {
    final response = await _supabase.rpc(
      'get_incidents_report',
      params: {
        'p_from': from?.toUtc().toIso8601String(),
        'p_to': toExclusive?.toUtc().toIso8601String(),
      },
    );

    return List<Map<String, dynamic>>.from(
      (response as List).map((e) => Map<String, dynamic>.from(e as Map)),
    );
  }

  /// Elimina una incidencia. Solo admin (lo valida la RPC); devuelve true si se eliminó.
  Future<bool> deleteIncident(int id) async {
    final response = await _supabase.rpc(
      'admin_delete_incident',
      params: {'p_incident_id': id},
    );

    return response as bool;
  }

  Future<bool> updateIncidentStatus({
    required int incidentId,
    required String status,
  }) async {

    final response = await _supabase.rpc(
      'update_incident_status',
      params: {
        'p_incident_id': incidentId,
        'p_status': status,
      },
    );

    return response as bool;
  }

}