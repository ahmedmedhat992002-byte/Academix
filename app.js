/* ==========================================================================
   ACADEMIC PERFORMANCE ANALYSIS & RECOMMENDATION SYSTEM (APARS)
   Interactive Prototype Controller & Figma Presentation Logic
   ========================================================================== */

let currentZoom = 1.0;
let currentActiveSimScreen = 'home';
let gpaChartInstance = null;

// Initialize when DOM loads
document.addEventListener('DOMContentLoaded', () => {
  initGpaChart();
  setupInteractions();
});

/* ==========================================================================
   1. CHART.JS INITIALIZATION (GPA PROGRESSION)
   ========================================================================== */
function initGpaChart() {
  const ctx = document.getElementById('gpaProgressChart');
  if (!ctx) return;

  const chartContext = ctx.getContext('2d');

  // Create gradient
  const gradient = chartContext.createLinearGradient(0, 0, 0, 150);
  gradient.addColorStop(0, 'rgba(13, 148, 136, 0.35)');
  gradient.addColorStop(1, 'rgba(30, 58, 138, 0.0)');

  if (gpaChartInstance) {
    gpaChartInstance.destroy();
  }

  gpaChartInstance = new Chart(ctx, {
    type: 'line',
    data: {
      labels: ['Fall 22', 'Spring 23', 'Fall 23', 'Spring 24', 'Fall 24', 'Spring 25 (Now)'],
      datasets: [
        {
          label: 'Cumulative GPA',
          data: [3.10, 3.22, 3.28, 3.35, 3.42, 3.45],
          borderColor: '#0D9488',
          borderWidth: 3,
          backgroundColor: gradient,
          fill: true,
          tension: 0.4,
          pointBackgroundColor: '#1E3A8A',
          pointBorderColor: '#FFFFFF',
          pointBorderWidth: 2,
          pointRadius: 4.5,
          pointHoverRadius: 7,
        },
        {
          label: 'Target Honor (3.50)',
          data: [3.50, 3.50, 3.50, 3.50, 3.50, 3.50],
          borderColor: '#F59E0B',
          borderWidth: 1.5,
          borderDash: [5, 5],
          pointRadius: 0,
          fill: false,
        }
      ]
    },
    options: {
      responsive: true,
      maintainAspectRatio: false,
      plugins: {
        legend: {
          display: false
        },
        tooltip: {
          backgroundColor: '#0F172A',
          titleFont: { family: 'Plus Jakarta Sans', size: 11, weight: 'bold' },
          bodyFont: { family: 'Inter', size: 11 },
          padding: 8,
          cornerRadius: 8,
          displayColors: false,
          callbacks: {
            label: function(context) {
              return `GPA: ${context.parsed.y.toFixed(2)} / 4.0`;
            }
          }
        }
      },
      scales: {
        x: {
          grid: {
            display: false,
            drawBorder: false,
          },
          ticks: {
            font: { family: 'Inter', size: 9 },
            color: '#94A3B8'
          }
        },
        y: {
          min: 2.8,
          max: 4.0,
          grid: {
            color: '#F1F5F9',
            drawBorder: false,
          },
          ticks: {
            stepSize: 0.4,
            font: { family: 'Inter', size: 9 },
            color: '#94A3B8',
            callback: function(val) {
              return val.toFixed(1);
            }
          }
        }
      }
    }
  });
}

/* ==========================================================================
   2. VIEW SWITCHING (CANVAS / SIMULATOR / TOKENS / FLUTTER)
   ========================================================================== */
function switchView(viewName) {
  const canvasView = document.getElementById('canvasView');
  const simView = document.getElementById('simulatorView');
  const tokensView = document.getElementById('tokensView');
  const flutterView = document.getElementById('flutterView');

  // Deactivate all toolbar buttons
  document.querySelectorAll('.view-tab').forEach(btn => btn.classList.remove('active'));

  // Hide all sections
  canvasView.style.display = 'none';
  simView.style.display = 'none';
  tokensView.style.display = 'none';
  flutterView.style.display = 'none';

  if (viewName === 'canvas') {
    canvasView.style.display = 'flex';
    document.getElementById('btnCanvasView').classList.add('active');
  } else if (viewName === 'simulator') {
    simView.style.display = 'flex';
    document.getElementById('btnSimView').classList.add('active');
    loadSimScreen(currentActiveSimScreen);
  } else if (viewName === 'tokens') {
    tokensView.style.display = 'block';
    document.getElementById('btnTokensView').classList.add('active');
  } else if (viewName === 'flutter') {
    flutterView.style.display = 'block';
    document.getElementById('btnFlutterView').classList.add('active');
  }
}

