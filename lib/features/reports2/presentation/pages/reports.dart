import 'package:civigo/config/app_config/app_config.dart';
import 'package:civigo/features/auth/presentation/providers/auth_provider.dart';
import 'package:civigo/features/dashboard/presentation/models/menu_item_model.dart';
import 'package:civigo/features/reports/domain/constants.dart';
import 'package:civigo/features/reports2/presentation/providers/report_provider.dart';
import 'package:civigo/features/shared/domain/app_error.dart';
import 'package:civigo/features/shared/domain/app_error_entity.dart';
import 'package:civigo/features/shared/presentation/providers/ui_alerts_provider.dart';
import 'package:civigo/features/shared/widgets/buttons/ui_button.dart';
import 'package:civigo/features/shared/widgets/container/form_no_data.dart';
import 'package:civigo/features/shared/widgets/dropdown/ui_dropdown_button.dart';
import 'package:civigo/features/shared/widgets/text/ui_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:intl/intl.dart';

import '../../data/report_state.dart';

/// Reporte de incidencias exportable a Excel.
/// Admin: todas las incidencias. Entidad: solo las asignadas a su entidad (lo aplica el servidor).
class ReportPage extends ConsumerStatefulWidget {

  const ReportPage({super.key});

  @override
  ConsumerState<ReportPage> createState() => _ReportPageState();
}

class _ReportPageState extends ConsumerState<ReportPage> {

  static final _dateFmt = DateFormat('dd/MM/yyyy');

