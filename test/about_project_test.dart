import 'package:acadmix_app/features/about/presentation/screens/about_project_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('About credits the supervisor and every team member', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: AboutUsProjectScreen()));
    expect(find.text('Dr. Ganna'), findsOneWidget);
    for (final member in AboutUsProjectScreen.team) {
      expect(find.text(member.$1), findsOneWidget);
      expect(find.text(member.$2), findsOneWidget);
    }
    expect(AboutUsProjectScreen.team.length, 9);
  });
}
