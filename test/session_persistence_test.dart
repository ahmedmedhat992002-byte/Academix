import 'package:acadmix_app/core/router/app_router.dart';
import 'package:acadmix_app/features/auth/presentation/screens/staff_google_login.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('signed-in user lands on their role home, not login', () {
    expect(AppRouter.homeForRole('Admin'), '/admin-dashboard');
    expect(AppRouter.homeForRole('Advisor'), '/advisor-dashboard');
    expect(AppRouter.homeForRole('Student'), '/analytics');
  });

  test('staff verification persists across app restarts until sign-out',
      () async {
    SharedPreferences.setMockInitialValues({});
    StaffGoogleLogin.verifiedSession = 'user1/2026-12-19';
    await Future<void>.delayed(Duration.zero);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('staff_verified_session'), 'user1/2026-12-19');

    // Simulate restart: in-memory value restored from storage.
    await StaffGoogleLogin.restoreVerifiedSession();
    expect(StaffGoogleLogin.verifiedSession, 'user1/2026-12-19');

    // Explicit sign-out clears it.
    StaffGoogleLogin.verifiedSession = null;
    await Future<void>.delayed(Duration.zero);
    expect(prefs.getString('staff_verified_session'), isNull);
  });
}
