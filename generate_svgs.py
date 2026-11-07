import os
import base64

os.makedirs('svg_screens', exist_ok=True)

# Read assets as base64
with open('assets/university_logo.jpg', 'rb') as f:
    logo_b64 = "data:image/jpeg;base64," + base64.b64encode(f.read()).decode('utf-8')
with open('assets/student_avatar.jpg', 'rb') as f:
    student_b64 = "data:image/jpeg;base64," + base64.b64encode(f.read()).decode('utf-8')
with open('assets/supervisor_avatar.jpg', 'rb') as f:
    supervisor_b64 = "data:image/jpeg;base64," + base64.b64encode(f.read()).decode('utf-8')

# Common Header & Styles for SVGs
common_defs = """
  <defs>
    <style>
      @import url('https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&amp;family=Plus+Jakarta+Sans:wght@600;700;800&amp;family=JetBrains+Mono:wght@500;700&amp;display=swap');
      .font-heading { font-family: 'Plus Jakarta Sans', -apple-system, sans-serif; }
      .font-body { font-family: 'Inter', -apple-system, sans-serif; }
      .font-mono { font-family: 'JetBrains Mono', monospace; }
    </style>
    
    <linearGradient id="primaryGrad" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" stop-color="#1E3A8A" />
      <stop offset="100%" stop-color="#172554" />
    </linearGradient>

    <linearGradient id="tealGrad" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" stop-color="#0D9488" />
      <stop offset="100%" stop-color="#0F766E" />
    </linearGradient>

    <linearGradient id="chartGrad" x1="0%" y1="0%" x2="0%" y2="100%">
      <stop offset="0%" stop-color="#0D9488" stop-opacity="0.35" />
      <stop offset="100%" stop-color="#0D9488" stop-opacity="0.0" />
    </linearGradient>

    <filter id="cardShadow" x="-10%" y="-5%" width="120%" height="115%" filterUnits="userSpaceOnUse">
      <feDropShadow dx="0" dy="4" stdDeviation="6" flood-color="#0F172A" flood-opacity="0.06" />
    </filter>

    <filter id="modalShadow" x="-20%" y="-15%" width="140%" height="135%" filterUnits="userSpaceOnUse">
      <feDropShadow dx="0" dy="-8" stdDeviation="16" flood-color="#000000" flood-opacity="0.35" />
    </filter>

    <clipPath id="phoneClip">
      <rect x="0" y="0" width="393" height="852" rx="44" />
    </clipPath>

    <clipPath id="logoClip">
      <rect x="156" y="80" width="80" height="80" rx="18" />
    </clipPath>

    <clipPath id="avatarClip">
      <circle cx="44" cy="74" r="22" />
    </clipPath>

    <clipPath id="bigAvatarClip">
      <circle cx="196" cy="115" r="36" />
    </clipPath>

    <clipPath id="supervisorClip">
      <circle cx="56" cy="460" r="26" />
    </clipPath>
  </defs>
"""

def status_bar():
    return """
    <!-- Status Bar -->
    <g id="StatusBar">
      <text x="36" y="32" class="font-heading" font-size="14" font-weight="700" fill="#0F172A">9:41</text>
      <!-- Dynamic Island -->
      <rect x="148" y="12" width="96" height="24" rx="12" fill="#000000" />
      <!-- Icons: Signal, WiFi, Battery -->
      <g transform="translate(325, 20)" fill="#0F172A">
        <rect x="0" y="8" width="3" height="4" rx="0.5" />
        <rect x="4" y="6" width="3" height="6" rx="0.5" />
        <rect x="8" y="4" width="3" height="8" rx="0.5" />
        <rect x="12" y="1" width="3" height="11" rx="0.5" />
        <path d="M22 2 a 8 8 0 0 1 8 0 M24 5 a 5 5 0 0 1 4 0 M26 8 a 1.5 1.5 0 0 1 0 2" fill="none" stroke="#0F172A" stroke-width="1.8" stroke-linecap="round" />
        <rect x="36" y="2" width="20" height="10" rx="3" fill="none" stroke="#0F172A" stroke-width="1.5" />
        <rect x="38" y="4" width="13" height="6" rx="1.5" fill="#0F172A" />
        <rect x="57" y="5" width="1.5" height="4" rx="0.5" fill="#0F172A" />
      </g>
    </g>
    """

def home_indicator():
    return """
    <!-- Home Bar Indicator -->
    <rect x="129" y="836" width="134" height="4.5" rx="2.5" fill="#0F172A" opacity="0.8" />
    """

def bottom_nav(active_index=0):
    icons = [
        ("Analytics", "M12 3v18M3 12h18M5 19l4-4 4 4 6-6"),
        ("Hub", "M12 2a7 7 0 0 0-4 12.7V17a2 2 0 0 0 2 2h4a2 2 0 0 0 2-2v-2.3A7 7 0 0 0 12 2z"),
        ("About", "M12 2a10 10 0 1 0 10 10A10 10 0 0 0 12 2zm1 15h-2v-6h2zm0-8h-2V7h2z"),
        ("Profile", "M12 12a5 5 0 1 0-5-5 5 5 0 0 0 5 5zm0 2c-4 0-8 2-8 6v1h16v-1c0-4-4-6-8-6z")
    ]
    items_xml = ""
    xs = [49, 147, 245, 343]
    for idx, (label, path_d) in enumerate(icons):
        x = xs[idx]
        is_active = (idx == active_index)
        color = "#1E3A8A" if is_active else "#64748B"
        weight = "700" if is_active else "500"
        bg_pill = f'<rect x="{x-28}" y="776" width="56" height="30" rx="15" fill="#DBEAFE" />' if is_active else ""
        items_xml += f"""
        <g id="NavItem_{label}">
          {bg_pill}
          <path d="{path_d}" transform="translate({x-10}, 780) scale(0.85)" fill="{color}" />
          <text x="{x}" y="818" text-anchor="middle" class="font-heading" font-size="10.5" font-weight="{weight}" fill="{color}">{label}</text>
        </g>
        """
    return f"""
    <!-- M3 Bottom Navigation Bar -->
    <g id="BottomNavBar">
      <rect x="0" y="770" width="393" height="66" fill="#FFFFFF" fill-opacity="0.95" />
      <line x1="0" y1="770" x2="393" y2="770" stroke="#E2E8F0" stroke-width="1" />
      {items_xml}
    </g>
    """

