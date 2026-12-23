import 'package:acadmix_app/core/config/supabase_config.dart';
import 'package:acadmix_app/core/localization/app_localizations.dart';
import 'package:acadmix_app/core/localization/locale_cubit.dart';
import 'package:acadmix_app/core/theme/app_theme.dart';
import 'package:acadmix_app/features/auth/presentation/screens/signin_screen.dart';
import 'package:acadmix_app/features/onboarding/presentation/cubit/academic_profile_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('SignInRoleTheme defines distinct accent colors and icons per role', () {
    const roles = [
      SignInRoleTheme.student,
      SignInRoleTheme.advisor,
      SignInRoleTheme.admin,
    ];

    final accents = roles.map((r) => r.accent).toSet();
    final icons = roles.map((r) => r.icon).toSet();

    expect(accents.length, 3);
    expect(icons.length, 3);
    expect(SignInRoleTheme.of('Student'), SignInRoleTheme.student);
    expect(SignInRoleTheme.of('Advisor'), SignInRoleTheme.advisor);
    expect(SignInRoleTheme.of('Admin'), SignInRoleTheme.admin);
  });

  testWidgets(
    'SignInScreen switches role hero/labels, preserves typed email, and omits removed elements',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(393 * 2, 852 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      SharedPreferences.setMockInitialValues({});
      SupabaseConfig.demo = true;
      addTearDown(() => SupabaseConfig.demo = false);

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<LocaleCubit>(create: (_) => LocaleCubit()),
            BlocProvider<AcademicProfileCubit>(
              create: (_) => AcademicProfileCubit(),
            ),
          ],
          child: MaterialApp(
            locale: const Locale('en', ''),
            supportedLocales: const [Locale('en', ''), Locale('ar', '')],
            localizationsDelegates: const [
              AppLocalizationsDelegate(),
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            theme: AppTheme.getTheme(isArabic: false),
            home: const SignInScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Default Student state
      expect(find.byKey(const Key('signin-hero-student')), findsOneWidget);
      expect(find.text('Welcome'), findsOneWidget);
      expect(find.text('Sign in as Student'), findsOneWidget);

      // Removed elements must be absent
      expect(find.textContaining('Supabase'), findsNothing);
      expect(find.text('v1.0.14'), findsNothing);
      expect(find.text('Keep me signed in'), findsNothing);
      expect(
        find.text('First-time student? Setup your academic record & courses'),
        findsNothing,
      );

      // Type email before switching roles
      const typedEmail = 'ahmed@academix.app';
      await tester.enterText(find.byType(TextField).first, typedEmail);
      await tester.pump();

      // Switch to Advisor
      await tester.tap(find.byKey(const Key('role-advisor')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('signin-hero-advisor')), findsOneWidget);
      expect(find.text('Advisor Portal'), findsOneWidget);
      expect(find.text('Sign in as Advisor'), findsOneWidget);
      expect(find.text(typedEmail), findsOneWidget);

      // Switch to Admin
      await tester.tap(find.byKey(const Key('role-admin')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('signin-hero-admin')), findsOneWidget);
      expect(find.text('Admin Console'), findsOneWidget);
      expect(find.text('Sign in as Admin'), findsOneWidget);
      expect(find.text(typedEmail), findsOneWidget);
    },
  );
}
