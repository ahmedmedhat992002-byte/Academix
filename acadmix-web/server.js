// Acadmix Full-Stack Node.js Back-End Server (REST API + Persistent JSON Database + Static Host)
const http = require('http');
const fs = require('fs');
const path = require('path');
const crypto = require('crypto');

const PORT = 8799;
const ROOT = __dirname;
const DATA_DIR = path.join(ROOT, 'data');
const DB_PATH = path.join(DATA_DIR, 'db.json');

const STAFF_CODES = {
  Advisor: 'ACADEMIX-ADV-2026',
  Admin: 'ACADEMIX-ADM-2026'
};

const MIME = {
  '.html': 'text/html; charset=utf-8',
  '.css': 'text/css; charset=utf-8',
  '.js': 'application/javascript; charset=utf-8',
  '.json': 'application/json; charset=utf-8',
  '.svg': 'image/svg+xml',
  '.png': 'image/png',
  '.jpg': 'image/jpeg',
  '.wav': 'audio/wav',
  '.pdf': 'application/pdf'
};

function hashPassword(pw) {
  return crypto.createHash('sha256').update('acadmix_salt_' + String(pw || '')).digest('hex');
}

function createInitialDb() {
  const defaultHash = hashPassword('123456');
  return {
    users: [
      {
        id: 'u_student_1',
        role: 'Student',
        name: 'أحمد محمد علي',
        studentId: '20230145',
        email: 'ahmed.20230145@academix.app',
        passwordHash: defaultHash,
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
        }
      },
      {
        id: 'u_advisor_1',
        role: 'Advisor',
        name: 'د. سارة محمود حسن',
        studentId: 'ADV-101',
        email: 'sara.advisor@academix.app',
        passwordHash: defaultHash
      },
      {
        id: 'u_admin_1',
        role: 'Admin',
        name: 'إدارة كلية الدراسات التجارية',
        studentId: 'ADM-001',
        email: 'admin@academix.app',
        passwordHash: defaultHash
      }
    ],
    sessions: {}, // token -> { userId, email, name, studentId, role, loginAt }
    advisorReviews: {
      '20230145': { status: 'pending', note: '', reviewCourse: '', replacementCourse: '' }
    },
    warnings: [
      {
        id: 'w1',
        studentId: '20230145',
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
        status: 'pending', currentCourses: ['MIS302', 'MIS303', 'MGT301', 'FIN301', 'ACC301'], risk: 'Low'
      },
      {
        id: '20220418', name: 'مريم خالد إبراهيم', major: 'Finance', minor: 'Accounting',
        year: 'Senior (Year 4)', gpa: 3.74, credits: 114, attendanceRate: 95,
        status: 'approved', currentCourses: ['FIN401', 'FIN402', 'ACC401', 'PRJ401'], risk: 'Low'
      },
      {
        id: '20240891', name: 'يوسف حسام الدين', major: 'E-Commerce', minor: 'Marketing',
        year: 'Sophomore (Year 2)', gpa: 1.88, credits: 36, attendanceRate: 69,
        status: 'revision_requested', currentCourses: ['ECM301', 'MKT201', 'ACC201'], risk: 'High'
      },
      {
        id: '20230512', name: 'نور الهدى طارق', major: 'Marketing', minor: 'Management',
        year: 'Junior (Year 3)', gpa: 2.55, credits: 66, attendanceRate: 79,
        status: 'pending', currentCourses: ['MKT302', 'MKT304', 'MGT301', 'BUS203'], risk: 'Medium'
      }
    ]
  };
}

function readDb() {
  if (!fs.existsSync(DATA_DIR)) fs.mkdirSync(DATA_DIR, { recursive: true });
  if (!fs.existsSync(DB_PATH)) {
    const init = createInitialDb();
    fs.writeFileSync(DB_PATH, JSON.stringify(init, null, 2), 'utf8');
    return init;
  }
  return JSON.parse(fs.readFileSync(DB_PATH, 'utf8'));
}

function writeDb(db) {
  if (!fs.existsSync(DATA_DIR)) fs.mkdirSync(DATA_DIR, { recursive: true });
  fs.writeFileSync(DB_PATH, JSON.stringify(db, null, 2), 'utf8');
}