# ==============================================================================
# SCREEN 1: SIGN IN
# ==============================================================================
svg_signin = f"""<svg xmlns="http://www.w3.org/2000/svg" width="393" height="852" viewBox="0 0 393 852" fill="none">
  {common_defs}
  <rect width="393" height="852" rx="44" fill="#F8FAFC" />
  <rect x="1" y="1" width="391" height="850" rx="43" stroke="#CBD5E1" stroke-width="2" />
  
  <g clip-path="url(#phoneClip)">
    {status_bar()}

    <!-- University Logo Box -->
    <rect x="156" y="78" width="80" height="80" rx="20" fill="#FFFFFF" filter="url(#cardShadow)" />
    <image href="{logo_b64}" x="160" y="82" width="72" height="72" preserveAspectRatio="xMidYMid slice" clip-path="url(#logoClip)" />

    <!-- Badge Pill -->
    <rect x="152" y="174" width="88" height="22" rx="11" fill="#DBEAFE" />
    <text x="196" y="189" text-anchor="middle" class="font-mono" font-size="11" font-weight="700" fill="#1E3A8A">APARS v2.4</text>

    <!-- Header Titles -->
    <text x="196" y="226" text-anchor="middle" class="font-heading" font-size="24" font-weight="800" fill="#0F172A">Welcome Back</text>
    <text x="196" y="246" text-anchor="middle" class="font-body" font-size="12" font-weight="400" fill="#64748B">Academic Performance Analysis &amp; Recommendation</text>

    <!-- Role Segmented Control -->
    <rect x="24" y="270" width="345" height="42" rx="12" fill="#E2E8F0" />
    <rect x="27" y="273" width="112" height="36" rx="10" fill="#FFFFFF" filter="url(#cardShadow)" />
    <text x="83" y="296" text-anchor="middle" class="font-heading" font-size="12.5" font-weight="700" fill="#1E3A8A">Student</text>
    <text x="196" y="296" text-anchor="middle" class="font-heading" font-size="12.5" font-weight="600" fill="#64748B">Advisor</text>
    <text x="310" y="296" text-anchor="middle" class="font-heading" font-size="12.5" font-weight="600" fill="#64748B">Admin</text>

    <!-- Email Field -->
    <text x="24" y="342" class="font-body" font-size="12" font-weight="600" fill="#334155">University Email</text>
    <rect x="24" y="352" width="345" height="48" rx="12" fill="#FFFFFF" stroke="#E2E8F0" stroke-width="1.5" filter="url(#cardShadow)" />
    <!-- Mail Icon -->
    <path d="M42 368h16a2 2 0 0 1 2 2v10a2 2 0 0 1-2 2H42a2 2 0 0 1-2-2v-10a2 2 0 0 1 2-2zm0 2l8 6 8-6" fill="none" stroke="#64748B" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round" />
    <text x="70" y="382" class="font-body" font-size="13.5" fill="#0F172A">hossam@gmail.com</text>
    <!-- Check Green -->
    <circle cx="345" cy="376" r="9" fill="#CCFBF1" />
    <path d="M341 376l3 3 5-5" fill="none" stroke="#0D9488" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" />
    <text x="24" y="415" class="font-body" font-size="10.5" fill="#64748B">Use your institutional @univ.edu address</text>

    <!-- Password Field -->
    <text x="24" y="445" class="font-body" font-size="12" font-weight="600" fill="#334155">Password</text>
    <text x="369" y="445" text-anchor="end" class="font-body" font-size="11.5" font-weight="600" fill="#2563EB">Forgot Password?</text>
    <rect x="24" y="455" width="345" height="48" rx="12" fill="#FFFFFF" stroke="#E2E8F0" stroke-width="1.5" filter="url(#cardShadow)" />
    <!-- Lock Icon -->
    <rect x="42" y="474" width="14" height="12" rx="2" fill="none" stroke="#64748B" stroke-width="1.6" />
    <path d="M45 474v-4a4 4 0 0 1 8 0v4" fill="none" stroke="#64748B" stroke-width="1.6" stroke-linecap="round" />
    <text x="70" y="486" class="font-body" font-size="18" fill="#0F172A" letter-spacing="3">••••••••••••</text>
    <!-- Eye Icon -->
    <path d="M336 479c3-4 8-6 13-6s10 2 13 6c-3 4-8 6-13 6s-10-2-13-6z" fill="none" stroke="#64748B" stroke-width="1.5" />
    <circle cx="349" cy="479" r="2.5" fill="#64748B" />

    <!-- Remember & Biometrics -->
    <rect x="24" y="520" width="18" height="18" rx="5" fill="#1E3A8A" />
    <path d="M28 529l3 3 6-6" fill="none" stroke="#FFFFFF" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" />
    <text x="50" y="534" class="font-body" font-size="12" fill="#334155">Keep me signed in</text>
    <text x="369" y="534" text-anchor="end" class="font-body" font-size="11" font-weight="600" fill="#0D9488">🔒 Biometric enabled</text>

    <!-- Sign In CTA -->
    <rect x="24" y="560" width="345" height="50" rx="14" fill="#1E3A8A" filter="url(#cardShadow)" />
    <text x="180" y="591" text-anchor="middle" class="font-heading" font-size="14.5" font-weight="700" fill="#FFFFFF">Sign In</text>
    <path d="M214 586l4 4-4 4M218 590h-12" fill="none" stroke="#FFFFFF" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" />

    <!-- Divider -->
    <line x1="24" y1="645" x2="135" y2="645" stroke="#E2E8F0" stroke-width="1" />
    <text x="196" y="649" text-anchor="middle" class="font-heading" font-size="10.5" font-weight="700" fill="#94A3B8" letter-spacing="0.5">OR SIGN IN WITH</text>
    <line x1="257" y1="645" x2="369" y2="645" stroke="#E2E8F0" stroke-width="1" />

    <!-- Institutional SSO Button -->
    <rect x="24" y="668" width="345" height="54" rx="16" fill="#FFFFFF" stroke="#E2E8F0" stroke-width="1.5" filter="url(#cardShadow)" />
    <circle cx="52" cy="695" r="16" fill="#EFF6FF" />
    <!-- Shield Icon -->
    <path d="M46 690l6-3 6 3v5c0 4-3 7-6 8-3-1-6-4-6-8v-5z" fill="#1E3A8A" />
    <text x="78" y="691" class="font-heading" font-size="12.5" font-weight="700" fill="#0F172A">Institutional SSO Portal</text>
    <text x="78" y="705" class="font-body" font-size="10" fill="#64748B">Federated Campus Identity (SAML / OAuth2)</text>
    <path d="M348 691l4 4-4 4" fill="none" stroke="#94A3B8" stroke-width="2" stroke-linecap="round" />

    <!-- Footer Tag -->
    <text x="196" y="775" text-anchor="middle" class="font-body" font-size="10.5" fill="#64748B">Faculty of Computer Science &amp; Artificial Intelligence</text>
    <rect x="100" y="788" width="193" height="22" rx="11" fill="#CCFBF1" />
    <text x="196" y="803" text-anchor="middle" class="font-heading" font-size="10" font-weight="600" fill="#0D9488">🔒 AES-256 Encrypted Academic Session</text>

    {home_indicator()}
  </g>
</svg>
"""

with open('svg_screens/01_signin_screen.svg', 'w', encoding='utf-8') as f:
    f.write(svg_signin)

