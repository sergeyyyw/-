/* CS2 AIM LAB — точка входа */
(function (AL) {
  'use strict';
  const U = AL.U;

  function boot() {
    AL.Engine.init(U.$('#world'));
    AL.Engine.hudEl = U.$('#hud');
    AL.SprayStudy.init(U.$('#study-canvas'), U.$('#study-slider'), U.$('#study-info'));
    AL.Reaction.init();
    AL.Stats.init();
    AL.UI.init();
    AL.UI.show('main');
    document.body.classList.add('ready');
  }

  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', boot);
  else boot();
})(window.AL);