  // Atajo de rango seleccionado: week | month | 30d | all | custom
  String _range = 'month';

  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(reportProvider.notifier).load());
  }

  Map<String, dynamic>? get _identity =>
    ref.read(authProvider).user?.identities?.firstOrNull?.identityData;

  bool get _isEntity => _identity?['role'] == UserRole.entity.name;

  String get _scopeLabel {
    if (!_isEntity) return 'Todas las entidades';
    final id = (_identity?['entity_id'] as num?)?.toInt();
    return entidades.where((e) => e['id'] == id).firstOrNull?['name'] as String? ?? 'Mi entidad';
  }

  void _setQuickRange(String key) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    setState(() => _range = key);

    final notifier = ref.read(reportProvider.notifier);

    switch (key) {
      case 'week':
        notifier.setRange(today.subtract(Duration(days: today.weekday - 1)), today);
      case 'month':
        notifier.setRange(DateTime(now.year, now.month, 1), today);
      case '30d':
        notifier.setRange(today.subtract(const Duration(days: 29)), today);
      default:
        notifier.setRange(null, null);
    }
  }

  Future<void> _pickDate({required bool isFrom}) async {
    final state = ref.read(reportProvider);
    final current = (isFrom ? state.from : state.to) ?? DateTime.now();

    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );

    if (picked == null || !mounted) return;

    setState(() => _range = 'custom');

    final from = isFrom ? picked : state.from;
    final to = isFrom ? state.to : picked;

    // Si el rango queda invertido, ambos extremos pasan a la fecha elegida
    if (from != null && to != null && from.isAfter(to)) {
      ref.read(reportProvider.notifier).setRange(picked, picked);
      return;
    }

    ref.read(reportProvider.notifier).setRange(from, to);
  }

  Future<void> _download() async {

    final user = ref.read(authProvider).user;
    final generatedBy = (_identity?['name'] as String?)?.trim().isNotEmpty == true
        ? _identity!['name'] as String
        : (user?.email ?? 'Usuario');

    final error = await ref.read(reportProvider.notifier).exportExcel(
      scope: _scopeLabel,
      generatedBy: generatedBy,
    );

    if (!mounted) return;

    ref.read(uiAlertsProvider.notifier).show(
      error == null
        ? AppErrorEntity(type: AppErrorType.success, message: 'Reporte generado. Revisa tus descargas.')
        : AppErrorEntity(type: AppErrorType.warning, message: error),
    );
  }

  @override
  Widget build(BuildContext context) {

    final state = ref.watch(reportProvider);
    final rows = state.filtered;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            _header(),

            const SizedBox(height: 16),

            _filters(state),

            const SizedBox(height: 20),

            if (state.isLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(child: SpinKitFadingCircle(color: AppConfig.primaryColor, size: 40)),
              )
            else if (state.hasError)
              const FormNoData(
                title: 'No se pudo cargar el reporte',
                subTitle: 'Revisa tu conexión e inténtalo de nuevo.',
                color: Colors.red,
              )
            else ...[
              _stats(state),
              const SizedBox(height: 20),
              _downloadBar(state, rows.length),
              const SizedBox(height: 20),
              _preview(rows),
            ],
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------

  Widget _header() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const UIText(title: 'REPORTES', color: Colors.black87, size: 25.0, bold: true),
              const UIText(
                title: 'Consulta y descarga en Excel el detalle de las incidencias reportadas.',
                size: 12, color: Colors.black87,
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: AppConfig.primaryColor.withAlpha(20),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 6,
            children: [
              Icon(_isEntity ? Icons.apartment_outlined : Icons.public, size: 16, color: AppConfig.primaryColor),
              Flexible(
                child: UIText(title: _scopeLabel, size: 12, bold: true, color: AppConfig.primaryColor),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _filters(ReportState state) {

    Widget chip(String key, String label) {
      final selected = _range == key;
      return InkWell(
        borderRadius: BorderRadius.circular(30),
        onTap: () => _setQuickRange(key),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? AppConfig.primaryColor : AppConfig.primaryColor.withAlpha(20),
            borderRadius: BorderRadius.circular(30),
          ),
          child: UIText(title: label, size: 12, bold: true, color: selected ? Colors.white : Colors.black87),
        ),
      );
    }

    final statusItems = <Map<String, dynamic>>[
      {'id': null, 'name': 'Todos los estados'},
      ...estados,
    ];

    final classItems = <Map<String, dynamic>>[
      {'id': null, 'name': 'Todas las clasificaciones'},
      ...clasificaciones.where((c) => c['id'] != -1),
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Colors.black12),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          const Row(
            spacing: 8,
            children: [
              Icon(Icons.filter_alt_outlined, size: 18, color: Colors.blueGrey),
              UIText(title: 'Filtros', size: 15, bold: true, color: Colors.black87),
            ],
          ),

          const SizedBox(height: 12),

          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              chip('week', 'Esta semana'),
              chip('month', 'Este mes'),
              chip('30d', 'Últimos 30 días'),
              chip('all', 'Todo el histórico'),
            ],
          ),

          const SizedBox(height: 14),

          LayoutBuilder(builder: (context, c) {

            final fieldWidth = c.maxWidth >= 760 ? (c.maxWidth - 36) / 4 : (c.maxWidth >= 420 ? (c.maxWidth - 12) / 2 : c.maxWidth);

            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [

                SizedBox(
                  width: fieldWidth,
                  child: _dateField('Desde', state.from, () => _pickDate(isFrom: true)),
                ),

                SizedBox(
                  width: fieldWidth,
                  child: _dateField('Hasta', state.to, () => _pickDate(isFrom: false)),
                ),

                SizedBox(
                  width: fieldWidth,
                  child: _labeled('Estado', UIDropdownButton<Map>(
                    hintText: 'Todos los estados',
                    autoValidate: false,
                    items: statusItems,
                    value: statusItems.firstWhere((e) => e['id'] == state.status, orElse: () => statusItems.first),
                    itemBuilder: (item) => item['name'] ?? '',
                    onChanged: (v) => ref.read(reportProvider.notifier).setStatus(v?['id'] as String?),
                  )),
                ),

                SizedBox(
                  width: fieldWidth,
                  child: _labeled('Clasificación', UIDropdownButton<Map>(
                    hintText: 'Todas las clasificaciones',
                    autoValidate: false,
                    items: classItems,
                    value: classItems.firstWhere((e) => e['id'] == state.classification, orElse: () => classItems.first),
                    itemBuilder: (item) => item['name'] ?? '',
                    onChanged: (v) => ref.read(reportProvider.notifier).setClassification(v?['id'] as int?),
                  )),
                ),
              ],
            );
          }),
        ],
      ),
    );
  }

  Widget _labeled(String label, Widget child) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        UIText(title: label, size: 13, bold: true, color: const Color(0xFF424242)),
        const SizedBox(height: 5),
        child,
      ],
    );
  }

  Widget _dateField(String label, DateTime? value, VoidCallback onTap) {
    return _labeled(
      label,
      InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            border: Border.all(color: const Color(0xFFDEDEDE)),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(value == null ? 'Sin límite' : _dateFmt.format(value), style: const TextStyle(fontSize: 14)),
              const Icon(Icons.calendar_month_outlined, size: 18, color: Colors.blueGrey),
            ],
          ),
        ),
      ),
    );
  }

  Widget _stats(ReportState state) {

    final items = [
      ('Total', state.filtered.length, Icons.assignment_outlined, AppConfig.primaryColor),
      ('Pendientes', state.countByState('pending'), Icons.hourglass_empty_rounded, Colors.blueGrey),
      ('En gestión', state.countByState('process'), Icons.sync_rounded, Colors.orange),
      ('Resueltas', state.countByState('resolved'), Icons.check_circle_outline, Colors.green),
    ];

    return LayoutBuilder(builder: (context, c) {

      final w = c.maxWidth >= 700 ? (c.maxWidth - 36) / 4 : (c.maxWidth - 12) / 2;

      return Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          for (final it in items)
            Container(
              width: w,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: it.$4.withAlpha(18),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: it.$4.withAlpha(45)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(color: it.$4.withAlpha(30), borderRadius: BorderRadius.circular(10)),
                    child: Icon(it.$3, color: it.$4, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        UIText(title: '${it.$2}', size: 24, bold: true, color: Colors.black87),
                        UIText(title: it.$1, size: 12, color: Colors.black54),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      );
    });
  }

  Widget _downloadBar(ReportState state, int count) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppConfig.primaryColor.withAlpha(14),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppConfig.primaryColor.withAlpha(40)),
      ),
      child: LayoutBuilder(builder: (context, c) {

        final info = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const UIText(title: 'Exportar a Excel', size: 15, bold: true, color: Colors.black87),
            const SizedBox(height: 2),
            UIText(
              title: count == 0
                ? 'No hay reportes con los filtros seleccionados.'
                : '$count reporte${count == 1 ? '' : 's'} · Incluye fecha, estado, prioridad, clasificación, entidad, descripción, ubicación, evidencia y reportante.',
              size: 12, color: Colors.black54,
            ),
          ],
        );

        final button = UIButton(
          title: 'Descargar Excel',
          icon: Icons.download_rounded,
          iconAlignmentStart: true,
          bold: true,
          background: AppConfig.primaryColor,
          fontColor: Colors.white,
          borderRadius: 12,
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          isLoading: state.isExporting,
          onPressed: count == 0 || state.isExporting ? null : _download,
        );

        if (c.maxWidth >= 640) {
          return Row(
            children: [
              Expanded(child: info),
              const SizedBox(width: 16),
              button,
            ],
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            info,
            const SizedBox(height: 12),
            SizedBox(width: double.infinity, child: button),
          ],
        );
      }),
    );
  }

  Widget _preview(List<Map<String, dynamic>> rows) {

    if (rows.isEmpty) return const FormNoData();

    final dateFmt = DateFormat('dd MMM yyyy hh:mm a');
    final shown = rows.take(8).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [

        Row(
          children: [
            const UIText(title: 'Vista previa', size: 15, bold: true, color: Colors.black87),
            const SizedBox(width: 8),
            UIText(
              title: rows.length > shown.length ? 'Mostrando ${shown.length} de ${rows.length} (el Excel incluye todos)' : '${rows.length} en total',
              size: 12, color: Colors.black54,
            ),
          ],
        ),

        const SizedBox(height: 10),

        Container(
          decoration: BoxDecoration(
            border: Border.all(color: Colors.black12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              for (var i = 0; i < shown.length; i++)
                _previewTile(shown[i], dateFmt, isLast: i == shown.length - 1),
            ],
          ),
        ),
      ],
    );
  }

  Widget _previewTile(Map<String, dynamic> r, DateFormat fmt, {required bool isLast}) {

    final created = DateTime.tryParse('${r['created_at']}')?.toLocal();
    final classification = clasificaciones.where((e) => e['id'] == r['clasification_id']).firstOrNull?['name'] ?? 'N/A';
    final entity = entidades.where((e) => e['id'] == r['designated_entity_id']).firstOrNull?['name'] ?? 'N/A';
    final state = '${r['state']}';
    final color = state == 'pending' ? Colors.blueGrey : state == 'process' ? Colors.orange : Colors.green;
    final label = estados.where((e) => e['id'] == state).firstOrNull?['name'] ?? state;

    return Container(
      decoration: BoxDecoration(
        border: isLast ? null : const Border(bottom: BorderSide(color: Colors.black12)),
      ),
      child: ListTile(
        dense: true,
        title: UIText(title: '$classification · $entity', size: 13, bold: true, color: Colors.black87),
        subtitle: UIText(
          title: '${created == null ? '' : fmt.format(created)} · ${r['author_name'] ?? ''}',
          size: 11, color: Colors.black54,
        ),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(color: color.withAlpha(35), borderRadius: BorderRadius.circular(6)),
          child: Text(label, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600)),
        ),
      ),
    );
  }
}
