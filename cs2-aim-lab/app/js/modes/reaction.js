/* CS2 AIM LAB — Reaction Test: случайный сигнал, время реакции в мс, серии, история, рекорд */
(function (AL) {
  'use strict';
  const U = AL.U, A = AL.Audio, St = AL.Storage;
  const SERIES = 5;

  const R = {
    state: 'idle', attempts: [], timer: 0, signalAt: 0, gotClick: false,

    init() {
      this.area = U.$('#react-area');
      this.big = U.$('#ra-big');
      this.small = U.$('#ra-small');
      this.dots = U.$('#ra-dots');
      this.area.addEventListener('pointerdown', (e) => {
        if (e.button !== 0) return;
        e.preventDefault();
        this.input(e.timeStamp);
      });
      document.addEventListener('keydown', (e) => {
        if (AL.UI.current !== 'reaction' || e.repeat) return;
        if (e.code === 'Space' || e.code === 'Enter') {
          e.preventDefault();
          this.input(e.timeStamp);
        }
      });
    },

    enter() {
      this.reset();
      this.renderSide();
    },

    leave() {
      clearTimeout(this.timer);
      this.state = 'idle';
    },

    reset() {
      clearTimeout(this.timer);
      this.attempts = [];
      this.setView('idle', 'Нажмите, чтобы начать', `Серия из ${SERIES} попыток. Когда экран станет зелёным — кликните мышью или нажмите ПРОБЕЛ.`);
      this.renderDots();
    },

    setView(cls, big, small) {
      this.area.className = `react-area ${cls}`;
      this.big.textContent = big;
      this.small.textContent = small || '';
    },

    renderDots() {
      let html = '';
      for (let i = 0; i < SERIES; i++) {
        const v = this.attempts[i];
        html += `<span class="ra-dot ${v !== undefined ? 'done' : ''}">${v !== undefined ? Math.round(v) : i + 1}</span>`;
      }
      this.dots.innerHTML = html;
    },

    startWait() {
      clearTimeout(this.timer);
      this.state = 'waiting';
      this.gotClick = false;
      this.setView('waiting', 'Ждите…', 'Не кликайте раньше времени');
      const delay = U.rand(1400, 4200);
      this.timer = setTimeout(() => {
        this.state = 'signal';
        this.signalAt = performance.now();
        this.setView('signal', 'ЖМИ!', '');
        // уточняем момент сигнала — начало кадра, в котором зелёный экран будет нарисован
        requestAnimationFrame(() => { if (!this.gotClick) this.signalAt = performance.now(); });
      }, delay);
    },

    input(ts) {
      AL.Audio.unlock();
      switch (this.state) {
        case 'idle':
        case 'done':
          this.attempts = [];
          this.renderDots();
          this.startWait();
          break;
        case 'waiting':
          clearTimeout(this.timer);
          this.state = 'early';
          A.play('error');
          this.setView('early', 'Слишком рано!', 'Попытка не засчитана. Кликните, чтобы повторить.');
          break;
        case 'early':
        case 'shown':
          this.startWait();
          break;
        case 'signal': {
          this.gotClick = true;
          const ms = Math.max(0, (ts || performance.now()) - this.signalAt);
          this.attempts.push(ms);
          this.renderDots();
          A.play('hit');
          if (this.attempts.length >= SERIES) this.finishSeries();
          else {
            this.state = 'shown';
            this.setView('shown', `${Math.round(ms)} мс`, `Попытка ${this.attempts.length} из ${SERIES}. Кликните для следующей.`);
          }
          break;
        }
        default:
          break;
      }
    },

    finishSeries() {
      const list = this.attempts.slice();
      const avg = U.avg(list), best = Math.min(...list);
      const prevBest = St.bestReaction();
      St.addReactions(list);
      St.addSession({
        mode: 'reaction', difficulty: null, label: `${SERIES} попыток`,
        score: Math.round(avg), hits: null, misses: null, shots: null, accuracy: null,
        duration: Math.round(list.reduce((a, b) => a + b, 0)) / 1000,
        details: { best: Math.round(best), attempts: list.map(Math.round) },
      });
      const record = prevBest === null || best < prevBest;
      this.state = 'done';
      A.play('finish');
      this.setView('done', `Среднее: ${Math.round(avg)} мс`,
        `Лучшая попытка: ${Math.round(best)} мс.${record ? ' НОВЫЙ ЛИЧНЫЙ РЕКОРД!' : ''} Кликните, чтобы пройти ещё серию.`);
      if (record) this.area.classList.add('record');
      this.renderSide();
    },

    renderSide() {
      const best = St.bestReaction();
      U.$('#ra-best').textContent = best !== null ? `${best} мс` : '—';
      const series = St.sessions('reaction');
      const last10 = series.slice(-10);
      U.$('#ra-avg').textContent = last10.length ? `${Math.round(U.avg(last10.map((s) => s.score)))} мс` : '—';
      U.$('#ra-count').textContent = String(St.reactions().length);
      const hist = series.slice(-12).reverse();
      U.$('#ra-history').innerHTML = hist.length
        ? hist.map((s) => `<li><span>${U.fmtShortDate(s.date)}</span><b>${s.score} мс</b><small>лучшая ${s.details.best} мс</small></li>`).join('')
        : '<li class="empty">Пока нет результатов</li>';
    },
  };

  AL.Reaction = R;
})(window.AL);