# ==============================================================================
# SCREEN 2: HOME SCREEN (ANALYTICS DASHBOARD)
# ==============================================================================
svg_home = f"""<svg xmlns="http://www.w3.org/2000/svg" width="393" height="852" viewBox="0 0 393 852" fill="none">
  {common_defs}
  <rect width="393" height="852" rx="44" fill="#F8FAFC" />
  <rect x="1" y="1" width="391" height="850" rx="43" stroke="#CBD5E1" stroke-width="2" />
  
  <g clip-path="url(#phoneClip)">
    {status_bar()}

    <!-- Top App Bar -->
    <g id="TopAppBar">
      <!-- Avatar Ring & Image -->
      <circle cx="44" cy="74" r="23" fill="none" stroke="#1E3A8A" stroke-width="2.5" />
      <image href="{student_b64}" x="22" y="52" width="44" height="44" clip-path="url(#avatarClip)" />
      <circle cx="62" cy="88" r="5" fill="#10B981" stroke="#FFFFFF" stroke-width="1.5" />

      <text x="76" y="66" class="font-body" font-size="11" font-weight="500" fill="#64748B">Welcome back 👋</text>
      <text x="76" y="83" class="font-heading" font-size="16" font-weight="800" fill="#0F172A">Hossam Eldien</text>
      <text x="76" y="97" class="font-body" font-size="10.5" font-weight="600" fill="#1E3A8A">B.Sc. BIS • Senior</text>

      <!-- Notification Bell -->
      <circle cx="347" cy="74" r="19" fill="#FFFFFF" stroke="#E2E8F0" stroke-width="1" filter="url(#cardShadow)" />
      <path d="M347 66a4 4 0 0 0-4 4v3l-2 2v1h12v-1l-2-2v-3a4 4 0 0 0-4-4zm-1.5 11h3a1.5 1.5 0 0 1-3 0z" fill="#334155" />
      <circle cx="357" cy="64" r="7.5" fill="#EF4444" stroke="#FFFFFF" stroke-width="1.5" />
      <text x="357" y="68" text-anchor="middle" class="font-heading" font-size="9" font-weight="800" fill="#FFFFFF">2</text>
    </g>

    <!-- Main Section Title -->
    <text x="24" y="128" class="font-heading" font-size="14" font-weight="700" fill="#0F172A">Academic Key Metrics</text>
    <rect x="275" y="115" width="94" height="20" rx="10" fill="#DBEAFE" />
    <text x="322" y="129" text-anchor="middle" class="font-heading" font-size="10.5" font-weight="700" fill="#1E3A8A">Spring 2026 Term</text>

    <!-- KPI Grid -->
    <!-- Card 1: GPA -->
    <rect x="24" y="142" width="166" height="106" rx="16" fill="#FFFFFF" stroke="#E2E8F0" stroke-width="1" filter="url(#cardShadow)" />
    <text x="36" y="162" class="font-body" font-size="11" font-weight="600" fill="#64748B">Cumulative GPA</text>
    <rect x="135" y="150" width="46" height="18" rx="9" fill="#CCFBF1" />
    <text x="158" y="163" text-anchor="middle" class="font-heading" font-size="9.5" font-weight="700" fill="#0D9488">+0.12</text>
    <text x="36" y="196" class="font-heading" font-size="28" font-weight="800" fill="#0F172A">3.45</text>
    <text x="96" y="196" class="font-body" font-size="13" font-weight="600" fill="#94A3B8">/ 4.0</text>
    <rect x="36" y="206" width="142" height="6" rx="3" fill="#F1F5F9" />
    <rect x="36" y="206" width="122" height="6" rx="3" fill="#1E3A8A" />
    <rect x="36" y="222" width="96" height="16" rx="4" fill="#CCFBF1" />
    <text x="84" y="234" text-anchor="middle" class="font-heading" font-size="9.5" font-weight="700" fill="#0D9488">Dean's Honor List</text>

    <!-- Card 2: Credits -->
    <rect x="202" y="142" width="167" height="106" rx="16" fill="#FFFFFF" stroke="#E2E8F0" stroke-width="1" filter="url(#cardShadow)" />
    <text x="214" y="162" class="font-body" font-size="11" font-weight="600" fill="#64748B">Completed Credits</text>
    <rect x="323" y="150" width="38" height="18" rx="9" fill="#DBEAFE" />
    <text x="342" y="163" text-anchor="middle" class="font-heading" font-size="9.5" font-weight="700" fill="#1E3A8A">72.7%</text>
    <text x="214" y="196" class="font-heading" font-size="28" font-weight="800" fill="#0F172A">96</text>
    <text x="252" y="196" class="font-body" font-size="13" font-weight="600" fill="#94A3B8">/ 132</text>
    <rect x="214" y="206" width="143" height="6" rx="3" fill="#F1F5F9" />
    <rect x="214" y="206" width="104" height="6" rx="3" fill="#0D9488" />
    <text x="214" y="233" class="font-body" font-size="10.5" font-weight="500" fill="#64748B">36 credits to graduate</text>

    <!-- Card 3: Attendance Rate -->
    <rect x="24" y="258" width="345" height="74" rx="16" fill="#FFFFFF" stroke="#E2E8F0" stroke-width="1" filter="url(#cardShadow)" />
    <!-- Circular Ring SVG -->
    <g transform="translate(36, 267)">
      <circle cx="28" cy="28" r="23" fill="none" stroke="#E2E8F0" stroke-width="4.5" />
      <circle cx="28" cy="28" r="23" fill="none" stroke="#0D9488" stroke-width="4.5" stroke-dasharray="132 144" stroke-linecap="round" transform="rotate(-90 28 28)" />
      <text x="28" y="32" text-anchor="middle" class="font-heading" font-size="11" font-weight="800" fill="#0F172A">92%</text>
    </g>
    <text x="105" y="280" class="font-body" font-size="11" font-weight="600" fill="#64748B">Attendance Rate</text>
    <text x="105" y="298" class="font-heading" font-size="13.5" font-weight="700" fill="#0D9488">Excellent Standing (Good Standing)</text>
    <text x="105" y="315" class="font-body" font-size="10.5" fill="#64748B">Attended 138 of 150 lectures this semester</text>

    <!-- Line Chart Card: GPA Progression -->
    <rect x="24" y="342" width="345" height="172" rx="16" fill="#FFFFFF" stroke="#E2E8F0" stroke-width="1" filter="url(#cardShadow)" />
    <text x="38" y="364" class="font-heading" font-size="13" font-weight="700" fill="#0F172A">Semester-by-Semester GPA Progression</text>
    <text x="38" y="379" class="font-body" font-size="10.5" fill="#64748B">Historical trajectory from Freshman to Senior</text>
    <rect x="280" y="353" width="76" height="18" rx="4" fill="#F8FAFC" stroke="#E2E8F0" />
    <circle cx="289" cy="362" r="3.5" fill="#F59E0B" />
    <text x="296" y="365" class="font-heading" font-size="9.5" font-weight="600" fill="#64748B">Target 3.50</text>

    <!-- Chart Drawing -->
    <g transform="translate(38, 395)">
      <!-- Grid Lines -->
      <line x1="0" y1="0" x2="315" y2="0" stroke="#F1F5F9" stroke-width="1" />
      <line x1="0" y1="25" x2="315" y2="25" stroke="#F1F5F9" stroke-width="1" />
      <line x1="0" y1="50" x2="315" y2="50" stroke="#F1F5F9" stroke-width="1" />
      <line x1="0" y1="75" x2="315" y2="75" stroke="#F1F5F9" stroke-width="1" />

      <!-- Target Line 3.50 -->
      <line x1="0" y1="32" x2="315" y2="32" stroke="#F59E0B" stroke-width="1.5" stroke-dasharray="4 4" />

      <!-- Smooth Line and Area Fill -->
      <path d="M 10 65 Q 40 55, 70 50 T 140 42 T 210 33 T 280 25 L 280 85 L 10 85 Z" fill="url(#chartGrad)" />
      <path d="M 10 65 Q 40 55, 70 50 T 140 42 T 210 33 T 280 25" fill="none" stroke="#0D9488" stroke-width="3" stroke-linecap="round" />

      <!-- Data Dots -->
      <circle cx="10" cy="65" r="4" fill="#1E3A8A" stroke="#FFFFFF" stroke-width="2" />
      <circle cx="70" cy="50" r="4" fill="#1E3A8A" stroke="#FFFFFF" stroke-width="2" />
      <circle cx="140" cy="42" r="4" fill="#1E3A8A" stroke="#FFFFFF" stroke-width="2" />
      <circle cx="210" cy="33" r="4" fill="#1E3A8A" stroke="#FFFFFF" stroke-width="2" />
      <circle cx="280" cy="25" r="5" fill="#0D9488" stroke="#FFFFFF" stroke-width="2" />

      <!-- Labels -->
      <text x="10" y="102" text-anchor="middle" class="font-body" font-size="9" fill="#94A3B8">F22</text>
      <text x="70" y="102" text-anchor="middle" class="font-body" font-size="9" fill="#94A3B8">S23</text>
      <text x="140" y="102" text-anchor="middle" class="font-body" font-size="9" fill="#94A3B8">F23</text>
      <text x="210" y="102" text-anchor="middle" class="font-body" font-size="9" fill="#94A3B8">S24</text>
      <text x="280" y="102" text-anchor="middle" class="font-heading" font-size="9.5" font-weight="700" fill="#0D9488">S25 (3.45)</text>
    </g>

    <!-- Subject Competency Bars Card -->
    <rect x="24" y="524" width="345" height="136" rx="16" fill="#FFFFFF" stroke="#E2E8F0" stroke-width="1" filter="url(#cardShadow)" />
    <text x="38" y="546" class="font-heading" font-size="13" font-weight="700" fill="#0F172A">Subject Competency Mastery</text>
    <rect x="288" y="535" width="70" height="18" rx="9" fill="#DBEAFE" />
    <text x="323" y="548" text-anchor="middle" class="font-heading" font-size="9.5" font-weight="700" fill="#1E3A8A">AI Evaluated</text>

    <!-- Bar 1: Programming -->
    <text x="38" y="570" class="font-body" font-size="11" font-weight="600" fill="#334155">👥 Human Resource</text>
    <text x="357" y="570" text-anchor="end" class="font-heading" font-size="11" font-weight="700" fill="#0D9488">92% (A)</text>
    <rect x="38" y="575" width="319" height="6" rx="3" fill="#F1F5F9" />
    <rect x="38" y="575" width="293" height="6" rx="3" fill="#0D9488" />

    <!-- Bar 2: Networks -->
    <text x="38" y="600" class="font-body" font-size="11" font-weight="600" fill="#334155">🌐 Networks &amp; Cloud</text>
    <text x="357" y="600" text-anchor="end" class="font-heading" font-size="11" font-weight="700" fill="#1E3A8A">85% (B+)</text>
    <rect x="38" y="605" width="319" height="6" rx="3" fill="#F1F5F9" />
    <rect x="38" y="605" width="271" height="6" rx="3" fill="#1E3A8A" />

    <!-- Bar 3: Math (Warning) -->
    <text x="38" y="630" class="font-body" font-size="11" font-weight="600" fill="#334155">⚙ Production and operation</text>
    <text x="357" y="630" text-anchor="end" class="font-heading" font-size="11" font-weight="700" fill="#F59E0B">78% (B-)</text>
    <rect x="38" y="635" width="319" height="6" rx="3" fill="#F1F5F9" />
    <rect x="38" y="635" width="248" height="6" rx="3" fill="#F59E0B" />

    <!-- AI Insight Banner -->
    <rect x="24" y="670" width="345" height="88" rx="16" fill="url(#primaryGrad)" filter="url(#cardShadow)" />
    <!-- Sparkle Icon Circle -->
    <circle cx="50" cy="700" r="16" fill="#0D9488" fill-opacity="0.3" stroke="#5EEAD4" stroke-width="1" />
    <path d="M50 694v12M44 700h12" stroke="#5EEAD4" stroke-width="2" stroke-linecap="round" />
    <text x="76" y="694" class="font-heading" font-size="10" font-weight="700" fill="#93C5FD" letter-spacing="0.5">SMART AI CURRICULAR INSIGHT</text>
    <text x="76" y="711" class="font-body" font-size="11.5" fill="#FFFFFF">Boost Opportunity: +4% in upcoming Math</text>
    <text x="76" y="726" class="font-body" font-size="11" fill="#E2E8F0">elevates your standing to Magna Cum Laude.</text>
    <rect x="76" y="734" width="118" height="18" rx="4" fill="#FFFFFF" fill-opacity="0.2" />
    <text x="135" y="746" text-anchor="middle" class="font-heading" font-size="9.5" font-weight="700" fill="#FFFFFF">Explore Study Plan →</text>

    {bottom_nav(active_index=0)}
    {home_indicator()}
  </g>
</svg>
"""

