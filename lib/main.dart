import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'core/admin/admin_overrides_service.dart';
import 'core/config/supabase_config.dart';
import 'core/localization/app_localizations.dart';
import 'core/localization/locale_cubit.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_cubit.dart';
import 'features/auth/presentation/screens/staff_google_login.dart';
import 'features/onboarding/presentation/cubit/academic_profile_cubit.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AdminOverridesService.load();
  await SupabaseConfig.init();
  await StaffGoogleLogin.restoreVerifiedSession();
  // Preload the saved profile so a returning student lands on their
  // dashboard instead of being gated to setup by an empty profile.
  final profileCubit = AcademicProfileCubit();
  try {
    await profileCubit.loadSavedProfile().timeout(const Duration(seconds: 5));
  } catch (_) {}
  runApp(AcadmixApp(profileCubit: profileCubit));
}

class AcadmixApp extends StatelessWidget {
  final AcademicProfileCubit? profileCubit;
  const AcadmixApp({super.key, this.profileCubit});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<LocaleCubit>(create: (_) => LocaleCubit()),
        BlocProvider<AcademicProfileCubit>.value(value: profileCubit ?? AcademicProfileCubit()),
        BlocProvider<ThemeCubit>(create: (_) => ThemeCubit()),
      ],
      child: BlocBuilder<ThemeCubit, bool>(
        builder: (context, isDark) => BlocBuilder<LocaleCubit, Locale>(
        builder: (context, locale) {
          final isArabic = locale.languageCode == 'ar';

          return MaterialApp.router(
            title: 'Acadmix AI',
            debugShowCheckedModeBanner: false,
            locale: locale,
            supportedLocales: const [
              Locale('en', ''),
              Locale('ar', ''),
            ],
            localizationsDelegates: const [
              AppLocalizationsDelegate(),
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            theme: AppTheme.getTheme(isArabic: isArabic),
            darkTheme: AppTheme.getDarkTheme(isArabic: isArabic),
            themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
            routerConfig: AppRouter.router,
          );
        },
        ),
      ),
    );
  }
}
