/* CS2 AIM LAB — локальное хранилище статистики (localStorage) */
(function (AL) {
  'use strict';
  const KEY = 'cs2aimlab.data.v1';
  const MAX_SESSIONS = 3000;
  const MAX_REACTIONS = 5000;
  const MODES = ['aim', 'flick', 'spray', 'reaction'];

  function blank() { return { version: 1, sessions: [], reactions: [] }; }

  function normalize(d) {
    if (!d || typeof d !== 'object' || !Array.isArray(d.sessions)) return null;
    const out = blank();
    out.sessions = d.sessions.filter((s) => s && MODES.includes(s.mode) && typeof s.date === 'number');
    out.reactions = Array.isArray(d.reactions)
      ? d.reactions.filter((r) => r && typeof r.ms === 'number' && typeof r.date === 'number')
      : [];
    return out;
  }

  function load() {
    try {
      const raw = localStorage.getItem(KEY);
      if (!raw) return blank();
      return normalize(JSON.parse(raw)) || blank();
    } catch (e) {
      console.warn('[storage] не удалось прочитать данные', e);
      return blank();
    }
  }

  let data = load();

  function save() {
    try {
      localStorage.setItem(KEY, JSON.stringify(data));
      return true;
    } catch (e) {
      console.error('[storage] не удалось сохранить данные', e);
      return false;
    }
  }

  AL.Storage = {
    addSession(s) {
      s.id = AL.U.uid();
      s.date = Date.now();
      data.sessions.push(s);
      if (data.sessions.length > MAX_SESSIONS) data.sessions.splice(0, data.sessions.length - MAX_SESSIONS);
      save();
      return s;
    },
    addReactions(list) {
      const now = Date.now();
      list.forEach((ms) => data.reactions.push({ date: now, ms: Math.round(ms) }));
      if (data.reactions.length > MAX_REACTIONS) data.reactions.splice(0, data.reactions.length - MAX_REACTIONS);
      save();
    },
    sessions(mode) {
      return mode && mode !== 'all' ? data.sessions.filter((s) => s.mode === mode) : data.sessions.slice();
    },
    reactions() { return data.reactions.slice(); },
    bestReaction() {
      if (!data.reactions.length) return null;
      return data.reactions.reduce((m, r) => Math.min(m, r.ms), Infinity);
    },
    /** Лучший результат режима. Для reaction — минимальное среднее время серии. */
    bestScore(mode, difficulty) {
      const list = data.sessions.filter((s) => s.mode === mode && (!difficulty || s.difficulty === difficulty));
      if (!list.length) return null;
      if (mode === 'reaction') return Math.min(...list.map((s) => s.score));
      return Math.max(...list.map((s) => s.score));
    },
    exportJSON() { return JSON.stringify(data, null, 2); },
    importJSON(text) {
      const parsed = normalize(JSON.parse(text));
      if (!parsed) throw new Error('Файл не похож на экспорт CS2 AIM LAB');
      data = parsed;
      save();
      return data.sessions.length;
    },
    reset() { data = blank(); save(); },
  };
})(window.AL);
