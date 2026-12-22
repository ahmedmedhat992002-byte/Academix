// Acadmix Main Application: Router, SignIn, 4-Step Setup Wizard, and Student Views

(function () {
  const E = () => window.AcadmixEngine;
  const C = () => window.AcadmixCopilot;
  const P = () => window.AcadmixPortals;

  let setupStep = 1;
  let hubFilter = 'all';
  let hubSearch = '';

  function logoSvg(size = 36) {
    return `
      <svg width="${size}" height="${size}" viewBox="0 0 64 64" fill="none" xmlns="http://www.w3.org/2000/svg" style="flex-shrink:0">
        <defs>
          <linearGradient id="acadmixGrad" x1="0" y1="0" x2="64" y2="64" gradientUnits="userSpaceOnUse">
            <stop offset="0%" stop-color="#1E3A8A"/>
            <stop offset="100%" stop-color="#0D9488"/>
          </linearGradient>
        </defs>
        <rect width="64" height="64" rx="16" fill="url(#acadmixGrad)"/>
        <path d="M32 14L12 24L32 34L52 24L32 14Z" fill="#FFFFFF"/>
        <path d="M20 30V42C20 45.5 25.4 49 32 49C38.6 49 44 45.5 44 42V30L32 36L20 30Z" fill="#CCFBF1"/>
        <circle cx="50" cy="18" r="5" fill="#EAB308"/>
      </svg>
    `;
  }

  function applyThemeAndDir() {
    const { Store, isAr } = E();
    document.documentElement.lang = isAr() ? 'ar' : 'en';
    document.documentElement.dir = isAr() ? 'rtl' : 'ltr';
    document.body.classList.toggle('dark', Boolean(Store.state.dark));
  }

  function toggleLang() {
    const { Store } = E();
    Store.state.lang = Store.state.lang === 'ar' ? 'en' : 'ar';
    Store.emit();
  }

  function toggleDark() {
    const { Store } = E();
    Store.state.dark = !Store.state.dark;
    Store.emit();
  }

  // ==================== SIGN IN SCREEN ====================
  let selectedAuthRole = 'Student';
  let isSignUpMode = false;

  function renderSignIn() {
    const { t, isAr } = E();
    const roleBtn = (r, icon, en, ar) => `
      <button type="button" class="role-tab ${selectedAuthRole === r ? 'active' : ''}" onclick="window.AcadmixApp.setAuthRole('${r}')">
        <i class="ph-fill ${icon}"></i>
        <span>${t(en, ar)}</span>
      </button>
    `;

    return `
      <div class="auth-page">
        <div class="auth-card">
          <div style="display:flex;align-items:center;justify-content:space-between;margin-bottom:18px">
            <div style="display:flex;align-items:center;gap:12px">
              ${logoSvg(44)}
              <div>
                <div style="font-size:21px;font-weight:800;letter-spacing:-0.4px">Acadmix</div>
                <div style="font-size:12px;color:var(--text-muted)">${t('Academix Academic Advising & DSS', 'نظام الإرشاد الأكاديمي ودعم القرار - Academix')}</div>
              </div>
            </div>
            <div class="row-wrap">
              <button class="icon-btn" onclick="window.AcadmixApp.toggleDark()" title="Theme"><i class="ph ph-moon"></i></button>
              <button class="lang-pill" onclick="window.AcadmixApp.toggleLang()">${isAr() ? 'EN' : 'عربي'}</button>
            </div>
          </div>

          <div class="role-tabs">
            ${roleBtn('Student', 'ph-student', 'Student', 'طالب')}
            ${roleBtn('Advisor', 'ph-chalkboard-teacher', 'Advisor', 'مرشد')}
            ${roleBtn('Admin', 'ph-buildings', 'Admin', 'إدارة')}
          </div>

          <form onsubmit="window.AcadmixApp.handleSignIn(event)" class="stack-12">
            ${isSignUpMode && selectedAuthRole === 'Student' ? `
              <div class="field">
                <label>${t('Full Name', 'الاسم بالكامل')}</label>
                <input id="authName" class="input" placeholder="${t('Ahmed Mohamed Ali', 'أحمد محمد علي')}" required />
              </div>
              <div class="field">
                <label>${t('University ID', 'الرقم الجامعي')}</label>
                <input id="authSid" class="input mono" placeholder="20230145" required />
              </div>
            ` : ''}

            <div class="field">
              <label>${t('University Email', 'البريد الجامعي')}</label>
              <input id="authEmail" type="email" class="input" value="${selectedAuthRole === 'Student' ? 'ahmed.20230145@academix.app' : selectedAuthRole === 'Advisor' ? 'sara.advisor@academix.app' : 'admin@academix.app'}" required />
            </div>

            <div class="field">
              <label>${t('Password', 'كلمة المرور')}</label>
              <input id="authPass" type="password" class="input" value="123456" required />
            </div>

            ${selectedAuthRole !== 'Student' ? `
              <div class="field">
                <label>${t('Staff Role Access Code', 'كود صلاحية الهيئة المعاونة / الإدارة')}</label>
                <input id="authCode" class="input mono" value="ACADEMIX-STAFF-2026" required />
              </div>
            ` : ''}

            <button type="submit" class="btn btn-primary btn-block" style="padding:12px;margin-top:4px">
              <i class="ph-fill ph-sign-in"></i>
              ${isSignUpMode ? t('Create Account & Start Setup', 'إنشاء حساب وبدء الإعداد') : t(`Sign In as ${selectedAuthRole}`, `تسجيل الدخول كـ ${selectedAuthRole === 'Student' ? 'طالب' : selectedAuthRole === 'Advisor' ? 'مرشد' : 'إدارة'}`)}
            </button>
          </form>

          <div style="text-align:center;margin-top:14px">
            <a href="signin.html" style="color:var(--primary);font-weight:700;font-size:13px;text-decoration:none">${t('Go to Full Sign In / Sign Up Page', 'الانتقال لصفحة تسجيل الدخول والحساب الجديد')}</a>
          </div>

          ${selectedAuthRole === 'Student' ? `
            <div style="text-align:center;margin-top:16px;font-size:13px;color:var(--text-muted)">
              ${isSignUpMode ? t('Already have an account?', 'لديك حساب بالفعل؟') : t('New student?', 'طالب جديد؟')}
              <button type="button" style="color:var(--primary);font-weight:700;margin-inline-start:4px" onclick="window.AcadmixApp.toggleSignUp()">
                ${isSignUpMode ? t('Sign In', 'تسجيل الدخول') : t('Create Account', 'إنشاء حساب')}
              </button>
            </div>
          ` : ''}
        </div>
      </div>
    `;
  }

  // ==================== 4-STEP ACADEMIC SETUP WIZARD ====================
  function renderSetupWizard() {
    const { Store, t, isAr, calcGpa, calcCompletedCredits, calcTermCredits, getCreditLimits, GRADE_POINTS, DegreePlan } = E();
    const p = Store.state.profile;
    const plan = new DegreePlan(p);
    const passedSet = plan.passedSet;
    const limits = getCreditLimits(p);
    const termCredits = calcTermCredits(p.currentTermCourseCodes);

    let stepContent = '';
    if (setupStep === 1) {
      stepContent = `
        <div class="stack-12">
          <div class="field"><label>${t('Student Full Name', 'اسم الطالب بالكامل')}</label>
            <input id="wizName" class="input" value="${p.studentName}" /></div>
          <div class="grid-2">
            <div class="field"><label>${t('Student ID', 'الرقم الجامعي')}</label>
              <input id="wizId" class="input mono" value="${p.studentId}" /></div>
            <div class="field"><label>${t('Academic Advisor', 'المرشد الأكاديمي')}</label>
              <input id="wizAdv" class="input" value="${p.academicAdvisor}" /></div>
          </div>
        </div>
      `;
    } else if (setupStep === 2) {
      const years = ['Freshman (Year 1)', 'Sophomore (Year 2)', 'Junior (Year 3)', 'Senior (Year 4)'];
      const depts = ['MIS', 'Management', 'E-Commerce', 'Finance', 'Marketing', 'Accounting'];
      stepContent = `
        <div class="stack-12">
          <div class="grid-2">
            <div class="field"><label>${t('Academic Year', 'الفرقة الدراسية')}</label>
              <select id="wizYear" class="select">${years.map(y => `<option ${p.academicYear === y ? 'selected' : ''}>${y}</option>`).join('')}</select>
            </div>
            <div class="field"><label>${t('Current Semester', 'الفصل الدراسي الحالي')}</label>
              <select id="wizSem" class="select">
                <option value="1" ${p.currentSemesterNumber === 1 ? 'selected' : ''}>${t('Semester 1 (Fall)', 'الترم الأول (خريف)')}</option>
                <option value="2" ${p.currentSemesterNumber === 2 ? 'selected' : ''}>${t('Semester 2 (Spring)', 'الترم الثاني (ربيع)')}</option>
                <option value="3" ${p.currentSemesterNumber === 3 ? 'selected' : ''}>${t('Semester 3 (Summer)', 'الفصل الصيفي')}</option>
              </select>
            </div>
          </div>
          <div class="grid-2">
            <div class="field"><label>${t('Major Department', 'التخصص الرئيسي (Major)')}</label>
              <select id="wizMajor" class="select">${depts.map(d => `<option ${p.majorDepartment === d ? 'selected' : ''}>${d}</option>`).join('')}</select>
            </div>
            <div class="field"><label>${t('Minor Department', 'التخصص الفرعي (Minor)')}</label>
              <select id="wizMinor" class="select">${depts.map(d => `<option ${p.minorDepartment === d ? 'selected' : ''}>${d}</option>`).join('')}</select>
            </div>
          </div>
          <label style="display:flex;align-items:center;gap:8px;font-size:13.5px;font-weight:600;cursor:pointer">
            <input type="checkbox" id="wizGrad" ${p.isGraduating ? 'checked' : ''} />
            ${t('Graduating Student (unlocks 21 credit hour cap)', 'طالب خريج (يتيح التسجيل حتى 21 ساعة معتمدة)')}
          </label>
        </div>
      `;
    } else if (setupStep === 3) {
      const grades = Object.keys(GRADE_POINTS);
      const yNum = E().getNumericYearLevel(p.academicYear);
      const prevCourses = E().getPreviousExpectedCourses(yNum, p.currentSemesterNumber, p.majorDepartment);
      const showCourses = prevCourses.length ? prevCourses : (window.ACADEMIX_COURSES || []).slice(0, 24);
      const listHtml = showCourses.map(c => {
        const curG = p.passedCoursesWithGrades[c.code] || '';
        return `
          <div class="course-card" style="padding:10px 14px">
            <div>
              <strong class="mono">${c.code}</strong> — ${isAr() ? c.nameAr : c.nameEn}
              <div style="font-size:12px;color:var(--text-muted)">${c.credits} ${t('hrs', 'ساعات')} • ${c.category}</div>
            </div>
            <select class="select" style="width:110px" onchange="window.AcadmixApp.setPassedGrade('${c.code}', this.value)">
              <option value="">${t('Not Taken', 'لم يُدرس')}</option>
              ${grades.map(g => `<option value="${g}" ${curG === g ? 'selected' : ''}>${g}</option>`).join('')}
            </select>
          </div>
        `;
      }).join('');
      stepContent = `
        <div class="stack-12">
          <div class="alert alert-teal" style="justify-content:space-between;align-items:center;flex-wrap:wrap">
            <div>${t(`Current GPA: <strong>${calcGpa(p.passedCoursesWithGrades).toFixed(2)}</strong> • Completed Credits: <strong>${calcCompletedCredits(p.passedCoursesWithGrades)}</strong>`, `المعدل الحالي: <strong>${calcGpa(p.passedCoursesWithGrades).toFixed(2)}</strong> • الساعات المنجزة: <strong>${calcCompletedCredits(p.passedCoursesWithGrades)}</strong>`)}</div>
            ${prevCourses.length ? `<button type="button" class="btn btn-teal btn-sm" onclick="window.AcadmixApp.passAllEarlier()">${t('Mark Earlier Passed (B+)', 'اجتياز كل السابق (B+)')}</button>` : ''}
          </div>
          <div class="stack-8" style="max-height:340px;overflow-y:auto">${listHtml}</div>
        </div>
      `;
    } else {
      const { eligible, designatedCodes, isSummer } = E().getEligibleTermCourses(p);
      const newlyUnlocked = E().getNewlyUnlockedCourses(p);
      stepContent = `
        <div class="stack-12">
          <div class="alert ${termCredits > limits.maxAllowed ? 'alert-red' : 'alert-teal'}">
            <i class="ph-fill ph-scales"></i>
            <div>${t(`Selected Term Load: <strong>${termCredits} / ${limits.maxAllowed}</strong> credit hours (Min: ${limits.minCredits})`, `ساعات الترم المختارة: <strong>${termCredits} / ${limits.maxAllowed}</strong> ساعة (الحد الأدنى: ${limits.minCredits})`)}</div>
          </div>
          ${newlyUnlocked.length ? `
            <div style="font-size:12.5px;color:var(--teal-dark);font-weight:700">
              <i class="ph-fill ph-lock-open"></i> ${t('Completing these courses will unlock:', 'إتمام هذه المواد سيفتح لك:')} <span class="mono">${newlyUnlocked.join(', ')}</span>
            </div>
          ` : ''}
          <div class="stack-8" style="max-height:340px;overflow-y:auto">
            ${isSummer ? `<div class="alert alert-amber">${t('Summer offerings are not published yet.', 'مواد الفصل الصيفي غير متاحة حالياً بدون جدول رسمي.')}</div>` : eligible.map(c => {
              const sel = p.currentTermCourseCodes.includes(c.code);
              const isDes = designatedCodes.has(c.code);
              return `
                <div class="course-card ${sel ? 'selected' : ''}" style="padding:10px 14px">
                  <div>
                    <div class="row-wrap">
                      <strong class="mono">${c.code}</strong>
                      <span class="badge ${isDes ? 'badge-blue' : 'badge-amber'}">${isDes ? t('Current Term', 'ترمك الحالي') : t('Earlier Term', 'من فصل سابق')}</span>
                    </div>
                    <div style="font-weight:600;margin-top:3px">${isAr() ? c.nameAr : c.nameEn}</div>
                    <div style="font-size:12px;color:var(--text-muted)">${c.credits} ${t('hrs', 'ساعات')} • ${c.department}</div>
                  </div>
                  <button class="btn ${sel ? 'btn-teal' : 'btn-outline'} btn-sm" onclick="window.AcadmixApp.toggleTermCourse('${c.code}')">
                    ${sel ? t('Selected', 'مختارة') : t('Add', 'إضافة')}
                  </button>
                </div>
              `;
            }).join('')}
          </div>
        </div>
      `;
    }

    return `
      <div class="auth-page">
        <div class="card" style="width:100%;max-width:720px;padding:24px">
          <div style="display:flex;align-items:center;justify-content:space-between;margin-bottom:14px">
            <div style="display:flex;align-items:center;gap:10px">
              ${logoSvg(34)}
              <div>
                <h2 style="font-size:18px;font-weight:800">${t('Academic Setup Wizard', 'معالج الإعداد الأكاديمي')}</h2>
                <div style="font-size:12px;color:var(--text-muted)">${t(`Step ${setupStep} of 4`, `الخطوة ${setupStep} من 4`)}</div>
              </div>
            </div>
            <button class="lang-pill" onclick="window.AcadmixApp.toggleLang()">${isAr() ? 'EN' : 'عربي'}</button>
          </div>
          <div class="progress-track" style="margin-bottom:18px">
            <div class="progress-fill" style="width:${setupStep * 25}%"></div>
          </div>
          ${stepContent}
          <div style="display:flex;justify-content:space-between;margin-top:20px;padding-top:14px;border-top:1px solid var(--border)">
            <button class="btn btn-outline" ${setupStep === 1 ? 'disabled' : ''} onclick="window.AcadmixApp.wizPrev()">${t('Back', 'السابق')}</button>
            <button class="btn btn-primary" onclick="window.AcadmixApp.wizNext()">${setupStep === 4 ? t('Finish & Enter Dashboard', 'حفظ والدخول للوحة الطالب') : t('Next Step', 'التالي')}</button>
          </div>
        </div>
      </div>
    `;
  }

  // ==================== STUDENT TAB 1: ANALYTICS DASHBOARD ====================
  function renderAnalytics() {
    const { Store, t, isAr, calcGpa, calcCompletedCredits, calcTermCredits, getStanding, getCreditLimits, DegreePlan } = E();
    const p = Store.state.profile;
    const gpa = calcGpa(p.passedCoursesWithGrades);
    const done = calcCompletedCredits(p.passedCoursesWithGrades);
    const termC = calcTermCredits(p.currentTermCourseCodes);
    const limits = getCreditLimits(p);
    const plan = new DegreePlan(p);
    const rem = plan.remaining(plan.passedSet);
    const rev = Store.state.advisorReview || { status: 'pending', note: '' };

    const reviewBadge = rev.status === 'approved'
      ? `<span class="badge badge-green"><i class="ph-fill ph-check-circle"></i> ${t('Advisor Approved', 'معتمد من المرشد')}</span>`
      : rev.status === 'revision_requested'
        ? `<span class="badge badge-amber"><i class="ph-fill ph-warning"></i> ${t('Revision Requested', 'مطلوب تعديل التسجيل')}</span>`
        : `<span class="badge badge-blue"><i class="ph-fill ph-clock"></i> ${t('Pending Advisor Review', 'بانتظار مراجعة المرشد')}</span>`;

    const copilotTools = [
      { id: 'chat', icon: 'ph-sparkle', color: 'var(--ai-green)', bg: 'var(--emerald-light)', en: 'AI Advising Chat', ar: 'المستشار الذكي AI', descEn: 'Ask about bylaws & courses', descAr: 'اسأل عن اللائحة والمواد', fn: 'openChatbot' },
      { id: 'sim', icon: 'ph-sliders-horizontal', color: 'var(--primary)', bg: 'var(--primary-soft)', en: 'GPA What-If', ar: 'محاكي المعدل', descEn: 'Simulate semester grades', descAr: 'توقع معدلك التراكمي', fn: 'openGpaSimulator' },
      { id: 'final', icon: 'ph-calculator', color: 'var(--teal)', bg: 'var(--teal-light)', en: 'Final Grade Calc', ar: 'حاسبة الفاينال', descEn: 'Target exam score needed', descAr: 'الدرجة المطلوبة في الفاينال', fn: 'openFinalCalculator' },
      { id: 'pred', icon: 'ph-trend-up', color: 'var(--purple)', bg: 'var(--purple-bg)', en: 'Success Predictor', ar: 'متنبئ النجاح', descEn: 'Course readiness score', descAr: 'توقع نسبة النجاح بالمادة', fn: 'openSuccessPredictor' },
      { id: 'risk', icon: 'ph-lifebuoy', color: 'var(--amber)', bg: 'var(--amber-light)', en: 'Drop Risk Rescue', ar: 'إنقاذ المخاطر', descEn: 'Prevent probation & warnings', descAr: 'خطة تفادي الإنذار', fn: 'openDropRiskRescue' },
      { id: 'gap', icon: 'ph-git-branch', color: 'var(--red)', bg: 'var(--red-light)', en: 'Prereq Gap Detector', ar: 'فجوات المتطلبات', descEn: 'Find blocked courses', descAr: 'اكتشف المواد المغلقة', fn: 'openPrereqDetector' },
      { id: 'study', icon: 'ph-brain', color: 'var(--ai-green)', bg: 'var(--emerald-light)', en: 'Study & Quiz AI', ar: 'المذاكرة والاختبار', descEn: 'Pomodoro + lecture quiz', descAr: 'مؤقت بومودورو وأسئلة', fn: 'openStudyTools' },
      { id: 'grad', icon: 'ph-graduation-cap', color: 'var(--primary)', bg: 'var(--primary-soft)', en: 'Grad Planner & CV', ar: 'مخطط التخرج وCV', descEn: 'Remaining terms & CV', descAr: 'التخرج والسيرة الذاتية', fn: 'openGraduationPlanner' }
    ];

    return `
      <div class="stack-16">
        <div class="hero-banner">
          <div>
            <h2>${t('Welcome back,', 'أهلاً بك،')} ${p.studentName}</h2>
            <div class="hero-meta">
              <span class="mono">${p.studentId}</span>
              <span>•</span>
              <span>${p.majorDepartment} (${t('Minor:', 'فرعي:')} ${p.minorDepartment})</span>
              <span>•</span>
              <span>${p.academicYear}</span>
            </div>
          </div>
          <div class="row-wrap">
            ${reviewBadge}
            <button class="btn btn-emerald btn-sm" onclick="window.AcadmixCopilot.openChatbot()">
              <i class="ph-fill ph-sparkle"></i> ${t('Ask Acadmix AI', 'اسأل المساعد الذكي')}
            </button>
          </div>
        </div>

        ${rev.status === 'revision_requested' ? `
          <div class="alert alert-amber">
            <i class="ph-fill ph-warning-circle" style="font-size:22px"></i>
            <div style="flex:1">
              <strong>${t('Advisor Revision Requested', 'المرشد الأكاديمي طلب تعديلاً في خطتك')}</strong>
              <p style="margin:4px 0">${rev.note} ${rev.reviewCourse ? `(${rev.reviewCourse} → ${rev.replacementCourse})` : ''}</p>
            </div>
            <button class="btn btn-primary btn-sm" onclick="window.AcadmixApp.navigate('hub')">${t('Update Courses', 'تعديل المواد')}</button>
          </div>
        ` : ''}

        ${(Store.state.warnings || []).map(w => `
          <div class="alert alert-red">
            <i class="ph-fill ph-bell-ringing" style="font-size:20px"></i>
            <div><strong>${w.courseCode}:</strong> ${isAr() ? w.messageAr : w.messageEn}</div>
          </div>
        `).join('')}

        <div class="grid-4">
          <div class="kpi-card">
            <div class="kpi-top"><span>${t('Cumulative GPA', 'المعدل التراكمي')}</span><span class="kpi-icon badge-blue"><i class="ph-fill ph-chart-line-up"></i></span></div>
            <div class="kpi-value">${gpa.toFixed(2)} <span style="font-size:14px;color:var(--text-muted)">/ 4.0</span></div>
            <div class="kpi-sub">${getStanding(gpa, isAr())}</div>
          </div>
          <div class="kpi-card">
            <div class="kpi-top"><span>${t('Completed Credits', 'الساعات المنجزة')}</span><span class="kpi-icon badge-teal"><i class="ph-fill ph-check-square"></i></span></div>
            <div class="kpi-value">${done} <span style="font-size:14px;color:var(--text-muted)">/ 144</span></div>
            <div class="progress-track"><div class="progress-fill" style="width:${Math.min(100, Math.round((done / 144) * 100))}%"></div></div>
          </div>
          <div class="kpi-card">
            <div class="kpi-top"><span>${t('Current Term Load', 'ساعات الترم الحالي')}</span><span class="kpi-icon badge-purple"><i class="ph-fill ph-books"></i></span></div>
            <div class="kpi-value">${termC} <span style="font-size:14px;color:var(--text-muted)">/ ${limits.maxAllowed}</span></div>
            <div class="kpi-sub">${p.currentTermCourseCodes.length} ${t('Courses Selected', 'مواد مسجلة')}</div>
          </div>
          <div class="kpi-card">
            <div class="kpi-top"><span>${t('Remaining to Graduate', 'المتبقي للتخرج')}</span><span class="kpi-icon badge-amber"><i class="ph-fill ph-graduation-cap"></i></span></div>
            <div class="kpi-value">${rem} <span style="font-size:14px;color:var(--text-muted)">${t('hrs', 'ساعة')}</span></div>
            <div class="kpi-sub">${t('Academix 144 C.H. Plan', 'خطة 144 ساعة معتمدة')}</div>
          </div>
        </div>

        <div class="grid-4">
          <button class="action-tile" onclick="window.AcadmixApp.openTimetableModal()">
            <span class="action-tile-icon badge-blue"><i class="ph-fill ph-calendar-blank"></i></span>
            <div><strong>${t('Weekly Timetable', 'الجدول الأسبوعي')}</strong><div style="font-size:12px;color:var(--text-muted)">${(Store.state.timetable || []).length} ${t('sessions', 'حصص')}</div></div>
          </button>
          <button class="action-tile" onclick="window.AcadmixApp.openCalendarModal()">
            <span class="action-tile-icon badge-teal"><i class="ph-fill ph-calendar-check"></i></span>
            <div><strong>${t('Academic Calendar', 'التقويم الأكاديمي')}</strong><div style="font-size:12px;color:var(--text-muted)">${t('Deadlines & Exams', 'المواعيد والامتحانات')}</div></div>
          </button>
          <button class="action-tile" onclick="window.AcadmixApp.openPetitionsModal()">
            <span class="action-tile-icon badge-purple"><i class="ph-fill ph-file-text"></i></span>
            <div><strong>${t('Academic Petitions', 'الالتماسات الأكاديمية')}</strong><div style="font-size:12px;color:var(--text-muted)">${t('Submit & Track', 'تقديم ومتابعة')}</div></div>
          </button>
          <button class="action-tile" onclick="window.AcadmixApp.openTranscriptModal()">
            <span class="action-tile-icon badge-green"><i class="ph-fill ph-scroll"></i></span>
            <div><strong>${t('Official Transcript', 'السجل الأكاديمي')}</strong><div style="font-size:12px;color:var(--text-muted)">${t('View & Print PDF', 'عرض وطباعة PDF')}</div></div>
          </button>
        </div>

        <div class="grid-2">
          <div class="card">
            <div class="card-header"><span class="card-title"><i class="ph-fill ph-chart-line"></i> ${t('GPA Progression Trend', 'تطور المعدل التراكمي')}</span></div>
            <canvas id="studentGpaChart" height="190"></canvas>
          </div>
          <div class="card">
            <div class="card-header"><span class="card-title"><i class="ph-fill ph-chart-donut"></i> ${t('Degree Credits Breakdown', 'توزيع ساعات الخطة الدراسية')}</span></div>
            <canvas id="studentCreditsChart" height="190"></canvas>
          </div>
        </div>

        <div class="card">
          <div class="card-header">
            <span class="card-title"><i class="ph-fill ph-sparkle" style="color:var(--ai-green)"></i> ${t('Acadmix AI Copilot Suite', 'أدوات المساعد الذكي Acadmix AI')}</span>
            <span class="badge badge-teal">8 ${t('Tools', 'أدوات')}</span>
          </div>
          <div class="grid-4">
            ${copilotTools.map(tool => `
              <button class="copilot-card" onclick="window.AcadmixCopilot.${tool.fn}()">
                <span class="kpi-icon" style="background:${tool.bg};color:${tool.color}"><i class="ph-fill ${tool.icon}"></i></span>
                <strong style="font-size:14px">${t(tool.en, tool.ar)}</strong>
                <span style="font-size:12px;color:var(--text-muted)">${t(tool.descEn, tool.descAr)}</span>
              </button>
            `).join('')}
          </div>
        </div>
      </div>
    `;
  }

  function mountStudentCharts() {
    if (typeof Chart === 'undefined') return;
    const { Store, calcGpa, calcCompletedCredits, DegreePlan, t } = E();
    const p = Store.state.profile;
    const gpa = calcGpa(p.passedCoursesWithGrades);
    const done = calcCompletedCredits(p.passedCoursesWithGrades);
    const plan = new DegreePlan(p);
    const rem = plan.remaining(plan.passedSet);

    const gEl = document.getElementById('studentGpaChart');
    if (gEl) {
      new Chart(gEl, {
        type: 'line',
        data: {
          labels: ['Y1 S1', 'Y1 S2', 'Y2 S1', 'Y2 S2', t('Current', 'الحالي')],
          datasets: [{
            label: 'GPA',
            data: [Math.max(2.0, gpa - 0.25), Math.max(2.1, gpa - 0.14), Math.max(2.2, gpa - 0.08), Math.max(2.3, gpa - 0.03), gpa],
            borderColor: '#0D9488',
            backgroundColor: 'rgba(13, 148, 136, 0.12)',
            fill: true,
            tension: 0.35
          }]
        },
        options: { responsive: true, scales: { y: { min: 1.5, max: 4.0 } }, plugins: { legend: { display: false } } }
      });
    }

    const cEl = document.getElementById('studentCreditsChart');
    if (cEl) {
      new Chart(cEl, {
        type: 'doughnut',
        data: {
          labels: [t('Completed', 'منجز'), t('Current Term', 'الترم الحالي'), t('Remaining', 'متبقي')],
          datasets: [{
            data: [done, E().calcTermCredits(p.currentTermCourseCodes), Math.max(0, rem - E().calcTermCredits(p.currentTermCourseCodes))],
            backgroundColor: ['#1E3A8A', '#0D9488', '#CBD5E1']
          }]
        },
        options: { responsive: true }
      });
    }
  }

  // ==================== STUDENT TAB 2: RECOMMENDATIONS HUB ====================
  function renderHub() {
    const { Store, t, isAr, DegreePlan, calcTermCredits, getCreditLimits, findCourse } = E();
    const p = Store.state.profile;
    const plan = new DegreePlan(p);
    const passedSet = plan.passedSet;
    const earnedArr = plan.earned(passedSet);
    const termSet = new Set(p.currentTermCourseCodes);
    const termCredits = calcTermCredits(p.currentTermCourseCodes);
    const limits = getCreditLimits(p);
    const unlocksList = E().getNewlyUnlockedCourses(p);
    const groupLabels = [
      ['General Core', 'متطلبات عامة إجباري'],
      ['General Elective', 'متطلبات عامة اختياري'],
      ['College Core', 'متطلبات كلية إجباري'],
      ['College Elective', 'متطلبات كلية اختياري'],
      ['Major Core', 'التخصص الرئيسي إجباري'],
      ['Major Elective', 'التخصص الرئيسي اختياري'],
      ['Minor Core', 'التخصص الفرعي إجباري'],
      ['Minor Elective', 'التخصص الفرعي اختياري'],
      ['Free Elective', 'مقررات حرة']
    ];
    const { eligible: eligibleAll, designatedCodes, isSummer } = E().getEligibleTermCourses(p);
    let eligible = eligibleAll;
    if (hubFilter === 'designated') eligible = eligible.filter(c => designatedCodes && designatedCodes.has(c.code));
    if (hubFilter === 'carryover') eligible = eligible.filter(c => designatedCodes && !designatedCodes.has(c.code));
    if (hubFilter === 'selected') eligible = eligible.filter(c => termSet.has(c.code));
    if (hubSearch.trim()) {
      const q = hubSearch.trim().toLowerCase();
      eligible = eligible.filter(c => c.code.toLowerCase().includes(q) || c.nameEn.toLowerCase().includes(q) || c.nameAr.includes(q));
    }

    return `
      <div class="stack-16">
        <div class="card">
          <div class="card-header">
            <span class="card-title"><i class="ph-fill ph-lightbulb" style="color:var(--teal)"></i> ${t('Current Semester Plan & Advisor Submission', 'خطة الترم الحالي والإرسال للمرشد')}</span>
            <button class="btn btn-emerald btn-sm" onclick="window.AcadmixApp.submitPlanToAdvisor()">
              <i class="ph-fill ph-paper-plane-tilt"></i> ${t('Submit Plan to Advisor', 'إرسال الخطة للمرشد')}
            </button>
          </div>
          <div class="row-wrap" style="margin-bottom:10px">
            <span class="badge ${termCredits > limits.maxAllowed ? 'badge-red' : 'badge-teal'}">${termCredits} / ${limits.maxAllowed} ${t('Credit Hours', 'ساعة معتمدة')}</span>
            ${p.currentTermCourseCodes.map(code => {
              const c = findCourse(code);
              return `<span class="badge badge-blue mono">${c.code} (${c.credits}h) <button onclick="window.AcadmixApp.toggleTermCourse('${c.code}')" style="margin-inline-start:4px;font-weight:800">×</button></span>`;
            }).join('')}
          </div>
          ${unlocksList.length ? `
            <div style="font-size:12.5px;color:var(--teal-dark);font-weight:600">
              <i class="ph-fill ph-lock-open"></i> ${t('Completing these courses unlocks:', 'إتمام هذه المواد يفتح لك:')} <span class="mono">${unlocksList.slice(0, 8).join(', ')}</span>
            </div>
          ` : ''}
        </div>

        <div class="card">
          <div class="card-header">
            <span class="card-title"><i class="ph-fill ph-chart-bar-horizontal"></i> ${t('Official 144 C.H. Degree Plan Progress', 'تقدم الخطة الدراسية الرسمية (144 ساعة)')}</span>
          </div>
          <div class="grid-3">
            ${plan.targets.map((target, idx) => `
              <div style="padding:8px 0">
                <div style="display:flex;justify-content:space-between;font-size:12.5px;font-weight:700;margin-bottom:5px">
                  <span>${t(groupLabels[idx][0], groupLabels[idx][1])}</span>
                  <span class="mono">${earnedArr[idx]} / ${target}</span>
                </div>
                <div class="progress-track"><div class="progress-fill" style="width:${Math.round((earnedArr[idx] / target) * 100)}%"></div></div>
              </div>
            `).join('')}
          </div>
        </div>

        <div class="card">
          <div class="card-header">
            <span class="card-title"><i class="ph-fill ph-books"></i> ${t('Eligible Courses for Registration', 'المواد المتاحة للتسجيل')} (${eligible.length})</span>
            <input class="input" style="max-width:240px;padding:8px 12px" placeholder="${t('Search code or name...', 'ابحث بالكود أو الاسم...')}" value="${hubSearch}" oninput="window.AcadmixApp.setHubSearch(this.value)" />
          </div>
          <div style="font-size:12.5px;color:var(--text-muted);margin-bottom:10px">
            ${t(`Showing courses for <strong>${p.academicYear}</strong> • <strong>Semester ${p.currentSemesterNumber}</strong> • <strong>${p.majorDepartment}</strong> (with satisfied prerequisites)`,
                `عرض المواد المتاحة لـ <strong>${p.academicYear}</strong> • <strong>الترم ${p.currentSemesterNumber}</strong> • <strong>${p.majorDepartment}</strong> (المستوفاة متطلباتها)`)}
          </div>
          <div class="row-wrap" style="margin-bottom:14px">
            ${[
              ['all', 'All Eligible', 'كل المتاح'],
              ['designated', 'Current Term', 'مقررة للترم الحالي'],
              ['carryover', 'Earlier Terms', 'متبقية من فصول سابقة'],
              ['selected', 'Selected', 'المختارة']
            ].map(([k, en, ar]) => `
              <button class="btn btn-sm ${hubFilter === k ? 'btn-primary' : 'btn-outline'}" onclick="window.AcadmixApp.setHubFilter('${k}')">${t(en, ar)}</button>
            `).join('')}
          </div>
          <div class="stack-8">
            ${isSummer ? `<div class="alert alert-amber">${t('Summer offerings require an official published university schedule.', 'مواد الفصل الصيفي غير متاحة حتى يتم نشر الجدول الرسمي.')}</div>` : eligible.map(c => {
              const sel = termSet.has(c.code);
              const isDes = designatedCodes && designatedCodes.has(c.code);
              return `
                <div class="course-card ${sel ? 'selected' : ''}">
                  <div>
                    <div class="row-wrap">
                      <strong class="mono" style="color:var(--primary)">${c.code}</strong>
                      <span class="badge badge-muted">${c.credits} ${t('hrs', 'ساعات')}</span>
                      <span class="badge ${isDes ? 'badge-blue' : 'badge-amber'}">${isDes ? t('Current Term Plan', 'مقررة لسنتك وترمك') : t('Earlier Term', 'متبقية من فصل سابق')}</span>
                      <span class="badge badge-teal">${c.department}</span>
                    </div>
                    <div style="font-weight:700;margin-top:4px">${isAr() ? c.nameAr : c.nameEn}</div>
                    <div style="font-size:12px;color:var(--text-muted)">${t('Prerequisites:', 'المتطلبات:')} ${(c.prerequisites || []).join(', ') || t('None', 'لا يوجد')}</div>
                  </div>
                  <button class="btn ${sel ? 'btn-teal' : 'btn-outline'} btn-sm" onclick="window.AcadmixApp.toggleTermCourse('${c.code}')">
                    <i class="ph-fill ${sel ? 'ph-check-circle' : 'ph-plus-circle'}"></i> ${sel ? t('Added', 'مضافة') : t('Add', 'إضافة')}
                  </button>
                </div>
              `;
            }).join('')}
          </div>
        </div>
      </div>
    `;
  }

  // ==================== STUDENT TAB 3: ABOUT & Academix BYLAWS ====================
  function renderAbout() {
    const { t, GRADE_POINTS } = E();
    const team = [
      ['Hossam eldin khaled', 'Flutter development', 'تطوير تطبيق Flutter'],
      ['Mostafa Sayed', 'Academic analytics', 'تحليل البيانات الأكاديمية'],
      ['Salma Ebrahim', 'User experience and interface design', 'تصميم الواجهات وتجربة المستخدم'],
      ['Ahmed Mahmoud', 'Database and access control', 'قواعد البيانات وصلاحيات الوصول'],
      ['Esraa Ramadan', 'Registration and degree requirements', 'التسجيل ومتطلبات التخرج'],
      ['Ganna ahmed', 'Academic advising workflows', 'مسارات الإرشاد الأكاديمي'],
      ['Olga Gerges', 'Quality assurance and testing', 'ضمان الجودة واختبار التطبيق'],
      ['Abdelrhman omar', 'Integration and release builds', 'تكامل النظام وإعداد الإصدارات'],
      ['Lamar Hesham', 'Cloud and infrastructure', 'البنية التحتية والخدمات السحابية']
    ];

    return `
      <div class="stack-16">
        <div class="hero-banner">
          <div>
            <h2>${t('About Acadmix & Academix Bylaws', 'عن نظام Acadmix ولائحة الكلية')}</h2>
            <div class="hero-meta">
              <span>${t('Academic Performance Analysis & Decision Support System', 'نظام تحليل الأداء الأكاديمي ودعم القرار')}</span>
            </div>
          </div>
        </div>

        <div class="card">
          <div class="card-header"><span class="card-title"><i class="ph-fill ph-graduation-cap" style="color:var(--primary)"></i> ${t('Academic Supervision', 'الإشراف الأكاديمي')}</span></div>
          <div style="display:flex;align-items:center;gap:14px">
            <img src="assets/supervisor_avatar.jpg" alt="Dr. Ganna" width="56" height="56" style="border-radius:50%;object-fit:cover" />
            <div>
              <strong style="font-size:16px">Dr. Ganna</strong>
              <div style="font-size:13px;color:var(--text-muted)">${t('Project supervisor', 'المشرفة على المشروع')}</div>
            </div>
          </div>
        </div>

        <div class="card">
          <div class="card-header">
            <span class="card-title"><i class="ph-fill ph-users-three" style="color:var(--teal)"></i> ${t('Project Development Team', 'فريق تطوير المشروع')}</span>
            <span class="badge badge-blue">9 ${t('Members', 'أعضاء')}</span>
          </div>
          <div class="grid-3">
            ${team.map(([name, en, ar]) => {
              const initials = (name[0] + name.split(' ').pop()[0]).toUpperCase();
              return `
                <div class="course-card" style="justify-content:flex-start">
                  <span class="kpi-icon badge-blue mono" style="font-size:13px;font-weight:800">${initials}</span>
                  <div><strong>${name}</strong><div style="font-size:12px;color:var(--text-muted)">${t(en, ar)}</div></div>
                </div>
              `;
            }).join('')}
          </div>
        </div>

        <div class="grid-2">
          <div class="card">
            <div class="card-header"><span class="card-title"><i class="ph-fill ph-scales"></i> ${t('Academix Credit Hour Bylaws', 'ضوابط الساعات المعتمدة')}</span></div>
            <ul style="padding-inline-start:18px;font-size:13.5px;display:flex;flex-direction:column;gap:8px">
              <li><strong>${t('Total Graduation Credits:', 'إجمالي ساعات التخرج:')}</strong> 144 ${t('Credit Hours', 'ساعة معتمدة')}</li>
              <li><strong>${t('Regular Semester Load:', 'عبء الترم العادي:')}</strong> 6 – 19 ${t('Credit Hours (21 for Graduating)', 'ساعة (21 للخريجين)')}</li>
              <li><strong>${t('Summer Term Load:', 'عبء الفصل الصيفي:')}</strong> 1 – 9 ${t('Credit Hours (11 for Graduating)', 'ساعات (11 للخريجين)')}</li>
              <li><strong>${t('Minimum Passing GPA:', 'الحد الأدنى للتخرج:')}</strong> 2.00 / 4.00</li>
            </ul>
          </div>
          <div class="card">
            <div class="card-header"><span class="card-title"><i class="ph-fill ph-list-numbers"></i> ${t('Official GPA Grading Scale', 'جدول التقديرات والنقاط')}</span></div>
            <div class="row-wrap">
              ${Object.entries(GRADE_POINTS).map(([g, pts]) => `
                <span class="badge badge-blue mono" style="padding:6px 12px;font-size:13px">${g} = ${pts.toFixed(1)}</span>
              `).join('')}
            </div>
          </div>
        </div>
      </div>
    `;
  }

  // ==================== STUDENT TAB 4: PROFILE & SETTINGS ====================
  function renderProfile() {
    const { Store, t, isAr, calcGpa, calcCompletedCredits, getStanding } = E();
    const p = Store.state.profile;
    const gpa = calcGpa(p.passedCoursesWithGrades);
    const done = calcCompletedCredits(p.passedCoursesWithGrades);

    return `
      <div class="stack-16">
        <div class="student-id-card">
          <div style="display:flex;justify-content:space-between;align-items:flex-start;gap:16px;flex-wrap:wrap">
            <div>
              <div style="font-size:12px;letter-spacing:1px;opacity:0.8;text-transform:uppercase">${t('Academix Digital Student ID', 'البطاقة الجامعية الرقمية - Academix')}</div>
              <h2 style="font-size:24px;font-weight:800;margin:6px 0">${p.studentName}</h2>
              <div class="mono" style="font-size:14px;opacity:0.9">${p.studentId} • ${p.studentEmail}</div>
              <div style="margin-top:12px;display:flex;gap:8px;flex-wrap:wrap">
                <span class="badge" style="background:rgba(255,255,255,0.16);color:#fff">${p.majorDepartment} / ${p.minorDepartment}</span>
                <span class="badge" style="background:rgba(16,185,129,0.25);color:#A7F3D0">GPA ${gpa.toFixed(2)} (${getStanding(gpa, isAr())})</span>
                <span class="badge" style="background:rgba(255,255,255,0.16);color:#fff">${done} / 144 ${t('Credits', 'ساعة')}</span>
              </div>
            </div>
            <div style="background:#fff;color:#0F255C;padding:10px 14px;border-radius:14px;text-align:center">
              <i class="ph-fill ph-qr-code" style="font-size:48px"></i>
              <div class="mono" style="font-size:10px;font-weight:700">${p.studentId}</div>
            </div>
          </div>
        </div>

        <div class="grid-2">
          <div class="card stack-12">
            <span class="card-title"><i class="ph-fill ph-gear"></i> ${t('Academic & App Settings', 'إعدادات الحساب والتطبيق')}</span>
            <button class="btn btn-outline btn-block" onclick="window.AcadmixApp.openSetupWizard()"><i class="ph ph-pencil-simple"></i> ${t('Edit Academic Profile & Grades', 'تعديل البيانات والمواد المجتازة')}</button>
            <button class="btn btn-outline btn-block" onclick="window.AcadmixApp.openTranscriptModal()"><i class="ph ph-scroll"></i> ${t('View Official Transcript (PDF)', 'عرض السجل الأكاديمي الرسمي')}</button>
            <button class="btn btn-outline btn-block" onclick="window.AcadmixApp.toggleLang()"><i class="ph ph-translate"></i> ${t('Switch to Arabic (العربية)', 'التبديل إلى الإنجليزية (English)')}</button>
            <button class="btn btn-outline btn-block" onclick="window.AcadmixApp.toggleDark()"><i class="ph ph-moon"></i> ${t('Toggle Dark / Light Mode', 'تبديل الوضع الليلي / النهاري')}</button>
          </div>
          <div class="card stack-12">
            <span class="card-title"><i class="ph-fill ph-shield-check"></i> ${t('Session & Demo Controls', 'إدارة الجلسة والبيانات')}</span>
            <p style="font-size:13px;color:var(--text-muted)">${t('Academic Advisor:', 'المرشد الأكاديمي:')} <strong>${p.academicAdvisor}</strong></p>
            <button class="btn btn-outline btn-block" onclick="window.AcadmixApp.resetDemo()"><i class="ph ph-arrows-clockwise"></i> ${t('Reset Demo Data', 'إعادة ضبط البيانات التجريبية')}</button>
            <button class="btn btn-danger btn-block" onclick="window.AcadmixApp.signOut()"><i class="ph ph-sign-out"></i> ${t('Sign Out', 'تسجيل الخروج')}</button>
          </div>
        </div>
      </div>
    `;
  }

  // ==================== MODALS: TIMETABLE, CALENDAR, PETITIONS, TRANSCRIPT, NOTIFICATIONS ====================
  function openTimetableModal() {
    const { Store, t, findCourse, isAr } = E();
    const rows = (Store.state.timetable || []).map(s => {
      const c = findCourse(s.code);
      return `<tr><td class="mono"><strong>${s.code}</strong></td><td>${isAr() ? c.nameAr : c.nameEn}</td><td>${s.day}</td><td class="mono">${s.time}</td><td>${s.room}</td><td><span class="badge badge-teal">${s.type}</span></td></tr>`;
    }).join('');
    C().openModal(
      `<i class="ph-fill ph-calendar-blank"></i> ${t('Weekly Lecture & Lab Timetable', 'الجدول الدراسي الأسبوعي')}`,
      `<div class="table-wrap"><table class="data-table"><thead><tr><th>${t('Code', 'الكود')}</th><th>${t('Course', 'المادة')}</th><th>${t('Day', 'اليوم')}</th><th>${t('Time', 'الوقت')}</th><th>${t('Room', 'القاعة')}</th><th>${t('Type', 'النوع')}</th></tr></thead><tbody>${rows}</tbody></table></div>`,
      `<button class="btn btn-outline" onclick="window.print()"><i class="ph ph-printer"></i> ${t('Print Timetable', 'طباعة الجدول')}</button>`,
      true
    );
  }

  function openCalendarModal() {
    const { t } = E();
    const events = [
      ['Dec 18, 2026', 'Add / Drop & Advisor Approval Deadline', 'آخر موعد للحذف والإضافة واعتماد المرشد', 'badge-amber'],
      ['Dec 28, 2026', 'Final Coursework & Attendance Lock', 'إغلاق درجات أعمال السنة ونسب الحضور', 'badge-blue'],
      ['Jan 09, 2027', 'Final Examinations Begin', 'بدء امتحانات نهاية الفصل الدراسي', 'badge-red'],
      ['Jan 28, 2027', 'Official GPA & Transcript Release', 'إعلان النتائج والمعدل التراكمي الرسمي', 'badge-green']
    ];
    C().openModal(
      `<i class="ph-fill ph-calendar-check"></i> ${t('Academic Calendar', 'التقويم الأكاديمي')}`,
      `<div class="stack-8">${events.map(([d, en, ar, cls]) => `<div class="course-card"><strong>${t(en, ar)}</strong><span class="badge ${cls} mono">${d}</span></div>`).join('')}</div>`
    );
  }

  function openPetitionsModal() {
    const { Store, t, toast } = E();
    const mine = (Store.state.petitions || []).filter(x => x.studentId === Store.state.profile.studentId);
    C().openModal(
      `<i class="ph-fill ph-file-text"></i> ${t('Academic Petitions', 'الالتماسات الأكاديمية')}`,
      `
        <div class="stack-16">
          <form onsubmit="window.AcadmixApp.submitPetition(event)" class="card stack-12" style="background:var(--surface-2)">
            <div class="field"><label>${t('Petition Type', 'نوع الالتماس')}</label>
              <select id="petType" class="select">
                <option value="Credit Overload">${t('Credit Overload (21 hrs)', 'زيادة الحد الأقصى للساعات (21 ساعة)')}</option>
                <option value="Course Substitution">${t('Course Substitution', 'معادلة / استبدال مادة')}</option>
                <option value="Excuse Absence">${t('Medical / Absence Excuse', 'عذر غياب رسمي')}</option>
              </select>
            </div>
            <div class="field"><label>${t('Details & Justification', 'التفاصيل والمبررات')}</label>
              <textarea id="petDetails" class="textarea" rows="2" required placeholder="${t('Write your request details...', 'اكتب تفاصيل الالتماس...')}"></textarea>
            </div>
            <button type="submit" class="btn btn-primary btn-sm">${t('Submit Petition', 'إرسال الالتماس')}</button>
          </form>
          <div class="stack-8">
            ${mine.map(pt => `<div class="course-card"><div><strong>${pt.type}</strong><div style="font-size:12px;color:var(--text-muted)">${pt.details}</div></div><span class="badge ${pt.status === 'Approved' ? 'badge-green' : pt.status === 'Rejected' ? 'badge-red' : 'badge-amber'}">${pt.status}</span></div>`).join('')}
          </div>
        </div>
      `
    );
    window.AcadmixApp.submitPetition = (ev) => {
      ev.preventDefault();
      Store.state.petitions.unshift({
        id: 'p_' + Date.now(),
        studentId: Store.state.profile.studentId,
        studentName: Store.state.profile.studentName,
        type: document.getElementById('petType').value,
        details: document.getElementById('petDetails').value.trim(),
        status: 'Pending',
        date: new Date().toISOString().slice(0, 10)
      });
      Store.emit();
      toast(t('Petition submitted!', 'تم إرسال الالتماس بنجاح!'));
      openPetitionsModal();
    };
  }

  function openTranscriptModal() {
    const { Store, t, findCourse, isAr, calcGpa, calcCompletedCredits, GRADE_POINTS } = E();
    const p = Store.state.profile;
    const rows = Object.entries(p.passedCoursesWithGrades || {}).map(([code, g]) => {
      const c = findCourse(code);
      return `<tr><td class="mono"><strong>${code}</strong></td><td>${isAr() ? c.nameAr : c.nameEn}</td><td>${c.credits}</td><td><strong>${g}</strong></td><td class="mono">${(GRADE_POINTS[g] ?? 0).toFixed(1)}</td></tr>`;
    }).join('');
    C().openModal(
      `<i class="ph-fill ph-scroll"></i> ${t('Official Academic Transcript', 'السجل الأكاديمي الرسمي')}`,
      `
        <div class="stack-12">
          <div style="display:flex;justify-content:space-between;flex-wrap:wrap;gap:8px;padding-bottom:10px;border-bottom:1px solid var(--border)">
            <div><strong>${p.studentName}</strong> (<span class="mono">${p.studentId}</span>) — ${p.degreeProgram}</div>
            <div><strong>GPA: ${calcGpa(p.passedCoursesWithGrades).toFixed(2)}</strong> • ${calcCompletedCredits(p.passedCoursesWithGrades)} ${t('Credits', 'ساعة')}</div>
          </div>
          <div class="table-wrap"><table class="data-table"><thead><tr><th>${t('Code', 'الكود')}</th><th>${t('Course', 'المادة')}</th><th>${t('Credits', 'الساعات')}</th><th>${t('Grade', 'التقدير')}</th><th>${t('Points', 'النقاط')}</th></tr></thead><tbody>${rows}</tbody></table></div>
        </div>
      `,
      `<button class="btn btn-primary" onclick="window.print()"><i class="ph ph-printer"></i> ${t('Print / Save PDF', 'طباعة / حفظ PDF')}</button>`,
      true
    );
  }

  function openNotificationsModal() {
    const { Store, t, isAr } = E();
    const list = Store.state.notifications || [];
    list.forEach(n => { n.read = true; });
    Store.save();
    C().openModal(
      `<i class="ph-fill ph-bell"></i> ${t('Notifications', 'الإشعارات')}`,
      `<div class="stack-8">${list.map(n => `<div class="card" style="padding:12px"><div style="display:flex;justify-content:space-between"><strong>${isAr() ? n.titleAr : n.titleEn}</strong><span style="font-size:11.5px;color:var(--text-muted)">${n.time}</span></div><p style="font-size:13px;color:var(--text-muted);margin-top:4px">${isAr() ? n.bodyAr : n.bodyEn}</p></div>`).join('')}</div>`
    );
  }

  // ==================== APP SHELL & ROUTER ====================
  function render() {
    applyThemeAndDir();
    const { Store, t, isAr } = E();
    const root = document.getElementById('app');
    const st = Store.state;

    if (!st.role || st.route === 'signin') {
      root.innerHTML = renderSignIn();
      return;
    }

    if (st.role === 'Student' && (!st.profile.hasCompletedSetup || st.route === 'setup')) {
      root.innerHTML = renderSetupWizard();
      return;
    }

    const unread = (st.notifications || []).filter(n => !n.read).length;
    const isStaff = st.role === 'Advisor' || st.role === 'Admin';
    const tabs = st.role === 'Advisor'
      ? [['advisor', 'ph-chalkboard-teacher', 'Advisor Portal', 'بوابة المرشد'], ['about', 'ph-info', 'Bylaws', 'اللائحة']]
      : st.role === 'Admin'
        ? [['admin', 'ph-buildings', 'Admin DSS', 'بوابة الإدارة'], ['about', 'ph-info', 'Bylaws', 'اللائحة']]
        : [
            ['analytics', 'ph-chart-line-up', 'Analytics', 'لوحة الطالب'],
            ['hub', 'ph-lightbulb', 'Course Hub', 'تسجيل المواد'],
            ['about', 'ph-info', 'About', 'عن النظام'],
            ['profile', 'ph-user', 'Profile', 'الملف الشخصي']
          ];

    let bodyHtml = '';
    if (st.route === 'advisor') bodyHtml = P().renderAdvisorPortal();
    else if (st.route === 'admin') bodyHtml = P().renderAdminPortal();
    else if (st.route === 'hub') bodyHtml = renderHub();
    else if (st.route === 'about') bodyHtml = renderAbout();
    else if (st.route === 'profile') bodyHtml = renderProfile();
    else bodyHtml = renderAnalytics();

    const activeTab = tabs.find(tb => tb[0] === st.route) || tabs[0];

    root.innerHTML = `
      <div class="app-shell">
        <aside class="nav-rail">
          <div class="rail-brand">
            ${logoSvg(36)}
            <div>
              <div class="rail-brand-title">Acadmix</div>
              <div class="rail-brand-sub">${st.role} Portal</div>
            </div>
          </div>
          <nav class="rail-nav">
            ${tabs.map(([id, icon, en, ar]) => `
              <button class="rail-item ${st.route === id ? 'active' : ''}" onclick="window.AcadmixApp.navigate('${id}')">
                <i class="ph-fill ${icon}"></i>
                <span>${t(en, ar)}</span>
              </button>
            `).join('')}
          </nav>
          <div class="rail-footer">
            <a href="index.html" class="btn btn-outline btn-sm" style="text-decoration:none"><i class="ph ph-house"></i> ${t('Website Home', 'الرئيسية للموقع')}</a>
            <button class="btn btn-outline btn-sm" onclick="window.AcadmixApp.signOut()"><i class="ph ph-sign-out"></i> ${t('Sign Out', 'خروج')}</button>
          </div>
        </aside>

        <div class="main-area">
          <header class="topbar">
            <div class="topbar-left">
              <div class="topbar-mobile-brand">${logoSvg(28)}<span>Acadmix</span></div>
              <div class="topbar-title">${t(activeTab[2], activeTab[3])}</div>
            </div>
            <div class="topbar-actions">
              ${!isStaff ? `<button class="icon-btn" onclick="window.AcadmixApp.openNotificationsModal()" title="Notifications"><i class="ph ph-bell"></i>${unread ? '<span class="notif-dot"></span>' : ''}</button>` : ''}
              <button class="icon-btn" onclick="window.AcadmixApp.toggleDark()" title="Dark Mode"><i class="ph ${st.dark ? 'ph-sun' : 'ph-moon'}"></i></button>
              <button class="lang-pill" onclick="window.AcadmixApp.toggleLang()"><i class="ph ph-translate"></i> ${isAr() ? 'EN' : 'عربي'}</button>
            </div>
          </header>

          <main class="content-wrap">${bodyHtml}</main>
        </div>

        <nav class="bottom-nav">
          ${tabs.map(([id, icon, en, ar]) => `
            <button class="bottom-nav-item ${st.route === id ? 'active' : ''}" onclick="window.AcadmixApp.navigate('${id}')">
              <i class="ph-fill ${icon}"></i>
              <span>${t(en, ar)}</span>
            </button>
          `).join('')}
        </nav>
      </div>
    `;

    if (st.route === 'analytics') mountStudentCharts();
    if (st.route === 'admin') P().mountAdminCharts();
  }

  // ==================== ACTIONS ====================
  window.AcadmixApp = {
    toggleLang,
    toggleDark,
    navigate(route) {
      E().Store.state.route = route;
      E().Store.emit();
    },
    setAuthRole(r) {
      selectedAuthRole = r;
      if (r !== 'Student') isSignUpMode = false;
      render();
    },
    toggleSignUp() {
      isSignUpMode = !isSignUpMode;
      render();
    },
    handleSignIn(ev) {
      ev.preventDefault();
      const { Store, toast, t } = E();
      Store.state.role = selectedAuthRole;
      if (selectedAuthRole === 'Student') {
        if (isSignUpMode) {
          Store.state.profile.studentName = document.getElementById('authName')?.value.trim() || Store.state.profile.studentName;
          Store.state.profile.studentId = document.getElementById('authSid')?.value.trim() || Store.state.profile.studentId;
          Store.state.profile.hasCompletedSetup = false;
          setupStep = 1;
          Store.state.route = 'setup';
        } else {
          Store.state.route = Store.state.profile.hasCompletedSetup ? 'analytics' : 'setup';
        }
      } else if (selectedAuthRole === 'Advisor') {
        Store.state.route = 'advisor';
      } else {
        Store.state.route = 'admin';
      }
      Store.emit();
      toast(t('Signed in successfully!', 'تم تسجيل الدخول بنجاح!'));
    },
    quickDemo(role) {
      const { Store } = E();
      Store.state.role = role;
      Store.state.route = role === 'Advisor' ? 'advisor' : role === 'Admin' ? 'admin' : 'analytics';
      Store.emit();
    },
    signOut() {
      if (window.AcadmixAuth) window.AcadmixAuth.logout();
      else {
        const { Store } = E();
        Store.state.role = null;
        Store.state.route = 'signin';
        Store.emit();
      }
      E().toast(E().t('Signed out successfully.', 'تم تسجيل الخروج بنجاح.'));
      setTimeout(() => { window.location.href = 'signin.html'; }, 350);
    },
    resetDemo() {
      const { Store, toast, t } = E();
      Store.reset();
      Store.state.role = 'Student';
      Store.state.route = 'analytics';
      Store.emit();
      toast(t('Demo data restored!', 'تم استعادة البيانات التجريبية!'));
    },
    openSetupWizard() {
      setupStep = 1;
      E().Store.state.route = 'setup';
      E().Store.emit();
    },
    wizPrev() {
      if (setupStep > 1) { setupStep--; render(); }
    },
    wizNext() {
      const { Store, toast, t } = E();
      const p = Store.state.profile;
      if (setupStep === 1) {
        p.studentName = document.getElementById('wizName').value.trim() || p.studentName;
        p.studentId = document.getElementById('wizId').value.trim() || p.studentId;
        p.academicAdvisor = document.getElementById('wizAdv').value.trim() || p.academicAdvisor;
      } else if (setupStep === 2) {
        p.academicYear = document.getElementById('wizYear').value;
        p.currentSemesterNumber = Number(document.getElementById('wizSem').value);
        p.majorDepartment = document.getElementById('wizMajor').value;
        p.minorDepartment = document.getElementById('wizMinor').value;
        p.isGraduating = document.getElementById('wizGrad').checked;
        E().reconcileTermCourses(p);
      }
      if (setupStep < 4) {
        setupStep++;
        Store.emit();
      } else {
        p.hasCompletedSetup = true;
        Store.state.route = 'analytics';
        Store.emit();
        toast(t('Academic profile saved!', 'تم حفظ ملفك الأكاديمي!'));
      }
    },
    setPassedGrade(code, grade) {
      const { Store, reconcileTermCourses } = E();
      if (!grade) delete Store.state.profile.passedCoursesWithGrades[code];
      else Store.state.profile.passedCoursesWithGrades[code] = grade;
      reconcileTermCourses(Store.state.profile);
      Store.emit();
    },
    passAllEarlier() {
      const { Store, getNumericYearLevel, getPreviousExpectedCourses, reconcileTermCourses, toast, t } = E();
      const p = Store.state.profile;
      const yNum = getNumericYearLevel(p.academicYear);
      for (const c of getPreviousExpectedCourses(yNum, p.currentSemesterNumber, p.majorDepartment)) {
        if (!p.passedCoursesWithGrades[c.code]) p.passedCoursesWithGrades[c.code] = 'B+';
      }
      reconcileTermCourses(p);
      Store.emit();
      toast(t('Marked all earlier courses as passed (B+).', 'تم تسجيل اجتياز جميع المواد السابقة بتقدير B+.'));
    },
    toggleTermCourse(code) {
      const { Store, calcTermCredits, getCreditLimits, findCourse, toast, t } = E();
      const p = Store.state.profile;
      const idx = p.currentTermCourseCodes.indexOf(code);
      if (idx >= 0) {
        p.currentTermCourseCodes.splice(idx, 1);
      } else {
        const limits = getCreditLimits(p);
        const nextCredits = calcTermCredits(p.currentTermCourseCodes) + findCourse(code).credits;
        if (nextCredits > limits.maxAllowed) {
          toast(t(`Exceeds ${limits.maxAllowed} credit hour limit!`, `تجاوزت الحد الأقصى (${limits.maxAllowed} ساعة)!`));
          return;
        }
        p.currentTermCourseCodes.push(code);
      }
      Store.emit();
    },
    submitPlanToAdvisor() {
      const { Store, toast, t } = E();
      Store.state.advisorReview = { status: 'pending', note: '', reviewCourse: '', replacementCourse: '' };
      const st = Store.state.studentsDirectory.find(s => s.id === Store.state.profile.studentId);
      if (st) {
        st.status = 'pending';
        st.currentCourses = [...Store.state.profile.currentTermCourseCodes];
      }
      Store.emit();
      toast(t('Semester plan submitted to your advisor!', 'تم إرسال خطة الترم للمرشد الأكاديمي!'));
    },
    setHubFilter(f) { hubFilter = f; render(); },
    setHubSearch(s) { hubSearch = s; render(); },
    openTimetableModal,
    openCalendarModal,
    openPetitionsModal,
    openTranscriptModal,
    openNotificationsModal
  };

  window.addEventListener('DOMContentLoaded', async () => {
    const defRole = document.body.dataset.defaultRole;
    const defRoute = document.body.dataset.defaultRoute;
    if (defRole && defRoute && window.AcadmixAuth) {
      const authCheck = window.AcadmixAuth.requireAuth(defRole);
      if (!authCheck.ok) {
        window.location.href = 'signin.html';
        return;
      }
      const validOnServer = await window.AcadmixAuth.hydrateFromServer();
      if (!validOnServer && (location.protocol === 'http:' || location.protocol === 'https:')) {
        window.location.href = 'signin.html';
        return;
      }
      if (E().Store.state.route !== 'setup') {
        E().Store.state.role = authCheck.session.role;
        E().Store.state.route = defRoute;
      }
    }
    E().Store.subscribe(render);
    render();
  });
})();
