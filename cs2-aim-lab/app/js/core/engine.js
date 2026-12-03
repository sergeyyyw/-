/*
 * CS2 AIM LAB — движок: 3D-комната, камера, проекция, захват мыши, игровой цикл, прицел.
 *
 * Камера смотрит из начала координат. Поворот: yaw (вправо +), pitch (вверх +).
 * FOV как в CS2: вертикальный угол фиксирован (tan(vfov/2) = 0.75, что даёт
 * 90° по горизонтали на 4:3 и ~106° на 16:9).
 * Поворот на 1 отсчёт мыши = sensitivity * 0.022° (m_yaw CS2), т.е. ощущение 1:1 с игрой.
 */
(function (AL) {
  'use strict';
  const U = AL.U, S = AL.Settings;

  const ROOM = { L: 16, D: 10, floor: -1.7, ceil: 5, back: -8 };
  const NEAR = 0.05;
  const M_YAW = 0.022;
  const TAN_HALF_V = 0.75;
  const MAX_PITCH = U.rad(89);
  const FONT = 'Bahnschrift, "Segoe UI", Arial, sans-serif';

  const E = {
    ROOM,
    canvas: null, ctx: null, W: 0, H: 0, dpr: 1, f: 1, k: 1,
    cam: { yaw: 0, pitch: 0 },
    trig: { cy: 1, sy: 0, cp: 1, sp: 0 },
    locked: false, mouseDown: false,
    mode: null, opts: null, state: 'idle', prevState: null,
    countdown: 0, lastCount: 0, clock: 0,
    particles: [], rings: [],
    renderBackground: true,
    hudEl: null,
    hooks: { onState() {}, onFinish() {}, onLockError() {} },
    fps: 0,
  };

  /* ---------- геометрия комнаты ---------- */
  const faces = [], gridMinor = [], gridMajor = [], edges = [], accents = [], deco = [];

  function buildRoom() {
    const { L, D, floor, ceil, back } = ROOM;
    faces.push({ c: '#24272c', p: [[-L, floor, D], [L, floor, D], [L, ceil, D], [-L, ceil, D]] });
    faces.push({ c: '#1a1c20', p: [[-L, floor, back], [-L, floor, D], [-L, ceil, D], [-L, ceil, back]] });
    faces.push({ c: '#1a1c20', p: [[L, floor, D], [L, floor, back], [L, ceil, back], [L, ceil, D]] });
    faces.push({ c: '#121316', p: [[-L, floor, back], [L, floor, back], [L, floor, D], [-L, floor, D]] });
    faces.push({ c: '#0c0d0f', p: [[-L, ceil, D], [L, ceil, D], [L, ceil, back], [-L, ceil, back]] });
    faces.push({ c: '#131417', p: [[L, floor, back], [-L, floor, back], [-L, ceil, back], [L, ceil, back]] });

    for (let x = -L; x <= L; x += 1) (x % 4 === 0 ? gridMajor : gridMinor).push([[x, floor, D], [x, ceil, D]]);
    for (let y = Math.ceil(floor); y <= ceil; y += 1) (y === 0 ? gridMajor : gridMinor).push([[-L, y, D], [L, y, D]]);
    for (let x = -L; x <= L; x += 2) gridMinor.push([[x, floor, back], [x, floor, D]]);
    for (let z = back; z <= D; z += 2) gridMinor.push([[-L, floor, z], [L, floor, z]]);
    for (const sx of [-L, L]) {
      for (let z = back; z <= D; z += 2) gridMinor.push([[sx, floor, z], [sx, ceil, z]]);
      for (let y = Math.ceil(floor); y <= ceil; y += 2) gridMinor.push([[sx, y, back], [sx, y, D]]);
    }
    for (let x = -L; x <= L; x += 2) gridMinor.push([[x, floor, back], [x, ceil, back]]);

    for (const y of [floor, ceil]) {
      edges.push([[-L, y, back], [L, y, back]], [[-L, y, D], [L, y, D]], [[-L, y, back], [-L, y, D]], [[L, y, back], [L, y, D]]);
    }
    for (const x of [-L, L]) for (const z of [back, D]) edges.push([[x, floor, z], [x, ceil, z]]);

    const h = 0.14;
    accents.push([[-L, floor, D], [L, floor, D], [L, floor + h, D], [-L, floor + h, D]]);
    accents.push([[-L, floor, back], [-L, floor, D], [-L, floor + h, D], [-L, floor + h, back]]);
    accents.push([[L, floor, D], [L, floor, back], [L, floor + h, back], [L, floor + h, D]]);

    // декоративные мишени для фона меню
    [[-5.5, 1.2, 0.5], [-2.2, 2.6, 0.35], [1.4, 0.4, 0.45], [4.6, 2.0, 0.3], [7.5, 0.8, 0.4], [-8.5, 0.2, 0.3]]
      .forEach(([x, y, r], i) => deco.push({ x, y, r, ph: i * 1.7 }));
  }

  /* ---------- математика камеры ---------- */
  function updateTrig() {
    const t = E.trig;
    t.cy = Math.cos(E.cam.yaw); t.sy = Math.sin(E.cam.yaw);
    t.cp = Math.cos(E.cam.pitch); t.sp = Math.sin(E.cam.pitch);
  }

  function toCam(x, y, z) {
    const t = E.trig;
    const x1 = x * t.cy - z * t.sy;
    const z1 = x * t.sy + z * t.cy;
    return [x1, y * t.cp - z1 * t.sp, y * t.sp + z1 * t.cp];
  }

  const px = (c) => E.W / 2 + E.f * c[0] / c[2];
  const py = (c) => E.H / 2 - E.f * c[1] / c[2];

  function clipPt(p, q) {
    const t = (NEAR - p[2]) / (q[2] - p[2]);
    return [p[0] + (q[0] - p[0]) * t, p[1] + (q[1] - p[1]) * t, NEAR];
  }

  function clipPoly(cp) {
    const out = [];
    for (let i = 0; i < cp.length; i++) {
      const a = cp[i], b = cp[(i + 1) % cp.length];
      const ain = a[2] >= NEAR, bin = b[2] >= NEAR;
      if (ain) out.push(a);
      if (ain !== bin) out.push(clipPt(a, b));
    }
    return out;
  }

  function pathPoly(ctx, pts) {
    const c = clipPoly(pts.map((p) => toCam(p[0], p[1], p[2])));
    if (c.length < 3) return false;
    ctx.moveTo(px(c[0]), py(c[0]));
    for (let i = 1; i < c.length; i++) ctx.lineTo(px(c[i]), py(c[i]));
    ctx.closePath();
    return true;
  }

  function addSeg(ctx, a, b) {
    let A = toCam(a[0], a[1], a[2]), B = toCam(b[0], b[1], b[2]);
    if (A[2] < NEAR && B[2] < NEAR) return;
    if (A[2] < NEAR) A = clipPt(A, B); else if (B[2] < NEAR) B = clipPt(B, A);
    ctx.moveTo(px(A), py(A));
    ctx.lineTo(px(B), py(B));
  }

  /* ---------- публичные помощники для режимов ---------- */
  E.project = function (x, y, z) {
    const c = toCam(x, y, z);
    if (c[2] < NEAR) return null;
    return { x: px(c), y: py(c), z: c[2], s: E.f / c[2] };
  };

  /** Луч из центра прицела пересекает сферу? Возвращает дистанцию или -1. */
  E.rayHitSphere = function (x, y, z, r) {
    updateTrig();
    const c = toCam(x, y, z);
    if (c[2] <= 0) return -1;
    return c[0] * c[0] + c[1] * c[1] <= r * r ? c[2] : -1;
  };

  /** Точка на передней стене по направлению (yaw, pitch) или null. */
  E.wallPoint = function (yaw, pitch) {
    const dz = Math.cos(yaw) * Math.cos(pitch);
    if (dz <= 0.02) return null;
    const t = ROOM.D / dz;
    return [Math.sin(yaw) * Math.cos(pitch) * t, Math.sin(pitch) * t, ROOM.D];
  };

  /** Углы (yaw, pitch), под которыми видна точка (x, y) на передней стене. */
  E.wallAngles = function (x, y) {
    const D = ROOM.D;
    return [Math.atan2(x, D), Math.atan2(y, Math.hypot(x, D))];
  };

  E.drawSphere = function (x, y, z, r, opt) {
    const ctx = E.ctx;
    const p = E.project(x, y, z);
    if (!p) return null;
    const sr = r * p.s;
    if (sr < 0.5 || p.x + sr < 0 || p.x - sr > E.W || p.y + sr < 0 || p.y - sr > E.H) return p.z > 0 ? { x: p.x, y: p.y, r: sr } : null;
    const col = (opt && opt.color) || '#e8333a';
    const light = (opt && opt.light) || '#ffc2c2';
    const dark = (opt && opt.dark) || '#4a080b';
    const g = ctx.createRadialGradient(p.x - sr * 0.35, p.y - sr * 0.4, sr * 0.08, p.x, p.y, sr);
    g.addColorStop(0, light);
    g.addColorStop(0.38, col);
    g.addColorStop(1, dark);
    ctx.save();
    if (opt && opt.alpha !== undefined) ctx.globalAlpha = opt.alpha;
    ctx.shadowColor = 'rgba(0,0,0,0.55)';
    ctx.shadowBlur = sr * 0.5;
    ctx.shadowOffsetY = sr * 0.15;
    ctx.fillStyle = g;
    ctx.beginPath();
    ctx.arc(p.x, p.y, sr, 0, Math.PI * 2);
    ctx.fill();
    ctx.shadowColor = 'transparent';
    ctx.lineWidth = Math.max(1, sr * 0.05);
    ctx.strokeStyle = 'rgba(255,255,255,0.22)';
    ctx.stroke();
    ctx.restore();
    return { x: p.x, y: p.y, r: sr };
  };

  /** Кольцо оставшегося времени жизни вокруг мишени. */
  E.drawLifeArc = function (p, frac) {
    if (!p) return;
    const ctx = E.ctx;
    frac = U.clamp(frac, 0, 1);
    ctx.save();
    ctx.lineWidth = Math.max(2, p.r * 0.12);
    ctx.strokeStyle = frac > 0.35 ? 'rgba(255,255,255,0.75)' : 'rgba(255,90,90,0.95)';
    ctx.beginPath();
    ctx.arc(p.x, p.y, p.r * 1.22, -Math.PI / 2, -Math.PI / 2 + Math.PI * 2 * frac);
    ctx.stroke();
    ctx.restore();
  };

  /** Окружность/диск на передней стене (корректная перспектива). */
  E.pathWallCircle = function (ctx, cx, cy, r) {
    const D = ROOM.D, n = 48;
    let started = false;
    for (let i = 0; i <= n; i++) {
      const a = i / n * Math.PI * 2;
      const c = toCam(cx + Math.cos(a) * r, cy + Math.sin(a) * r, D);
      if (c[2] < NEAR) { started = false; continue; }
      if (!started) { ctx.moveTo(px(c), py(c)); started = true; } else ctx.lineTo(px(c), py(c));
    }
  };

  /** Ломаная по направлениям взгляда [[yaw, pitch], ...] спроецированная на стену. */
  E.pathAngles = function (ctx, list) {
    let started = false;
    for (const a of list) {
      const w = E.wallPoint(a[0], a[1]);
      const c = w && toCam(w[0], w[1], w[2]);
      if (!c || c[2] < NEAR) { started = false; continue; }
      if (!started) { ctx.moveTo(px(c), py(c)); started = true; } else ctx.lineTo(px(c), py(c));
    }
  };

  E.burst = function (x, y, z, r, color) {
    for (let i = 0; i < 16; i++) {
      const a = Math.random() * Math.PI * 2, b = U.rand(-1, 1), sp = U.rand(1.5, 4.5);
      E.particles.push({
        x, y, z, vx: Math.cos(a) * sp, vy: Math.sin(a) * sp * 0.8 + 1.5, vz: -Math.abs(b) * sp * 0.6,
        life: 0.5, max: 0.5, color: color || (i % 3 ? '#ff4248' : '#ffd0d0'),
      });
    }
    E.rings.push({ x, y, z, r, t: 0 });
  };

  /* ---------- прицел ---------- */
  E.drawCrosshair = function (ctx, cx, cy, k) {
    const size = S.get('crosshairSize') * k;
    const th = Math.max(1, Math.round(S.get('crosshairThickness') * k));
    const gap = S.get('crosshairGap') * k;
    const col = S.get('crosshairColor');
    cx = Math.round(cx); cy = Math.round(cy);
    const h = th / 2;
    const rects = [];
    if (size > 0) {
      rects.push([cx - gap - size - h, cy - h, size, th]);
      rects.push([cx + gap + h, cy - h, size, th]);
      rects.push([cx - h, cy - gap - size - h, th, size]);
      rects.push([cx - h, cy + gap + h, th, size]);
    }
    if (S.get('crosshairDot')) rects.push([cx - h, cy - h, th, th]);
    ctx.save();
    if (S.get('crosshairOutline')) {
      const o = Math.max(1, Math.round(k));
      ctx.fillStyle = 'rgba(0,0,0,0.9)';
      rects.forEach((r) => ctx.fillRect(Math.round(r[0]) - o, Math.round(r[1]) - o, Math.round(r[2]) + o * 2, Math.round(r[3]) + o * 2));
    }
    ctx.fillStyle = col;
    rects.forEach((r) => ctx.fillRect(Math.round(r[0]), Math.round(r[1]), Math.round(r[2]), Math.round(r[3])));
    ctx.restore();
  };

  /* ---------- отрисовка мира ---------- */
  let vignette = null;

  function drawWorld(ctx) {
    ctx.fillStyle = '#08090a';
    ctx.fillRect(0, 0, E.W, E.H);

    for (const fc of faces) {
      ctx.beginPath();
      if (pathPoly(ctx, fc.p)) { ctx.fillStyle = fc.c; ctx.fill(); }
    }
    ctx.lineWidth = Math.max(1, E.dpr);
    ctx.beginPath(); gridMinor.forEach((s) => addSeg(ctx, s[0], s[1]));
    ctx.strokeStyle = 'rgba(255,255,255,0.055)'; ctx.stroke();
    ctx.beginPath(); gridMajor.forEach((s) => addSeg(ctx, s[0], s[1]));
    ctx.strokeStyle = 'rgba(255,255,255,0.11)'; ctx.stroke();
    ctx.beginPath(); edges.forEach((s) => addSeg(ctx, s[0], s[1]));
    ctx.strokeStyle = 'rgba(255,255,255,0.13)'; ctx.stroke();

    ctx.beginPath();
    accents.forEach((p) => pathPoly(ctx, p));
    ctx.fillStyle = 'rgba(227,38,45,0.55)';
    ctx.fill();

    // метка центра на передней стене
    const D = ROOM.D;
    ctx.beginPath();
    addSeg(ctx, [-0.25, 0, D], [0.25, 0, D]);
    addSeg(ctx, [0, -0.25, D], [0, 0.25, D]);
    ctx.strokeStyle = 'rgba(255,255,255,0.14)';
    ctx.stroke();

    if (vignette) { ctx.fillStyle = vignette; ctx.fillRect(0, 0, E.W, E.H); }
  }

  function drawEffects(ctx) {
    for (const p of E.particles) {
      const q = E.project(p.x, p.y, p.z);
      if (!q) continue;
      const s = Math.max(1.5, 0.045 * q.s);
      ctx.globalAlpha = U.clamp(p.life / p.max, 0, 1);
      ctx.fillStyle = p.color;
      ctx.fillRect(q.x - s / 2, q.y - s / 2, s, s);
    }
    ctx.globalAlpha = 1;
    for (const r of E.rings) {
      const q = E.project(r.x, r.y, r.z);
      if (!q) continue;
      const a = 1 - r.t / 0.3;
      ctx.strokeStyle = `rgba(255,255,255,${a * 0.8})`;
      ctx.lineWidth = Math.max(1, 3 * E.k * a);
      ctx.beginPath();
      ctx.arc(q.x, q.y, r.r * q.s * (1 + r.t * 5), 0, Math.PI * 2);
      ctx.stroke();
    }
  }

  function updateEffects(dt) {
    for (const p of E.particles) {
      p.vy -= 9.8 * dt;
      p.x += p.vx * dt; p.y += p.vy * dt; p.z += p.vz * dt;
      p.life -= dt;
    }
    E.particles = E.particles.filter((p) => p.life > 0);
    for (const r of E.rings) r.t += dt;
    E.rings = E.rings.filter((r) => r.t < 0.3);
  }

  function drawDeco(ctx, t) {
    for (const d of deco) {
      E.drawSphere(d.x, d.y + Math.sin(t * 0.7 + d.ph) * 0.15, ROOM.D - d.r, d.r, { alpha: 0.85 });
    }
  }

  function drawCountdown(ctx) {
    const n = Math.ceil(E.countdown);
    const frac = E.countdown - (n - 1);
    ctx.save();
    ctx.globalAlpha = U.clamp(frac * 1.4, 0, 1);
    ctx.font = `700 ${Math.round(E.H * 0.14)}px ${FONT}`;
    ctx.textAlign = 'center';
    ctx.textBaseline = 'middle';
    ctx.shadowColor = 'rgba(227,38,45,0.8)';
    ctx.shadowBlur = 30 * E.k;
    ctx.fillStyle = '#ffffff';
    ctx.fillText(String(n), E.W / 2, E.H * 0.32);
    ctx.restore();
  }

  function drawMessage(ctx) {
    const m = E.message;
    if (!m || E.clock > m.until) return;
    ctx.save();
    ctx.globalAlpha = U.clamp((m.until - E.clock) * 3, 0, 1);
    ctx.font = `600 ${Math.round(26 * E.k)}px ${FONT}`;
    ctx.textAlign = 'center';
    ctx.fillStyle = m.color || '#ffffff';
    ctx.shadowColor = 'rgba(0,0,0,0.9)';
    ctx.shadowBlur = 8 * E.k;
    ctx.fillText(m.text, E.W / 2, E.H * 0.72);
    ctx.restore();
  }

  E.showMessage = function (text, sec, color) {
    E.message = { text, until: E.clock + (sec || 1.5), color };
  };

  /* ---------- HUD (DOM) ---------- */
  function updateHud(items) {
    const el = E.hudEl;
    if (!el) return;
    if (el.children.length !== items.length) {
      el.innerHTML = items.map((it) => `<div class="hud-item ${it.cls || ''}"><span class="hl">${U.esc(it.label)}</span><span class="hv"></span></div>`).join('');
    }
    items.forEach((it, i) => {
      const node = el.children[i];
      const hl = node.firstChild, hv = node.lastChild, v = String(it.value);
      if (hl.textContent !== it.label) hl.textContent = it.label;
      if (hv.textContent !== v) hv.textContent = v;
    });
  }

  /* ---------- состояние сессии ---------- */
  function setState(s) {
    E.state = s;
    E.hooks.onState(s);
  }

  function beginCountdown() {
    E.countdown = 3;
    E.lastCount = 4;
    setState('countdown');
  }

  E.startSession = function (mode, opts) {
    E.mode = mode;
    E.opts = opts;
    E.particles = [];
    E.rings = [];
    E.message = null;
    E.cam.yaw = 0;
    E.cam.pitch = 0;
    E.mouseDown = false;
    mode.init(opts, E);
    if (E.hudEl) E.hudEl.innerHTML = '';
    if (E.locked) beginCountdown(); else setState('ready');
  };

  E.restart = function () {
    if (E.mode) E.startSession(E.mode, E.opts);
  };

  E.finish = function () {
    if (E.state !== 'running') return;
    E.mouseDown = false;
    setState('finished');
    const res = E.mode.result(E);
    AL.Audio.play('finish');
    if (document.pointerLockElement) document.exitPointerLock();
    E.hooks.onFinish(res);
  };

  E.quit = function () {
    E.mode = null;
    E.mouseDown = false;
    setState('idle');
    if (document.pointerLockElement) document.exitPointerLock();
  };

  E.lock = function () {
    const c = E.canvas;
    const fail = (err) => E.hooks.onLockError(err);
    let p = null;
    try {
      p = S.get('rawInput') ? c.requestPointerLock({ unadjustedMovement: true }) : c.requestPointerLock();
    } catch (e) {
      try { p = c.requestPointerLock(); } catch (e2) { fail(e2); return; }
    }
    if (p && typeof p.catch === 'function') {
      p.catch((err) => {
        if (err && err.name === 'NotSupportedError') {
          // сырой ввод не поддерживается — обычный захват
          try {
            const q = c.requestPointerLock();
            if (q && q.catch) q.catch(fail);
          } catch (e3) { fail(e3); }
        } else fail(err);
      });
    }
  };

  /* ---------- ввод ---------- */
  function bindInput() {
    document.addEventListener('pointerlockchange', () => {
      E.locked = document.pointerLockElement === E.canvas;
      if (E.locked) {
        if (E.state === 'ready') beginCountdown();
        else if (E.state === 'paused') setState(E.prevState || 'running');
      } else {
        E.mouseDown = false;
        if (E.state === 'running' || E.state === 'countdown') {
          E.prevState = E.state;
          if (E.mode && E.mode.onPause) E.mode.onPause(E);
          setState('paused');
        }
      }
    });
    document.addEventListener('pointerlockerror', () => E.hooks.onLockError(null));

    document.addEventListener('mousemove', (e) => {
      if (!E.locked) return;
      const dx = e.movementX, dy = e.movementY;
      if (Math.abs(dx) > 1500 || Math.abs(dy) > 1500) return; // защита от скачков при захвате
      const k = U.rad(S.get('sensitivity') * M_YAW);
      E.cam.yaw = U.wrapAngle(E.cam.yaw + dx * k);
      E.cam.pitch = U.clamp(E.cam.pitch - dy * k, -MAX_PITCH, MAX_PITCH);
    });

    document.addEventListener('mousedown', (e) => {
      if (!E.locked) return;
      e.preventDefault();
      if (e.button === 0) E.mouseDown = true;
      if (E.state === 'running' && E.mode && E.mode.onDown) E.mode.onDown(e.button, E);
    });

    document.addEventListener('mouseup', (e) => {
      if (e.button === 0) E.mouseDown = false;
      if (E.locked && E.state === 'running' && E.mode && E.mode.onUp) E.mode.onUp(e.button, E);
    });
  }

  /* ---------- цикл ---------- */
  function resize() {
    E.dpr = Math.min(window.devicePixelRatio || 1, 2);
    E.W = Math.max(1, Math.floor(window.innerWidth * E.dpr));
    E.H = Math.max(1, Math.floor(window.innerHeight * E.dpr));
    E.canvas.width = E.W;
    E.canvas.height = E.H;
    E.f = (E.H / 2) / TAN_HALF_V;
    E.k = E.H / 1080;
    const g = E.ctx.createRadialGradient(E.W / 2, E.H / 2, E.H * 0.35, E.W / 2, E.H / 2, Math.hypot(E.W, E.H) * 0.6);
    g.addColorStop(0, 'rgba(0,0,0,0)');
    g.addColorStop(1, 'rgba(0,0,0,0.6)');
    vignette = g;
  }

  let last = 0, fpsAcc = 0, fpsN = 0;

  function update(dt) {
    E.clock += dt;
    updateEffects(dt);
    switch (E.state) {
      case 'idle':
        E.cam.yaw = Math.sin(E.clock * 0.08) * 0.28;
        E.cam.pitch = 0.05 + Math.sin(E.clock * 0.11) * 0.035;
        break;
      case 'countdown': {
        E.countdown -= dt;
        const n = Math.ceil(E.countdown);
        if (E.countdown <= 0) {
          setState('running');
          AL.Audio.play('go');
          if (E.mode && E.mode.start) E.mode.start(E);
        } else if (n !== E.lastCount) {
          E.lastCount = n;
          AL.Audio.play('beep');
        }
        break;
      }
      case 'running':
        if (E.mode) E.mode.update(dt, E);
        break;
      default:
        break;
    }
  }

  function render() {
    const ctx = E.ctx;
    if (!E.renderBackground && E.state === 'idle') return;
    updateTrig();
    drawWorld(ctx);
    if (E.state === 'idle') {
      drawDeco(ctx, E.clock);
    } else if (E.mode) {
      E.mode.render(ctx, E);
    }
    drawEffects(ctx);
    if (E.state !== 'idle') {
      E.drawCrosshair(ctx, E.W / 2, E.H / 2, E.k);
      if (E.state === 'countdown') drawCountdown(ctx);
      drawMessage(ctx);
      if (E.mode && E.state !== 'finished') updateHud(E.mode.hud(E));
    }
    if (S.get('showFps')) {
      ctx.font = `600 ${Math.round(14 * E.k)}px ${FONT}`;
      ctx.textAlign = 'right';
      ctx.fillStyle = 'rgba(255,255,255,0.6)';
      ctx.fillText(`${E.fps} FPS`, E.W - 14 * E.k, E.H - 14 * E.k);
    }
  }

  function frame(ts) {
    const dt = last ? Math.min(0.05, (ts - last) / 1000) : 0;
    last = ts;
    fpsAcc += dt; fpsN++;
    if (fpsAcc >= 0.5) { E.fps = Math.round(fpsN / fpsAcc); fpsAcc = 0; fpsN = 0; }
    try {
      update(dt);
      render();
    } catch (e) {
      console.error('[engine]', e);
    }
    requestAnimationFrame(frame);
  }

  E.init = function (canvas) {
    E.canvas = canvas;
    E.ctx = canvas.getContext('2d', { alpha: false });
    buildRoom();
    resize();
    window.addEventListener('resize', resize);
    bindInput();
    requestAnimationFrame(frame);
  };

  AL.Engine = E;
})(window.AL);
