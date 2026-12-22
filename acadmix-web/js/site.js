// Shared multi-page controller for Acadmix Website (Header, Footer, Bilingual i18n, Forms, Video Tour)

(function () {
  const E = () => window.AcadmixEngine;

  function applyI18n() {
    const { Store, isAr } = E();
    document.documentElement.lang = isAr() ? 'ar' : 'en';
    document.documentElement.dir = isAr() ? 'rtl' : 'ltr';
    document.body.classList.toggle('dark', Boolean(Store.state.dark));

    document.querySelectorAll('[data-en][data-ar]').forEach(el => {
      el.innerHTML = isAr() ? el.dataset.ar : el.dataset.en;
    });
    document.querySelectorAll('[data-ph-en][data-ph-ar]').forEach(el => {
      el.placeholder = isAr() ? el.dataset.phAr : el.dataset.phEn;
    });
  }

  function renderHeader(activePage) {
    const { Store, t, isAr } = E();
    const sess = window.AcadmixAuth ? window.AcadmixAuth.getSession() : null;
    const links = [
      ['index.html', 'Home', 'الرئيسية'],
      ['services.html', 'Services', 'الخدمات'],
      ['about.html', 'About Us', 'من نحن'],
      ['contact.html', 'Contact Us', 'تواصل معنا'],
      ['signin.html', 'Sign In / Up', 'تسجيل الدخول']
    ];

    const headerEl = document.getElementById('siteHeader');
    if (!headerEl) return;
    headerEl.className = 'site-header';
    headerEl.innerHTML = `
      <div class="site-header-inner">
        <a href="index.html" class="site-brand">
          <img src="assets/logo.svg" alt="Acadmix Logo" width="34" height="34" style="border-radius:8px" />
          <span>Acadmix</span>
        </a>
        <nav class="site-nav" aria-label="Main Navigation">
          ${links.map(([href, en, ar]) => `
            <a href="${href}" class="${activePage === href ? 'active' : ''}">${t(en, ar)}</a>
          `).join('')}
        </nav>
        <div class="row-wrap">
          ${sess ? `
            <span class="badge badge-teal"><i class="ph-fill ph-user-check"></i> ${sess.name}</span>
            <button class="btn btn-danger btn-sm" onclick="window.AcadmixSite.signOut()"><i class="ph ph-sign-out"></i> ${t('Sign Out', 'خروج')}</button>
          ` : ''}
          <button class="icon-btn" onclick="window.AcadmixSite.toggleDark()" title="Theme">
            <i class="ph ${Store.state.dark ? 'ph-sun' : 'ph-moon'}"></i>
          </button>
          <button class="lang-pill" onclick="window.AcadmixSite.toggleLang()">
            <i class="ph ph-translate"></i> ${isAr() ? 'English' : 'العربية'}
          </button>
        </div>
      </div>
    `;
  }

  function renderFooter() {
    const { t } = E();
    const footerEl = document.getElementById('siteFooter');
    if (!footerEl) return;
    footerEl.className = 'site-footer';
    footerEl.innerHTML = `
      <div class="site-footer-inner">
        <div>
          <strong>Acadmix 2026</strong> — ${t('Academic Performance Analysis & Recommendation System (EELU)', 'نظام تحليل الأداء الأكاديمي والتوصية بالمقررات - الجامعة المصرية للتعلم الإلكتروني')}
        </div>
        <div class="footer-links">
          <a href="index.html">${t('Home', 'الرئيسية')}</a>
          <a href="services.html">${t('Services', 'الخدمات')}</a>
          <a href="about.html">${t('About Us', 'من نحن')}</a>
          <a href="contact.html">${t('Contact Us', 'تواصل معنا')}</a>
          <a href="signin.html">${t('Sign In / Sign Up', 'تسجيل الدخول')}</a>
        </div>
      </div>
    `;
  }

  function initTourVideo() {
    const vid = document.getElementById('acadmixTourVideo');
    if (!vid || typeof vid.captureStream === 'function' === false && !document.createElement('canvas').captureStream) return;
    const canvas = document.createElement('canvas');
    canvas.width = 640;
    canvas.height = 360;
    const ctx = canvas.getContext('2d');
    if (!ctx || !canvas.captureStream) return;

    let frame = 0;
    function draw() {
      frame++;
      const grad = ctx.createLinearGradient(0, 0, 640, 360);
      grad.addColorStop(0, '#0F1E4A');
      grad.addColorStop(0.6, '#1E3A8A');
      grad.addColorStop(1, '#0F766E');
      ctx.fillStyle = grad;
      ctx.fillRect(0, 0, 640, 360);

      // Animated dashboard preview cards
      ctx.fillStyle = 'rgba(255,255,255,0.12)';
      ctx.fillRect(32, 32, 576, 68);
      ctx.fillStyle = '#FFFFFF';
      ctx.font = 'bold 24px sans-serif';
      ctx.fillText('Acadmix — EELU Academic Advising & DSS', 50, 74);

      const cards = [
        { title: 'Cumulative GPA', val: '3.31 / 4.00', x: 32, col: '#10B981' },
        { title: 'Completed Credits', val: '72 / 144 C.H.', x: 228, col: '#06B6D4' },
        { title: 'AI Copilot Tools', val: '8 Active Tools', x: 424, col: '#EAB308' }
      ];
      cards.forEach((c, idx) => {
        const yOff = Math.sin((frame + idx * 20) * 0.06) * 5;
        ctx.fillStyle = 'rgba(255,255,255,0.95)';
        ctx.fillRect(c.x, 126 + yOff, 184, 110);
        ctx.fillStyle = c.col;
        ctx.fillRect(c.x, 126 + yOff, 184, 6);
        ctx.fillStyle = '#64748B';
        ctx.font = 'bold 13px sans-serif';
        ctx.fillText(c.title, c.x + 14, 160 + yOff);
        ctx.fillStyle = '#0F172A';
        ctx.font = 'bold 20px sans-serif';
        ctx.fillText(c.val, c.x + 14, 198 + yOff);
      });

      // Animated progress bar
      const pct = ((frame % 180) / 180);
      ctx.fillStyle = 'rgba(255,255,255,0.2)';
      ctx.fillRect(32, 276, 576, 16);
      ctx.fillStyle = '#5EEAD4';
      ctx.fillRect(32, 276, Math.max(40, 576 * pct), 16);
      ctx.fillStyle = '#CCFBF1';
      ctx.font = '13px sans-serif';
      ctx.fillText('Live Demo Preview • 120 EELU Courses • Student / Advisor / Admin Portals', 32, 322);

      requestAnimationFrame(draw);
    }
    draw();
    try {
      vid.srcObject = canvas.captureStream(24);
    } catch (_) {}
  }

  function init(activePage) {
    const { Store } = E();
    function refresh() {
      applyI18n();
      renderHeader(activePage);
      renderFooter();
    }
    Store.subscribe(refresh);
    refresh();
    initTourVideo();
  }

  window.AcadmixSite = {
    init,
    toggleLang() {
      E().Store.state.lang = E().Store.state.lang === 'ar' ? 'en' : 'ar';
      E().Store.emit();
    },
    toggleDark() {
      E().Store.state.dark = !E().Store.state.dark;
      E().Store.emit();
    },
    onSiRoleChange() {
      const role = document.getElementById('siRole')?.value;
      const wrap = document.getElementById('siStaffWrap');
      if (wrap) wrap.style.display = role && role !== 'Student' ? 'flex' : 'none';
    },
    onSuRoleChange() {
      const role = document.getElementById('suRole')?.value || 'Student';
      const staffWrap = document.getElementById('suStaffWrap');
      const studFields = document.getElementById('suStudentFields');
      if (staffWrap) staffWrap.style.display = role !== 'Student' ? 'flex' : 'none';
      if (studFields) studFields.style.display = role === 'Student' ? 'grid' : 'none';
    },
    async handleSignInForm(ev) {
      ev.preventDefault();
      const { toast, t, isAr } = E();
      const errBox = document.getElementById('siError');
      if (errBox) errBox.style.display = 'none';

      const role = document.getElementById('siRole').value;
      const email = document.getElementById('siEmail').value;
      const password = document.getElementById('siPass').value;
      const staffCode = document.getElementById('siCode')?.value || '';

      const res = await window.AcadmixAuth.login({ email, password, role, staffCode });
      if (!res.ok) {
        if (errBox) {
          errBox.style.display = 'flex';
          errBox.innerHTML = `<i class="ph-fill ph-warning-circle"></i><span>${isAr() ? res.errorAr : res.errorEn}</span>`;
        }
        return;
      }
      toast(t(`Welcome back, ${res.user.name}!`, `أهلاً بك، ${res.user.name}!`));
      setTimeout(() => {
        window.location.href = res.user.role === 'Advisor' ? 'advisor-portal.html' : res.user.role === 'Admin' ? 'admin-portal.html' : 'student-portal.html';
      }, 450);
    },
    async handleSignUpForm(ev) {
      ev.preventDefault();
      const { toast, t, isAr } = E();
      const errBox = document.getElementById('suError');
      if (errBox) errBox.style.display = 'none';

      const pass = document.getElementById('suPass').value;
      const conf = document.getElementById('suConfirm').value;
      if (pass !== conf) {
        if (errBox) {
          errBox.style.display = 'flex';
          errBox.innerHTML = `<i class="ph-fill ph-warning-circle"></i><span>${t('Passwords do not match!', 'كلمتا المرور غير متطابقتين!')}</span>`;
        }
        return;
      }

      const role = document.getElementById('suRole')?.value || 'Student';
      const res = await window.AcadmixAuth.register({
        role,
        name: document.getElementById('suName').value,
        studentId: document.getElementById('suSid').value,
        email: document.getElementById('suEmail').value,
        majorDepartment: document.getElementById('suMajor')?.value,
        minorDepartment: document.getElementById('suMinor')?.value,
        staffCode: document.getElementById('suCode')?.value || '',
        password: pass
      });
      if (!res.ok) {
        if (errBox) {
          errBox.style.display = 'flex';
          errBox.innerHTML = `<i class="ph-fill ph-warning-circle"></i><span>${isAr() ? res.errorAr : res.errorEn}</span>`;
        }
        return;
      }
      toast(t('Account created! Redirecting...', 'تم إنشاء الحساب بنجاح! جاري التحويل...'));
      setTimeout(() => {
        window.location.href = role === 'Advisor' ? 'advisor-portal.html' : role === 'Admin' ? 'admin-portal.html' : 'student-portal.html';
      }, 500);
    },
    signOut() {
      const { toast, t } = E();
      window.AcadmixAuth.logout();
      toast(t('Signed out successfully.', 'تم تسجيل الخروج بنجاح.'));
      renderHeader();
      if (window.location.pathname.includes('-portal.html')) {
        window.location.href = 'signin.html';
      }
    },
    handleContactForm(ev) {
      ev.preventDefault();
      const { toast, t } = E();
      ev.target.reset();
      toast(t('Message sent! Our advising support team will reply soon.', 'تم إرسال رسالتك بنجاح! سيتواصل معك فريق الدعم قريباً.'));
    },
    speakSummary() {
      const { isAr, t, toast } = E();
      if (!('speechSynthesis' in window)) {
        toast(t('Use the audio player above.', 'استخدم مشغل الصوت بالأعلى.'));
        return;
      }
      window.speechSynthesis.cancel();
      const text = isAr()
        ? 'مرحباً بكم في منصة أكادميكس، نظام تحليل الأداء الأكاديمي والتوصية بالمقررات لكلية الدراسات التجارية بالجامعة المصرية للتعلم الإلكتروني. يربط النظام بين الطالب والمرشد الأكاديمي وإدارة الكلية، مع تطبيق لائحة الـ 144 ساعة معتمدة و120 مقرر رسمي وحساب المعدل التراكمي.'
        : 'Welcome to Acadmix, the Academic Performance Analysis and Recommendation System for EELU Faculty of Business Administration. Acadmix connects students, academic advisors, and administrators with encoded 144 credit hour bylaws and 120 official courses.';
      const u = new SpeechSynthesisUtterance(text);
      u.lang = isAr() ? 'ar-EG' : 'en-US';
      window.speechSynthesis.speak(u);
    }
  };
})();
