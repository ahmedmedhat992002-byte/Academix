import 'dart:async';
import 'package:acadmix_app/features/auth/presentation/screens/auth_callback_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _Auth extends Fake implements GoTrueClient {
  final events = StreamController<AuthState>.broadcast();
  @override
  User? currentUser;
  @override
  Stream<AuthState> get onAuthStateChange => events.stream;
}

class _Client extends Fake implements SupabaseClient {
  @override
  final _Auth auth = _Auth();
}

void main() {
  const user = User(
    id: 'test',
    aud: 'authenticated',
    createdAt: '',
    appMetadata: {'provider': 'google'},
    userMetadata: {},
  );
  for (final role in ['Admin', 'Advisor']) {
    testWidgets('Google callback displays the selected $role code field', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({
        'google_login_requested_role': role,
      });
      final client = _Client();
      addTearDown(client.auth.events.close);
      if (role == 'Admin') client.auth.currentUser = user;
      await tester.pumpWidget(
        MaterialApp(home: AuthCallbackHandlerScreen(client: client)),
      );
      if (role == 'Advisor') {
        await tester.pump(const Duration(seconds: 4));
        client.auth.currentUser = user;
        client.auth.events.add(
          AuthState(
            AuthChangeEvent.signedIn,
            Session(accessToken: 'test', tokenType: 'bearer', user: user),
          ),
        );
      }
      await tester.pump();
      await tester.pump();
      expect(find.text('$role access code'), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });
  }

  testWidgets('Missing callback session times out and can recover on retry', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'google_login_requested_role': 'Admin',
    });
    final client = _Client();
    addTearDown(client.auth.events.close);
    await tester.pumpWidget(
      MaterialApp(home: AuthCallbackHandlerScreen(client: client)),
    );
    await tester.pump(const Duration(seconds: 21));
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('Back to sign in'), findsOneWidget);
    client.auth.currentUser = user;
    await tester.tap(find.text('Retry'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Admin access code'), findsOneWidget);
  });
}
