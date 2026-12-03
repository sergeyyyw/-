/* CS2 AIM LAB — настройки пользователя */
(function (AL) {
  'use strict';
  const KEY = 'cs2aimlab.settings.v1';

  const DEFAULTS = {
    sensitivity: 1.0,        // чувствительность как в CS2 (m_yaw 0.022)
    dpi: 800,                // только для расчёта см/360
    rawInput: true,          // сырой ввод без ускорения Windows
    crosshairSize: 6,
    crosshairThickness: 2,
    crosshairGap: 3,
    crosshairColor: '#4dff7a',
    crosshairDot: false,
    crosshairOutline: true,
    spawnSpeed: 1.0,         // множитель скорости появления мишеней
    sound: true,
    volume: 0.6,
    fullscreen: false,
    showFps: false,
  };

  const LIMITS = {
    sensitivity: [0.05, 10], dpi: [100, 32000], crosshairSize: [0, 30], crosshairThickness: [0.5, 8],
    crosshairGap: [-4, 15], spawnSpeed: [0.5, 2], volume: [0, 1],
  };

  function sanitize(k, v) {
    const d = DEFAULTS[k];
    if (typeof d === 'number') {
      v = Number(v);
      if (!isFinite(v)) return d;
      const l = LIMITS[k];
      return l ? Math.min(l[1], Math.max(l[0], v)) : v;
    }
    if (typeof d === 'boolean') return v === true || v === 'true' || v === 1 || v === '1';
    if (k === 'crosshairColor') return /^#[0-9a-f]{6}$/i.test(v) ? String(v).toLowerCase() : d;
    return v;
  }

  function load() {
    let raw = {};
    try { raw = JSON.parse(localStorage.getItem(KEY)) || {}; } catch (e) { raw = {}; }
    const out = {};
    Object.keys(DEFAULTS).forEach((k) => { out[k] = k in raw ? sanitize(k, raw[k]) : DEFAULTS[k]; });
    return out;
  }

  let data = load();
  const listeners = [];

  function save() {
    try { localStorage.setItem(KEY, JSON.stringify(data)); } catch (e) { console.error(e); }
  }

  AL.Settings = {
    DEFAULTS,
    get: (k) => data[k],
    all: () => Object.assign({}, data),
    set(k, v) {
      if (!(k in DEFAULTS)) return;
      const nv = sanitize(k, v);
      if (nv === data[k]) return;
      data[k] = nv;
      save();
      listeners.forEach((f) => f(k, nv));
    },
    reset() {
      data = Object.assign({}, DEFAULTS);
      save();
      listeners.forEach((f) => f(null));
    },
    onChange(f) { listeners.push(f); },
    /** Сантиметров мыши на полный оборот 360° */
    cm360() { return (360 / (data.sensitivity * 0.022)) / data.dpi * 2.54; },
    /** Градусы поворота -> сантиметры движения мыши */
    degToCm(deg) { return (deg / (data.sensitivity * 0.022)) / data.dpi * 2.54; },
  };
})(window.AL);