with open('svg_screens/02_home_analytics_screen.svg', 'w', encoding='utf-8') as f:
    f.write(svg_home)

# ==============================================================================
# SCREEN 3: PRODUCT SCREEN (RECOMMENDATIONS HUB)
# ==============================================================================
svg_recs = f"""<svg xmlns="http://www.w3.org/2000/svg" width="393" height="852" viewBox="0 0 393 852" fill="none">
  {common_defs}
  <rect width="393" height="852" rx="44" fill="#F8FAFC" />
  <rect x="1" y="1" width="391" height="850" rx="43" stroke="#CBD5E1" stroke-width="2" />
  
  <g clip-path="url(#phoneClip)">
    {status_bar()}

    <!-- Header -->
    <text x="24" y="70" class="font-heading" font-size="10" font-weight="800" fill="#2563EB" letter-spacing="0.8">AI CURRICULAR ENGINE</text>
    <text x="24" y="94" class="font-heading" font-size="20" font-weight="800" fill="#0F172A">Recommendations Hub</text>
    <text x="24" y="112" class="font-body" font-size="11.5" fill="#64748B">Personalized courses &amp; career roadmaps tailored to your transcript.</text>

    <!-- Search Box -->
    <rect x="24" y="126" width="345" height="42" rx="12" fill="#FFFFFF" stroke="#E2E8F0" stroke-width="1" filter="url(#cardShadow)" />
    <!-- Magnifier -->
    <circle cx="42" cy="147" r="5" fill="none" stroke="#64748B" stroke-width="1.6" />
    <path d="M46 151l3 3" stroke="#64748B" stroke-width="1.6" stroke-linecap="round" />
    <text x="56" y="152" class="font-body" font-size="12.5" fill="#94A3B8">Search electives, careers, skills...</text>
    <path d="M352 142v10M346 145h6M350 149h6" stroke="#1E3A8A" stroke-width="1.6" stroke-linecap="round" />

    <!-- Filter Tabs -->
    <rect x="24" y="180" width="134" height="32" rx="16" fill="#1E3A8A" />
    <text x="91" y="200" text-anchor="middle" class="font-heading" font-size="11.5" font-weight="700" fill="#FFFFFF">Elective Courses (4)</text>

    <rect x="166" y="180" width="108" height="32" rx="16" fill="#FFFFFF" stroke="#E2E8F0" stroke-width="1" />
    <text x="220" y="200" text-anchor="middle" class="font-heading" font-size="11.5" font-weight="600" fill="#334155">Career Tracks</text>

    <rect x="282" y="180" width="87" height="32" rx="16" fill="#FFFFFF" stroke="#E2E8F0" stroke-width="1" />
    <text x="325" y="200" text-anchor="middle" class="font-heading" font-size="11.5" font-weight="600" fill="#334155">Resources</text>

    <!-- Feature Card 1: CS-482 -->
    <rect x="24" y="226" width="345" height="162" rx="16" fill="#FFFFFF" stroke="#E2E8F0" stroke-width="1" filter="url(#cardShadow)" />
    <rect x="38" y="240" width="92" height="22" rx="11" fill="#CCFBF1" stroke="#0D9488" stroke-width="0.8" />
    <text x="84" y="255" text-anchor="middle" class="font-heading" font-size="11" font-weight="800" fill="#0D9488">✨ 94% Match</text>
    <rect x="277" y="240" width="78" height="22" rx="6" fill="#EFF6FF" />
    <text x="316" y="255" text-anchor="middle" class="font-body" font-size="10.5" font-weight="600" fill="#2563EB">Intermediate</text>

    <text x="38" y="280" class="font-mono" font-size="11" font-weight="600" fill="#2563EB">IS-402 • 3 Credits</text>
    <text x="38" y="298" class="font-heading" font-size="14.5" font-weight="700" fill="#0F172A">Human Resource Management</text>
    <text x="38" y="314" class="font-body" font-size="11" fill="#64748B">Dr. Mahmoud • 10:00 AM</text>

    <!-- Metrics Inside Card -->
    <rect x="38" y="324" width="317" height="26" rx="6" fill="#F8FAFC" />
    <text x="46" y="341" class="font-body" font-size="10" font-weight="600" fill="#0D9488">Predicted: +0.08 GPA Boost</text>
    <text x="345" y="341" text-anchor="end" class="font-body" font-size="10" font-weight="600" fill="#1E3A8A">Business Information System</text>

    <!-- Action Row -->
    <rect x="38" y="356" width="265" height="24" rx="6" fill="#1E3A8A" />
    <text x="170" y="372" text-anchor="middle" class="font-heading" font-size="11.5" font-weight="700" fill="#FFFFFF">+ Add to Semester Plan</text>
    <rect x="311" y="356" width="44" height="24" rx="6" fill="#F1F5F9" stroke="#E2E8F0" />
    <text x="333" y="372" text-anchor="middle" class="font-heading" font-size="10" font-weight="700" fill="#334155">Info</text>

    <!-- Feature Card 2: CS-465 Cloud -->
    <rect x="24" y="400" width="345" height="162" rx="16" fill="#FFFFFF" stroke="#E2E8F0" stroke-width="1" filter="url(#cardShadow)" />
    <rect x="38" y="414" width="92" height="22" rx="11" fill="#CCFBF1" stroke="#0D9488" stroke-width="0.8" />
    <text x="84" y="429" text-anchor="middle" class="font-heading" font-size="11" font-weight="800" fill="#0D9488">✨ 91% Match</text>
    <rect x="290" y="414" width="65" height="22" rx="6" fill="#F5F3FF" />
    <text x="322" y="429" text-anchor="middle" class="font-body" font-size="10.5" font-weight="600" fill="#7C3AED">Advanced</text>

    <text x="38" y="454" class="font-mono" font-size="11" font-weight="600" fill="#2563EB">IS-465 • 3 Credits</text>
    <text x="38" y="472" class="font-heading" font-size="14.5" font-weight="700" fill="#0F172A">Production and Operation management</text>
    <text x="38" y="488" class="font-body" font-size="11" fill="#64748B">Prof. Hany • 2:00 PM</text>

    <rect x="38" y="498" width="317" height="26" rx="6" fill="#F8FAFC" />
    <text x="46" y="515" class="font-body" font-size="10" font-weight="600" fill="#0D9488">Predicted: +0.06 GPA Boost</text>
    <text x="345" y="515" text-anchor="end" class="font-body" font-size="10" font-weight="600" fill="#1E3A8A">Business Information System</text>

    <rect x="38" y="530" width="265" height="24" rx="6" fill="#1E3A8A" />
    <text x="170" y="546" text-anchor="middle" class="font-heading" font-size="11.5" font-weight="700" fill="#FFFFFF">+ Add to Semester Plan</text>
    <rect x="311" y="530" width="44" height="24" rx="6" fill="#F1F5F9" stroke="#E2E8F0" />
    <text x="333" y="546" text-anchor="middle" class="font-heading" font-size="10" font-weight="700" fill="#334155">Info</text>

    <!-- Feature Card 3: Math Booster -->
    <rect x="24" y="574" width="345" height="170" rx="16" fill="#FFFFFF" stroke="#F59E0B" stroke-width="1.5" filter="url(#cardShadow)" />
    <rect x="38" y="588" width="154" height="22" rx="11" fill="#FEF3C7" stroke="#F59E0B" stroke-width="0.8" />
    <text x="115" y="603" text-anchor="middle" class="font-heading" font-size="10.5" font-weight="800" fill="#B45309">📈 GPA Booster • 88% Match</text>
    <rect x="280" y="588" width="75" height="22" rx="6" fill="#ECFDF5" />
    <text x="317" y="603" text-anchor="middle" class="font-body" font-size="10.5" font-weight="600" fill="#059669">Foundational</text>

    <text x="38" y="628" class="font-mono" font-size="11" font-weight="600" fill="#2563EB">MAT-310 • 3 Credits</text>
    <text x="38" y="646" class="font-heading" font-size="14.5" font-weight="700" fill="#0F172A">Applied Numerical Optimization &amp; Algo</text>
    <text x="38" y="662" class="font-body" font-size="11" fill="#64748B">Dr. Sarah • 1:30 PM</text>

    <rect x="38" y="672" width="317" height="26" rx="6" fill="#FEF3C7" />
    <text x="46" y="689" class="font-body" font-size="10" font-weight="700" fill="#B45309">⚠️ Solves Math Alert • Expected Grade: A / A-</text>

    <rect x="38" y="706" width="265" height="26" rx="6" fill="#0D9488" />
    <text x="170" y="723" text-anchor="middle" class="font-heading" font-size="11.5" font-weight="700" fill="#FFFFFF">✓ Strategic Enroll Recommended</text>
    <rect x="311" y="706" width="44" height="26" rx="6" fill="#F1F5F9" stroke="#E2E8F0" />
    <text x="333" y="723" text-anchor="middle" class="font-heading" font-size="10" font-weight="700" fill="#334155">Info</text>

    {bottom_nav(active_index=1)}
    {home_indicator()}
  </g>
</svg>
"""