function sendJson(res, status, data) {
  res.writeHead(status, { 'Content-Type': 'application/json; charset=utf-8' });
  res.end(JSON.stringify(data));
}

function readBody(req) {
  return new Promise((resolve, reject) => {
    let raw = '';
    req.on('data', chunk => {
      raw += chunk;
      if (raw.length > 2e6) req.destroy();
    });
    req.on('end', () => {
      if (!raw) return resolve({});
      try { resolve(JSON.parse(raw)); }
      catch { reject(new Error('Invalid JSON')); }
    });
  });
}

function getBearerToken(req) {
  const h = req.headers['authorization'] || '';
  return h.startsWith('Bearer ') ? h.slice(7).trim() : '';
}

async function handleApi(req, res, pathname) {
  const db = readDb();

  if (req.method === 'POST' && pathname === '/api/auth/login') {
    const body = await readBody(req);
    const cleanEmail = String(body.email || '').trim().toLowerCase();
    const user = db.users.find(u => u.email.toLowerCase() === cleanEmail);
    if (!user) return sendJson(res, 401, { ok: false, errorEn: 'No account found with this email.', errorAr: 'لا يوجد حساب مسجل بهذا البريد الإلكتروني.' });
    if (body.role && user.role !== body.role) return sendJson(res, 403, { ok: false, errorEn: `This email belongs to a ${user.role} account.`, errorAr: `هذا البريد مسجل كحساب (${user.role}) وليس (${body.role}).` });
    if (user.role !== 'Student' && String(body.staffCode || '').trim() !== STAFF_CODES[user.role]) {
      return sendJson(res, 403, { ok: false, errorEn: 'Invalid staff access code.', errorAr: 'كود صلاحية الهيئة المعاونة / الإدارة غير صحيح.' });
    }
    if (user.passwordHash !== hashPassword(body.password)) {
      return sendJson(res, 401, { ok: false, errorEn: 'Incorrect password.', errorAr: 'كلمة المرور غير صحيحة.' });
    }
    const token = 'srv_' + crypto.randomBytes(18).toString('hex');
    const session = { token, userId: user.id, email: user.email, name: user.name, studentId: user.studentId, role: user.role, loginAt: new Date().toISOString() };
    db.sessions[token] = session;
    writeDb(db);
    return sendJson(res, 200, { ok: true, token, session, profile: user.profile || null });
  }

  if (req.method === 'POST' && pathname === '/api/auth/register') {
    const body = await readBody(req);
    const targetRole = body.role || 'Student';
    const cleanEmail = String(body.email || '').trim().toLowerCase();
    const cleanSid = String(body.studentId || '').trim();
    if (targetRole !== 'Student' && String(body.staffCode || '').trim() !== STAFF_CODES[targetRole]) {
      return sendJson(res, 403, { ok: false, errorEn: 'Invalid staff access code.', errorAr: 'كود صلاحية الهيئة المعاونة / الإدارة غير صحيح.' });
    }
    if (db.users.some(u => u.email.toLowerCase() === cleanEmail)) {
      return sendJson(res, 409, { ok: false, errorEn: 'An account with this email already exists.', errorAr: 'هذا البريد الإلكتروني مسجل بالفعل.' });
    }
    if (db.users.some(u => u.studentId === cleanSid)) {
      return sendJson(res, 409, { ok: false, errorEn: 'This ID is already registered.', errorAr: 'الرقم الجامعي / الوظيفي مسجل بالفعل.' });
    }
    const newUser = {
      id: 'u_' + Date.now(),
      role: targetRole,
      name: String(body.name || '').trim(),
      studentId: cleanSid,
      email: cleanEmail,
      passwordHash: hashPassword(body.password),
      profile: targetRole === 'Student' ? {
        studentName: String(body.name || '').trim(),
        studentEmail: cleanEmail,
        studentId: cleanSid,
        academicYear: 'Freshman (Year 1)',
        currentSemesterNumber: 1,
        academicAdvisor: 'د. سارة محمود حسن',
        degreeProgram: 'B.Sc. BIS (Business Information Systems)',
        majorDepartment: body.majorDepartment || 'MIS',
        minorDepartment: body.minorDepartment || 'Management',
        isGraduating: false,
        hasCompletedSetup: false,
        passedCoursesWithGrades: {},
        currentTermCourseCodes: []
      } : null
    };
    db.users.push(newUser);
    if (targetRole === 'Student') {
      db.studentsDirectory.push({
        id: cleanSid, name: newUser.name, major: newUser.profile.majorDepartment, minor: newUser.profile.minorDepartment,
        year: 'Freshman (Year 1)', gpa: 0.0, credits: 0, attendanceRate: 100, status: 'pending', currentCourses: [], risk: 'Low'
      });
      db.advisorReviews[cleanSid] = { status: 'pending', note: '', reviewCourse: '', replacementCourse: '' };
    }
    const token = 'srv_' + crypto.randomBytes(18).toString('hex');
    const session = { token, userId: newUser.id, email: newUser.email, name: newUser.name, studentId: newUser.studentId, role: newUser.role, loginAt: new Date().toISOString() };
    db.sessions[token] = session;
    writeDb(db);
    return sendJson(res, 201, { ok: true, token, session, profile: newUser.profile });
  }

  if (req.method === 'POST' && pathname === '/api/auth/logout') {
    const token = getBearerToken(req);
    if (token && db.sessions[token]) {
      delete db.sessions[token];
      writeDb(db);
    }
    return sendJson(res, 200, { ok: true });
  }

  if (req.method === 'GET' && pathname === '/api/auth/session') {
    const token = getBearerToken(req);
    const session = db.sessions[token];
    if (!session) return sendJson(res, 401, { ok: false });
    const user = db.users.find(u => u.id === session.userId);
    return sendJson(res, 200, {
      ok: true,
      session,
      profile: user?.profile || null,
      advisorReview: db.advisorReviews[session.studentId] || { status: 'pending', note: '' },
      warnings: db.warnings.filter(w => w.studentId === session.studentId),
      notifications: db.notifications,
      petitions: db.petitions,
      timetable: db.timetable,
      studentsDirectory: db.studentsDirectory
    });
  }

  // Protected state sync
  const token = getBearerToken(req);
  const session = db.sessions[token];
  if (!session) return sendJson(res, 401, { ok: false, error: 'Unauthorized' });

  if (req.method === 'PUT' && pathname === '/api/state') {
    const body = await readBody(req);
    const user = db.users.find(u => u.id === session.userId);
    if (user && user.role === 'Student' && body.profile) {
      user.profile = body.profile;
      const dirEntry = db.studentsDirectory.find(s => s.id === user.studentId);
      if (dirEntry) {
        dirEntry.major = body.profile.majorDepartment;
        dirEntry.minor = body.profile.minorDepartment;
        dirEntry.year = body.profile.academicYear;
        dirEntry.currentCourses = body.profile.currentTermCourseCodes || [];
      }
    }
    if (body.petitions) db.petitions = body.petitions;
    if (body.timetable) db.timetable = body.timetable;
    if (body.warnings) db.warnings = body.warnings;
    if (body.notifications) db.notifications = body.notifications;
    if (body.studentsDirectory) db.studentsDirectory = body.studentsDirectory;
    if (body.advisorReview && session.role === 'Student') {
      db.advisorReviews[session.studentId] = body.advisorReview;
    }
    writeDb(db);
    return sendJson(res, 200, { ok: true });
  }

  return sendJson(res, 404, { ok: false, error: 'Unknown API endpoint' });
}

const server = http.createServer(async (req, res) => {
  const urlPath = decodeURIComponent((req.url || '/').split('?')[0]);
  if (urlPath.startsWith('/api/')) {
    try {
      await handleApi(req, res, urlPath);
    } catch (err) {
      sendJson(res, 500, { ok: false, error: err.message });
    }
    return;
  }

  let filePath = path.join(ROOT, urlPath === '/' ? 'index.html' : urlPath);
  if (!filePath.startsWith(ROOT)) {
    res.writeHead(403);
    return res.end('Forbidden');
  }
  fs.readFile(filePath, (err, data) => {
    if (err) {
      res.writeHead(404);
      return res.end('Not Found');
    }
    res.writeHead(200, { 'Content-Type': MIME[path.extname(filePath)] || 'application/octet-stream' });
    res.end(data);
  });
});

server.listen(PORT, '127.0.0.1', () => {
  console.log(`Acadmix Full-Stack Server listening at http://127.0.0.1:${PORT}`);
});
