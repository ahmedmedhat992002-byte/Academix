// =============================================================================
// Graduation Project 2026: Academic Performance Analysis and Recommendation System (APARS)
// Material Design 3 (Flutter-Friendly Components)
// Target Dimensions: 393 x 852 px (iOS / Android Flagship)
// =============================================================================

import 'package:flutter/material.dart';

void main() {
  runApp(const AparAcademicApp());
}

// -----------------------------------------------------------------------------
// DESIGN TOKENS & MATERIAL 3 THEME
// -----------------------------------------------------------------------------
class AparTheme {
  static const Color primaryRoyalBlue = Color(0xFF1E3A8A);
  static const Color primaryBlueLight = Color(0xFF2563EB);
  static const Color accentTeal = Color(0xFF0D9488);
  static const Color accentTealBg = Color(0xFFCCFBF1);
  static const Color warningAmber = Color(0xFFF59E0B);
  static const Color warningLight = Color(0xFFFEF3C7);
  static const Color destructiveRed = Color(0xFFEF4444);
  static const Color scaffoldSlate = Color(0xFFF8FAFC);
  static const Color surfaceWhite = Color(0xFFFFFFFF);
  static const Color borderSubtle = Color(0xFFE2E8F0);
  static const Color textMain = Color(0xFF0F172A);
  static const Color textMuted = Color(0xFF64748B);

  static const double cardRadius = 16.0;

  static ThemeData lightTheme = ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: scaffoldSlate,
    colorScheme: const ColorScheme(
      brightness: Brightness.light,
      primary: primaryRoyalBlue,
      onPrimary: Colors.white,
      secondary: accentTeal,
      onSecondary: Colors.white,
      error: destructiveRed,
      onError: Colors.white,
      surface: surfaceWhite,
      onSurface: textMain,
    ),
    cardTheme: CardThemeData(
      color: surfaceWhite,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(cardRadius),
        side: const BorderSide(color: borderSubtle, width: 1),
      ),
    ),
  );
}

class AparAcademicApp extends StatelessWidget {
  const AparAcademicApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Academic Performance Analysis & Recommendation System',
      debugShowCheckedModeBanner: false,
      theme: AparTheme.lightTheme,
      home: const MainNavigationShell(),
    );
  }
}

// -----------------------------------------------------------------------------
// MAIN NAVIGATION SHELL (5 SCREENS)
// -----------------------------------------------------------------------------
class MainNavigationShell extends StatefulWidget {
  const MainNavigationShell({super.key});

  @override
  State<MainNavigationShell> createState() => _MainNavigationShellState();
}

class _MainNavigationShellState extends State<MainNavigationShell> {
  int _currentIndex = 1; // Default to Home Dashboard