with open('svg_screens/03_recommendations_hub_screen.svg', 'w', encoding='utf-8') as f:
    f.write(svg_recs)

# ==============================================================================
# SCREEN 4: ABOUT US (GRADUATION PROJECT TEAM)
# ==============================================================================
svg_about = f"""<svg xmlns="http://www.w3.org/2000/svg" width="393" height="852" viewBox="0 0 393 852" fill="none">
  {common_defs}
  <rect width="393" height="852" rx="44" fill="#F8FAFC" />
  <rect x="1" y="1" width="391" height="850" rx="43" stroke="#CBD5E1" stroke-width="2" />
  
  <g clip-path="url(#phoneClip)">
    {status_bar()}

    <!-- Hero Card -->
    <rect x="24" y="60" width="345" height="110" rx="16" fill="url(#primaryGrad)" filter="url(#cardShadow)" />
    <!-- Crest -->
    <rect x="38" y="74" width="46" height="46" rx="12" fill="#FFFFFF" />
    <image href="{logo_b64}" x="40" y="76" width="42" height="42" preserveAspectRatio="xMidYMid slice" />
    <rect x="96" y="72" width="170" height="18" rx="9" fill="#0D9488" fill-opacity="0.3" stroke="#5EEAD4" stroke-width="0.8" />
    <text x="181" y="84" text-anchor="middle" class="font-heading" font-size="9" font-weight="700" fill="#5EEAD4" letter-spacing="0.5">GRADUATION PROJECT 2026</text>
    <text x="96" y="105" class="font-heading" font-size="13" font-weight="800" fill="#FFFFFF">Academic Performance Analysis</text>
    <text x="96" y="121" class="font-heading" font-size="12" font-weight="700" fill="#93C5FD">&amp; Recommendation System (APARS)</text>
    <text x="96" y="136" class="font-body" font-size="10" fill="#CBD5E1">Dept. of Computer Science &amp; AI</text>

    <!-- Mission Card -->
    <rect x="24" y="180" width="345" height="120" rx="16" fill="#FFFFFF" stroke="#E2E8F0" stroke-width="1" filter="url(#cardShadow)" />
    <circle cx="42" cy="200" r="12" fill="#DBEAFE" />
    <path d="M42 194l4 4-4 4-4-4z" fill="#1E3A8A" />
    <text x="62" y="204" class="font-heading" font-size="12.5" font-weight="700" fill="#0F172A">System Architecture &amp; Mission</text>
    <text x="38" y="226" class="font-body" font-size="10.5" fill="#334155">Coupling collaborative filtering with gradient-boosted</text>
    <text x="38" y="240" class="font-body" font-size="10.5" fill="#334155">regression to predict academic performance risks and</text>
    <text x="38" y="254" class="font-body" font-size="10.5" fill="#334155">formulate optimized next-semester elective pathways.</text>
    <rect x="38" y="266" width="70" height="18" rx="4" fill="#F1F5F9" />
    <text x="73" y="278" text-anchor="middle" class="font-heading" font-size="9.5" font-weight="600" fill="#2563EB">Flutter 3.24</text>
    <rect x="114" y="266" width="68" height="18" rx="4" fill="#F1F5F9" />
    <text x="148" y="278" text-anchor="middle" class="font-heading" font-size="9.5" font-weight="600" fill="#0D9488">Material 3</text>
    <rect x="188" y="266" width="72" height="18" rx="4" fill="#F1F5F9" />
    <text x="224" y="278" text-anchor="middle" class="font-heading" font-size="9.5" font-weight="600" fill="#1E3A8A">FastAPI Python</text>

    <!-- Version Bar -->
    <rect x="24" y="310" width="345" height="34" rx="10" fill="#F8FAFC" stroke="#E2E8F0" stroke-width="1" />
    <text x="38" y="331" class="font-mono" font-size="11" font-weight="700" fill="#0F172A">v2.4.0-Final (Build 2026.04)</text>
    <rect x="270" y="317" width="90" height="20" rx="10" fill="#CCFBF1" />
    <text x="315" y="330" text-anchor="middle" class="font-heading" font-size="9.5" font-weight="700" fill="#0D9488">✓ Production</text>

    <!-- Academic Supervisor Card -->
    <text x="24" y="364" class="font-heading" font-size="13" font-weight="700" fill="#0F172A">Academic Supervision</text>
    <rect x="24" y="374" width="345" height="74" rx="16" fill="#FFFFFF" stroke="#E2E8F0" stroke-width="1" filter="url(#cardShadow)" />
    <!-- Supervisor Image -->
    <circle cx="56" cy="411" r="24" fill="none" stroke="#1E3A8A" stroke-width="2" />
    <image href="{supervisor_b64}" x="30" y="385" width="52" height="52" clip-path="url(#supervisorClip)" />
    <text x="92" y="396" class="font-heading" font-size="9.5" font-weight="700" fill="#1E3A8A">PROJECT ADVISOR &amp; MENTOR</text>
    <text x="92" y="414" class="font-heading" font-size="14" font-weight="800" fill="#0F172A">Prof. Dr. Ganna</text>
    <text x="92" y="430" class="font-body" font-size="10.5" fill="#64748B">Professor at BIS</text>

    <!-- Project Team List -->
    <text x="24" y="468" class="font-heading" font-size="13" font-weight="700" fill="#0F172A">Project Development Team</text>

    <!-- Team Member 1 -->
    <rect x="24" y="480" width="345" height="60" rx="14" fill="#FFFFFF" stroke="#E2E8F0" stroke-width="1" filter="url(#cardShadow)" />
    <circle cx="52" cy="510" r="18" fill="#2563EB" />
    <text x="52" y="515" text-anchor="middle" class="font-heading" font-size="12" font-weight="800" fill="#FFFFFF">OT</text>
    <text x="80" y="504" class="font-heading" font-size="13" font-weight="700" fill="#0F172A">Hossam</text>
    <text x="80" y="518" class="font-body" font-size="10.5" font-weight="700" fill="#2563EB">Lead Flutter &amp; Mobile Architect</text>
    <text x="80" y="530" class="font-body" font-size="9.5" fill="#64748B">Material 3 UI, BLoC &amp; Analytics Visualization</text>

    <!-- Team Member 2 -->
    <rect x="24" y="548" width="345" height="60" rx="14" fill="#FFFFFF" stroke="#E2E8F0" stroke-width="1" filter="url(#cardShadow)" />
    <circle cx="52" cy="578" r="18" fill="#0D9488" />
    <text x="52" y="583" text-anchor="middle" class="font-heading" font-size="12" font-weight="800" fill="#FFFFFF">LM</text>
    <text x="80" y="572" class="font-heading" font-size="13" font-weight="700" fill="#0F172A">Mostafa</text>
    <text x="80" y="586" class="font-body" font-size="10.5" font-weight="700" fill="#0D9488">AI &amp; Data Intelligence Engineer</text>
    <text x="80" y="598" class="font-body" font-size="9.5" fill="#64748B">Predictive Grade Models &amp; Curricular Graphs</text>

    <!-- Team Member 3 -->
    <rect x="24" y="616" width="345" height="60" rx="14" fill="#FFFFFF" stroke="#E2E8F0" stroke-width="1" filter="url(#cardShadow)" />
    <circle cx="52" cy="646" r="18" fill="#7C3AED" />
    <text x="52" y="651" text-anchor="middle" class="font-heading" font-size="12" font-weight="800" fill="#FFFFFF">AH</text>
    <text x="80" y="640" class="font-heading" font-size="13" font-weight="700" fill="#0F172A">Lamar</text>
    <text x="80" y="654" class="font-body" font-size="10.5" font-weight="700" fill="#7C3AED">Network &amp; Cloud Infrastructure</text>
    <text x="80" y="666" class="font-body" font-size="9.5" fill="#64748B">Institutional SSO/SAML, Cloud APIs &amp; Security</text>

    <!-- Buttons -->
    <rect x="24" y="688" width="345" height="36" rx="10" fill="#111827" />
    <text x="196" y="711" text-anchor="middle" class="font-heading" font-size="12" font-weight="700" fill="#FFFFFF">🐙 View Project Repository on GitHub</text>

    <rect x="24" y="730" width="345" height="32" rx="10" fill="none" stroke="#1E3A8A" stroke-width="1.5" />
    <text x="196" y="750" text-anchor="middle" class="font-heading" font-size="11.5" font-weight="700" fill="#1E3A8A">✉ Contact Graduation Committee</text>

    {bottom_nav(active_index=2)}
    {home_indicator()}
  </g>
</svg>
"""

