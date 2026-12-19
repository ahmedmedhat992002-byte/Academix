import 'package:acadmix_app/core/config/supabase_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() => SupabaseConfig.sessionRole = null);

  test('verified staff session role wins over missing account metadata', () {
    SupabaseConfig.sessionRole = 'Admin';
    expect(SupabaseConfig.role, 'Admin');
    SupabaseConfig.sessionRole = 'Advisor';
    expect(SupabaseConfig.role, 'Advisor');
  });

  test('no session role defaults to Student', () {
    SupabaseConfig.sessionRole = null;
    expect(SupabaseConfig.role, 'Student');
  });
}
