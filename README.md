# Acadmix
Flutter application for academic planning, course registration and advisor review. The HTML files in the root are a separate local design preview.

## عرض محلي بحسابين تجريبيين

شغّل من PowerShell في مجلد المشروع:

    .\demo\start.ps1

افتح http://127.0.0.1:8765/demo على الكمبيوتر، ثم افتح رابط الطالب ورابط المرشد في تبويبين. الحسابان تجريبيان والبيانات محفوظة في build/demo-data. روابط الجلسات تتغير عند إعادة تشغيل السيرفر، والسجل يبقى محفوظًا. لإعادة بناء نسخة العرض بعد تعديل التطبيق استخدم ‎-Rebuild.

للعرض من جهازين على نفس شبكة Wi-Fi، شغّل:

    .\demo\start.ps1 -Lan

افتح رابط Student على جهاز ورابط Advisor على الجهاز الآخر من العناوين التي يطبعها السيرفر. كل رابط يعطي صاحبه دورًا محددًا في بيانات العرض. جهاز المضيف يظل شغالًا أثناء العرض. لو السيرفر المحلي شغال بالفعل، الأمر يشارك نفس البيانات على المنفذ 8766. استخدم Ctrl+C في نافذة المشاركة لإنهاء الوصول من الشبكة.

جرّب من المرشد طلب استبدال ACC101 بمادة BUS102 مع كتابة السبب. من الطالب افتح القرار وعدّل مواد الترم وأعد الإرسال، ثم حدّث قائمة المرشد واعتمد الطلب. يظهر القرار في لوحة الطالب بعد التحديث. الحضور والمعدل بيانات توضيحية. هذه النسخة تشارك مسار التسجيل والمراجعة والحضور، وتستخدم أمثلة محلية لميزات المذاكرة في وضع العرض.

لتشغيل اختبار الاتصال بين الحسابين:

    npm test --prefix demo

## Setup
Install Flutter with Dart 3.12.1 or compatible and run `flutter pub get`. Apply the SQL files in `supabase/migrations` in numeric order to your Supabase project. Enable email authentication and configure OAuth redirects for the providers you enable. The mobile redirect URI is `io.supabase.acadmix://login-callback/`.

Run `flutter run --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co --dart-define=SUPABASE_PUBLISHABLE_KEY=YOUR_PUBLIC_KEY`. For isolated sample data run `flutter run --dart-define=ACADMIX_DEMO=true`.

## University administration
Google users select Admin or Advisor and enter that role's access code. Migration 006 verifies the code and confirmed Google identity, sets the caller's app_metadata.role, and the app refreshes the session. Distribute the private role codes separately from the application. Insert advisor/student auth UUID pairs in advisor_assignments. Attendance is imported by authorized administrators into attendance_totals (owner, attended, total). Student submissions contain self-reported grades. Academic summaries are for planning.

## Study assistant
Deploy the study-assistant Supabase Edge Function and configure AI_CHAT_URL (a chat completions endpoint), AI_MODEL and AI_API_KEY in server-side function secrets. Students submit the lecture or assignment text for generation. The client has no provider credential.

## Verification and release
Run flutter analyze, flutter test and flutter test --dart-define=ACADMIX_DEMO=true. For staging verification use separate accounts for two students and an assigned advisor. Submit courses, verify isolation, review the submission, refresh the student dashboard and verify the decision. Check sharing a PDF, study invitations and the AI provider on the target device.

For a signed Android bundle provide android/key.properties with storeFile, storePassword, keyAlias and keyPassword. The keystore path is relative to android/ unless absolute. Run flutter build appbundle --release with the target Supabase defines. Keep signing material outside source control.

### Building Android APK without Android Studio (Windows)
1. Install a portable **JDK 21** (e.g., Eclipse Temurin 21 zip) in user space (e.g., `%LOCALAPPDATA%\Java\jdk-21.0.13.1+2`) and **Android SDK** (`cmdline-tools`, `platform-tools`, `platforms;android-36.1`, `build-tools;36.1.0`) at `%LOCALAPPDATA%\Android\Sdk`.
2. Point Flutter to them:
   ```powershell
   flutter config --jdk-dir="$env:LOCALAPPDATA\Java\jdk-21.0.13.1+2" --android-sdk="$env:LOCALAPPDATA\Android\Sdk"
   ```
3. Accept licenses (`sdkmanager --licenses`) and ensure `JAVA_HOME` / `ANDROID_HOME` point to those paths (do not leave a broken Android Studio JBR in `JAVA_HOME` or `.flutter_settings`).
4. Note: `android/gradle.properties` includes `kotlin.incremental=false` to avoid cross-drive Kotlin incremental cache failures on Windows when Pub Cache (`C:`) and the project (`D:`) are on different drives. If `Flutter` is in a path with parentheses (e.g. `D:\New folder (6)\src\flutter`), map a drive letter with `subst` or move Flutter to a path without parentheses.
5. Build the release APK:
   ```powershell
   flutter pub get
   flutter build apk --release
   ```

Registration checks use the supplied faculty guide and the course catalog in migration 004. For graduation load exceptions, grant program_director=true in app_metadata to an authorized reviewer. Course PDFs are shared with authenticated accounts and limited to 4 MB.
To run the isolated PostgreSQL policy tests, install the dev dependency in test/backend with npm install and run npm test from that directory. The suite creates an in-memory database and two student accounts plus an advisor.
Migration 005 supports course-specific revision requests and current-term attendance. Import one course_attendance row per student and course, with the number of sessions held and attended. Set warning_at_absences to the absence count that triggers the university warning, or leave it null if no threshold has been supplied. Replace current-term rows on rollover. Students can open the revision from the dashboard or notifications and submit the updated course list. Advisors see warnings for assigned students.



## Course recommendations and registration

Hub and Current Semester use the same curriculum eligibility rules: the selected year, term and major, outstanding earlier courses, passing grades and satisfied prerequisites. Completed courses and future or unrelated courses are excluded. Changing year or term preserves grade history and removes selections that no longer qualify. Hub actions update the shared semester plan; save the academic profile to submit it for advisor review.

Summer offerings and official lecture/exam schedules are not supplied in this repository. These screens show an explicit unavailable state until official university data is provided. Recommendation cards do not invent match percentages, GPA improvements, instructors or class times.
