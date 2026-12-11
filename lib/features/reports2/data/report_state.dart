class ReportState {

  final DateTime? from;
  final DateTime? to;
  final String? status;
  final int? classification;
  final bool isLoading;
  final bool isExporting;
  final bool hasError;
  final List<Map<String, dynamic>> rows;

  const ReportState({
    this.from,
    this.to,
    this.status,
    this.classification,
    this.isLoading = false,
    this.isExporting = false,
    this.hasError = false,
    this.rows = const [],
  });

  /// Filas tras aplicar los filtros de estado y clasificación (las fechas se filtran en el servidor).
  List<Map<String, dynamic>> get filtered => rows.where((r) {
    if (status != null && r['state'] != status) return false;
    if (classification != null && r['clasification_id'] != classification) return false;
    return true;
  }).toList();

  int countByState(String state) => filtered.where((r) => r['state'] == state).length;

  ReportState copyWith({
    DateTime? from,
    DateTime? to,
    bool clearDates = false,
    String? status,
    bool clearStatus = false,
    int? classification,
    bool clearClassification = false,
    bool? isLoading,
    bool? isExporting,
    bool? hasError,
    List<Map<String, dynamic>>? rows,
  }) {
    return ReportState(
      from: clearDates ? null : (from ?? this.from),
      to: clearDates ? null : (to ?? this.to),
      status: clearStatus ? null : (status ?? this.status),
      classification: clearClassification ? null : (classification ?? this.classification),
      isLoading: isLoading ?? this.isLoading,
      isExporting: isExporting ?? this.isExporting,
      hasError: hasError ?? this.hasError,
      rows: rows ?? this.rows,
    );
  }
}
