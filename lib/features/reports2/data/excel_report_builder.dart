import 'dart:typed_data';

import 'package:excel/excel.dart';
import 'package:intl/intl.dart';

import '../../reports/domain/constants.dart';

/// Construye el archivo Excel del reporte de incidencias.
/// Hoja "Reporte": una fila por incidencia con todo el detalle.
/// Hoja "Resumen": conteos por estado, prioridad, clasificación y entidad.
class ExcelReportBuilder {

  ExcelReportBuilder._();

  static const _primary = '#036558';
  static const _zebra = '#F3F8F7';
  static const _line = '#D0D5D4';

  static final _stateLabels = {
    for (final e in estados) e['id'] as String: e['name'] as String,
  };

  static Uint8List build({
    required List<Map<String, dynamic>> rows,
    required String scope,
    required String period,
    required String generatedBy,
  }) {

    final excel = Excel.createExcel();
    final defaultSheet = excel.getDefaultSheet();

    final sheet = excel['Reporte'];
    _buildDetailSheet(sheet, rows, scope, period, generatedBy);

    final summary = excel['Resumen'];
    _buildSummarySheet(summary, rows, scope, period);

    excel.setDefaultSheet('Reporte');
    if (defaultSheet != null && defaultSheet != 'Reporte' && defaultSheet != 'Resumen') {
      excel.delete(defaultSheet);
    }

    return Uint8List.fromList(excel.encode()!);
  }

  // ---------------------------------------------------------------------------
  // Hoja de detalle
  // ---------------------------------------------------------------------------

  static const _headers = [
    ('N°', 8.0),
    ('Fecha de creación', 20.0),
    ('Estado', 14.0),
    ('Prioridad', 12.0),
    ('Clasificación', 22.0),
    ('Entidad responsable', 28.0),
    ('¿Ocurre ahora?', 15.0),
    ('Descripción', 60.0),
    ('Latitud', 13.0),
    ('Longitud', 13.0),
    ('Ubicación (Google Maps)', 46.0),
    ('Evidencia (imagen)', 46.0),
    ('Reportado por', 26.0),
    ('Correo del reportante', 32.0),
  ];

  static void _buildDetailSheet(
    Sheet sheet,
    List<Map<String, dynamic>> rows,
    String scope,
    String period,
    String generatedBy,
  ) {

    for (var i = 0; i < _headers.length; i++) {
      sheet.setColumnWidth(i, _headers[i].$2);
    }

    // Encabezado del documento
    _put(sheet, 0, 0, 'REPORTE DE INCIDENCIAS · CiviGo', CellStyle(
      bold: true, fontSize: 16, fontColorHex: ExcelColor.fromHexString(_primary),
    ));

    final info = [
      ('Alcance', scope),
      ('Período', period),
      ('Generado', '${DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now())} por $generatedBy'),
      ('Total de reportes', '${rows.length}'),
    ];

    for (var i = 0; i < info.length; i++) {
      _put(sheet, 0, i + 1, info[i].$1, CellStyle(bold: true));
      _put(sheet, 1, i + 1, info[i].$2, CellStyle());
      sheet.merge(
        CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: i + 1),
        CellIndex.indexByColumnRow(columnIndex: 5, rowIndex: i + 1),
      );
    }

    // Fila de títulos de columnas
    const headerRow = 6;
    final headerStyle = CellStyle(
      bold: true,
      fontColorHex: ExcelColor.white,
      backgroundColorHex: ExcelColor.fromHexString(_primary),
      horizontalAlign: HorizontalAlign.Center,
      verticalAlign: VerticalAlign.Center,
      textWrapping: TextWrapping.WrapText,
      leftBorder: _border(), rightBorder: _border(), topBorder: _border(), bottomBorder: _border(),
    );

    for (var c = 0; c < _headers.length; c++) {
      _put(sheet, c, headerRow, _headers[c].$1, headerStyle);
    }
    sheet.setRowHeight(headerRow, 30);

    // Filas de datos
    final dateFmt = DateFormat('dd/MM/yyyy HH:mm');

