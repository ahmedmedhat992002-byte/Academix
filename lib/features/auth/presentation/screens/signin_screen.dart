import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/config/supabase_config.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/localization/locale_cubit.dart';
import '../../../../shared/widgets/acadmix_logo.dart';
import '../../../onboarding/presentation/cubit/academic_profile_cubit.dart';
import '../../data/auth_service.dart';
import 'staff_google_login.dart';

class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> with WidgetsBindingObserver {
  String _selectedRole = 'Student';
  bool _obscurePassword = true;
  bool _keepMeSignedIn = true;
  bool _isLoading = false;
  bool _isSignUp = false;
  bool _handlingAuth = false;
  bool _emailAuthInProgress = false;

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _studentIdController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  StreamSubscription<AuthState>? _authSubscription;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    StaffGoogleLogin.requested().then((r) {
      if (mounted && r != null) setState(() => _selectedRole = SupabaseConfig.normalizeRole(r));
    });
    SharedPreferences.getInstance().then((prefs) {
      if (!mounted) return;
      setState(() {
        _isSignUp = prefs.getBool('auth_signup_tab') ?? _isSignUp;
        final savedRole = prefs.getString('auth_selected_role');
        if (savedRole != null) _selectedRole = SupabaseConfig.normalizeRole(savedRole);
      });
    });
    _listenToAuthChanges();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      final user = SupabaseConfig.client?.auth.currentUser;
      if (user != null && mounted) {
        final name = user.userMetadata?['full_name'] as String? ??
            user.userMetadata?['name'] as String? ??
            user.email?.split('@').first ??
            'Student';
        final email = user.email ?? 'student@academix.app';
        _onAuthenticated(email: email, initialName: name);
      }
    }
  }

  void _listenToAuthChanges() {
    final client = SupabaseConfig.client;
    if (client != null) {
      _authSubscription = client.auth.onAuthStateChange.listen((data) {
        final AuthChangeEvent event = data.event;
        final Session? session = data.session;

        if ((event == AuthChangeEvent.signedIn ||
              event == AuthChangeEvent.initialSession) &&
          session != null) {
          final user = session.user;
          final name = user.userMetadata?['full_name'] as String? ??
              user.userMetadata?['name'] as String? ??
              user.email?.split('@').first ??
              'Student';
          final email = user.email ?? 'student@academix.app';

          if (mounted) {
            _onAuthenticated(email: email, initialName: name);
          }
        }
      });
    }
  }

  void _saveAuthTab() {
    SharedPreferences.getInstance().then((prefs) {
      prefs.setBool('auth_signup_tab', _isSignUp);
      prefs.setString('auth_selected_role', _selectedRole);
    });
  }

  Future<void> _markAccountAsRegistered(String email) async {
    try {
      final clean = email.trim().toLowerCase();
      final prefs = await SharedPreferences.getInstance();
      final list = prefs.getStringList('registered_students_emails') ?? [];
      if (!list.contains(clean)) {
        list.add(clean);
        await prefs.setStringList('registered_students_emails', list);
      }
      await prefs.setBool('is_registered_$clean', true);
    } catch (_) {}
  }

  Future<void> _routeByRole(String role) async {
    if (!mounted) return;
    final normalized = SupabaseConfig.normalizeRole(role);
    if (normalized == 'Admin' || normalized == 'Advisor') {
      final user0 = SupabaseConfig.client?.auth.currentUser;
      final serverRole = SupabaseConfig.normalizeRole(
        user0?.appMetadata['role']?.toString(),
      );
      final alreadyVerified =
          user0 != null &&
          (serverRole == normalized ||
              StaffGoogleLogin.verifiedSession ==
                  '${user0.id}/${user0.lastSignInAt}');
      final ok =
          alreadyVerified ||
          await StaffGoogleLogin.challenge(context, normalized);
      if (!mounted) return;
      if (!ok) {
        if (mounted) {
          final isAr = AppStrings.of(context).isArabic;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                isAr
                    ? 'لم يتم تأكيد كود الصلاحية. يمكنك إعادة المحاولة أو الدخول كطالب.'
                    : 'Access code not confirmed. You can retry or select Student.',
              ),
            ),
          );
        }
        return;
      }
      SupabaseConfig.sessionRole = normalized;
      final user = SupabaseConfig.client?.auth.currentUser;
      if (user != null) {
        StaffGoogleLogin.verifiedSession = '${user.id}/${user.lastSignInAt}';
      }
      context.go(normalized == 'Admin' ? '/admin-dashboard' : '/advisor-dashboard');
      return;
    }
    SupabaseConfig.sessionRole = 'Student';
    // Reload the saved profile (local + server record) so a returning
    // student goes straight home instead of refilling setup.
    await context.read<AcademicProfileCubit>().loadSavedProfile();
    if (!mounted) return;
    final profile = context.read<AcademicProfileCubit>().state;
    context.go(profile.hasCompletedSetup ? '/analytics' : '/academic-setup');
  }

  Future<void> _onAuthenticated({
    required String email,
    String? initialName,
    String? role,
  }) async {
    if (!mounted || _handlingAuth || _emailAuthInProgress) return;
    _handlingAuth = true;
    try {
      final cubit = context.read<AcademicProfileCubit>();
      final currentProfile = cubit.state;
      // A live Supabase session is proof of registration; never reject a
      // signed-in user based on local flags (that broke Google sign-up).
      await _markAccountAsRegistered(email);
      if (!mounted) return;
      // Google accounts carry no role metadata, so the auth listener and
      // app-resume paths arrive here with no role. Fall back to the role
      // the user picked before Google sign-in (remembered), then to the
      // currently selected tab, so Admin/Advisor never land in the
      // student registration flow.
      final storedRole = SupabaseConfig.role;
      final requestedRole = await StaffGoogleLogin.requested();
      if (!mounted) return;
      final resolvedRole = SupabaseConfig.normalizeRole(
        role ??
            (storedRole != 'Student'
                ? storedRole
                : (requestedRole ?? _selectedRole)),
      );
      await StaffGoogleLogin.clear();
      // Staff go straight to their dashboard (after access-code check).
      if (resolvedRole != 'Student') {
        await _routeByRole(resolvedRole);
        return;
      }
      final resolvedName = (initialName != null && initialName.isNotEmpty)
          ? initialName
          : (currentProfile.studentName.isNotEmpty
              ? currentProfile.studentName
              : email.split('@').first);
      if (!mounted) return;
      if (currentProfile.studentId.trim().isEmpty) {
        _showGoogleStudentIdModal(context, initialName: resolvedName, email: email);
      } else {
        await _routeByRole('Student');
      }
    } finally {
      _handlingAuth = false;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _authSubscription?.cancel();
    _nameController.dispose();
    _studentIdController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _handleSignIn() async {
    final s = AppStrings.of(context);
    final isArabic = s.isArabic;
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (!SupabaseConfig.demo && (email.isEmpty || !email.contains('@'))) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isArabic
                ? 'يرجى إدخال البريد الإلكتروني الجامعي الصحيح'
                : 'Please enter a valid university email address',
          ),
          backgroundColor: AppColors.destructiveRed,
        ),
      );
      return;
    }
    if (!SupabaseConfig.demo && password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isArabic ? 'يرجى إدخال كلمة المرور' : 'Please enter your password',
          ),
          backgroundColor: AppColors.destructiveRed,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);
    _emailAuthInProgress = true;
    final result = await AuthService().signInWithEmailPassword(
      email: email.isNotEmpty ? email : 'student@academix.app',
      password: password,
    );
    if (!mounted) {
      _emailAuthInProgress = false;
      return;
    }
    setState(() => _isLoading = false);

    if (result.isSuccess) {
      if (result.displayName != null && result.displayName!.isNotEmpty) {
        context.read<AcademicProfileCubit>().updateStudentName(
          result.displayName!,
        );
      }
      await _markAccountAsRegistered(result.email ?? email);
      if (!mounted) return;
      // Trust server app_metadata role when present; allow claiming a staff
      // role only after passing StaffGoogleLogin.challenge against the server.
      final role = result.role != 'Student' ? result.role : _selectedRole;
      await _routeByRole(role);
      _emailAuthInProgress = false;
    } else {
      _emailAuthInProgress = false;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.errorMessage ?? 'Authentication failed'),
          backgroundColor: AppColors.destructiveRed,
        ),
      );
    }
  }

  void _handleSignUp() async {
    final s = AppStrings.of(context);
    final isArabic = s.isArabic;
    final name = _nameController.text.trim();
    final studentId = _studentIdController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (!SupabaseConfig.demo && (email.isEmpty || !email.contains('@'))) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isArabic
                ? 'يرجى إدخال البريد الإلكتروني الجامعي الصحيح'
                : 'Please enter a valid email address',
          ),
          backgroundColor: AppColors.destructiveRed,
        ),
      );
      return;
    }

    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isArabic ? 'يرجى إدخال اسم الطالب بالكامل' : 'Please enter your full name'),
          backgroundColor: AppColors.destructiveRed,
        ),
      );
      return;
    }

    if (_selectedRole == 'Student' && studentId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isArabic ? 'يرجى إدخال كود الطالب الجامعي' : 'Please enter your student ID'),
          backgroundColor: AppColors.destructiveRed,
        ),
      );
      return;
    }

    if (password.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isArabic ? 'يجب ألا تقل كلمة المرور عن 6 أحرف' : 'Password must be at least 6 characters'),
          backgroundColor: AppColors.destructiveRed,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);
    _emailAuthInProgress = true;
    final effectiveEmail = email.isNotEmpty ? email : 'student@academix.app';
    final result = await AuthService().signUpWithEmailPassword(
      email: effectiveEmail,
      password: password,
      fullName: name,
      role: _selectedRole,
    );
    if (!mounted) { _emailAuthInProgress = false; return; }
    setState(() => _isLoading = false);

    if (result.isSuccess) {
      await _markAccountAsRegistered(effectiveEmail);
      if (!mounted) return;
      context.read<AcademicProfileCubit>().updateRegistrationBasics(
        name: name,
        id: studentId,
      );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isArabic
                ? 'تم إنشاء الحساب وحفظ بياناتك بنجاح! مرحباً بك $name'
                : 'Account created successfully! Welcome, $name',
          ),
          backgroundColor: AppColors.accentTeal,
        ),
      );
      await _routeByRole(_selectedRole);
      _emailAuthInProgress = false;
    } else {
      _emailAuthInProgress = false;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.errorMessage ?? 'Sign up failed'),
          backgroundColor: AppColors.destructiveRed,
        ),
      );
    }
  }

  void _handleGoogleSignIn() async {
    await StaffGoogleLogin.remember(_selectedRole); _saveAuthTab();
    setState(() => _isLoading = true);
    final result = await AuthService().signInWithGoogle();
    if (!mounted) return;
    setState(() => _isLoading = false);

    if (result.isSuccess) {
      // OAuth opens the browser; routing happens in the callback/listener
      // once a real session exists. Routing now would challenge/route
      // before Google sign-in even happened.
      if (SupabaseConfig.client?.auth.currentUser != null) {
        _onAuthenticated(
          email: result.email ?? 'student@academix.app',
          initialName: result.displayName,
          role: _selectedRole,
        );
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.errorMessage ?? 'Google sign in failed'),
          backgroundColor: AppColors.destructiveRed,
        ),
      );
    }
  }

  void _showGoogleStudentIdModal(
    BuildContext context, {
    required String initialName,
    required String email,
  }) {
    final nameCtrl = TextEditingController(text: initialName);
    final idCtrl = TextEditingController();
    final s = AppStrings.of(context);
    final isArabic = s.isArabic;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(ctx).viewInsets.bottom,
        ),
        child: Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(AppDimensions.radiusModal)),
          ),
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.badge_rounded,
                      color: AppColors.primaryRoyalBlue,
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isArabic ? 'إكمال تسجيل بيانات الطالب' : 'Complete Student Registration',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textMain,
                          ),
                        ),
                        Text(
                          email,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                isArabic
                    ? 'يرجى تأكيد اسمك بالكامل وإدخال كود الطالب الجامعي لحفظ ومزامنة سجلك الأكاديمي.'
                    : 'Please confirm your full name and student ID to link and save your academic record.',
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textMuted,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 16),
              // Name Field
              Text(
                isArabic ? 'الاسم بالكامل' : 'Full Name',
                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.textMain),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: nameCtrl,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.person_outline, size: 20),
                  hintText: isArabic ? 'مثال: أحمد محمد' : 'e.g. Ahmed Mohamed',
                ),
              ),
              const SizedBox(height: 14),
              // Student ID Field
              Text(
                isArabic ? 'كود الطالب الجامعي (Student ID)' : 'Student ID Number',
                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.textMain),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: idCtrl,
                keyboardType: TextInputType.text,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.numbers_rounded, size: 20),
                  hintText: isArabic ? 'مثال: 20230145' : 'e.g. 20230145',
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryNavyDeep,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppDimensions.radiusButton),
                    ),
                  ),
                  onPressed: () {
                    final enteredName = nameCtrl.text.trim();
                    final enteredId = idCtrl.text.trim();
                    if (enteredName.isEmpty || enteredId.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            isArabic ? 'يرجى ملء الاسم وكود الطالب أولاً' : 'Please enter name and student ID',
                          ),
                          backgroundColor: AppColors.destructiveRed,
                        ),
                      );
                      return;
                    }

                    final cubit = context.read<AcademicProfileCubit>();
                    cubit.updateRegistrationBasics(
                      name: enteredName,
                      id: enteredId,
                    );
                    _markAccountAsRegistered(email);
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          isArabic
                              ? 'تم حفظ بياناتك بنجاح! مرحباً بك يا $enteredName 🟢'
                              : 'Profile saved successfully! Welcome, $enteredName 🟢',
                        ),
                        backgroundColor: AppColors.accentTeal,
                        duration: const Duration(seconds: 2),
                      ),
                    );
                    final profile = cubit.state;
                    if (!profile.hasCompletedSetup) {
                      context.go('/academic-setup');
                    } else {
                      context.go('/analytics');
                    }
                  },
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        isArabic ? 'حفظ ومتابعة إلى التطبيق' : 'Save & Enter Acadmix',
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(
                        isArabic ? Icons.arrow_back : Icons.arrow_forward,
                        size: 18,
                        color: Colors.white,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final isArabic = s.isArabic;

    return Scaffold(
      backgroundColor: const Color(0xFFEEF2FF),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          // Language Switcher Button (English / Arabic RTL)
          TextButton.icon(
            onPressed: () => context.read<LocaleCubit>().toggleLocale(),
            icon: const Icon(Icons.language, size: 18, color: AppColors.primaryRoyalBlue),
            label: Text(
              isArabic ? 'English' : 'عربي',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: AppColors.primaryRoyalBlue,
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.screenMarginHorizontal,
              vertical: 8.0,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Container(
                padding: const EdgeInsets.fromLTRB(22, 26, 22, 20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: const [
                    BoxShadow(color: Color(0x1A1E3A8A), blurRadius: 28, offset: Offset(0, 12)),
                  ],
                ),
                child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. Logo & App Title
                  const Center(
                    child: AcadmixLogo(size: 78, showText: true),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _isSignUp
                        ? (isArabic ? 'إنشاء حساب جديد' : 'Create an Account')
                        : s.welcomeBack,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textMain,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _isSignUp
                        ? (isArabic ? 'سجل بياناتك للبدء في الأكاديميك ميكس' : 'Register your details to start with Acadmix')
                        : s.appSubtitle,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textMuted,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Auth Mode Switcher Tab (Sign In vs Sign Up)
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF2F6),
                      borderRadius: BorderRadius.circular(AppDimensions.radiusButton),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: () {
                              setState(() => _isSignUp = false); _saveAuthTab();
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              padding: const EdgeInsets.symmetric(vertical: 9),
                              decoration: BoxDecoration(
                                color: !_isSignUp ? Colors.white : Colors.transparent,
                                borderRadius: BorderRadius.circular(8),
                                boxShadow: !_isSignUp
                                    ? [
                                        const BoxShadow(
                                          color: Color(0x0F000000),
                                          blurRadius: 4,
                                          offset: Offset(0, 2),
                                        ),
                                      ]
                                    : null,
                              ),
                              child: Text(
                                isArabic ? 'تسجيل الدخول' : 'Log In',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: !_isSignUp ? FontWeight.w700 : FontWeight.w500,
                                  color: !_isSignUp ? AppColors.textMain : AppColors.textMuted,
                                ),
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: GestureDetector(
                            onTap: () {
                              setState(() => _isSignUp = true); _saveAuthTab();
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              padding: const EdgeInsets.symmetric(vertical: 9),
                              decoration: BoxDecoration(
                                color: _isSignUp ? Colors.white : Colors.transparent,
                                borderRadius: BorderRadius.circular(8),
                                boxShadow: _isSignUp
                                    ? [
                                        const BoxShadow(
                                          color: Color(0x0F000000),
                                          blurRadius: 4,
                                          offset: Offset(0, 2),
                                        ),
                                      ]
                                    : null,
                              ),
                              child: Text(
                                isArabic ? 'إنشاء حساب' : 'Sign Up',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: _isSignUp ? FontWeight.w700 : FontWeight.w500,
                                  color: _isSignUp ? AppColors.textMain : AppColors.textMuted,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // 2. Role Selector (Student / Advisor / Admin)
                  _buildRoleSelector(s),
                  const SizedBox(height: 18),

                  // In Sign Up Mode: Student Name and Student ID
                  if (_isSignUp) ...[
                    Text(
                      isArabic ? 'الاسم بالكامل' : 'Full Name',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textMain,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _nameController,
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.person_outline, size: 20, color: AppColors.textMuted),
                        hintText: isArabic ? 'مثال: أحمد محمد علي' : 'e.g. Ahmed Mohamed Ali',
                      ),
                    ),
                    if (_selectedRole == 'Student') ...[
                    const SizedBox(height: 14),
                    Text(
                      isArabic ? 'كود الطالب الجامعي (Student ID)' : 'Student ID',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textMain,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _studentIdController,
                      keyboardType: TextInputType.text,
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.badge_outlined, size: 20, color: AppColors.textMuted),
                        hintText: isArabic ? 'مثال: 20230145' : 'e.g. 20230145',
                      ),
                    ),
                    ],
                    const SizedBox(height: 14),
                  ],

                  // 3. Email Input
                  Text(
                    s.universityEmail,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textMain,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.mail_outline, size: 20, color: AppColors.textMuted),
                      suffixIcon: RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                              .hasMatch(_emailController.text.trim())
                          ? const Padding(
                              padding: EdgeInsets.all(12.0),
                              child: Icon(Icons.check_circle, size: 18, color: AppColors.emeraldGreen),
                            )
                          : null,
                      hintText: s.emailHint,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    s.emailInstruction,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textLight,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 4. Password Input
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        s.password,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textMain,
                        ),
                      ),
                      InkWell(
                        onTap: () => _showForgotPasswordModal(context, s),
                        child: Text(
                          s.forgotPassword,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primaryBlueLight,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _passwordController,
                    obscureText: _obscurePassword,
                    decoration: InputDecoration(
                      hintText: '••••••••••••',
                      prefixIcon: const Icon(Icons.lock_outline, size: 20, color: AppColors.textMuted),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                          size: 20,
                          color: AppColors.textMuted,
                        ),
                        onPressed: () {
                          setState(() {
                            _obscurePassword = !_obscurePassword;
                          });
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // 5. Keep me signed in
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 22,
                        height: 22,
                        child: Checkbox(
                          value: _keepMeSignedIn,
                          activeColor: AppColors.primaryRoyalBlue,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(4),
                          ),
                          onChanged: (val) {
                            setState(() {
                              _keepMeSignedIn = val ?? true;
                            });
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        s.keepMeSignedIn,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textMain,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // 6. Primary Action Button (Sign In or Sign Up)
                  SizedBox(
                    height: 50,
                    child: ElevatedButton(
                      onPressed: _isLoading
                          ? null
                          : (_isSignUp ? _handleSignUp : _handleSignIn),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryNavyDeep,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppDimensions.radiusButton),
                        ),
                      ),
                      child: _isLoading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  _isSignUp
                                      ? (isArabic ? 'إنشاء حساب جديد' : 'Create Account')
                                      : s.signIn,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Icon(
                                  isArabic ? Icons.arrow_back : Icons.arrow_forward,
                                  size: 18,
                                  color: Colors.white,
                                ),
                              ],
                            ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Divider: Or Continue With
                  Row(
                    children: [
                      const Expanded(child: Divider()),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text(
                          isArabic ? 'أو المتابعة عبر' : 'Or continue with',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppColors.textMuted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const Expanded(child: Divider()),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Google Sign-In Button (Full Width)
                  SizedBox(
                    height: 48,
                    child: OutlinedButton(
                      onPressed: _isLoading ? null : _handleGoogleSignIn,
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        side: const BorderSide(color: AppColors.borderSubtle),
                        backgroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppDimensions.radiusButton),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 22,
                            height: 22,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white,
                            ),
                            alignment: Alignment.center,
                            child: const Text(
                              'G',
                              style: TextStyle(
                                fontFamily: 'sans-serif',
                                fontWeight: FontWeight.w900,
                                fontSize: 16,
                                color: Color(0xFF4285F4),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            _isSignUp
                                ? (isArabic ? 'إنشاء حساب عبر Google' : 'Sign up with Google')
                                : (isArabic ? 'تسجيل الدخول عبر Google' : 'Sign in with Google'),
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textMain,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Switch Mode Link (Sign In <-> Sign Up)
                  Center(
                    child: TextButton(
                      onPressed: () {
                        setState(() => _isSignUp = !_isSignUp);
                        _saveAuthTab();
                      },
                      child: Text(
                        _isSignUp
                            ? (isArabic ? 'لديك حساب بالفعل؟ تسجيل الدخول' : 'Already have an account? Sign In')
                            : (isArabic ? 'ليس لديك حساب؟ إنشاء حساب جديد' : "Don't have an account? Sign Up"),
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primaryRoyalBlue,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Supabase Connection Status Pill
                  Center(
                    child: InkWell(
                      onTap: () => _showSupabaseConfigModal(context, isArabic),
                      borderRadius: BorderRadius.circular(AppDimensions.radiusPill),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: SupabaseConfig.isConfigured
                              ? const Color(0xFFF0FDF4)
                              : const Color(0xFFEFF6FF),
                          borderRadius: BorderRadius.circular(AppDimensions.radiusPill),
                          border: Border.all(
                            color: SupabaseConfig.isConfigured
                                ? const Color(0xFFBBF7D0)
                                : const Color(0xFFBFDBFE),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              SupabaseConfig.isConfigured
                                  ? Icons.cloud_done_rounded
                                  : Icons.cloud_sync_rounded,
                              size: 15,
                              color: SupabaseConfig.isConfigured
                                  ? const Color(0xFF16A34A)
                                  : AppColors.primaryRoyalBlue,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                SupabaseConfig.isConfigured
                                    ? (isArabic ? 'Supabase: متصل 🟢' : 'Supabase: Connected 🟢')
                                    : (isArabic ? 'Supabase: وضع المحاكاة ⚙️' : 'Supabase: Demo Mode ⚙️'),
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: SupabaseConfig.isConfigured
                                      ? const Color(0xFF166534)
                                      : AppColors.primaryRoyalBlue,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Setup Academic Profile for First Time Student
                  OutlinedButton.icon(
                    onPressed: () {
                      if (SupabaseConfig.demo ||
                          SupabaseConfig.client?.auth.currentSession != null) {
                        context.push('/academic-setup');
                        return;
                      }
                      setState(() {
                        _selectedRole = 'Student';
                        _isSignUp = true;
                      });
                      _saveAuthTab();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            isArabic
                                ? 'أنشئ حساب طالب أولاً لتتمكن من حفظ إعدادك الأكاديمي على الخادم.'
                                : 'Create your Student account first to save your academic setup.',
                          ),
                          backgroundColor: AppColors.primaryRoyalBlue,
                        ),
                      );
                    },
                    icon: const Icon(Icons.app_registration, size: 18),
                    label: Text(
                      s.firstTimeStudentSetup,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
                      side: const BorderSide(color: Color(0xFFBFDBFE)),
                      backgroundColor: const Color(0xFFF0FDF4),
                      foregroundColor: const Color(0xFF166534),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // 7. Security Footer
                  Column(
                    children: [
                      Text(
                        s.facultyName,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textMuted,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.lock, size: 13, color: AppColors.warningAmber),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              s.encryptedSession,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textMuted,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Center(child: Text('v1.0.14', style: TextStyle(fontSize: 11, color: AppColors.textLight))),
                  const SizedBox(height: 12),
                ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRoleSelector(AppStrings s) {
    final roles = [
      {'key': 'Student', 'label': s.student, 'icon': Icons.school_rounded},
      {'key': 'Advisor', 'label': s.advisor, 'icon': Icons.supervisor_account_rounded},
      {'key': 'Admin', 'label': s.admin, 'icon': Icons.admin_panel_settings_rounded},
    ];

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF2F6),
        borderRadius: BorderRadius.circular(AppDimensions.radiusButton),
      ),
      child: Row(
        children: roles.map((r) {
          final isSelected = _selectedRole == r['key'];
          return Expanded(
            child: GestureDetector(
              onTap: () {
                setState(() {
                  _selectedRole = r['key']! as String;
                });
                StaffGoogleLogin.remember(_selectedRole);
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: isSelected ? Colors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: isSelected
                      ? [
                          const BoxShadow(
                            color: Color(0x0F000000),
                            blurRadius: 6,
                            offset: Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(r['icon']! as IconData, size: 20,
                        color: isSelected ? AppColors.primaryRoyalBlue : AppColors.textMuted),
                    const SizedBox(height: 4),
                    Text(
                      r['label']! as String,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                        color: isSelected ? AppColors.textMain : AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  void _showForgotPasswordModal(BuildContext context, AppStrings s) {
    final emailController = TextEditingController(text: _emailController.text);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(AppDimensions.radiusModal)),
          ),
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.lock_reset_rounded, color: AppColors.primaryRoyalBlue, size: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      s.isArabic ? 'استعادة كلمة المرور الجامعية' : 'Reset University Password',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textMain),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                s.isArabic
                    ? 'أدخل بريدك الجامعي أو الرقم القومي وسنرسل لك رابط إعادة تعيين كلمة المرور فوراً.'
                    : 'Enter your university email or student ID to receive an instant password reset link.',
                style: const TextStyle(fontSize: 12.5, color: AppColors.textMuted, height: 1.4),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  labelText: s.isArabic ? 'البريد الأكاديمي (Academic Email)' : 'University Email',
                  hintText: 'student@academix.app',
                  prefixIcon: const Icon(Icons.email_outlined, size: 20),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                height: 46,
                child: ElevatedButton(
                  onPressed: () async {
                    final target = emailController.text.trim();
                    if (target.isNotEmpty) {
                      await AuthService().resetPassword(target);
                    }
                    if (!context.mounted) return;
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          s.isArabic
                              ? 'تم إرسال رابط استعادة كلمة المرور إلى $target بنجاح!'
                              : 'Password reset link sent to $target successfully!',
                        ),
                        backgroundColor: AppColors.accentTeal,
                        duration: const Duration(seconds: 4),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryRoyalBlue,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  child: Text(
                    s.isArabic ? 'إرسال رابط الاستعادة' : 'Send Reset Link',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  void _showSupabaseConfigModal(BuildContext context, bool isArabic) {
    final urlController = TextEditingController(
      text: SupabaseConfig.isConfigured ? SupabaseConfig.supabaseUrl : '',
    );
    final keyController = TextEditingController(
      text: SupabaseConfig.isConfigured ? SupabaseConfig.supabaseAnonKey : '',
    );

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(AppDimensions.radiusModal)),
          ),
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.settings_input_component_rounded, color: AppColors.primaryRoyalBlue, size: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      isArabic ? 'إعدادات ربط سيرفر Supabase' : 'Supabase Server Configuration',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textMain),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                isArabic
                    ? 'يمكنك وضع مفاتيح مشروعك هنا أو داخل ملف (lib/core/config/supabase_config.dart) للاتصال المباشر بقاعدة البيانات وتوثيق تسجيل الدخول.'
                    : 'Enter your Supabase project URL and anon public key here or in lib/core/config/supabase_config.dart.',
                style: const TextStyle(fontSize: 12, color: AppColors.textMuted, height: 1.4),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: urlController,
                decoration: InputDecoration(
                  labelText: isArabic ? 'رابط المشروع (Project URL)' : 'Project URL',
                  hintText: 'https://xyzcompany.supabase.co',
                  prefixIcon: const Icon(Icons.link, size: 18),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: keyController,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: isArabic ? 'المفتاح العام (Anon Public Key)' : 'Anon Public Key',
                  hintText: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...',
                  prefixIcon: const Icon(Icons.key, size: 18),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                height: 46,
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.save_rounded, size: 18, color: Colors.white),
                  label: Text(
                    isArabic ? 'حفظ وتفعيل الاتصال' : 'Save & Connect Supabase',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryRoyalBlue,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  onPressed: () async {
                    final url = urlController.text.trim();
                    final key = keyController.text.trim();
                    if (url.isNotEmpty && key.isNotEmpty) {
                      await SupabaseConfig.init(customUrl: url, customKey: key);
                      if (mounted) setState(() {});
                    }
                    if (!ctx.mounted) return;
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          isArabic
                              ? (SupabaseConfig.isConfigured
                                  ? 'تم تفعيل الاتصال بمشروع Supabase بنجاح! 🟢'
                                  : 'تم حفظ الإعدادات، يعمل الآن في الوضع التجريبي')
                              : (SupabaseConfig.isConfigured
                                  ? 'Supabase connected successfully! 🟢'
                                  : 'Saved in offline demo mode'),
                        ),
                        backgroundColor: AppColors.accentTeal,
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}