with open('svg_screens/04_about_us_screen.svg', 'w', encoding='utf-8') as f:
    f.write(svg_about)

# ==============================================================================
# SCREEN 5: SIGN OUT & PROFILE (WITH ACTIVE GLASSMORPHIC MODAL)
# ==============================================================================
svg_signout = f"""<svg xmlns="http://www.w3.org/2000/svg" width="393" height="852" viewBox="0 0 393 852" fill="none">
  {common_defs}
  <rect width="393" height="852" rx="44" fill="#F8FAFC" />
  <rect x="1" y="1" width="391" height="850" rx="43" stroke="#CBD5E1" stroke-width="2" />
  
  <g clip-path="url(#phoneClip)">
    {status_bar()}

    <!-- Background Profile Screen Content -->
    <!-- Avatar -->
    <circle cx="196" cy="115" r="38" fill="none" stroke="#1E3A8A" stroke-width="3" />
    <image href="{student_b64}" x="160" y="79" width="72" height="72" clip-path="url(#bigAvatarClip)" />
    
    <text x="196" y="172" text-anchor="middle" class="font-heading" font-size="18" font-weight="800" fill="#0F172A">Hossam Eldien</text>
    <text x="196" y="188" text-anchor="middle" class="font-body" font-size="12" fill="#64748B">hossam@gmail.com</text>
    <rect x="131" y="196" width="130" height="20" rx="10" fill="#CCFBF1" />
    <text x="196" y="209" text-anchor="middle" class="font-heading" font-size="9.5" font-weight="700" fill="#0D9488">✓ Active Matriculated Student</text>

    <!-- Student Academic ID Card -->
    <rect x="24" y="228" width="345" height="154" rx="18" fill="url(#primaryGrad)" filter="url(#cardShadow)" />
    <text x="42" y="254" class="font-heading" font-size="10" font-weight="800" fill="#93C5FD" letter-spacing="1">Egyptian E-Learning University</text>
    <circle cx="347" cy="250" r="10" fill="#F59E0B" fill-opacity="0.8" />
    
    <text x="42" y="280" class="font-body" font-size="9" fill="#94A3B8">STUDENT NAME</text>
    <text x="42" y="296" class="font-heading" font-size="14" font-weight="800" fill="#FFFFFF">Hossam Eldien</text>

    <text x="42" y="318" class="font-body" font-size="9" fill="#94A3B8">STUDENT ID #</text>
    <text x="42" y="332" class="font-mono" font-size="12.5" font-weight="700" fill="#5EEAD4">2202599</text>

    <text x="210" y="318" class="font-body" font-size="9" fill="#94A3B8">ACADEMIC YEAR</text>
    <text x="210" y="332" class="font-heading" font-size="12.5" font-weight="700" fill="#FFFFFF">Senior (Year 4)</text>

    <line x1="42" y1="344" x2="351" y2="344" stroke="#FFFFFF" stroke-opacity="0.2" stroke-width="1" />
    <text x="42" y="364" class="font-mono" font-size="9.5" fill="#CBD5E1">|||| | | ||| |||| | | || 8842 9912</text>
    <text x="351" y="364" text-anchor="end" class="font-mono" font-size="11" fill="#FFFFFF">QR[■]</text>

    <!-- Settings List Behind Backdrop -->
    <text x="24" y="408" class="font-heading" font-size="10" font-weight="800" fill="#94A3B8" letter-spacing="0.8">ACADEMIC ACCOUNT</text>
    <rect x="24" y="418" width="345" height="50" rx="12" fill="#FFFFFF" stroke="#E2E8F0" />
    <text x="42" y="447" class="font-heading" font-size="12.5" font-weight="600" fill="#0F172A">Notification Preferences</text>

    <!-- ACTIVE GLASSMORPHIC MODAL BACKDROP (OVERLAY) -->
    <rect x="0" y="0" width="393" height="852" fill="#0F172A" fill-opacity="0.65" />

    <!-- Frosted Bottom Sheet Container -->
    <g filter="url(#modalShadow)">
      <path d="M 0 470 C 0 450, 0 450, 20 450 L 373 450 C 393 450, 393 450, 393 470 L 393 852 L 0 852 Z" fill="#FFFFFF" fill-opacity="0.96" />
      <line x1="0" y1="450" x2="393" y2="450" stroke="#FFFFFF" stroke-width="1.5" stroke-opacity="0.8" />
    </g>

    <!-- Sheet Handle Bar -->
    <rect x="178" y="462" width="38" height="4.5" rx="2.5" fill="#CBD5E1" />

    <!-- Warning Octagon Icon -->
    <circle cx="196" cy="516" r="30" fill="#FEF3C7" stroke="#FEF9C3" stroke-width="3" />
    <path d="M188 504h16l8 8v16l-8 8h-16l-8-8v-16z" fill="#F59E0B" />
    <text x="196" y="525" text-anchor="middle" class="font-heading" font-size="20" font-weight="800" fill="#FFFFFF">!</text>

    <!-- Modal Texts -->
    <text x="196" y="570" text-anchor="middle" class="font-heading" font-size="18" font-weight="800" fill="#0F172A">Are you sure you want to sign out?</text>
    <text x="196" y="594" text-anchor="middle" class="font-body" font-size="11.5" fill="#64748B">Signing out will end your authenticated session on</text>
    <text x="196" y="609" text-anchor="middle" class="font-body" font-size="11.5" fill="#64748B">this device. Offline plans and AI insights are safely saved.</text>

    <!-- Session Details Box Inside Modal -->
    <rect x="24" y="626" width="345" height="54" rx="12" fill="#F8FAFC" stroke="#E2E8F0" stroke-width="1" />
    <text x="38" y="647" class="font-body" font-size="11" fill="#64748B">👤 Active User:</text>
    <text x="351" y="647" text-anchor="end" class="font-heading" font-size="11" font-weight="700" fill="#0F172A">Hossam Eldien (hossam@gmail.com)</text>
    <text x="38" y="666" class="font-body" font-size="11" fill="#64748B">☁ Cloud Sync:</text>
    <text x="351" y="666" text-anchor="end" class="font-heading" font-size="11" font-weight="700" fill="#0D9488">Synced 2 minutes ago</text>

    <!-- Modal Action Buttons -->
    <!-- Cancel Secondary Button -->
    <rect x="24" y="700" width="165" height="48" rx="14" fill="#F1F5F9" stroke="#E2E8F0" stroke-width="1" />
    <text x="106" y="730" text-anchor="middle" class="font-heading" font-size="13.5" font-weight="700" fill="#334155">Cancel</text>

    <!-- Destructive Sign Out Button -->
    <rect x="204" y="700" width="165" height="48" rx="14" fill="#EF4444" filter="url(#cardShadow)" />
    <!-- Sign out exit icon -->
    <path d="M256 724h12m-4-4l4 4-4 4M260 718v-3a2 2 0 0 0-2-2h-12a2 2 0 0 0-2 2v18a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2v-3" fill="none" stroke="#FFFFFF" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" />
    <text x="290" y="730" text-anchor="middle" class="font-heading" font-size="13.5" font-weight="700" fill="#FFFFFF">Sign Out</text>

    {bottom_nav(active_index=3)}
    {home_indicator()}
  </g>
</svg>
"""

