// Real Full-Stack Authentication (talks to Node.js /api/auth/* with local fallback for file://)

(function () {
  const USERS_KEY = 'acadmix_users_v1';
  const SESSION_KEY = 'acadmix_session_v1';
  const STAFF_CODES = {
    Advisor: 'ACADEMIX-ADV-2026',
    Admin: 'ACADEMIX-ADM-2026'
  };

  function isServerMode() {
    return location.protocol === 'http:' || location.protocol === 'https:';
  }

  function getSession() {
    try {
      const raw = localStorage.getItem(SESSION_KEY);
      if (!raw) return null;
      const s = JSON.parse(raw);
      return s && s.email && s.role ? s : null;
    } catch {
      return null;
    }
  }

  function saveSession(session) {
    localStorage.setItem(SESSION_KEY, JSON.stringify(session));
  }

  function applyServerPayload(data) {
    const E = window.AcadmixEngine;
    if (!E || !data) return;
    if (data.session) {
      E.Store.state.role = data.session.role;
      if (data.session.role === 'Advisor') {
        E.Store.state.profile.academicAdvisor = data.session.name;
        E.Store.state.route = 'advisor';
      } else if (data.session.role === 'Admin') {
        E.Store.state.route = 'admin';
      }
    }
    if (data.profile) {
      E.Store.state.profile = { ...E.Store.state.profile, ...data.profile };
      if (data.session && data.session.role === 'Student') {
        E.Store.state.route = data.profile.hasCompletedSetup ? 'analytics' : 'setup';
      }
    }
    if (data.advisorReview) E.Store.state.advisorReview = data.advisorReview;
    if (data.warnings) E.Store.state.warnings = data.warnings;
    if (data.notifications) E.Store.state.notifications = data.notifications;
    if (data.petitions) E.Store.state.petitions = data.petitions;
    if (data.timetable) E.Store.state.timetable = data.timetable;
    if (data.studentsDirectory) E.Store.state.studentsDirectory = data.studentsDirectory;
    E.Store.save();
  }

  async function login({ email, password, role, staffCode }) {
    if (isServerMode()) {
      const resp = await fetch('/api/auth/login', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ email, password, role, staffCode })
      });
      const data = await resp.json();
      if (!data.ok) return data;
      saveSession({ ...data.session, token: data.token });
      applyServerPayload(data);
      return { ok: true, user: data.session, session: data.session };
    }
    return { ok: false, errorEn: 'Start server.js to sign in.', errorAr: 'شغّل السيرفر أولاً لتسجيل الدخول.' };
  }

  async function register({ role, name, studentId, email, majorDepartment, minorDepartment, password, staffCode }) {
    if (isServerMode()) {
      const resp = await fetch('/api/auth/register', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ role, name, studentId, email, majorDepartment, minorDepartment, password, staffCode })
      });
      const data = await resp.json();
      if (!data.ok) return data;
      saveSession({ ...data.session, token: data.token });
      applyServerPayload(data);
      return { ok: true, user: data.session, session: data.session };
    }
    return { ok: false, errorEn: 'Start server.js to register.', errorAr: 'شغّل السيرفر أولاً لإنشاء حساب.' };
  }

  async function hydrateFromServer() {
    const sess = getSession();
    if (!sess || !sess.token || !isServerMode()) return false;
    try {
      const resp = await fetch('/api/auth/session', {
        headers: { Authorization: 'Bearer ' + sess.token }
      });
      if (!resp.ok) {
        localStorage.removeItem(SESSION_KEY);
        return false;
      }
      const data = await resp.json();
      if (!data.ok) return false;
      saveSession({ ...data.session, token: sess.token });
      applyServerPayload(data);
      return true;
    } catch {
      return false;
    }
  }

  async function syncToServer(state) {
    const sess = getSession();
    if (!sess || !sess.token || !isServerMode()) return;
    try {
      await fetch('/api/state', {
        method: 'PUT',
        headers: {
          'Content-Type': 'application/json',
          Authorization: 'Bearer ' + sess.token
        },
        body: JSON.stringify({
          profile: state.profile,
          advisorReview: state.advisorReview,
          warnings: state.warnings,
          notifications: state.notifications,
          petitions: state.petitions,
          timetable: state.timetable,
          studentsDirectory: state.studentsDirectory
        })
      });
    } catch (_) {}
  }

  function logout() {
    const sess = getSession();
    if (sess && sess.token && isServerMode()) {
      fetch('/api/auth/logout', {
        method: 'POST',
        headers: { Authorization: 'Bearer ' + sess.token }
      }).catch(() => {});
    }
    localStorage.removeItem(SESSION_KEY);
    const E = window.AcadmixEngine;
    if (E) {
      E.Store.state.role = null;
      E.Store.state.route = 'signin';
      E.Store.save();
    }
  }

  function requireAuth(expectedRole) {
    const sess = getSession();
    if (!sess) return { ok: false, reason: 'no_session' };
    if (expectedRole && sess.role !== expectedRole) return { ok: false, reason: 'wrong_role', session: sess };
    return { ok: true, session: sess };
  }

  window.AcadmixAuth = {
    STAFF_CODES,
    USERS_KEY,
    getSession,
    login,
    register,
    hydrateFromServer,
    syncToServer,
    logout,
    requireAuth
  };
})();