    for (var i = 0; i < rows.length; i++) {

      final r = rows[i];
      final row = headerRow + 1 + i;
      final bg = i.isOdd ? ExcelColor.fromHexString(_zebra) : ExcelColor.none;

      CellStyle base({HorizontalAlign align = HorizontalAlign.Left, bool wrap = false, ExcelColor? fill}) => CellStyle(
        backgroundColorHex: fill ?? bg,
        horizontalAlign: align,
        verticalAlign: VerticalAlign.Top,
        textWrapping: wrap ? TextWrapping.WrapText : null,
        leftBorder: _border(), rightBorder: _border(), topBorder: _border(), bottomBorder: _border(),
      );

      final created = DateTime.tryParse('${r['created_at']}')?.toLocal();
      final lat = (r['latitude'] as num?)?.toDouble();
      final lng = (r['longitude'] as num?)?.toDouble();
      final state = '${r['state']}';

      final stateFill = switch (state) {
        'pending' => ExcelColor.fromHexString('#E9ECEB'),
        'process' => ExcelColor.fromHexString('#FFE8C2'),
        'resolved' => ExcelColor.fromHexString('#D5EFD9'),
        _ => bg,
      };

      final values = <CellValue?>[
        IntCellValue((r['id'] as num?)?.toInt() ?? 0),
        TextCellValue(created == null ? '' : dateFmt.format(created)),
        TextCellValue(_stateLabels[state] ?? state),
        TextCellValue(_priorityName(r['priority'])),
        TextCellValue(_lookup(clasificaciones, r['clasification_id'])),
        TextCellValue(_lookup(entidades, r['designated_entity_id'])),
        TextCellValue(r['happens_now'] == true ? 'Sí' : 'No'),
        TextCellValue('${r['description'] ?? ''}'),
        lat == null ? null : DoubleCellValue(lat),
        lng == null ? null : DoubleCellValue(lng),
        TextCellValue(lat == null || lng == null ? '' : 'https://www.google.com/maps?q=$lat,$lng'),
        TextCellValue('${r['incident_image_url'] ?? ''}'),
        TextCellValue('${r['author_name'] ?? ''}'),
        TextCellValue('${r['author_email'] ?? ''}'),
      ];

      final styles = <CellStyle>[
        base(align: HorizontalAlign.Center),
        base(),
        base(align: HorizontalAlign.Center, fill: stateFill),
        base(align: HorizontalAlign.Center),
        base(),
        base(),
        base(align: HorizontalAlign.Center),
        base(wrap: true),
        base(align: HorizontalAlign.Right),
        base(align: HorizontalAlign.Right),
        base(),
        base(),
        base(),
        base(),
      ];

      for (var c = 0; c < values.length; c++) {
        final cell = sheet.cell(CellIndex.indexByColumnRow(columnIndex: c, rowIndex: row));
        cell.value = values[c];
        cell.cellStyle = styles[c];
      }
    }
  }

  // ---------------------------------------------------------------------------
  // Hoja de resumen
  // ---------------------------------------------------------------------------

  static void _buildSummarySheet(
    Sheet sheet,
    List<Map<String, dynamic>> rows,
    String scope,
    String period,
  ) {

    sheet.setColumnWidth(0, 34);
    sheet.setColumnWidth(1, 14);
    sheet.setColumnWidth(2, 14);

    _put(sheet, 0, 0, 'RESUMEN DEL REPORTE', CellStyle(
      bold: true, fontSize: 16, fontColorHex: ExcelColor.fromHexString(_primary),
    ));
    _put(sheet, 0, 1, 'Alcance', CellStyle(bold: true));
    _put(sheet, 1, 1, scope, CellStyle());
    _put(sheet, 0, 2, 'Período', CellStyle(bold: true));
    _put(sheet, 1, 2, period, CellStyle());

    var row = 4;

    row = _block(sheet, row, 'Por estado', _count(rows, (r) => _stateLabels['${r['state']}'] ?? '${r['state']}'), rows.length);
    row = _block(sheet, row, 'Por prioridad', _count(rows, (r) => _priorityName(r['priority'])), rows.length);
    row = _block(sheet, row, 'Por clasificación', _count(rows, (r) => _lookup(clasificaciones, r['clasification_id'])), rows.length);
    _block(sheet, row, 'Por entidad responsable', _count(rows, (r) => _lookup(entidades, r['designated_entity_id'])), rows.length);
  }

  static int _block(Sheet sheet, int startRow, String title, Map<String, int> data, int total) {

    final headStyle = CellStyle(
      bold: true,
      fontColorHex: ExcelColor.white,
      backgroundColorHex: ExcelColor.fromHexString(_primary),
      leftBorder: _border(), rightBorder: _border(), topBorder: _border(), bottomBorder: _border(),
    );

    _put(sheet, 0, startRow, title, headStyle);
    _put(sheet, 1, startRow, 'Cantidad', headStyle);
    _put(sheet, 2, startRow, '%', headStyle);

    var row = startRow + 1;

    final sorted = data.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

    for (final e in sorted) {
      final style = CellStyle(
        leftBorder: _border(), rightBorder: _border(), topBorder: _border(), bottomBorder: _border(),
      );
      _put(sheet, 0, row, e.key, style);
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: row))
        ..value = IntCellValue(e.value)
        ..cellStyle = style;
      _put(sheet, 2, row, total == 0 ? '0%' : '${(e.value * 100 / total).toStringAsFixed(1)}%', style);
      row++;
    }

    return row + 1;
  }

  // ---------------------------------------------------------------------------
  // Utilidades
  // ---------------------------------------------------------------------------

  static Map<String, int> _count(List<Map<String, dynamic>> rows, String Function(Map<String, dynamic>) key) {
    final map = <String, int>{};
    for (final r in rows) {
      map.update(key(r), (v) => v + 1, ifAbsent: () => 1);
    }
    return map;
  }

  static String _priorityName(dynamic id) =>
    priority.where((p) => p['id'] == id).firstOrNull?['name'] as String? ?? '$id';

  static String _lookup(List<Map<String, dynamic>> list, dynamic id) =>
    list.where((e) => e['id'] == id).firstOrNull?['name'] as String? ?? 'N/A';

  static Border _border() => Border(
    borderStyle: BorderStyle.Thin,
    borderColorHex: ExcelColor.fromHexString(_line),
  );

  static void _put(Sheet sheet, int col, int row, String text, CellStyle style) {
    final cell = sheet.cell(CellIndex.indexByColumnRow(columnIndex: col, rowIndex: row));
    cell.value = TextCellValue(text);
    cell.cellStyle = style;
  }
}
