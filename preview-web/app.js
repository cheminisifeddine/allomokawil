/* Allo Moqawel (الو مقاول) v2.0 — Full-Featured 10/10 Interactive Application */
(function () {
  'use strict';

  const K = {
    USERS: 'allo_v2_users',
    PERSIST: 'allo_v2_session_persist',
    TEMP: 'allo_v2_session_temp',
    PROJECTS: 'allo_v2_projects_full',
    CONVS: 'allo_v2_convs',
    NOTIFS: 'allo_v2_notifs',
    FAVS: 'allo_v2_favs',
    CONTRACTORS: 'allo_v2_contractors',
  };

  // ── Phone & Arabic Search Normalization ──────────────────────────────────
  function normalizeDzPhone(raw) {
    const folded = String(raw || '').replace(/[\u0660-\u0669\u06F0-\u06F9]/g, (d) =>
      String(d.charCodeAt(0) & 0x0f),
    );
    let digits = folded.replace(/[^\d]/g, '');
    if (digits.startsWith('00') && digits.length > 11) digits = digits.slice(2);
    if (digits.startsWith('213') && digits.length > 9) return '0' + digits.slice(3).replace(/^0/, '');
    return digits;
  }

  function isValidDzPhone(phone) {
    return /^0[5-7]\d{8}$/.test(phone);
  }

  function normalizeArabic(s) {
    return String(s || '')
      .normalize('NFD')
      .replace(/[\u0300-\u036f\u064B-\u0652\u0670\u0640]/g, '')
      .replace(/[أإآٱ]/g, 'ا')
      .replace(/[ىئ]/g, 'ي')
      .replace(/ة/g, 'ه')
      .replace(/ؤ/g, 'و')
      .replace(/[\u0660-\u0669\u06F0-\u06F9]/g, (d) => String(d.charCodeAt(0) & 0x0f))
      .toLowerCase()
      .replace(/\s+/g, ' ')
      .trim();
  }

  function arabicMatches(query, fields) {
    const q = normalizeArabic(query);
    if (!q) return true;
    const hay = fields.filter(Boolean).map(normalizeArabic).join(' ');
    return q.split(' ').every((tok) => hay.includes(tok));
  }

  const WILAYAS = window.DZ_WILAYAS || [];
  const DAIRAS = window.DZ_DAIRAS || {};
  const SPECIALTIES = window.ALLO_SPECIALTIES || [];
  const PLANS = window.ALLO_PLANS || [];
  const PAY_METHODS = window.ALLO_PAYMENT_METHODS || [];
  const URGENCY = window.ALLO_URGENCY || {};
  const WILAYA_MAP = Object.fromEntries(WILAYAS.map((w) => [w.id, w]));
  const SPEC_MAP = Object.fromEntries(SPECIALTIES.map((s) => [s.slug, s.name]));

  function wilayaName(id) {
    return WILAYA_MAP[id] ? WILAYA_MAP[id].ar : '';
  }

  function formatDzd(n) {
    return `${Number(n || 0).toLocaleString('fr-DZ')} دج`;
  }

  function searchWilayas(query) {
    const q = normalizeArabic(query);
    if (!q) return WILAYAS;
    const digits = q.replace(/[^\d]/g, '');
    return WILAYAS.filter((w) => {
      if (digits && (w.id.includes(digits) || String(Number(w.id)) === digits)) return true;
      return arabicMatches(q, [w.ar, w.fr, ...(w.aliases || [])]);
    });
  }

  function nearestWilaya(lat, lng) {
    const toRad = (d) => (d * Math.PI) / 180;
    let best = WILAYAS[15] || WILAYAS[0];
    let bestKm = Infinity;
    for (const w of WILAYAS) {
      const dLat = toRad(w.lat - lat);
      const dLng = toRad(w.lng - lng);
      const a = Math.sin(dLat / 2) ** 2 + Math.cos(toRad(lat)) * Math.cos(toRad(w.lat)) * Math.sin(dLng / 2) ** 2;
      const km = 2 * 6371.0088 * Math.asin(Math.sqrt(a));
      if (km < bestKm) {
        bestKm = km;
        best = w;
      }
    }
    return best;
  }

  // ── Persistent State Stores ──────────────────────────────────────────────
  function readJson(key, fallback) {
    try {
      const v = JSON.parse(localStorage.getItem(key) || 'null');
      if (v !== null) return v;
    } catch (_) {}
    localStorage.setItem(key, JSON.stringify(fallback));
    return JSON.parse(JSON.stringify(fallback));
  }

  function saveJson(key, val) {
    localStorage.setItem(key, JSON.stringify(val));
  }

  function loadUsers() {
    const seeded = [
      {
        id: 1,
        full_name: 'أمين بوعلام',
        phone: '0550123456',
        email: null,
        password: 'password123',
        role: 'customer',
        wilaya: '68',
        daira: 'بوسعادة',
      },
      {
        id: 2,
        worker_id: 101,
        full_name: 'سعيد بوسعادة',
        phone: '0661000001',
        email: null,
        password: 'password123',
        role: 'worker',
        wilaya: '68',
        daira: 'بوسعادة',
        plan: 'pro',
        quotes_used: 4,
        is_available: true,
        verification_status: 'verified',
        docs: { id_front: true, artisan_card: true },
      },
    ];
    return readJson(K.USERS, seeded);
  }

  function loadContractors() {
    return readJson(K.CONTRACTORS, window.ALLO_CONTRACTORS || []);
  }

  function loadProjects() {
    return readJson(K.PROJECTS, window.ALLO_SEED_PROJECTS || []);
  }

  function loadConvs() {
    return readJson(K.CONVS, window.ALLO_SEED_CONVERSATIONS || []);
  }

  function loadNotifs() {
    return readJson(K.NOTIFS, window.ALLO_SEED_NOTIFICATIONS || []);
  }

  function loadFavs() {
    return readJson(K.FAVS, [101]);
  }

  function loadSessionUser() {
    try {
      const raw = localStorage.getItem(K.PERSIST) || sessionStorage.getItem(K.TEMP);
      if (!raw) return null;
      const sess = JSON.parse(raw);
      return loadUsers().find((u) => u.id === sess.userId) || null;
    } catch (_) {
      return null;
    }
  }

  function setSession(user, rememberMe) {
    const payload = JSON.stringify({ userId: user.id, rememberMe: Boolean(rememberMe), issuedAt: Date.now() });
    if (rememberMe) {
      localStorage.setItem(K.PERSIST, payload);
      sessionStorage.removeItem(K.TEMP);
    } else {
      sessionStorage.setItem(K.TEMP, payload);
      localStorage.removeItem(K.PERSIST);
    }
  }

  function clearSession() {
    localStorage.removeItem(K.PERSIST);
    sessionStorage.removeItem(K.TEMP);
  }

  // ── Live Reactive App State ──────────────────────────────────────────────
  const state = {
    route: 'home', // home | search | projects | messages | account | worker-profile | project-detail | chat | signup | login | forgot | market | my-bids | worker-studio-portfolio | worker-studio-verify | worker-studio-plans | worker-studio-edit
    prevRoute: 'home',
    activeWorkerId: 101,
    workerTab: 0, // 0: Portfolio | 1: Services & Coverage | 2: Reviews
    activeProjectId: null,
    activeConvId: null,
    signupAsWorker: false,
    user: loadSessionUser(),
    detectedWilaya: null,
    filters: { q: '', wilaya: null, daira: null, specialty: null, verifiedOnly: false, sort: 'rating' },
    marketFilter: { wilaya: null, specialty: null },
    authError: null,
    loginForm: { phone: '', remember: true },
    otp: { step: 1, phone: '', codeSent: '', cooldown: 0, timerId: null, error: null },
  };

  function isWorkerMode() {
    return Boolean(state.user && state.user.role === 'worker');
  }

  function esc(str) {
    return String(str || '')
      .replace(/&/g, '&amp;')
      .replace(/</g, '&lt;')
      .replace(/>/g, '&gt;')
      .replace(/"/g, '&quot;');
  }

  const ICONS = {
    home: `<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M3 10.5 12 3l9 7.5"/><path d="M5 9.5V20h14V9.5"/></svg>`,
    search: `<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="11" cy="11" r="7"/><path d="m20 20-3.5-3.5"/></svg>`,
    folder: `<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M3 7a2 2 0 0 1 2-2h5l2 2h7a2 2 0 0 1 2 2v9a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2Z"/></svg>`,
    chat: `<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M21 15a2 2 0 0 1-2 2H8l-5 4V5a2 2 0 0 1 2-2h14a2 2 0 0 1 2 2z"/></svg>`,
    user: `<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="8" r="4"/><path d="M4 20c0-3.5 3.6-6 8-6s8 2.5 8 6"/></svg>`,
    briefcase: `<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="2" y="7" width="20" height="14" rx="2"/><path d="M16 7V5a2 2 0 0 0-2-2h-4a2 2 0 0 0-2 2v2"/></svg>`,
    bell: `<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M18 8A6 6 0 0 0 6 8c0 7-3 9-3 9h18s-3-2-3-9"/><path d="M13.73 21a2 2 0 0 1-3.46 0"/></svg>`,
    pin: `<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 22s7-6.2 7-12a7 7 0 1 0-14 0c0 5.8 7 12 7 12Z"/><circle cx="12" cy="10" r="2.5"/></svg>`,
    gps: `<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="3"/><path d="M12 2v3m0 14v3M2 12h3m14 0h3"/><circle cx="12" cy="12" r="7"/></svg>`,
    daira: `<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M3 21h18"/><path d="M5 21V7l7-4 7 4v14"/><path d="M9 21v-6h6v6"/></svg>`,
    verified: `<svg class="verified-icon" viewBox="0 0 24 24" fill="currentColor"><path d="M12 2 9.2 3.8 6 3.6 4.8 6.6 2 8.4l.8 3.2-.8 3.2 2.8 1.8L6 19.6l3.2-.2L12 21.2l2.8-1.8 3.2.2 1.2-3 2.8-1.8-.8-3.2.8-3.2-2.8-1.8-1.2-3-3.2.2L12 2Zm-1.2 13.4-3-3 1.4-1.4 1.6 1.6 4-4 1.4 1.4-5.4 5.4Z"/></svg>`,
    star: `<svg viewBox="0 0 24 24" fill="currentColor"><path d="m12 2.5 2.9 6 6.6.9-4.8 4.6 1.2 6.5L12 17.4 6.1 20.5l1.2-6.5L2.5 9.4l6.6-.9L12 2.5Z"/></svg>`,
    check: `<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round"><path d="m5 12 5 5L20 7"/></svg>`,
    heart: `<svg viewBox="0 0 24 24" fill="currentColor"><path d="M12 21.35 10.55 20C5.4 15.36 2 12.28 2 8.5A5.5 5.5 0 0 1 7.5 3c1.74 0 3.41.81 4.5 2.09A5.99 5.99 0 0 1 16.5 3 5.5 5.5 0 0 1 22 8.5c0 3.78-3.4 6.86-8.55 11.54L12 21.35Z"/></svg>`,
    heartOutline: `<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M12 21.35 10.55 20C5.4 15.36 2 12.28 2 8.5A5.5 5.5 0 0 1 7.5 3c1.74 0 3.41.81 4.5 2.09A5.99 5.99 0 0 1 16.5 3 5.5 5.5 0 0 1 22 8.5c0 3.78-3.4 6.86-8.55 11.54L12 21.35Z"/></svg>`,
    share: `<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="18" cy="5" r="3"/><circle cx="6" cy="12" r="3"/><circle cx="18" cy="19" r="3"/><path d="m8.6 13.5 6.8 4m0-11-6.8 4"/></svg>`,
    lock: `<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="4" y="11" width="16" height="10" rx="2"/><path d="M8 11V7a4 4 0 1 1 8 0v4"/></svg>`,
    trash: `<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M3 6h18"/><path d="M8 6V4h8v2"/><path d="M6 6l1 14h10l1-14"/></svg>`,
    logout: `<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M9 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h4"/><path d="m16 17 5-5-5-5"/><path d="M21 12H9"/></svg>`,
    back: `<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="m9 18 6-6-6-6"/></svg>`,
    send: `<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="m22 2-7 20-4-9-9-4Z"/><path d="M22 2 11 13"/></svg>`,
    gallery: `<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><rect x="3" y="3" width="18" height="18" rx="2"/><circle cx="8.5" cy="8.5" r="1.5"/><path d="m21 15-5-5L5 21"/></svg>`,
    shield: `<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M12 22s8-4 8-10V5l-8-3-8 3v7c0 6 8 10 8 10z"/><path d="m9 12 2 2 4-4"/></svg>`,
    crown: `<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="m2 18 2-11 5 4 3-6 3 6 5-4 2 11Z"/><path d="M2 21h20"/></svg>`,
    quote: `<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8Z"/><path d="M14 2v6h6"/><path d="M8 13h8M8 17h5"/></svg>`,
  };

  function showToast(msg) {
    const root = document.getElementById('toast-root');
    root.innerHTML = `<div class="toast">${esc(msg)}</div>`;
    clearTimeout(showToast._t);
    showToast._t = setTimeout(() => { root.innerHTML = ''; }, 3000);
  }

  function autoDetectLocation(onResolved) {
    if (!navigator.geolocation) {
      showToast('تم الرجوع إلى كل الولايات');
      onResolved(null);
      return;
    }
    showToast('جارٍ تحديد موقعك تلقائياً...');
    navigator.geolocation.getCurrentPosition(
      (pos) => {
        const w = nearestWilaya(pos.coords.latitude, pos.coords.longitude);
        state.detectedWilaya = w.id;
        showToast(`تم تحديد ولايتك: ${w.ar}`);
        onResolved(w.id);
      },
      () => {
        showToast('عرض كل الولايات (يمكنك الاختيار يدوياً)');
        onResolved(null);
      },
      { enableHighAccuracy: false, timeout: 3500 },
    );
  }

  // ── Helper Queries ───────────────────────────────────────────────────────
  function getTopContractors() {
    const list = [...loadContractors()];
    list.sort((a, b) => {
      const fa = a.is_featured ? a.featured_rank : 0;
      const fb = b.is_featured ? b.featured_rank : 0;
      if (fb !== fa) return fb - fa;
      if (state.detectedWilaya) {
        const ma = a.wilaya === state.detectedWilaya ? 1 : 0;
        const mb = b.wilaya === state.detectedWilaya ? 1 : 0;
        if (mb !== ma) return mb - ma;
      }
      return b.rating - a.rating || b.reviews - a.reviews;
    });
    return list.slice(0, 6);
  }

  function getFilteredContractors() {
    const { q, wilaya, daira, specialty, verifiedOnly, sort } = state.filters;
    return loadContractors()
      .filter((w) => {
        if (wilaya && w.wilaya !== wilaya) return false;
        if (daira && normalizeArabic(w.daira) !== normalizeArabic(daira)) return false;
        if (specialty && !w.specialties.includes(specialty)) return false;
        if (verifiedOnly && !w.verified) return false;
        if (q) {
          const specNames = w.specialties.map((s) => SPEC_MAP[s] || s);
          if (!arabicMatches(q, [w.full_name, w.title_pro, wilayaName(w.wilaya), w.daira, w.bio, ...specNames])) {
            return false;
          }
        }
        return true;
      })
      .sort((a, b) => {
        if (sort === 'experience') return b.experience_years - a.experience_years;
        if (sort === 'jobs') return b.completed_jobs - a.completed_jobs;
        const fa = a.is_featured ? a.featured_rank : 0;
        const fb = b.is_featured ? b.featured_rank : 0;
        if (fb !== fa) return fb - fa;
        return b.rating - a.rating;
      });
  }

  function unreadNotifCount() {
    return loadNotifs().filter((n) => !n.read).length;
  }

  function unreadChatCount() {
    return loadConvs().reduce((s, c) => s + (c.unread || 0), 0);
  }

  function renderContractorCard(w, showThumbs = false) {
    const initial = (w.full_name || 'م').trim().charAt(0);
    const primarySpec = SPEC_MAP[w.specialties[0]] || w.specialties[0] || '';
    const wName = wilayaName(w.wilaya);
    const loc = w.daira && w.daira !== wName ? `${wName} · ${w.daira}` : wName;
    const thumbs = showThumbs && Array.isArray(w.portfolio) && w.portfolio.length > 0 ? w.portfolio.slice(0, 3) : [];
    // ZERO price range badges!
    return `
      <button type="button" class="worker-card" data-open-worker="${w.id}">
        <div class="worker-row">
          <div class="avatar">${esc(initial)}</div>
          <div class="worker-body">
            <div class="worker-top">
              <span class="worker-name">${esc(w.full_name)}</span>
              ${w.verified ? ICONS.verified : ''}
              ${w.is_featured ? `<span class="featured-mini">مميّز</span>` : ''}
            </div>
            <span class="worker-spec">${esc(primarySpec)}</span>
            <div class="worker-meta">
              <span class="meta-item meta-rating">${ICONS.star} ${w.rating.toFixed(1)} (${w.reviews})</span>
              <span class="meta-item">${ICONS.pin} ${esc(loc)}</span>
              <span class="meta-exp">${w.experience_years} سنوات خبرة</span>
            </div>
          </div>
        </div>
        ${
          thumbs.length > 0
            ? `<div class="card-thumbs">
                 ${thumbs.map((p) => `<img src="${esc(p.img)}" alt="${esc(p.title)}" loading="lazy" />`).join('')}
               </div>`
            : ''
        }
      </button>
    `;
  }

  // ── SCREEN 1: EXPLORE / HOME (`استكشف`) ──────────────────────────────────
  function renderHome() {
    const locLabel = state.detectedWilaya ? wilayaName(state.detectedWilaya) : 'كل الولايات';
    const top = getTopContractors();
    const greeting = state.user ? `مرحباً، ${state.user.full_name.split(' ')[0]}` : 'الو مقاول';
    const unreadN = unreadNotifCount();

    return `
      <header class="top-header">
        <div class="brand-row">
          <div class="brand-left">
            <img src="/assets/logo.svg" alt="الو مقاول" class="brand-mark" width="32" height="32" />
            <span class="brand-name">${esc(greeting)}</span>
          </div>
          <div class="header-actions">
            <button type="button" class="loc-pill" id="home-loc-btn">
              ${ICONS.pin}
              <span>${esc(locLabel)}</span>
            </button>
            <button type="button" class="icon-btn" id="open-notifs-btn" aria-label="الإشعارات">
              ${ICONS.bell}
              ${unreadN > 0 ? `<span class="dot-badge">${unreadN}</span>` : ''}
            </button>
          </div>
        </div>

        <h1 class="hero-prompt">ماذا تريد أن تنجز؟</h1>

        <form class="search-box" id="home-search-form">
          ${ICONS.search}
          <input type="search" id="home-search-input" placeholder="ابحث عن حرفي أو تخصص..." autocomplete="off" />
        </form>
      </header>

      <div class="section-head">
        <h2 class="section-title">التخصصات</h2>
        <button type="button" class="section-link" id="home-all-specs">عرض الكل &lsaquo;</button>
      </div>
      <div class="h-scroll">
        ${SPECIALTIES.map((s) => `<button type="button" class="pill" data-home-spec="${s.slug}">${esc(s.name)}</button>`).join('')}
      </div>

      <div class="section-head">
        <h2 class="section-title">أفضل المقاولين</h2>
        <button type="button" class="section-link" id="home-all-workers">عرض الكل &lsaquo;</button>
      </div>
      <div class="card-list">
        ${top.map((w, idx) => renderContractorCard(w, idx < 2)).join('')}
      </div>
    `;
  }

  // ── SCREEN 2: SEARCH & DISCOVERY (`ابحث عن مقاول`) ────────────────────────
  function renderSearch() {
    const { q, wilaya, daira, specialty, verifiedOnly, sort } = state.filters;
    const workers = getFilteredContractors();
    const hasFilter = Boolean(q || wilaya || daira || specialty || verifiedOnly);
    const wLabel = wilaya ? `${wilaya} - ${wilayaName(wilaya)}` : 'كل الولايات';
    const dLabel = daira ? `دائرة ${daira}` : 'كل الدوائر';

    return `
      <div class="sub-bar">
        <h1 class="sub-title">ابحث عن مقاول</h1>
        <select id="search-sort" class="text-input" style="width:auto; min-height:36px; font-size:12px; padding:0 10px;">
          <option value="rating" ${sort === 'rating' ? 'selected' : ''}>الأعلى تقييماً</option>
          <option value="experience" ${sort === 'experience' ? 'selected' : ''}>الأكثر خبرة</option>
          <option value="jobs" ${sort === 'jobs' ? 'selected' : ''}>الأكثر مشاريع</option>
        </select>
      </div>

      <div style="padding: 0 18px 10px;">
        <div class="search-box">
          ${ICONS.search}
          <input type="search" id="search-query-input" value="${esc(q)}" placeholder="ابحث عن حرفي أو تخصص..." autocomplete="off" />
          ${q ? `<button type="button" class="clear-inline" id="clear-q-btn" aria-label="مسح">×</button>` : ''}
        </div>
      </div>

      <div class="h-scroll" style="padding-bottom: 10px;">
        <button type="button" class="pill ${wilaya ? 'active' : ''}" id="chip-wilaya">
          ${ICONS.pin} <span>${esc(wLabel)}</span>
        </button>
        ${
          wilaya
            ? `<button type="button" class="pill ${daira ? 'active' : ''}" id="chip-daira">
                ${ICONS.daira} <span>${esc(dLabel)}</span>
               </button>`
            : ''
        }
        <button type="button" class="pill ${verifiedOnly ? 'active' : ''}" id="chip-verified">
          ${ICONS.shield} <span>موثّق فقط</span>
        </button>
        ${hasFilter ? `<button type="button" class="pill danger" id="chip-clear">× مسح الفلاتر</button>` : ''}
        ${SPECIALTIES.map(
          (s) =>
            `<button type="button" class="pill ${specialty === s.slug ? 'active' : ''}" data-filter-spec="${s.slug}">${esc(s.name)}</button>`,
        ).join('')}
      </div>

      <div class="results-bar">
        <span>${workers.length} مقاول متاح</span>
        ${wilaya ? `<span>${esc(wilayaName(wilaya))}${daira ? ' · دائرة ' + esc(daira) : ''}</span>` : ''}
      </div>

      ${
        workers.length === 0
          ? `<div class="empty-box" id="search-empty-state">
              <div class="empty-icon">${ICONS.search}</div>
              <h3 class="empty-title">لا يوجد مقاولون مطابقون لبحثك حالياً</h3>
              <p class="empty-desc">جرّب اختيار كل الدوائر أو ولاية أخرى، أو امسح الفلاتر لعرض جميع المقاولين.</p>
              <button type="button" class="btn btn-primary" id="empty-clear-btn">مسح الفلاتر</button>
             </div>`
          : `<div class="card-list">${workers.map((w) => renderContractorCard(w, false)).join('')}</div>`
      }
    `;
  }

  // ── FLAGSHIP 10/10 MOQAWEL PROFILE SHOWCASE (`worker-profile`) ───────────
  function renderWorkerProfile() {
    const w = loadContractors().find((x) => x.id === state.activeWorkerId) || loadContractors()[0];
    const favs = loadFavs();
    const isSaved = favs.includes(w.id);
    const wName = wilayaName(w.wilaya);
    const loc = w.daira && w.daira !== wName ? `${wName} · دائرة ${w.daira}` : wName;
    const portfolio = w.portfolio || [];
    const reviews = w.recent_reviews || [];
    const bd = w.rating_breakdown || { 5: reviews.length || 1, 4: 0, 3: 0, 2: 0, 1: 0 };
    const totalBd = Object.values(bd).reduce((a, b) => a + b, 0) || 1;

    return `
      <div id="moqawel-pro-profile">
        <!-- 1. Architectural Cover Hero -->
        <section class="pro-hero">
          <div class="pro-hero-cover">
            <img src="${esc(w.cover_image || '/assets/work/villa_exterior.jpg')}" alt="${esc(w.full_name)}" />
            <div class="pro-hero-scrim"></div>
            <div class="pro-hero-nav">
              <button type="button" class="glass-btn" id="pro-back-btn" aria-label="رجوع">${ICONS.back}</button>
              <div style="display:flex; gap:8px;">
                <button type="button" class="glass-btn" id="pro-share-btn" aria-label="مشاركة">${ICONS.share}</button>
                <button type="button" class="glass-btn ${isSaved ? 'saved' : ''}" id="pro-fav-btn" aria-label="حفظ">
                  ${isSaved ? ICONS.heart : ICONS.heartOutline}
                </button>
              </div>
            </div>
            <div class="pro-hero-badges">
              <span class="avail-pill">
                <span class="avail-dot"></span>
                ${w.is_available !== false ? 'متاح لاستقبال المشاريع' : 'مشغول حالياً'}
              </span>
              ${w.is_featured ? `<span class="gold-pill">مقاول مميّز ★</span>` : ''}
            </div>
          </div>

          <div class="pro-identity">
            <div class="pro-avatar-ring">
              <div class="pro-avatar-inner">${esc(w.full_name.charAt(0))}</div>
            </div>
            <div style="min-width:0; flex:1;">
              <div class="pro-name-row">
                <h1 class="pro-name">${esc(w.full_name)}</h1>
                ${w.verified ? ICONS.verified : ''}
              </div>
              <div class="pro-role-sub">${esc(w.title_pro || SPEC_MAP[w.specialties[0]] || 'مقاول معتمد')}</div>
              <div class="pro-loc-line">${ICONS.pin} <span>${esc(loc)}</span></div>
            </div>
          </div>
        </section>

        <!-- 2. 4-Tile Pro Trust Scoreboard -->
        <section class="pro-scoreboard">
          <div class="score-tile">
            <div class="score-val" style="color:var(--amber);">★ ${w.rating.toFixed(1)}</div>
            <div class="score-lbl">${w.reviews} تقييم</div>
          </div>
          <div class="score-tile">
            <div class="score-val">${w.completed_jobs}</div>
            <div class="score-lbl">مشروع منجز</div>
          </div>
          <div class="score-tile">
            <div class="score-val">${w.experience_years} سنة</div>
            <div class="score-lbl">خبرة ميدانية</div>
          </div>
          <div class="score-tile">
            <div class="score-val">${esc((w.response_time || 'ساعة').replace('خلال ', ''))}</div>
            <div class="score-lbl">سرعة الرد</div>
          </div>
        </section>

        <!-- 3. Verified Credentials Strip -->
        <section class="cred-strip">
          ${w.identity_verified !== false ? `<span class="cred-item">${ICONS.check} الهوية موثّقة</span>` : ''}
          ${w.artisan_card_verified ? `<span class="cred-item">${ICONS.check} بطاقة المقاول معتمدة</span>` : ''}
          ${w.warranty_label ? `<span class="cred-item">${ICONS.check} ${esc(w.warranty_label)}</span>` : ''}
          <span class="cred-item">${ICONS.check} نطاق العمل: ${w.service_radius_km || 35} كم</span>
        </section>

        <!-- 4. Interactive 3-Tab Pro Showcase -->
        <div class="seg-tabs" role="tablist">
          <button type="button" class="seg-tab ${state.workerTab === 0 ? 'active' : ''}" data-pro-tab="0">معرض الأعمال (${portfolio.length})</button>
          <button type="button" class="seg-tab ${state.workerTab === 1 ? 'active' : ''}" data-pro-tab="1">الخدمات والتغطية</button>
          <button type="button" class="seg-tab ${state.workerTab === 2 ? 'active' : ''}" data-pro-tab="2">التقييمات (${w.reviews})</button>
        </div>

        ${
          state.workerTab === 0
            ? `<div class="portfolio-grid" id="pro-portfolio-grid">
                 ${portfolio
                   .map(
                     (item, i) => `
                     <button type="button" class="work-tile" data-lightbox-idx="${i}">
                       <div class="work-tile-media">
                         <img src="${esc(item.img)}" alt="${esc(item.title)}" />
                         ${item.before_after ? `<span class="work-ba-badge">قبل / بعد</span>` : ''}
                       </div>
                       <div class="work-tile-info">
                         <div class="work-tile-title">${esc(item.title)}</div>
                         <div class="work-tile-sub">${esc(item.location)} · ${esc(item.year)}</div>
                       </div>
                     </button>`,
                   )
                   .join('')}
               </div>`
            : ''
        }

        ${
          state.workerTab === 1
            ? `<div style="padding: 0 16px 20px;">
                 <div class="menu-card" style="padding: 15px;">
                   <div style="font-family:var(--font-head); font-weight:800; font-size:14.5px; margin-bottom:8px;">نبذة مهنية</div>
                   <p style="margin:0; font-size:13.5px; line-height:1.7; color:var(--text-2);">${esc(w.bio)}</p>
                 </div>
                 <div class="menu-card" style="padding: 15px;">
                   <div style="font-family:var(--font-head); font-weight:800; font-size:14.5px; margin-bottom:10px;">التخصصات المعتمدة</div>
                   <div style="display:flex; flex-wrap:wrap; gap:6px;">
                     ${w.specialties.map((s) => `<span class="worker-spec" style="margin:0; font-size:12.5px; padding:5px 12px;">${esc(SPEC_MAP[s] || s)}</span>`).join('')}
                   </div>
                 </div>
                 <div class="menu-card" style="padding: 15px;">
                   <div style="font-family:var(--font-head); font-weight:800; font-size:14.5px; margin-bottom:10px;">نطاق التغطية الجغرافي</div>
                   <div style="font-size:13px; color:var(--text-2); margin-bottom:8px;">الولاية الرئيسية: <strong>${esc(wName)}</strong> (نطاق تنقل ${w.service_radius_km || 35} كم)</div>
                   <div style="display:flex; flex-wrap:wrap; gap:6px;">
                     ${(w.covered_dairas || [w.daira]).filter(Boolean).map((d) => `<span class="pill" style="min-height:32px; font-size:11.5px; cursor:default;">دائرة ${esc(d)}</span>`).join('')}
                   </div>
                 </div>
               </div>`
            : ''
        }

        ${
          state.workerTab === 2
            ? `<div>
                 <div class="rating-box">
                   <div class="rating-big">
                     <div class="rating-big-num">${w.rating.toFixed(1)}</div>
                     <div style="color:var(--amber-bright); font-size:13px;">★★★★★</div>
                     <div style="font-size:11px; color:var(--muted); margin-top:2px;">${w.reviews} تقييم</div>
                   </div>
                   <div class="rating-bars">
                     ${[5, 4, 3, 2, 1]
                       .map((star) => {
                         const pct = Math.round(((bd[star] || 0) / totalBd) * 100);
                         return `<div class="r-bar-row"><span>${star}★</span><div class="r-bar-track"><div class="r-bar-fill" style="width:${pct}%"></div></div><span>${bd[star] || 0}</span></div>`;
                       })
                       .join('')}
                   </div>
                 </div>
                 ${
                   reviews.length === 0
                     ? `<div class="empty-box" style="margin-top:8px;"><p class="empty-desc" style="margin:0;">لا توجد تقييمات مكتوبة بعد — تواصل معه وقيّم عمله بعد التسليم.</p></div>`
                     : reviews
                         .map(
                           (r) => `
                           <div class="review-card">
                             <div class="review-head">
                               <span class="review-author">${esc(r.author)}</span>
                               <span style="font-size:11.5px; color:var(--muted);">${esc(r.date || 'حديثاً')}</span>
                             </div>
                             <div style="color:var(--amber-bright); font-size:12px; margin-top:2px;">${'★'.repeat(r.rating)}</div>
                             ${r.project ? `<span class="review-proj">${esc(r.project)}</span>` : ''}
                             <p class="review-text">${esc(r.text)}</p>
                             ${r.reply ? `<div class="review-reply"><strong>رد المقاول:</strong> ${esc(r.reply)}</div>` : ''}
                           </div>`,
                         )
                         .join('')
                 }
               </div>`
            : ''
        }
      </div>
    `;
  }

  // ── PROJECTS & QUOTE LIFECYCLE (`مشاريعي` & `project-detail`) ─────────────
  function renderProjects() {
    if (!state.user) {
      return `
        <div class="sub-bar" style="border-bottom:1px solid var(--border);"><h1 class="sub-title">مشاريعي</h1></div>
        <div class="guest-center">
          <div class="lock-circle">${ICONS.folder}</div>
          <h2 class="guest-title">مشاريعي</h2>
          <div class="guest-actions">
            <button type="button" class="btn btn-primary" id="proj-signup-btn">إنشاء الحساب</button>
            <button type="button" class="btn btn-outline" id="proj-login-btn">تسجيل الدخول</button>
          </div>
        </div>
      `;
    }
    const mine = loadProjects().filter((p) => p.ownerId === state.user.id || (state.user.id === 1 && p.ownerId === 1));
    const statusMap = { open: 'مفتوح للعروض', in_progress: 'قيد التنفيذ', completed: 'مكتمل', cancelled: 'ملغى' };

    return `
      <div class="sub-bar" style="border-bottom:1px solid var(--border);">
        <h1 class="sub-title">مشاريعي (${mine.length})</h1>
        <button type="button" class="btn btn-primary btn-sm" id="new-project-btn" style="width:auto;">+ مشروع جديد</button>
      </div>
      ${
        mine.length === 0
          ? `<div class="empty-box">
               <div class="empty-icon">${ICONS.folder}</div>
               <h3 class="empty-title">لا توجد مشاريع بعد</h3>
               <p class="empty-desc">انشر تفاصيل مشروعك واستقبل عروض أسعار واضحة من المقاولين الموثوقين في ولايتك.</p>
               <button type="button" class="btn btn-primary" id="empty-new-proj-btn">نشر مشروع الآن</button>
             </div>`
          : `<div class="card-list" style="padding-top:14px;">
               ${mine
                 .map(
                   (p) => `
                   <button type="button" class="proj-card" data-open-project="${esc(p.id)}">
                     <div style="display:flex; justify-content:space-between; align-items:center; gap:8px; margin-bottom:8px;">
                       <span class="status-badge status-${p.status}">${statusMap[p.status] || p.status}</span>
                       <span style="font-size:11.5px; color:var(--muted);">${esc(p.created_at)}</span>
                     </div>
                     <div class="worker-name" style="white-space:normal; font-size:15px;">${esc(p.title)}</div>
                     <div style="display:flex; flex-wrap:wrap; gap:5px; margin-top:7px;">
                       ${(p.specialties || []).map((s) => `<span class="worker-spec" style="margin:0;">${esc(SPEC_MAP[s] || s)}</span>`).join('')}
                     </div>
                     <div class="worker-meta" style="margin-top:10px; justify-content:space-between;">
                       <span class="meta-item">${ICONS.pin} ${esc(wilayaName(p.wilaya))}${p.daira ? ' · ' + esc(p.daira) : ''}</span>
                       <span style="font-weight:700; color:var(--navy);">${(p.quotes || []).length} عروض أسعار &lsaquo;</span>
                     </div>
                   </button>`,
                 )
                 .join('')}
             </div>`
      }
    `;
  }

  function renderProjectDetail() {
    const p = loadProjects().find((x) => x.id === state.activeProjectId);
    if (!p) return renderProjects();
    const statusMap = { open: 'مفتوح للعروض', in_progress: 'قيد التنفيذ', completed: 'مكتمل', cancelled: 'ملغى' };
    const isOwner = state.user && p.ownerId === state.user.id;
    const isWorker = isWorkerMode();
    const myWorkerId = state.user?.worker_id || 101;
    const alreadyQuoted = (p.quotes || []).some((q) => q.worker_id === myWorkerId);

    return `
      <div class="sub-bar" style="border-bottom:1px solid var(--border);">
        <button type="button" class="icon-btn" id="pd-back-btn" aria-label="رجوع">${ICONS.back}</button>
        <h1 class="sub-title">تفاصيل المشروع</h1>
        <span class="status-badge status-${p.status}">${statusMap[p.status]}</span>
      </div>

      <div class="screen-pad">
        <h2 style="font-family:var(--font-head); font-size:18px; margin:0 0 8px;">${esc(p.title)}</h2>
        <div class="worker-meta" style="margin:0 0 12px;">
          <span class="meta-item">${ICONS.pin} ${esc(wilayaName(p.wilaya))}${p.daira ? ' · دائرة ' + esc(p.daira) : ''}</span>
          <span class="meta-exp">المدة: ${esc(URGENCY[p.urgency] || p.urgency)}</span>
        </div>

        <div class="timeline">
          <div class="tl-step done">1. مفتوح</div>
          <div class="tl-step ${['in_progress', 'completed'].includes(p.status) ? 'done' : ''}">2. قيد التنفيذ</div>
          <div class="tl-step ${p.status === 'completed' ? 'done' : ''}">3. مكتمل</div>
        </div>

        <div class="menu-card" style="padding:14px;">
          <div style="font-size:12.5px; font-weight:700; color:var(--muted); margin-bottom:6px;">وصف الأشغال</div>
          <p style="margin:0; font-size:13.5px; line-height:1.7; color:var(--text-2);">${esc(p.description)}</p>
        </div>

        ${
          isOwner && p.status === 'in_progress'
            ? `<button type="button" class="btn btn-primary" id="pd-complete-btn" style="margin-bottom:14px;">تأكيد إتمام المشروع واستلام العمل ✓</button>`
            : ''
        }

        ${
          isOwner && p.status === 'completed' && !p.reviewed
            ? `<button type="button" class="btn btn-amber" id="pd-review-btn" style="margin-bottom:14px;">★ قيّم المقاول بعد الإنجاز</button>`
            : ''
        }

        ${
          isWorker && p.status === 'open' && !alreadyQuoted
            ? `<button type="button" class="btn btn-primary" id="pd-submit-quote-btn" style="margin-bottom:14px;">${ICONS.quote} تقديم عرض سعر على هذا المشروع</button>`
            : ''
        }

        <div style="font-family:var(--font-head); font-size:15.5px; font-weight:800; margin:14px 0 10px;">
          عروض المقاولين (${(p.quotes || []).length})
        </div>

        ${
          (p.quotes || []).length === 0
            ? `<div class="empty-box" style="margin:0;"><p class="empty-desc" style="margin:0;">لم تصل عروض بعد — سيصلك إشعار فور تقديم أول مقاول لعرضه.</p></div>`
            : (p.quotes || [])
                .map(
                  (q) => `
                  <div class="quote-card ${q.status === 'accepted' ? 'accepted' : ''}">
                    <div style="display:flex; justify-content:space-between; align-items:flex-start; gap:8px;">
                      <button type="button" class="btn-link" style="padding:0;" data-open-worker="${q.worker_id}">
                        <span>${esc(q.worker_name)}</span>
                        ${q.worker_verified ? ICONS.verified : ''}
                      </button>
                      <span class="quote-price">${formatDzd(q.amount)}</span>
                    </div>
                    <div style="font-size:12px; color:var(--muted); margin-top:4px;">
                      ★ ${q.worker_rating} · مدة التنفيذ: ${q.estimated_days} أيام · ${esc(q.created_at)}
                    </div>
                    <p style="font-size:13px; color:var(--text-2); line-height:1.6; margin:8px 0 10px;">${esc(q.message)}</p>
                    <div style="display:flex; gap:8px;">
                      ${
                        isOwner && p.status === 'open'
                          ? `<button type="button" class="btn btn-primary btn-sm" style="flex:1;" data-accept-quote="${esc(q.id)}">قبول العرض</button>`
                          : q.status === 'accepted'
                            ? `<span class="status-badge status-completed">✓ تم اختيار هذا العرض</span>`
                            : ''
                      }
                      <button type="button" class="btn btn-outline btn-sm" style="flex:1;" data-chat-worker="${q.worker_id}">مراسلة</button>
                    </div>
                  </div>`,
                )
                .join('')
        }
      </div>
    `;
  }

  // ── MESSAGES & LIVE CHAT (`الرسائل` & `chat`) ────────────────────────────
  function renderMessages() {
    if (!state.user) {
      return `
        <div class="sub-bar" style="border-bottom:1px solid var(--border);"><h1 class="sub-title">الرسائل</h1></div>
        <div class="guest-center">
          <div class="lock-circle">${ICONS.chat}</div>
          <h2 class="guest-title">الرسائل</h2>
          <div class="guest-actions">
            <button type="button" class="btn btn-primary" id="msg-signup-btn">إنشاء الحساب</button>
            <button type="button" class="btn btn-outline" id="msg-login-btn">تسجيل الدخول</button>
          </div>
        </div>
      `;
    }
    const convs = loadConvs();
    return `
      <div class="sub-bar" style="border-bottom:1px solid var(--border);">
        <h1 class="sub-title">الرسائل</h1>
      </div>
      ${
        convs.length === 0
          ? `<div class="empty-box"><h3 class="empty-title">لا محادثات بعد</h3><p class="empty-desc">تواصل مع أي مقاول من ملفه الاحترافي لبدء المحادثة.</p></div>`
          : convs
              .map((c) => {
                const last = c.messages[c.messages.length - 1];
                return `
                  <button type="button" class="chat-list-item" data-open-conv="${esc(c.id)}">
                    <div class="avatar" style="width:46px; height:46px; font-size:17px;">${esc(c.other_name.charAt(0))}</div>
                    <div style="flex:1; min-width:0;">
                      <div class="worker-top">
                        <span class="worker-name">${esc(c.other_name)}</span>
                        ${c.verified ? ICONS.verified : ''}
                        <span style="margin-right:auto; font-size:11px; color:var(--muted);">${esc(last?.time || '')}</span>
                      </div>
                      <div style="font-size:12.5px; color:var(--text-2); margin-top:4px; white-space:nowrap; overflow:hidden; text-overflow:ellipsis;">
                        ${esc(last?.text || '')}
                      </div>
                    </div>
                    ${c.unread > 0 ? `<span class="nav-badge" style="position:static;">${c.unread}</span>` : ''}
                  </button>`;
              })
              .join('')
      }
    `;
  }

  function renderChatThread() {
    const c = loadConvs().find((x) => x.id === state.activeConvId);
    if (!c) return renderMessages();
    return `
      <div class="sub-bar" style="border-bottom:1px solid var(--border); position:sticky; top:0; z-index:10;">
        <button type="button" class="icon-btn" id="chat-back-btn" aria-label="رجوع">${ICONS.back}</button>
        <div style="flex:1; min-width:0;">
          <div class="worker-top">
            <span class="worker-name">${esc(c.other_name)}</span>
            ${c.verified ? ICONS.verified : ''}
          </div>
          <div style="font-size:11.5px; color:var(--muted);">${esc(c.other_role || 'مقاول')}</div>
        </div>
        ${c.worker_id ? `<button type="button" class="btn-link amber" data-open-worker="${c.worker_id}">الملف</button>` : ''}
      </div>

      <div class="chat-thread" id="chat-messages">
        ${c.messages
          .map(
            (m) => `
            <div class="bubble ${m.from}">
              <div>${esc(m.text)}</div>
              <span class="bubble-time">${esc(m.time)}</span>
            </div>`,
          )
          .join('')}
      </div>

      <div class="h-scroll" style="padding-top:8px;">
        <button type="button" class="pill" style="min-height:34px; font-size:11.5px;" data-quick-msg="السلام عليكم، متى يمكنك المعاينة الميدانية؟">متى المعاينة؟</button>
        <button type="button" class="pill" style="min-height:34px; font-size:11.5px;" data-quick-msg="هل يمكنك إرسال عرض سعر تقديري؟">طلب عرض سعر</button>
        <button type="button" class="pill" style="min-height:34px; font-size:11.5px;" data-quick-msg="ممتاز، نتفق على الموعد غداً صباحاً إن شاء الله.">تأكيد الموعد</button>
      </div>
    `;
  }

  // ── MOQAWEL PRO MODE: MARKETPLACE (`السوق`), MY BIDS (`عروضي`), STUDIO ───
  function renderMarket() {
    const openProjects = loadProjects().filter((p) => {
      if (p.status !== 'open') return false;
      if (state.marketFilter.wilaya && p.wilaya !== state.marketFilter.wilaya) return false;
      if (state.marketFilter.specialty && !(p.specialties || []).includes(state.marketFilter.specialty)) return false;
      return true;
    });
    const unreadN = unreadNotifCount();
    const u = state.user;
    const plan = PLANS.find((pl) => pl.id === (u?.plan || 'pro')) || PLANS[0];

    return `
      <header class="top-header">
        <div class="brand-row">
          <div class="brand-left">
            <img src="/assets/logo.svg" alt="الو مقاول" class="brand-mark" width="32" height="32" />
            <div>
              <div class="brand-name">سوق المشاريع</div>
              <div style="font-size:11px; color:var(--amber-ink); font-weight:700;">وضع المقاول · ${esc(plan.name_ar)}</div>
            </div>
          </div>
          <button type="button" class="icon-btn" id="open-notifs-btn" aria-label="الإشعارات">
            ${ICONS.bell}
            ${unreadN > 0 ? `<span class="dot-badge">${unreadN}</span>` : ''}
          </button>
        </div>
      </header>

      <div class="h-scroll" style="padding: 12px 18px;">
        <button type="button" class="pill ${state.marketFilter.wilaya ? 'active' : ''}" id="mkt-wilaya-chip">
          ${ICONS.pin} <span>${state.marketFilter.wilaya ? wilayaName(state.marketFilter.wilaya) : 'كل الولايات'}</span>
        </button>
        ${SPECIALTIES.slice(0, 8)
          .map(
            (s) =>
              `<button type="button" class="pill ${state.marketFilter.specialty === s.slug ? 'active' : ''}" data-mkt-spec="${s.slug}">${esc(s.name)}</button>`,
          )
          .join('')}
      </div>

      <div class="results-bar"><span>${openProjects.length} مشروع مفتوح للعروض</span><span>عمولة 0% على المشاريع</span></div>

      <div class="card-list">
        ${openProjects
          .map(
            (p) => `
            <button type="button" class="proj-card" data-open-project="${esc(p.id)}">
              <div style="display:flex; justify-content:space-between; align-items:center; margin-bottom:6px;">
                <span class="status-badge status-open">${esc(URGENCY[p.urgency] || 'مفتوح')}</span>
                <span style="font-size:11.5px; color:var(--muted);">${esc(p.created_at)}</span>
              </div>
              <div class="worker-name" style="white-space:normal;">${esc(p.title)}</div>
              <p style="font-size:12.5px; color:var(--text-2); margin:6px 0 8px; line-height:1.5;">${esc(p.description.slice(0, 95))}...</p>
              <div class="worker-meta" style="justify-content:space-between;">
                <span class="meta-item">${ICONS.pin} ${esc(wilayaName(p.wilaya))}${p.daira ? ' · ' + esc(p.daira) : ''}</span>
                <span style="font-weight:700; color:var(--amber);">قدّم عرضك &lsaquo;</span>
              </div>
            </button>`,
          )
          .join('')}
      </div>
    `;
  }

  function renderMyBids() {
    const wid = state.user?.worker_id || 101;
    const projects = loadProjects().filter((p) => (p.quotes || []).some((q) => q.worker_id === wid));
    return `
      <div class="sub-bar" style="border-bottom:1px solid var(--border);"><h1 class="sub-title">عروضي وأعمالي (${projects.length})</h1></div>
      <div class="card-list" style="padding-top:14px;">
        ${
          projects.length === 0
            ? `<div class="empty-box" style="margin:0;"><h3 class="empty-title">لم ترسل عروضاً بعد</h3><p class="empty-desc">تصفح سوق المشاريع المفتوحة وقدّم أول عرض سعر.</p><button type="button" class="btn btn-primary" id="goto-market-btn">تصفح السوق</button></div>`
            : projects
                .map((p) => {
                  const q = p.quotes.find((x) => x.worker_id === wid);
                  return `
                    <button type="button" class="proj-card" data-open-project="${esc(p.id)}">
                      <div style="display:flex; justify-content:space-between; margin-bottom:6px;">
                        <span class="status-badge ${q.status === 'accepted' ? 'status-completed' : 'status-in_progress'}">${q.status === 'accepted' ? '✓ عرض مقبول' : 'قيد المراجعة'}</span>
                        <span class="quote-price" style="font-size:15px;">${formatDzd(q.amount)}</span>
                      </div>
                      <div class="worker-name" style="white-space:normal;">${esc(p.title)}</div>
                      <div class="worker-meta">
                        <span class="meta-item">${ICONS.pin} ${esc(wilayaName(p.wilaya))}</span>
                        <span class="meta-exp">مدة التنفيذ: ${q.estimated_days} أيام</span>
                      </div>
                    </button>`;
                })
                .join('')
        }
      </div>
    `;
  }

  // ── SCREEN 5: ACCOUNT (`حسابي`) — Guest Minimalism / Client Hub / Moqawel Pro Studio ──
  function renderAccount() {
    if (!state.user) {
      // Strictly preserves Stitch v2.0 Radical Minimalist Guest Screen!
      return `
        <div class="sub-bar" style="border-bottom:1px solid var(--border);"><h1 class="sub-title">حسابي</h1></div>
        <div class="guest-center" id="guest-account-view">
          <div class="lock-circle">${ICONS.lock}</div>
          <h2 class="guest-title">حسابك</h2>
          <div class="guest-actions">
            <button type="button" class="btn btn-primary" id="guest-signup-btn">إنشاء الحساب</button>
            <button type="button" class="btn btn-outline" id="guest-login-btn">تسجيل الدخول</button>
          </div>
        </div>
      `;
    }

    const u = state.user;
    if (u.role === 'worker') {
      const wid = u.worker_id || 101;
      const wp = loadContractors().find((c) => c.id === wid) || loadContractors()[0];
      const plan = PLANS.find((pl) => pl.id === (u.plan || 'pro')) || PLANS[2];
      const quotesLeft = plan.quote_limit < 0 ? 'غير محدودة' : `${Math.max(0, plan.quote_limit - (u.quotes_used || 0))} / ${plan.quote_limit}`;

      return `
        <div class="sub-bar" style="border-bottom:1px solid var(--border);">
          <h1 class="sub-title">استوديو المقاول</h1>
        </div>
        <div class="screen-pad">
          <div class="studio-hero">
            <div style="display:flex; align-items:center; gap:13px;">
              <div class="pro-avatar-ring" style="width:54px; height:54px;">
                <div class="pro-avatar-inner" style="font-size:21px;">${esc(u.full_name.charAt(0))}</div>
              </div>
              <div style="flex:1; min-width:0;">
                <div class="pro-name-row">
                  <div style="font-family:var(--font-head); font-size:17px; font-weight:800;">${esc(u.full_name)}</div>
                  ${wp.verified ? ICONS.verified : ''}
                </div>
                <div style="font-size:12px; color:#FCD34D; font-weight:600; margin-top:2px;">${esc(plan.name_ar)} · ${esc(wilayaName(u.wilaya || '68'))}</div>
              </div>
            </div>
            <div style="display:flex; gap:8px; margin-top:14px;">
              <button type="button" class="btn btn-amber btn-sm" style="flex:1;" data-open-worker="${wp.id}">معاينة ملفي العام 10/10</button>
              <button type="button" class="btn btn-sm" id="toggle-avail-btn" style="flex:1; background:rgba(255,255,255,0.12); color:var(--white); border-color:rgba(255,255,255,0.2);">
                ${wp.is_available !== false ? '● متاح الآن' : '○ مشغول'}
              </button>
            </div>
          </div>

          <div class="studio-kpis">
            <div class="kpi-box"><div class="kpi-num">★ ${wp.rating.toFixed(1)}</div><div class="kpi-lbl">تقييم الزبائن (${wp.reviews})</div></div>
            <div class="kpi-box"><div class="kpi-num">${wp.completed_jobs}</div><div class="kpi-lbl">مشروع منجز</div></div>
            <div class="kpi-box"><div class="kpi-num">${quotesLeft}</div><div class="kpi-lbl">العروض المتبقية</div></div>
            <div class="kpi-box"><div class="kpi-num">${(wp.portfolio || []).length}</div><div class="kpi-lbl">صور معرض الأعمال</div></div>
          </div>

          <div class="menu-card">
            <button type="button" class="menu-row" id="studio-portfolio-btn">
              <div class="menu-icon amber">${ICONS.gallery}</div>
              <div style="flex:1;">
                <div style="font-weight:700; font-size:14px;">معرض أعمالي</div>
                <div style="font-size:11.5px; color:var(--muted);">أضف مشاريعك وصور قبل / بعد</div>
              </div>
              <span>&lsaquo;</span>
            </button>
            <button type="button" class="menu-row" id="studio-verify-btn">
              <div class="menu-icon green">${ICONS.shield}</div>
              <div style="flex:1;">
                <div style="font-weight:700; font-size:14px;">التوثيق والمستندات</div>
                <div style="font-size:11.5px; color:var(--muted);">${u.verification_status === 'verified' ? 'ملفك موثّق بالكامل ✓' : 'أرفع بطاقة الهوية وبطاقة المقاول'}</div>
              </div>
              <span>&lsaquo;</span>
            </button>
            <button type="button" class="menu-row" id="studio-plans-btn">
              <div class="menu-icon amber">${ICONS.crown}</div>
              <div style="flex:1;">
                <div style="font-weight:700; font-size:14px;">اشتراكي والباقات (0% عمولة)</div>
                <div style="font-size:11.5px; color:var(--muted);">${esc(plan.name_ar)} · دفع نقدي / بريدي موب / CCP</div>
              </div>
              <span>&lsaquo;</span>
            </button>
            <button type="button" class="menu-row" id="studio-edit-btn">
              <div class="menu-icon">${ICONS.briefcase}</div>
              <div style="flex:1;">
                <div style="font-weight:700; font-size:14px;">تعديل الملف المهني</div>
                <div style="font-size:11.5px; color:var(--muted);">النبذة، التخصصات، والولاية والدائرة</div>
              </div>
              <span>&lsaquo;</span>
            </button>
          </div>

          <div class="account-actions">
            <button type="button" class="btn btn-outline" id="account-logout-btn">${ICONS.logout} <span>تسجيل الخروج</span></button>
            <button type="button" class="btn-text-danger" id="account-delete-btn">${ICONS.trash} <span>حذف الحساب</span></button>
          </div>
        </div>
      `;
    }

    // Logged-In Client Account
    const favWorkers = loadContractors().filter((w) => loadFavs().includes(w.id));
    const wName = u.wilaya ? wilayaName(u.wilaya) : null;
    return `
      <div class="sub-bar" style="border-bottom:1px solid var(--border);"><h1 class="sub-title">حسابي</h1></div>
      <div class="screen-pad">
        <div class="profile-card">
          <div class="avatar">${esc((u.full_name || 'م').charAt(0))}</div>
          <div style="min-width:0; flex:1;">
            <div class="worker-name" style="font-size:17px;">${esc(u.full_name)}</div>
            <span class="role-badge">صاحب مشروع</span>
          </div>
        </div>

        <div class="info-list">
          <div class="info-row"><span class="info-key">رقم الهاتف</span><span class="info-val" dir="ltr">${esc(u.phone)}</span></div>
          ${wName ? `<div class="info-row"><span class="info-key">الولاية</span><span class="info-val">${esc(wName)}${u.daira ? ' · دائرة ' + esc(u.daira) : ''}</span></div>` : ''}
        </div>

        ${
          favWorkers.length > 0
            ? `<div style="font-family:var(--font-head); font-size:14.5px; font-weight:800; margin:18px 0 10px;">المقاولون المحفوظون (${favWorkers.length})</div>
               <div style="display:flex; flex-direction:column; gap:8px;">
                 ${favWorkers.map((fw) => renderContractorCard(fw, false)).join('')}
               </div>`
            : ''
        }

        <div class="account-actions">
          <button type="button" class="btn btn-outline" id="account-logout-btn">${ICONS.logout} <span>تسجيل الخروج</span></button>
          <button type="button" class="btn-text-danger" id="account-delete-btn">${ICONS.trash} <span>حذف الحساب</span></button>
        </div>
      </div>
    `;
  }

  // ── MOQAWEL STUDIO SUB-SCREENS (Portfolio / Verify / Plans / Edit) ───────
  function renderStudioPortfolio() {
    const wp = loadContractors().find((c) => c.id === (state.user?.worker_id || 101)) || loadContractors()[0];
    return `
      <div class="sub-bar" style="border-bottom:1px solid var(--border);">
        <button type="button" class="icon-btn" id="studio-back-btn">${ICONS.back}</button>
        <h1 class="sub-title">معرض أعمالي</h1>
        <button type="button" class="btn btn-primary btn-sm" id="add-work-btn" style="width:auto;">+ إضافة عمل</button>
      </div>
      <div class="portfolio-grid" style="padding-top:14px;">
        ${(wp.portfolio || [])
          .map(
            (item) => `
            <div class="work-tile" style="cursor:default;">
              <div class="work-tile-media">
                <img src="${esc(item.img)}" alt="${esc(item.title)}" />
                ${item.before_after ? `<span class="work-ba-badge">قبل / بعد</span>` : ''}
              </div>
              <div class="work-tile-info">
                <div class="work-tile-title">${esc(item.title)}</div>
                <div class="work-tile-sub">${esc(item.location)} · ${esc(item.year)}</div>
              </div>
            </div>`,
          )
          .join('')}
      </div>
    `;
  }

  function renderStudioVerify() {
    const u = state.user;
    const docs = u?.docs || { id_front: true, artisan_card: false };
    return `
      <div class="sub-bar" style="border-bottom:1px solid var(--border);">
        <button type="button" class="icon-btn" id="studio-back-btn">${ICONS.back}</button>
        <h1 class="sub-title">التوثيق والمستندات</h1>
      </div>
      <div class="screen-pad">
        <div class="alert-sandbox" style="margin-bottom:14px;">
          المقاول الموثّق يحصل على شارة التوثيق الذهبية ويضاعف ثقة الزبائن في ولايته.
        </div>
        <div class="menu-card">
          <div class="menu-row" style="cursor:default;">
            <div class="menu-icon ${docs.id_front ? 'green' : ''}">${ICONS.shield}</div>
            <div style="flex:1;">
              <div style="font-weight:700; font-size:14px;">بطاقة التعريف الوطنية</div>
              <div style="font-size:12px; color:${docs.id_front ? 'var(--success)' : 'var(--muted)'};">${docs.id_front ? 'معتمدة ✓' : 'مطلوبة للتوثيق'}</div>
            </div>
            <button type="button" class="btn btn-outline btn-sm" style="width:auto;" data-upload-doc="id_front">${docs.id_front ? 'تحديث' : 'رفع'}</button>
          </div>
          <div class="menu-row" style="cursor:default;">
            <div class="menu-icon ${docs.artisan_card ? 'green' : ''}">${ICONS.briefcase}</div>
            <div style="flex:1;">
              <div style="font-weight:700; font-size:14px;">بطاقة الحرفي / المقاول الذاتي</div>
              <div style="font-size:12px; color:${docs.artisan_card ? 'var(--success)' : 'var(--muted)'};">${docs.artisan_card ? 'معتمدة ✓' : 'ارفع بطاقة المقاول الذاتي أو السجل'}</div>
            </div>
            <button type="button" class="btn btn-outline btn-sm" style="width:auto;" data-upload-doc="artisan_card">${docs.artisan_card ? 'تحديث' : 'رفع'}</button>
          </div>
        </div>
      </div>
    `;
  }

  function renderStudioPlans() {
    const currentPlan = state.user?.plan || 'pro';
    return `
      <div class="sub-bar" style="border-bottom:1px solid var(--border);">
        <button type="button" class="icon-btn" id="studio-back-btn">${ICONS.back}</button>
        <h1 class="sub-title">اشتراكي والباقات</h1>
      </div>
      <div class="screen-pad">
        <div class="alert-sandbox" style="margin-bottom:14px;">
          <strong>عمولة 0% على كل المشاريع:</strong> اشتراك مسبق الدفع نقداً أو عبر بريدي موب / CCP بدون بطاقة بنكية.
        </div>

        <form id="redeem-code-form" style="display:flex; gap:8px; margin-bottom:16px;">
          <input id="redeem-code-input" class="text-input ltr" placeholder="رمز التفعيل (ALLO-PRO-2026)" style="flex:1;" />
          <button type="submit" class="btn btn-primary btn-sm" style="width:auto;">تفعيل</button>
        </form>

        ${PLANS.map(
          (pl) => `
          <div class="plan-card ${currentPlan === pl.id ? 'active' : ''} ${pl.recommended ? 'recommended' : ''}">
            <div style="display:flex; justify-content:space-between; align-items:center;">
              <div>
                <div style="font-family:var(--font-head); font-weight:800; font-size:16px;">${esc(pl.name_ar)}</div>
                <div style="font-size:12px; color:var(--muted);">${esc(pl.tagline_ar)}</div>
              </div>
              <div style="text-align:left;">
                <div style="font-family:var(--font-head); font-weight:800; font-size:16px; color:var(--navy);">${pl.price_month === 0 ? 'مجاني' : formatDzd(pl.price_month)}</div>
                ${pl.price_month > 0 ? `<div style="font-size:11px; color:var(--muted);">شهرياً</div>` : ''}
              </div>
            </div>
            <ul style="margin:10px 0 12px; padding-right:18px; font-size:12.5px; color:var(--text-2); line-height:1.8;">
              ${pl.features.map((f) => `<li>${esc(f)}</li>`).join('')}
            </ul>
            ${
              currentPlan === pl.id
                ? `<div class="status-badge status-completed">✓ باقتك الحالية النشطة</div>`
                : `<button type="button" class="btn btn-primary btn-sm" data-choose-plan="${pl.id}">اختيار ${esc(pl.name_ar)}</button>`
            }
          </div>`,
        ).join('')}
      </div>
    `;
  }

  function renderStudioEdit() {
    const wp = loadContractors().find((c) => c.id === (state.user?.worker_id || 101)) || loadContractors()[0];
    return `
      <div class="sub-bar" style="border-bottom:1px solid var(--border);">
        <button type="button" class="icon-btn" id="studio-back-btn">${ICONS.back}</button>
        <h1 class="sub-title">تعديل الملف المهني</h1>
      </div>
      <div class="screen-pad">
        <form id="studio-edit-form" class="form-stack">
          <div class="field-group">
            <label for="ed-title">المسمّى المهني</label>
            <input id="ed-title" class="text-input" value="${esc(wp.title_pro || '')}" required />
          </div>
          <div class="field-group">
            <label for="ed-bio">النبذة المهنية</label>
            <textarea id="ed-bio" class="text-input">${esc(wp.bio || '')}</textarea>
          </div>
          <div class="field-group">
            <label for="ed-wilaya">الولاية</label>
            <select id="ed-wilaya" class="text-input">
              ${WILAYAS.map((w) => `<option value="${w.id}" ${w.id === wp.wilaya ? 'selected' : ''}>${w.id} - ${esc(w.ar)}</option>`).join('')}
            </select>
          </div>
          <div class="field-group">
            <label for="ed-exp">سنوات الخبرة</label>
            <input id="ed-exp" type="number" min="0" max="50" class="text-input" value="${wp.experience_years}" />
          </div>
          <button type="submit" class="btn btn-primary">حفظ التعديلات</button>
        </form>
      </div>
    `;
  }

  // ── SCREEN 3 & 4: SIGNUP, LOGIN, 3-STEP OTP FORGOT PASSWORD ──────────────
  function renderSignup() {
    const isWorker = state.signupAsWorker;
    return `
      <div class="sub-bar" style="border-bottom:1px solid var(--border);">
        <button type="button" class="icon-btn" id="auth-back-btn" aria-label="رجوع">${ICONS.back}</button>
        <h1 class="sub-title">${isWorker ? 'حساب مقاول' : 'حساب جديد'}</h1>
        <img src="/assets/logo.svg" alt="الو مقاول" width="30" height="30" />
      </div>
      <div class="screen-pad">
        ${state.authError ? `<div class="alert-error" style="margin-bottom:14px;">${esc(state.authError)}</div>` : ''}
        <form id="signup-form" class="form-stack" novalidate>
          <div class="field-group">
            <label for="su-name">الاسم الكامل</label>
            <input id="su-name" name="full_name" type="text" class="text-input" placeholder="الاسم واللقب" required />
          </div>
          <div class="field-group">
            <label for="su-phone">رقم الهاتف</label>
            <input id="su-phone" name="phone" type="tel" class="text-input ltr" placeholder="06 71 08 58 95" required />
          </div>
          ${
            isWorker
              ? `<div class="field-group">
                   <label for="su-spec">التخصص الرئيسي</label>
                   <select id="su-spec" class="text-input">${SPECIALTIES.map((s) => `<option value="${s.slug}">${esc(s.name)}</option>`).join('')}</select>
                 </div>
                 <div class="field-group">
                   <label for="su-wilaya">الولاية</label>
                   <select id="su-wilaya" class="text-input">${WILAYAS.map((w) => `<option value="${w.id}" ${w.id === '68' ? 'selected' : ''}>${w.id} - ${esc(w.ar)}</option>`).join('')}</select>
                 </div>`
              : ''
          }
          <div class="field-group">
            <label for="su-pass">كلمة المرور</label>
            <input id="su-pass" name="password" type="password" class="text-input" placeholder="8 أحرف على الأقل" required />
          </div>
          <button type="submit" class="btn btn-primary" id="signup-submit-btn" style="margin-top:6px;">إنشاء الحساب</button>
        </form>
        <div class="auth-footer">
          <div>لديك حساب؟ <button type="button" class="btn-link" id="goto-login-btn">تسجيل الدخول</button></div>
          <button type="button" class="btn-link amber" id="toggle-worker-signup">${isWorker ? 'العودة لحساب عادي' : 'حساب مقاول'}</button>
        </div>
      </div>
    `;
  }

  function renderLogin() {
    return `
      <div class="sub-bar" style="border-bottom:1px solid var(--border);">
        <button type="button" class="icon-btn" id="auth-back-btn" aria-label="رجوع">${ICONS.back}</button>
        <h1 class="sub-title">تسجيل الدخول</h1>
        <img src="/assets/logo.svg" alt="الو مقاول" width="30" height="30" />
      </div>
      <div class="screen-pad">
        ${
          state.authError
            ? `<div class="alert-error" style="margin-bottom:14px;">
                 <div>${esc(state.authError)}</div>
                 <button type="button" class="btn-link amber" id="error-forgot-btn" style="padding:6px 0 0;">نسيت كلمة السر؟ أعد تعيينها عبر الهاتف</button>
               </div>`
            : ''
        }
        <form id="login-form" class="form-stack" novalidate>
          <div class="field-group">
            <label for="li-phone">رقم الهاتف</label>
            <input id="li-phone" type="tel" class="text-input ltr" value="${esc(state.loginForm.phone)}" placeholder="06 71 08 58 95" required />
          </div>
          <div class="field-group">
            <label for="li-pass">كلمة المرور</label>
            <input id="li-pass" type="password" class="text-input ltr" placeholder="••••••••" required />
          </div>
          <div class="login-row">
            <label class="check-label"><input type="checkbox" id="li-remember" ${state.loginForm.remember ? 'checked' : ''} /> <span>تذكرني</span></label>
            <button type="button" class="btn-link amber" id="goto-forgot-btn">نسيت كلمة السر؟</button>
          </div>
          <button type="submit" class="btn btn-primary" id="login-submit-btn">تسجيل الدخول</button>
        </form>
        <div class="auth-footer">
          <div>ليس لديك حساب؟ <button type="button" class="btn-link" id="goto-signup-btn">إنشاء الحساب</button></div>
        </div>
      </div>
    `;
  }

  function renderForgotPassword() {
    const o = state.otp;
    return `
      <div class="sub-bar" style="border-bottom:1px solid var(--border);">
        <button type="button" class="icon-btn" id="forgot-back-btn" aria-label="رجوع">${ICONS.back}</button>
        <h1 class="sub-title">استعادة كلمة السر</h1>
        <img src="/assets/logo.svg" alt="الو مقاول" width="30" height="30" />
      </div>
      <div class="screen-pad">
        <div class="otp-steps">
          <div class="otp-bar ${o.step >= 1 ? 'on' : ''}"></div>
          <div class="otp-bar ${o.step >= 2 ? 'on' : ''}"></div>
          <div class="otp-bar ${o.step >= 3 ? 'on' : ''}"></div>
        </div>
        ${o.error ? `<div class="alert-error" style="margin-bottom:14px;">${esc(o.error)}</div>` : ''}
        ${
          o.step === 1
            ? `<form id="otp-step1-form" class="form-stack" novalidate>
                 <div class="field-group"><label for="otp-phone">رقم الهاتف</label><input id="otp-phone" type="tel" class="text-input ltr" value="${esc(o.phone)}" placeholder="05 50 12 34 56" required /></div>
                 <button type="submit" class="btn btn-primary" id="otp-send-btn">إرسال رمز التأكيد</button>
               </form>`
            : ''
        }
        ${
          o.step === 2
            ? `<div class="alert-sandbox" style="margin-bottom:14px;">وضع التجربة (Sandbox): رمز التأكيد للرقم <span dir="ltr">${esc(o.phone)}</span> هو <strong id="sandbox-otp-code" dir="ltr">${esc(o.codeSent)}</strong></div>
               <form id="otp-step2-form" class="form-stack" novalidate>
                 <div class="field-group"><label for="otp-code">رمز التأكيد (6 أرقام)</label><input id="otp-code" type="text" inputmode="numeric" maxlength="6" class="text-input ltr otp-code-input" placeholder="000000" required /></div>
                 <button type="submit" class="btn btn-primary" id="otp-verify-btn">تأكيد الرمز</button>
                 <div style="text-align:center;">${o.cooldown > 0 ? `<span style="font-size:12.5px; color:var(--muted);">إعادة الإرسال بعد ${o.cooldown} ثانية</span>` : `<button type="button" class="btn-link amber" id="otp-resend-btn">إعادة إرسال الرمز</button>`}</div>
               </form>`
            : ''
        }
        ${
          o.step === 3
            ? `<form id="otp-step3-form" class="form-stack" novalidate>
                 <div class="field-group"><label for="otp-new-pass">كلمة المرور الجديدة</label><input id="otp-new-pass" type="password" class="text-input" placeholder="8 أحرف على الأقل" required /></div>
                 <div class="field-group"><label for="otp-confirm-pass">تأكيد كلمة المرور الجديدة</label><input id="otp-confirm-pass" type="password" class="text-input" placeholder="أعد كتابة كلمة المرور" required /></div>
                 <button type="submit" class="btn btn-primary" id="otp-reset-btn">حفظ كلمة المرور الجديدة</button>
               </form>`
            : ''
        }
      </div>
    `;
  }

  // ── MODALS & SHEETS (Wilaya 69, Daïra, Lightbox, Quote Request, Submit Bid, Review, Notifications, Delete Account) ──
  function closeSheet() {
    const root = document.getElementById('sheet-root');
    root.hidden = true;
    root.className = 'sheet-root';
    root.innerHTML = '';
  }

  function openWilayaSheet(target) {
    const root = document.getElementById('sheet-root');
    root.className = 'sheet-root';
    root.hidden = false;
    const current = target === 'home' ? state.detectedWilaya : target === 'market' ? state.marketFilter.wilaya : state.filters.wilaya;

    function drawList(q) {
      const list = searchWilayas(q);
      const container = document.getElementById('wilaya-sheet-items');
      if (!container) return;
      container.innerHTML = `
        <button type="button" class="sheet-row" id="sheet-auto-gps">
          <span style="color:var(--amber); display:flex;">${ICONS.gps}</span>
          <span>استخدام موقعي الحالي (تحديد تلقائي)</span>
        </button>
        <button type="button" class="sheet-row ${!current ? 'selected' : ''}" id="sheet-all-wilayas">
          <span class="wilaya-code">كل</span><span>كل الولايات</span>${!current ? '<span class="sheet-row-check">✓</span>' : ''}
        </button>
        <div class="sheet-divider"></div>
        ${list
          .map(
            (w) => `<button type="button" class="sheet-row ${current === w.id ? 'selected' : ''}" data-pick-wilaya="${w.id}">
                      <span class="wilaya-code">${w.id}</span><span>${esc(w.ar)}</span>${current === w.id ? '<span class="sheet-row-check">✓</span>' : ''}
                    </button>`,
          )
          .join('')}
      `;

      const applyPick = (wid) => {
        if (target === 'home') state.detectedWilaya = wid;
        else if (target === 'market') state.marketFilter.wilaya = wid;
        else { state.filters.wilaya = wid; state.filters.daira = null; }
        closeSheet();
        render();
      };

      document.getElementById('sheet-auto-gps').onclick = () => autoDetectLocation(applyPick);
      document.getElementById('sheet-all-wilayas').onclick = () => applyPick(null);
      container.querySelectorAll('[data-pick-wilaya]').forEach((b) => {
        b.onclick = () => applyPick(b.getAttribute('data-pick-wilaya'));
      });
    }

    root.innerHTML = `
      <div class="sheet-panel" role="dialog" aria-label="اختر الولاية">
        <div class="sheet-handle"></div>
        <div class="sheet-header">
          <h3 class="sheet-title">اختر الولاية (${WILAYAS.length} ولاية)</h3>
          <button type="button" class="btn-link" id="close-sheet-btn">إغلاق</button>
        </div>
        <div class="sheet-search">
          <div class="search-box">${ICONS.search}<input type="search" id="wilaya-sheet-search" placeholder="ابحث عن ولاية (مثال: بوسعادة أو 68)..." autocomplete="off" /></div>
        </div>
        <div class="sheet-list" id="wilaya-sheet-items"></div>
      </div>
    `;
    root.onclick = (e) => { if (e.target === root) closeSheet(); };
    document.getElementById('close-sheet-btn').onclick = closeSheet;
    document.getElementById('wilaya-sheet-search').oninput = (e) => drawList(e.target.value);
    drawList('');
  }

  function openDairaSheet() {
    const wid = state.filters.wilaya;
    if (!wid) return;
    const allDairas = DAIRAS[wid] || [];
    const current = state.filters.daira;
    const root = document.getElementById('sheet-root');
    root.className = 'sheet-root';
    root.hidden = false;

    function drawList(q) {
      const list = q ? allDairas.filter((d) => arabicMatches(q, [d.ar, d.fr])) : allDairas;
      const container = document.getElementById('daira-sheet-items');
      if (!container) return;
      container.innerHTML = `
        <button type="button" class="sheet-row ${!current ? 'selected' : ''}" id="sheet-all-dairas">
          <span class="wilaya-code">كل</span><span>كل الدوائر</span>${!current ? '<span class="sheet-row-check">✓</span>' : ''}
        </button>
        <div class="sheet-divider"></div>
        ${list
          .map(
            (d) => `<button type="button" class="sheet-row ${current === d.ar ? 'selected' : ''}" data-pick-daira="${esc(d.ar)}">
                      <span style="color:var(--muted); display:flex;">${ICONS.daira}</span><span>دائرة ${esc(d.ar)}</span>${current === d.ar ? '<span class="sheet-row-check">✓</span>' : ''}
                    </button>`,
          )
          .join('')}
      `;
      document.getElementById('sheet-all-dairas').onclick = () => { state.filters.daira = null; closeSheet(); render(); };
      container.querySelectorAll('[data-pick-daira]').forEach((b) => {
        b.onclick = () => { state.filters.daira = b.getAttribute('data-pick-daira'); closeSheet(); render(); };
      });
    }

    root.innerHTML = `
      <div class="sheet-panel" role="dialog" aria-label="اختر الدائرة">
        <div class="sheet-handle"></div>
        <div class="sheet-header"><h3 class="sheet-title">دوائر ولاية ${esc(wilayaName(wid))}</h3><button type="button" class="btn-link" id="close-sheet-btn">إغلاق</button></div>
        <div class="sheet-search"><div class="search-box">${ICONS.search}<input type="search" id="daira-sheet-search" placeholder="ابحث عن دائرة..." autocomplete="off" /></div></div>
        <div class="sheet-list" id="daira-sheet-items"></div>
      </div>
    `;
    root.onclick = (e) => { if (e.target === root) closeSheet(); };
    document.getElementById('close-sheet-btn').onclick = closeSheet;
    document.getElementById('daira-sheet-search').oninput = (e) => drawList(e.target.value);
    drawList('');
  }

  function openLightbox(item) {
    const root = document.getElementById('sheet-root');
    root.className = 'sheet-root center-modal';
    root.hidden = false;
    root.innerHTML = `
      <div class="modal-panel" style="padding:12px;">
        <img src="${esc(item.img)}" alt="${esc(item.title)}" style="width:100%; border-radius:12px; max-height:360px; object-fit:cover;" />
        <div style="padding:10px 4px 4px;">
          <div style="font-family:var(--font-head); font-weight:800; font-size:15.5px;">${esc(item.title)}</div>
          <div style="font-size:12px; color:var(--muted); margin-top:3px;">${esc(item.location)} · ${esc(item.year)} · ${esc(item.tag || '')}</div>
        </div>
        <button type="button" class="btn btn-outline btn-sm" id="close-sheet-btn" style="margin-top:8px;">إغلاق</button>
      </div>
    `;
    root.onclick = (e) => { if (e.target === root) closeSheet(); };
    document.getElementById('close-sheet-btn').onclick = closeSheet;
  }

  function openNotificationsSheet() {
    const notifs = loadNotifs();
    const root = document.getElementById('sheet-root');
    root.className = 'sheet-root';
    root.hidden = false;
    root.innerHTML = `
      <div class="sheet-panel" role="dialog" aria-label="الإشعارات">
        <div class="sheet-handle"></div>
        <div class="sheet-header">
          <h3 class="sheet-title">الإشعارات</h3>
          <button type="button" class="btn-link amber" id="mark-all-read-btn">تعليم الكل كمقروء</button>
        </div>
        <div class="sheet-list">
          ${notifs
            .map(
              (n) => `
              <button type="button" class="sheet-row" style="align-items:flex-start; background:${n.read ? 'transparent' : 'var(--surface)'}; margin-bottom:6px;" data-notif-id="${esc(n.id)}">
                <span style="width:8px; height:8px; border-radius:50%; background:${n.read ? 'transparent' : 'var(--amber)'}; margin-top:7px; flex-shrink:0;"></span>
                <div style="flex:1;">
                  <div style="font-size:13.5px; font-weight:700;">${esc(n.title)}</div>
                  <div style="font-size:12px; color:var(--text-2); font-weight:400; margin-top:2px; line-height:1.5;">${esc(n.body)}</div>
                  <div style="font-size:11px; color:var(--muted); margin-top:4px;">${esc(n.time)}</div>
                </div>
              </button>`,
            )
            .join('')}
        </div>
      </div>
    `;
    root.onclick = (e) => { if (e.target === root) closeSheet(); };
    document.getElementById('mark-all-read-btn').onclick = () => {
      saveJson(K.NOTIFS, notifs.map((n) => ({ ...n, read: true })));
      closeSheet();
      render();
      showToast('تم تعليم جميع الإشعارات كمقروءة');
    };
    root.querySelectorAll('[data-notif-id]').forEach((b) => {
      b.onclick = () => {
        const id = b.getAttribute('data-notif-id');
        const target = notifs.find((x) => x.id === id);
        saveJson(K.NOTIFS, notifs.map((n) => (n.id === id ? { ...n, read: true } : n)));
        closeSheet();
        if (target?.action?.type === 'project') {
          state.activeProjectId = target.action.id;
          navigate('project-detail');
        } else if (target?.action?.type === 'chat') {
          state.activeConvId = target.action.id;
          navigate('chat');
        } else {
          navigate('search');
        }
      };
    });
  }

  function openNewProjectModal(preselectedWorker = null) {
    if (!state.user) {
      navigate('signup');
      showToast('أنشئ حساباً في ثوانٍ لنشر مشروعك');
      return;
    }
    const root = document.getElementById('sheet-root');
    root.className = 'sheet-root center-modal';
    root.hidden = false;
    const defaultWilaya = preselectedWorker?.wilaya || state.detectedWilaya || '68';

    root.innerHTML = `
      <div class="modal-panel" role="dialog" aria-label="مشروع جديد">
        <h3 style="margin:0 0 12px; font-family:var(--font-head); font-size:17.5px;">
          ${preselectedWorker ? `طلب عرض سعر من ${esc(preselectedWorker.full_name)}` : 'نشر مشروع جديد'}
        </h3>
        <form id="new-project-form" class="form-stack">
          <div class="field-group">
            <label for="np-title">عنوان المشروع</label>
            <input id="np-title" class="text-input" placeholder="مثال: ترميم شقة F3 أو تركيب تدفئة" required />
          </div>
          <div class="field-group">
            <label for="np-spec">التخصص</label>
            <select id="np-spec" class="text-input">
              ${SPECIALTIES.map((s) => `<option value="${s.slug}" ${preselectedWorker?.specialties?.[0] === s.slug ? 'selected' : ''}>${esc(s.name)}</option>`).join('')}
            </select>
          </div>
          <div class="field-group">
            <label for="np-wilaya">الولاية</label>
            <select id="np-wilaya" class="text-input">
              ${WILAYAS.map((w) => `<option value="${w.id}" ${w.id === defaultWilaya ? 'selected' : ''}>${w.id} - ${esc(w.ar)}</option>`).join('')}
            </select>
          </div>
          <div class="field-group">
            <label for="np-urgency">الأجل المطلوب</label>
            <select id="np-urgency" class="text-input">
              ${Object.entries(URGENCY).map(([k, v]) => `<option value="${k}">${esc(v)}</option>`).join('')}
            </select>
          </div>
          <div class="field-group">
            <label for="np-desc">تفاصيل العمل</label>
            <textarea id="np-desc" class="text-input" placeholder="المساحة، حالة المكان، وما تريد إنجازه..."></textarea>
          </div>
          <div style="display:flex; gap:8px;">
            <button type="button" class="btn btn-outline" id="close-sheet-btn" style="flex:1;">إلغاء</button>
            <button type="submit" class="btn btn-primary" style="flex:1;">إرسال</button>
          </div>
        </form>
      </div>
    `;
    root.onclick = (e) => { if (e.target === root) closeSheet(); };
    document.getElementById('close-sheet-btn').onclick = closeSheet;
    document.getElementById('new-project-form').onsubmit = (e) => {
      e.preventDefault();
      const title = document.getElementById('np-title').value.trim();
      if (!title) return;
      const wid = document.getElementById('np-wilaya').value;
      const list = loadProjects();
      const id = 'PRJ-' + Date.now();
      list.unshift({
        id,
        ownerId: state.user.id,
        ownerName: state.user.full_name,
        title,
        description: document.getElementById('np-desc').value.trim() || 'مطلوب معاينة وتقديم عرض سعر مفصّل.',
        specialties: [document.getElementById('np-spec').value],
        wilaya: wid,
        daira: (DAIRAS[wid] && DAIRAS[wid][0]?.ar) || null,
        urgency: document.getElementById('np-urgency').value,
        status: 'open',
        selected_worker_id: null,
        reviewed: false,
        created_at: 'الآن',
        quotes: preselectedWorker
          ? [
              {
                id: 'Q-' + Date.now(),
                worker_id: preselectedWorker.id,
                worker_name: preselectedWorker.full_name,
                worker_rating: preselectedWorker.rating,
                worker_verified: preselectedWorker.verified,
                amount: 95000,
                estimated_days: 6,
                message: 'شكراً لتواصلك المباشر، استلمت تفاصيل مشروعك وسأؤكد لك العرض النهائي بعد المعاينة.',
                status: 'pending',
                created_at: 'الآن',
              },
            ]
          : [],
      });
      saveJson(K.PROJECTS, list);
      closeSheet();
      state.activeProjectId = id;
      navigate('project-detail');
      showToast(preselectedWorker ? `تم إرسال طلبك إلى ${preselectedWorker.full_name}` : 'تم نشر مشروعك بنجاح');
    };
  }

  function openSubmitQuoteModal(project) {
    const root = document.getElementById('sheet-root');
    root.className = 'sheet-root center-modal';
    root.hidden = false;
    root.innerHTML = `
      <div class="modal-panel" role="dialog">
        <h3 style="margin:0 0 12px; font-family:var(--font-head); font-size:17px;">تقديم عرض سعر</h3>
        <form id="bid-form" class="form-stack">
          <div class="field-group"><label for="bid-amount">المبلغ المقترح (دج)</label><input id="bid-amount" type="number" min="1000" class="text-input ltr" placeholder="85000" required /></div>
          <div class="field-group"><label for="bid-days">مدة التنفيذ (بالأيام)</label><input id="bid-days" type="number" min="1" class="text-input ltr" placeholder="5" required /></div>
          <div class="field-group"><label for="bid-msg">تفاصيل العرض</label><textarea id="bid-msg" class="text-input" placeholder="اذكر ما يشمله السعر وموعد البدء..." required></textarea></div>
          <div style="display:flex; gap:8px;">
            <button type="button" class="btn btn-outline" id="close-sheet-btn" style="flex:1;">إلغاء</button>
            <button type="submit" class="btn btn-primary" style="flex:1;">إرسال العرض</button>
          </div>
        </form>
      </div>
    `;
    root.onclick = (e) => { if (e.target === root) closeSheet(); };
    document.getElementById('close-sheet-btn').onclick = closeSheet;
    document.getElementById('bid-form').onsubmit = (e) => {
      e.preventDefault();
      const amount = Number(document.getElementById('bid-amount').value);
      const days = Number(document.getElementById('bid-days').value);
      const message = document.getElementById('bid-msg').value.trim();
      if (!amount || amount < 1000) return;
      const list = loadProjects();
      const p = list.find((x) => x.id === project.id);
      if (p) {
        p.quotes.push({
          id: 'Q-' + Date.now(),
          worker_id: state.user.worker_id || 101,
          worker_name: state.user.full_name,
          worker_rating: 4.9,
          worker_verified: true,
          amount,
          estimated_days: days || 5,
          message,
          status: 'pending',
          created_at: 'الآن',
        });
        saveJson(K.PROJECTS, list);
      }
      closeSheet();
      render();
      showToast('تم إرسال عرض السعر بنجاح');
    };
  }

  function openReviewModal(project) {
    let stars = 5;
    const root = document.getElementById('sheet-root');
    root.className = 'sheet-root center-modal';
    root.hidden = false;
    root.innerHTML = `
      <div class="modal-panel" role="dialog">
        <h3 style="margin:0 0 8px; font-family:var(--font-head); font-size:17px;">تقييم المقاول</h3>
        <div id="star-picker" style="display:flex; justify-content:center; gap:6px; font-size:30px; color:var(--amber-bright); margin:10px 0;">
          ${[1, 2, 3, 4, 5].map((n) => `<button type="button" data-star="${n}" style="border:none; background:none; font-size:30px; color:var(--amber-bright); cursor:pointer;">★</button>`).join('')}
        </div>
        <form id="review-form" class="form-stack">
          <textarea id="rev-text" class="text-input" placeholder="كيف كانت تجربتك مع المقاول وجودة العمل؟" required></textarea>
          <div style="display:flex; gap:8px;">
            <button type="button" class="btn btn-outline" id="close-sheet-btn" style="flex:1;">إلغاء</button>
            <button type="submit" class="btn btn-primary" style="flex:1;">نشر التقييم</button>
          </div>
        </form>
      </div>
    `;
    root.onclick = (e) => { if (e.target === root) closeSheet(); };
    document.getElementById('close-sheet-btn').onclick = closeSheet;
    root.querySelectorAll('[data-star]').forEach((b) => {
      b.onclick = () => {
        stars = Number(b.getAttribute('data-star'));
        root.querySelectorAll('[data-star]').forEach((x) => {
          x.style.opacity = Number(x.getAttribute('data-star')) <= stars ? '1' : '0.28';
        });
      };
    });
    document.getElementById('review-form').onsubmit = (e) => {
      e.preventDefault();
      const text = document.getElementById('rev-text').value.trim();
      const projects = loadProjects();
      const p = projects.find((x) => x.id === project.id);
      if (p) { p.reviewed = true; saveJson(K.PROJECTS, projects); }
      const contractors = loadContractors();
      const w = contractors.find((x) => x.id === project.selected_worker_id);
      if (w) {
        w.recent_reviews = w.recent_reviews || [];
        w.recent_reviews.unshift({ author: state.user.full_name, project: project.title, date: 'الآن', rating: stars, text });
        w.reviews += 1;
        saveJson(K.CONTRACTORS, contractors);
      }
      closeSheet();
      render();
      showToast('شكراً! تم نشر تقييمك على ملف المقاول');
    };
  }

  function openDeleteConfirmModal() {
    const root = document.getElementById('sheet-root');
    root.className = 'sheet-root center-modal';
    root.hidden = false;
    root.innerHTML = `
      <div class="modal-panel" role="alertdialog" aria-label="تأكيد حذف الحساب">
        <h3 style="margin:0 0 10px; font-family:var(--font-head); font-size:18px; color:var(--danger);">حذف الحساب نهائياً</h3>
        <p style="margin:0 0 20px; font-size:13.5px; line-height:1.7; color:var(--text-2);">
          هل أنت متأكد من رغبتك في حذف حسابك؟ سيتم مسح جميع بياناتك بشكل دائم ولا يمكن التراجع عن هذا الإجراء.
        </p>
        <div style="display:flex; gap:10px;">
          <button type="button" class="btn btn-outline" id="cancel-delete-btn" style="flex:1;">إلغاء</button>
          <button type="button" class="btn btn-danger" id="confirm-delete-btn" style="flex:1;">تأكيد الحذف</button>
        </div>
      </div>
    `;
    root.onclick = (e) => { if (e.target === root) closeSheet(); };
    document.getElementById('cancel-delete-btn').onclick = closeSheet;
    document.getElementById('confirm-delete-btn').onclick = () => {
      if (state.user) saveJson(K.USERS, loadUsers().filter((u) => u.id !== state.user.id));
      clearSession();
      state.user = null;
      closeSheet();
      navigate('account');
      showToast('تم حذف الحساب نهائياً');
    };
  }

  function openOrStartChat(workerId) {
    if (!state.user) {
      navigate('signup');
      showToast('أنشئ حساباً في ثوانٍ لبدء المحادثة');
      return;
    }
    const w = loadContractors().find((x) => x.id === Number(workerId));
    if (!w) return;
    const convs = loadConvs();
    let c = convs.find((x) => x.worker_id === w.id);
    if (!c) {
      c = {
        id: 'CONV-' + Date.now(),
        worker_id: w.id,
        other_name: w.full_name,
        other_role: w.title_pro || SPEC_MAP[w.specialties[0]] || 'مقاول',
        verified: w.verified,
        unread: 0,
        messages: [{ id: 1, from: 'them', text: `مرحباً! أنا ${w.full_name}. كيف يمكنني مساعدتك في مشروعك؟`, time: 'الآن' }],
      };
      convs.unshift(c);
      saveJson(K.CONVS, convs);
    }
    state.activeConvId = c.id;
    navigate('chat');
  }

  // ── Navigation, Bottom Nav & Sticky Footer Orchestrator ──────────────────
  function navigate(route) {
    if (route !== state.route && ['home', 'search', 'projects', 'messages', 'account', 'market', 'my-bids'].includes(state.route)) {
      state.prevRoute = state.route;
    }
    state.route = route;
    state.authError = null;
    if (route !== 'signup') state.signupAsWorker = false;
    render();
    document.getElementById('app-view').scrollTop = 0;
  }

  function startOtpCooldown() {
    clearInterval(state.otp.timerId);
    state.otp.cooldown = 60;
    state.otp.timerId = setInterval(() => {
      state.otp.cooldown = Math.max(0, state.otp.cooldown - 1);
      if (state.otp.cooldown === 0) clearInterval(state.otp.timerId);
      if (state.route === 'forgot' && state.otp.step === 2) render();
    }, 1000);
  }

  function renderBottomNav() {
    const nav = document.getElementById('bottom-nav');
    const hideNav = ['signup', 'login', 'forgot', 'worker-profile', 'project-detail', 'chat', 'worker-studio-portfolio', 'worker-studio-verify', 'worker-studio-plans', 'worker-studio-edit'].includes(state.route);
    if (hideNav) {
      nav.style.display = 'none';
      return;
    }
    nav.style.display = 'grid';
    const unreadChat = state.user ? unreadChatCount() : 0;

    if (isWorkerMode()) {
      nav.className = 'bottom-nav cols-4';
      nav.innerHTML = `
        <button type="button" class="nav-item ${state.route === 'market' ? 'active' : ''}" data-tab="market" id="nav-market">${ICONS.briefcase}<span>السوق</span></button>
        <button type="button" class="nav-item ${state.route === 'my-bids' ? 'active' : ''}" data-tab="my-bids" id="nav-bids">${ICONS.quote}<span>عروضي</span></button>
        <button type="button" class="nav-item ${state.route === 'messages' ? 'active' : ''}" data-tab="messages" id="nav-messages">${ICONS.chat}<span>الرسائل</span>${unreadChat ? `<span class="nav-badge">${unreadChat}</span>` : ''}</button>
        <button type="button" class="nav-item ${state.route === 'account' ? 'active' : ''}" data-tab="account" id="nav-account">${ICONS.user}<span>ملفي</span></button>
      `;
    } else {
      nav.className = 'bottom-nav cols-5';
      nav.innerHTML = `
        <button type="button" class="nav-item ${state.route === 'home' ? 'active' : ''}" data-tab="home" id="nav-home">${ICONS.home}<span>استكشف</span></button>
        <button type="button" class="nav-item ${state.route === 'search' ? 'active' : ''}" data-tab="search" id="nav-search">${ICONS.search}<span>بحث</span></button>
        <button type="button" class="nav-item ${state.route === 'projects' ? 'active' : ''}" data-tab="projects" id="nav-projects">${ICONS.folder}<span>مشاريعي</span></button>
        <button type="button" class="nav-item ${state.route === 'messages' ? 'active' : ''}" data-tab="messages" id="nav-messages">${ICONS.chat}<span>الرسائل</span>${unreadChat ? `<span class="nav-badge">${unreadChat}</span>` : ''}</button>
        <button type="button" class="nav-item ${state.route === 'account' ? 'active' : ''}" data-tab="account" id="nav-account">${ICONS.user}<span>حسابي</span></button>
      `;
    }
    nav.querySelectorAll('.nav-item').forEach((b) => {
      b.onclick = () => navigate(b.getAttribute('data-tab'));
    });
  }

  function renderStickySlot() {
    const slot = document.getElementById('sticky-slot');
    if (state.route === 'worker-profile') {
      const w = loadContractors().find((x) => x.id === state.activeWorkerId) || loadContractors()[0];
      slot.hidden = false;
      slot.innerHTML = `
        <div style="display:flex; gap:10px;">
          <button type="button" class="btn btn-primary" id="pro-quote-cta" style="flex:3;">${ICONS.quote} <span>طلب عرض سعر</span></button>
          <button type="button" class="btn btn-outline" id="pro-chat-cta" style="flex:2;">${ICONS.chat} <span>مراسلة</span></button>
        </div>
      `;
      document.getElementById('pro-quote-cta').onclick = () => openNewProjectModal(w);
      document.getElementById('pro-chat-cta').onclick = () => openOrStartChat(w.id);
    } else if (state.route === 'chat') {
      slot.hidden = false;
      slot.innerHTML = `
        <form id="chat-send-form" class="chat-composer">
          <input id="chat-input" type="text" placeholder="اكتب رسالتك هنا..." autocomplete="off" />
          <button type="submit" class="btn btn-primary btn-sm" style="width:44px; height:44px; padding:0; border-radius:50%;" aria-label="إرسال">${ICONS.send}</button>
        </form>
      `;
      document.getElementById('chat-send-form').onsubmit = (e) => {
        e.preventDefault();
        const inp = document.getElementById('chat-input');
        sendChatMessage(inp.value);
      };
    } else {
      slot.hidden = true;
      slot.innerHTML = '';
    }
  }

  function sendChatMessage(rawText) {
    const text = String(rawText || '').trim();
    if (!text) return;
    const convs = loadConvs();
    const c = convs.find((x) => x.id === state.activeConvId);
    if (!c) return;
    c.messages.push({ id: Date.now(), from: 'me', text, time: 'الآن' });
    saveJson(K.CONVS, convs);
    render();
    const v = document.getElementById('app-view');
    v.scrollTop = v.scrollHeight;
    setTimeout(() => {
      const fresh = loadConvs();
      const target = fresh.find((x) => x.id === c.id);
      if (target) {
        target.messages.push({
          id: Date.now() + 1,
          from: 'them',
          text: 'تم استلام رسالتك، سأراجع التفاصيل وأتواصل معك فوراً بإذن الله.',
          time: 'الآن',
        });
        saveJson(K.CONVS, fresh);
        if (state.route === 'chat' && state.activeConvId === c.id) {
          render();
          document.getElementById('app-view').scrollTop = document.getElementById('app-view').scrollHeight;
        }
      }
    }, 650);
  }

  function render() {
    const view = document.getElementById('app-view');
    renderBottomNav();
    renderStickySlot();

    document.querySelectorAll('.guide-btn').forEach((btn) => {
      const j = btn.getAttribute('data-jump');
      btn.classList.toggle('active', j === state.route || (j === 'worker-showcase' && state.route === 'worker-profile'));
    });

    const routes = {
      home: renderHome,
      search: renderSearch,
      'worker-profile': renderWorkerProfile,
      projects: renderProjects,
      'project-detail': renderProjectDetail,
      messages: renderMessages,
      chat: renderChatThread,
      market: renderMarket,
      'my-bids': renderMyBids,
      account: renderAccount,
      'worker-studio-portfolio': renderStudioPortfolio,
      'worker-studio-verify': renderStudioVerify,
      'worker-studio-plans': renderStudioPlans,
      'worker-studio-edit': renderStudioEdit,
      signup: renderSignup,
      login: renderLogin,
      forgot: renderForgotPassword,
    };
    view.innerHTML = (routes[state.route] || renderHome)();
    bindEvents();
  }

  function bindEvents() {
    // Global delegations
    document.querySelectorAll('[data-open-worker]').forEach((el) => {
      el.onclick = () => {
        state.activeWorkerId = Number(el.getAttribute('data-open-worker'));
        state.workerTab = 0;
        navigate('worker-profile');
      };
    });
    document.querySelectorAll('[data-open-project]').forEach((el) => {
      el.onclick = () => {
        state.activeProjectId = el.getAttribute('data-open-project');
        navigate('project-detail');
      };
    });
    const notifBtn = document.getElementById('open-notifs-btn');
    if (notifBtn) notifBtn.onclick = openNotificationsSheet;

    if (state.route === 'home') {
      document.getElementById('home-loc-btn').onclick = () => openWilayaSheet('home');
      document.getElementById('home-search-form').onsubmit = (e) => {
        e.preventDefault();
        state.filters.q = document.getElementById('home-search-input').value.trim();
        state.filters.wilaya = state.detectedWilaya;
        state.filters.daira = null;
        navigate('search');
      };
      document.getElementById('home-all-specs').onclick = () => navigate('search');
      document.getElementById('home-all-workers').onclick = () => { state.filters.wilaya = state.detectedWilaya; navigate('search'); };
      document.querySelectorAll('[data-home-spec]').forEach((b) => {
        b.onclick = () => { state.filters.specialty = b.getAttribute('data-home-spec'); state.filters.wilaya = state.detectedWilaya; state.filters.daira = null; navigate('search'); };
      });
    }

    if (state.route === 'search') {
      const qInp = document.getElementById('search-query-input');
      qInp.oninput = (e) => {
        state.filters.q = e.target.value;
        const pos = e.target.selectionStart;
        render();
        const next = document.getElementById('search-query-input');
        if (next) { next.focus(); try { next.setSelectionRange(pos, pos); } catch (_) {} }
      };
      const cq = document.getElementById('clear-q-btn');
      if (cq) cq.onclick = () => { state.filters.q = ''; render(); };
      document.getElementById('search-sort').onchange = (e) => { state.filters.sort = e.target.value; render(); };
      document.getElementById('chip-wilaya').onclick = () => openWilayaSheet('search');
      const dc = document.getElementById('chip-daira');
      if (dc) dc.onclick = openDairaSheet;
      document.getElementById('chip-verified').onclick = () => { state.filters.verifiedOnly = !state.filters.verifiedOnly; render(); };
      const resetAll = () => { state.filters = { q: '', wilaya: null, daira: null, specialty: null, verifiedOnly: false, sort: 'rating' }; render(); };
      const cc = document.getElementById('chip-clear'); if (cc) cc.onclick = resetAll;
      const ec = document.getElementById('empty-clear-btn'); if (ec) ec.onclick = resetAll;
      document.querySelectorAll('[data-filter-spec]').forEach((b) => {
        b.onclick = () => { const s = b.getAttribute('data-filter-spec'); state.filters.specialty = state.filters.specialty === s ? null : s; render(); };
      });
    }

    if (state.route === 'worker-profile') {
      const w = loadContractors().find((x) => x.id === state.activeWorkerId) || loadContractors()[0];
      document.getElementById('pro-back-btn').onclick = () => navigate(state.prevRoute || (isWorkerMode() ? 'account' : 'home'));
      document.getElementById('pro-share-btn').onclick = () => showToast(`تم نسخ رابط ملف ${w.full_name}`);
      document.getElementById('pro-fav-btn').onclick = () => {
        const favs = loadFavs();
        const idx = favs.indexOf(w.id);
        if (idx >= 0) { favs.splice(idx, 1); showToast('تمت الإزالة من المحفوظات'); }
        else { favs.push(w.id); showToast('تم حفظ المقاول في المفضلة'); }
        saveJson(K.FAVS, favs);
        render();
      };
      document.querySelectorAll('[data-pro-tab]').forEach((t) => {
        t.onclick = () => { state.workerTab = Number(t.getAttribute('data-pro-tab')); render(); };
      });
      document.querySelectorAll('[data-lightbox-idx]').forEach((t) => {
        t.onclick = () => {
          const item = (w.portfolio || [])[Number(t.getAttribute('data-lightbox-idx'))];
          if (item) openLightbox(item);
        };
      });
    }

    if (state.route === 'projects') {
      if (!state.user) {
        document.getElementById('proj-signup-btn').onclick = () => navigate('signup');
        document.getElementById('proj-login-btn').onclick = () => navigate('login');
      } else {
        const b1 = document.getElementById('new-project-btn'); if (b1) b1.onclick = () => openNewProjectModal();
        const b2 = document.getElementById('empty-new-proj-btn'); if (b2) b2.onclick = () => openNewProjectModal();
      }
    }

    if (state.route === 'project-detail') {
      const p = loadProjects().find((x) => x.id === state.activeProjectId);
      document.getElementById('pd-back-btn').onclick = () => navigate(isWorkerMode() ? 'market' : 'projects');
      const cmp = document.getElementById('pd-complete-btn');
      if (cmp && p) {
        cmp.onclick = () => {
          const list = loadProjects();
          const row = list.find((x) => x.id === p.id);
          if (row) { row.status = 'completed'; saveJson(K.PROJECTS, list); }
          render();
          showToast('تم إتمام المشروع بنجاح — يمكنك الآن تقييم المقاول');
        };
      }
      const rev = document.getElementById('pd-review-btn');
      if (rev && p) rev.onclick = () => openReviewModal(p);
      const bid = document.getElementById('pd-submit-quote-btn');
      if (bid && p) bid.onclick = () => openSubmitQuoteModal(p);

      document.querySelectorAll('[data-accept-quote]').forEach((b) => {
        b.onclick = () => {
          const qid = b.getAttribute('data-accept-quote');
          const list = loadProjects();
          const row = list.find((x) => x.id === p.id);
          if (row) {
            row.quotes.forEach((q) => {
              q.status = q.id === qid ? 'accepted' : 'rejected';
              if (q.id === qid) row.selected_worker_id = q.worker_id;
            });
            row.status = 'in_progress';
            saveJson(K.PROJECTS, list);
          }
          render();
          showToast('تم قبول العرض وبدء تنفيذ المشروع');
        };
      });
      document.querySelectorAll('[data-chat-worker]').forEach((b) => {
        b.onclick = () => openOrStartChat(b.getAttribute('data-chat-worker'));
      });
    }

    if (state.route === 'messages') {
      if (!state.user) {
        document.getElementById('msg-signup-btn').onclick = () => navigate('signup');
        document.getElementById('msg-login-btn').onclick = () => navigate('login');
      } else {
        document.querySelectorAll('[data-open-conv]').forEach((b) => {
          b.onclick = () => {
            const cid = b.getAttribute('data-open-conv');
            const convs = loadConvs();
            const c = convs.find((x) => x.id === cid);
            if (c) { c.unread = 0; saveJson(K.CONVS, convs); }
            state.activeConvId = cid;
            navigate('chat');
          };
        });
      }
    }

    if (state.route === 'chat') {
      document.getElementById('chat-back-btn').onclick = () => navigate('messages');
      document.querySelectorAll('[data-quick-msg]').forEach((b) => {
        b.onclick = () => sendChatMessage(b.getAttribute('data-quick-msg'));
      });
    }

    if (state.route === 'market') {
      document.getElementById('mkt-wilaya-chip').onclick = () => openWilayaSheet('market');
      document.querySelectorAll('[data-mkt-spec]').forEach((b) => {
        b.onclick = () => {
          const s = b.getAttribute('data-mkt-spec');
          state.marketFilter.specialty = state.marketFilter.specialty === s ? null : s;
          render();
        };
      });
    }

    if (state.route === 'my-bids') {
      const gm = document.getElementById('goto-market-btn');
      if (gm) gm.onclick = () => navigate('market');
    }

    if (state.route === 'account') {
      if (!state.user) {
        document.getElementById('guest-signup-btn').onclick = () => navigate('signup');
        document.getElementById('guest-login-btn').onclick = () => navigate('login');
      } else {
        document.getElementById('account-logout-btn').onclick = () => {
          clearSession();
          state.user = null;
          navigate('account');
          showToast('تم تسجيل الخروج');
        };
        document.getElementById('account-delete-btn').onclick = openDeleteConfirmModal;
        const ta = document.getElementById('toggle-avail-btn');
        if (ta) {
          ta.onclick = () => {
            const list = loadContractors();
            const wp = list.find((c) => c.id === (state.user.worker_id || 101));
            if (wp) { wp.is_available = wp.is_available === false; saveJson(K.CONTRACTORS, list); }
            render();
            showToast(wp?.is_available ? 'ملفك الآن متاح لاستقبال المشاريع' : 'تم إيقاف استقبال المشاريع مؤقتاً');
          };
        }
        const sp = document.getElementById('studio-portfolio-btn'); if (sp) sp.onclick = () => navigate('worker-studio-portfolio');
        const sv = document.getElementById('studio-verify-btn'); if (sv) sv.onclick = () => navigate('worker-studio-verify');
        const spl = document.getElementById('studio-plans-btn'); if (spl) spl.onclick = () => navigate('worker-studio-plans');
        const se = document.getElementById('studio-edit-btn'); if (se) se.onclick = () => navigate('worker-studio-edit');
      }
    }

    if (['worker-studio-portfolio', 'worker-studio-verify', 'worker-studio-plans', 'worker-studio-edit'].includes(state.route)) {
      document.getElementById('studio-back-btn').onclick = () => navigate('account');
    }

    if (state.route === 'worker-studio-portfolio') {
      document.getElementById('add-work-btn').onclick = () => {
        const list = loadContractors();
        const wp = list.find((c) => c.id === (state.user?.worker_id || 101));
        if (wp) {
          wp.portfolio = wp.portfolio || [];
          wp.portfolio.unshift({
            img: '/assets/work/placo_ceiling.jpg',
            title: 'مشروع تشطيب جديد ' + (wp.portfolio.length + 1),
            location: wilayaName(wp.wilaya),
            year: '2026',
            tag: 'جديد',
            before_after: true,
          });
          saveJson(K.CONTRACTORS, list);
          render();
          showToast('تمت إضافة المشروع إلى معرض أعمالك');
        }
      };
    }

    if (state.route === 'worker-studio-verify') {
      document.querySelectorAll('[data-upload-doc]').forEach((b) => {
        b.onclick = () => {
          const key = b.getAttribute('data-upload-doc');
          const users = loadUsers();
          const u = users.find((x) => x.id === state.user.id);
          if (u) {
            u.docs = u.docs || {};
            u.docs[key] = true;
            u.verification_status = 'verified';
            saveJson(K.USERS, users);
            state.user = u;
          }
          render();
          showToast('تم رفع المستند وتحديث حالة التوثيق ✓');
        };
      });
    }

    if (state.route === 'worker-studio-plans') {
      document.getElementById('redeem-code-form').onsubmit = (e) => {
        e.preventDefault();
        const code = document.getElementById('redeem-code-input').value.trim().toUpperCase();
        const targetPlan = code === 'ALLO-GOLD-2026' ? 'gold' : code === 'ALLO-PRO-2026' ? 'pro' : null;
        if (!targetPlan) { showToast('رمز التفعيل غير صحيح (جرّب ALLO-PRO-2026)'); return; }
        const users = loadUsers();
        const u = users.find((x) => x.id === state.user.id);
        if (u) { u.plan = targetPlan; saveJson(K.USERS, users); state.user = u; }
        render();
        showToast('تم تفعيل الباقة بنجاح!');
      };
      document.querySelectorAll('[data-choose-plan]').forEach((b) => {
        b.onclick = () => {
          const pid = b.getAttribute('data-choose-plan');
          const users = loadUsers();
          const u = users.find((x) => x.id === state.user.id);
          if (u) { u.plan = pid; saveJson(K.USERS, users); state.user = u; }
          render();
          showToast('تم تحديث باقتك (0% عمولة على المشاريع)');
        };
      });
    }

    if (state.route === 'worker-studio-edit') {
      document.getElementById('studio-edit-form').onsubmit = (e) => {
        e.preventDefault();
        const list = loadContractors();
        const wp = list.find((c) => c.id === (state.user?.worker_id || 101));
        if (wp) {
          wp.title_pro = document.getElementById('ed-title').value.trim();
          wp.bio = document.getElementById('ed-bio').value.trim();
          wp.wilaya = document.getElementById('ed-wilaya').value;
          wp.experience_years = Number(document.getElementById('ed-exp').value) || wp.experience_years;
          saveJson(K.CONTRACTORS, list);
        }
        navigate('account');
        showToast('تم حفظ تعديلات ملفك المهني');
      };
    }

    if (state.route === 'signup') {
      document.getElementById('auth-back-btn').onclick = () => navigate('account');
      document.getElementById('goto-login-btn').onclick = () => navigate('login');
      document.getElementById('toggle-worker-signup').onclick = () => { state.signupAsWorker = !state.signupAsWorker; state.authError = null; render(); };
      document.getElementById('signup-form').onsubmit = (e) => {
        e.preventDefault();
        const fullName = document.getElementById('su-name').value.trim();
        const phone = normalizeDzPhone(document.getElementById('su-phone').value);
        const password = document.getElementById('su-pass').value;
        if (fullName.length < 2) { state.authError = 'أدخل الاسم الكامل'; render(); return; }
        if (!isValidDzPhone(phone)) { state.authError = 'رقم الهاتف غير صحيح. أدخل رقماً جزائرياً يبدأ بـ 05 أو 06 أو 07'; render(); return; }
        if (password.length < 8) { state.authError = 'كلمة المرور يجب أن تكون 8 أحرف على الأقل'; render(); return; }
        const users = loadUsers();
        if (users.some((u) => normalizeDzPhone(u.phone) === phone)) { state.authError = 'رقم الهاتف مسجل مسبقاً'; render(); return; }
        const newUser = {
          id: Date.now(),
          full_name: fullName,
          phone,
          email: null,
          password,
          role: state.signupAsWorker ? 'worker' : 'customer',
          worker_id: state.signupAsWorker ? 101 : undefined,
          plan: state.signupAsWorker ? 'free_trial' : undefined,
          wilaya: state.signupAsWorker ? document.getElementById('su-wilaya').value : state.detectedWilaya,
          daira: null,
        };
        users.push(newUser);
        saveJson(K.USERS, users);
        setSession(newUser, true);
        state.user = newUser;
        state.signupAsWorker = false;
        navigate(newUser.role === 'worker' ? 'market' : 'home');
        showToast('تم إنشاء حسابك بنجاح');
      };
    }

    if (state.route === 'login') {
      document.getElementById('auth-back-btn').onclick = () => navigate('account');
      document.getElementById('goto-signup-btn').onclick = () => navigate('signup');
      const openForgot = () => {
        const typed = document.getElementById('li-phone')?.value || state.loginForm.phone || '';
        state.otp = { step: 1, phone: typed, codeSent: '', cooldown: 0, timerId: null, error: null };
        navigate('forgot');
      };
      document.getElementById('goto-forgot-btn').onclick = openForgot;
      const ef = document.getElementById('error-forgot-btn'); if (ef) ef.onclick = openForgot;
      document.getElementById('login-form').onsubmit = (e) => {
        e.preventDefault();
        const rawPhone = document.getElementById('li-phone').value;
        const phone = normalizeDzPhone(rawPhone);
        const password = document.getElementById('li-pass').value;
        const remember = document.getElementById('li-remember').checked;
        state.loginForm = { phone: rawPhone, remember };
        const found = loadUsers().find((u) => normalizeDzPhone(u.phone) === phone && u.password === password);
        if (!found) { state.authError = 'بيانات الدخول غير صحيحة'; render(); return; }
        setSession(found, remember);
        state.user = found;
        navigate(found.role === 'worker' ? 'market' : 'home');
        showToast(remember ? 'تم تسجيل الدخول (سيتم تذكّرك تلقائياً)' : 'تم تسجيل الدخول لهذه الجلسة فقط');
      };
    }

    if (state.route === 'forgot') {
      document.getElementById('forgot-back-btn').onclick = () => { clearInterval(state.otp.timerId); navigate('login'); };
      if (state.otp.step === 1) {
        document.getElementById('otp-step1-form').onsubmit = (e) => {
          e.preventDefault();
          const phone = normalizeDzPhone(document.getElementById('otp-phone').value);
          if (!isValidDzPhone(phone)) { state.otp.error = 'أدخل رقم هاتف جزائري صحيح'; render(); return; }
          if (!loadUsers().some((u) => normalizeDzPhone(u.phone) === phone)) { state.otp.error = 'لا يوجد حساب مسجل بهذا الرقم'; render(); return; }
          state.otp.phone = phone;
          state.otp.codeSent = String(100000 + Math.floor(Math.random() * 900000));
          state.otp.error = null;
          state.otp.step = 2;
          startOtpCooldown();
          render();
        };
      } else if (state.otp.step === 2) {
        document.getElementById('otp-step2-form').onsubmit = (e) => {
          e.preventDefault();
          const entered = document.getElementById('otp-code').value.replace(/[^\d]/g, '').trim();
          if (entered !== state.otp.codeSent) { state.otp.error = 'رمز التأكيد غير صحيح'; render(); return; }
          clearInterval(state.otp.timerId);
          state.otp.error = null;
          state.otp.step = 3;
          render();
        };
        const r = document.getElementById('otp-resend-btn');
        if (r) r.onclick = () => { state.otp.codeSent = String(100000 + Math.floor(Math.random() * 900000)); startOtpCooldown(); render(); };
      } else if (state.otp.step === 3) {
        document.getElementById('otp-step3-form').onsubmit = (e) => {
          e.preventDefault();
          const p1 = document.getElementById('otp-new-pass').value;
          const p2 = document.getElementById('otp-confirm-pass').value;
          if (p1.length < 8) { state.otp.error = 'كلمة المرور الجديدة يجب أن تكون 8 أحرف على الأقل'; render(); return; }
          if (p1 !== p2) { state.otp.error = 'كلمتا المرور غير متطابقتين'; render(); return; }
          const users = loadUsers();
          const u = users.find((x) => normalizeDzPhone(x.phone) === state.otp.phone);
          if (u) { u.password = p1; saveJson(K.USERS, users); setSession(u, true); state.user = u; }
          navigate(u?.role === 'worker' ? 'market' : 'home');
          showToast('تم تحديث كلمة المرور وتسجيل الدخول بنجاح');
        };
      }
    }
  }

  // Desktop Guide Quick Switches
  document.querySelectorAll('.guide-btn[data-jump]').forEach((btn) => {
    btn.onclick = () => {
      const target = btn.getAttribute('data-jump');
      if (target === 'worker-showcase') {
        state.activeWorkerId = 101;
        state.workerTab = 0;
        navigate('worker-profile');
      } else {
        navigate(target);
      }
    };
  });
  const qClient = document.getElementById('quick-client-mode');
  if (qClient) {
    qClient.onclick = () => {
      const u = loadUsers().find((x) => x.role === 'customer') || loadUsers()[0];
      setSession(u, true);
      state.user = u;
      navigate('home');
      showToast('تم الدخول بحساب الزبون (أمين بوعلام)');
    };
  }
  const qWorker = document.getElementById('quick-worker-mode');
  if (qWorker) {
    qWorker.onclick = () => {
      const u = loadUsers().find((x) => x.role === 'worker');
      if (u) {
        setSession(u, true);
        state.user = u;
        navigate('account');
        showToast('تم الدخول بوضع المقاول المحترف (سعيد بوسعادة)');
      }
    };
  }

  render();
})();