  final List<Widget> _screens = const [
    SignInScreen(),
    AcademicAnalyticsDashboardScreen(),
    AcademicRecommendationsHubScreen(),
    AboutUsProjectScreen(),
    ProfileAndSignOutScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _screens[_currentIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.login), label: 'Sign In'),
          NavigationDestination(
            icon: Icon(Icons.analytics_outlined),
            selectedIcon: Icon(Icons.analytics),
            label: 'Analytics',
          ),
          NavigationDestination(
            icon: Icon(Icons.lightbulb_outline),
            selectedIcon: Icon(Icons.lightbulb),
            label: 'Hub',
          ),
          NavigationDestination(
            icon: Icon(Icons.info_outline),
            selectedIcon: Icon(Icons.info),
            label: 'About',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// SCREEN 1: SIGN IN SCREEN
// -----------------------------------------------------------------------------
class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  String selectedRole = 'Student';
  bool obscurePassword = true;
  bool rememberMe = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 12),
              // University Logo Placeholder / Crest
              Center(
                child: Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AparTheme.borderSubtle),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x1A1E3A8A),
                        blurRadius: 16,
                        offset: Offset(0, 6),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.school,
                    color: AparTheme.primaryRoyalBlue,
                    size: 44,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Welcome Back',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: AparTheme.textMain,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Academic Performance Analysis and Recommendation System',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: AparTheme.textMuted),
              ),
              const SizedBox(height: 24),

              // Role Selector Segmented Control
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'Student', label: Text('Student')),
                  ButtonSegment(value: 'Advisor', label: Text('Advisor')),
                  ButtonSegment(value: 'Admin', label: Text('Admin')),
                ],
                selected: {selectedRole},
                onSelectionChanged: (newSelection) {
                  setState(() {
                    selectedRole = newSelection.first;
                  });
                },
              ),
              const SizedBox(height: 24),

              // University Email Input
              TextField(
                decoration: InputDecoration(
                  labelText: 'University Email',
                  hintText: 'student@academix.app',
                  prefixIcon: const Icon(Icons.email_outlined),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Password Field with Visibility Toggle
              TextField(
                obscureText: obscurePassword,
                decoration: InputDecoration(
                  labelText: 'Password',
                  prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(
                    icon: Icon(
                      obscurePassword ? Icons.visibility_off : Icons.visibility,
                    ),
                    onPressed: () {
                      setState(() {
                        obscurePassword = !obscurePassword;
                      });
                    },
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 8),

              // Forgot Password Link
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () {},
                  child: const Text('Forgot Password?'),
                ),
              ),

              // Primary Sign In Button
              ElevatedButton.icon(
                onPressed: () {},
                icon: const Icon(Icons.arrow_forward),
                label: const Text('Sign In'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AparTheme.primaryRoyalBlue,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // SSO Option
              const Row(
                children: [
                  Expanded(child: Divider()),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      'OR SIGN IN WITH',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: AparTheme.textMuted,
                      ),
                    ),
                  ),
                  Expanded(child: Divider()),
                ],
              ),
              const SizedBox(height: 16),

              OutlinedButton.icon(
                onPressed: () {},
                icon: const Icon(
                  Icons.shield_outlined,
                  color: AparTheme.primaryRoyalBlue,
                ),
                label: const Text(
                  'Institutional SSO Portal',
                  style: TextStyle(
                    color: AparTheme.primaryRoyalBlue,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// SCREEN 2: HOME SCREEN (ACADEMIC ANALYTICS DASHBOARD)
// -----------------------------------------------------------------------------
class AcademicAnalyticsDashboardScreen extends StatelessWidget {
  const AcademicAnalyticsDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: AparTheme.primaryRoyalBlue,
              child: Icon(Icons.person, color: Colors.white, size: 20),
            ),
            SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Sarah Rahmani',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                ),
                Text(
                  'Computer Science • Senior Year',
                  style: TextStyle(fontSize: 11, color: AparTheme.textMuted),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Badge(
              label: Text('2'),
              child: Icon(Icons.notifications_outlined),
            ),
            onPressed: () {},
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // KPI Summary Grid
            Row(
              children: [
                Expanded(
                  child: _buildMetricCard(
                    title: 'Current GPA',
                    val: '3.45',
                    sub: '/ 4.0 (+0.12)',
                    progress: 0.86,
                    color: AparTheme.primaryRoyalBlue,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildMetricCard(
                    title: 'Completed Credits',
                    val: '96',
                    sub: '/ 130 Credits',
                    progress: 0.72,
                    color: AparTheme.accentTeal,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Attendance Rate Card
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Padding(
                padding: EdgeInsets.all(16.0),
                child: Row(
                  children: [
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox(
                          width: 50,
                          height: 50,
                          child: CircularProgressIndicator(
                            value: 0.92,
                            strokeWidth: 5,
                            color: AparTheme.accentTeal,
                            backgroundColor: Color(0xFFF1F5F9),
                          ),
                        ),
                        Text(
                          '92%',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Attendance Rate',
                            style: TextStyle(
                              fontSize: 12,
                              color: AparTheme.textMuted,
                            ),
                          ),
                          Text(
                            'Excellent Standing (138/150 Lectures)',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // GPA Progression Line Chart Card
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Padding(
                padding: EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'GPA Semester Progression',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      'Trajectory: 3.10 -> 3.22 -> 3.28 -> 3.35 -> 3.45',
                      style: TextStyle(
                        fontSize: 11,
                        color: AparTheme.textMuted,
                      ),
                    ),
                    SizedBox(height: 12),
                    SizedBox(
                      height: 100,
                      child: Center(
                        child: Text(
                          '[Smooth Line Chart Rendered via FlChart / Canvas]',
                          style: TextStyle(
                            color: AparTheme.accentTeal,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // AI Insight Banner
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AparTheme.primaryRoyalBlue,
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.auto_awesome,
                        color: Color(0xFF5EEAD4),
                        size: 18,
                      ),
                      SizedBox(width: 6),
                      Text(
                        'AI CURRICULAR INSIGHT',
                        style: TextStyle(
                          color: Color(0xFF93C5FD),
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Boosting your Applied Math score by +4% this term raises your graduation honor standing to Magna Cum Laude.',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricCard({
    required String title,
    required String val,
    required String sub,
    required double progress,
    required Color color,
  }) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 11, color: AparTheme.textMuted),
            ),
            const SizedBox(height: 6),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  val,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(width: 4),
                Text(
                  sub,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AparTheme.textMuted,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: progress,
              color: color,
              backgroundColor: const Color(0xFFF1F5F9),
            ),
          ],
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// SCREEN 3: PRODUCT SCREEN (RECOMMENDATIONS HUB)
// -----------------------------------------------------------------------------
class AcademicRecommendationsHubScreen extends StatelessWidget {
  const AcademicRecommendationsHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Recommendations Hub',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            // Filter Tabs
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  FilterChip(
                    label: const Text('Elective Courses (4)'),
                    selected: true,
                    onSelected: (_) {},
                  ),
                  const SizedBox(width: 8),
                  FilterChip(
                    label: const Text('Career Tracks'),
                    selected: false,
                    onSelected: (_) {},
                  ),
                  const SizedBox(width: 8),
                  FilterChip(
                    label: const Text('Study Resources'),
                    selected: false,
                    onSelected: (_) {},
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Recommendation Card 1
            _buildRecCard(
              match: '94% Match',
              courseCode: 'CS-482 • 3 Credits',
              title: 'Advanced Machine Learning & Neural Networks',
              difficulty: 'Intermediate',
              impact: '+0.08 GPA Boost',
              careerSynergy: 'AI/ML Engineer Roadmap',
            ),
            const SizedBox(height: 12),

            // Recommendation Card 2
            _buildRecCard(
              match: '91% Match',
              courseCode: 'CS-465 • 3 Credits',
              title: 'Cloud Distributed Systems & Microservices',
              difficulty: 'Advanced',
              impact: '+0.06 GPA Boost',
              careerSynergy: 'Cloud DevOps Roadmap',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecCard({
    required String match,
    required String courseCode,
    required String title,
    required String difficulty,
    required String impact,
    required String careerSynergy,
  }) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AparTheme.accentTealBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    match,
                    style: const TextStyle(
                      color: AparTheme.accentTeal,
                      fontWeight: FontWeight.bold,
                      fontSize: 11,
                    ),
                  ),
                ),
                Chip(
                  label: Text(difficulty, style: const TextStyle(fontSize: 10)),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              courseCode,
              style: const TextStyle(
                fontSize: 11,
                color: AparTheme.primaryBlueLight,
              ),
            ),
            Text(
              title,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Predicted Impact: $impact',
                  style: const TextStyle(
                    color: AparTheme.accentTeal,
                    fontWeight: FontWeight.bold,
                    fontSize: 11,
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: () {},
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text('Add to Plan'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AparTheme.primaryRoyalBlue,
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// SCREEN 4: ABOUT US SCREEN
// -----------------------------------------------------------------------------
class AboutUsProjectScreen extends StatelessWidget {
  const AboutUsProjectScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('About Graduation Project')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: const [
          Card(
            child: Padding(
              padding: EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Mission & Recommendation Engine',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Coupling collaborative filtering algorithms with gradient-boosted regression to predict performance risks and suggest optimal curricular pathways.',
                    style: TextStyle(fontSize: 12, color: AparTheme.textMuted),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: 12),
          ListTile(
            leading: CircleAvatar(child: Text('EV')),
            title: Text('Prof. Dr. Elias Vance'),
            subtitle: Text('Academic Project Supervisor & Dept Chair'),
          ),
          Divider(),
          ListTile(
            leading: CircleAvatar(child: Text('OT')),
            title: Text('Omar Tarek'),
            subtitle: Text('Flutter & Mobile Architecture'),
          ),
          ListTile(
            leading: CircleAvatar(child: Text('LM')),
            title: Text('Laila Mahmoud'),
            subtitle: Text('AI & Data Intelligence'),
          ),
          ListTile(
            leading: CircleAvatar(child: Text('AH')),
            title: Text('Ahmed Hassan'),
            subtitle: Text('Network & Cloud Security'),
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// SCREEN 5: SIGN OUT SCREEN (PROFILE & MODAL BOTTOM SHEET)
// -----------------------------------------------------------------------------
class ProfileAndSignOutScreen extends StatelessWidget {
  const ProfileAndSignOutScreen({super.key});

  void _showSignOutConfirmation(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            const Icon(
              Icons.warning_amber_rounded,
              color: AparTheme.warningAmber,
              size: 48,
            ),
            const SizedBox(height: 12),
            const Text(
              'Are you sure you want to sign out?',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            const Text(
              'Your offline session and recommendations are safely synchronized.',
              style: TextStyle(color: AparTheme.textMuted, fontSize: 12),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AparTheme.destructiveRed,
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('Sign Out'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Student Profile & Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Student ID Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AparTheme.primaryRoyalBlue,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'MODERN TECH UNIVERSITY',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 11,
                    letterSpacing: 1,
                  ),
                ),
                SizedBox(height: 12),
                Text(
                  'Sarah Rahmani',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'ID: CS-2022-8842',
                  style: TextStyle(
                    color: Color(0xFF5EEAD4),
                    fontFamily: 'monospace',
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'B.Sc. Artificial Intelligence • Senior Year',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          ListTile(
            leading: const Icon(Icons.notifications_outlined),
            title: const Text('Notification Preferences'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {},
          ),
          ListTile(
            leading: const Icon(Icons.fingerprint),
            title: const Text('Biometric Authentication'),
            trailing: Switch(value: true, onChanged: (_) {}),
          ),
          ListTile(
            leading: const Icon(Icons.picture_as_pdf_outlined),
            title: const Text('Export Official Transcript PDF'),
            trailing: const Icon(Icons.download),
            onTap: () {},
          ),
          const SizedBox(height: 24),

          // Sign Out Trigger Button
          OutlinedButton.icon(
            onPressed: () => _showSignOutConfirmation(context),
            icon: const Icon(Icons.logout, color: AparTheme.destructiveRed),
            label: const Text(
              'Sign Out',
              style: TextStyle(
                color: AparTheme.destructiveRed,
                fontWeight: FontWeight.bold,
              ),
            ),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: AparTheme.destructiveRed),
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
        ],
      ),
    );
  }
}
