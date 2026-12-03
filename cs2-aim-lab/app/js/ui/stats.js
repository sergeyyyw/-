/* CS2 AIM LAB — экран статистики и графики прогресса (canvas, без библиотек) */
(function (AL) {
  'use strict';
  const U = AL.U, St = AL.Storage;
  const FONT = 'Bahnschrift, "Segoe UI", Arial, sans-serif';
  const MAX_POINTS = 100;

  /* ---------- линейный график ---------- */
  function Chart(canvas) {
    this.c = canvas;
    this.data = null;
    this.hover = -1;
    canvas.addEventListener('mousemove', (e) => {
      if (!this.pts || !this.pts.length) return;
      const r = canvas.getBoundingClientRect();
      const mx = e.clientX - r.left;
      let best = -1, bd = Infinity;
      this.pts.forEach((p, i) => { const d = Math.abs(p.x - mx); if (d < bd) { bd = d; best = i; } });
      if (best !== this.hover) { this.hover = best; this.draw(); }
    });
    canvas.addEventListener('mouseleave', () => { this.hover = -1; this.draw(); });
  }

  /** data: { values:[{v, tip}], color, unit, lowerIsBetter, empty } */
  Chart.prototype.set = function (data) { this.data = data; this.hover = -1; this.draw(); };

  Chart.prototype.draw = function () {
    const c = this.c, ctx = c.getContext('2d');
    const rect = c.getBoundingClientRect();
    if (rect.width < 10 || !this.data) return;
    const dpr = Math.min(window.devicePixelRatio || 1, 2);
    c.width = Math.round(rect.width * dpr);
    c.height = Math.round(rect.height * dpr);
    ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
    const W = rect.width, H = rect.height;
    const pad = { l: 52, r: 16, t: 14, b: 28 };
    const vals = this.data.values;
    ctx.clearRect(0, 0, W, H);
    ctx.font = `12px ${FONT}`;

    if (!vals.length) {
      ctx.fillStyle = 'rgba(255,255,255,0.35)';
      ctx.textAlign = 'center';
      ctx.fillText(this.data.empty || 'Нет данных — пройдите тренировку', W / 2, H / 2);
      this.pts = [];
      return;
    }

    let min = Math.min(...vals.map((p) => p.v)), max = Math.max(...vals.map((p) => p.v));
    if (min === max) { min -= 1; max += 1; }
    const span = max - min;
    min -= span * 0.08; max += span * 0.08;
    if (this.data.floor0 && min < 0) min = 0;
    const step = niceStep((max - min) / 4);
    const y0 = Math.floor(min / step) * step, y1 = Math.ceil(max / step) * step;
    const iw = W - pad.l - pad.r, ih = H - pad.t - pad.b;
    const X = (i) => pad.l + (vals.length === 1 ? iw / 2 : (i / (vals.length - 1)) * iw);
    const Y = (v) => pad.t + ih - ((v - y0) / (y1 - y0)) * ih;

    // сетка и подписи оси Y
    ctx.textAlign = 'right';
    ctx.textBaseline = 'middle';
    for (let v = y0; v <= y1 + step * 0.01; v += step) {
      const y = Math.round(Y(v)) + 0.5;
      ctx.strokeStyle = 'rgba(255,255,255,0.06)';
      ctx.beginPath(); ctx.moveTo(pad.l, y); ctx.lineTo(W - pad.r, y); ctx.stroke();
      ctx.fillStyle = 'rgba(255,255,255,0.4)';
      ctx.fillText(fmtNum(v) + (this.data.unit || ''), pad.l - 8, y);
    }
    // подписи оси X: номера сессий
    ctx.textAlign = 'center';
    ctx.textBaseline = 'top';
    ctx.fillStyle = 'rgba(255,255,255,0.35)';
    const nLabels = Math.min(vals.length, 6);
    for (let j = 0; j < nLabels; j++) {
      const i = nLabels === 1 ? 0 : Math.round((j / (nLabels - 1)) * (vals.length - 1));
      ctx.fillText(`#${vals[i].n}`, X(i), H - pad.b + 8);
    }

    const color = this.data.color || '#e3262d';
    this.pts = vals.map((p, i) => ({ x: X(i), y: Y(p.v) }));

    // заливка
    const g = ctx.createLinearGradient(0, pad.t, 0, pad.t + ih);
    g.addColorStop(0, hexA(color, 0.28));
    g.addColorStop(1, hexA(color, 0));
    ctx.beginPath();
    this.pts.forEach((p, i) => (i ? ctx.lineTo(p.x, p.y) : ctx.moveTo(p.x, p.y)));
    ctx.lineTo(this.pts[this.pts.length - 1].x, pad.t + ih);
    ctx.lineTo(this.pts[0].x, pad.t + ih);
    ctx.closePath();
    ctx.fillStyle = g;
    ctx.fill();

    // линия
    ctx.beginPath();
    this.pts.forEach((p, i) => (i ? ctx.lineTo(p.x, p.y) : ctx.moveTo(p.x, p.y)));
    ctx.strokeStyle = color;
    ctx.lineWidth = 2;
    ctx.lineJoin = 'round';
    ctx.stroke();

    // скользящее среднее (5)
    if (vals.length >= 5) {
      ctx.save();
      ctx.setLineDash([5, 5]);
      ctx.beginPath();
      vals.forEach((p, i) => {
        const from = Math.max(0, i - 4);
        const m = U.avg(vals.slice(from, i + 1).map((q) => q.v));
        const x = X(i), y = Y(m);
        if (i) ctx.lineTo(x, y); else ctx.moveTo(x, y);
      });
      ctx.strokeStyle = 'rgba(255,255,255,0.45)';
      ctx.lineWidth = 1.5;
      ctx.stroke();
      ctx.restore();
    }

    if (this.pts.length <= 60) {
      this.pts.forEach((p) => {
        ctx.beginPath(); ctx.arc(p.x, p.y, 2.5, 0, Math.PI * 2);
        ctx.fillStyle = color; ctx.fill();
      });
    }

    // подсказка
    if (this.hover >= 0 && this.pts[this.hover]) {
      const p = this.pts[this.hover], d = vals[this.hover];
      ctx.strokeStyle = 'rgba(255,255,255,0.25)';
      ctx.beginPath(); ctx.moveTo(p.x, pad.t); ctx.lineTo(p.x, pad.t + ih); ctx.stroke();
      ctx.beginPath(); ctx.arc(p.x, p.y, 5, 0, Math.PI * 2);
      ctx.fillStyle = '#fff'; ctx.fill();
      const lines = [`${fmtNum(d.v)}${this.data.unit || ''}`, d.tip || ''];
      ctx.font = `600 12px ${FONT}`;
      const tw = Math.max(...lines.map((l) => ctx.measureText(l).width)) + 16;
      let tx = p.x + 10, ty = p.y - 44;
      if (tx + tw > W) tx = p.x - tw - 10;
      if (ty < 2) ty = p.y + 10;
      ctx.fillStyle = 'rgba(12,13,15,0.95)';
      ctx.strokeStyle = 'rgba(227,38,45,0.8)';
      ctx.fillRect(tx, ty, tw, 38);
      ctx.strokeRect(tx + 0.5, ty + 0.5, tw - 1, 37);
      ctx.textAlign = 'left';
      ctx.textBaseline = 'top';
      ctx.fillStyle = '#fff';
      ctx.fillText(lines[0], tx + 8, ty + 5);
      ctx.font = `11px ${FONT}`;
      ctx.fillStyle = 'rgba(255,255,255,0.55)';
      ctx.fillText(lines[1], tx + 8, ty + 21);
    }
  };

  function niceStep(raw) {
    const p = Math.pow(10, Math.floor(Math.log10(Math.max(raw, 1e-9))));
    const n = raw / p;
    return (n <= 1 ? 1 : n <= 2 ? 2 : n <= 5 ? 5 : 10) * p;
  }
  function fmtNum(v) {
    const a = Math.abs(v);
    if (a >= 10000) return `${Math.round(v / 1000)}k`;
    if (a >= 100 || Number.isInteger(v)) return String(Math.round(v));
    return String(Math.round(v * 10) / 10);
  }
  function hexA(hex, a) {
    const n = parseInt(hex.slice(1), 16);
    return `rgba(${(n >> 16) & 255},${(n >> 8) & 255},${n & 255},${a})`;
  }

  /* ---------- экран статистики ---------- */
  const Stats = {
    tab: 'all',

    init() {
      this.c1 = new Chart(U.$('#chart1'));
      this.c2 = new Chart(U.$('#chart2'));
      U.$$('#stats-tabs button').forEach((b) => b.addEventListener('click', () => {
        this.tab = b.dataset.tab;
        U.$$('#stats-tabs button').forEach((x) => x.classList.toggle('on', x === b));
        AL.Audio.play('click');
        this.render();
      }));
      window.addEventListener('resize', () => { if (AL.UI.current === 'stats') { this.c1.draw(); this.c2.draw(); } });
    },

    kpis(tab) {
      const list = St.sessions(tab);
      const withAcc = list.filter((s) => typeof s.accuracy === 'number');
      const hits = list.reduce((a, s) => a + (s.hits || 0), 0);
      const misses = list.reduce((a, s) => a + (s.misses || 0), 0);
      const time = list.reduce((a, s) => a + (s.duration || 0), 0);
      const best = St.bestReaction();
      const items = [
        { label: 'Средняя точность', value: withAcc.length ? `${U.round1(U.avg(withAcc.map((s) => s.accuracy)))}%` : '—' },
        { label: 'Лучшее время реакции', value: best !== null ? `${best} мс` : '—', accent: true },
        { label: 'Попаданий', value: hits.toLocaleString('ru-RU') },
        { label: 'Промахов', value: misses.toLocaleString('ru-RU') },
        { label: 'Тренировок', value: list.length },
        { label: 'Время тренировок', value: U.fmtDuration(time) },
      ];
      if (tab !== 'all' && tab !== 'reaction') {
        const b = St.bestScore(tab);
        items.splice(4, 0, { label: 'Лучший результат', value: b !== null ? `${b}` : '—' });
        items.pop();
      }
      return items;
    },

    render() {
      const tab = this.tab;
      U.$('#stats-kpis').innerHTML = this.kpis(tab).map((k) =>
        `<div class="kpi ${k.accent ? 'accent' : ''}"><span>${U.esc(k.label)}</span><b>${U.esc(k.value)}</b></div>`).join('');

      const list = St.sessions(tab);
      const num = (arr) => arr.map((s, i) => Object.assign({ n: i + 1 }, s));
      const sessions = num(list).slice(-MAX_POINTS);
      const reactions = St.reactions().map((r, i) => ({ n: i + 1, v: r.ms, tip: U.fmtDate(r.date) })).slice(-MAX_POINTS);
      const t1 = U.$('#chart1-title'), t2 = U.$('#chart2-title');

      if (tab === 'all') {
        const acc = num(St.sessions().filter((s) => typeof s.accuracy === 'number')).slice(-MAX_POINTS);
        t1.textContent = 'Точность по тренировкам (все режимы)';
        this.c1.set({ values: acc.map((s) => ({ n: s.n, v: s.accuracy, tip: `${AL.MODE_NAMES[s.mode]} · ${U.fmtShortDate(s.date)}` })), unit: '%', color: '#e3262d', floor0: true });
        t2.textContent = 'Время реакции (каждая попытка)';
        this.c2.set({ values: reactions, unit: ' мс', color: '#4dff7a', empty: 'Пройдите Reaction Test' });
      } else if (tab === 'reaction') {
        t1.textContent = 'Среднее время серии';
        this.c1.set({ values: sessions.map((s) => ({ n: s.n, v: s.score, tip: `${U.fmtShortDate(s.date)} · лучшая ${s.details.best} мс` })), unit: ' мс', color: '#e3262d' });
        t2.textContent = 'Каждая попытка';
        this.c2.set({ values: reactions, unit: ' мс', color: '#4dff7a' });
      } else {
        t1.textContent = 'Очки по тренировкам';
        this.c1.set({ values: sessions.map((s) => ({ n: s.n, v: s.score, tip: `${s.label} · ${U.fmtShortDate(s.date)}` })), color: '#e3262d', floor0: true });
        t2.textContent = 'Точность попаданий';
        this.c2.set({ values: sessions.map((s) => ({ n: s.n, v: s.accuracy, tip: `${s.hits} попаданий · ${s.misses} промахов` })), unit: '%', color: '#4dff7a', floor0: true });
      }

      this.renderTable(list);
    },

    renderTable(list) {
      const rows = list.slice(-300).reverse();
      const head = '<thead><tr><th>Дата</th><th>Режим</th><th>Параметры</th><th>Результат</th><th>Точность</th><th>Попадания</th><th>Промахи</th><th>Детали</th></tr></thead>';
      if (!rows.length) {
        U.$('#history-table').innerHTML = `${head}<tbody><tr><td colspan="8" class="empty">История пуста — начните тренировку из главного меню</td></tr></tbody>`;
        return;
      }
      const body = rows.map((s) => {
        const d = s.details || {};
        let det = '';
        if (s.mode === 'aim') det = `ср. ${d.avgTtk} мс · ${d.kps} п/с`;
        else if (s.mode === 'flick') det = `наводка ${d.avgFlick} мс · лучшая ${d.bestFlick ?? '—'} мс`;
        else if (s.mode === 'spray') det = `откл. ${d.avgDev}° · лучшая очередь ${d.bestSpray}%`;
        else if (s.mode === 'reaction') det = (d.attempts || []).join(' · ') + ' мс';
        const result = s.mode === 'reaction' ? `${s.score} мс` : s.score;
        return `<tr><td>${U.fmtDate(s.date)}</td><td><span class="chip chip-${s.mode}">${AL.MODE_NAMES[s.mode]}</span></td>`
          + `<td>${U.esc(s.label || '')}</td><td class="num">${result}</td>`
          + `<td class="num">${typeof s.accuracy === 'number' ? s.accuracy + '%' : '—'}</td>`
          + `<td class="num">${s.hits ?? '—'}</td><td class="num">${s.misses ?? '—'}</td><td class="muted">${U.esc(det)}</td></tr>`;
      }).join('');
      U.$('#history-table').innerHTML = `${head}<tbody>${body}</tbody>`;
    },
  };

  AL.Stats = Stats;
})(window.AL);
