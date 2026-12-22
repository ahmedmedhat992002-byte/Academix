// Acadmix Core Engine: Bylaws, GPA, DegreePlan, Localization, and Persistent Store

(function () {
  const STORAGE_KEY = 'acadmix_web_state_v1';

  const GRADE_POINTS = {
    'A+': 4.0, 'A': 3.7, 'B+': 3.3, 'B': 3.0,
    'C+': 2.7, 'C': 2.4, 'D+': 2.2, 'D': 2.0, 'F': 0.0
  };
  const PASSING_GRADES = new Set(['A+', 'A', 'B+', 'B', 'C+', 'C', 'D+', 'D']);

  const SEMESTER_1_CODES = new Set([
    'HUM101', 'HUM102', 'MIS101', 'MGT101', 'ACC101', 'BUS102',
    'ACC201', 'ECN102', 'MGT102', 'MIS201', 'HUM202', 'FIN201',
    'MIS302', 'MIS303', 'MKT302', 'MKT304', 'ACC301', 'ACC302', 'FIN301', 'FIN302', 'ECM301', 'ECM302', 'MGT301', 'MGT302',
    'MIS401', 'MIS402', 'MKT401', 'ACC401', 'FIN401', 'ECM401', 'MGT405', 'PRJ401'
  ]);
  const SEMESTER_2_CODES = new Set([
    'HUM103', 'ACC102', 'ECN101', 'MKT201', 'HUM201', 'BUS201',
    'MGT201', 'MGT202', 'BUS202', 'MIS301', 'ACC204', 'BUS203',
    'MIS304', 'MIS306', 'MIS307', 'MIS305', 'MKT303', 'MKT305', 'MKT306', 'ACC306', 'ACC303', 'ACC305', 'ACC304',
    'FIN305', 'FIN306', 'FIN303', 'FIN304', 'ECM303', 'ECM304', 'ECM305',
    'MIS404', 'MIS403', 'MKT404', 'ACC402', 'FIN402', 'MGT406', 'PRJ402'
  ]);

  function getCourseYearLevel(code) {
    const m = String(code).match(/\d/);
    if (m) {
      const d = parseInt(m[0], 10);
      if (d >= 1 && d <= 4) return d;
    }
    return 1;
  }

  function getCourseSemester(code) {
    if (SEMESTER_1_CODES.has(code)) return 1;
    if (SEMESTER_2_CODES.has(code)) return 2;
    const m = String(code).match(/\d{3}/);
    if (m) {
      const last = parseInt(m[0][2], 10) || 1;
      return last % 2 === 1 ? 1 : 2;
    }
    return 1;
  }

  function getCourseNature(c) {
    if (c.code.startsWith('MIS') || c.code.startsWith('ECM') || (c.labHours || 0) > 0) return 'practical';
    if (c.code.startsWith('BUS') || c.code.startsWith('ACC') || c.code.startsWith('FIN') || c.code.startsWith('ECN')) return 'quantitative';
    return 'theoretical';
  }

  function findCourse(code) {
    return (window.ACADEMIX_COURSES || []).find(c => c.code === code) || {
      code, nameEn: code, nameAr: code, credits: 3, category: 'Major', department: 'MIS',
      isMandatory: true, prerequisites: [], lectureHours: 3, exerciseHours: 1, labHours: 0
    };
  }

  function calcGpa(passedMap) {
    const entries = Object.entries(passedMap || {});
    if (!entries.length) return 0.0;
    let pts = 0, creds = 0;
    for (const [code, grade] of entries) {
      const c = findCourse(code);
      pts += (GRADE_POINTS[grade] ?? 0) * c.credits;
      creds += c.credits;
    }
    return creds ? Number((pts / creds).toFixed(2)) : 0.0;
  }

  function calcCompletedCredits(passedMap) {
    let sum = 0;
    for (const [code, grade] of Object.entries(passedMap || {})) {
      if (grade === 'F') continue;
      sum += findCourse(code).credits;
    }
    return sum;
  }

  function calcTermCredits(codes) {
    return (codes || []).reduce((acc, code) => acc + findCourse(code).credits, 0);
  }

  function getStanding(gpa, isAr) {
    if (gpa >= 3.7) return isAr ? 'ممتاز مع مرتبة الشرف' : 'Excellent (Honors)';
    if (gpa >= 3.3) return isAr ? 'ممتاز' : 'Excellent';
    if (gpa >= 3.0) return isAr ? 'جيد جداً' : 'Very Good';
    if (gpa >= 2.4) return isAr ? 'جيد' : 'Good';
    if (gpa >= 2.0) return isAr ? 'مقبول' : 'Pass';
    return isAr ? 'تحت الملاحظة الأكاديمية' : 'Academic Probation';
  }

  function getCreditLimits(profile) {
    const isSummer = Number(profile.currentSemesterNumber) === 3;
    const regularLimit = isSummer ? 9 : 19;
    const graduationLimit = isSummer ? 11 : 21;
    const minCredits = isSummer ? 1 : 6;
    const maxAllowed = profile.isGraduating ? graduationLimit : regularLimit;
    return { isSummer, regularLimit, graduationLimit, minCredits, maxAllowed };
  }

  function getNumericYearLevel(academicYear) {
    const y = String(academicYear || '').toLowerCase();
    if (y.includes('1') || y.includes('freshman')) return 1;
    if (y.includes('2') || y.includes('sophomore')) return 2;
    if (y.includes('3') || y.includes('junior')) return 3;
    return 4;
  }

  function getCoursesForSemester(year, semester, major) {
    if (Number(semester) === 3) return [];
    let codes = [];
    if (year === 1 && semester === 1) {
      codes = ['HUM101', 'HUM102', 'MIS101', 'MGT101', 'ACC101', 'BUS102'];
    } else if (year === 1 && semester === 2) {
      codes = ['HUM103', 'HUM201', 'ACC102', 'ECN101', 'MKT201', 'BUS201'];
    } else if (year === 2 && semester === 1) {
      codes = ['MIS201', 'HUM202', 'ACC201', 'MGT102', 'ECN102', 'FIN201'];
    } else if (year === 2 && semester === 2) {
      codes = ['MGT201', 'MGT202', 'ACC404', 'ECN201', 'MIS301', 'BUS202'];
    } else if (year === 3 && semester === 1) {
      const map = {
        'E-Commerce': ['ECM301', 'ECM302', 'MIS102', 'BUS401', 'ACC304'],
        Management: ['MGT301', 'MGT302', 'ECM301', 'MKT301', 'BUS401'],
        Marketing: ['MKT302', 'MKT304', 'ECM301', 'MKT307', 'BUS401'],
        Accounting: ['ACC301', 'ACC302', 'ACC303', 'ACC304', 'BUS401'],
        Finance: ['FIN301', 'FIN302', 'FIN307', 'MKT307', 'BUS401'],
        MIS: ['MIS302', 'MIS303', 'MIS304', 'BUS401', 'ECM301', 'BUS204']
      };
      codes = map[major] || map.MIS;
    } else if (year === 3 && semester === 2) {
      const map = {
        'E-Commerce': ['ECM303', 'ECM304', 'ECM305', 'MKT305', 'MIS103'],
        Management: ['MGT304', 'MGT303', 'FIN303', 'MIS304', 'BUS301'],
        Marketing: ['MKT303', 'MKT305', 'MKT306', 'MKT309', 'BUS301'],
        Accounting: ['ACC306', 'ACC305', 'ACC307', 'ACC309', 'BUS301'],
        Finance: ['FIN305', 'FIN306', 'FIN304', 'FIN308', 'BUS301'],
        MIS: ['MIS306', 'MIS307', 'MIS305', 'MKT402', 'MIS309']
      };
      codes = map[major] || map.MIS;
    } else if (year === 4 && semester === 1) {
      const map = {
        'E-Commerce': ['PRJ401', 'ECM401', 'MKT403', 'MIS104', 'BUS301', 'MGT405'],
        Management: ['PRJ401', 'MGT405', 'MGT401', 'MGT403', 'ECN301', 'MGT402'],
        Marketing: ['PRJ401', 'MKT401', 'MKT403', 'MKT308', 'MGT405', 'ECN301'],
        Accounting: ['PRJ401', 'ACC401', 'ACC405', 'ACC403', 'ACC310', 'MGT405'],
        Finance: ['PRJ401', 'FIN401', 'FIN403', 'MGT405', 'ECN301', 'BUS203'],
        MIS: ['PRJ401', 'MIS401', 'MIS402', 'MIS403', 'ECM401', 'BUS301']
      };
      codes = map[major] || map.MIS;
    } else {
      const map = {
        'E-Commerce': ['PRJ402', 'MGT406', 'ECM306', 'ECN301', 'MGT404'],
        Management: ['PRJ402', 'MGT406', 'MGT404', 'MGT306', 'MKT402'],
        Marketing: ['PRJ402', 'MKT404', 'MGT406', 'MGT404', 'ACC404'],
        Accounting: ['PRJ402', 'ACC402', 'ACC406', 'MGT406', 'ECN301'],
        Finance: ['PRJ402', 'FIN402', 'FIN404', 'MGT406', 'ACC405'],
        MIS: ['PRJ402', 'MGT406', 'MGT405', 'MIS404', 'MIS308']
      };
      codes = map[major] || map.MIS;
    }
    return codes.map(findCourse);
  }

  function getPreviousExpectedCourses(currentYear, currentSemester, major) {
    const result = [];
    const seen = new Set();
    const addTerm = (y, s) => {
      for (const c of getCoursesForSemester(y, s, major)) {
        if (!seen.has(c.code)) {
          seen.add(c.code);
          result.push(c);
        }
      }
    };
    if (Number(currentSemester) === 3) { addTerm(currentYear, 1); addTerm(currentYear, 2); }
    if (currentYear === 1) {
      if (currentSemester === 2) addTerm(1, 1);
    } else if (currentYear === 2) {
      addTerm(1, 1); addTerm(1, 2);
      if (currentSemester === 2) addTerm(2, 1);
    } else if (currentYear === 3) {
      addTerm(1, 1); addTerm(1, 2); addTerm(2, 1); addTerm(2, 2);
      if (currentSemester === 2) addTerm(3, 1);
    } else if (currentYear >= 4) {
      addTerm(1, 1); addTerm(1, 2); addTerm(2, 1); addTerm(2, 2); addTerm(3, 1); addTerm(3, 2);
      if (currentSemester === 2) addTerm(4, 1);
    }
    return result;
  }

  function getEligibleTermCourses(profile) {
    const year = getNumericYearLevel(profile.academicYear);
    const sem = Number(profile.currentSemesterNumber) || 1;
    const major = profile.majorDepartment || 'MIS';
    const isSummer = sem === 3;
    if (isSummer) return { isSummer: true, designated: [], carryOver: [], eligible: [] };

    const passed = new Set(
      Object.entries(profile.passedCoursesWithGrades || {})
        .filter(([, g]) => PASSING_GRADES.has(g))
        .map(([k]) => k)
    );
    const hasPassed = (code) => passed.has(code);
    const meetsPrereqs = (c) => (c.prerequisites || []).every(hasPassed);

    const prev = getPreviousExpectedCourses(year, sem, major);
    const carryOver = prev.filter(c => !hasPassed(c.code));
    const designated = getCoursesForSemester(year, sem, major);
    const designatedCodes = new Set(designated.map(c => c.code));

    const map = new Map();
    for (const c of [...carryOver, ...designated]) {
      if (!hasPassed(c.code) && meetsPrereqs(c)) {
        map.set(c.code, c);
      }
    }
    return {
      isSummer: false,
      designatedCodes,
      designated,
      carryOver,
      eligible: Array.from(map.values())
    };
  }

  function getNewlyUnlockedCourses(profile) {
    const major = profile.majorDepartment || 'MIS';
    const passed = new Set(
      Object.entries(profile.passedCoursesWithGrades || {})
        .filter(([, g]) => PASSING_GRADES.has(g))
        .map(([k]) => k)
    );
    const selection = new Set(profile.currentTermCourseCodes || []);
    const unlocked = new Set();
    for (let y = 1; y <= 4; y++) {
      for (let s = 1; s <= 2; s++) {
        for (const c of getCoursesForSemester(y, s, major)) {
          if (passed.has(c.code) || selection.has(c.code)) continue;
          const prereqs = c.prerequisites || [];
          const metBefore = prereqs.every(p => passed.has(p));
          const metAfter = prereqs.every(p => passed.has(p) || selection.has(p));
          if (!metBefore && metAfter) unlocked.add(c.code);
        }
      }
    }
    return Array.from(unlocked).sort();
  }

  function reconcileTermCourses(profile) {
    const { eligible } = getEligibleTermCourses(profile);
    const allowed = new Set(eligible.map(c => c.code));
    profile.currentTermCourseCodes = (profile.currentTermCourseCodes || []).filter(code => allowed.has(code));
  }

  // Exact port of lib/features/academic_copilot/degree_plan.dart
  class DegreePlan {
    constructor(profile) {
      this.profile = profile;
      this.targets = [15, 10, 56, 6, 24, 12, 9, 6, 6]; // Total 144 C.H.
      this.minorCore = {
        MIS: new Set(['MIS302', 'MIS303', 'MIS402']),
        BIS: new Set(['BIS302', 'BIS303', 'BIS402']),
        Accounting: new Set(['ACC302', 'ACC303', 'ACC305']),
        Marketing: new Set(['MKT304', 'MKT303', 'MKT306']),
        Finance: new Set(['FIN301', 'FIN302', 'FIN401']),
        Management: new Set(['MGT301', 'MGT302', 'MGT406']),
        'E-Commerce': new Set(['ECM301', 'ECM302', 'ECM305', 'ECM304'])
      };
      this.coursesMap = new Map();
      for (const c of (window.ACADEMIX_COURSES || [])) {
        const old = this.coursesMap.get(c.code);
        if (!old || this.priority(c) > this.priority(old)) {
          this.coursesMap.set(c.code, c);
        }
      }
    }

    priority(c) {
      if (c.category === 'General' || c.category === 'College') return 4;
      if (c.department === this.profile.majorDepartment) return 3;
      if (c.department === this.profile.minorDepartment) return 2;
      return 1;
    }

    get passedSet() {
      const s = new Set();
      for (const [code, g] of Object.entries(this.profile.passedCoursesWithGrades || {})) {
        if (PASSING_GRADES.has(g)) s.add(code);
      }
      return s;
    }

    group(c) {
      const shared = {
        MIS: new Set(['ECM301', 'MKT402', 'ACC304']),
        BIS: new Set(['ECM301', 'MKT402', 'ACC304']),
        Finance: new Set(['ECM301', 'MGT405']),
        Marketing: new Set(['MKT307', 'MKT301', 'MKT402', 'MGT404']),
        Accounting: new Set(['MGT405'])
      };
      if (c.code === 'PRJ401' || c.code === 'PRJ402') return null;
      if (this.minorCore[this.profile.minorDepartment]?.has(c.code) && c.department !== this.profile.majorDepartment) return 6;
      if (shared[this.profile.majorDepartment]?.has(c.code) && c.department !== this.profile.majorDepartment) return 5;
      if (c.category === 'General') return c.isMandatory ? 0 : 1;
      if (c.category === 'College') return c.isMandatory ? 2 : 3;
      if (c.department === this.profile.majorDepartment) return c.isMandatory ? 4 : 5;
      if (c.department === this.profile.minorDepartment) {
        return this.minorCore[c.department]?.has(c.code) ? 6 : 7;
      }
      return 8;
    }

    earned(completedSet) {
      const totals = new Array(this.targets.length).fill(0);
      let science = 0, humanities = 0;
      for (const code of completedSet) {
        const c = this.coursesMap.get(code);
        if (!c) continue;
        const i = this.group(c);
        if (i === null) continue;
        if (i === 1) {
          if (code.startsWith('SCI')) science += c.credits;
          else humanities += c.credits;
        } else {
          totals[i] = Math.min(this.targets[i], totals[i] + c.credits);
        }
      }
      totals[1] = Math.min(10, Math.min(6, science) + Math.min(6, humanities));
      return totals;
    }

    remaining(completedSet) {
      const targetSum = this.targets.reduce((a, b) => a + b, 0);
      const earnedSum = this.earned(completedSet).reduce((a, b) => a + b, 0);
      return Math.max(0, targetSum - earnedSum);
    }

    available(c, completedSet) {
      return !completedSet.has(c.code) && (c.prerequisites || []).every(p => completedSet.has(p));
    }

    unlocks(selectionSet) {
      const before = this.passedSet;
      const after = new Set([...before, ...selectionSet]);
      return Array.from(this.coursesMap.values())
        .filter(c => !this.available(c, before) && this.available(c, after))
        .map(c => c.code)
        .sort();
    }
  }

  function defaultState() {
    return {
      lang: 'ar',
      dark: false,
      role: null, // null | 'Student' | 'Advisor' | 'Admin'
      route: 'signin', // 'signin' | 'setup' | 'analytics' | 'hub' | 'about' | 'profile' | 'advisor' | 'admin'
      profile: {
        studentName: 'أحمد محمد علي',
        studentEmail: 'ahmed.20230145@academix.app',
        studentId: '20230145',
        academicYear: 'Junior (Year 3)',
        currentSemesterNumber: 1,
        academicAdvisor: 'د. سارة محمود حسن',
        degreeProgram: 'B.Sc. BIS (Business Information Systems)',
        majorDepartment: 'MIS',
        minorDepartment: 'Management',
        isGraduating: false,
        hasCompletedSetup: true,
        passedCoursesWithGrades: {
          HUM101: 'A', HUM102: 'A+', MIS101: 'A', MGT101: 'B+', ACC101: 'B', BUS102: 'B+',
          HUM103: 'A', ACC102: 'B+', ECN101: 'B', MKT201: 'A', HUM201: 'A+', BUS201: 'B',
          ACC201: 'B+', ECN102: 'C+', MGT102: 'A', MIS201: 'A', HUM202: 'A', FIN201: 'B',
          MGT201: 'B+', MGT202: 'A', BUS202: 'B', MIS301: 'A', ACC204: 'C+', BUS203: 'B+'
        },
        currentTermCourseCodes: ['MIS302', 'MIS303', 'MGT301', 'FIN301', 'ACC301']
      },
      advisorReview: {
        status: 'pending', // 'pending' | 'approved' | 'revision_requested'
        note: '',
        reviewCourse: '',
        replacementCourse: ''
      },
      warnings: [
        {
          id: 'w1',
          courseCode: 'FIN301',
          absences: 3,
          threshold: 4,
          messageEn: '3 absences recorded in Corporate Finance (FIN301). Warning threshold is 4.',
          messageAr: 'تم تسجيل 3 غيابات في مادة تمويل الشركات (FIN301). حد الإنذار هو 4 غيابات.'
        }
      ],
      notifications: [
        {
          id: 'n1',
          titleEn: 'Spring/Fall Registration Window Open',
          titleAr: 'نافذة تسجيل المواد مفتوحة الآن',
          bodyEn: 'Submit your semester plan for advisor approval before Thursday.',
          bodyAr: 'يرجى إرسال خطة الترم للمرشد الأكاديمي للاعتماد قبل يوم الخميس.',
          time: '2h ago',
          read: false
        },
        {
          id: 'n2',
          titleEn: 'Timetable Updated for MIS302',
          titleAr: 'تحديث جدول محاضرات MIS302',
          bodyEn: 'Database Systems Lab moved to Lab 3B on Wednesday 12:00 PM.',
          bodyAr: 'تم نقل معمل نظم قواعد البيانات إلى معمل 3B يوم الأربعاء الساعة 12:00 ظهراً.',
          time: '1d ago',
          read: false
        }
      ],
      petitions: [
        {
          id: 'p1',
          studentId: '20230145',
          studentName: 'أحمد محمد علي',
          type: 'Credit Overload',
          details: 'Requesting 21 credit hours for accelerated graduation track.',
          status: 'Pending',
          date: '2026-12-10'
        },
        {
          id: 'p2',
          studentId: '20220418',
          studentName: 'مريم خالد إبراهيم',
          type: 'Course Substitution',
          details: 'Substitute ECM301 with MKT402 due to schedule conflict.',
          status: 'Approved',
          date: '2026-12-08'
        }
      ],
      timetable: [
        { id: 't1', code: 'MIS302', day: 'Sunday', time: '09:00 - 11:00', room: 'Hall A1', type: 'Lecture', instructor: 'Dr. Tarek Nabil' },
        { id: 't2', code: 'MIS303', day: 'Monday', time: '11:00 - 13:00', room: 'Lab 2A', type: 'Lab', instructor: 'Dr. Mona Adel' },
        { id: 't3', code: 'MGT301', day: 'Tuesday', time: '10:00 - 12:00', room: 'Hall B3', type: 'Lecture', instructor: 'Dr. Sara Mahmoud' },
        { id: 't4', code: 'FIN301', day: 'Wednesday', time: '09:00 - 11:00', room: 'Hall C2', type: 'Lecture', instructor: 'Dr. Hany Samir' },
        { id: 't5', code: 'ACC301', day: 'Thursday', time: '12:00 - 14:00', room: 'Hall A2', type: 'Section', instructor: 'TA. Omar Saeed' }
      ],
      studentsDirectory: [
        {
          id: '20230145', name: 'أحمد محمد علي', major: 'MIS', minor: 'Management',
          year: 'Junior (Year 3)', gpa: 3.31, credits: 72, attendanceRate: 88,
          status: 'pending', currentCourses: ['MIS302', 'MIS303', 'MGT301', 'FIN301', 'ACC301'],
          risk: 'Low'
        },
        {
          id: '20220418', name: 'مريم خالد إبراهيم', major: 'Finance', minor: 'Accounting',
          year: 'Senior (Year 4)', gpa: 3.74, credits: 114, attendanceRate: 95,
          status: 'approved', currentCourses: ['FIN401', 'FIN402', 'ACC401', 'PRJ401'],
          risk: 'Low'
        },
        {
          id: '20240891', name: 'يوسف حسام الدين', major: 'E-Commerce', minor: 'Marketing',
          year: 'Sophomore (Year 2)', gpa: 1.88, credits: 36, attendanceRate: 69,
          status: 'revision_requested', currentCourses: ['ECM301', 'MKT201', 'ACC201'],
          risk: 'High'
        },
        {
          id: '20230512', name: 'نور الهدى طارق', major: 'Marketing', minor: 'Management',
          year: 'Junior (Year 3)', gpa: 2.55, credits: 66, attendanceRate: 79,
          status: 'pending', currentCourses: ['MKT302', 'MKT304', 'MGT301', 'BUS203'],
          risk: 'Medium'
        }
      ]
    };
  }

  function loadState() {
    try {
      const raw = localStorage.getItem(STORAGE_KEY);
      if (!raw) return defaultState();
      const parsed = JSON.parse(raw);
      return { ...defaultState(), ...parsed };
    } catch {
      return defaultState();
    }
  }

  const Store = {
    state: loadState(),
    listeners: new Set(),
    save() {
      localStorage.setItem(STORAGE_KEY, JSON.stringify(this.state));
    },
    subscribe(fn) {
      this.listeners.add(fn);
      return () => this.listeners.delete(fn);
    },
    emit() {
      this.save();
      if (window.AcadmixAuth && window.AcadmixAuth.syncToServer) {
        window.AcadmixAuth.syncToServer(this.state);
      }
      this.listeners.forEach(fn => fn(this.state));
    },
    reset() {
      this.state = defaultState();
      this.emit();
    }
  };

  function isAr() {
    return Store.state.lang === 'ar';
  }

  function t(en, ar) {
    return isAr() ? ar : en;
  }

  function toast(msg) {
    let c = document.getElementById('toastContainer');
    if (!c) {
      c = document.createElement('div');
      c.id = 'toastContainer';
      c.className = 'toast-container';
      document.body.appendChild(c);
    }
    const el = document.createElement('div');
    el.className = 'toast';
    el.innerHTML = `<i class="ph-fill ph-check-circle" style="color:#5EEAD4;font-size:18px"></i><span>${msg}</span>`;
    c.appendChild(el);
    setTimeout(() => el.remove(), 3200);
  }

  window.AcadmixEngine = {
    GRADE_POINTS,
    PASSING_GRADES,
    getCourseYearLevel,
    getCourseSemester,
    getCourseNature,
    findCourse,
    calcGpa,
    calcCompletedCredits,
    calcTermCredits,
    getStanding,
    getCreditLimits,
    getNumericYearLevel,
    getCoursesForSemester,
    getPreviousExpectedCourses,
    getEligibleTermCourses,
    getNewlyUnlockedCourses,
    reconcileTermCourses,
    DegreePlan,
    Store,
    isAr,
    t,
    toast
  };
})();
