/* =========================================================
   DEEPFROST — mega menu, journal, gallery, explore
   Texts are original. Photos: Unsplash (free licence).
   ========================================================= */
(function () {
  'use strict';

  function $(sel) { return document.querySelector(sel); }
  function photo(id, w) {
    return 'https://images.unsplash.com/photo-' + id + '?q=75&w=' + w + '&auto=format&fit=crop';
  }
  function el(tag, cls, text) {
    var node = document.createElement(tag);
    if (cls) node.className = cls;
    if (text) node.textContent = text;
    return node;
  }

  var JOURNAL = [
    {
      tag: 'Sky', title: 'Why the aurora is mostly green', img: '1767076375923-afcbc92bc5a3',
      lead: 'The colour overhead is oxygen, glowing a hundred kilometres up.',
      body: [
        'Charged particles from the Sun are steered by Earth’s magnetic field towards the poles. When they strike gas high in the atmosphere, the gas gives off light.',
        'The familiar green comes from oxygen, roughly 100–300 km above you. Rarer reds come from oxygen higher still, and violet edges from nitrogen.',
        'Up here the season runs from about September to March. What you need is darkness, a clear sky and patience.'
      ]
    },
    {
      tag: 'Wildlife', title: 'Reindeer eyes change colour', img: '1741217758931-55ae63c6b5a2',
      lead: 'Golden in summer, deep blue through the dark season.',
      body: [
        'Behind a reindeer’s retina is a mirror-like layer that bounces light back for a second chance at being seen.',
        'In summer it looks golden. In winter it shifts to a deep blue, which helps the animal make more of the faint light of the polar months.',
        'If you meet a herd on the road, slow down and wait. They decide when the road is yours again.'
      ]
    },
    {
      tag: 'Seasons', title: 'When the sun does not set', img: '1526475742373-fb7d3f1b4b55',
      lead: 'Two months of daylight, two months of blue dusk.',
      body: [
        'At around 71° north the midnight sun lasts from about mid-May to late July. The light turns low and gold around midnight and simply carries on.',
        'The opposite arrives in winter: from roughly late November to late January the sun stays below the horizon.',
        'It is not total darkness. Around midday the snow and sky turn a soft blue for a few hours.'
      ]
    },
    {
      tag: 'Place', title: 'The end of mainland Europe', img: '1547297751-0abeba8675ea',
      lead: 'Kinnarodden, on the Nordkinn peninsula, is as far north as the continent goes.',
      body: [
        'North Cape is more famous, but it sits on an island. The northernmost point of the European mainland is Kinnarodden, at about 71° north.',
        'There is no road to it. Reaching the cliff is a long, demanding hike over stony ground.',
        'Weather changes quickly out there, so ask locally before setting off and tell someone your route.'
      ]
    },
    {
      tag: 'Sea', title: 'Fish dried by the wind', img: '1681027100047-371629c0855c',
      lead: 'Stockfish needs cold air, a wooden rack and months of waiting.',
      body: [
        'In late winter cod is hung in pairs on tall wooden racks along the northern coast. No salt is used.',
        'The air does the work: cold enough to keep the fish, not so cold that it stays frozen. By early summer it is hard, light and keeps for years.',
        'It has been traded south from Norway since the Middle Ages.'
      ]
    },
    {
      tag: 'Sea', title: 'A fjord that rarely freezes', img: '1777432047975-3f9a0edaf875',
      lead: 'A warm current keeps boats moving far above the Arctic Circle.',
      body: [
        'The North Atlantic Current carries relatively warm water up the Norwegian coast.',
        'That is why many harbours here stay open all winter, while places at the same latitude elsewhere are locked in ice.',
        'The air can still bite, especially with wind. The sea is simply kinder than the map suggests.'
      ]
    }
  ];

  var PHOTOS = [
    { id: '1632988281686-514932dff2dc', cat: 'Villages', cap: 'Red cabins under a snow peak' },
    { id: '1709361284229-4efe41926adf', cat: 'Wildlife', cap: 'Reindeer at the forest edge' },
    { id: '1520338801623-6b88fe32bbf2', cat: 'Light', cap: 'Violet dusk over the water' },
    { id: '1767076375866-8c459060722e', cat: 'Villages', cap: 'A village in the blue hour' },
    { id: '1794220686069-db71733fd13b', cat: 'Wildlife', cap: 'Orca surfacing in northern waters' },
    { id: '1767076375923-afcbc92bc5a3', cat: 'Light', cap: 'Northern lights above the harbour' },
    { id: '1710762634126-4c0e8fba44d8', cat: 'Villages', cap: 'Pink morning, still water' },
    { id: '1573920932366-2c6d3c67c756', cat: 'Wildlife', cap: 'Sled dogs ready to go' },
    { id: '1593291805141-990f40ec982d', cat: 'Light', cap: 'Low sun on the shore' },
    { id: '1560034244-228b1594f0bc', cat: 'Light', cap: 'Summer on the fjord' },
    { id: '1741217758931-55ae63c6b5a2', cat: 'Wildlife', cap: 'A pale reindeer in the mist' },
    { id: '1681027100047-371629c0855c', cat: 'Villages', cap: 'Winter harbour' }
  ];

  var EXPLORE = [
    {
      tag: 'Slow', title: 'Sauna and cold plunge', img: '1741601273990-df3fca1d2bd9',
      lead: 'Heat, steam, then the shock of the fjord.',
      body: ['Warm up properly, step out, cool down and repeat. Never swim alone in cold water, and skip the plunge if you have heart trouble.']
    },
    {
      tag: 'Winter', title: 'Dog sledding', img: '1679888669342-d37cad2050d3',
      lead: 'Quiet trails, loud and very happy dogs.',
      body: ['Local mushers run tours when the snow allows. Dress in layers: you move fast and stand still, so you feel the cold more than you expect.']
    },
    {
      tag: 'Night', title: 'Aurora watching', img: '1767076375866-8c459060722e',
      lead: 'Switch off the lights and look north.',
      body: ['Get away from lamps, give your eyes twenty minutes and keep a flask close. A forecast helps, but clear sky matters most.']
    },
    {
      tag: 'Hike', title: 'Walk to Kinnarodden', img: '1547297751-0abeba8675ea',
      lead: 'A full-day trek to the edge of the continent.',
      body: ['Best in the snow-free months. Take a map, windproof clothing and more food than you think you need. Check conditions locally first.']
    },
    {
      tag: 'Sea', title: 'Fishing from the harbour', img: '1777432047975-3f9a0edaf875',
      lead: 'Cod, pollock and a long horizon.',
      body: ['Go out with a local skipper who knows the water. Ask about the current rules for visiting anglers before you take any catch home.']
    },
    {
      tag: 'Trip', title: 'Looking for whales', img: '1794220686137-46566d5433b4',
      lead: 'In winter orcas follow the herring along the northern coast.',
      body: ['The best spots shift from year to year and are usually a journey away, further south-west. Choose operators that keep a respectful distance.']
    }
  ];

  /* ---------------- cards ---------------- */
  function buildCards(wrap, items) {
    items.forEach(function (item, i) {
      var card = el('button', 'card');
      card.type = 'button';
      var img = el('img', 'card__img');
      img.src = photo(item.img, 800);
      img.alt = '';
      img.loading = 'lazy';
      var body = el('span', 'card__body');
      body.appendChild(el('span', 'card__tag', item.tag));
      body.appendChild(el('span', 'card__title', item.title));
      body.appendChild(el('span', 'card__lead', item.lead));
      body.appendChild(el('span', 'card__more', 'Read →'));
      card.appendChild(img);
      card.appendChild(body);
      card.addEventListener('click', function () { openViewer(items, i, false); });
      wrap.appendChild(card);
    });
  }

  /* ---------------- gallery grid + filters ---------------- */
  function buildGallery() {
    var grid = $('#photoGrid');
    var bar = $('#photoFilters');
    if (!grid || !bar) return;
    var shown = PHOTOS;

    function render(cat) {
      shown = PHOTOS.filter(function (p) { return cat === 'All' || p.cat === cat; });
      grid.textContent = '';
      shown.forEach(function (p, i) {
        var b = el('button', 'shot');
        b.type = 'button';
        var img = el('img');
        img.src = photo(p.id, 700);
        img.alt = p.cap;
        img.loading = 'lazy';
        b.appendChild(img);
        b.appendChild(el('span', 'shot__cap', p.cap));
        b.addEventListener('click', function () {
          openViewer(shown.map(function (s) { return { img: s.id, title: s.cap, tag: s.cat }; }), i, true);
        });
        grid.appendChild(b);
      });
    }

    ['All', 'Villages', 'Wildlife', 'Light'].forEach(function (cat, i) {
      var chip = el('button', 'chip' + (i === 0 ? ' is-active' : ''), cat);
      chip.type = 'button';
      chip.setAttribute('aria-pressed', i === 0 ? 'true' : 'false');
      chip.addEventListener('click', function () {
        Array.prototype.forEach.call(bar.children, function (c) {
          c.classList.toggle('is-active', c === chip);
          c.setAttribute('aria-pressed', c === chip ? 'true' : 'false');
        });
        render(cat);
      });
      bar.appendChild(chip);
    });
    render('All');
  }

  /* ---------------- viewer (article reader + lightbox) ---------------- */
  var viewer = $('#viewer');
  var list = [], index = 0, lastFocus = null;

  function paint() {
    var item = list[index];
    var img = $('#viewerImg');
    img.src = photo(item.img, 1600);
    img.alt = item.title;
    $('#viewerTag').textContent = item.tag;
    $('#viewerTitle').textContent = item.title;
    var text = $('#viewerText');
    text.textContent = '';
    (item.body || []).forEach(function (para) { text.appendChild(el('p', '', para)); });
    $('#viewerCount').textContent = (index + 1) + ' / ' + list.length;
    $('.viewer__panel').scrollTop = 0;
  }
  function openViewer(items, i, isPhoto) {
    list = items;
    index = i;
    lastFocus = document.activeElement;
    viewer.classList.toggle('viewer--photo', isPhoto);
    viewer.classList.add('is-open');
    viewer.setAttribute('aria-hidden', 'false');
    document.body.style.overflow = 'hidden';
    paint();
    $('#viewerClose').focus({ preventScroll: true });
  }
  function closeViewer() {
    viewer.classList.remove('is-open');
    viewer.setAttribute('aria-hidden', 'true');
    document.body.style.overflow = '';
    if (lastFocus) lastFocus.focus({ preventScroll: true });
  }
  function step(d) {
    index = (index + d + list.length) % list.length;
    paint();
  }

  $('#viewerClose').addEventListener('click', closeViewer);
  $('#viewerPrev').addEventListener('click', function () { step(-1); });
  $('#viewerNext').addEventListener('click', function () { step(1); });
  viewer.addEventListener('click', function (e) { if (e.target === viewer) closeViewer(); });

  /* ---------------- mega menu ---------------- */
  var mega = $('#mega');
  var megaBtn = $('#megaToggle');
  function setMega(open) {
    mega.classList.toggle('is-open', open);
    mega.setAttribute('aria-hidden', open ? 'false' : 'true');
    megaBtn.setAttribute('aria-expanded', open ? 'true' : 'false');
  }
  megaBtn.addEventListener('click', function () { setMega(!mega.classList.contains('is-open')); });
  $('#megaClose').addEventListener('click', function () { setMega(false); });
  Array.prototype.forEach.call(mega.querySelectorAll('[data-nav]'), function (tile) {
    tile.addEventListener('click', function () { setMega(false); });
  });

  document.addEventListener('keydown', function (e) {
    if (viewer.classList.contains('is-open')) {
      if (e.key === 'Escape') closeViewer();
      if (e.key === 'ArrowRight') step(1);
      if (e.key === 'ArrowLeft') step(-1);
    } else if (e.key === 'Escape') {
      setMega(false);
    }
  });

  buildCards($('#journalGrid'), JOURNAL);
  buildCards($('#exploreGrid'), EXPLORE);
  buildGallery();
})();