/* ==========================================================================
   3. ZOOM CONTROLS
   ========================================================================== */
function adjustZoom(delta) {
  currentZoom = Math.min(Math.max(currentZoom + delta, 0.4), 1.6);
  applyZoom();
}

function resetZoom() {
  currentZoom = 1.0;
  applyZoom();
}

function applyZoom() {
  const container = document.getElementById('canvasView');
  const display = document.getElementById('zoomDisplay');
  if (container) {
    container.style.transform = `scale(${currentZoom})`;
  }
  if (display) {
    display.textContent = `${Math.round(currentZoom * 100)}%`;
  }
}

/* ==========================================================================
   4. SPECS INSPECTOR TOGGLE
   ========================================================================== */
function toggleInspector() {
  document.body.classList.toggle('specs-inspect-mode');
  const inspectBtn = document.getElementById('inspectBtn');
  if (document.body.classList.contains('specs-inspect-mode')) {
    inspectBtn.classList.add('active');
    inspectBtn.innerHTML = '<i class="ph ph-check"></i><span>Specs Active</span>';
  } else {
    inspectBtn.classList.remove('active');
    inspectBtn.innerHTML = '<i class="ph ph-ruler"></i><span>Specs Overlay</span>';
  }
}

/* ==========================================================================
   5. NAVIGATION & SCREEN SWITCHING
   ========================================================================== */
function goToScreen(screenKey) {
  // If we're in canvas mode, smoothly scroll to that screen
  const isCanvasVisible = document.getElementById('canvasView').style.display !== 'none';
  if (isCanvasVisible) {
    const targetWrapper = document.querySelector(`.screen-wrapper[data-screen-id="${screenKey}"]`);
    if (targetWrapper) {
      targetWrapper.scrollIntoView({ behavior: 'smooth', block: 'center', inline: 'center' });
    }
  } else {
    // We are in simulator mode
    loadSimScreen(screenKey);
  }
}

function loadSimScreen(screenKey) {
  currentActiveSimScreen = screenKey;

  // Update simulator buttons
  document.querySelectorAll('.sim-nav-btn').forEach(btn => {
    btn.classList.remove('active');
    if (btn.getAttribute('onclick')?.includes(screenKey)) {
      btn.classList.add('active');
    }
  });

  const originalFrame = document.getElementById(`frame-${screenKey}`);
  const simContainer = document.getElementById('simLivePhoneFrame');

  if (originalFrame && simContainer) {
    // Clone contents into simulator frame
    simContainer.innerHTML = originalFrame.innerHTML;

    // Re-initialize chart if we loaded the home dashboard into simulator
    if (screenKey === 'home') {
      const simCanvas = simContainer.querySelector('#gpaProgressChart');
      if (simCanvas) {
        simCanvas.id = 'gpaProgressChart_sim';
        const ctx = simCanvas.getContext('2d');
        const grad = ctx.createLinearGradient(0, 0, 0, 150);
        grad.addColorStop(0, 'rgba(13, 148, 136, 0.35)');
        grad.addColorStop(1, 'rgba(30, 58, 138, 0.0)');
        new Chart(ctx, {
          type: 'line',
          data: {
            labels: ['Fall 22', 'Spring 23', 'Fall 23', 'Spring 24', 'Fall 24', 'Spring 25'],
            datasets: [
              {
                label: 'GPA',
                data: [3.10, 3.22, 3.28, 3.35, 3.42, 3.45],
                borderColor: '#0D9488',
                borderWidth: 3,
                backgroundColor: grad,
                fill: true,
                tension: 0.4,
                pointBackgroundColor: '#1E3A8A',
                pointBorderColor: '#FFF',
                pointRadius: 4,
              }
            ]
          },
          options: {
            responsive: true,
            maintainAspectRatio: false,
            plugins: { legend: { display: false } },
            scales: {
              x: { grid: { display: false }, ticks: { font: { size: 9 }, color: '#94A3B8' } },
              y: { min: 2.8, max: 4.0, grid: { color: '#F1F5F9' }, ticks: { font: { size: 9 }, color: '#94A3B8' } }
            }
          }
        });
      }
    }
  }
}

