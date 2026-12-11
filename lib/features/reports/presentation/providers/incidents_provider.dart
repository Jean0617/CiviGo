import 'package:civigo/features/reports/data/models/incidents_state.dart';
import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'incident_repository_provider.dart';

part 'incidents_provider.g.dart';

@riverpod
class Incidents extends _$Incidents {
  
  @override
  IncidentsState build() => IncidentsState();

  Future<void> getIncidents() async {
    try {
      
      state = state.copyWith( isLoading: true );

      final repo = ref.read(incidentRepositoryProvider); 
      final response = await repo.getIncidents();

      final pendingCount = response.where(
        (e) => e['state'] == 'pending',
      ).length;

      final inProgressCount = response.where(
        (e) => e['state'] == 'process',
      ).length;

      final resolvedCount = response.where(
        (e) => e['state'] == 'resolved',
      ).length;

      final total = response.length;

      state = state.copyWith(
        isLoading: false,
        amount: total,
        inProgress: inProgressCount,
        resolved: resolvedCount,
        pending: pendingCount,
        incidents: response
      );

    } catch (e) {
      state = state.copyWith( isLoading: false );
    }
  }

  /// Cambia el estado de una incidencia en el servidor y sincroniza la lista local.
  /// Devuelve true solo si el servidor confirmó el cambio.
  Future<bool> updateStatus(int incidentId, String status) async {
    try {

      final repo = ref.read(incidentRepositoryProvider);
      final ok = await repo.updateIncidentStatus(
        incidentId: incidentId,
        status: status,
      );

      // El servidor respondió false: no se aplicó (permisos, id inexistente, etc.)
      if (!ok) return false;

      if (!ref.mounted) return true;

      // Reflejar el cambio de inmediato en la lista y los contadores
      final updated = state.incidents
          .map((e) => e['id'] == incidentId ? {...e, 'state': status} : e)
          .toList();

      state = state.copyWith(
        incidents: updated,
        pending: updated.where((e) => e['state'] == 'pending').length,
        inProgress: updated.where((e) => e['state'] == 'process').length,
        resolved: updated.where((e) => e['state'] == 'resolved').length,
      );

      // Y volver a consultar para quedar alineado con la base de datos
      await getIncidents();

      return true;

    } catch (e, st) {
      debugPrint('Error actualizando estado de incidencia $incidentId: $e\n$st');
      return false;
    }
  }

  /// Elimina una incidencia (solo admin) y la quita de la lista local.
  /// Devuelve true solo si el servidor confirmó la eliminación.
  Future<bool> deleteIncident(int incidentId) async {
    try {

      final ok = await ref.read(incidentRepositoryProvider).deleteIncident(incidentId);

      if (!ok) return false;

      if (!ref.mounted) return true;

      final remaining = state.incidents.where((e) => e['id'] != incidentId).toList();

      state = state.copyWith(
        incidents: remaining,
        amount: remaining.length,
        pending: remaining.where((e) => e['state'] == 'pending').length,
        inProgress: remaining.where((e) => e['state'] == 'process').length,
        resolved: remaining.where((e) => e['state'] == 'resolved').length,
      );

      return true;

    } catch (e, st) {
      debugPrint('Error eliminando incidencia $incidentId: $e\n$st');
      return false;
    }
  }
}
