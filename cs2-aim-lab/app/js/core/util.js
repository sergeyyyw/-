/* CS2 AIM LAB — общие утилиты */
window.AL = window.AL || {};
(function (AL) {
  'use strict';

  const U = {
    clamp: (v, a, b) => Math.max(a, Math.min(b, v)),
    lerp: (a, b, t) => a + (b - a) * t,
    rand: (a, b) => a + Math.random() * (b - a),
    rad: (d) => d * Math.PI / 180,
    deg: (r) => r * 180 / Math.PI,
    $: (s, r) => (r || document).querySelector(s),
    $$: (s, r) => Array.from((r || document).querySelectorAll(s)),
    uid: () => Date.now().toString(36) + Math.random().toString(36).slice(2, 8),
    pad: (n) => String(n).padStart(2, '0'),
    fmtDate(ts) {
      const d = new Date(ts);
      return `${U.pad(d.getDate())}.${U.pad(d.getMonth() + 1)}.${d.getFullYear()} ${U.pad(d.getHours())}:${U.pad(d.getMinutes())}`;
    },
    fmtShortDate(ts) {
      const d = new Date(ts);
      return `${U.pad(d.getDate())}.${U.pad(d.getMonth() + 1)} ${U.pad(d.getHours())}:${U.pad(d.getMinutes())}`;
    },
    fmtClock(sec) {
      sec = Math.max(0, Math.ceil(sec));
      return `${Math.floor(sec / 60)}:${U.pad(sec % 60)}`;
    },
    fmtDuration(sec) {
      sec = Math.round(sec || 0);
      const h = Math.floor(sec / 3600), m = Math.floor((sec % 3600) / 60), s = sec % 60;
      if (h) return `${h} ч ${m} мин`;
      if (m) return `${m} мин ${s} с`;
      return `${s} с`;
    },
    esc(s) {
      return String(s).replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
    },
    avg(arr) { return arr.length ? arr.reduce((a, b) => a + b, 0) / arr.length : 0; },
    round1: (v) => Math.round(v * 10) / 10,
    wrapAngle(a) {
      a = (a + Math.PI) % (Math.PI * 2);
      if (a < 0) a += Math.PI * 2;
      return a - Math.PI;
    },
  };

  AL.U = U;
  AL.MODE_NAMES = { aim: 'Aim Trainer', flick: 'Flick Trainer', spray: 'Spray Trainer', reaction: 'Reaction Test' };
  AL.DIFF_NAMES = { easy: 'Лёгкая', medium: 'Средняя', hard: 'Сложная', custom: 'Своя' };
})(window.AL);
