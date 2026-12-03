/*
 * CS2 AIM LAB — Spray Trainer.
 *  1) AL.Modes.spray — практика: зажмите ЛКМ и компенсируйте отдачу, пули оставляют следы на стене.
 *  2) AL.SprayStudy — интерактивная схема паттерна на экране настройки режима.
 */
(function (AL) {
  'use strict';
  const U = AL.U, S = AL.Settings, A = AL.Audio;
  const SIZES = { easy: 0.5, medium: 0.35, hard: 0.22 };
  const MIN_BULLETS = 3;

  const Spray = {
    id: 'spray',
    title: 'Spray Trainer',

    init(o) {
      this.opts = o;
      this.w = AL.Weapons[o.weapon] || AL.Weapons.ak47;
      this.R = SIZES[o.difficulty] || SIZES.medium;
      this.total = Number(o.sprays) || 10;
      this.ghost = String(o.ghost) === '1';
      this.spreadOn = String(o.spread) === '1';
      this.interval = 60 / this.w.rpm;
      this.tx = 0; this.ty = 0.3;
      this.t = 0;
      this.phase = 'idle';
      this.holes = []; this.path = []; this.ideal = [];
      this.idx = 0; this.nextShot = 0; this.cooldown = 0; this.finishAt = -1;
      this.results = [];
      this.y0 = 0; this.p0 = 0;
    },

    start() {},

    onDown(btn, E) {
      if (btn !== 0 || this.phase === 'firing' || this.cooldown > 0 || this.finishAt >= 0) return;
      this.phase = 'firing';
      this.holes = []; this.path = []; this.ideal = [];
      this.idx = 0;
      this.y0 = E.cam.yaw; this.p0 = E.cam.pitch;
      this.nextShot = this.t;
      this.fire(E);
    },

    onUp(btn, E) {
      if (btn === 0 && this.phase === 'firing') this.endSpray(E);
    },

    onPause(E) {
      if (this.phase === 'firing') this.endSpray(E);
    },

    fire(E) {
      const off = this.w.pattern[this.idx];
      let sx = 0, sy = 0;
      if (this.spreadOn) {
        const a = Math.random() * Math.PI * 2;
        const m = Math.random() * this.w.spread * (this.idx === 0 ? 0.3 : 1);
        sx = Math.cos(a) * m; sy = Math.sin(a) * m;
      }
      const by = E.cam.yaw + U.rad(off[0] + sx);
      const bp = E.cam.pitch + U.rad(off[1] + sy);
      const pt = E.wallPoint(by, bp);
      this.holes.push(pt
        ? { x: pt[0], y: pt[1], hit: Math.hypot(pt[0] - this.tx, pt[1] - this.ty) <= this.R, i: this.idx }
        : { miss: true, hit: false, i: this.idx });
      this.path.push([E.cam.yaw, E.cam.pitch]);
      this.ideal.push([this.y0 - U.rad(off[0]), this.p0 - U.rad(off[1])]);
      this.idx++;
      this.nextShot += this.interval;
      A.play('rifle');
    },

    endSpray(E) {
      this.phase = 'review';
      const n = this.holes.length;
      if (n < MIN_BULLETS) {
        E.showMessage('Слишком короткая очередь — зажмите ЛКМ и не отпускайте', 1.8, '#ffb3b3');
        this.cooldown = 0.25;
        return;
      }
      const hits = this.holes.filter((h) => h.hit).length;
      let dev = 0;
      for (let i = 0; i < n; i++) {
        dev += Math.hypot(U.wrapAngle(this.path[i][0] - this.ideal[i][0]), this.path[i][1] - this.ideal[i][1]);
      }
      dev = U.deg(dev / n);
      const res = { bullets: n, hits, acc: (hits / n) * 100, dev };
      this.results.push(res);
      this.cooldown = 0.6;
      const good = res.acc >= 60;
      A.play(good ? 'good' : 'reload');
      E.showMessage(`${hits}/${n} в цель · ${Math.round(res.acc)}% · отклонение ${res.dev.toFixed(2)}°`, 2.2, good ? '#8dffaa' : '#ffffff');
      if (this.results.length >= this.total) this.finishAt = this.t + 1.4;
    },

    update(dt, E) {
      this.t += dt;
      if (this.cooldown > 0) this.cooldown -= dt;
      if (this.finishAt >= 0 && this.t >= this.finishAt) { E.finish(); return; }
      if (this.phase === 'firing') {
        if (!E.mouseDown) { this.endSpray(E); return; }
        while (this.t >= this.nextShot && this.idx < this.w.mag) this.fire(E);
        if (this.idx >= this.w.mag) this.endSpray(E);
      }
    },

    render(ctx, E) {
      const k = E.k;
      // мишень — кольца на стене
      const rings = [[1, 'rgba(227,38,45,0.85)'], [0.68, 'rgba(25,26,30,0.95)'], [0.42, 'rgba(227,38,45,0.9)'], [0.16, 'rgba(255,255,255,0.95)']];
      for (const [f, c] of rings) {
        ctx.beginPath();
        E.pathWallCircle(ctx, this.tx, this.ty, this.R * f);
        ctx.fillStyle = c;
        ctx.fill();
      }
      ctx.beginPath();
      E.pathWallCircle(ctx, this.tx, this.ty, this.R);
      ctx.lineWidth = Math.max(1, 2 * k);
      ctx.strokeStyle = 'rgba(255,255,255,0.5)';
      ctx.stroke();

      // идеальная траектория прицела (после очереди или с подсказкой)
      const showIdeal = this.ideal.length > 1 && (this.phase === 'review' || this.ghost);
      if (showIdeal) {
        ctx.save();
        ctx.setLineDash([6 * k, 6 * k]);
        ctx.beginPath();
        E.pathAngles(ctx, this.ideal);
        ctx.lineWidth = Math.max(1, 2 * k);
        ctx.strokeStyle = 'rgba(255,255,255,0.55)';
        ctx.stroke();
        ctx.restore();
      }
      // фактическая траектория прицела
      if (this.path.length > 1) {
        ctx.beginPath();
        E.pathAngles(ctx, this.path);
        ctx.lineWidth = Math.max(1, 2.5 * k);
        ctx.strokeStyle = 'rgba(77,255,122,0.85)';
        ctx.stroke();
      }

      // следы пуль
      for (const h of this.holes) {
        if (h.miss) continue;
        const p = E.project(h.x, h.y, E.ROOM.D - 0.001);
        if (!p) continue;
        const r = Math.max(2, 0.035 * p.s);
        ctx.beginPath();
        ctx.arc(p.x, p.y, r, 0, Math.PI * 2);
        ctx.fillStyle = h.hit ? '#ffffff' : '#ffb000';
        ctx.fill();
        ctx.lineWidth = Math.max(1, k);
        ctx.strokeStyle = 'rgba(0,0,0,0.85)';
        ctx.stroke();
      }

      // призрак: куда должен смотреть прицел для следующей пули
      if (this.ghost && this.phase === 'firing' && this.idx < this.w.mag) {
        const off = this.w.pattern[this.idx];
        const w = E.wallPoint(this.y0 - U.rad(off[0]), this.p0 - U.rad(off[1]));
        const p = w && E.project(w[0], w[1], w[2]);
        if (p) {
          ctx.beginPath();
          ctx.arc(p.x, p.y, 9 * k, 0, Math.PI * 2);
          ctx.lineWidth = Math.max(1, 2 * k);
          ctx.strokeStyle = 'rgba(255,255,255,0.9)';
          ctx.stroke();
          ctx.beginPath();
          ctx.arc(p.x, p.y, 2.5 * k, 0, Math.PI * 2);
          ctx.fillStyle = '#ffffff';
          ctx.fill();
        }
      }
    },

    totals() {
      const bullets = this.results.reduce((a, r) => a + r.bullets, 0);
      const hits = this.results.reduce((a, r) => a + r.hits, 0);
      const dev = U.avg(this.results.map((r) => r.dev));
      return { bullets, hits, acc: bullets ? (hits / bullets) * 100 : 0, dev };
    },

    hud() {
      const T = this.totals();
      const last = this.results[this.results.length - 1];
      let ammo;
      if (this.phase === 'firing') ammo = `${this.w.mag - this.idx}/${this.w.mag}`;
      else if (this.cooldown > 0) ammo = 'Перезарядка';
      else ammo = `${this.w.mag}/${this.w.mag}`;
      return [
        { label: this.w.name, value: ammo },
        { label: 'Очередь', value: `${Math.min(this.results.length + (this.phase === 'firing' ? 1 : 0), this.total)}/${this.total}`, cls: 'big' },
        { label: 'Последняя', value: last ? `${Math.round(last.acc)}%` : '—' },
        { label: 'Средняя точность', value: this.results.length ? `${U.round1(T.acc)}%` : '—' },
      ];
    },

    result() {
      const o = this.opts;
      const T = this.totals();
      const quality = Math.max(0, 1 - T.dev / 2);
      const score = T.hits * 100 + Math.round(quality * 1000);
      const bestSpray = this.results.length ? Math.max(...this.results.map((r) => r.acc)) : 0;
      const acc = U.round1(T.acc);
      return {
        session: {
          mode: 'spray', difficulty: o.difficulty, label: `${this.w.name} · ${AL.DIFF_NAMES[o.difficulty] || ''} · ${this.results.length} очередей`,
          score, hits: T.hits, misses: T.bullets - T.hits, shots: T.bullets,
          accuracy: acc, duration: Math.round(this.t * 10) / 10,
          details: { weapon: this.w.id, sprays: this.results.length, avgDev: Math.round(T.dev * 100) / 100, bestSpray: Math.round(bestSpray) },
        },
        scoreLabel: 'очков',
        summary: [
          { label: 'Оружие', value: this.w.name },
          { label: 'Очередей', value: this.results.length },
          { label: 'Пуль в цель', value: `${T.hits} из ${T.bullets}` },
          { label: 'Точность', value: `${acc}%` },
          { label: 'Ср. отклонение от идеальной компенсации', value: `${T.dev.toFixed(2)}°` },
          { label: 'Лучшая очередь', value: `${Math.round(bestSpray)}%` },
        ],
      };
    },
  };

  AL.Modes = AL.Modes || {};
  AL.Modes.spray = Spray;

  /* ================= Изучение паттерна ================= */
  const Study = {
    canvas: null, ctx: null, weapon: 'ak47', shown: 0, playing: false, playT: 0,
    showComp: true, showNums: true, active: false, raf: 0, last: 0,

    init(canvas, slider, info) {
      this.canvas = canvas;
      this.ctx = canvas.getContext('2d');
      this.slider = slider;
      this.info = info;
      slider.addEventListener('input', () => { this.playing = false; this.shown = Number(slider.value); this.draw(); });
      window.addEventListener('resize', () => this.active && this.draw());
      S.onChange(() => this.active && this.updateInfo());
    },

    setWeapon(id) {
      if (!AL.Weapons[id]) return;
      this.weapon = id;
      const w = AL.Weapons[id];
      this.slider.max = String(w.mag);
      this.shown = w.mag;
      this.slider.value = String(w.mag);
      this.playing = false;
      this.updateInfo();
      this.draw();
    },

    play() {
      this.playing = true;
      this.playT = 0;
      this.shown = 0;
    },

    activate() {
      this.active = true;
      this.last = 0;
      this.draw();
      const loop = (ts) => {
        if (!this.active) return;
        const dt = this.last ? (ts - this.last) / 1000 : 0;
        this.last = ts;
        if (this.playing) {
          const w = AL.Weapons[this.weapon];
          this.playT += dt;
          const n = Math.min(w.mag, Math.floor(this.playT / (60 / w.rpm)) + 1);
          if (n !== this.shown) { this.shown = n; this.slider.value = String(n); }
          if (this.playT > (60 / w.rpm) * w.mag + 1.2) this.playing = false;
          this.draw();
        }
        this.raf = requestAnimationFrame(loop);
      };
      this.raf = requestAnimationFrame(loop);
    },

    deactivate() {
      this.active = false;
      cancelAnimationFrame(this.raf);
    },

    updateInfo() {
      const w = AL.Weapons[this.weapon];
      const pts = w.pattern;
      const maxY = Math.max(...pts.map((p) => p[1]));
      const minX = Math.min(...pts.map((p) => p[0])), maxX = Math.max(...pts.map((p) => p[0]));
      this.info.innerHTML = [
        ['Темп стрельбы', `${w.rpm} выстр/мин (${Math.round(60000 / w.rpm)} мс)`],
        ['Магазин', `${w.mag} патронов · очередь ${(w.mag * 60 / w.rpm).toFixed(1)} с`],
        ['Подъём вверх', `${maxY.toFixed(2)}° ≈ ${S.degToCm(maxY).toFixed(1)} см мыши вниз`],
        ['Горизонтальный разброс', `${(maxX - minX).toFixed(2)}° ≈ ${S.degToCm(maxX - minX).toFixed(1)} см`],
      ].map(([a, b]) => `<div class="si-row"><span>${a}</span><b>${b}</b></div>`).join('');
    },

    draw() {
      const c = this.canvas, ctx = this.ctx;
      const rect = c.getBoundingClientRect();
      if (rect.width < 10) return;
      const dpr = Math.min(window.devicePixelRatio || 1, 2);
      if (c.width !== Math.round(rect.width * dpr) || c.height !== Math.round(rect.height * dpr)) {
        c.width = Math.round(rect.width * dpr);
        c.height = Math.round(rect.height * dpr);
      }
      ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
      const Wd = rect.width, Hd = rect.height;
      ctx.clearRect(0, 0, Wd, Hd);

      const w = AL.Weapons[this.weapon];
      const pts = w.pattern;
      const maxAbsX = Math.max(1.5, ...pts.map((p) => Math.abs(p[0])));
      const maxY = Math.max(1, ...pts.map((p) => p[1]));
      const halfH = maxY + 0.6;
      const scale = Math.min((Wd / 2 - 24) / (maxAbsX + 0.4), (Hd / 2 - 20) / halfH);
      const ox = Wd / 2, oy = Hd / 2;
      const X = (dx) => ox + dx * scale, Y = (dy) => oy - dy * scale;

      // сетка 1°
      ctx.lineWidth = 1;
      ctx.strokeStyle = 'rgba(255,255,255,0.05)';
      ctx.beginPath();
      for (let g = -10; g <= 10; g++) {
        ctx.moveTo(X(g), 0); ctx.lineTo(X(g), Hd);
        ctx.moveTo(0, Y(g)); ctx.lineTo(Wd, Y(g));
      }
      ctx.stroke();
      ctx.strokeStyle = 'rgba(255,255,255,0.14)';
      ctx.beginPath();
      ctx.moveTo(ox, 0); ctx.lineTo(ox, Hd); ctx.moveTo(0, oy); ctx.lineTo(Wd, oy);
      ctx.stroke();
      ctx.fillStyle = 'rgba(255,255,255,0.35)';
      ctx.font = '11px Bahnschrift, "Segoe UI", sans-serif';
      ctx.fillText('1 клетка = 1°', 8, Hd - 8);
      ctx.fillStyle = 'rgba(255,255,255,0.5)';
      ctx.fillText('↑ пули', ox + 6, 14);
      if (this.showComp) {
        ctx.fillStyle = 'rgba(77,255,122,0.7)';
        ctx.fillText('↓ движение прицела', ox + 6, Hd - 8);
      }

      const n = Math.max(0, Math.min(this.shown, pts.length));

      // траектория компенсации (зеркальная)
      if (this.showComp && n > 0) {
        ctx.beginPath();
        pts.slice(0, n).forEach((p, i) => (i ? ctx.lineTo(X(-p[0]), Y(-p[1])) : ctx.moveTo(X(-p[0]), Y(-p[1]))));
        ctx.strokeStyle = 'rgba(77,255,122,0.85)';
        ctx.lineWidth = 2.5;
        ctx.stroke();
        const lp = pts[n - 1];
        ctx.beginPath();
        ctx.arc(X(-lp[0]), Y(-lp[1]), 6, 0, Math.PI * 2);
        ctx.strokeStyle = '#4dff7a';
        ctx.lineWidth = 2;
        ctx.stroke();
      }

      // линия паттерна и пули
      ctx.beginPath();
      pts.slice(0, n).forEach((p, i) => (i ? ctx.lineTo(X(p[0]), Y(p[1])) : ctx.moveTo(X(p[0]), Y(p[1]))));
      ctx.strokeStyle = 'rgba(227,38,45,0.45)';
      ctx.lineWidth = 1.5;
      ctx.stroke();
      for (let i = 0; i < n; i++) {
        const p = pts[i], t = i / (pts.length - 1);
        ctx.beginPath();
        ctx.arc(X(p[0]), Y(p[1]), 5, 0, Math.PI * 2);
        ctx.fillStyle = `rgb(255,${Math.round(235 - 190 * t)},${Math.round(235 - 190 * t)})`;
        ctx.fill();
        ctx.strokeStyle = 'rgba(0,0,0,0.8)';
        ctx.lineWidth = 1;
        ctx.stroke();
        if (this.showNums && (i === 0 || (i + 1) % 5 === 0 || i === n - 1)) {
          ctx.fillStyle = 'rgba(255,255,255,0.8)';
          ctx.font = '600 11px Bahnschrift, "Segoe UI", sans-serif';
          ctx.fillText(String(i + 1), X(p[0]) + 8, Y(p[1]) + 4);
        }
      }
      // точка прицеливания
      ctx.strokeStyle = S.get('crosshairColor');
      ctx.lineWidth = 2;
      ctx.beginPath();
      ctx.moveTo(ox - 10, oy); ctx.lineTo(ox - 4, oy); ctx.moveTo(ox + 4, oy); ctx.lineTo(ox + 10, oy);
      ctx.moveTo(ox, oy - 10); ctx.lineTo(ox, oy - 4); ctx.moveTo(ox, oy + 4); ctx.lineTo(ox, oy + 10);
      ctx.stroke();
    },
  };

  AL.SprayStudy = Study;
})(window.AL);
