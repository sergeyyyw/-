/* CS2 AIM LAB — звуки, синтезированные через WebAudio (без файлов и интернета) */
(function (AL) {
  'use strict';
  let ctx = null, master = null, noiseBuf = null;

  function ensure() {
    if (!ctx) {
      const AC = window.AudioContext || window.webkitAudioContext;
      if (!AC) return null;
      ctx = new AC();
      master = ctx.createGain();
      master.connect(ctx.destination);
    }
    if (ctx.state === 'suspended') ctx.resume();
    master.gain.value = AL.Settings.get('volume');
    return ctx;
  }

  function noise() {
    if (!noiseBuf) {
      const len = Math.floor(ctx.sampleRate * 0.5);
      noiseBuf = ctx.createBuffer(1, len, ctx.sampleRate);
      const d = noiseBuf.getChannelData(0);
      for (let i = 0; i < len; i++) d[i] = Math.random() * 2 - 1;
    }
    return noiseBuf;
  }

  function env(gainNode, t, peak, attack, decay) {
    const g = gainNode.gain;
    g.setValueAtTime(0.0001, t);
    g.exponentialRampToValueAtTime(peak, t + attack);
    g.exponentialRampToValueAtTime(0.0001, t + attack + decay);
  }

  function tone(type, f0, f1, t, dur, peak) {
    const o = ctx.createOscillator(), g = ctx.createGain();
    o.type = type;
    o.frequency.setValueAtTime(f0, t);
    if (f1 !== f0) o.frequency.exponentialRampToValueAtTime(f1, t + dur);
    env(g, t, peak, 0.004, dur);
    o.connect(g).connect(master);
    o.start(t);
    o.stop(t + dur + 0.05);
  }

  function burst(t, dur, freq, q, peak) {
    const s = ctx.createBufferSource(), f = ctx.createBiquadFilter(), g = ctx.createGain();
    s.buffer = noise();
    f.type = 'bandpass'; f.frequency.value = freq; f.Q.value = q;
    env(g, t, peak, 0.002, dur);
    s.connect(f).connect(g).connect(master);
    s.start(t, Math.random() * 0.3);
    s.stop(t + dur + 0.05);
  }

  const SOUNDS = {
    shot(t) { burst(t, 0.07, 2400, 0.8, 0.35); tone('sine', 160, 60, t, 0.06, 0.25); },
    rifle(t) { burst(t, 0.09, 1600, 0.7, 0.45); tone('sine', 120, 45, t, 0.08, 0.35); },
    hit(t) { tone('sine', 1500, 1500, t, 0.07, 0.25); tone('triangle', 2250, 2250, t + 0.01, 0.06, 0.12); },
    miss(t) { tone('sine', 240, 140, t, 0.05, 0.12); },
    expire(t) { tone('square', 200, 120, t, 0.12, 0.06); },
    beep(t) { tone('sine', 660, 660, t, 0.12, 0.25); },
    go(t) { tone('sine', 990, 990, t, 0.22, 0.3); },
    error(t) { tone('square', 150, 110, t, 0.18, 0.1); },
    good(t) { tone('sine', 880, 880, t, 0.08, 0.2); tone('sine', 1320, 1320, t + 0.08, 0.1, 0.2); },
    reload(t) { burst(t, 0.03, 3000, 2, 0.15); burst(t + 0.18, 0.04, 2200, 2, 0.15); },
    finish(t) { [660, 830, 990].forEach((f, i) => tone('sine', f, f, t + i * 0.09, 0.18, 0.22)); },
    click(t) { tone('sine', 1100, 900, t, 0.03, 0.08); },
  };

  AL.Audio = {
    unlock() { if (AL.Settings.get('sound')) ensure(); },
    play(name) {
      if (!AL.Settings.get('sound') || !SOUNDS[name]) return;
      const c = ensure();
      if (!c) return;
      try { SOUNDS[name](c.currentTime + 0.001); } catch (e) { /* звук не критичен */ }
    },
  };

  AL.Settings.onChange((k) => {
    if (ctx && master && (k === 'volume' || k === null)) master.gain.value = AL.Settings.get('volume');
  });
})(window.AL);