/* ==========================================================================
   6. INTERACTIVE ACTIONS (ROLE SELECTOR, PASSWORD TOGGLE, MODAL)
   ========================================================================== */
function selectRole(buttonEl, roleName) {
  const parent = buttonEl.closest('.segmented-control');
  if (parent) {
    parent.querySelectorAll('.segment-btn').forEach(b => b.classList.remove('active'));
    buttonEl.classList.add('active');
  }

  // Update email placeholder depending on role
  const form = buttonEl.closest('.screen-wrapper')?.querySelector('.auth-form') || document.querySelector('.auth-form');
  const emailInput = form?.querySelector('#univ-email');
  if (emailInput) {
    if (roleName === 'Student') {
      emailInput.value = 's.rahmani@univ.edu';
      emailInput.placeholder = 'student.id@univ.edu';
    } else if (roleName === 'Advisor') {
      emailInput.value = 'prof.vance@univ.edu';
      emailInput.placeholder = 'faculty.name@univ.edu';
    } else {
      emailInput.value = 'admin.portal@univ.edu';
      emailInput.placeholder = 'admin@univ.edu';
    }
  }
}

function togglePasswordVisibility(inputId, toggleBtn) {
  const input = document.getElementById(inputId) || toggleBtn.parentElement.querySelector('input');
  if (input) {
    if (input.type === 'password') {
      input.type = 'text';
      toggleBtn.innerHTML = '<i class="ph ph-eye-slash"></i>';
    } else {
      input.type = 'password';
      toggleBtn.innerHTML = '<i class="ph ph-eye"></i>';
    }
  }
}

function switchFilterTab(buttonEl, category) {
  const parent = buttonEl.parentElement;
  parent.querySelectorAll('.filter-chip').forEach(c => c.classList.remove('active'));
  buttonEl.classList.add('active');

  const container = document.getElementById('recommendationsList');
  if (!container) return;

  if (category === 'careers') {
    container.innerHTML = `
      <div class="recommendation-card">
        <div class="rec-card-top">
          <div class="match-badge high-match"><i class="ph-fill ph-sparkle"></i> 98% Skill Synergy</div>
          <span class="difficulty-tag advanced">High Growth</span>
        </div>
        <div class="course-main-info">
          <span class="course-code">TRACK #01 • CAREER ROADMAP</span>
          <h3 class="course-name">Applied Artificial Intelligence Engineer</h3>
          <p class="course-instructor"><i class="ph ph-briefcase"></i> 4 Prerequisite Courses Completed</p>
        </div>
        <div class="impact-metrics-row">
          <div class="impact-item">
            <span class="impact-label">Market Readiness</span>
            <span class="impact-value positive">88% Ready</span>
          </div>
          <div class="impact-item">
            <span class="impact-label">Key Missing Skill</span>
            <span class="impact-value highlight">Distributed PyTorch</span>
          </div>
        </div>
        <button class="plan-action-btn added"><i class="ph ph-check-circle"></i> Active Career Pathway</button>
      </div>

      <div class="recommendation-card">
        <div class="rec-card-top">
          <div class="match-badge high-match"><i class="ph-fill ph-sparkle"></i> 91% Skill Synergy</div>
          <span class="difficulty-tag intermediate">High Demand</span>
        </div>
        <div class="course-main-info">
          <span class="course-code">TRACK #02 • CAREER ROADMAP</span>
          <h3 class="course-name">Cloud Systems & DevOps Architect</h3>
          <p class="course-instructor"><i class="ph ph-briefcase"></i> 3 Courses Completed</p>
        </div>
        <div class="impact-metrics-row">
          <div class="impact-item">
            <span class="impact-label">Market Readiness</span>
            <span class="impact-value positive">76% Ready</span>
          </div>
          <div class="impact-item">
            <span class="impact-label">Recommended Elective</span>
            <span class="impact-value highlight">CS-465 Cloud</span>
          </div>
        </div>
        <button class="plan-action-btn" onclick="this.classList.toggle('added'); this.innerHTML = '<i class=\\'ph ph-check-circle\\'></i> Added to Career Plan'"><i class="ph ph-plus-circle"></i> Add Track</button>
      </div>
    `;
  } else if (category === 'resources') {
    container.innerHTML = `
      <div class="recommendation-card booster-card">
        <div class="rec-card-top">
          <div class="match-badge booster-match"><i class="ph-fill ph-book-bookmark"></i> High Yield</div>
          <span class="difficulty-tag foundational">Interactive Lab</span>
        </div>
        <div class="course-main-info">
          <span class="course-code">STUDY PACK • MATH COMPACT</span>
          <h3 class="course-name">Numerical Optimization Workshop & Problem Sets</h3>
          <p class="course-instructor"><i class="ph ph-chalkboard"></i> Curated by Dept. of Mathematics</p>
        </div>
        <div class="impact-metrics-row">
          <div class="impact-item">
            <span class="impact-label">Expected Competency Boost</span>
            <span class="impact-value positive">+12% in Math</span>
          </div>
          <div class="impact-item">
            <span class="impact-label">Format</span>
            <span class="impact-value highlight">Video & Colab Notebooks</span>
          </div>
        </div>
        <button class="plan-action-btn" onclick="alert('Accessing University LMS Study Pack: Numerical Optimization')"><i class="ph ph-arrow-square-out"></i> Launch Interactive Pack</button>
      </div>
    `;
  } else {
    // Reload original electives
    location.reload();
  }
}

