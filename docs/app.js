/* Acadmix Landing Page v2 Interactions
   Strict adherence to B7 Motion, B9 Interactive States, B10 Form Validation, B11 Tagline Reveal. */

document.addEventListener('DOMContentLoaded', () => {
  const prefersReducedMotion = window.matchMedia('(prefers-reduced-motion: reduce)').matches;

  /* ---------------------------------------------------------
     1. Mobile Menu Toggle
     --------------------------------------------------------- */
  const menuToggle = document.getElementById('menu-toggle');
  const mobileMenu = document.getElementById('mobile-menu');
  const mobileLinks = document.querySelectorAll('.mobile-menu-link');

  function setMenuOpen(isOpen) {
    if (!menuToggle || !mobileMenu) return;
    menuToggle.setAttribute('aria-expanded', String(isOpen));
    mobileMenu.classList.toggle('is-open', isOpen);
    mobileMenu.setAttribute('aria-hidden', String(!isOpen));
    document.body.style.overflow = isOpen ? 'hidden' : '';
  }

  if (menuToggle && mobileMenu) {
    menuToggle.addEventListener('click', () => {
      const expanded = menuToggle.getAttribute('aria-expanded') === 'true';
      setMenuOpen(!expanded);
    });

    mobileLinks.forEach((link) => {
      link.addEventListener('click', () => setMenuOpen(false));
    });

    document.addEventListener('keydown', (e) => {
      if (e.key === 'Escape' && menuToggle.getAttribute('aria-expanded') === 'true') {
        setMenuOpen(false);
        menuToggle.focus();
      }
    });
  }

  /* ---------------------------------------------------------
     2. Active Navigation Indicator
     --------------------------------------------------------- */
  const navLinks = document.querySelectorAll('.nav-link');
  const observedSections = document.querySelectorAll('main section[id]');

  if ('IntersectionObserver' in window && observedSections.length > 0) {
    const navObserver = new IntersectionObserver(
      (entries) => {
        entries.forEach((entry) => {
          if (entry.isIntersecting) {
            const id = entry.target.getAttribute('id');
            navLinks.forEach((link) => {
              if (link.getAttribute('href') === `#${id}`) {
                link.setAttribute('aria-current', 'page');
              } else {
                link.removeAttribute('aria-current');
              }
            });
          }
        });
      },
      { rootMargin: '-40% 0px -50% 0px', threshold: 0 }
    );
    observedSections.forEach((sec) => navObserver.observe(sec));
  }

  /* ---------------------------------------------------------
     3. Scroll Reveals
     --------------------------------------------------------- */
  const revealElements = document.querySelectorAll('.reveal');
  if (prefersReducedMotion || !('IntersectionObserver' in window)) {
    revealElements.forEach((el) => el.classList.add('is-visible'));
  } else {
    const revealObserver = new IntersectionObserver(
      (entries, observer) => {
        entries.forEach((entry) => {
          if (entry.isIntersecting) {
            entry.target.classList.add('is-visible');
            observer.unobserve(entry.target);
          }
        });
      },
      { threshold: 0.12, rootMargin: '0px 0px -32px 0px' }
    );
    revealElements.forEach((el) => revealObserver.observe(el));
  }

  /* ---------------------------------------------------------
     4. Mandatory Tagline Word Reveal (B11)
     --------------------------------------------------------- */
  const taglineTarget = document.getElementById('tagline-reveal-text');
  if (taglineTarget) {
    const rawText = taglineTarget.textContent.trim();
    const words = rawText.split(/\s+/);
    taglineTarget.innerHTML = words.map((w) => `<span class="tagline-word">${w}</span>`).join(' ');
    const wordNodes = Array.from(taglineTarget.querySelectorAll('.tagline-word'));

    if (prefersReducedMotion || !('IntersectionObserver' in window)) {
      wordNodes.forEach((node) => node.classList.add('is-lit'));
    } else {
      let ticking = false;
      const updateWordReveal = () => {
        const rect = taglineTarget.getBoundingClientRect();
        const viewHeight = window.innerHeight || document.documentElement.clientHeight;
        const startY = viewHeight * 0.82;
        const endY = viewHeight * 0.28;
        const progress = Math.min(1, Math.max(0, (startY - rect.top) / (startY - endY)));
        const litCount = Math.round(progress * wordNodes.length);

        wordNodes.forEach((node, index) => {
          node.classList.toggle('is-lit', index < litCount);
        });
        ticking = false;
      };

      const onScroll = () => {
        if (!ticking) {
          window.requestAnimationFrame(updateWordReveal);
          ticking = true;
        }
      };

      const taglineObserver = new IntersectionObserver(
        (entries) => {
          entries.forEach((entry) => {
            if (entry.isIntersecting) {
              window.addEventListener('scroll', onScroll, { passive: true });
              updateWordReveal();
            } else {
              window.removeEventListener('scroll', onScroll);
            }
          });
        },
        { threshold: 0 }
      );
      taglineObserver.observe(taglineTarget);
    }
  }

  /* ---------------------------------------------------------
     5. Interactive Hero Workspace Console (Mobile + Bylaws Engine)
     --------------------------------------------------------- */
  const portalTabs = document.querySelectorAll('.portal-tab');
  const phoneContainer = document.getElementById('phone-mockup-pane');
  const engineContainer = document.getElementById('engine-inspector-pane');

  let activeStudentTier = 'standard'; // probation | standard | honor
  let petitionStatus = 'Pending';

  function renderStudentWorkspace() {
    const tiers = {
      probation: {
        gpa: '1.78',
        standing: 'Academic Probation',
        cap: 12,
        enrolled: 12,
        color: 'var(--accent-red)',
        tagClass: 'tag-red',
        successOdd: '61%',
        note: 'Bylaws cap activated: maximum 12 credits permitted until GPA reaches 2.00.',
      },
      standard: {
        gpa: '2.84',
        standing: 'Good Standing',
        cap: 18,
        enrolled: 15,
        color: 'var(--accent-teal)',
        tagClass: 'tag-teal',
        successOdd: '84%',
        note: 'Standard credit load unlocked: register up to 18 credits across approved courses.',
      },
      honor: {
        gpa: '3.68',
        standing: 'Honor List',
        cap: 21,
        enrolled: 18,
        color: 'var(--accent-teal)',
        tagClass: 'tag-teal',
        successOdd: '93%',
        note: 'Accelerated track unlocked: register up to 21 credits with full prerequisite clearance.',
      },
    };

    const t = tiers[activeStudentTier];
    const barPct = Math.round((t.enrolled / 21) * 100);

    phoneContainer.innerHTML = `
      <div class="phone-preview">
        <div class="phone-header">
          <div>
            <span class="caption-4" style="color: var(--text-secondary);">Student view</span>
            <p class="title-3">Business Administration</p>
          </div>
          <span class="status-tag tag-blue caption-4 font-mono">2 unread</span>
        </div>

        <div class="gpa-meter-row">
          <div class="mini-stat-box">
            <span class="caption-4" style="color: var(--text-secondary);">Cumulative GPA</span>
            <span class="heading-5 font-mono" style="color: ${t.color};">${t.gpa}</span>
            <span class="caption-5" style="color: var(--text-secondary);">${t.standing}</span>
          </div>
          <div class="mini-stat-box">
            <span class="caption-4" style="color: var(--text-secondary);">Allowed Credits</span>
            <span class="heading-5 font-mono" style="color: #93C5FD;">${t.enrolled} / ${t.cap}h</span>
            <span class="caption-5" style="color: var(--text-secondary);">Academix Credit Rule</span>
          </div>
        </div>

        <div class="course-chip-list">
          <div class="course-row">
            <div>
              <p class="body-4 font-mono">MIS303</p>
              <span class="caption-5" style="color: var(--text-secondary);">Database Management</span>
            </div>
            <span class="status-tag ${t.tagClass} caption-4 font-mono">Success ${t.successOdd}</span>
          </div>
          <div class="course-row">
            <div>
              <p class="body-4 font-mono">ACC201</p>
              <span class="caption-5" style="color: var(--text-secondary);">Cost Accounting</span>
            </div>
            <span class="status-tag tag-teal caption-4 font-mono">Approved</span>
          </div>
        </div>
      </div>
    `;

    engineContainer.innerHTML = `
      <div style="display: flex; align-items: center; justify-content: space-between; gap: var(--space-100);">
        <div>
          <span class="caption-3" style="color: var(--accent-emerald);">Interactive Bylaws Simulator</span>
          <h3 class="title-1" style="margin-top: var(--space-50);">Test GPA credit cap enforcement</h3>
        </div>
        <i class="ph ph-sliders-horizontal" style="font-size: 20px; color: var(--text-secondary);" aria-hidden="true"></i>
      </div>

      <div class="sim-box">
        <span class="caption-4" style="color: var(--text-secondary);">Select student standing profile</span>
        <div class="sim-controls" role="group" aria-label="GPA standing profiles">
          <button type="button" class="sim-btn button-sm ${activeStudentTier === 'probation' ? 'is-selected' : ''}" data-tier="probation">GPA 1.78 (Probation)</button>
          <button type="button" class="sim-btn button-sm ${activeStudentTier === 'standard' ? 'is-selected' : ''}" data-tier="standard">GPA 2.84 (Standard)</button>
          <button type="button" class="sim-btn button-sm ${activeStudentTier === 'honor' ? 'is-selected' : ''}" data-tier="honor">GPA 3.68 (Honor)</button>
        </div>
      </div>

      <div class="sim-box">
        <div style="display: flex; justify-content: space-between; align-items: center;">
          <span class="caption-1">Permitted term credit load</span>
          <span class="title-3 font-mono">${t.cap} credit hours</span>
        </div>
        <div class="progress-track">
          <div class="progress-fill" style="width: ${barPct}%; background-color: ${t.color};"></div>
        </div>
        <p class="body-6" style="color: var(--text-secondary);">${t.note}</p>
      </div>
    `;

    engineContainer.querySelectorAll('[data-tier]').forEach((btn) => {
      btn.addEventListener('click', () => {
        activeStudentTier = btn.getAttribute('data-tier');
        renderStudentWorkspace();
      });
    });
  }

  function renderAdvisorWorkspace() {
    const statusColor = petitionStatus === 'Approved' ? 'var(--accent-emerald)' : petitionStatus === 'Rejected' ? 'var(--accent-red)' : 'var(--accent-amber)';

    phoneContainer.innerHTML = `
      <div class="phone-preview">
        <div class="phone-header">
          <div>
            <span class="caption-4" style="color: var(--text-secondary);">Advisor queue</span>
            <p class="title-3">Cohort Oversight</p>
          </div>
          <span class="status-tag caption-4 font-mono" style="color: var(--accent-amber);">Risk Filter</span>
        </div>

        <div class="gpa-meter-row">
          <div class="mini-stat-box">
            <span class="caption-4" style="color: var(--text-secondary);">Low Attendance</span>
            <span class="heading-5 font-mono" style="color: var(--accent-red);">Below 75%</span>
            <span class="caption-5" style="color: var(--text-secondary);">Auto Flagged</span>
          </div>
          <div class="mini-stat-box">
            <span class="caption-4" style="color: var(--text-secondary);">Cohort Report</span>
            <span class="heading-5 font-mono">PDF Export</span>
            <span class="caption-5" style="color: var(--text-secondary);">Chair Ready</span>
          </div>
        </div>

        <div class="course-chip-list">
          <div class="course-row">
            <div>
              <p class="body-4">Medical Absence Petition</p>
              <span class="caption-5 font-mono" style="color: var(--text-secondary);">FIN201 Course</span>
            </div>
            <span class="status-tag caption-4 font-mono" style="color: ${statusColor};">${petitionStatus}</span>
          </div>
        </div>
      </div>
    `;

    engineContainer.innerHTML = `
      <div style="display: flex; align-items: center; justify-content: space-between; gap: var(--space-100);">
        <div>
          <span class="caption-3" style="color: var(--accent-emerald);">Advisor Workflow Preview</span>
          <h3 class="title-1" style="margin-top: var(--space-50);">Review student petition and notify</h3>
        </div>
        <i class="ph ph-gavel" style="font-size: 20px; color: var(--text-secondary);" aria-hidden="true"></i>
      </div>

      <div class="sim-box">
        <span class="caption-4 font-mono" style="color: var(--text-secondary);">FIN201 Absence Excuse</span>
        <p class="body-5">Medical clinic documentation submitted for Lecture 4 attendance review.</p>
        <div class="sim-controls" style="margin-top: var(--space-75);">
          <button type="button" class="sim-btn button-sm ${petitionStatus === 'Approved' ? 'is-selected' : ''}" data-decision="Approved">Approve petition</button>
          <button type="button" class="sim-btn button-sm ${petitionStatus === 'Rejected' ? 'is-selected' : ''}" data-decision="Rejected">Decline with note</button>
          <button type="button" class="sim-btn button-sm ${petitionStatus === 'Pending' ? 'is-selected' : ''}" data-decision="Pending">Reset pending</button>
        </div>
      </div>

      <div class="sim-box">
        <span class="caption-1">Instant student notification state</span>
        <p class="body-6" style="color: var(--text-secondary);">
          Current decision status is set to <strong class="font-mono" style="color: ${statusColor};">${petitionStatus}</strong>. Decisions write directly to the student notification inbox and update the unread badge counter.
        </p>
      </div>
    `;

    engineContainer.querySelectorAll('[data-decision]').forEach((btn) => {
      btn.addEventListener('click', () => {
        petitionStatus = btn.getAttribute('data-decision');
        renderAdvisorWorkspace();
      });
    });
  }

  function renderAdminWorkspace() {
    phoneContainer.innerHTML = `
      <div class="phone-preview">
        <div class="phone-header">
          <div>
            <span class="caption-4" style="color: var(--text-secondary);">College DSS</span>
            <p class="title-3">Faculty Telemetry</p>
          </div>
          <span class="status-tag caption-4 font-mono" style="color: var(--accent-emerald);">Live Sync</span>
        </div>

        <div class="gpa-meter-row">
          <div class="mini-stat-box">
            <span class="caption-4" style="color: var(--text-secondary);">Catalog Size</span>
            <span class="heading-5 font-mono">120</span>
            <span class="caption-5" style="color: var(--text-secondary);">Academix Courses</span>
          </div>
          <div class="mini-stat-box">
            <span class="caption-4" style="color: var(--text-secondary);">Section State</span>
            <span class="heading-5 font-mono">Persisted</span>
            <span class="caption-5" style="color: var(--text-secondary);">Open or Closed</span>
          </div>
        </div>

        <div class="course-chip-list">
          <div class="course-row">
            <div>
              <p class="body-4">Semester Timetable</p>
              <span class="caption-5" style="color: var(--text-secondary);">Sunday to Thursday Matrix</span>
            </div>
            <span class="status-tag caption-4 font-mono" style="color: var(--accent-emerald);">Published</span>
          </div>
        </div>
      </div>
    `;

    engineContainer.innerHTML = `
      <div>
        <span class="caption-3" style="color: var(--accent-emerald);">College Analytics and Publishing</span>
        <h3 class="title-1" style="margin-top: var(--space-50);">Live risk computation and calendar control</h3>
      </div>

      <div class="sim-box">
        <div style="display: flex; justify-content: space-between;">
          <span class="caption-1">Course risk detection</span>
          <span class="caption-3 font-mono" style="color: var(--accent-emerald);">Real Database Aggregation</span>
        </div>
        <p class="body-6" style="color: var(--text-secondary);">
          Every metric in College Analytics DSS is computed directly from enrolled student records, attendance logs below 75 percent, and probation counts rather than static figures.
        </p>
      </div>

      <div class="sim-box">
        <div style="display: flex; justify-content: space-between;">
          <span class="caption-1">Academic calendar deadlines</span>
          <span class="caption-3 font-mono">4 Key Milestones</span>
        </div>
        <p class="body-6" style="color: var(--text-secondary);">
          Administrators set Drop and Add, midterm, withdrawal, and final exam dates once, broadcasting daily countdowns to every student device.
        </p>
      </div>
    `;
  }

  function renderWorkspaceFor(role) {
    if (!phoneContainer || !engineContainer) return;
    if (role === 'advisor') renderAdvisorWorkspace();
    else if (role === 'admin') renderAdminWorkspace();
    else renderStudentWorkspace();
  }

  function renderSkeletonState() {
    const skel = `
      <div class="sim-box" aria-hidden="true">
        <div class="skeleton-block" style="width: 45%;"></div>
        <div class="skeleton-block" style="width: 75%; height: 24px;"></div>
        <div class="skeleton-block" style="width: 100%; height: 48px;"></div>
      </div>
    `;
    phoneContainer.innerHTML = skel;
    engineContainer.innerHTML = skel;
  }

  renderWorkspaceFor('student');

  portalTabs.forEach((tab) => {
    tab.addEventListener('click', () => {
      const role = tab.getAttribute('data-portal');
      portalTabs.forEach((t) => {
        t.classList.remove('is-active');
        t.setAttribute('aria-selected', 'false');
      });
      tab.classList.add('is-active');
      tab.setAttribute('aria-selected', 'true');

      if (prefersReducedMotion) {
        renderWorkspaceFor(role);
      } else {
        renderSkeletonState();
        window.setTimeout(() => renderWorkspaceFor(role), 200);
      }
    });
  });

  /* ---------------------------------------------------------
     6. Walkthrough Form Validation
     --------------------------------------------------------- */
  const accessForm = document.getElementById('access-form');
  if (accessForm) {
    const nameInput = document.getElementById('req-name');
    const emailInput = document.getElementById('req-email');
    const roleSelect = document.getElementById('req-role');
    const nameError = document.getElementById('err-name');
    const emailError = document.getElementById('err-email');
    const statusBox = document.getElementById('form-status');
    const submitBtn = document.getElementById('form-submit');
    const emailRegex = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;

    function clearErrors() {
      nameInput.classList.remove('is-invalid');
      emailInput.classList.remove('is-invalid');
      nameError.textContent = '';
      emailError.textContent = '';
      statusBox.hidden = true;
      statusBox.className = 'status-banner';
    }

    accessForm.addEventListener('submit', (e) => {
      e.preventDefault();
      clearErrors();

      const fullName = nameInput.value.trim();
      const email = emailInput.value.trim();
      const role = roleSelect.value;
      let valid = true;

      if (fullName.length < 2) {
        nameInput.classList.add('is-invalid');
        nameError.textContent = 'Enter your full name to continue.';
        valid = false;
      }

      if (!emailRegex.test(email)) {
        emailInput.classList.add('is-invalid');
        emailError.textContent = 'Enter a valid university or personal email address.';
        valid = false;
      }

      if (!valid) {
        statusBox.hidden = false;
        statusBox.className = 'status-banner is-error';
        statusBox.textContent = 'Check the highlighted fields and submit again.';
        return;
      }

      submitBtn.disabled = true;
      submitBtn.textContent = 'Preparing access...';

      window.setTimeout(() => {
        submitBtn.disabled = false;
        submitBtn.textContent = 'Request walkthrough';
        statusBox.hidden = false;
        statusBox.className = 'status-banner is-success';
        statusBox.textContent = `Walkthrough request recorded for ${fullName} (${role}) at ${email}.`;
        accessForm.reset();
      }, 300);
    });
  }
});
