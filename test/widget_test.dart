import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:acadmix_app/features/academic_copilot/presentation/widgets/auto_portfolio_cv_modal.dart';
import 'package:acadmix_app/core/config/supabase_config.dart';
import 'package:acadmix_app/main.dart';

void main() {
  testWidgets('Acadmix App Complete 5-Screen Flow & AI Academic Copilot Test', (
    WidgetTester tester,
  ) async {
    // 1. Launch App (Sets mobile screen size 393 x 852 px)
    tester.view.physicalSize = const Size(393 * 2, 852 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({});
    SupabaseConfig.demo = true;
    await tester.pumpWidget(const AcadmixApp());
    await tester.pumpAndSettle();

    // Verify Screen 1: Sign In Screen (new role-based design)
    expect(find.byKey(const Key('signin-hero-student')), findsOneWidget);
    expect(find.text('Welcome'), findsOneWidget);
    expect(find.text('Your courses, hours and timetable'), findsOneWidget);
    expect(find.text('Student'), findsOneWidget);
    expect(find.text('Advisor'), findsOneWidget);
    expect(find.text('Admin'), findsOneWidget);
    expect(find.text('Sign in as Student'), findsOneWidget);

    // Verify removed elements are absent
    expect(find.text('Acadmix'), findsNothing);
    expect(find.text('Welcome Back'), findsNothing);
    expect(
      find.text('First-time student? Setup your academic record & courses'),
      findsNothing,
    );
    expect(find.textContaining('Supabase'), findsNothing);
    expect(find.text('v1.0.14'), findsNothing);
    expect(find.text('Keep me signed in'), findsNothing);

    await tester.ensureVisible(find.text('Sign in as Student'));
    await tester.tap(find.text('Sign in as Student'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'Test Student');
    await tester.enterText(find.byType(TextField).at(1), '20260001');

    // Verify Academic Setup Wizard gates the entire application
    expect(find.text('Student Academic Profile Setup'), findsOneWidget);
    expect(find.text('Start Academic Setup'), findsWidgets);
    expect(find.text('1. Academic Info'), findsOneWidget);
    expect(find.text('2. Passed Courses'), findsOneWidget);
    expect(find.text('3. Current Semester'), findsOneWidget);

    // Move from Step 1 to Step 2
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    // Move from Step 2 to Step 3
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    // First-year registration is Advisor-owned and view-only for the student.
    await tester.scrollUntilVisible(
      find.textContaining('your Academic Advisor registers your courses for you'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.textContaining('your Academic Advisor registers your courses for you'),
      findsOneWidget,
    );
    expect(find.text('Select Term Courses'), findsNothing);

    // Complete setup -> Unlocks the entire application
    await tester.tap(find.text('Complete & Save Profile').first);
    await tester.pumpAndSettle();

    // Verify Screen 2: Academic Analytics Dashboard unlocked!
    expect(find.text('Academic Key Metrics'), findsOneWidget);
    expect(find.text('Semester 1 (Fall)'), findsWidgets);
    expect(find.text('Attendance Rate'), findsOneWidget);

    // Verify AI Academic Copilot Suite in Dashboard
    final natureFinder = find.text('Course Nature Mastery Profile');
    await tester.ensureVisible(natureFinder);
    await tester.pumpAndSettle();
    expect(natureFinder, findsOneWidget);

    expect(find.text('AI Academic Copilot Suite'), findsOneWidget);
    expect(find.text('Final Grade Estimator'), findsOneWidget);
    expect(find.text('Lecture-to-Quiz AI'), findsOneWidget);
    expect(find.text('Drop Risk & Rescue'), findsOneWidget);
    expect(find.text('Prerequisite Gap'), findsOneWidget);

    // Test Final Grade Estimator Modal
    final finalGradeBtn = find.text('Final Grade Estimator');
    await tester.ensureVisible(finalGradeBtn);
    await tester.pumpAndSettle();
    await tester.tap(finalGradeBtn);
    await tester.pumpAndSettle();
    expect(find.text('Final Grade & Target Predictor'), findsOneWidget);
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();

    // Test Lecture Quiz AI Modal
    final lectureQuizBtn = find.text('Lecture-to-Quiz AI');
    await tester.ensureVisible(lectureQuizBtn);
    await tester.pumpAndSettle();
    await tester.tap(lectureQuizBtn);
    await tester.pumpAndSettle();
    expect(find.text('Lecture-to-Quiz AI'), findsWidgets);
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();

    // Switch to Tab 2: Recommendations Hub
    await tester.tap(find.byIcon(Icons.lightbulb_outline));
    await tester.pumpAndSettle();

    // Verify Screen 3: Recommendations Hub (real Year 1 eligible courses, no fake cards)
    expect(find.text('Recommendations Hub'), findsOneWidget);
    expect(find.text('Principles of Management'), findsOneWidget);
    expect(find.text('Principles of Accounting 1'), findsOneWidget);
    expect(find.textContaining('GPA Boost'), findsNothing);

    // Test Recommendations Hub Filter Tabs
    // Tab 1: Career Tracks (Skill-Tree & Market Gap)
    final careerTracksTab = find.text('Career Tracks');
    await tester.ensureVisible(careerTracksTab);
    await tester.pumpAndSettle();
    await tester.tap(careerTracksTab);
    await tester.pumpAndSettle();
    expect(find.text('Skill-Tree & Career Market Gap'), findsOneWidget);
    expect(find.text('Curriculum Coverage Ratio'), findsOneWidget);

    // Tab 2: Resources (Crowdsourced Notes & Peer Skill Swap)
    final resourcesTab = find.text('Resources');
    await tester.ensureVisible(resourcesTab);
    await tester.pumpAndSettle();
    await tester.tap(resourcesTab);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Crowdsourced Top Notes'), findsOneWidget);
    expect(find.text('Peer-to-Peer Skill Swap'), findsOneWidget);

    // Switch to Tab 3: About Screen
    await tester.tap(find.byIcon(Icons.info_outline));
    await tester.pumpAndSettle();

    // Verify Screen 4: About & Academix Bylaws Guide
    expect(find.text('About'), findsWidgets);
    expect(find.text('Academic Supervision'), findsOneWidget);

    // Scroll down to ensure visible, then tap
    final bylawsFinder = find.text('View Faculty Bylaws & Credit Hours');
    await tester.ensureVisible(bylawsFinder);
    await tester.pumpAndSettle();
    await tester.tap(bylawsFinder);
    await tester.pumpAndSettle();

    // Verify Academix bylaws content (Page 22 & Page 3 extracted from files)
    expect(
      find.text('Faculty of Business & Management (Academix) Bylaws Guide'),
      findsOneWidget,
    );
    expect(
      find.text('1. Graduation Credit Hours Distribution'),
      findsOneWidget,
    );
    expect(find.text('General Requirements'), findsOneWidget);
    expect(find.text('College Requirements'), findsOneWidget);
    expect(find.text('Major Requirements (BIS)'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('2. Academic Departments'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('2. Academic Departments'), findsOneWidget);

    // Close Bylaws Bottom Sheet
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();

    // Switch to Tab 4: Profile Screen
    await tester.tap(find.byIcon(Icons.person_outline));
    await tester.pumpAndSettle();

    // Verify Screen 5: Profile & Digital ID Card
    expect(find.text('Academix'), findsWidgets);
    expect(find.text('STUDENT ID'), findsOneWidget);

    // Test Auto-Portfolio CV Modal
    final portfolioTile = find.text('Verified Academic Portfolio (CV)');
    await tester.ensureVisible(portfolioTile);
    await tester.pumpAndSettle();
    await tester.tap(portfolioTile);
    await tester.pumpAndSettle();

    expect(find.text('Verified Academic Portfolio (CV)'), findsWidgets);
    expect(find.text('Cumulative GPA'), findsWidgets);
    Navigator.of(tester.element(find.byType(AutoPortfolioCvModal))).pop();
    await tester.pumpAndSettle();

    // Ensure update button is visible and tap it
    final updateProfileFinder = find.text('Update Academic Profile & Courses');
    await tester.ensureVisible(updateProfileFinder);
    await tester.pumpAndSettle();
    await tester.tap(updateProfileFinder);
    await tester.pumpAndSettle();

    // Verify Academic Setup Wizard loaded (Step 1, 2, 3)
    expect(find.text('Student Academic Profile Setup'), findsOneWidget);
    expect(find.text('1. Academic Info'), findsOneWidget);
    expect(find.text('2. Passed Courses'), findsOneWidget);
    expect(find.text('3. Current Semester'), findsOneWidget);

    // Move to Step 2
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    // Verify Passed Courses & Live GPA Calculator
    expect(find.text('Cumulative GPA'), findsOneWidget);
    expect(find.text('Completed Credits'), findsOneWidget);

    // Move to Step 3
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    // Verify Current Semester Registration & Credit Load rules
    expect(
      find.textContaining('your Academic Advisor registers your courses for you'),
      findsOneWidget,
    );

    // Finish Setup
    await tester.tap(find.text('Complete & Save Profile').first);
    await tester.pumpAndSettle();

    // Return to Analytics Dashboard
    expect(find.text('Academic Key Metrics'), findsOneWidget);

    // Go to Profile again and test RTL toggle
    await tester.tap(find.byIcon(Icons.person_outline));
    await tester.pumpAndSettle();

    final arLangFinder = find.text('العربية');
    await tester.ensureVisible(arLangFinder);
    await tester.pumpAndSettle();
    await tester.tap(arLangFinder);
    await tester.pumpAndSettle();

    // Verify Arabic Localization
    expect(find.text('منصة أكادمكس (Academix)'), findsWidgets);
    expect(find.text('تحديث السجل الأكاديمي والمقررات'), findsOneWidget);
  });
}
