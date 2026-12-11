import 'package:civigo/features/auth/presentation/providers/auth_provider.dart';
import 'package:civigo/features/dashboard/presentation/models/menu_item_model.dart';
import 'package:civigo/features/reports/presentation/providers/incidents_provider.dart';
import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../data/models/incident_detail_state.dart';
import '../incident_repository_provider.dart';

part 'incident_detail_provider.g.dart';

@riverpod
class IncidentDetail extends _$IncidentDetail {
  
  @override
  IncidentDetailState build() => IncidentDetailState();

  Future<void> setIncident(int id) async {
    try {
      
      state = state.copyWith( isLoading: true );

      final incidents = ref.read(incidentsProvider).incidents; 

      final incident = incidents.firstWhere(
        (e) => e['id'] == id,
        orElse: () => <String, dynamic>{},
      );

      if (incident.isEmpty) {
        state = state.copyWith(isLoading: false);
        return;
      }

      state = state.copyWith(
        isLoading: false,
        incident: incident,
        clearAuthor: true,
      );

      await _loadAuthor(id);

    } catch (e) {
      state = state.copyWith( isLoading: false );
    }
  }

  /// Solo admin y entidad ven quién creó la incidencia.
  Future<void> _loadAuthor(int id) async {
    final role = ref.read(authProvider).user?.identities?.firstOrNull?.identityData?['role'];

    if (role != UserRole.admin.name && role != UserRole.entity.name) return;

    try {

      final author = await ref.read(incidentRepositoryProvider).getIncidentAuthor(id);

      if (!ref.mounted) return;

      state = state.copyWith(author: author);

    } catch (e) {
      debugPrint('Error cargando autor de la incidencia $id: $e');
    }
  }
}
