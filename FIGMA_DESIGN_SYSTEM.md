# 🎓 Academic Performance Analysis and Recommendation System (APARS)
## Mobile Application UI Design Specification & Figma Guide (393 × 852 px)

This document provides complete architectural specifications, Figma layout structures, and Flutter Material Design 3 guidelines for the 5 core mobile application screens of the graduation project: **"Academic Performance Analysis and Recommendation System"**.

---

## 📱 1. Screen Architecture & Figma Frame Configuration

| # | Screen Name | Figma Frame Name | Dimensions | Purpose & Core Components |
|---|---|---|---|---|
| **01** | **Sign In Screen** | `Frame / 01_Auth_SignIn` | `393 × 852 px` | University logo crest, Role Segmented Control (Student / Advisor / Admin), Email & Password input with visibility toggle, "Forgot Password?", primary Sign In, institutional SSO option. |
| **02** | **Home Screen (Analytics)** | `Frame / 02_Home_Analytics` | `393 × 852 px` | Top App Bar with avatar & notifications, KPI summary grid (GPA 3.45/4.0, Completed Credits 96/132, Attendance 92%), GPA semester-by-semester line progression chart, Subject Competency mastery bars, AI insight banner. |
| **03** | **Product Screen (Hub)** | `Frame / 03_Product_Recommendations` | `393 × 852 px` | Search & filters, Filter chips (*Elective Courses*, *Career Tracks*, *Study Resources*), Feature cards with "94% Match" badge, difficulty level tag, predicted GPA impact, and "Add to Plan" CTA. |
| **04** | **About Us Screen** | `Frame / 04_About_GraduationProject` | `393 × 852 px` | Project mission statement (collaborative filtering & predictive modeling), system release card (v2.4.0), Project Team list (Flutter Dev, AI/Data Analyst, Network Engineer), Academic Supervisor card, GitHub/Contact CTAs. |
| **05** | **Sign Out Screen** | `Frame / 05_Profile_SignOutModal` | `393 × 852 px` | Student digital ID card with barcode/QR code, quick settings list (Notifications, Biometrics, Transcript PDF), active glassmorphic confirmation bottom sheet ("Are you sure you want to sign out?", warning icon, Cancel, red Sign Out). |

---

## 🎨 2. Design Tokens & Color Palette

| Token Name | Hex Code | Flutter Constant | UI Usage |
|---|---|---|---|
| **Primary Academic Blue** | `#1E3A8A` | `Color(0xFF1E3A8A)` | University branding, primary buttons, active AppBars, student ID background |
| **Primary Blue Light** | `#2563EB` | `Color(0xFF2563EB)` | Interactive focus states, course code highlights, links |
| **Accent Teal (Positive)** | `#0D9488` | `Color(0xFF0D9488)` | High match percentages (94%), positive GPA deltas (+0.12), progress meters |
| **Accent Teal Surface** | `#CCFBF1` | `Color(0xFFCCFBF1)` | Background for badges, success chips, and positive trends |
| **Warning Amber** | `#F59E0B` | `Color(0xFFF59E0B)` | Academic warning chips, math improvement alerts, modal warning icon |
| **Warning Amber Light** | `#FEF3C7` | `Color(0xFFFEF3C7)` | Surface tint for advisory banners and warning card borders |
| **Destructive Red** | `#EF4444` | `Color(0xFFEF4444)` | Destructive Sign Out action, unread notification badge |
| **Slate Background** | `#F8FAFC` | `Color(0xFFF8FAFC)` | Primary light mode canvas scaffold background |
| **Surface White** | `#FFFFFF` | `Color(0xFFFFFFFF)` | M3 Card surfaces, input fields, and bottom sheet containers |
| **Border Subtle** | `#E2E8F0` | `Color(0xFFE2E8F0)` | 1px card outlines, input field borders, list dividers |

---

## ✍️ 3. Typography Scale (Plus Jakarta Sans & Inter)

| Hierarchy | Font | Weight | Size / Line-Height | Tracking | Figma / Flutter Style |
|---|---|---|---|---|---|
| **Display Large** | Plus Jakarta Sans | 800 Bold | `28px / 34px` | -0.5px | `headlineLarge` (KPI Numbers) |
| **Headline Medium** | Plus Jakarta Sans | 700 Bold | `20px / 26px` | -0.3px | `headlineMedium` (Screen Page Titles) |
| **Title Medium** | Plus Jakarta Sans | 700 Bold | `16px / 22px` | 0px | `titleMedium` (Card Headlines, Names) |
| **Body Medium** | Inter | 400 Regular | `14px / 20px` | 0px | `bodyMedium` (Standard Body Text) |
| **Body Small** | Inter | 500 Medium | `12px / 16px` | 0px | `bodySmall` (Subtitles, Descriptions) |
| **Label Small** | Inter | 700 Bold | `11px / 14px` | +0.5px | `labelSmall` (Badges, Status Chips, Tags) |
| **Code / Matriculation** | JetBrains Mono | 600 SemiBold | `12px / 16px` | +1.0px | Monospace for Student ID & Course Codes |

---

## 📐 4. Auto-Layout, Spacing & Elevation System

- **Corner Radii**:
  - Cards & Containers: `16px` (`BorderRadius.circular(16)`)
  - Modals & Bottom Sheets: `28px` (Top corners: `BorderRadius.vertical(top: Radius.circular(28))`)
  - Buttons & Inputs: `12px`
  - Chips & Pills: `9999px` (Full pill radius)
- **Grid & Margins**:
  - Horizontal Screen Margin: `18px`
  - Vertical Card Spacing: `12px` – `14px`
  - Inner Card Padding: `14px` – `16px`
- **Drop Shadows**:
  - Ambient Card Shadow: `0px 4px 16px -2px rgba(15, 23, 42, 0.06)`
  - Elevated Hover Shadow: `0px 10px 25px -4px rgba(15, 23, 42, 0.10)`
  - Bottom Sheet Shadow: `0px -10px 40px rgba(0, 0, 0, 0.35)`

---

## 🧪 5. Testing & Running the Prototype Locally

You can launch the interactive prototype web showcase directly in your browser:

1. Open `index.html` in any modern web browser, or serve it locally:
   ```bash
   # Option A: Python HTTP Server
   python -m http.server 3000
   # Then visit http://localhost:3000

   # Option B: Node / npx serve
   npx -y serve .
   ```
2. Features inside the prototype:
   - **Figma 5-Screen Canvas View**: Inspect all 5 screens side-by-side with exact `393 × 852 px` mobile bezels.
   - **Interactive Phone Demo Mode**: Switch screens live with bottom navigation and test inputs, toggles, and modals.
   - **Design System Tokens View**: View color swatches, typography table, and layout metrics.
   - **Flutter Code Exporter**: Copy ready-to-use Material Design 3 Flutter code directly into your graduation project repository.
