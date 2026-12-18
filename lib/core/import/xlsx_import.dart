import 'package:excel_community/excel_community.dart';

/// Converts the first sheet of an .xlsx workbook to CSV text so the
/// existing CSV parsers (and their error preview) handle attendance and
/// timetable imports identically for both formats.
abstract final class XlsxImport {
  static String firstSheetToCsv(List<int> bytes) {
    final Excel workbook;
    try {
      workbook = Excel.decodeBytes(bytes);
    } catch (error) {
      throw FormatException('Could not read the Excel (.xlsx) file: $error');
    }
    if (workbook.tables.isEmpty) {
      throw const FormatException(
        'The Excel (.xlsx) file has no sheets; no rows were imported.',
      );
    }
    final sheet = workbook.tables.values.first;
    final buffer = StringBuffer();
    for (final row in sheet.rows) {
      buffer.writeln(
        row.map((cell) => _escape(_cellText(cell?.value))).join(','),
      );
    }
    return buffer.toString();
  }

  static String _cellText(CellValue? value) => switch (value) {
    null => '',
    TextCellValue v => v.value.toString(),
    IntCellValue v => v.value.toString(),
    DoubleCellValue v =>
      v.value == v.value.truncateToDouble()
          ? v.value.truncate().toString()
          : v.value.toString(),
    BoolCellValue v => v.value.toString(),
    DateCellValue v =>
      '${v.year.toString().padLeft(4, '0')}-${v.month.toString().padLeft(2, '0')}-${v.day.toString().padLeft(2, '0')}',
    TimeCellValue v =>
      '${v.hour.toString().padLeft(2, '0')}:${v.minute.toString().padLeft(2, '0')}',
    DateTimeCellValue v =>
      '${v.year.toString().padLeft(4, '0')}-${v.month.toString().padLeft(2, '0')}-${v.day.toString().padLeft(2, '0')} '
          '${v.hour.toString().padLeft(2, '0')}:${v.minute.toString().padLeft(2, '0')}',
    FormulaCellValue v => _cellText(v.cachedValue),
  };

  static String _escape(String value) => value.contains(RegExp(r'[",\n\r]'))
      ? '"${value.replaceAll('"', '""')}"'
      : value;
}