function toggleAddToPlan(btn, courseCode) {
  if (btn.classList.contains('added')) {
    btn.classList.remove('added');
    btn.innerHTML = `<i class="ph ph-plus-circle"></i><span>Add to Plan</span>`;
  } else {
    btn.classList.add('added');
    btn.innerHTML = `<i class="ph-fill ph-check-circle"></i><span>Enrolled in Plan</span>`;
  }
}

/* ==========================================================================
   7. SIGN OUT MODAL CONTROLS
   ========================================================================== */
function openSignOutModal() {
  const modal = document.getElementById('signOutModalBackdrop');
  if (modal) {
    modal.classList.add('active');
  }
}

function closeSignOutModal() {
  const modal = document.getElementById('signOutModalBackdrop');
  if (modal) {
    modal.classList.remove('active');
  }
}

function openFigmaExportModal() {
  const modal = document.getElementById('figmaGuideModal');
  if (modal) {
    modal.style.display = 'flex';
  }
}

function closeFigmaExportModal() {
  const modal = document.getElementById('figmaGuideModal');
  if (modal) {
    modal.style.display = 'none';
  }
}

async function exportScreenToFigma(screenId, screenName) {
  const frame = document.getElementById(`frame-${screenId}`);
  if (!frame || typeof html2canvas === 'undefined') {
    alert('Exporting...');
    return;
  }
  
  try {
    const canvas = await html2canvas(frame, {
      scale: 2, // High-res retina 2x for Figma
      useCORS: true,
      backgroundColor: null
    });
    
    // Create download link
    const link = document.createElement('a');
    link.download = `APARS_${screenName}_393x852.png`;
    link.href = canvas.toDataURL('image/png');
    link.click();
  } catch (err) {
    console.error(err);
    alert('Please use the html.to.design plugin for direct vector import into Figma!');
  }
}

async function exportAllScreensToFigma() {
  const screens = [
    { id: 'signin', name: '01_Sign_In' },
    { id: 'home', name: '02_Home_Analytics' },
    { id: 'recommendations', name: '03_Recommendations_Hub' },
    { id: 'about', name: '04_About_Us' },
    { id: 'signout', name: '05_Sign_Out_Profile' }
  ];

  for (const s of screens) {
    await exportScreenToFigma(s.id, s.name);
    await new Promise(r => setTimeout(r, 600));
  }
}

function executeSignOut() {
  closeSignOutModal();
  goToScreen('signin');
}

/* ==========================================================================
   8. COPY FLUTTER CODE
   ========================================================================== */
function copyFlutterCode() {
  const code = document.getElementById('flutterCodeBlock').innerText;
  navigator.clipboard.writeText(code).then(() => {
    const btnText = document.getElementById('copyBtnText');
    const original = btnText.innerText;
    btnText.innerText = 'Copied to Clipboard! ✓';
    setTimeout(() => {
      btnText.innerText = original;
    }, 2000);
  });
}

function setupInteractions() {
  // Prevent default drag of images
  document.querySelectorAll('img').forEach(img => {
    img.setAttribute('draggable', 'false');
  });
}
