import 'package:file_saver/file_saver.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../reports/presentation/providers/incident_repository_provider.dart';
import '../../data/excel_report_builder.dart';
import '../../data/report_state.dart';

part 'report_provider.g.dart';

@riverpod
class Report extends _$Report {

  @override
  ReportState build() {
    final now = DateTime.now();
    // Por defecto: el mes en curso
    return ReportState(
      from: DateTime(now.year, now.month, 1),
      to: DateTime(now.year, now.month, now.day),
    );
  }

  /// Consulta las incidencias del rango seleccionado. El alcance por rol lo aplica el servidor.
  Future<void> load() async {
    try {

      state = state.copyWith(isLoading: true, hasError: false);

      final rows = await ref.read(incidentRepositoryProvider).getIncidentsReport(
        from: state.from,
        // "hasta" es inclusivo: se consulta hasta el inicio del día siguiente
        toExclusive: state.to == null ? null : state.to!.add(const Duration(days: 1)),
      );

      if (!ref.mounted) return;

      state = state.copyWith(isLoading: false, rows: rows);

    } catch (e) {
      debugPrint('Error cargando reporte: $e');
      if (!ref.mounted) return;
      state = state.copyWith(isLoading: false, hasError: true, rows: const []);
    }
  }

  Future<void> setRange(DateTime? from, DateTime? to) async {
    state = from == null && to == null
        ? state.copyWith(clearDates: true)
        : state.copyWith(from: from, to: to);
    await load();
  }

  void setStatus(String? value) {
    state = value == null ? state.copyWith(clearStatus: true) : state.copyWith(status: value);
  }

  void setClassification(int? value) {
    state = value == null ? state.copyWith(clearClassification: true) : state.copyWith(classification: value);
  }

  /// Genera y descarga el Excel con lo que se ve en pantalla.
  /// Devuelve null si todo salió bien, o un mensaje de error.
  Future<String?> exportExcel({required String scope, required String generatedBy}) async {

    final rows = state.filtered;

    if (rows.isEmpty) return 'No hay reportes para exportar con los filtros actuales.';

    try {

      state = state.copyWith(isExporting: true);

      final fmt = DateFormat('dd/MM/yyyy');
      final period = state.from == null && state.to == null
          ? 'Todo el histórico'
          : '${state.from == null ? '…' : fmt.format(state.from!)} - ${state.to == null ? '…' : fmt.format(state.to!)}';

      final bytes = ExcelReportBuilder.build(
        rows: rows,
        scope: scope,
        period: period,
        generatedBy: generatedBy,
      );

      await FileSaver.instance.saveFile(
        name: 'reporte_incidencias_${DateFormat('yyyyMMdd_HHmm').format(DateTime.now())}',
        bytes: bytes,
        fileExtension: 'xlsx',
        mimeType: MimeType.microsoftExcel,
      );

      return null;

    } catch (e, st) {
      debugPrint('Error exportando Excel: $e\n$st');
      return 'No se pudo generar el archivo Excel.';
    } finally {
      if (ref.mounted) state = state.copyWith(isExporting: false);
    }
  }
}
