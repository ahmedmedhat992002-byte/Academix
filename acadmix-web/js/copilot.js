// Acadmix AI Copilot Suite (8 Interactive Tools)

(function () {
  const E = () => window.AcadmixEngine;

  function openModal(title, bodyHtml, footHtml = '', large = false) {
    closeModal();
    const wrap = document.createElement('div');
    wrap.id = 'acadmixModal';
    wrap.className = 'modal-backdrop';
    wrap.innerHTML = `
      <div class="modal-box ${large ? 'modal-lg' : ''}" role="dialog" aria-modal="true">
        <div class="modal-head">
          <h3 style="font-size:17px;font-weight:800;display:flex;align-items:center;gap:8px">${title}</h3>
          <button class="icon-btn" onclick="window.AcadmixCopilot.closeModal()" aria-label="Close">
            <i class="ph ph-x"></i>
          </button>
        </div>
        <div class="modal-body" id="modalBody">${bodyHtml}</div>
        ${footHtml ? `<div class="modal-foot">${footHtml}</div>` : ''}
      </div>
    `;
    wrap.addEventListener('click', (e) => {
      if (e.target === wrap) closeModal();
    });
    document.body.appendChild(wrap);
  }

  function closeModal() {
    if (window._pomodoroTimer) {
      clearInterval(window._pomodoroTimer);
      window._pomodoroTimer = null;
    }
    const m = document.getElementById('acadmixModal');
    if (m) m.remove();
  }

  // 1. AI Advising Chatbot
  function openChatbot() {
    const { Store, t, isAr, calcGpa, calcCompletedCredits, calcTermCredits, DegreePlan, getStanding } = E();
    const p = Store.state.profile;
    const gpa = calcGpa(p.passedCoursesWithGrades);
    const done = calcCompletedCredits(p.passedCoursesWithGrades);
    const plan = new DegreePlan(p);
    const rem = plan.remaining(plan.passedSet);

    const welcome = t(
      `Hello ${p.studentName}! Your GPA is ${gpa.toFixed(2)} (${getStanding(gpa, false)}), with ${done} completed credits and ${rem} credits remaining. Ask me anything about courses to register, prerequisites, GPA, graduation, or Academix bylaws.`,
      `أهلاً يا ${p.studentName}! معدلك التراكمي ${gpa.toFixed(2)} (${getStanding(gpa, true)})، وأنهيت ${done} ساعة معتمدة ومتبقي ${rem} ساعة. اسألني عن المواد المتاحة للتسجيل، المتطلبات السابقة، المعدل، التخرج، أو لائحة الكلية.`
    );

    openModal(
      `<i class="ph-fill ph-sparkle" style="color:var(--ai-green)"></i> ${t('Acadmix AI Advisor', 'المستشار الذكي Acadmix')}`,
      `
        <div class="chat-box" id="aiChatBox">
          <div class="chat-msg bot">${welcome}</div>
        </div>
        <div class="row-wrap" style="margin-bottom:10px">
          <button type="button" class="badge badge-blue" onclick="window.AcadmixCopilot._askQuick('recommend')">${t('What should I register?', 'أسجل مواد إيه؟')}</button>
          <button type="button" class="badge badge-teal" onclick="window.AcadmixCopilot._askQuick('credit')">${t('Credit Limit?', 'الحد الأقصى للساعات؟')}</button>
          <button type="button" class="badge badge-purple" onclick="window.AcadmixCopilot._askQuick('unlocks')">${t('What unlocks next?', 'المواد اللي هتتفتح؟')}</button>
          <button type="button" class="badge badge-amber" onclick="window.AcadmixCopilot._askQuick('grad')">${t('Graduation Progress', 'تقدم التخرج')}</button>
        </div>
        <form onsubmit="window.AcadmixCopilot._sendChat(event)" style="display:flex;gap:8px">
          <input class="input" id="aiChatInput" placeholder="${t('Ask your academic advisor (Arabic or English)...', 'اكتب سؤالك الأكاديمي بالعربي أو الإنجليزي...')}" autocomplete="off" required />
          <button class="btn btn-primary" type="submit"><i class="ph-fill ph-paper-plane-right"></i></button>
        </form>
      `
    );

    window.AcadmixCopilot._reply = (rawQ) => {
      const q = String(rawQ || '').trim();
      const lower = q.toLowerCase();
      const replyAr = /[\u0600-\u06FF]/.test(q) || isAr();
      const say = (en, ar) => replyAr ? ar : en;

      const curP = Store.state.profile;
      const curGpa = calcGpa(curP.passedCoursesWithGrades);
      const curDone = calcCompletedCredits(curP.passedCoursesWithGrades);
      const curTermC = calcTermCredits(curP.currentTermCourseCodes);
      const curPlan = new DegreePlan(curP);
      const curRem = curPlan.remaining(curPlan.passedSet);
      const limits = E().getCreditLimits(curP);

      // 1. Specific course code lookup (e.g., MIS302, ACC101)
      const codeMatch = q.toUpperCase().match(/\b[A-Z]{3}\d{3}\b/);
      if (codeMatch) {
        const code = codeMatch[0];
        const c = E().findCourse(code);
        const prereqs = (c.prerequisites || []);
        const missing = prereqs.filter(pr => !curPlan.passedSet.has(pr));
        const status = curPlan.passedSet.has(code)
          ? say('You have already passed this course.', 'أنت اجتزت هذه المادة بالفعل.')
          : (curP.currentTermCourseCodes || []).includes(code)
            ? say('This course is in your current semester plan.', 'هذه المادة مضافة حالياً في خطة الترم.')
            : missing.length === 0
              ? say('You meet all prerequisites and can register for it.', 'أنت مستوفي كل متطلباتها وتقدر تسجلها.')
              : say(`Blocked — missing prerequisites: ${missing.join(', ')}.`, `مغلقة حالياً — ينقصك اجتياز: ${missing.join('، ')}.`);

        return say(
          `<strong>${c.code} — ${c.nameEn}</strong> (${c.credits} C.H., ${c.department})<br/>Prerequisites: ${prereqs.join(', ') || 'None'}<br/>Status: ${status}`,
          `<strong>${c.code} — ${c.nameAr}</strong> (${c.credits} ساعات، قسم ${c.department})<br/>المتطلبات السابقة: ${prereqs.join('، ') || 'لا يوجد'}<br/>الحالة: ${status}`
        );
      }

      // 2. Greetings
      if (/^(hi|hello|hey|salam|اهلا|أهلا|سلام|السلام|ازيك|صباح|مساء)/.test(lower)) {
        return say(
          `Hi ${curP.studentName}! How can I help you today? You can ask me what courses to register, check your GPA (${curGpa.toFixed(2)}), or type any course code like MIS302.`,
          `أهلاً يا ${curP.studentName}! أقدر أساعدك في إيه النهاردة؟ تقدر تسألني تسجل مواد إيه، أو عن معدلك (${curGpa.toFixed(2)})، أو تكتب كود أي مادة زي MIS302.`
        );
      }

      // 3. Recommended / Eligible courses to register
      if (/(recommend|register|should i take|eligible|اسجل|اخد|ترشح|مواد ايه|المتاح|المقررة)/.test(lower)) {
        const { eligible, isSummer } = E().getEligibleTermCourses(curP);
        if (isSummer) {
          return say(
            'Summer offerings require an official published university schedule.',
            'مواد الفصل الصيفي غير متاحة حالياً حتى يتم نشر الجدول الرسمي من الكلية.'
          );
        }
        if (!eligible.length) {
          return say(
            'No eligible courses found for your current year/term. Make sure your passed courses are entered in Academic Setup.',
            'لا توجد مواد متاحة حالياً لسنتك وترمك. تأكد من إدخال المواد التي اجتزتها من "تعديل البيانات والمواد" في ملفك الشخصي.'
          );
        }
        const list = eligible.slice(0, 6).map(c => `<span class="mono">${c.code}</span> (${replyAr ? c.nameAr : c.nameEn})`).join('<br/>• ');
        return say(
          `Based on your ${curP.academicYear} (Term ${curP.currentSemesterNumber}, ${curP.majorDepartment}), you can register:<br/>• ${list}`,
          `بناءً على ${curP.academicYear} (الترم ${curP.currentSemesterNumber}، تخصص ${curP.majorDepartment})، المواد المتاحة لك:<br/>• ${list}`
        );
      }

      // 4. What unlocks next
      if (/(unlock|next|فتح|تتفتح|بعد كده)/.test(lower)) {
        const unlocked = E().getNewlyUnlockedCourses(curP);
        return unlocked.length
          ? say(
              `Completing your selected courses (${curP.currentTermCourseCodes.join(', ')}) will unlock: <strong>${unlocked.join(', ')}</strong>.`,
              `إتمام موادك المختارة (${curP.currentTermCourseCodes.join('، ') || 'لا يوجد'}) سيفتح لك المواد التالية: <strong>${unlocked.join('، ')}</strong>.`
            )
          : say(
              'Select courses in your Course Hub first, and I will tell you which future courses they unlock.',
              'اختر مواد الترم من صفحة "تسجيل المواد" أولاً، وسأخبرك بالمواد التي ستُفتح لك بعدها.'
            );
      }

      // 5. Credit limits & bylaws
      if (/(credit|limit|hour|bylaw|overload|ساع|حد|لائح|أقصى)/.test(lower)) {
        return say(
          `Under Academix Business bylaws, regular semesters allow <strong>6 to 19</strong> credit hours (21 for graduating students). Summer allows up to <strong>9</strong> hours (11 for graduating). You currently have <strong>${curTermC} / ${limits.maxAllowed}</strong> hours selected.`,
          `وفقاً للائحة كلية الدراسات التجارية، الحد المسموح في الترم العادي من <strong>6 إلى 19 ساعة</strong> (21 للخريجين)، وفي الصيفي حتى <strong>9 ساعات</strong> (11 للخريج). أنت مسجل حالياً <strong>${curTermC} / ${limits.maxAllowed}</strong> ساعة.`
        );
      }

      // 6. GPA & Standing
      if (/(gpa|grade|probation|standing|معدل|تراكمي|تقدير|ملاحظ|ارفع)/.test(lower)) {
        if (Object.keys(curP.passedCoursesWithGrades || {}).length === 0) {
          return say(
            'Your GPA is 0.00 because no passed courses have been recorded yet. Go to Profile → Edit Academic Profile to enter your passed grades.',
            'معدلك التراكمي 0.00 لأنك لم تسجل المواد المجتازة بعد. افتح الملف الشخصي ← تعديل البيانات والمواد لإدخال تقديراتك السابقة.'
          );
        }
        return say(
          `Your Cumulative GPA is <strong>${curGpa.toFixed(2)} / 4.00</strong> (${getStanding(curGpa, false)}). Aim for A/A+ in 3-credit Major courses and test scenarios in the GPA What-If Simulator.`,
          `معدلك التراكمي هو <strong>${curGpa.toFixed(2)} / 4.00</strong> (${getStanding(curGpa, true)}). لرفعه، ركز على تقدير A أو A+ في مواد التخصص (3 ساعات) وجرّب محاكي المعدل.`
        );
      }

      // 7. Graduation & Remaining Credits
      if (/(graduat|remain|left|finish|تخرج|متبقي|باقي|فاضل|امتى)/.test(lower)) {
        const est = Math.ceil(curRem / 15);
        return say(
          `You completed <strong>${curDone} / 144</strong> credit hours. You have <strong>${curRem}</strong> credits remaining (about <strong>${est}</strong> regular semesters at 15 hrs/term).`,
          `أنهيت <strong>${curDone} / 144</strong> ساعة معتمدة. متبقي لك <strong>${curRem}</strong> ساعة للتخرج (حوالي <strong>${est}</strong> ترمات بمتوسط 15 ساعة للترم).`
        );
      }

      // 8. Warnings & Attendance
      if (/(warn|attend|absen|انذار|إنذار|غياب|حضور)/.test(lower)) {
        const w = Store.state.warnings || [];
        return w.length
          ? say(
              `You have ${w.length} active warning(s): ${w.map(x => x.messageEn).join(' | ')}`,
              `لديك ${w.length} إنذار نشط: ${w.map(x => x.messageAr).join(' | ')}`
            )
          : say('You have no active attendance or academic warnings.', 'لا توجد لديك أي إنذارات غياب أو إنذارات أكاديمية حالياً.');
      }

      // 9. Advisor & Timetable
      if (/(advisor|schedule|timetable|review|مرشد|جدول|ميعاد|مراجعة)/.test(lower)) {
        const rev = Store.state.advisorReview || { status: 'pending' };
        return say(
          `Your advisor is <strong>${curP.academicAdvisor}</strong>. Registration status: <strong>${rev.status}</strong>. You have ${(Store.state.timetable || []).length} scheduled sessions in your Weekly Timetable.`,
          `مرشدك الأكاديمي هو <strong>${curP.academicAdvisor}</strong>. حالة خطتك: <strong>${rev.status === 'approved' ? 'معتمدة' : rev.status === 'revision_requested' ? 'مطلوب تعديل' : 'قيد المراجعة'}</strong>. لديك ${(Store.state.timetable || []).length} حصص في الجدول الأسبوعي.`
        );
      }

      // 10. Thanks
      if (/(thank|thanks|شكر|تسلم|تمام)/.test(lower)) {
        return say('You are welcome! Good luck this semester!', 'العفو! بالتوفيق في الترم الحالي!');
      }

      // Smart fallback
      return say(
        `I can help with your Academix plan (${curP.majorDepartment}, ${curDone}/144 credits, GPA ${curGpa.toFixed(2)}). Try asking: "What courses should I register?", "What is my credit limit?", "How many credits left?", or type a course code like "MIS302".`,
        `أقدر أساعدك في خطتك الدراسية (${curP.majorDepartment}، ${curDone}/144 ساعة، المعدل ${curGpa.toFixed(2)}). جرب تسألني: "أسجل مواد إيه؟"، "الحد الأقصى للساعات؟"، "فاضل كام ساعة على التخرج؟"، أو اكتب كود مادة مثل "MIS302".`
      );
    };
  }

  function _askQuick(type) {
    const { t } = E();
    const map = {
      recommend: t('What courses should I register this term?', 'أسجل مواد إيه الترم ده؟'),
      credit: t('What is my credit hour limit?', 'ما هو الحد الأقصى للساعات؟'),
      unlocks: t('Which courses will unlock next?', 'إيه المواد اللي هتتفتح بعد الترم الحالي؟'),
      grad: t('How many credits left to graduate?', 'فاضل كام ساعة على التخرج؟')
    };
    const inp = document.getElementById('aiChatInput');
    if (inp) {
      inp.value = map[type] || '';
      _sendChat({ preventDefault: () => {} });
    }
  }

  function _sendChat(e) {
    if (e && e.preventDefault) e.preventDefault();
    const inp = document.getElementById('aiChatInput');
    const box = document.getElementById('aiChatBox');
    if (!inp || !box || !inp.value.trim()) return;
    const q = inp.value.trim();
    inp.value = '';

    const userBubble = document.createElement('div');
    userBubble.className = 'chat-msg user';
    userBubble.textContent = q;
    box.appendChild(userBubble);
    box.scrollTop = box.scrollHeight;

    const typing = document.createElement('div');
    typing.className = 'chat-msg bot';
    typing.innerHTML = '<span class="mono">...</span>';
    box.appendChild(typing);
    box.scrollTop = box.scrollHeight;

    setTimeout(() => {
      typing.innerHTML = window.AcadmixCopilot._reply(q);
      box.scrollTop = box.scrollHeight;
      inp.focus();
    }, 220);
  }

  // 2. GPA What-If Simulator
  function openGpaSimulator() {
    const { Store, t, calcGpa, calcCompletedCredits, findCourse, GRADE_POINTS, getStanding, isAr } = E();
    const p = Store.state.profile;
    const baseGpa = calcGpa(p.passedCoursesWithGrades);
    const baseCreds = calcCompletedCredits(p.passedCoursesWithGrades);
    const termCourses = p.currentTermCourseCodes.map(findCourse);
    const grades = Object.keys(GRADE_POINTS).filter(g => g !== 'F');

    const rows = termCourses.map(c => `
      <div class="course-card" style="padding:10px 14px">
        <div>
          <strong class="mono">${c.code}</strong> — ${isAr() ? c.nameAr : c.nameEn}
          <div style="font-size:12px;color:var(--text-muted)">${c.credits} ${t('Credits', 'ساعات')}</div>
        </div>
        <select class="select sim-grade" data-credits="${c.credits}" style="width:110px" onchange="window.AcadmixCopilot._recalcSim()">
          ${grades.map(g => `<option value="${g}" ${g === 'B+' ? 'selected' : ''}>${g} (${GRADE_POINTS[g]})</option>`).join('')}
        </select>
      </div>
    `).join('');

    openModal(
      `<i class="ph-fill ph-sliders-horizontal" style="color:var(--primary)"></i> ${t('GPA What-If Simulator', 'محاكي المعدل التراكمي (What-If)')}`,
      `
        <div class="grid-2" style="margin-bottom:16px">
          <div class="kpi-card">
            <span class="kpi-top">${t('Current GPA', 'المعدل الحالي')}</span>
            <div class="kpi-value">${baseGpa.toFixed(2)}</div>
            <span class="kpi-sub">${baseCreds} ${t('Credits', 'ساعة')}</span>
          </div>
          <div class="kpi-card" style="border-color:var(--teal)">
            <span class="kpi-top">${t('Projected GPA', 'المعدل المتوقع')}</span>
            <div class="kpi-value" id="simProjectedGpa" style="color:var(--teal)">${baseGpa.toFixed(2)}</div>
            <span class="kpi-sub" id="simStanding">${getStanding(baseGpa, isAr())}</span>
          </div>
        </div>
        <div class="stack-8">${rows || `<p style="color:var(--text-muted)">${t('No current term courses selected.', 'لا توجد مواد مسجلة للترم الحالي.')}</p>`}</div>
      `
    );

    window.AcadmixCopilot._recalcSim = () => {
      let pts = 0, creds = 0;
      for (const [code, g] of Object.entries(p.passedCoursesWithGrades)) {
        const c = findCourse(code);
        pts += (GRADE_POINTS[g] ?? 0) * c.credits;
        creds += c.credits;
      }
      document.querySelectorAll('.sim-grade').forEach(sel => {
        const cr = Number(sel.dataset.credits || 3);
        const gp = GRADE_POINTS[sel.value] ?? 3.0;
        pts += gp * cr;
        creds += cr;
      });
      const proj = creds ? Number((pts / creds).toFixed(2)) : 0;
      document.getElementById('simProjectedGpa').textContent = proj.toFixed(2);
      document.getElementById('simStanding').textContent = getStanding(proj, isAr());
    };
    window.AcadmixCopilot._recalcSim();
  }

  // 3. Final Grade Calculator
  function openFinalCalculator() {
    const { t } = E();
    openModal(
      `<i class="ph-fill ph-calculator" style="color:var(--teal)"></i> ${t('Final Exam Grade Calculator', 'حاسبة درجة الفاينال المطلوبة')}`,
      `
        <div class="stack-12">
          <div class="grid-2">
            <div class="field">
              <label>${t('Current Coursework Score (out of 50)', 'درجة أعمال السنة والميدتيرم (من 50)')}</label>
              <input type="number" id="fgCurrent" class="input" value="38" min="0" max="50" oninput="window.AcadmixCopilot._calcFinal()" />
            </div>
            <div class="field">
              <label>${t('Final Exam Total Marks', 'الدرجة الكلية لامتحان الفاينال')}</label>
              <input type="number" id="fgMax" class="input" value="50" min="10" max="100" oninput="window.AcadmixCopilot._calcFinal()" />
            </div>
          </div>
          <div class="field">
            <label>${t('Target Total Percentage (%)', 'النسبة المئوية المستهدفة (%)')}</label>
            <select id="fgTarget" class="select" onchange="window.AcadmixCopilot._calcFinal()">
              <option value="90">A+ (90%)</option>
              <option value="85" selected>A (85%)</option>
              <option value="80">B+ (80%)</option>
              <option value="75">B (75%)</option>
              <option value="70">C+ (70%)</option>
              <option value="65">C (65%)</option>
              <option value="60">D (60%)</option>
            </select>
          </div>
          <div class="alert alert-teal" id="fgResult"></div>
        </div>
      `
    );
    window.AcadmixCopilot._calcFinal = () => {
      const cur = Number(document.getElementById('fgCurrent').value || 0);
      const maxF = Number(document.getElementById('fgMax').value || 50);
      const targetPct = Number(document.getElementById('fgTarget').value || 85);
      const totalPossible = 50 + maxF;
      const neededTotal = (targetPct / 100) * totalPossible;
      const neededFinal = Math.max(0, Math.round((neededTotal - cur) * 10) / 10);
      const res = document.getElementById('fgResult');
      if (neededFinal > maxF) {
        res.className = 'alert alert-red';
        res.innerHTML = `<i class="ph-fill ph-warning"></i><div>${t(`You need ${neededFinal} / ${maxF} in the final, which exceeds the exam maximum. Try a lower target grade.`, `تحتاج ${neededFinal} من ${maxF} في الفاينال، وهو أعلى من الدرجة النهائية للامتحان.`)}</div>`;
      } else {
        res.className = 'alert alert-teal';
        res.innerHTML = `<i class="ph-fill ph-check-circle"></i><div>${t(`You need at least <strong>${neededFinal} / ${maxF}</strong> (${Math.round((neededFinal / maxF) * 100)}%) in the final exam.`, `تحتاج على الأقل <strong>${neededFinal} من ${maxF}</strong> (${Math.round((neededFinal / maxF) * 100)}%) في امتحان الفاينال.`)}</div>`;
      }
    };
    window.AcadmixCopilot._calcFinal();
  }

  // 4. Course Success Predictor
  function openSuccessPredictor() {
    const { Store, t, findCourse, calcGpa, GRADE_POINTS, getCourseNature, isAr } = E();
    const p = Store.state.profile;
    const gpa = calcGpa(p.passedCoursesWithGrades);
    const items = p.currentTermCourseCodes.map(code => {
      const c = findCourse(code);
      const nature = getCourseNature(c);
      const prereqGrades = (c.prerequisites || []).map(pr => GRADE_POINTS[p.passedCoursesWithGrades[pr]] || 3.0);
      const prereqAvg = prereqGrades.length ? prereqGrades.reduce((a, b) => a + b, 0) / prereqGrades.length : gpa;
      const score = Math.min(98, Math.max(52, Math.round(((gpa * 0.5 + prereqAvg * 0.5) / 4.0) * 100)));
      const badgeClass = score >= 80 ? 'badge-green' : score >= 68 ? 'badge-amber' : 'badge-red';
      return `
        <div class="course-card">
          <div>
            <div class="row-wrap">
              <strong class="mono">${c.code}</strong>
              <span class="badge badge-purple">${nature}</span>
            </div>
            <div style="font-weight:700;margin-top:4px">${isAr() ? c.nameAr : c.nameEn}</div>
            <div style="font-size:12px;color:var(--text-muted)">${t('Prerequisites', 'المتطلبات')}: ${(c.prerequisites || []).join(', ') || t('None', 'لا يوجد')}</div>
          </div>
          <span class="badge ${badgeClass}" style="font-size:13px">${score}% ${t('Success Index', 'مؤشر النجاح')}</span>
        </div>
      `;
    }).join('');

    openModal(
      `<i class="ph-fill ph-trend-up" style="color:var(--purple)"></i> ${t('Course Success Predictor', 'متنبئ النجاح في المواد')}`,
      `<div class="stack-12">${items || t('Select courses in your current semester first.', 'اختر مواد الترم الحالي أولاً.')}</div>`
    );
  }

  // 5. Drop Risk Rescue
  function openDropRiskRescue() {
    const { Store, t, calcGpa, calcTermCredits, getCreditLimits } = E();
    const p = Store.state.profile;
    const gpa = calcGpa(p.passedCoursesWithGrades);
    const termC = calcTermCredits(p.currentTermCourseCodes);
    const limits = getCreditLimits(p);
    const warnings = Store.state.warnings || [];
    const riskLevel = gpa < 2.0 || warnings.length > 0 || termC > limits.maxAllowed ? 'High' : 'Low';

    openModal(
      `<i class="ph-fill ph-lifebuoy" style="color:var(--amber)"></i> ${t('Drop Risk Rescue Plan', 'خطة الإنقاذ الأكاديمي')}`,
      `
        <div class="stack-12">
          <div class="alert ${riskLevel === 'High' ? 'alert-amber' : 'alert-teal'}">
            <i class="ph-fill ph-shield-warning" style="font-size:20px"></i>
            <div>
              <strong>${t('Risk Assessment:', 'تقييم المخاطر:')} ${riskLevel}</strong><br/>
              ${t(`GPA: ${gpa.toFixed(2)} | Term Load: ${termC}/${limits.maxAllowed} hrs | Active Warnings: ${warnings.length}`,
                  `المعدل: ${gpa.toFixed(2)} | ساعات الترم: ${termC}/${limits.maxAllowed} | الإنذارات النشطة: ${warnings.length}`)}
            </div>
          </div>
          <div class="card">
            <h4 style="margin-bottom:8px">${t('Recommended Actions', 'الخطوات المقترحة')}</h4>
            <ul style="padding-inline-start:18px;font-size:13.5px;display:flex;flex-direction:column;gap:6px">
              <li>${t('Prioritize attendance in FIN301 (3/4 absences recorded).', 'الالتزام بالحضور في مادة FIN301 لتفادي الحرمان (3 غيابات من 4).')}</li>
              <li>${t('Keep term load between 12 and 16 credits if GPA drops below 2.2.', 'حافظ على عبء دراسي بين 12 و16 ساعة إذا انخفض المعدل عن 2.2.')}</li>
              <li>${t('Book an advising session before the Add/Drop deadline.', 'احجز جلسة إرشاد أكاديمي قبل انتهاء فترة الحذف والإضافة.')}</li>
            </ul>
          </div>
        </div>
      `
    );
  }

  // 6. Prerequisite Gap Detector
  function openPrereqDetector() {
    const { Store, t, DegreePlan, isAr } = E();
    const plan = new DegreePlan(Store.state.profile);
    const passed = plan.passedSet;
    const blocked = Array.from(plan.coursesMap.values())
      .filter(c => !passed.has(c.code) && (c.prerequisites || []).some(pr => !passed.has(pr)))
      .slice(0, 18);

    const html = blocked.map(c => {
      const missing = c.prerequisites.filter(pr => !passed.has(pr));
      return `
        <div class="course-card">
          <div>
            <strong class="mono">${c.code}</strong> — ${isAr() ? c.nameAr : c.nameEn}
            <div style="font-size:12px;color:var(--red);margin-top:3px">
              ${t('Missing Prerequisites:', 'متطلبات ناقصة:')} <span class="mono">${missing.join(', ')}</span>
            </div>
          </div>
          <span class="badge badge-muted">${c.department}</span>
        </div>
      `;
    }).join('');

    openModal(
      `<i class="ph-fill ph-git-branch" style="color:var(--red)"></i> ${t('Prerequisite Gap Detector', 'كاشف فجوات المتطلبات السابقة')}`,
      `<div class="stack-8">${html || t('No prerequisite gaps detected!', 'لا توجد فجوات متطلبات سابقة!')}</div>`,
      '', true
    );
  }

  // 7. Study Technique & Lecture Quiz AI
  function openStudyTools() {
    const { t } = E();
    let seconds = 25 * 60;
    openModal(
      `<i class="ph-fill ph-brain" style="color:var(--ai-green)"></i> ${t('Study Technique & Lecture Quiz AI', 'أدوات المذاكرة والاختبار الذكي')}`,
      `
        <div class="grid-2">
          <div class="card" style="text-align:center">
            <h4 style="margin-bottom:8px">${t('Pomodoro Focus Timer', 'مؤقت بومودورو للتركيز')}</h4>
            <div id="pomoDisplay" class="mono" style="font-size:36px;font-weight:800;color:var(--primary);margin:10px 0">25:00</div>
            <div class="row-wrap" style="justify-content:center">
              <button class="btn btn-primary btn-sm" id="pomoStartBtn" onclick="window.AcadmixCopilot._togglePomo()">${t('Start', 'ابدأ')}</button>
              <button class="btn btn-outline btn-sm" onclick="window.AcadmixCopilot._resetPomo()">${t('Reset', 'إعادة')}</button>
            </div>
          </div>
          <div class="card">
            <h4 style="margin-bottom:8px">${t('Quick Lecture Quiz Generator', 'مولد أسئلة المحاضرات')}</h4>
            <textarea id="quizSource" class="textarea" rows="3" placeholder="${t('Paste lecture topic (e.g., Database Normalization, NPV, SWOT)...', 'اكتب موضوع المحاضرة لتوليد سؤال تدريبي...')}"></textarea>
            <button class="btn btn-teal btn-sm btn-block" style="margin-top:8px" onclick="window.AcadmixCopilot._genQuiz()">${t('Generate Practice Question', 'توليد سؤال تدريبي')}</button>
          </div>
        </div>
        <div id="quizOutput" style="margin-top:14px"></div>
      `
    );

    const fmt = (s) => `${String(Math.floor(s / 60)).padStart(2, '0')}:${String(s % 60).padStart(2, '0')}`;
    window.AcadmixCopilot._togglePomo = () => {
      if (window._pomodoroTimer) {
        clearInterval(window._pomodoroTimer);
        window._pomodoroTimer = null;
        document.getElementById('pomoStartBtn').textContent = t('Start', 'ابدأ');
      } else {
        document.getElementById('pomoStartBtn').textContent = t('Pause', 'إيقاف مؤقت');
        window._pomodoroTimer = setInterval(() => {
          seconds = Math.max(0, seconds - 1);
          const el = document.getElementById('pomoDisplay');
          if (el) el.textContent = fmt(seconds);
          if (seconds === 0) clearInterval(window._pomodoroTimer);
        }, 1000);
      }
    };
    window.AcadmixCopilot._resetPomo = () => {
      if (window._pomodoroTimer) clearInterval(window._pomodoroTimer);
      window._pomodoroTimer = null;
      seconds = 25 * 60;
      document.getElementById('pomoDisplay').textContent = '25:00';
      document.getElementById('pomoStartBtn').textContent = t('Start', 'ابدأ');
    };
    window.AcadmixCopilot._genQuiz = () => {
      const topic = document.getElementById('quizSource').value.trim() || 'Management Information Systems';
      document.getElementById('quizOutput').innerHTML = `
        <div class="card" style="border-color:var(--teal)">
          <strong>${t('Practice Question on', 'سؤال تدريبي حول')}: ${topic}</strong>
          <p style="margin:8px 0;font-size:13.5px">${t(`Which key principle best ensures strategic alignment and measurable outcomes in ${topic}?`, `ما المبدأ الأساسي الذي يضمن التوافق الاستراتيجي وقياس النتائج في ${topic}؟`)}</p>
          <div class="stack-8">
            <button class="btn btn-outline btn-sm" onclick="window.AcadmixEngine.toast('${t('Correct! Well reasoned.', 'إجابة صحيحة! أحسنت.')}')">A) ${t('Structured data modeling & KPI tracking', 'نمذجة البيانات المهيكلة ومتابعة مؤشرات الأداء')}</button>
            <button class="btn btn-outline btn-sm" onclick="window.AcadmixEngine.toast('${t('Try option A!', 'جرّب الاختيار A!')}')">B) ${t('Ad-hoc manual estimation without metrics', 'التقدير العشوائي بدون مؤشرات قياس')}</button>
          </div>
        </div>
      `;
    };
  }

  // 8. Graduation Planner & Auto Portfolio CV
  function openGraduationPlanner() {
    const { Store, t, DegreePlan, calcGpa, calcCompletedCredits, findCourse, isAr } = E();
    const p = Store.state.profile;
    const plan = new DegreePlan(p);
    const rem = plan.remaining(plan.passedSet);
    const estSemesters = Math.ceil(rem / 15);
    const gpa = calcGpa(p.passedCoursesWithGrades);
    const done = calcCompletedCredits(p.passedCoursesWithGrades);

    openModal(
      `<i class="ph-fill ph-graduation-cap" style="color:var(--primary)"></i> ${t('Graduation Planner & Auto CV', 'مخطط التخرج والسيرة الذاتية')}`,
      `
        <div class="stack-16">
          <div class="grid-3">
            <div class="kpi-card">
              <span class="kpi-top">${t('Completed', 'المكتمل')}</span>
              <div class="kpi-value">${done} / 144</div>
            </div>
            <div class="kpi-card">
              <span class="kpi-top">${t('Remaining', 'المتبقي')}</span>
              <div class="kpi-value" style="color:var(--teal)">${rem} ${t('hrs', 'ساعة')}</div>
            </div>
            <div class="kpi-card">
              <span class="kpi-top">${t('Est. Semesters', 'الترمات المتبقية')}</span>
              <div class="kpi-value">${estSemesters}</div>
            </div>
          </div>
          <div class="card">
            <div class="card-header">
              <span class="card-title"><i class="ph-fill ph-file-text"></i> ${t('Auto-Generated Academic CV', 'السيرة الذاتية الأكاديمية')}</span>
              <button class="btn btn-outline btn-sm" onclick="window.print()"><i class="ph ph-printer"></i> ${t('Print / PDF', 'طباعة / PDF')}</button>
            </div>
            <div style="font-size:13.5px;line-height:1.7">
              <strong style="font-size:16px">${p.studentName}</strong> — <span class="mono">${p.studentId}</span><br/>
              ${p.degreeProgram} | ${t('Major', 'التخصص')}: ${p.majorDepartment} | ${t('Minor', 'الفرعي')}: ${p.minorDepartment}<br/>
              <strong>${t('Cumulative GPA', 'المعدل التراكمي')}:</strong> ${gpa.toFixed(2)} / 4.00<br/>
              <strong>${t('Key Completed Courses', 'أبرز المواد المنجزة')}:</strong>
              ${Object.keys(p.passedCoursesWithGrades).slice(-8).map(c => `${c} (${isAr() ? findCourse(c).nameAr : findCourse(c).nameEn})`).join(' • ')}
            </div>
          </div>
        </div>
      `,
      '', true
    );
  }

  window.AcadmixCopilot = {
    openModal,
    closeModal,
    openChatbot,
    _askQuick,
    _sendChat,
    openGpaSimulator,
    openFinalCalculator,
    openSuccessPredictor,
    openDropRiskRescue,
    openPrereqDetector,
    openStudyTools,
    openGraduationPlanner
  };
})();
