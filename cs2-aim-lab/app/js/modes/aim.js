/* CS2 AIM LAB — режим Aim Trainer: несколько мишеней одновременно, таймер, очки, точность */
(function (AL) {
  'use strict';
  const U = AL.U, S = AL.Settings, A = AL.Audio;

  const PRESETS = {
    easy:   { radius: 0.42, count: 3, life: 0,    speed: 0.7 },
    medium: { radius: 0.30, count: 3, life: 2400, speed: 1.0 },
    hard:   { radius: 0.20, count: 4, life: 1500, speed: 1.4 },
  };
  const AREA = { x0: -3.6, x1: 3.6, y0: -0.9, y1: 2.1 };

  const Aim = {
    id: 'aim',
    title: 'Aim Trainer',

    init(o) {
      const base = o.difficulty === 'custom'
        ? { radius: Number(o.size) || 0.3, count: Math.round(Number(o.count) || 3), life: Number(o.life) || 0, speed: 1.1 }
        : Object.assign({}, PRESETS[o.difficulty] || PRESETS.medium);
      const sp = S.get('spawnSpeed');
      this.opts = o;
      this.cfg = {
        radius: base.radius,
        count: U.clamp(base.count, 1, 6),
        life: base.life > 0 ? base.life / sp : 0,
        delay: 0.12 / sp,
        moving: String(o.moving) === '1',
        speed: base.speed,
      };
      this.duration = Number(o.duration) || 60;
      this.t = 0;
      this.targets = [];
      this.queue = [];
      this.score = 0; this.hits = 0; this.shots = 0; this.expired = 0;
      this.ttk = [];
    },

    start(E) {
      for (let i = 0; i < this.cfg.count; i++) this.spawn(E);
    },

    spawn(E) {
      const r = this.cfg.radius;
      let x = 0, y = 0;
      for (let tries = 0; tries < 40; tries++) {
        x = U.rand(AREA.x0, AREA.x1);
        y = U.rand(AREA.y0, AREA.y1);
        if (this.targets.every((t) => Math.hypot(t.x - x, t.y - y) > (t.r + r) * 1.6 + 0.25)) break;
      }
      const ang = Math.random() * Math.PI * 2;
      const spd = this.cfg.moving ? U.rand(0.6, 1.0) * this.cfg.speed : 0;
      this.targets.push({ x, y, z: E.ROOM.D - r, r, born: this.t, vx: Math.cos(ang) * spd, vy: Math.sin(ang) * spd * 0.6 });
    },

    update(dt, E) {
      this.t += dt;
      if (this.t >= this.duration) { E.finish(); return; }

      for (let i = this.queue.length - 1; i >= 0; i--) {
        if (this.t >= this.queue[i]) { this.queue.splice(i, 1); this.spawn(E); }
      }

      for (let i = this.targets.length - 1; i >= 0; i--) {
        const tg = this.targets[i];
        if (tg.vx || tg.vy) {
          tg.x += tg.vx * dt; tg.y += tg.vy * dt;
          if (tg.x < AREA.x0 || tg.x > AREA.x1) { tg.vx = -tg.vx; tg.x = U.clamp(tg.x, AREA.x0, AREA.x1); }
          if (tg.y < AREA.y0 || tg.y > AREA.y1) { tg.vy = -tg.vy; tg.y = U.clamp(tg.y, AREA.y0, AREA.y1); }
        }
        if (this.cfg.life > 0 && (this.t - tg.born) * 1000 >= this.cfg.life) {
          this.targets.splice(i, 1);
          this.expired++;
          this.score = Math.max(0, this.score - 50);
          A.play('expire');
          this.queue.push(this.t + this.cfg.delay);
        }
      }
    },

    onDown(btn, E) {
      if (btn !== 0) return;
      this.shots++;
      A.play('shot');
      let best = -1, bestZ = Infinity;
      this.targets.forEach((tg, i) => {
        const z = E.rayHitSphere(tg.x, tg.y, tg.z, tg.r);
        if (z > 0 && z < bestZ) { bestZ = z; best = i; }
      });
      if (best >= 0) {
        const tg = this.targets.splice(best, 1)[0];
        const age = this.t - tg.born;
        this.hits++;
        this.ttk.push(age * 1000);
        this.score += 100 + Math.round(60 * Math.max(0, 1 - age / 1.2));
        E.burst(tg.x, tg.y, tg.z, tg.r);
        A.play('hit');
        this.queue.push(this.t + this.cfg.delay);
      } else {
        this.score = Math.max(0, this.score - 10);
        A.play('miss');
      }
    },

    render(ctx, E) {
      for (const tg of this.targets) {
        const age = this.t - tg.born;
        const k = Math.min(1, age / 0.12);
        const sc = 1 - Math.pow(1 - k, 3);
        const p = E.drawSphere(tg.x, tg.y, tg.z, tg.r * Math.max(0.05, sc));
        if (p && this.cfg.life > 0) E.drawLifeArc(p, 1 - (age * 1000) / this.cfg.life);
      }
    },

    accuracy() { return this.shots ? (this.hits / this.shots) * 100 : 0; },

    hud() {
      return [
        { label: 'Очки', value: this.score },
        { label: 'Время', value: U.fmtClock(this.duration - this.t), cls: 'big' },
        { label: 'Точность', value: `${U.round1(this.accuracy())}%` },
        { label: 'Попадания', value: this.hits },
      ];
    },

    result() {
      const o = this.opts;
      const acc = U.round1(this.accuracy());
      const avgTtk = Math.round(U.avg(this.ttk));
      const kps = Math.round((this.hits / this.duration) * 100) / 100;
      const label = `${AL.DIFF_NAMES[o.difficulty] || ''} · ${this.duration} с${this.cfg.moving ? ' · движение' : ''}`;
      return {
        session: {
          mode: 'aim', difficulty: o.difficulty, label,
          score: this.score, hits: this.hits, misses: this.shots - this.hits, shots: this.shots,
          accuracy: acc, duration: this.duration,
          details: { expired: this.expired, avgTtk, kps },
        },
        scoreLabel: 'очков',
        summary: [
          { label: 'Попадания', value: this.hits },
          { label: 'Промахи', value: this.shots - this.hits },
          { label: 'Пропущено мишеней', value: this.expired },
          { label: 'Точность', value: `${acc}%` },
          { label: 'Среднее время до попадания', value: this.hits ? `${avgTtk} мс` : '—' },
          { label: 'Попаданий в секунду', value: kps },
        ],
      };
    },
  };

  AL.Modes = AL.Modes || {};
  AL.Modes.aim = Aim;
})(window.AL);