with open('svg_screens/05_signout_profile_modal.svg', 'w', encoding='utf-8') as f:
    f.write(svg_signout)

# ==============================================================================
# UNIFIED ALL-IN-ONE FIGMA ARTBOARD (2200 x 960 px)
# ==============================================================================
all_5_svg = f"""<svg xmlns="http://www.w3.org/2000/svg" width="2200" height="960" viewBox="0 0 2200 960" fill="none">
  {common_defs}
  <rect width="2200" height="960" fill="#0F172A" />
  
  <!-- Canvas Title -->
  <text x="40" y="44" class="font-heading" font-size="20" font-weight="800" fill="#FFFFFF">Academic Performance Analysis and Recommendation System (APARS)</text>
  <text x="40" y="65" class="font-body" font-size="13" fill="#94A3B8">Material Design 3 (Flutter) • 5 Screen Canvas • iOS/Android 393 × 852 px Frames</text>

  <!-- Screen 1 Frame -->
  <g transform="translate(40, 85)">
    <rect x="0" y="-30" width="393" height="26" rx="6" fill="#1E293B" />
    <text x="12" y="-13" class="font-mono" font-size="11" font-weight="700" fill="#5EEAD4">01 · Sign In Screen (393 × 852)</text>
    {svg_signin.replace('<svg xmlns="http://www.w3.org/2000/svg" width="393" height="852" viewBox="0 0 393 852" fill="none">', '').replace('</svg>', '')}
  </g>

  <!-- Screen 2 Frame -->
  <g transform="translate(470, 85)">
    <rect x="0" y="-30" width="393" height="26" rx="6" fill="#1E293B" />
    <text x="12" y="-13" class="font-mono" font-size="11" font-weight="700" fill="#5EEAD4">02 · Home Analytics Dashboard (393 × 852)</text>
    {svg_home.replace('<svg xmlns="http://www.w3.org/2000/svg" width="393" height="852" viewBox="0 0 393 852" fill="none">', '').replace('</svg>', '')}
  </g>

  <!-- Screen 3 Frame -->
  <g transform="translate(900, 85)">
    <rect x="0" y="-30" width="393" height="26" rx="6" fill="#1E293B" />
    <text x="12" y="-13" class="font-mono" font-size="11" font-weight="700" fill="#5EEAD4">03 · Recommendations Hub (393 × 852)</text>
    {svg_recs.replace('<svg xmlns="http://www.w3.org/2000/svg" width="393" height="852" viewBox="0 0 393 852" fill="none">', '').replace('</svg>', '')}
  </g>

  <!-- Screen 4 Frame -->
  <g transform="translate(1330, 85)">
    <rect x="0" y="-30" width="393" height="26" rx="6" fill="#1E293B" />
    <text x="12" y="-13" class="font-mono" font-size="11" font-weight="700" fill="#5EEAD4">04 · About Us Project Team (393 × 852)</text>
    {svg_about.replace('<svg xmlns="http://www.w3.org/2000/svg" width="393" height="852" viewBox="0 0 393 852" fill="none">', '').replace('</svg>', '')}
  </g>

  <!-- Screen 5 Frame -->
  <g transform="translate(1760, 85)">
    <rect x="0" y="-30" width="393" height="26" rx="6" fill="#1E293B" />
    <text x="12" y="-13" class="font-mono" font-size="11" font-weight="700" fill="#5EEAD4">05 · Profile &amp; Sign Out Modal (393 × 852)</text>
    {svg_signout.replace('<svg xmlns="http://www.w3.org/2000/svg" width="393" height="852" viewBox="0 0 393 852" fill="none">', '').replace('</svg>', '')}
  </g>
</svg>
"""

with open('svg_screens/all_5_screens_canvas.svg', 'w', encoding='utf-8') as f:
    f.write(all_5_svg)

print("Successfully generated all SVG files in svg_screens/!")
