import 'package:acadmix_app/features/auth/presentation/screens/staff_google_login.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final role in ['Admin', 'Advisor']) {
    testWidgets('$role requires its own code', (tester) async {
      bool? accepted;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              return TextButton(
                onPressed: () async {
                  accepted = await StaffGoogleLogin.challenge(
                    context,
                    role,
                    verify: (code) async => code == role.toUpperCase(),
                  );
                },
                child: const Text('Google'),
              );
            },
          ),
        ),
      );
      await tester.tap(find.text('Google'));
      await tester.pumpAndSettle();
      expect(find.text('$role access code'), findsOneWidget);
      await tester.enterText(
        find.byType(TextField),
        role == 'Admin' ? 'ADV2026' : 'ADM2026',
      );
      await tester.tap(find.text('Sign in'));
      await tester.pump();
      expect(find.text('Incorrect code'), findsOneWidget);
      expect(accepted, isNull);
      await tester.enterText(find.byType(TextField), role.toUpperCase());
      await tester.tap(find.text('Sign in'));
      await tester.pumpAndSettle();
      expect(accepted, isTrue);
      await tester.tap(find.text('Google'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(accepted, isFalse);
    });
  }
}
