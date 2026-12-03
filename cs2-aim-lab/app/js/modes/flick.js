/* CS2 AIM LAB — режим Flick Trainer: одна мишень в случайной точке, быстрая наводка */
(function (AL) {
  'use strict';
  const U = AL.U, S = AL.Settings, A = AL.Audio;

  const PRESETS = {
    easy:   { radius: 0.40, minA: 8,  maxA: 20, limit: 0 },
    medium: { radius: 0.28, minA: 12, maxA: 30, limit: 2000 },
    hard:   { radius: 0.18, minA: 18, maxA: 42, limit: 1200 },
  };
  const YAW_LIM = U.rad(48), PITCH_MIN = U.rad(-8), PITCH_MAX = U.rad(20);

  const Flick = {
    id: 'flick',
    title: 'Flick Trainer',

    init(o) {
      const p = PRESETS[o.difficulty] || PRESETS.medium;
      this.sp = S.get('spawnSpeed');
      this.opts = o;
      this.cfg = Object.assign({}, p, { limit: p.limit ? p.limit / this.sp : 0 });
      this.count = Number(o.count) || 30;
      this.center = String(o.center) === '1';
      this.t = 0;
      this.target = null;
      this.nextAt = -1;
      this.needCenter = false;
      this.flicks = 0; this.timeouts = 0; this.hits = 0; this.shots = 0;
      this.times = []; this.score = 0;
    },

    start(E) { this.spawnNext(E); },

    spawnNext(E) {
      const D = E.ROOM.D, r = this.cfg.radius;
      if (this.center && this.needCenter) {
        this.needCenter = false;
        this.target = { x: 0, y: 0, z: D - 0.3, r: 0.3, born: this.t, kind: 'center' };
        return;
      }
      const baseYaw = U.clamp(U.wrapAngle(E.cam.yaw), -YAW_LIM, YAW_LIM);
      const basePitch = U.clamp(E.cam.pitch, PITCH_MIN, PITCH_MAX);
      let ty = 0, tp = 0;
      for (let i = 0; i < 30; i++) {
        const d = U.rad(U.rand(this.cfg.minA, this.cfg.maxA));
        const phi = Math.random() * Math.PI * 2;
        ty = baseYaw + d * Math.cos(phi);
        tp = basePitch + d * Math.sin(phi) * 0.55;
        if (ty >= -YAW_LIM && ty <= YAW_LIM && tp >= PITCH_MIN && tp <= PITCH_MAX) break;
      }
      ty = U.clamp(ty, -YAW_LIM, YAW_LIM);
      tp = U.clamp(tp, PITCH_MIN, PITCH_MAX);
      const x = D * Math.tan(ty);
      const y = U.clamp((D * Math.tan(tp)) / Math.cos(ty), E.ROOM.floor + r + 0.25, E.ROOM.ceil - r - 0.25);
      this.target = { x, y, z: D - r, r, born: this.t, kind: 'flick' };
    },

    afterFlick(E) {
      if (this.flicks + this.timeouts >= this.count) { E.finish(); return; }
      if (this.center) { this.needCenter = true; this.nextAt = this.t + 0.05; } else this.nextAt = this.t + 0.2 / this.sp;
    },

    update(dt, E) {
      this.t += dt;
      if (!this.target) {
        if (this.nextAt >= 0 && this.t >= this.nextAt) { this.nextAt = -1; this.spawnNext(E); }
        return;
      }
      if (this.cfg.limit && this.target.kind === 'flick' && (this.t - this.target.born) * 1000 >= this.cfg.limit) {
        this.timeouts++;
        this.target = null;
        A.play('expire');
        this.afterFlick(E);
      }
    },

    onDown(btn, E) {
      if (btn !== 0) return;
      this.shots++;
      A.play('shot');
      const tg = this.target;
      if (tg && E.rayHitSphere(tg.x, tg.y, tg.z, tg.r) > 0) {
        this.hits++;
        E.burst(tg.x, tg.y, tg.z, tg.r, tg.kind === 'center' ? '#d8dde6' : null);
        A.play('hit');
        this.target = null;
        if (tg.kind === 'flick') {
          const ms = (this.t - tg.born) * 1000;
          this.flicks++;
          this.times.push(ms);
          this.score += 100 + Math.round(150 * Math.max(0, 1 - ms / 1500));
          this.afterFlick(E);
        } else {
          this.nextAt = this.t + U.rand(0.15, 0.45) / this.sp;
        }
      } else {
        this.score = Math.max(0, this.score - 10);
        A.play('miss');
      }
    },

    render(ctx, E) {
      const tg = this.target;
      if (!tg) return;
      const age = this.t - tg.born;
      const sc = 1 - Math.pow(1 - Math.min(1, age / 0.1), 3);
      const opt = tg.kind === 'center' ? { color: '#9aa3b2', light: '#ffffff', dark: '#2a2e35' } : undefined;
      const p = E.drawSphere(tg.x, tg.y, tg.z, tg.r * Math.max(0.05, sc), opt);
      if (p && tg.kind === 'flick' && this.cfg.limit) E.drawLifeArc(p, 1 - (age * 1000) / this.cfg.limit);
      if (tg.kind === 'flick' && !p) this.drawArrow(ctx, E, tg);
      else if (p && (p.x < 0 || p.x > E.W || p.y < 0 || p.y > E.H)) this.drawArrow(ctx, E, tg);
    },

    /** Стрелка у края экрана, если мишень вне поля зрения */
    drawArrow(ctx, E, tg) {
      const [ty, tp] = E.wallAngles(tg.x, tg.y);
      const dy = U.wrapAngle(ty - E.cam.yaw), dp = tp - E.cam.pitch;
      const a = Math.atan2(-dp, dy);
      const R = Math.min(E.W, E.H) * 0.38;
      const x = E.W / 2 + Math.cos(a) * R, y = E.H / 2 + Math.sin(a) * R, s = 14 * E.k;
      ctx.save();
      ctx.translate(x, y);
      ctx.rotate(a);
      ctx.fillStyle = 'rgba(255,66,72,0.85)';
      ctx.beginPath();
      ctx.moveTo(s, 0); ctx.lineTo(-s, -s * 0.7); ctx.lineTo(-s, s * 0.7);
      ctx.closePath();
      ctx.fill();
      ctx.restore();
    },

    accuracy() { return this.shots ? (this.hits / this.shots) * 100 : 0; },

    hud() {
      const avg = this.times.length ? `${Math.round(U.avg(this.times))} мс` : '—';
      return [
        { label: 'Очки', value: this.score },
        { label: 'Мишени', value: `${this.flicks + this.timeouts}/${this.count}`, cls: 'big' },
        { label: 'Ср. наводка', value: avg },
        { label: 'Точность', value: `${U.round1(this.accuracy())}%` },
      ];
    },

    result() {
      const o = this.opts;
      const acc = U.round1(this.accuracy());
      const avg = Math.round(U.avg(this.times));
      const best = this.times.length ? Math.round(Math.min(...this.times)) : null;
      const label = `${AL.DIFF_NAMES[o.difficulty] || ''} · ${this.count} мишеней${this.center ? ' · центр' : ''}`;
      return {
        session: {
          mode: 'flick', difficulty: o.difficulty, label,
          score: this.score, hits: this.hits, misses: this.shots - this.hits, shots: this.shots,
          accuracy: acc, duration: Math.round(this.t * 10) / 10,
          details: { flicks: this.flicks, timeouts: this.timeouts, avgFlick: avg, bestFlick: best },
        },
        scoreLabel: 'очков',
        summary: [
          { label: 'Поражено мишеней', value: `${this.flicks} из ${this.count}` },
          { label: 'Промахи', value: this.shots - this.hits },
          { label: 'Не успели (таймаут)', value: this.timeouts },
          { label: 'Точность', value: `${acc}%` },
          { label: 'Среднее время наводки', value: this.times.length ? `${avg} мс` : '—' },
          { label: 'Лучшая наводка', value: best !== null ? `${best} мс` : '—' },
        ],
      };
    },
  };

  AL.Modes = AL.Modes || {};
  AL.Modes.flick = Flick;
})(window.AL);
