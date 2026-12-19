import 'package:acadmix_app/features/auth/presentation/screens/staff_google_login.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('StaffGoogleLogin.normalizeAccessCode', () {
    test('normalizes Arabic-Indic digits', () {
      expect(StaffGoogleLogin.normalizeAccessCode('١١٢٢٣٣'), '112233');
      expect(StaffGoogleLogin.normalizeAccessCode('٤٤٥٥٦٦'), '445566');
    });

    test('normalizes Eastern Arabic/Persian digits', () {
      expect(StaffGoogleLogin.normalizeAccessCode('۱۱۲۲۳۳'), '112233');
      expect(StaffGoogleLogin.normalizeAccessCode('۴۴۵۵۶۶'), '445566');
    });

    test('trims whitespace and uppercases legacy codes', () {
      expect(
        StaffGoogleLogin.normalizeAccessCode('  eelu-adm-٢٠٢٦  '),
        'EELU-ADM-2026',
      );
    });
  });

  group('StaffGoogleLogin.isAcceptedAccessCode', () {
    test('accepts current numeric codes in either digit script', () {
      expect(
        StaffGoogleLogin.isAcceptedAccessCode('١١٢٢٣٣', admin: true),
        isTrue,
      );
      expect(
        StaffGoogleLogin.isAcceptedAccessCode('۴۴۵۵۶۶', admin: false),
        isTrue,
      );
    });

    test('keeps legacy codes working and rejects the other role code', () {
      expect(
        StaffGoogleLogin.isAcceptedAccessCode('ADM2026', admin: true),
        isTrue,
      );
      expect(
        StaffGoogleLogin.isAcceptedAccessCode('112233', admin: false),
        isFalse,
      );
    });
  });
}
