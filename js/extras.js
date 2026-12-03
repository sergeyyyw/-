/* =========================================================
   DEEPFROST — side rail, side animations, 3D house
   ========================================================= */
(function () {
  'use strict';

  var reduceMotion = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
  function $(sel) { return document.querySelector(sel); }
  function all(sel) { return Array.prototype.slice.call(document.querySelectorAll(sel)); }

  /* ---------------------------------------------------------
     SIDE RAIL
  --------------------------------------------------------- */
  (function rail() {
    var nav = $('#rail');
    if (!nav) return;
    var stops = [
      ['hero', 'Home'], ['house', 'The house'], ['model', '3D house'], ['journal', 'Journal'],
      ['photos', 'Gallery'], ['explore', 'Explore'], ['contact', 'Enquire']
    ].filter(function (s) { return document.getElementById(s[0]); });
    var sections = stops.map(function (s) { return document.getElementById(s[0]); });
    var n = stops.length - 1;

    var fill = document.createElement('span');
    fill.className = 'rail__fill';
    var orb = document.createElement('span');
    orb.className = 'rail__orb';
    nav.appendChild(fill);
    stops.forEach(function (s, i) {
      var b = document.createElement('button');
      b.type = 'button';
      b.className = 'rail__stop';
      b.setAttribute('aria-label', s[1]);
      b.style.top = 'calc(9px + (100% - 18px) * ' + (i / n) + ')';
      var label = document.createElement('span');
      label.className = 'rail__label';
      label.textContent = s[1];
      b.appendChild(label);
      b.addEventListener('click', function () {
        sections[i].scrollIntoView({ behavior: reduceMotion ? 'auto' : 'smooth' });
      });
      nav.appendChild(b);
    });
    nav.appendChild(orb);

    /* progress is measured between section tops, so the orb lines up with the dots */
    function target() {
      var y = window.scrollY;
      var maxY = document.documentElement.scrollHeight - window.innerHeight;
      if (y >= maxY - 2) return 1;
      for (var i = n - 1; i >= 0; i--) {
        var a = sections[i].offsetTop, b = sections[i + 1].offsetTop;
        if (y >= a) return (i + Math.min(1, (y - a) / (b - a || 1))) / n;
      }
      return 0;
    }
    var shown = 0, raf = null;
    function paint() {
      var to = target();
      shown += (to - shown) * (reduceMotion ? 1 : 0.16);
      if (Math.abs(to - shown) < 0.001) shown = to;
      fill.style.transform = 'scaleY(' + shown + ')';
      orb.style.transform = 'translateY(' + shown * (nav.clientHeight - 18) + 'px)';
      raf = shown === to ? null : requestAnimationFrame(paint);
    }
    function kick() { if (!raf) raf = requestAnimationFrame(paint); }
    window.addEventListener('scroll', kick, { passive: true });
    window.addEventListener('resize', kick);
    kick();
  })();

  /* ---------------------------------------------------------
     CRYSTALS drifting down both sides, moving with the scroll
  --------------------------------------------------------- */
  (function drift() {
    var wrap = $('#drift');
    if (!wrap || reduceMotion) return;
    var svg = '<svg class="drift__flake" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="0.9" stroke-linecap="round">' +
      '<path d="M12 2v20M3.3 7l17.4 10M20.7 7 3.3 17M12 6l-2.5-2.5M12 6l2.5-2.5M12 18l-2.5 2.5M12 18l2.5 2.5"/></svg>';
    var slots = [];
    for (var i = 0; i < 10; i++) {
      var s = document.createElement('div');
      var size = 22 + (i * 17) % 46;
      s.className = 'drift__slot';
      s.style.width = size + 'px';
      s.style[i % 2 ? 'right' : 'left'] = (i % 2 ? 1 + (i * 7) % 4 : 3 + (i * 5) % 3) + '%';
      s.innerHTML = svg; /* constant markup defined above */
      s.firstChild.style.animationDelay = -i * 1.7 + 's';
      s.firstChild.style.animationDuration = 11 + (i % 4) * 3 + 's';
      wrap.appendChild(s);
      slots.push({ el: s, base: (i * 137) % 100, speed: 0.12 + (i % 5) * 0.07 });
    }
    var queued = false;
    function place() {
      queued = false;
      var h = window.innerHeight + 120;
      slots.forEach(function (o) {
        var y = (o.base / 100 * h + window.scrollY * o.speed) % h - 60;
        o.el.style.transform = 'translate3d(0,' + y + 'px,0)';
      });
    }
    function kick() { if (!queued) { queued = true; requestAnimationFrame(place); } }
    window.addEventListener('scroll', kick, { passive: true });
    window.addEventListener('resize', kick);
    place();
  })();

  /* ---------------------------------------------------------
     CONTENT sliding in from the sides
  --------------------------------------------------------- */
  (function reveals() {
    if (reduceMotion || !('IntersectionObserver' in window)) return;
    var io = new IntersectionObserver(function (entries) {
      entries.forEach(function (e) {
        if (!e.isIntersecting) return;
        var node = e.target;
        io.unobserve(node);
        node.classList.add('is-in');
        /* drop the helper classes afterwards so hover effects work again */
        setTimeout(function () {
          node.classList.remove('fx', 'fx--l', 'fx--r', 'is-in');
          node.style.transitionDelay = '';
        }, 1300);
      });
    }, { threshold: 0.12 });

    function prepare(nodes) {
      nodes.forEach(function (node, i) {
        node.classList.add('fx', i % 2 ? 'fx--r' : 'fx--l');
        node.style.transitionDelay = (i % 4) * 0.07 + 's';
        io.observe(node);
      });
    }
    prepare(all('.page > .section-eyebrow, .page > .page__title'));
    prepare(all('.card'));
    prepare(all('.shot'));
    prepare(all('.model__stage'));
    var grid = $('#photoGrid');
    if (grid) new MutationObserver(function () { prepare(all('.shot:not(.fx)')); }).observe(grid, { childList: true });
  })();

  /* ---------------------------------------------------------
     3D HOUSE on a snowy relief (three.js)
  --------------------------------------------------------- */
  (function model() {
    var stage = $('#modelStage');
    if (!stage) return;
    var THREE = window.THREE, renderer;
    try {
      renderer = new THREE.WebGLRenderer({ antialias: true, alpha: true });
    } catch (err) {
      $('#modelFallback').hidden = false;
      $('.model__tools').style.display = 'none';
      return;
    }
    renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, 1.5));
    renderer.shadowMap.enabled = true;
    renderer.shadowMap.autoUpdate = false; /* the scene geometry never moves */
    renderer.shadowMap.needsUpdate = true;
    stage.insertBefore(renderer.domElement, stage.firstChild);

    var scene = new THREE.Scene();
    scene.background = new THREE.Color(0x0a1726); /* opaque sky, so nothing behind the canvas shows through */
    scene.fog = new THREE.Fog(0x0b1a2c, 28, 60);
    var camera = new THREE.PerspectiveCamera(36, 1, 0.1, 120);

    scene.add(new THREE.HemisphereLight(0xbcd8ff, 0x1a2230, 0.55));
    var moon = new THREE.DirectionalLight(0xd6e8ff, 0.6);
    moon.position.set(-8, 14, 9);
    moon.castShadow = true;
    moon.shadow.mapSize.set(1024, 1024);
    var sc = moon.shadow.camera;
    sc.left = sc.bottom = -16; sc.right = sc.top = 16;
    scene.add(moon);

    function mat(color, extra) {
      var o = { color: color, flatShading: true, roughness: 0.92, metalness: 0 };
      for (var k in extra) o[k] = extra[k];
      return new THREE.MeshStandardMaterial(o);
    }
    var timber = mat(0x15171b), seam = mat(0x2b2f36), snow = mat(0xd3e2f0), wood = mat(0x8a6446),
      stone = mat(0x4a515c), pine = mat(0x1d3a33);
    var glow = mat(0xffd9a0, { emissive: 0xffb257, emissiveIntensity: 0.95 });
    var plaster = mat(0xd9c3a1, { roughness: 0.88 }), rugMat = mat(0x8c3f36, { roughness: 0.95 });

    function add(geo, material, x, y, z, parent) {
      var m = new THREE.Mesh(geo, material);
      m.position.set(x, y, z);
      m.castShadow = true;
      m.receiveShadow = true;
      (parent || scene).add(m);
      return m;
    }
    function box(w, h, d, material, x, y, z, parent) {
      return add(new THREE.BoxGeometry(w, h, d), material, x, y, z, parent);
    }

    /* ---- relief: flat rock for the house, slopes into the fjord, peaks behind ---- */
    function smooth(a, b, v) {
      var t = Math.max(0, Math.min(1, (v - a) / (b - a)));
      return t * t * (3 - 2 * t);
    }
    function height(x, z) {
      var rough = Math.sin(x * 1.3 + z * 0.7) * 0.28 + Math.sin(x * 0.55 - z * 1.7) * 0.22 + Math.sin(x * 2.9 + z * 2.3) * 0.1;
      var d = Math.sqrt(x * x * 0.8 + z * z * 1.25);
      var island = 1 - smooth(4.6, 8.2, d + rough * 1.5);
      var y = -0.9 + island * 1.9 + rough * smooth(3.2, 5.5, d);
      function peak(px, pz, r, top) {
        var q = Math.max(0, 1 - Math.hypot(x - px, z - pz) / r);
        return q > 0 ? Math.pow(q, 1.3) * top + rough * q * 1.6 - 0.4 : -9;
      }
      return Math.max(y, peak(-9, -12, 8, 8), peak(3, -15, 9, 10), peak(12, -9, 6, 5.5));
    }
    var land = new THREE.PlaneGeometry(44, 44, 80, 80);
    land.rotateX(-Math.PI / 2);
    var pos = land.attributes.position;
    for (var i = 0; i < pos.count; i++) pos.setY(i, height(pos.getX(i), pos.getZ(i)));
    land = land.toNonIndexed();
    land.computeVertexNormals();
    pos = land.attributes.position;
    var normal = land.attributes.normal, colors = [];
    var cSnow = new THREE.Color(0xcbdcec), cRock = new THREE.Color(0x3c4755), cShore = new THREE.Color(0x252d38);
    for (var f = 0; f < pos.count; f += 3) {
      var low = (pos.getY(f) + pos.getY(f + 1) + pos.getY(f + 2)) / 3;
      var c = low < 0.2 ? cShore : (normal.getY(f) < 0.76 ? cRock : cSnow);
      for (var v = 0; v < 3; v++) colors.push(c.r, c.g, c.b);
    }
    land.setAttribute('color', new THREE.Float32BufferAttribute(colors, 3));
    add(land, mat(0xffffff, { vertexColors: true }), 0, 0, 0);

    var water = add(new THREE.PlaneGeometry(90, 90), mat(0x0e3148, { roughness: 0.25, metalness: 0.35, flatShading: false }), 0, 0, 0);
    water.rotation.x = -Math.PI / 2;
    water.castShadow = false;

    /* ---- the house ---- */
    var house = new THREE.Group();
    house.position.set(0, 1, -0.4);
    house.scale.setScalar(1.35); /* a bigger cabin */
    scene.add(house);
    box(4.6, 0.18, 2.8, stone, 0, 0.09, 0, house);
    /* front wall, split in three around the doorway so it's a real opening, not a painted-on door */
    box(3.59, 1.065, 2.4, timber, -0.305, 0.7125, 0, house);  /* left of the door, incl. the window wall */
    box(0.15, 1.065, 2.4, timber, 2.025, 0.7125, 0, house);   /* right of the door, corner sliver */
    box(4.2, 0.435, 2.4, timber, 0, 1.4625, 0, house);        /* lintel above the door, up to the roofline */
    for (var p = -2; p <= 2.01; p += 0.28) {
      box(0.03, 1.5, 0.03, seam, p, 0.93, -1.215, house);
      if (Math.abs(p) > 1.5) box(0.03, 1.5, 0.03, seam, p, 0.93, 1.215, house);
    }

    var gable = new THREE.Shape();
    gable.moveTo(-1.2, 0); gable.lineTo(1.2, 0); gable.lineTo(0, 0.95); gable.closePath();
    var attic = new THREE.ExtrudeGeometry(gable, { depth: 4.2, bevelEnabled: false });
    attic.translate(0, 0, -2.1);
    attic.rotateY(Math.PI / 2);
    add(attic, timber, 0, 1.68, 0, house);
    var slope = Math.atan2(0.95, 1.2), len = Math.hypot(0.95, 1.2) + 0.22;
    [1, -1].forEach(function (side) {
      var roof = box(4.55, 0.14, len, snow, 0, 2.17, side * 0.66, house);
      roof.rotation.x = side * slope;
    });
    box(4.55, 0.12, 0.2, snow, 0, 2.7, 0, house);

    /* the long north window with its mullions */
    box(2.9, 1.12, 0.04, glow, -0.15, 0.82, 1.22, house);
    for (var m = -1.6; m <= 1.31; m += 0.58) box(0.05, 1.16, 0.06, timber, m, 0.82, 1.24, house);
    box(3, 0.06, 0.07, timber, -0.15, 1.4, 1.24, house);
    /* front door — hinged on its left edge so it can swing inward */
    var doorHinge = new THREE.Group();
    doorHinge.position.set(1.49, 0, 1.22);
    house.add(doorHinge);
    var door = box(0.46, 1.05, 0.05, wood, 0.23, 0.72, 0, doorHinge);
    box(0.03, 0.03, 0.05, timber, 0.4, 0.6, 0.035, doorHinge); /* handle */

    /* a small lit entryway behind the doorway, so opening the door reveals a real room */
    box(0.46, 0.05, 1.0, wood, 1.72, 0.1625, 0.7, house);        /* floor */
    box(0.46, 1.065, 0.05, plaster, 1.72, 0.7125, 0.2, house);   /* back wall, closes off the nook */
    add(new THREE.CylinderGeometry(0.17, 0.17, 0.015, 16), rugMat, 1.72, 0.1925, 0.85, house); /* rug */
    box(0.4, 0.22, 0.16, wood, 1.72, 0.26, 0.3, house);          /* a little bench against the back wall */
    box(0.03, 0.03, 0.08, timber, 1.55, 0.95, 0.24, house);      /* coat peg */
    box(0.03, 0.03, 0.08, timber, 1.89, 0.95, 0.24, house);      /* coat peg */
    var lamp = box(0.07, 0.12, 0.04, glow, 1.72, 1.0, 0.22, house); /* wall lamp */
    lamp.castShadow = false;
    var entryLight = new THREE.PointLight(0xffc27a, 1.2, 3, 2.2);
    entryLight.position.set(1.72, 0.9, 0.55);
    house.add(entryLight);

    /* a few more things to notice once inside */
    box(0.26, 0.32, 0.02, timber, 1.72, 0.62, 0.225, house);                 /* picture frame on the back wall */
    box(0.2, 0.26, 0.01, mat(0x9fb9d6, { roughness: 0.5 }), 1.72, 0.62, 0.232, house); /* framed print */
    box(0.32, 0.03, 0.09, wood, 1.72, 1.08, 0.26, house);                    /* a narrow shelf */
    [1.63, 1.72, 1.81].forEach(function (bx, bi) {
      box(0.06, 0.11, 0.07, bi === 1 ? rugMat : wood, bx, 1.155, 0.26, house); /* a few books standing on it */
    });

    box(0.04, 0.55, 0.8, glow, 2.12, 0.95, 0.2, house);
    box(0.04, 0.55, 0.8, glow, -2.12, 0.95, -0.2, house);
    box(0.4, 1.1, 0.4, stone, 1.3, 2.55, -0.45, house);
    box(0.5, 0.09, 0.5, snow, 1.3, 3.13, -0.45, house);

    /* deck, rail and posts */
    box(4.8, 0.12, 1.5, wood, 0, 0.16, 2.1, house);
    for (var q = -2.3; q <= 2.31; q += 0.46) box(0.06, 0.5, 0.06, timber, q, 0.46, 2.8, house);
    box(4.75, 0.06, 0.09, wood, 0, 0.73, 2.8, house);
    [-2.1, -0.7, 0.7, 2.1].forEach(function (x) { box(0.12, 1.1, 0.12, timber, x, -0.4, 2.7, house); });
    add(new THREE.CylinderGeometry(0.24, 0.18, 0.2, 10), stone, -1.5, 0.32, 2.15, house);
    var flame = add(new THREE.ConeGeometry(0.13, 0.34, 7), glow, -1.5, 0.58, 2.15, house);
    flame.castShadow = false;

    var warm = new THREE.PointLight(0xffab52, 1.5, 13, 2);
    warm.position.set(-0.2, 1, 2.2);
    house.add(warm);

    /* two lanterns flanking the entrance */
    var obstacles = []; /* simple circular obstacles for the walk-in mode, in world coordinates */
    var lanterns = [-2.55, 2.55].map(function (x) {
      box(0.06, 1.6, 0.06, timber, x, -0.1, 3.05, house); /* post, reaching down to the ground */
      add(new THREE.CylinderGeometry(0.12, 0.14, 0.2, 8), timber, x, 0.78, 3.05, house); /* housing */
      var bulb = box(0.1, 0.15, 0.1, glow, x, 0.78, 3.05, house);
      bulb.castShadow = false;
      var light = new THREE.PointLight(0xffc27a, 1.0, 6, 2);
      light.position.set(x, 0.78, 3.05);
      house.add(light);
      obstacles.push({ x: house.position.x + x * house.scale.x, z: house.position.z + 3.05 * house.scale.z, r: 0.22 });
      return light;
    });

    /* pines */
    [[-4.4, 0.4, 1.1], [-3.7, -1.9, 0.9], [-4.9, -0.9, 0.75], [4, -1.2, 1.15], [4.8, 0.3, 0.8], [3.2, -2.6, 0.9], [-2.6, -2.9, 0.7], [-4, 2, 0.6]]
      .forEach(function (t) {
        var tree = new THREE.Group();
        tree.position.set(t[0], height(t[0], t[1]) - 0.05, t[1]);
        tree.scale.setScalar(t[2]);
        scene.add(tree);
        obstacles.push({ x: t[0], z: t[1], r: 0.2 * t[2] });
        box(0.16, 0.5, 0.16, wood, 0, 0.2, 0, tree);
        for (var k = 0; k < 3; k++) {
          add(new THREE.ConeGeometry(0.72 - k * 0.17, 0.85, 7), pine, 0, 0.75 + k * 0.48, 0, tree);
          add(new THREE.ConeGeometry(0.3 - k * 0.05, 0.32, 7), snow, 0, 1.04 + k * 0.48, 0, tree);
        }
      });

    /* a second little building further down the shore: a lantern-lit sauna */
    var saunaX = -7.6, saunaZ = 4.4, saunaY = height(saunaX, saunaZ);
    var sauna = new THREE.Group();
    sauna.position.set(saunaX, saunaY, saunaZ);
    sauna.rotation.y = 0.5;
    scene.add(sauna);
    box(2.1, 1.3, 1.6, timber, 0, 0.65, 0, sauna);
    box(2.3, 0.14, 1.9, snow, 0, 1.38, 0, sauna);
    box(0.9, 0.5, 0.04, glow, 0.2, 0.7, 0.81, sauna);
    var saunaLight = new THREE.PointLight(0xffc27a, 0.9, 5, 2);
    saunaLight.position.set(0, 0.9, 0.9);
    sauna.add(saunaLight);
    box(0.08, 1.3, 0.08, timber, -0.85, -0.1, 0.95, sauna);
    var saunaBulb = box(0.09, 0.14, 0.09, glow, -0.85, 0.62, 0.95, sauna);
    saunaBulb.castShadow = false;
    obstacles.push({ x: saunaX, z: saunaZ, r: 1.5 });

    /* a wooden pier reaching out over the fjord, safe to walk out on */
    var pierX = 6.3, pierNear = 2.6, pierFar = 7.4;
    for (var pz = pierNear; pz <= pierFar; pz += 0.5) {
      box(1.1, 0.06, 0.46, wood, pierX, 0.14, pz);
      add(new THREE.CylinderGeometry(0.05, 0.06, 0.6, 6), timber, pierX - 0.45, -0.1, pz);
      add(new THREE.CylinderGeometry(0.05, 0.06, 0.6, 6), timber, pierX + 0.45, -0.1, pz);
    }
    box(1.2, 0.08, 0.1, wood, pierX, 0.19, pierFar + 0.15);
    function onPier(x, z) { return x > pierX - 0.6 && x < pierX + 0.6 && z > pierNear - 0.3 && z < pierFar + 0.3; }

    /* a campfire clearing among the pines */
    var fireX = -2, fireZ = -4.4, fireY = height(fireX, fireZ);
    var fireGroup = new THREE.Group();
    fireGroup.position.set(fireX, fireY, fireZ);
    scene.add(fireGroup);
    for (var lgi = 0; lgi < 5; lgi++) {
      var ang = lgi / 5 * Math.PI * 2;
      var log = box(0.5, 0.09, 0.09, wood, Math.cos(ang) * 0.35, 0.05, Math.sin(ang) * 0.35, fireGroup);
      log.rotation.y = ang;
    }
    var campflame = add(new THREE.ConeGeometry(0.16, 0.4, 7), glow, 0, 0.26, 0, fireGroup);
    campflame.castShadow = false;
    var campLight = new THREE.PointLight(0xffab52, 1.3, 8, 2);
    campLight.position.set(0, 0.4, 0);
    fireGroup.add(campLight);
    [[-0.6, 0.5], [0.65, 0.4], [0.1, -0.7]].forEach(function (seat) {
      add(new THREE.CylinderGeometry(0.16, 0.18, 0.22, 8), wood, seat[0], 0.11, seat[1], fireGroup);
    });
    obstacles.push({ x: fireX, z: fireZ, r: 0.65 });

    /* smoke and snowfall */
    var smoke = [];
    for (var s = 0; s < 6; s++) {
      var puff = new THREE.Mesh(new THREE.IcosahedronGeometry(0.16, 0),
        new THREE.MeshBasicMaterial({ color: 0xc8d6e6, transparent: true, opacity: 0.3, depthWrite: false }));
      scene.add(puff);
      smoke.push(puff);
    }
    var flakes = new Float32Array(500 * 3);
    for (var j = 0; j < 500; j++) {
      flakes[j * 3] = (Math.random() - 0.5) * 22;
      flakes[j * 3 + 1] = Math.random() * 10;
      flakes[j * 3 + 2] = (Math.random() - 0.5) * 22;
    }
    var flakeGeo = new THREE.BufferGeometry();
    flakeGeo.setAttribute('position', new THREE.BufferAttribute(flakes, 3));
    scene.add(new THREE.Points(flakeGeo, new THREE.PointsMaterial({ color: 0xffffff, size: 0.06, transparent: true, opacity: 0.8 })));

    /* ---- camera orbit ---- */
    var view = { yaw: 0.55, pitch: 0.34, dist: 19 };
    var cur = { yaw: -0.4, pitch: 0.55, dist: 27 };
    var spin = !reduceMotion, dragging = false, px = 0, py = 0, downX = 0, downY = 0, lights = true;
    var DOOR_OPEN = 1.7, doorOpen = false, doorAngle = 0, doorTarget = 0;
    var raycaster = new THREE.Raycaster(), ndc = new THREE.Vector2();

    /* ---- walk-in first-person mode ---- */
    var walkMode = false, keys = {}, dead = false;
    var walker = { x: 0, y: 0, z: 0, yaw: Math.PI, pitch: -0.08 };
    var WALK_SPEED = 3.4, EYE_Y = house.position.y + 1.3;
    function enterWalk() {
      walker.x = house.position.x;
      walker.z = house.position.z + 5;
      walker.yaw = Math.PI;
      walker.pitch = -0.08;
    }
    function blockedLocal(lx, lz) {
      var m = 0.12; /* keeps the camera a little short of any surface, so it never clips through */
      if (lz >= -1.2 - m && lz <= 1.2 + m) {
        if (lx >= -2.1 && lx <= 1.49 + m) return true;
        if (lx >= 1.95 - m && lx <= 2.1) return true;
        if (lx > 1.49 + m && lx < 1.95 - m) return !doorOpen || lz < 0.25 + m;
      }
      /* the deck's outer rail — solid, except for a gap at the steps */
      if (lz > 2.8 - m && lz < 2.8 + m && lx > -2.4 && lx < 2.4 && (lx < -0.8 || lx > 0.8)) return true;
      return false;
    }
    function hitsObstacle(wx, wz) {
      for (var i = 0; i < obstacles.length; i++) {
        var o = obstacles[i];
        if (Math.hypot(wx - o.x, wz - o.z) < o.r + 0.16) return true;
      }
      return false;
    }
    function tryWalk(dx, dz) {
      var nx = walker.x + dx;
      var loc = { x: (nx - house.position.x) / house.scale.x, z: (walker.z - house.position.z) / house.scale.z };
      if (!blockedLocal(loc.x, loc.z) && !hitsObstacle(nx, walker.z)) walker.x = nx;
      var nz = walker.z + dz;
      loc = { x: (walker.x - house.position.x) / house.scale.x, z: (nz - house.position.z) / house.scale.z };
      if (!blockedLocal(loc.x, loc.z) && !hitsObstacle(walker.x, nz)) walker.z = nz;
    }
    function walkStep(dt) {
      if (keys.arrowleft) walker.yaw -= dt * 1.6;
      if (keys.arrowright) walker.yaw += dt * 1.6;
      if (keys.arrowup) walker.pitch = Math.min(1.1, walker.pitch + dt * 1.1);
      if (keys.arrowdown) walker.pitch = Math.max(-1.1, walker.pitch - dt * 1.1);
      var fx = Math.sin(walker.yaw), fz = Math.cos(walker.yaw);
      var rx = -Math.cos(walker.yaw), rz = Math.sin(walker.yaw);
      var speed = WALK_SPEED * dt, dx = 0, dz = 0;
      if (keys.w) { dx += fx * speed; dz += fz * speed; }
      if (keys.s) { dx -= fx * speed; dz -= fz * speed; }
      if (keys.d) { dx += rx * speed; dz += rz * speed; }
      if (keys.a) { dx -= rx * speed; dz -= rz * speed; }
      if (dx || dz) tryWalk(dx, dz);
      walker.x = Math.max(house.position.x - 14, Math.min(house.position.x + 14, walker.x));
      walker.z = Math.max(house.position.z - 14, Math.min(house.position.z + 14, walker.z));
      if (height(walker.x, walker.z) < 0.08 && !onPier(walker.x, walker.z)) die();
    }
    function updateWalk(dt) {
      if (!dead) walkStep(dt);
      camera.position.set(walker.x, EYE_Y, walker.z);
      camera.lookAt(
        walker.x + Math.sin(walker.yaw) * Math.cos(walker.pitch),
        EYE_Y + Math.sin(walker.pitch),
        walker.z + Math.cos(walker.yaw) * Math.cos(walker.pitch)
      );
    }
    window.addEventListener('keydown', function (e) {
      if (!walkMode) return;
      var k = e.key.toLowerCase();
      if (k === 'w' || k === 'a' || k === 's' || k === 'd' || k === 'arrowup' || k === 'arrowdown' || k === 'arrowleft' || k === 'arrowright') {
        keys[k] = true;
        e.preventDefault();
      }
    });
    window.addEventListener('keyup', function (e) { keys[e.key.toLowerCase()] = false; });
    function setDoor(open) {
      doorOpen = open;
      doorTarget = open ? DOOR_OPEN : 0;
      toggle($('#modelDoor'), doorOpen);
    }
    var el = renderer.domElement;
    el.setAttribute('role', 'img');
    el.setAttribute('aria-label', '3D model of a black timber cabin with a lit window on a snowy rock above a fjord; click the door to open it');
    el.tabIndex = 0;
    function clampView() {
      view.pitch = Math.max(0.08, Math.min(1.2, view.pitch));
      view.dist = Math.max(3, Math.min(30, view.dist));
    }
    el.addEventListener('pointerdown', function (e) {
      if (walkMode) return; /* walking looks around through the locked pointer below, not by dragging */
      dragging = true; px = downX = e.clientX; py = downY = e.clientY;
      el.setPointerCapture(e.pointerId);
    });
    el.addEventListener('pointermove', function (e) {
      if (!dragging || walkMode) return;
      view.yaw -= (e.clientX - px) * 0.008;
      view.pitch += (e.clientY - py) * 0.005;
      clampView();
      px = e.clientX; py = e.clientY;
    });
    el.addEventListener('pointerup', function (e) {
      dragging = false;
      if (walkMode) return;
      if (Math.hypot(e.clientX - downX, e.clientY - downY) < 6) {
        var r = el.getBoundingClientRect();
        ndc.x = ((e.clientX - r.left) / r.width) * 2 - 1;
        ndc.y = -((e.clientY - r.top) / r.height) * 2 + 1;
        raycaster.setFromCamera(ndc, camera);
        if (raycaster.intersectObject(door, false).length) setDoor(!doorOpen);
      }
    });
    el.addEventListener('pointercancel', function () { dragging = false; });

    /* while walking, the mouse is locked to the stage so looking around needs no held button;
       losing that lock for any reason (Esc, alt-tab, clicking away) cleanly stops the walk */
    el.addEventListener('click', function () {
      if (walkMode && document.pointerLockElement !== el && el.requestPointerLock) {
        var r = el.requestPointerLock();
        if (r && r.catch) r.catch(function () {});
      }
    });
    document.addEventListener('pointerlockchange', function () {
      if (walkMode && document.pointerLockElement !== el) setWalk(false);
    });
    document.addEventListener('mousemove', function (e) {
      if (!walkMode || document.pointerLockElement !== el) return;
      walker.yaw -= (e.movementX || 0) * 0.0022;
      walker.pitch = Math.max(-1.1, Math.min(1.1, walker.pitch - (e.movementY || 0) * 0.0022));
    });
    el.addEventListener('mouseleave', function () {
      if (walkMode && document.pointerLockElement !== el) setWalk(false);
    });
    window.addEventListener('blur', function () { if (walkMode) setWalk(false); });
    document.addEventListener('visibilitychange', function () { if (document.hidden && walkMode) setWalk(false); });
    el.addEventListener('keydown', function (e) {
      if (e.key === 'ArrowLeft') view.yaw -= 0.25;
      else if (e.key === 'ArrowRight') view.yaw += 0.25;
      else return;
      e.preventDefault();
    });
    $('#modelIn').addEventListener('click', function () { view.dist -= 3.2; clampView(); });
    $('#modelOut').addEventListener('click', function () { view.dist += 3.2; clampView(); });
    function toggle(btn, on) {
      btn.classList.toggle('is-on', on);
      btn.setAttribute('aria-pressed', on ? 'true' : 'false');
    }
    $('#modelLights').addEventListener('click', function () {
      lights = !lights;
      glow.emissiveIntensity = lights ? 0.95 : 0;
      glow.color.set(lights ? 0xffd9a0 : 0x22384d);
      warm.intensity = lights ? 1.5 : 0;
      flame.visible = lights;
      entryLight.intensity = lights ? 1.2 : 0;
      lanterns.forEach(function (l) { l.intensity = lights ? 1.0 : 0; });
      saunaLight.intensity = lights ? 0.9 : 0;
      campLight.intensity = lights ? 1.3 : 0;
      campflame.visible = lights;
      toggle(this, lights);
    });
    $('#modelSpin').addEventListener('click', function () { spin = !spin; toggle(this, spin); });
    toggle($('#modelSpin'), spin);
    $('#modelDoor').addEventListener('click', function () { setDoor(!doorOpen); });

    var deathEl = $('#modelDeath');
    function die() {
      if (dead) return;
      dead = true;
      deathEl.hidden = false;
    }
    $('#modelRespawn').addEventListener('click', function () {
      dead = false;
      deathEl.hidden = true;
      enterWalk();
    });

    function setWalk(on) {
      walkMode = on;
      if (walkMode) {
        enterWalk(); dead = false; deathEl.hidden = true;
        if (el.requestPointerLock) { var r = el.requestPointerLock(); if (r && r.catch) r.catch(function () {}); }
      } else if (document.pointerLockElement === el && document.exitPointerLock) {
        document.exitPointerLock();
      }
      camera.fov = walkMode ? 68 : 36;
      camera.updateProjectionMatrix();
      $('#modelWalkHint').hidden = !walkMode;
      el.setAttribute('aria-label', walkMode
        ? 'Walking view of the cabin: WASD or arrow keys to move, drag to look, click the door to open it'
        : '3D model of a black timber cabin with a lit window on a snowy rock above a fjord; click the door to open it');
      toggle($('#modelWalk'), walkMode);
    }
    $('#modelWalk').addEventListener('click', function () { setWalk(!walkMode); });

    var introEl = $('#modelIntro');
    $('#modelIntroEnter').addEventListener('click', function () { introEl.hidden = true; setWalk(true); });
    $('#modelIntroLook').addEventListener('click', function () { introEl.hidden = true; });

    $('#modelFull').addEventListener('click', function () {
      if (document.fullscreenElement) {
        if (document.exitFullscreen) document.exitFullscreen();
      } else if (stage.requestFullscreen) {
        stage.requestFullscreen().catch(function () { /* some embedded browsers block this; nothing more we can do */ });
      }
    });
    document.addEventListener('fullscreenchange', resize);

    function resize() {
      var w = stage.clientWidth, h = stage.clientHeight;
      renderer.setSize(w, h, false);
      camera.aspect = w / h;
      camera.updateProjectionMatrix();
    }
    window.addEventListener('resize', resize);
    resize();

    /* ---- render only while on screen ---- */
    var raf = null, last = 0, time = 0, visible = false;
    function frame(now) {
      var dt = Math.min(0.05, (now - last) / 1000);
      last = now;
      time += dt;
      if (spin && !dragging && !walkMode) view.yaw += dt * 0.18;
      var ease = 1 - Math.pow(0.001, dt);
      doorAngle += (doorTarget - doorAngle) * ease;
      doorHinge.rotation.y = doorAngle;
      if (walkMode) {
        updateWalk(dt);
      } else {
        cur.yaw += (view.yaw - cur.yaw) * ease;
        cur.pitch += (view.pitch - cur.pitch) * ease;
        cur.dist += (view.dist - cur.dist) * ease;
        var dist = cur.dist * Math.max(1, 1.25 / camera.aspect);
        camera.position.set(
          Math.sin(cur.yaw) * Math.cos(cur.pitch) * dist,
          Math.sin(cur.pitch) * dist + 1.6,
          Math.cos(cur.yaw) * Math.cos(cur.pitch) * dist
        );
        camera.lookAt(0, 2.5, 0);
      }

      if (!reduceMotion) {
        for (var a = 1; a < flakes.length; a += 3) {
          flakes[a] -= dt * 0.9;
          if (flakes[a] < 0) flakes[a] += 10;
        }
        flakeGeo.attributes.position.needsUpdate = true;
        smoke.forEach(function (puff, k) {
          var t = (time * 0.22 + k / smoke.length) % 1;
          puff.position.set(1.3 + t * 1.1, 4.2 + t * 2.2, -0.85);
          puff.scale.setScalar(0.5 + t * 2);
          puff.material.opacity = 0.32 * (1 - t);
        });
        if (lights) {
          flame.scale.y = 1 + Math.sin(time * 11) * 0.18;
          warm.intensity = 1.5 + Math.sin(time * 9) * 0.08;
          entryLight.intensity = 1.2 + Math.sin(time * 7.3) * 0.06;
          lanterns.forEach(function (l, i) { l.intensity = 1.0 + Math.sin(time * 6 + i * 2) * 0.07; });
          saunaLight.intensity = 0.9 + Math.sin(time * 5 + 1) * 0.05;
          campLight.intensity = 1.3 + Math.sin(time * 8) * 0.15;
          campflame.scale.y = 1 + Math.sin(time * 10 + 2) * 0.2;
        }
      }
      renderer.render(scene, camera);
      raf = requestAnimationFrame(frame);
    }
    function run() {
      var should = visible && !document.hidden;
      if (should && !raf) { last = performance.now(); raf = requestAnimationFrame(frame); }
      if (!should && raf) { cancelAnimationFrame(raf); raf = null; }
    }
    if ('IntersectionObserver' in window) {
      new IntersectionObserver(function (entries) { visible = entries[0].isIntersecting; run(); }).observe(stage);
    } else { visible = true; run(); }
    document.addEventListener('visibilitychange', run);
  })();
})();
