import 'package:acadmix_app/core/import/csv_import.dart';
import 'package:acadmix_app/core/import/xlsx_import.dart';
import 'package:excel_community/excel_community.dart';
import 'package:flutter_test/flutter_test.dart';

List<int> _workbook(List<List<CellValue>> rows) {
  final excel = Excel.createExcel();
  final sheet = excel[excel.getDefaultSheet()!];
  for (var r = 0; r < rows.length; r++) {
    for (var c = 0; c < rows[r].length; c++) {
      sheet.updateCell(
        CellIndex.indexByColumnRow(columnIndex: c, rowIndex: r),
        rows[r][c],
      );
    }
  }
  return excel.encode()!;
}

void main() {
  group('XLSX import', () {
    test('attendance sheet parses with numeric cells', () {
      final bytes = _workbook([
        [
          TextCellValue('student_id'),
          TextCellValue('course_code'),
          TextCellValue('held'),
          TextCellValue('attended'),
        ],
        [
          TextCellValue('2026001'),
          TextCellValue('MIS101'),
          const IntCellValue(10),
          const DoubleCellValue(8),
        ],
      ]);
      final preview = CsvImport.parseAttendance(
        XlsxImport.firstSheetToCsv(bytes),
      );
      expect(preview.errors, isEmpty);
      expect(preview.rows, hasLength(1));
      expect(preview.rows.single.held, 10);
      expect(preview.rows.single.attended, 8);
    });

    test('timetable sheet parses with time cells and error preview', () {
      final bytes = _workbook([
        [
          TextCellValue('course_code'),
          TextCellValue('day'),
          TextCellValue('start'),
          TextCellValue('end'),
        ],
        [
          TextCellValue('MIS101'),
          TextCellValue('Sunday'),
          const TimeCellValue(hour: 9),
          const TimeCellValue(hour: 11),
        ],
        [
          TextCellValue('MIS102'),
          TextCellValue('Funday'),
          const TimeCellValue(hour: 9),
          const TimeCellValue(hour: 11),
        ],
      ]);
      final preview = CsvImport.parseTimetable(
        XlsxImport.firstSheetToCsv(bytes),
        defaultSemester: 'Fall',
      );
      expect(preview.rows, hasLength(1));
      expect(preview.rows.single.startTime, '09:00');
      expect(preview.errors, hasLength(1));
      expect(preview.canImport, isFalse);
    });

    test('invalid bytes raise a clear FormatException', () {
      expect(
        () => XlsxImport.firstSheetToCsv([1, 2, 3]),
        throwsFormatException,
      );
    });
  });
}
