// Acadmix Advisor & Admin Portals

(function () {
  const E = () => window.AcadmixEngine;
  const C = () => window.AcadmixCopilot;

  function renderAdvisorPortal() {
    const { Store, t } = E();
    const students = Store.state.studentsDirectory || [];
    const pendingCount = students.filter(s => s.status === 'pending').length;
    const highRiskCount = students.filter(s => s.risk === 'High').length;

    const rows = students.map(st => {
      const statusBadge = st.status === 'approved'
        ? `<span class="badge badge-green">${t('Approved', 'معتمد')}</span>`
        : st.status === 'revision_requested'
          ? `<span class="badge badge-amber">${t('Revision Requested', 'مطلوب تعديل')}</span>`
          : `<span class="badge badge-blue">${t('Pending Review', 'قيد المراجعة')}</span>`;
      const riskBadge = st.risk === 'High'
        ? `<span class="badge badge-red">${t('High Risk', 'خطر مرتفع')}</span>`
        : st.risk === 'Medium'
          ? `<span class="badge badge-amber">${t('Medium', 'متوسط')}</span>`
          : `<span class="badge badge-teal">${t('On Track', 'منتظم')}</span>`;

      return `
        <tr>
          <td>
            <div style="font-weight:700">${st.name}</div>
            <div class="mono" style="font-size:12px;color:var(--text-muted)">${st.id} • ${st.major}</div>
          </td>
          <td><strong>${st.gpa.toFixed(2)}</strong></td>
          <td>${st.credits} / 144</td>
          <td>${st.attendanceRate}%</td>
          <td>${riskBadge}</td>
          <td>${statusBadge}</td>
          <td>
            <div class="row-wrap">
              <button class="btn btn-primary btn-sm" onclick="window.AcadmixPortals.openStudentReview('${st.id}')">
                <i class="ph ph-clipboard-text"></i> ${t('Review', 'مراجعة')}
              </button>
              <button class="btn btn-outline btn-sm" onclick="window.AcadmixPortals.openWarningModal('${st.id}')">
                <i class="ph ph-warning"></i> ${t('Warn', 'إنذار')}
              </button>
            </div>
          </td>
        </tr>
      `;
    }).join('');

    return `
      <div class="stack-16">
        <div class="hero-banner">
          <div>
            <h2><i class="ph-fill ph-chalkboard-teacher"></i> ${t('Academic Advisor Portal', 'بوابة المرشد الأكاديمي')}</h2>
            <div class="hero-meta">
              <span>${t('Advisor:', 'المرشد:')} ${Store.state.profile.academicAdvisor}</span>
              <span>•</span>
              <span>${t('Faculty of Business & Management (Academix)', 'كلية الدراسات التجارية - Academix')}</span>
            </div>
          </div>
          <button class="btn btn-emerald" onclick="window.print()">
            <i class="ph ph-printer"></i> ${t('Official Advisor Report', 'تقرير المرشد الرسمي')}
          </button>
        </div>

        <div class="grid-4">
          <div class="kpi-card">
            <div class="kpi-top"><span>${t('Assigned Students', 'الطلاب المسجلون')}</span><span class="kpi-icon badge-blue"><i class="ph-fill ph-users"></i></span></div>
            <div class="kpi-value">${students.length}</div>
          </div>
          <div class="kpi-card">
            <div class="kpi-top"><span>${t('Pending Reviews', 'طلبات قيد المراجعة')}</span><span class="kpi-icon badge-amber"><i class="ph-fill ph-hourglass"></i></span></div>
            <div class="kpi-value">${pendingCount}</div>
          </div>
          <div class="kpi-card">
            <div class="kpi-top"><span>${t('At-Risk Students', 'طلاب في خطر أكاديمي')}</span><span class="kpi-icon badge-red"><i class="ph-fill ph-warning-circle"></i></span></div>
            <div class="kpi-value">${highRiskCount}</div>
          </div>
          <div class="kpi-card">
            <div class="kpi-top"><span>${t('Active Petitions', 'الالتماسات النشطة')}</span><span class="kpi-icon badge-teal"><i class="ph-fill ph-file-text"></i></span></div>
            <div class="kpi-value">${(Store.state.petitions || []).length}</div>
          </div>
        </div>

        <div class="card">
          <div class="card-header">
            <span class="card-title"><i class="ph-fill ph-list-checks"></i> ${t('Assigned Student Directory & Registration Review', 'دليل الطلاب ومراجعة التسجيل')}</span>
          </div>
          <div class="table-wrap">
            <table class="data-table">
              <thead>
                <tr>
                  <th>${t('Student', 'الطالب')}</th>
                  <th>${t('GPA', 'المعدل')}</th>
                  <th>${t('Credits', 'الساعات')}</th>
                  <th>${t('Attendance', 'الحضور')}</th>
                  <th>${t('Risk', 'المخاطر')}</th>
                  <th>${t('Status', 'الحالة')}</th>
                  <th>${t('Actions', 'الإجراءات')}</th>
                </tr>
              </thead>
              <tbody>${rows}</tbody>
            </table>
          </div>
        </div>
      </div>
    `;
  }

  function openStudentReview(studentId) {
    const { Store, t, findCourse, isAr } = E();
    const st = Store.state.studentsDirectory.find(s => s.id === studentId);
    if (!st) return;

    const courseBadges = (st.currentCourses || []).map(code => {
      const c = findCourse(code);
      return `<span class="badge badge-blue mono">${code} — ${isAr() ? c.nameAr : c.nameEn} (${c.credits}h)</span>`;
    }).join('');

    const allOptions = (window.ACADEMIX_COURSES || []).slice(0, 40).map(c =>
      `<option value="${c.code}">${c.code} - ${isAr() ? c.nameAr : c.nameEn}</option>`
    ).join('');

    C().openModal(
      `<i class="ph-fill ph-user-focus"></i> ${t('Review Registration:', 'مراجعة تسجيل:')} ${st.name}`,
      `
        <div class="stack-16">
          <div class="grid-3">
            <div class="kpi-card"><span class="kpi-top">ID</span><div class="kpi-value mono" style="font-size:18px">${st.id}</div></div>
            <div class="kpi-card"><span class="kpi-top">GPA</span><div class="kpi-value" style="font-size:20px">${st.gpa.toFixed(2)}</div></div>
            <div class="kpi-card"><span class="kpi-top">${t('Attendance', 'الحضور')}</span><div class="kpi-value" style="font-size:20px">${st.attendanceRate}%</div></div>
          </div>
          <div>
            <strong style="display:block;margin-bottom:8px">${t('Registered Courses', 'المواد المسجلة')}</strong>
            <div class="row-wrap">${courseBadges}</div>
          </div>
          <div class="card" style="background:var(--surface-2)">
            <h4 style="margin-bottom:10px">${t('Request Course Replacement (Optional)', 'طلب استبدال مادة (اختياري)')}</h4>
            <div class="grid-2">
              <div class="field">
                <label>${t('Course to Replace', 'المادة المطلوب استبدالها')}</label>
                <select id="revCourse" class="select">
                  ${(st.currentCourses || []).map(c => `<option value="${c}">${c}</option>`).join('')}
                </select>
              </div>
              <div class="field">
                <label>${t('Suggested Replacement', 'المادة البديلة المقترحة')}</label>
                <select id="repCourse" class="select">${allOptions}</select>
              </div>
            </div>
            <div class="field" style="margin-top:10px">
              <label>${t('Advisor Reason / Note', 'سبب التعديل / ملاحظة المرشد')}</label>
              <textarea id="revNote" class="textarea" rows="2" placeholder="${t('e.g., Replace ACC301 with BUS102 to balance workload...', 'مثال: استبدال المادة لتخفيف العبء الدراسي...')}"></textarea>
            </div>
          </div>
        </div>
      `,
      `
        <button class="btn btn-outline" onclick="window.AcadmixPortals.submitDecision('${st.id}', 'revision_requested')">
          <i class="ph ph-arrow-u-up-left"></i> ${t('Request Revision', 'طلب تعديل')}
        </button>
        <button class="btn btn-emerald" onclick="window.AcadmixPortals.submitDecision('${st.id}', 'approved')">
          <i class="ph-fill ph-check-circle"></i> ${t('Approve Plan', 'اعتماد الخطة')}
        </button>
      `,
      true
    );
  }

  function submitDecision(studentId, decision) {
    const { Store, t, toast } = E();
    const st = Store.state.studentsDirectory.find(s => s.id === studentId);
    if (!st) return;
    st.status = decision;

    const revCourse = document.getElementById('revCourse')?.value || '';
    const repCourse = document.getElementById('repCourse')?.value || '';
    const note = document.getElementById('revNote')?.value.trim() || '';

    if (studentId === Store.state.profile.studentId) {
      Store.state.advisorReview = {
        status: decision,
        reviewCourse: decision === 'revision_requested' ? revCourse : '',
        replacementCourse: decision === 'revision_requested' ? repCourse : '',
        note: note || (decision === 'approved' ? t('Your semester plan is approved.', 'تم اعتماد خطتك الدراسية.') : t('Please review your course selection.', 'يرجى مراجعة مواد الترم.'))
      };
      Store.state.notifications.unshift({
        id: 'n_' + Date.now(),
        titleEn: decision === 'approved' ? 'Registration Approved' : 'Advisor Requested Revision',
        titleAr: decision === 'approved' ? 'تم اعتماد تسجيلك' : 'المرشد طلب تعديل التسجيل',
        bodyEn: Store.state.advisorReview.note,
        bodyAr: Store.state.advisorReview.note,
        time: t('Just now', 'الآن'),
        read: false
      });
    }
    Store.emit();
    C().closeModal();
    toast(decision === 'approved' ? t('Plan approved!', 'تم اعتماد الخطة!') : t('Revision request sent!', 'تم إرسال طلب التعديل!'));
  }

  function openWarningModal(studentId) {
    const { Store, t, toast } = E();
    const st = Store.state.studentsDirectory.find(s => s.id === studentId);
    if (!st) return;

    C().openModal(
      `<i class="ph-fill ph-warning" style="color:var(--red)"></i> ${t('Send Course Warning', 'إرسال إنذار مادة')} — ${st.name}`,
      `
        <div class="stack-12">
          <div class="field">
            <label>${t('Course Code', 'كود المادة')}</label>
            <select id="warnCourse" class="select">
              ${(st.currentCourses || []).map(c => `<option value="${c}">${c}</option>`).join('')}
            </select>
          </div>
          <div class="field">
            <label>${t('Warning Message', 'نص الإنذار')}</label>
            <textarea id="warnMsg" class="textarea" rows="3" placeholder="${t('Attendance dropped below 75%...', 'نسبة الحضور انخفضت عن الحد المسموح...')}"></textarea>
          </div>
        </div>
      `,
      `<button class="btn btn-danger" id="sendWarnBtn">${t('Send Warning', 'إرسال الإنذار')}</button>`
    );

    document.getElementById('sendWarnBtn').onclick = () => {
      const code = document.getElementById('warnCourse').value;
      const msg = document.getElementById('warnMsg').value.trim() || t('Attendance warning issued by advisor.', 'إنذار غياب صادر من المرشد الأكاديمي.');
      if (studentId === Store.state.profile.studentId) {
        Store.state.warnings.unshift({
          id: 'w_' + Date.now(),
          courseCode: code,
          absences: 4,
          threshold: 4,
          messageEn: `${code}: ${msg}`,
          messageAr: `${code}: ${msg}`
        });
      }
      Store.emit();
      C().closeModal();
      toast(t('Warning issued to student.', 'تم إرسال الإنذار للطالب.'));
    };
  }

  function renderAdminPortal() {
    const { Store, t, isAr, findCourse } = E();
    const students = Store.state.studentsDirectory || [];
    const avgGpa = (students.reduce((a, s) => a + s.gpa, 0) / Math.max(1, students.length)).toFixed(2);
    const petitions = Store.state.petitions || [];
    const timetable = Store.state.timetable || [];

    const petitionRows = petitions.map(p => `
      <tr>
        <td><strong>${p.studentName}</strong><div class="mono" style="font-size:12px;color:var(--text-muted)">${p.studentId}</div></td>
        <td><span class="badge badge-purple">${p.type}</span></td>
        <td style="max-width:260px">${p.details}</td>
        <td><span class="badge ${p.status === 'Approved' ? 'badge-green' : p.status === 'Rejected' ? 'badge-red' : 'badge-amber'}">${p.status}</span></td>
        <td>
          <div class="row-wrap">
            <button class="btn btn-emerald btn-sm" onclick="window.AcadmixPortals.handlePetition('${p.id}','Approved')">${t('Approve', 'قبول')}</button>
            <button class="btn btn-outline btn-sm" onclick="window.AcadmixPortals.handlePetition('${p.id}','Rejected')">${t('Reject', 'رفض')}</button>
          </div>
        </td>
      </tr>
    `).join('');

    const ttRows = timetable.map(slot => {
      const c = findCourse(slot.code);
      return `
        <tr>
          <td class="mono"><strong>${slot.code}</strong></td>
          <td>${isAr() ? c.nameAr : c.nameEn}</td>
          <td>${slot.day}</td>
          <td class="mono">${slot.time}</td>
          <td>${slot.room}</td>
          <td><span class="badge badge-teal">${slot.type}</span></td>
          <td><button class="btn btn-outline btn-sm" onclick="window.AcadmixPortals.deleteSlot('${slot.id}')"><i class="ph ph-trash"></i></button></td>
        </tr>
      `;
    }).join('');

    return `
      <div class="stack-16">
        <div class="hero-banner">
          <div>
            <h2><i class="ph-fill ph-buildings"></i> ${t('College Admin & DSS Portal', 'بوابة إدارة الكلية ودعم القرار')}</h2>
            <div class="hero-meta">
              <span>${t('Faculty of Business & Management (Academix)', 'كلية الدراسات التجارية وإدارة الأعمال')}</span>
            </div>
          </div>
          <button class="btn btn-emerald" onclick="window.AcadmixPortals.openAddSlotModal()">
            <i class="ph ph-plus-circle"></i> ${t('Publish Timetable Slot', 'إضافة موعد للجدول')}
          </button>
        </div>

        <div class="grid-4">
          <div class="kpi-card"><div class="kpi-top"><span>${t('Total Students', 'إجمالي الطلاب')}</span></div><div class="kpi-value">${students.length}</div></div>
          <div class="kpi-card"><div class="kpi-top"><span>${t('College Avg GPA', 'متوسط معدل الكلية')}</span></div><div class="kpi-value" style="color:var(--teal)">${avgGpa}</div></div>
          <div class="kpi-card"><div class="kpi-top"><span>${t('Active Catalog Courses', 'مقررات اللائحة')}</span></div><div class="kpi-value">${(window.ACADEMIX_COURSES || []).length}</div></div>
          <div class="kpi-card"><div class="kpi-top"><span>${t('Open Petitions', 'الالتماسات')}</span></div><div class="kpi-value">${petitions.filter(p => p.status === 'Pending').length}</div></div>
        </div>

        <div class="grid-2">
          <div class="card">
            <div class="card-header"><span class="card-title"><i class="ph-fill ph-chart-bar"></i> ${t('College GPA Distribution', 'توزيع المعدلات التراكمية')}</span></div>
            <canvas id="adminGpaChart" height="200"></canvas>
          </div>
          <div class="card">
            <div class="card-header"><span class="card-title"><i class="ph-fill ph-chart-pie"></i> ${t('Enrollment by Department', 'التوزيع حسب التخصص')}</span></div>
            <canvas id="adminDeptChart" height="200"></canvas>
          </div>
        </div>

        <div class="card">
          <div class="card-header"><span class="card-title"><i class="ph-fill ph-calendar-check"></i> ${t('Semester Timetable Manager', 'إدارة الجدول الدراسي')}</span></div>
          <div class="table-wrap">
            <table class="data-table">
              <thead><tr><th>${t('Code', 'الكود')}</th><th>${t('Course', 'المادة')}</th><th>${t('Day', 'اليوم')}</th><th>${t('Time', 'الوقت')}</th><th>${t('Room', 'القاعة')}</th><th>${t('Type', 'النوع')}</th><th></th></tr></thead>
              <tbody>${ttRows}</tbody>
            </table>
          </div>
        </div>

        <div class="card">
          <div class="card-header"><span class="card-title"><i class="ph-fill ph-stamp"></i> ${t('Academic Petitions Review', 'مراجعة الالتماسات الأكاديمية')}</span></div>
          <div class="table-wrap">
            <table class="data-table">
              <thead><tr><th>${t('Student', 'الطالب')}</th><th>${t('Type', 'النوع')}</th><th>${t('Details', 'التفاصيل')}</th><th>${t('Status', 'الحالة')}</th><th>${t('Action', 'الإجراء')}</th></tr></thead>
              <tbody>${petitionRows}</tbody>
            </table>
          </div>
        </div>
      </div>
    `;
  }

  function mountAdminCharts() {
    if (typeof Chart === 'undefined') return;
    const gCtx = document.getElementById('adminGpaChart');
    const dCtx = document.getElementById('adminDeptChart');
    if (gCtx) {
      new Chart(gCtx, {
        type: 'bar',
        data: {
          labels: ['< 2.0', '2.0 - 2.5', '2.5 - 3.0', '3.0 - 3.5', '3.5 - 4.0'],
          datasets: [{ label: 'Students', data: [14, 42, 68, 85, 51], backgroundColor: '#1E3A8A', borderRadius: 8 }]
        },
        options: { responsive: true, plugins: { legend: { display: false } } }
      });
    }
    if (dCtx) {
      new Chart(dCtx, {
        type: 'doughnut',
        data: {
          labels: ['MIS', 'Finance', 'Marketing', 'Accounting', 'E-Commerce', 'Management'],
          datasets: [{ data: [82, 46, 39, 44, 28, 21], backgroundColor: ['#1E3A8A', '#0D9488', '#7C3AED', '#2563EB', '#06B6D4', '#F59E0B'] }]
        },
        options: { responsive: true }
      });
    }
  }

  function handlePetition(id, status) {
    const { Store, t, toast } = E();
    const p = Store.state.petitions.find(x => x.id === id);
    if (p) p.status = status;
    Store.emit();
    toast(t(`Petition ${status}`, `تم تحديث حالة الالتماس إلى ${status}`));
  }

  function deleteSlot(id) {
    const { Store, t, toast } = E();
    Store.state.timetable = Store.state.timetable.filter(x => x.id !== id);
    Store.emit();
    toast(t('Timetable slot removed', 'تم حذف الموعد من الجدول'));
  }

  function openAddSlotModal() {
    const { Store, t, toast, isAr } = E();
    const opts = (window.ACADEMIX_COURSES || []).slice(0, 50).map(c =>
      `<option value="${c.code}">${c.code} - ${isAr() ? c.nameAr : c.nameEn}</option>`
    ).join('');
    C().openModal(
      `<i class="ph-fill ph-calendar-plus"></i> ${t('Add Timetable Slot', 'إضافة موعد للجدول')}`,
      `
        <div class="stack-12">
          <div class="field"><label>${t('Course', 'المادة')}</label><select id="ttCode" class="select">${opts}</select></div>
          <div class="grid-2">
            <div class="field"><label>${t('Day', 'اليوم')}</label>
              <select id="ttDay" class="select">
                <option>Sunday</option><option>Monday</option><option>Tuesday</option><option>Wednesday</option><option>Thursday</option>
              </select>
            </div>
            <div class="field"><label>${t('Time', 'الوقت')}</label><input id="ttTime" class="input" value="14:00 - 16:00" /></div>
          </div>
          <div class="grid-2">
            <div class="field"><label>${t('Room / Lab', 'القاعة / المعمل')}</label><input id="ttRoom" class="input" value="Hall B1" /></div>
            <div class="field"><label>${t('Type', 'النوع')}</label><select id="ttType" class="select"><option>Lecture</option><option>Lab</option><option>Section</option></select></div>
          </div>
        </div>
      `,
      `<button class="btn btn-primary" id="saveTtBtn">${t('Publish Slot', 'نشر الموعد')}</button>`
    );
    document.getElementById('saveTtBtn').onclick = () => {
      Store.state.timetable.push({
        id: 't_' + Date.now(),
        code: document.getElementById('ttCode').value,
        day: document.getElementById('ttDay').value,
        time: document.getElementById('ttTime').value,
        room: document.getElementById('ttRoom').value,
        type: document.getElementById('ttType').value,
        instructor: 'Faculty Staff'
      });
      Store.emit();
      C().closeModal();
      toast(t('Timetable published!', 'تم نشر الموعد وتحديث جداول الطلاب!'));
    };
  }

  window.AcadmixPortals = {
    renderAdvisorPortal,
    renderAdminPortal,
    mountAdminCharts,
    openStudentReview,
    submitDecision,
    openWarningModal,
    handlePetition,
    deleteSlot,
    openAddSlotModal
  };
})();
