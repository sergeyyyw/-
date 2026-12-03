/* CS2 AIM LAB — навигация по экранам, настройки режимов, настройки приложения, результаты */
(function (AL) {
  'use strict';
  const U = AL.U, S = AL.Settings, St = AL.Storage, E = AL.Engine, A = AL.Audio;
  const SETUP_KEY = 'cs2aimlab.setup.v1';
  const SETUP_MODES = ['aim', 'flick', 'spray'];

  const UI = { current: null, lastMode: null };

  let setup = {};
  try { setup = JSON.parse(localStorage.getItem(SETUP_KEY)) || {}; } catch (e) { setup = {}; }
  const saveSetup = () => { try { localStorage.setItem(SETUP_KEY, JSON.stringify(setup)); } catch (e) { /* ignore */ } };

  /* ---------- экраны ---------- */
  UI.show = function (name) {
    const prev = UI.current;
    if (prev === 'reaction' && name !== 'reaction') AL.Reaction.leave();
    if (prev === 'spray' && name !== 'spray') AL.SprayStudy.deactivate();
    if (name !== 'game' && name !== 'results' && E.state !== 'idle') E.quit();

    U.$$('.screen').forEach((s) => s.classList.toggle('active', s.dataset.screen === name));
    UI.current = name;
    document.body.dataset.screen = name;
    E.renderBackground = name !== 'reaction';

    if (name === 'main') renderMain();
    if (SETUP_MODES.includes(name)) { applySetup(name); renderRecords(name); }
    if (name === 'spray') { AL.SprayStudy.setWeapon(readOpts('spray').weapon); AL.SprayStudy.activate(); }
    if (name === 'stats') AL.Stats.render();
    if (name === 'settings') syncSettings();
    if (name === 'reaction') AL.Reaction.enter();
  };

  /* ---------- настройки режима ---------- */
  const optsRoot = (mode) => U.$(`.setup-opts[data-mode="${mode}"]`);

  function readOpts(mode) {
    const root = optsRoot(mode), o = {};
    U.$$('.seg[data-opt]', root).forEach((seg) => {
      const on = seg.querySelector('button.on') || seg.querySelector('button');
      o[seg.dataset.opt] = on.dataset.val;
    });
    U.$$('input[data-opt]', root).forEach((inp) => { o[inp.dataset.opt] = inp.value; });
    return o;
  }

  function applySetup(mode) {
    const root = optsRoot(mode), o = setup[mode] || {};
    U.$$('.seg[data-opt]', root).forEach((seg) => {
      const v = o[seg.dataset.opt];
      if (v === undefined || !seg.querySelector(`button[data-val="${v}"]`)) return;
      seg.querySelectorAll('button').forEach((b) => b.classList.toggle('on', b.dataset.val === v));
    });
    U.$$('input[data-opt]', root).forEach((inp) => { if (o[inp.dataset.opt] !== undefined) inp.value = o[inp.dataset.opt]; });
    refreshSetup(mode);
  }

  function refreshSetup(mode) {
    const root = optsRoot(mode), o = readOpts(mode);
    U.$$('output[data-for]', root).forEach((out) => {
      const v = o[out.dataset.for];
      if (out.dataset.for === 'life') out.textContent = Number(v) === 0 ? 'без ограничения' : `${v} мс`;
      else if (out.dataset.for === 'size') out.textContent = `${Number(v).toFixed(2)} м`;
      else out.textContent = v;
    });
    U.$$('[data-show-when]', root).forEach((el) => {
      const [k, v] = el.dataset.showWhen.split('=');
      el.classList.toggle('hidden', o[k] !== v);
    });
  }

  function onSetupChange(mode) {
    refreshSetup(mode);
    const prevWeapon = setup.spray && setup.spray.weapon;
    setup[mode] = readOpts(mode);
    saveSetup();
    if (mode === 'spray' && setup.spray.weapon !== prevWeapon) AL.SprayStudy.setWeapon(setup.spray.weapon);
    renderRecords(mode);
  }

  function renderRecords(mode) {
    const el = U.$(`[data-records="${mode}"]`);
    if (!el) return;
    const o = readOpts(mode);
    const list = St.sessions(mode);
    const bestDiff = St.bestScore(mode, o.difficulty);
    const bestAll = St.bestScore(mode);
    const last = list.slice(-10);
    const acc = last.length ? `${U.round1(U.avg(last.map((s) => s.accuracy || 0)))}%` : '—';
    el.innerHTML = [
      [`Рекорд (${AL.DIFF_NAMES[o.difficulty] || '—'})`, bestDiff !== null ? bestDiff : '—'],
      ['Рекорд (все уровни)', bestAll !== null ? bestAll : '—'],
      ['Тренировок', list.length],
      ['Точность (последние 10)', acc],
    ].map(([a, b]) => `<div class="rec"><span>${U.esc(a)}</span><b>${U.esc(b)}</b></div>`).join('');
  }

  UI.startMode = function (mode) {
    A.unlock();
    applyFullscreen();
    const opts = readOpts(mode);
    setup[mode] = opts;
    saveSetup();
    UI.lastMode = mode;
    UI.show('game');
    U.$('#go-title').textContent = AL.MODE_NAMES[mode];
    const hints = {
      aim: 'Уничтожайте мишени как можно быстрее и точнее.',
      flick: 'Резко наводитесь на каждую новую мишень и стреляйте.',
      spray: 'Наведитесь на центр мишени, зажмите ЛКМ и тяните мышь против отдачи.',
    };
    U.$('#go-sub').textContent = hints[mode];
    E.startSession(AL.Modes[mode], opts);
  };

  /* ---------- результаты ---------- */
  function showResults(res, record) {
    const s = res.session;
    U.$('#res-mode').textContent = `${AL.MODE_NAMES[s.mode]} · ${s.label}`;
    U.$('#res-score-label').textContent = res.scoreLabel;
    U.$('#res-badge').classList.toggle('show', record);
    U.$('#res-grid').innerHTML = res.summary.map((it) => `<div class="res-item"><span>${U.esc(it.label)}</span><b>${U.esc(it.value)}</b></div>`).join('');
    UI.show('results');
    const el = U.$('#res-score'), target = s.score, t0 = performance.now();
    const step = (ts) => {
      const k = Math.min(1, (ts - t0) / 900);
      el.textContent = Math.round(target * (1 - Math.pow(1 - k, 3)));
      if (k < 1 && UI.current === 'results') requestAnimationFrame(step);
    };
    requestAnimationFrame(step);
  }

  /* ---------- главное меню ---------- */
  function renderMain() {
    const all = St.sessions();
    const withAcc = all.filter((s) => typeof s.accuracy === 'number').slice(-20);
    const best = St.bestReaction();
    const hits = all.reduce((a, s) => a + (s.hits || 0), 0);
    U.$('#main-kpis').innerHTML = [
      ['Лучшая реакция', best !== null ? `${best} мс` : '—'],
      ['Средняя точность', withAcc.length ? `${U.round1(U.avg(withAcc.map((s) => s.accuracy)))}%` : '—'],
      ['Тренировок', all.length],
      ['Попаданий', hits.toLocaleString('ru-RU')],
    ].map(([a, b]) => `<div class="kpi"><span>${a}</span><b>${b}</b></div>`).join('');

    const recent = all.slice(-5).reverse();
    U.$('#main-recent').innerHTML = recent.length
      ? recent.map((s) => `<div class="recent-row"><span class="chip chip-${s.mode}">${AL.MODE_NAMES[s.mode]}</span>`
        + `<span class="muted">${U.fmtShortDate(s.date)}</span><b>${s.mode === 'reaction' ? s.score + ' мс' : s.score}</b></div>`).join('')
      : '<div class="muted empty">Тренировок пока нет. Выберите режим слева.</div>';

    const sens = S.get('sensitivity'), dpi = S.get('dpi');
    U.$('#main-sens').innerHTML = `<div><span>Чувствительность</span><b>${sens}</b></div><div><span>DPI</span><b>${dpi}</b></div>`
      + `<div><span>eDPI</span><b>${Math.round(sens * dpi)}</b></div><div><span>см / 360°</span><b>${S.cm360().toFixed(1)}</b></div>`;
  }

  /* ---------- настройки приложения ---------- */
  function fmtSetting(k, v) {
    if (k === 'volume') return `${Math.round(v * 100)}%`;
    if (k === 'spawnSpeed') return `×${v.toFixed(2)}`;
    if (k === 'sensitivity') return v.toFixed(2);
    return String(v);
  }

  function syncSettings() {
    U.$$('[data-setting]').forEach((inp) => {
      const v = S.get(inp.dataset.setting);
      if (inp.type === 'checkbox') { inp.checked = v; return; }
      if (inp.type === 'number' && document.activeElement === inp) return;
      if (String(inp.value) !== String(v)) inp.value = v;
    });
    U.$$('output[data-setting-out]').forEach((o) => { o.textContent = fmtSetting(o.dataset.settingOut, S.get(o.dataset.settingOut)); });
    U.$('#cm360').textContent = `${S.cm360().toFixed(1)} см / 360° · eDPI ${Math.round(S.get('sensitivity') * S.get('dpi'))}`;
    U.$$('[data-color]').forEach((b) => b.classList.toggle('on', b.dataset.color === S.get('crosshairColor')));
    drawCrosshairPreview();
  }

  function drawCrosshairPreview() {
    const c = U.$('#xhair-preview');
    const rect = c.getBoundingClientRect();
    if (rect.width < 10) return;
    const dpr = Math.min(window.devicePixelRatio || 1, 2);
    c.width = Math.round(rect.width * dpr);
    c.height = Math.round(rect.height * dpr);
    const ctx = c.getContext('2d');
    const g = ctx.createLinearGradient(0, 0, 0, c.height);
    g.addColorStop(0, '#2a2d33'); g.addColorStop(0.55, '#1b1d21'); g.addColorStop(0.56, '#131417'); g.addColorStop(1, '#0d0e10');
    ctx.fillStyle = g;
    ctx.fillRect(0, 0, c.width, c.height);
    ctx.strokeStyle = 'rgba(255,255,255,0.05)';
    ctx.beginPath();
    for (let x = 0; x < c.width; x += 24 * dpr) { ctx.moveTo(x, 0); ctx.lineTo(x, c.height); }
    ctx.stroke();
    E.drawCrosshair(ctx, c.width / 2, c.height / 2, dpr * 1.5);
  }

  function applyFullscreen() {
    const want = S.get('fullscreen'), fs = !!document.fullscreenElement;
    try {
      if (want && !fs) document.documentElement.requestFullscreen({ navigationUI: 'hide' }).catch(() => {});
      else if (!want && fs) document.exitFullscreen().catch(() => {});
    } catch (e) { /* без полноэкранного режима */ }
  }
  UI.applyFullscreen = applyFullscreen;

  function bindSettings() {
    U.$$('[data-setting]').forEach((inp) => {
      const key = inp.dataset.setting;
      inp.addEventListener(inp.type === 'checkbox' || inp.type === 'color' ? 'change' : 'input', () => {
        S.set(key, inp.type === 'checkbox' ? inp.checked : inp.value);
      });
      if (inp.type === 'color') inp.addEventListener('input', () => S.set(key, inp.value));
      if (inp.type === 'number') inp.addEventListener('blur', syncSettings);
    });
    U.$$('[data-color]').forEach((b) => b.addEventListener('click', () => { S.set('crosshairColor', b.dataset.color); A.play('click'); }));
    S.onChange((k) => {
      if (UI.current === 'settings') syncSettings();
      if (k === 'fullscreen') applyFullscreen();
    });
    U.$('#btn-sound-test').addEventListener('click', () => { A.unlock(); A.play('hit'); setTimeout(() => A.play('rifle'), 180); });
    U.$('#btn-settings-reset').addEventListener('click', () => UI.confirm('Сбросить настройки?', 'Все параметры вернутся к значениям по умолчанию. Статистика не изменится.', 'Сбросить', () => { S.reset(); UI.toast('Настройки сброшены'); }));
  }

  /* ---------- модальное окно и уведомления ---------- */
  let modalOk = null;
  UI.confirm = function (title, text, okLabel, onOk) {
    U.$('#modal-title').textContent = title;
    U.$('#modal-text').textContent = text;
    U.$('#modal-ok').textContent = okLabel || 'OK';
    modalOk = onOk;
    U.$('#modal').classList.add('show');
  };
  function closeModal() { U.$('#modal').classList.remove('show'); modalOk = null; }

  let toastTimer = 0;
  UI.toast = function (text, ms) {
    const t = U.$('#toast');
    t.textContent = text;
    t.classList.add('show');
    clearTimeout(toastTimer);
    toastTimer = setTimeout(() => t.classList.remove('show'), ms || 2600);
  };

  /* ---------- статистика: экспорт/импорт/сброс ---------- */
  function bindStatsActions() {
    U.$('#btn-export').addEventListener('click', () => {
      const blob = new Blob([St.exportJSON()], { type: 'application/json' });
      const a = document.createElement('a');
      const d = new Date();
      a.href = URL.createObjectURL(blob);
      a.download = `cs2-aim-lab-stats-${d.getFullYear()}-${U.pad(d.getMonth() + 1)}-${U.pad(d.getDate())}.json`;
      document.body.appendChild(a);
      a.click();
      a.remove();
      setTimeout(() => URL.revokeObjectURL(a.href), 2000);
      UI.toast('Файл статистики сохранён в папку «Загрузки»');
    });
    U.$('#file-import').addEventListener('change', (e) => {
      const file = e.target.files && e.target.files[0];
      if (!file) return;
      const reader = new FileReader();
      reader.onload = () => {
        UI.confirm('Импортировать статистику?', 'Текущая статистика будет заменена данными из файла.', 'Импортировать', () => {
          try {
            const n = St.importJSON(String(reader.result));
            UI.toast(`Импортировано тренировок: ${n}`);
            AL.Stats.render();
          } catch (err) {
            UI.toast(`Ошибка импорта: ${err.message}`, 4000);
          }
        });
      };
      reader.readAsText(file);
      e.target.value = '';
    });
    U.$('#btn-reset').addEventListener('click', () => UI.confirm('Сбросить всю статистику?', 'История тренировок, рекорды и результаты теста реакции будут удалены без возможности восстановления. Сначала можно сделать экспорт.', 'Удалить всё', () => {
      St.reset();
      AL.Stats.render();
      UI.toast('Статистика очищена');
    }));
  }

  /* ---------- инициализация ---------- */
  UI.init = function () {
    U.$$('[data-go]').forEach((b) => b.addEventListener('click', () => { A.play('click'); UI.show(b.dataset.go); }));
    U.$$('[data-start]').forEach((b) => b.addEventListener('click', () => UI.startMode(b.dataset.start)));

    U.$$('.setup-opts').forEach((root) => {
      const mode = root.dataset.mode;
      root.addEventListener('click', (e) => {
        const b = e.target.closest('.seg button');
        if (!b) return;
        b.parentElement.querySelectorAll('button').forEach((x) => x.classList.toggle('on', x === b));
        A.play('click');
        onSetupChange(mode);
      });
      root.addEventListener('input', (e) => { if (e.target.matches('input[data-opt]')) onSetupChange(mode); });
    });

    // изучение паттерна
    U.$('#study-play').addEventListener('click', () => { A.play('click'); AL.SprayStudy.play(); });
    U.$('#study-comp').addEventListener('change', (e) => { AL.SprayStudy.showComp = e.target.checked; AL.SprayStudy.draw(); });
    U.$('#study-nums').addEventListener('change', (e) => { AL.SprayStudy.showNums = e.target.checked; AL.SprayStudy.draw(); });

    // игровой оверлей
    E.hooks.onState = (s) => { U.$('#game-overlay').dataset.state = s; };
    E.hooks.onFinish = (res) => {
      const s = res.session;
      const prev = St.bestScore(s.mode, s.difficulty);
      St.addSession(s);
      showResults(res, prev === null ? s.score > 0 : s.score > prev);
    };
    E.hooks.onLockError = () => UI.toast('Не удалось захватить мышь. Подождите секунду и кликните ещё раз.');
    U.$('#game-overlay').addEventListener('click', (e) => {
      if (E.state === 'ready' && !e.target.closest('button')) { A.unlock(); E.lock(); }
    });
    U.$('#btn-resume').addEventListener('click', () => { applyFullscreen(); E.lock(); });
    U.$('#btn-restart').addEventListener('click', () => { E.restart(); applyFullscreen(); E.lock(); });
    U.$('#btn-quit').addEventListener('click', () => UI.show(UI.lastMode || 'main'));

    U.$('#res-again').addEventListener('click', () => UI.startMode(UI.lastMode));
    U.$('#res-setup').addEventListener('click', () => UI.show(UI.lastMode));
    U.$('#res-menu').addEventListener('click', () => UI.show('main'));

    U.$('#modal-ok').addEventListener('click', () => { const f = modalOk; closeModal(); if (f) f(); });
    U.$('#modal-cancel').addEventListener('click', closeModal);

    U.$('#btn-exit').addEventListener('click', () => UI.confirm('Выйти из CS2 AIM LAB?', 'Статистика и настройки уже сохранены.', 'Выйти', () => {
      window.close();
      setTimeout(() => UI.toast('Закройте окно сочетанием Alt+F4'), 300);
    }));

    bindSettings();
    bindStatsActions();

    document.addEventListener('keydown', (e) => {
      if (e.code === 'Escape') {
        if (U.$('#modal').classList.contains('show')) { closeModal(); return; }
        if (['aim', 'flick', 'spray', 'stats', 'settings', 'reaction'].includes(UI.current)) UI.show('main');
        else if (UI.current === 'results') UI.show(UI.lastMode || 'main');
      } else if (e.code === 'KeyR') {
        if (UI.current === 'game' && E.locked && (E.state === 'running' || E.state === 'countdown')) E.restart();
        else if (UI.current === 'results' && UI.lastMode) UI.startMode(UI.lastMode);
      }
    });
    document.addEventListener('contextmenu', (e) => e.preventDefault());
    // полноэкранный режим можно включить только по действию пользователя
    document.addEventListener('pointerdown', () => { A.unlock(); applyFullscreen(); }, { once: true });
    window.addEventListener('resize', () => { if (UI.current === 'settings') drawCrosshairPreview(); });
  };

  AL.UI = UI;
})(window.AL);
