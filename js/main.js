/* =========================================================
   DEEPFROST — Nordkyn · interactions
   ========================================================= */
(function () {
  'use strict';

  var reduceMotion = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
  /* shared hooks so the hero weather cycle can gate other modules */
  var rainCtl = {};
  var frostCtl = {};

  /* ---------------------------------------------------------
     ROOM DATA
  --------------------------------------------------------- */
  var rooms = [
    {
      key: 'lounge',
      title: 'The lounge',
      area: '46 m²',
      lead: 'Eleven metres of glass facing north up the fjord.',
      desc: 'A wood stove, two deep sofas, a sheepskin chair and nothing on the walls, because the weather is the picture.',
      img: 'https://images.unsplash.com/photo-1618221195710-dd6b41faaea6?q=80&w=2400&auto=format&fit=crop'
    },
    {
      key: 'kitchen',
      title: 'The kitchen',
      area: '28 m²',
      lead: 'Blackened oak, brass light, one long stone island.',
      desc: 'Built to cook slowly while the mountains change colour through the panoramic window. Everything within one turn.',
      img: 'https://images.unsplash.com/photo-1771270731051-9cfbb7222946?q=80&w=2400&auto=format&fit=crop'
    },
    {
      key: 'bedroom',
      title: 'The bedroom',
      area: '32 m²',
      lead: 'A low bed, warm linen, and the fjord before you wake.',
      desc: 'Floor-to-ceiling glass on two sides, blackout drapes for the white nights, underfloor warmth against the cold.',
      img: 'https://images.unsplash.com/photo-1768578927102-81af7c7fcd40?q=80&w=2400&auto=format&fit=crop'
    },
    {
      key: 'bathroom',
      title: 'The bathroom',
      area: '18 m²',
      lead: 'Stone, timber, and a deep tub under the mountains.',
      desc: 'A freestanding bath set to the window, a rainfall shower, and a sauna bench warmed for the walk back from the snow.',
      img: 'https://images.unsplash.com/photo-1753605788101-04d1e653e74a?q=80&w=2400&auto=format&fit=crop'
    },
    {
      key: 'terrace',
      title: 'The terrace',
      area: '40 m²',
      lead: 'A deck that reaches straight out over the fjord.',
      desc: 'Cantilevered timber, a fire bowl and two chairs at the rail — the best seat in the house when snow still sits on the far peaks.',
      img: 'https://images.unsplash.com/photo-1752759114410-a020e4b280c9?q=80&w=2400&auto=format&fit=crop'
    }
  ];

  /* small helpers */
  function $(sel, ctx) { return (ctx || document).querySelector(sel); }
  function $all(sel, ctx) { return Array.prototype.slice.call((ctx || document).querySelectorAll(sel)); }

  /* ---------------------------------------------------------
     PRELOADER
  --------------------------------------------------------- */
  (function preloader() {
    var el = $('#preloader');
    var fill = $('#preloaderFill');
    var pct = $('#preloaderPct');
    var p = 0;
    // preload the hero + first room image for a smoother reveal
    var warm = [rooms[0].img, rooms[1].img];
    warm.forEach(function (src) { var i = new Image(); i.src = src; });

    var tick = setInterval(function () {
      p += Math.random() * 16 + 6;
      if (p >= 100) { p = 100; clearInterval(tick); done(); }
      fill.style.width = p + '%';
      pct.textContent = Math.floor(p);
    }, 140);

    function done() {
      setTimeout(function () {
        el.classList.add('is-done');
        document.body.style.overflow = '';
        startHeroIntro();
      }, 350);
    }
    document.body.style.overflow = 'hidden';
  })();

  /* ---------------------------------------------------------
     HERO INTRO (GSAP if present)
  --------------------------------------------------------- */
  function forceHeroVisible() {
    $all('.hero__eyebrow,.hero__title,.hero__lead,.hero__enter,.hero__scroll').forEach(function (n) {
      n.style.opacity = 1; n.style.transform = 'none';
    });
  }

  function startHeroIntro() {
    if (reduceMotion || typeof gsap === 'undefined' || document.hidden) { forceHeroVisible(); return; }
    var tl = gsap.timeline({ defaults: { ease: 'power3.out' } });
    tl.from('.hero__eyebrow', { y: 24, opacity: 0, duration: 0.8 })
      .from('.hero__title', { y: 40, opacity: 0, duration: 1 }, '-=0.6')
      .from('.hero__lead', { y: 24, opacity: 0, duration: 0.8 }, '-=0.7')
      .from('.hero__enter', { y: 20, opacity: 0, duration: 0.7 }, '-=0.6')
      .from('.hero__scroll', { opacity: 0, duration: 0.8 }, '-=0.4');
    // failsafe: never leave hero copy hidden if the timeline is throttled/interrupted
    setTimeout(function () {
      var t = $('.hero__title');
      if (t && parseFloat(getComputedStyle(t).opacity) < 0.95) forceHeroVisible();
    }, 6500);
  }

  /* ---------------------------------------------------------
     CURSOR DOT
  --------------------------------------------------------- */
  (function cursor() {
    var dot = $('#cursorDot');
    if (!dot || window.matchMedia('(hover: none)').matches) { if (dot) dot.style.display = 'none'; return; }
    var x = window.innerWidth / 2, y = window.innerHeight / 2, cx = x, cy = y;
    window.addEventListener('mousemove', function (e) { x = e.clientX; y = e.clientY; });
    (function loop() {
      cx += (x - cx) * 0.18; cy += (y - cy) * 0.18;
      dot.style.transform = 'translate(' + cx + 'px,' + cy + 'px) translate(-50%,-50%)';
      requestAnimationFrame(loop);
    })();
    var hot = 'a,button,.house__dot,input,select,textarea,.contact__email';
    document.addEventListener('mouseover', function (e) { if (e.target.closest(hot)) dot.classList.add('is-hot'); });
    document.addEventListener('mouseout', function (e) { if (e.target.closest(hot)) dot.classList.remove('is-hot'); });
  })();

  /* ---------------------------------------------------------
     HERO MOUSE PARALLAX
  --------------------------------------------------------- */
  (function parallax() {
    if (reduceMotion) return;
    var media = $('#heroMedia');
    if (!media) return;
    window.addEventListener('mousemove', function (e) {
      var dx = (e.clientX / window.innerWidth - 0.5);
      var dy = (e.clientY / window.innerHeight - 0.5);
      media.style.transform = 'translate(' + (dx * -18) + 'px,' + (dy * -18) + 'px)';
    });
  })();

  /* ---------------------------------------------------------
     HERO WEATHER CYCLE — winter snow <-> northern lights.
     Crossfades are pure CSS opacity (see .hero.is-night).
  --------------------------------------------------------- */
  (function heroWeatherCycle() {
    var hero = $('#hero');
    var fx = $('#heroWeatherFx');
    var auroraInner = $('#heroAuroraInner');
    var starsEl = $('#heroAuroraStars');
    var conditionsEl = $('#heroConditions');
    var snowBtn = $('#snowToggle');
    var auroraBtn = $('#auroraToggle');
    if (!hero || !fx || !auroraInner || reduceMotion) return;
    var ctx = fx.getContext && fx.getContext('2d');
    if (!ctx) return;

    var HOLD = 9000, XFADE = 2600;
    var phase = 'winter', userSnowOn = true, userAuroraOn = true, onScreen = true;
    var parts = [], w, h, dpr, raf = null, last = 0, stopTimer = null;

    function make(rand) {
      return {
        x: Math.random() * w,
        y: rand ? Math.random() * h : -20 * dpr,
        r: (1 + Math.random() * 2.2) * dpr,
        vy: (0.6 + Math.random()) * dpr,
        vx: (Math.random() - 0.5) * 0.7 * dpr,
        a: 0.35 + Math.random() * 0.5
      };
    }
    function resize() {
      dpr = Math.min(window.devicePixelRatio || 1, 1.5);
      w = fx.width = Math.floor(hero.clientWidth * dpr);
      h = fx.height = Math.floor(hero.clientHeight * dpr);
      var count = Math.max(60, Math.min(150, Math.round((hero.clientWidth * hero.clientHeight) / 16000)));
      parts = [];
      for (var i = 0; i < count; i++) parts.push(make(true));
    }
    function loop(now) {
      var k = Math.min(3, (now - last) / 16.67); /* same speed at any refresh rate */
      last = now;
      ctx.clearRect(0, 0, w, h);
      for (var i = 0; i < parts.length; i++) {
        var p = parts[i];
        ctx.fillStyle = 'rgba(244,247,250,' + p.a + ')';
        ctx.beginPath(); ctx.arc(p.x, p.y, p.r, 0, Math.PI * 2); ctx.fill();
        p.x += p.vx * k; p.y += p.vy * k;
        if (p.y > h + 20 * dpr) parts[i] = make(false);
      }
      raf = requestAnimationFrame(loop);
    }
    function start() {
      clearTimeout(stopTimer);
      if (raf || !onScreen) return;
      last = performance.now();
      raf = requestAnimationFrame(loop);
    }
    function stop() {
      clearTimeout(stopTimer);
      if (raf) cancelAnimationFrame(raf);
      raf = null;
      ctx.clearRect(0, 0, w, h);
    }

    function buildStars() {
      var sw = hero.clientWidth, sh = hero.clientHeight;
      var count = Math.max(40, Math.min(90, Math.round((sw * sh) / 18000)));
      var shadows = [];
      for (var i = 0; i < count; i++) {
        shadows.push(Math.round(Math.random() * sw) + 'px ' + Math.round(Math.random() * sh * 0.62) + 'px 0 ' +
          (Math.random() < 0.85 ? 0 : 1) + 'px rgba(255,255,255,' + (0.35 + Math.random() * 0.55).toFixed(2) + ')');
      }
      starsEl.style.boxShadow = shadows.join(',');
    }

    var CONDITIONS = {
      winter: '−6°C · wind 14 m/s · snow over the fjord',
      aurora: '−9°C · clear skies · aurora overhead'
    };
    function setConditions(key) {
      if (!conditionsEl) return;
      conditionsEl.classList.add('is-swapping');
      setTimeout(function () {
        conditionsEl.textContent = CONDITIONS[key];
        conditionsEl.classList.remove('is-swapping');
      }, 350);
    }
    function applyBtn(btn, on) {
      if (!btn) return;
      btn.classList.toggle('is-active', on);
      btn.setAttribute('aria-pressed', on ? 'true' : 'false');
    }

    function setPhase(next) {
      var winter = next === 'winter';
      phase = next;
      if (!winter) buildStars();
      hero.classList.toggle('is-night', !winter);
      auroraInner.classList.toggle('is-off', winter || !userAuroraOn);
      if (snowBtn) snowBtn.disabled = !winter;
      if (auroraBtn) auroraBtn.disabled = winter;
      if (rainCtl.setPhaseAllowed) rainCtl.setPhaseAllowed(winter);
      if (frostCtl.setPhaseAllowed) frostCtl.setPhaseAllowed(winter);
      if (winter && userSnowOn) start();
      else if (!winter) stopTimer = setTimeout(stop, XFADE); /* let it fade out first */
      setConditions(next);
    }

    if (snowBtn) snowBtn.addEventListener('click', function () {
      userSnowOn = !userSnowOn;
      applyBtn(snowBtn, userSnowOn);
      if (userSnowOn) start(); else stop();
    });
    if (auroraBtn) auroraBtn.addEventListener('click', function () {
      userAuroraOn = !userAuroraOn;
      applyBtn(auroraBtn, userAuroraOn);
      auroraInner.classList.toggle('is-off', !userAuroraOn);
    });

    /* shooting star: click the night sky */
    hero.addEventListener('click', function (e) {
      if (phase !== 'aurora' || e.target.closest('[data-nav]')) return;
      var r = hero.getBoundingClientRect();
      ['hero__shooting-star', 'hero__wish'].forEach(function (cls) {
        var node = document.createElement('div');
        node.className = cls;
        node.style.left = (e.clientX - r.left) + 'px';
        node.style.top = (e.clientY - r.top) + 'px';
        if (cls === 'hero__wish') node.textContent = 'Make a wish';
        hero.appendChild(node);
        setTimeout(function () { node.remove(); }, 1700);
      });
    });

    window.addEventListener('resize', function () {
      resize();
      if (phase === 'aurora') buildStars();
    });

    /* nothing animates while the hero is scrolled away */
    if ('IntersectionObserver' in window) {
      new IntersectionObserver(function (entries) {
        onScreen = entries[0].isIntersecting;
        hero.classList.toggle('is-paused', !onScreen);
        if (!onScreen) stop();
        else if (phase === 'winter' && userSnowOn) start();
      }).observe(hero);
    }

    resize();
    applyBtn(snowBtn, userSnowOn);
    applyBtn(auroraBtn, userAuroraOn);
    setPhase('winter');
    (function schedule() {
      setTimeout(function () {
        if (!document.hidden && onScreen) setPhase(phase === 'winter' ? 'aurora' : 'winter');
        schedule();
      }, HOLD);
    })();
  })();

  /* ---------------------------------------------------------
     FROST ON THE GLASS — wipe it clear with the cursor/finger,
     it slowly fogs back up. Winter only. (DEEPFROST, literally.)
  --------------------------------------------------------- */
  (function heroFrost() {
    var hero = $('#hero');
    var canvas = $('#heroFrost');
    var hint = $('#heroHint');
    if (!hero || !canvas || !canvas.getContext || reduceMotion) return;
    var ctx = canvas.getContext('2d');
    var w, h, dpr, drawing = false, lastX, lastY;

    function paintFrost() {
      ctx.globalCompositeOperation = 'source-over';
      ctx.fillStyle = 'rgba(226,238,248,0.34)';
      ctx.fillRect(0, 0, w, h);
      for (var i = 0; i < 160; i++) {
        var x = Math.random() * w, y = Math.random() * h, s = (6 + Math.random() * 18) * dpr;
        ctx.fillStyle = 'rgba(255,255,255,' + (0.03 + Math.random() * 0.05) + ')';
        ctx.beginPath(); ctx.arc(x, y, s, 0, Math.PI * 2); ctx.fill();
      }
    }
    function resize() {
      dpr = Math.min(window.devicePixelRatio || 1, 2);
      w = canvas.width = Math.floor(hero.clientWidth * dpr);
      h = canvas.height = Math.floor(hero.clientHeight * dpr);
      canvas.style.width = hero.clientWidth + 'px';
      canvas.style.height = hero.clientHeight + 'px';
      paintFrost();
    }
    function wipe(x, y, px, py) {
      ctx.globalCompositeOperation = 'destination-out';
      ctx.lineCap = 'round'; ctx.lineJoin = 'round';
      ctx.lineWidth = 46 * dpr;
      ctx.beginPath();
      ctx.moveTo(px == null ? x : px, py == null ? y : py);
      ctx.lineTo(x, y);
      ctx.stroke();
    }
    function point(e) {
      var r = canvas.getBoundingClientRect();
      var t = e.touches && e.touches[0];
      return {
        x: ((t ? t.clientX : e.clientX) - r.left) * dpr,
        y: ((t ? t.clientY : e.clientY) - r.top) * dpr
      };
    }
    function hideHint() { if (hint) hint.classList.remove('is-visible'); }
    function onDown(e) {
      drawing = true;
      if (e.cancelable) e.preventDefault();
      var p = point(e);
      lastX = p.x; lastY = p.y;
      wipe(p.x, p.y);
      hideHint();
    }
    function onMove(e) {
      if (!drawing) return;
      var p = point(e);
      wipe(p.x, p.y, lastX, lastY);
      lastX = p.x; lastY = p.y;
      if (e.cancelable) e.preventDefault();
    }
    function onUp() { drawing = false; }

    canvas.addEventListener('mousedown', onDown);
    canvas.addEventListener('mousemove', onMove);
    window.addEventListener('mouseup', onUp);
    canvas.addEventListener('touchstart', onDown, { passive: true });
    canvas.addEventListener('touchmove', onMove, { passive: false });
    canvas.addEventListener('touchend', onUp);

    window.addEventListener('resize', resize);
    resize();

    /* fog the glass back up gradually so there's always more to wipe */
    setInterval(function () {
      if (canvas.classList.contains('is-hidden') || hero.classList.contains('is-paused')) return;
      ctx.globalCompositeOperation = 'source-over';
      ctx.fillStyle = 'rgba(226,238,248,0.012)';
      ctx.fillRect(0, 0, w, h);
    }, 300);

    frostCtl.setPhaseAllowed = function (allowed) {
      canvas.classList.toggle('is-hidden', !allowed);
      if (allowed) paintFrost();
    };

    /* one-time hint for first-time visitors, then never again */
    try {
      if (!localStorage.getItem('deepfrost_frost_hint_seen')) {
        localStorage.setItem('deepfrost_frost_hint_seen', '1');
        setTimeout(function () { if (hint) hint.classList.add('is-visible'); }, 1800);
        setTimeout(hideHint, 7000);
      }
    } catch (err) { /* localStorage unavailable (private mode) — skip the hint */ }
  })();

  /* ---------------------------------------------------------
     LIVE LOCAL CLOCK — Nordkyn, Norway (Europe/Oslo)
  --------------------------------------------------------- */
  (function liveClock() {
    var el = $('#brandClock');
    if (!el) return;
    function tick() {
      try {
        el.textContent = new Intl.DateTimeFormat('en-GB', {
          timeZone: 'Europe/Oslo', hour: '2-digit', minute: '2-digit'
        }).format(new Date());
      } catch (err) { el.textContent = ''; }
    }
    tick();
    setInterval(tick, 15000);
  })();

  /* ---------------------------------------------------------
     TOPBAR scroll state
  --------------------------------------------------------- */
  (function topbar() {
    var bar = $('#topbar');
    function onScroll() { bar.classList.toggle('is-scrolled', window.scrollY > 40); }
    window.addEventListener('scroll', onScroll, { passive: true });
    onScroll();
  })();

  /* ---------------------------------------------------------
     NAVIGATION (smooth scroll to sections)
  --------------------------------------------------------- */
  (function nav() {
    var map = { hero: '#hero', house: '#house', model: '#model', journal: '#journal', photos: '#photos', explore: '#explore', contact: '#contact' };
    function go(key) {
      var target = $(map[key]);
      if (!target) return;
      target.scrollIntoView({ behavior: reduceMotion ? 'auto' : 'smooth', block: 'start' });
      closeMobile();
    }
    $all('[data-nav]').forEach(function (btn) {
      btn.addEventListener('click', function (e) {
        e.preventDefault();
        go(btn.getAttribute('data-nav'));
      });
    });

    /* mobile menu toggle */
    var burger = $('#burger');
    var menu = $('#mobileMenu');
    window.closeMobile = function () {
      burger.classList.remove('is-open');
      menu.classList.remove('is-open');
      burger.setAttribute('aria-expanded', 'false');
    };
    function closeMobile() { window.closeMobile(); }
    burger.addEventListener('click', function () {
      var open = menu.classList.toggle('is-open');
      burger.classList.toggle('is-open', open);
      burger.setAttribute('aria-expanded', open ? 'true' : 'false');
    });
  })();

  /* ---------------------------------------------------------
     ROOM GALLERY
  --------------------------------------------------------- */
  (function gallery() {
    var current = 0;
    var busy = false;
    var layers = [$('#layerA'), $('#layerB')];
    var activeLayer = 0;

    var elTitle = $('#roomTitle');
    var elArea = $('#roomArea');
    var elLead = $('#roomLead');
    var elDesc = $('#roomDesc');
    var elIndex = $('#roomIndex');
    var elTotal = $('#roomTotal');
    var elActions = $('#roomActions');
    var dotsWrap = $('#roomDots');
    var card = $('#roomcard');

    elTotal.textContent = String(rooms.length).padStart(2, '0');

    /* build dots */
    rooms.forEach(function (r, i) {
      var d = document.createElement('button');
      d.className = 'house__dot' + (i === 0 ? ' is-active' : '');
      d.setAttribute('aria-label', r.title);
      d.addEventListener('click', function () { show(i); });
      dotsWrap.appendChild(d);
    });
    var dots = $all('.house__dot', dotsWrap);

    /* init first layer */
    layers[0].style.backgroundImage = 'url("' + rooms[0].img + '")';
    layers[0].classList.add('is-active');

    function render(i) {
      var r = rooms[i];
      elTitle.textContent = r.title;
      elArea.textContent = r.area;
      elLead.textContent = r.lead;
      elDesc.textContent = r.desc;
      elIndex.textContent = String(i + 1).padStart(2, '0');

      /* contextual action buttons -> next & a jump */
      elActions.innerHTML = '';
      var nextIdx = (i + 1) % rooms.length;
      var otherIdx = (i + 2) % rooms.length;
      addBtn('Go to ' + rooms[nextIdx].key, nextIdx);
      addBtn('Walk to ' + rooms[otherIdx].key, otherIdx);

      dots.forEach(function (d, di) { d.classList.toggle('is-active', di === i); });
    }

    function addBtn(label, idx) {
      var b = document.createElement('button');
      b.className = 'roomcard__btn';
      b.textContent = label;
      b.addEventListener('click', function () { show(idx); });
      elActions.appendChild(b);
    }

    function show(i) {
      if (busy || i === current) return;
      busy = true;
      var r = rooms[i];
      var incoming = layers[1 - activeLayer];
      var outgoing = layers[activeLayer];

      incoming.style.backgroundImage = 'url("' + r.img + '")';
      /* force reflow then activate */
      void incoming.offsetWidth;
      incoming.classList.add('is-active');
      outgoing.classList.remove('is-active');
      activeLayer = 1 - activeLayer;

      /* text swap */
      card.classList.add('is-out-anim');
      var inner = card.querySelectorAll('.swap');
      inner.forEach(function (n) { n.classList.add('is-out'); });
      setTimeout(function () {
        render(i);
        inner.forEach(function (n) { n.classList.remove('is-out'); });
      }, 320);

      current = i;
      setTimeout(function () { busy = false; }, 900);
    }

    /* wrap swap-able text in markers so they animate together */
    [elTitle.parentElement, elLead, elDesc, elActions].forEach(function (n) { n.classList.add('swap'); });

    render(0);

    /* every room gets the same card height: measure the tallest one */
    function equaliseCard() {
      var ghost = card.cloneNode(true);
      ghost.removeAttribute('id');
      ghost.style.cssText = 'visibility:hidden;height:auto;transform:none;opacity:0;pointer-events:none';
      var title = ghost.querySelector('#roomTitle'), area = ghost.querySelector('#roomArea');
      var lead = ghost.querySelector('#roomLead'), desc = ghost.querySelector('#roomDesc');
      $all('[id]', ghost).forEach(function (n) { n.removeAttribute('id'); });
      card.parentNode.appendChild(ghost);
      var tallest = 0;
      rooms.forEach(function (r) {
        title.textContent = r.title; area.textContent = r.area;
        lead.textContent = r.lead; desc.textContent = r.desc;
        tallest = Math.max(tallest, ghost.offsetHeight);
      });
      ghost.remove();
      card.style.height = tallest + 'px';
    }
    equaliseCard();
    window.addEventListener('resize', equaliseCard);
    window.addEventListener('load', equaliseCard);
    if (document.fonts) document.fonts.ready.then(equaliseCard);

    /* arrows */
    $('#prevRoom').addEventListener('click', function () { show((current - 1 + rooms.length) % rooms.length); });
    $('#nextRoom').addEventListener('click', function () { show((current + 1) % rooms.length); });

    /* keyboard when house in view */
    document.addEventListener('keydown', function (e) {
      var house = $('#house').getBoundingClientRect();
      var inView = house.top < window.innerHeight * 0.5 && house.bottom > window.innerHeight * 0.5;
      if (!inView) return;
      if (e.key === 'ArrowRight') show((current + 1) % rooms.length);
      if (e.key === 'ArrowLeft') show((current - 1 + rooms.length) % rooms.length);
    });

    /* touch swipe */
    var sx = 0;
    var stage = $('.house__stage');
    stage.addEventListener('touchstart', function (e) { sx = e.touches[0].clientX; }, { passive: true });
    stage.addEventListener('touchend', function (e) {
      var dx = e.changedTouches[0].clientX - sx;
      if (Math.abs(dx) < 50) return;
      if (dx < 0) show((current + 1) % rooms.length);
      else show((current - 1 + rooms.length) % rooms.length);
    }, { passive: true });
  })();

  /* ---------------------------------------------------------
     FORMS
  --------------------------------------------------------- */
  function setErr(form, name, msg) {
    var field = form.querySelector('[name="' + name + '"]').closest('.field');
    var err = form.querySelector('[data-err="' + name + '"]');
    if (msg) { field.classList.add('is-invalid'); if (err) err.textContent = msg; }
    else { field.classList.remove('is-invalid'); if (err) err.textContent = ''; }
    return !msg;
  }
  function isEmail(v) { return /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(v); }

  /* BOOKING FORM */
  (function booking() {
    var form = $('#bookForm');
    if (!form) return; /* booking section removed — enquire via contact */
    var success = $('#bookSuccess');
    var successMsg = $('#successMsg');

    /* min date = today */
    var today = new Date().toISOString().split('T')[0];
    $('#checkin').min = today;
    $('#checkout').min = today;

    form.addEventListener('submit', function (e) {
      e.preventDefault();
      var ok = true;
      var ci = $('#checkin').value, co = $('#checkout').value;
      ok = setErr(form, 'checkin', ci ? '' : 'Choose an arrival date') && ok;
      ok = setErr(form, 'checkout', co ? '' : 'Choose a departure date') && ok;
      if (ci && co && co <= ci) { ok = setErr(form, 'checkout', 'Must be after check-in') && ok; }
      ok = setErr(form, 'guests', $('#guests').value ? '' : 'How many guests?') && ok;
      ok = setErr(form, 'fullname', $('#fullname').value.trim() ? '' : 'Your name, please') && ok;
      var em = $('#email').value.trim();
      ok = setErr(form, 'email', !em ? 'We need an email' : (isEmail(em) ? '' : 'Check this email')) && ok;

      if (!ok) { shake(form); return; }

      // TODO: POST booking payload to backend here
      successMsg.textContent = 'We’ve noted ' + $('#fullname').value.trim() + '’s request for ' +
        $('#guests').value.toLowerCase() + ', ' + fmt(ci) + ' → ' + fmt(co) +
        '. A host from Nordkyn will confirm by email within 24 hours.';
      success.classList.add('is-shown');
      success.setAttribute('aria-hidden', 'false');
    });

    $('#bookAgain').addEventListener('click', function () {
      success.classList.remove('is-shown');
      success.setAttribute('aria-hidden', 'true');
      form.reset();
      $all('.field', form).forEach(function (f) { f.classList.remove('is-invalid'); });
      $all('[data-err]', form).forEach(function (e) { e.textContent = ''; });
    });

    function fmt(d) {
      try {
        return new Date(d).toLocaleDateString('en-GB', { day: 'numeric', month: 'short' });
      } catch (e) { return d; }
    }
  })();

  /* CONTACT FORM */
  (function contact() {
    var form = $('#contactForm');
    var btn = $('#contactSubmit');
    var original = btn.innerHTML;
    var hint = $('#contactHint');
    var sending = false;
    var inbox = (window.DEEPFROST_FORM_EMAIL || 'sergijbutikov46@gmail.com').trim();
    var idleHint = 'Your request goes straight to Deepfrost. We reply by email.';
    hint.textContent = idleHint;

    function flash(label, colour) {
      btn.innerHTML = label;
      btn.style.background = colour;
      setTimeout(function () { btn.innerHTML = original; btn.style.background = ''; btn.disabled = false; }, 3000);
    }

    function openMailApp(name, email, message) {
      var body = 'Name: ' + name + '\nEmail: ' + email + '\n\n' + message + '\n\n— sent from the Deepfrost site';
      window.location.href = 'mailto:' + inbox
        + '?subject=' + encodeURIComponent('Deepfrost — stay request from ' + name)
        + '&body=' + encodeURIComponent(body);
    }

    function formKey() { return (window.DEEPFROST_FORM_KEY || '').trim(); }

    /* delivery through Web3Forms (access key from js/config.js) */
    function send(name, email, message) {
      if (!formKey()) { openMailApp(name, email, message); form.reset(); flash('OPENING MAIL ✓', '#9fe0c0'); return; }

      var data = new FormData();
      data.append('access_key', formKey());
      data.append('subject', 'Deepfrost — stay request from ' + name);
      data.append('name', name);
      data.append('email', email); /* also used as reply-to */
      data.append('message', message);

      var abort = new AbortController();
      var timer = setTimeout(function () { abort.abort(); }, 20000);
      sending = true;
      btn.disabled = true;
      btn.innerHTML = 'SENDING…';
      hint.textContent = idleHint;

      fetch('https://api.web3forms.com/submit', { method: 'POST', body: data, signal: abort.signal })
        .then(function (res) { return res.json(); })
        .then(function (json) {
          if (!json.success) throw new Error(json.message || 'rejected');
          form.reset();
          hint.textContent = 'Thank you — your request has been sent.';
          flash('SENT ✓', '#9fe0c0');
        })
        .catch(function (err) {
          console.warn('Form not sent automatically, opening mail app instead:', err.message);
          /* the automatic service didn't take it — fall back to opening the visitor's mail app,
             so the request is never just lost */
          openMailApp(name, email, message);
          form.reset();
          hint.textContent = 'Opened your mail app with the request — please hit send there.';
          flash('OPENING MAIL ✓', '#9fe0c0');
        })
        .then(function () { clearTimeout(timer); sending = false; });
    }

    form.addEventListener('submit', function (e) {
      e.preventDefault();
      if (sending || $('#cbot').checked) return;
      var ok = true;
      ok = setErr(form, 'cname', $('#cname').value.trim() ? '' : 'Your name') && ok;
      var em = $('#cemail').value.trim();
      ok = setErr(form, 'cemail', !em ? 'Email needed' : (isEmail(em) ? '' : 'Check this email')) && ok;
      ok = setErr(form, 'cmsg', $('#cmsg').value.trim() ? '' : 'Say a little more') && ok;
      if (!ok) { shake(form); return; }

      send($('#cname').value.trim(), em, $('#cmsg').value.trim());
    });
  })();

  function shake(el) {
    if (reduceMotion || typeof gsap === 'undefined') return;
    gsap.fromTo(el, { x: -8 }, { x: 0, duration: 0.5, ease: 'elastic.out(1,0.35)' });
  }

  /* ---------------------------------------------------------
     SCROLL REVEALS (GSAP ScrollTrigger)
  --------------------------------------------------------- */
  (function reveals() {
    $('#year').textContent = new Date().getFullYear();
    if (reduceMotion || typeof gsap === 'undefined' || typeof ScrollTrigger === 'undefined') return;
    gsap.registerPlugin(ScrollTrigger);

    var groups = [
      '.contact__left > *', '.contact__form'
    ];
    groups.forEach(function (sel) {
      $all(sel).forEach(function (node, i) {
        gsap.from(node, {
          y: 34, opacity: 0, duration: 0.9, ease: 'power3.out', delay: i * 0.05,
          scrollTrigger: { trigger: node, start: 'top 85%' }
        });
      });
    });

    /* house section subtle intro */
    gsap.from('.roomcard', {
      y: 40, opacity: 0, duration: 1, ease: 'power3.out',
      scrollTrigger: { trigger: '#house', start: 'top 60%' }
    });
  })();

  /* ---------------------------------------------------------
     RAIN
  --------------------------------------------------------- */
  (function rain() {
    if (reduceMotion) return;
    var canvas = $('#rain');
    if (!canvas || !canvas.getContext) return;
    var ctx = canvas.getContext('2d');
    var btn = $('#rainToggle');
    var drops = [], w, h, dpr, running = false, raf = null, last = 0;

    function make(rand) {
      return {
        x: Math.random() * w,
        y: rand ? Math.random() * h : -20 * dpr,
        len: (8 + Math.random() * 18) * dpr,
        vy: (5 + Math.random() * 6) * dpr,
        vx: (0.6 + Math.random() * 0.9) * dpr,
        a: 0.08 + Math.random() * 0.18
      };
    }
    function resize() {
      dpr = Math.min(window.devicePixelRatio || 1, 2);
      w = canvas.width = Math.floor(window.innerWidth * dpr);
      h = canvas.height = Math.floor(window.innerHeight * dpr);
      canvas.style.width = window.innerWidth + 'px';
      canvas.style.height = window.innerHeight + 'px';
      var count = Math.max(60, Math.min(170, Math.round((window.innerWidth * window.innerHeight) / 14000)));
      drops = [];
      for (var i = 0; i < count; i++) drops.push(make(true));
    }
    function loop(now) {
      if (!running) return;
      var k = Math.min(3, (now - last) / 16.67);
      last = now;
      ctx.clearRect(0, 0, w, h);
      ctx.lineCap = 'round';
      for (var i = 0; i < drops.length; i++) {
        var d = drops[i];
        ctx.strokeStyle = 'rgba(184, 212, 240,' + d.a + ')';
        ctx.lineWidth = dpr;
        ctx.beginPath();
        ctx.moveTo(d.x, d.y);
        ctx.lineTo(d.x - d.vx * 1.4, d.y + d.len);
        ctx.stroke();
        d.x += d.vx * k; d.y += d.vy * k;
        if (d.y > h + 20 * dpr) drops[i] = make(false);
      }
      raf = requestAnimationFrame(loop);
    }
    resize();
    window.addEventListener('resize', resize);

    /* off by default: winter only has snow until the rain button is used */
    function setRunning(on) {
      running = on;
      if (btn) {
        btn.classList.toggle('is-active', running);
        btn.setAttribute('aria-pressed', running ? 'true' : 'false');
      }
      cancelAnimationFrame(raf);
      if (running) { last = performance.now(); raf = requestAnimationFrame(loop); }
      else if (w && h) ctx.clearRect(0, 0, w, h);
    }

    if (btn) btn.addEventListener('click', function () {
      if (btn.disabled) return;
      setRunning(!running);
    });

    /* gated by the hero weather phase: rain only makes sense in winter */
    rainCtl.setPhaseAllowed = function (allowed) {
      if (btn) btn.disabled = !allowed;
      if (!allowed) setRunning(false);
    };
  })();

  /* ---------------------------------------------------------
     SNOWFALL ON "ENTER THE HOUSE" HOVER
  --------------------------------------------------------- */
  (function heroEnterSnow() {
    if (reduceMotion) return;
    var btn = $('#heroEnter');
    var canvas = $('#heroEnterSnow');
    if (!btn || !canvas || !canvas.getContext) return;
    var ctx = canvas.getContext('2d');
    var flakes = [], w, h, dpr, raf = null;

    function make(rand) {
      return {
        x: Math.random() * w,
        y: rand ? Math.random() * h : -6 * dpr,
        r: (1 + Math.random() * 2) * dpr,
        vy: (0.5 + Math.random() * 0.9) * dpr,
        vx: (Math.random() - 0.5) * 0.6 * dpr,
        a: 0.5 + Math.random() * 0.5
      };
    }
    function resize() {
      dpr = Math.min(window.devicePixelRatio || 1, 2);
      w = canvas.width = Math.floor(btn.offsetWidth * dpr);
      h = canvas.height = Math.floor(btn.offsetHeight * dpr);
      var count = Math.max(18, Math.round((btn.offsetWidth * btn.offsetHeight) / 900));
      flakes = [];
      for (var i = 0; i < count; i++) flakes.push(make(true));
    }
    function loop() {
      ctx.clearRect(0, 0, w, h);
      for (var i = 0; i < flakes.length; i++) {
        var f = flakes[i];
        ctx.fillStyle = 'rgba(7,22,38,' + f.a + ')';
        ctx.beginPath();
        ctx.arc(f.x, f.y, f.r, 0, Math.PI * 2);
        ctx.fill();
        f.x += f.vx; f.y += f.vy;
        if (f.y > h + 6 * dpr) flakes[i] = make(false);
      }
      raf = requestAnimationFrame(loop);
    }
    btn.addEventListener('mouseenter', function () {
      resize();
      if (!raf) raf = requestAnimationFrame(loop);
    });
    btn.addEventListener('mouseleave', function () {
      if (raf) { cancelAnimationFrame(raf); raf = null; }
      ctx.clearRect(0, 0, w, h);
    });
    window.addEventListener('resize', function () { if (raf) resize(); });
  })();

  /* ---------------------------------------------------------
     CALM AMBIENT SOUND — plays audio/ambient.mp3
  --------------------------------------------------------- */
  (function ambient() {
    var btn = $('#audioToggle');
    var audio = $('#ambientAudio');
    if (!btn || !audio) return;
    var playing = false;
    audio.volume = 0;

    var fadeTimer = null;
    function fade(to, ms) {
      if (fadeTimer) clearInterval(fadeTimer);
      var from = audio.volume;
      var start = Date.now();
      fadeTimer = setInterval(function () {
        var p = Math.min(1, (Date.now() - start) / ms);
        audio.volume = from + (to - from) * p;
        if (p >= 1) {
          clearInterval(fadeTimer); fadeTimer = null;
          if (to === 0) audio.pause();
        }
      }, 50);
    }

    function markPlaying(on) {
      playing = on;
      btn.classList.toggle('is-playing', on);
      btn.setAttribute('aria-pressed', on ? 'true' : 'false');
    }
    var TARGET_VOLUME = 0.9;
    function start() {
      var p = audio.play();
      if (p && p.then) {
        p.then(function () {
          fade(TARGET_VOLUME, 1800);
          markPlaying(true);
        }).catch(function (err) {
          console.error('Deepfrost: ambient audio could not play —', err && err.name, err && err.message);
          markPlaying(false);
        });
      } else {
        /* older browsers: play() returns undefined, assume it started */
        fade(TARGET_VOLUME, 1800);
        markPlaying(true);
      }
    }
    function stop() {
      fade(0, 900);
      markPlaying(false);
    }
    audio.addEventListener('error', function () {
      var err = audio.error;
      console.error('Deepfrost: ambient audio failed to load —', err && err.code, err && err.message);
      markPlaying(false);
    });
    btn.addEventListener('click', function () { if (playing) stop(); else start(); });
  })();

})();
