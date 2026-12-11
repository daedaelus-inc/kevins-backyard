// app.js -- Kevin's Backyard (web), DAEDAELUS. v0.1.0, 02026-DEC-07.
// The screen: a port of ContentView / RigCanvas / SidePanel / Intro / FAQ from the DAEDAELUS Mac rig app.
// No libraries. The model is src/model.js (window.Rig). FAQ entries are injected by build.py as window.BACKYARD_FAQ.
(function () {
  'use strict';
  var R = window.Rig;
  var p = R.defaults();
  var carol = true, expert = false, speed = 300, paused = false, held = 0, epoch = performance.now();
  var beforeHide = null, checks = R.selfChecks();
  try { expert = localStorage.getItem('kevinsbackyard.expert') === '1'; } catch (e) {}

  var C = { sync: 'rgb(255,219,64)', req: 'rgb(89,217,255)', line: 'rgb(199,199,199)', dim: 'rgb(125,125,125)',
            seen: 'rgb(115,230,128)', hidden: 'rgb(255,115,102)', led: 'rgb(255,51,38)' };
  var MONO = 'ui-monospace, SFMono-Regular, Menlo, Consolas, monospace';
  var SANS = 'system-ui, -apple-system, "Segoe UI", Roboto, Helvetica, Arial, sans-serif';

  function $(id) { return document.getElementById(id); }
  function f(v, d) { return v.toFixed(d === undefined ? 1 : d); }
  function sf(v, d) { var s = v.toFixed(d === undefined ? 1 : d); return (s.charAt(0) === '-' ? '' : '+') + s; }
  function esc(s) { return String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;'); }

  // ---- time
  function simTime(now) { return paused ? held : held + (now - epoch) / 1000 * speed; }
  function restart() { held = 0; epoch = performance.now(); }
  function setSpeed(s) { var now = performance.now(); if (!paused) { held += (now - epoch) / 1000 * speed; epoch = now; } speed = s; }
  function togglePause() { var now = performance.now(); if (paused) epoch = now; else held += (now - epoch) / 1000 * speed; paused = !paused; }
  function delayHidden() { return p.hidL !== 0 || p.hidR !== 0; }

  // ---- actions
  function theYard() { p = R.defaults(); restart(); render(); }
  function swapCables() {
    var q = Object.assign({}, p);
    q.lenL = p.lenR; q.lenR = p.lenL; q.epsL = p.epsR; q.epsR = p.epsL; q.hidL = p.hidR; q.hidR = p.hidL;
    p = q; restart(); render();
  }
  function stepTwo() {
    var s = Math.min(p.lenL, p.lenR);
    p.lenL = s; p.lenR = s; p.compensate = false; restart(); render();
  }
  function hideTwo() {
    if (delayHidden()) {
      if (beforeHide && beforeHide.hidL === 0 && beforeHide.hidR === 0) p = beforeHide;
      else { p.hidL = 0; p.hidR = 0; }
      beforeHide = null;
    } else {
      beforeHide = Object.assign({}, p);
      p = R.defaults(); p.hidL = 4000;
    }
    restart(); render();
  }
  function resetAll() { beforeHide = null; paused = false; speed = 300; p = R.defaults(); carol = true; restart(); render(); }

  // ---- sliders (static DOM; values refreshed by render)
  var sliders = [];
  function slider(el, get, set) {
    el.addEventListener('input', function () { set(parseFloat(el.value)); render(); });
    sliders.push(function () { var v = String(get()); if (document.activeElement !== el || el.value !== v) el.value = v; });
  }

  // ---- side panels
  function panelHTML(side) {
    var L = side === 'L';
    return '' +
      '<h2 class="ptitle ' + (L ? 'cs' : 'cr') + '" id="pt' + side + '"></h2>' +
      '<p class="psub" id="ps' + side + '"></p>' +
      '<div class="chain" id="chain' + side + '"></div>' +
      '<div id="rows' + side + '"></div>' +
      '<hr>' +
      '<label class="sl"><span id="lenT' + side + '"></span><input type="range" id="len' + side + '" min="10" max="150" step="1" aria-label="Cable length, ' + (L ? 'left' : 'right') + '"></label>' +
      '<div class="x">' +
        '<label class="sl"><span id="epsT' + side + '"></span><input type="range" id="eps' + side + '" min="0.02" max="0.98" step="0.01" aria-label="Split on this cable"></label>' +
        '<div class="rowbtn"><button id="epsH' + side + '">ε = 1/2</button><span class="note" id="epsN' + side + '"></span></div>' +
        '<label class="sl"><span id="hidT' + side + '"></span><input type="range" id="hid' + side + '" min="-4000" max="4000" step="50" aria-label="Hidden one-way delay"></label>' +
        '<div class="rowbtn"><button id="hid0' + side + '">none</button><span class="note">+ on the way out, - on the way back</span></div>' +
      '</div>' +
      '<p class="pl hidnote" id="hidP' + side + '"></p>';
  }
  function row(name, value, cls) { return '<div class="row"><span>' + esc(name) + '</span><b class="' + cls + '">' + esc(value) + '</b></div>'; }
  function chainHTML() {
    var n = expert
      ? [['LISTENING', 'waiting for the TT'], ['SYNC', 'TT stamps t1, this end stamps t2'], ['DELAY_REQ', 'this end stamps t3, TT stamps t4'],
         ['LOCKED', 'offset corrected, counting to the second'], ['LED ON', 'the second, by this clock']]
      : [['1  WAITING', 'to hear from the office'], ['2  OFFICE SAYS THE TIME', 'office notes when it sent, yard notes when it arrived'],
         ['3  YARD REPLIES', 'yard notes when it sent, office notes when it arrived'], ['4  CLOCK SET', 'allowing half the round trip for the cable'],
         ['5  LIGHT FLASHES', "on the second, by this computer's own clock"]];
    return n.map(function (x) { return '<div class="node"><b>' + x[0] + '</b><span>' + x[1] + '</span></div>'; }).join('');
  }
  function renderPanel(side, st) {
    var L = side === 'L', ls = L ? st.left : st.right, hid = L ? p.hidL : p.hidR, len = L ? p.lenL : p.lenR;
    $('pt' + side).textContent = expert ? (L ? 'Left TR  (Time Receiver)' : 'Right TR  (Time Receiver)') : (L ? 'Left yard computer' : 'Right yard computer');
    $('ps' + side).textContent = expert ? 'PTP with the TT, as this end lives it'
      : 'Setting its clock from the office computer. Both sides run the same steps; the shorter cable finishes first.';
    var ch = $('chain' + side);
    if (ch.getAttribute('data-mode') !== String(expert)) { ch.innerHTML = chainHTML(); ch.setAttribute('data-mode', String(expert)); }
    var h = '<h3 class="seen">' + (expert ? 'ON ITS OWN TAPE (measured)' : 'WHAT THIS COMPUTER CAN MEASURE') + '</h3>';
    if (expert) {
      h += row('t2 - t1  (latency out, as traced)', f(ls.t2Read - ls.t1) + ' ns', 'seen') +
           row('t4 - t3  (latency back, as traced)', f(ls.t4 - ls.t3Read) + ' ns', 'seen') +
           row('round trip (window)', f(ls.rtt) + ' ns', 'seen') +
           row('meanPathDelay', f(ls.mean) + ' ns', 'seen') +
           row('offsetFromMaster', sf(ls.offsetPTP) + ' ns', 'seen');
    } else {
      h += row('round trip, there and back', f(ls.rtt) + ' ns', 'seen') +
           row('so it assumes, each way', f(ls.mean) + ' ns', 'seen') +
           row('a trace reports, office to yard', f(ls.t2Read - ls.t1) + ' ns', 'seen') +
           row('a trace reports, yard to office', f(ls.t4 - ls.t3Read) + ' ns', 'seen') +
           row('clock error it reports', sf(ls.offsetPTP) + ' ns', 'seen');
    }
    if (carol) {
      h += '<h3 class="hid">' + (expert ? "WHAT NEITHER END CAN SEE (Carol's view)" : 'WHAT NEITHER END CAN SEE') + '</h3>';
      if (expert) {
        h += row('split  ε', f(ls.eps, 3), 'hid') + row('TT to TR', f(ls.out) + ' ns', 'hid') + row('TR to TT', f(ls.back) + ' ns', 'hid') +
             row('asymmetry a', sf(ls.out - ls.back) + ' ns', 'hid') + row('this clock is behind TT by', sf(ls.theta) + ' ns', 'hid');
      } else {
        h += row('the way out really took', f(ls.out) + ' ns', 'hid') + row('the way back really took', f(ls.back) + ' ns', 'hid') +
             row('so this clock is really behind by', sf(ls.theta) + ' ns', 'hid');
      }
    }
    $('rows' + side).innerHTML = h;
    $('lenT' + side).textContent = 'Cable length  ' + f(len, 0) + ' m';
    $('epsT' + side).textContent = 'Reichenbach split ε on this cable  ' + f(ls.eps, 2);
    $('hidT' + side).textContent = 'Hidden one-way delay  ' + sf(hid, 0) + ' ns';
    $('eps' + side).disabled = p.lockGauge; $('epsH' + side).disabled = p.lockGauge;
    $('epsN' + side).textContent = p.lockGauge ? 'set by κ' : '';
    $('hidP' + side).textContent = hid !== 0 ? 'Extra delay hidden in this cable, one way only: ' + f(Math.abs(hid), 0) + ' ns' : '';
  }

  // ---- text blocks
  function firstBy(g) { if (Math.abs(g) < 0.05) return 'together'; return (g > 0 ? 'RIGHT' : 'LEFT') + ' first by ' + f(Math.abs(g), 0) + ' ns'; }
  function renderText(st) {
    var c = R.consequence(p, st), hidden = delayHidden();
    $('bTitle').textContent = expert ? 'THE EXPERIMENT (PTP)' : 'THE EXPERIMENT';
    $('bText').textContent = hidden
      ? (expert
        ? 'HIDDEN DELAY ON. 4 µs of extra delay is hidden in one direction of a cable, which makes a 2 µs clock error. Both TRs still report offset 0, and the two LEDs now fire at different moments: only the oscilloscope sees it. Press Unhide the 2 µs error to go back.'
        : 'HIDDEN DELAY ON. One cable is 4 µs slower in one direction only, which puts its clock 2 µs out. Both yard computers still report that their clocks are right, and the two lights now flash at different moments: only the oscilloscope sees it. Press Unhide the 2 µs error to go back.')
      : (!expert
        ? 'One computer in the office sends the time down two cables of different length to two computers in the yard. Each yard computer flashes a light on the second. Halfway between, an oscilloscope watches both lights and shows the gap between the flashes.'
        : 'The TT in the office is the root. PTP runs over two cables of different length to two TRs. Each TR lights its LED on the second. Halfway between, two photodiodes feed an oscilloscope. The gap between the rising edges is tₑ.');
    $('banner').className = 'banner' + (hidden ? ' on' : '');
    var hb = $('btnHide'); hb.textContent = hidden ? 'Unhide the 2 µs error' : 'Hide a 2 µs clock error'; hb.className = hidden ? 'warn' : 'primary';
    $('btnPause').textContent = paused ? 'Run' : 'Pause';
    $('carolT').textContent = expert ? 'Carol' : 'Outside view';
    $('carol').checked = carol;
    $('segPlain').className = expert ? '' : 'sel'; $('segExpert').className = expert ? 'sel' : '';
    $('segPlain').setAttribute('aria-pressed', String(!expert)); $('segExpert').setAttribute('aria-pressed', String(expert));
    document.body.className = (expert ? 'expert' : 'plain') + (carol ? ' carol' : '');

    $('scopeX').textContent = 'x = ' + sf(p.scope * p.d, 2) + ' m';
    $('dT').textContent = 'd  ' + f(p.d) + ' m';
    $('airT').textContent = 'air split ε  ' + f(st.epsAir, 2);
    $('speedT').textContent = expert ? 'speed  ' + f(speed, 0) + ' ns/s' : 'Animation speed';
    $('kappaT').textContent = 'κ = ' + sf(p.kappa, 2);
    $('comp').checked = p.compensate; $('lock').checked = p.lockGauge;
    $('air').disabled = p.lockGauge; $('kappa').disabled = !p.lockGauge;

    // consequence strip
    var backwards = (c.gapStamp > 0.05 && c.gapScope < -0.05) || (c.gapStamp < -0.05 && c.gapScope > 0.05);
    var differ = Math.abs(c.gapStamp - c.gapScope) > 0.05;
    var verdict = backwards ? 'The timestamps have the order backwards.' : differ ? 'Same order, but the timestamps have the gap wrong.' : 'They agree.';
    $('conseq').innerHTML =
      '<div class="cline"><h3>' + (expert ? 'ONE-WAY LATENCY, AS TRACED' : 'ONE-WAY LATENCY, AS A TRACE REPORTS IT') + '</h3><p>' +
        '<span class="seen">Left cable: out ' + f(c.traceOutL) + ' ns, back ' + f(c.traceBackL) + ' ns. &nbsp; Right cable: out ' + f(c.traceOutR) + ' ns, back ' + f(c.traceBackR) + ' ns.</span>' +
        (carol ? ' <span class="hid mono">Really: ' + f(st.left.out) + ' / ' + f(st.left.back) + ' &nbsp;and&nbsp; ' + f(st.right.out) + ' / ' + f(st.right.back) + '</span>' : '') + '</p></div>' +
      '<div class="cline"><h3>WHICH HAPPENED FIRST?</h3><p>' +
        '<span class="soft">Two events, one in each yard computer, ' + f(Math.abs(c.gapTrue), 0) + ' ns apart.</span> ' +
        '<span class="seen">By their timestamps: ' + firstBy(c.gapStamp) + '.</span> ' +
        '<span>By the oscilloscope: ' + firstBy(c.gapScope) + '.</span> ' +
        '<b class="' + (differ ? 'hid' : 'seen') + '">' + verdict + '</b></p></div>';
    $('gapT').textContent = 'true gap ' + sf(p.evGap, 0) + ' ns';

    // footer
    var agree = Math.abs(st.te) < 0.005, middle = Math.abs(p.scope) < 0.0001;
    if (!expert) {
      var bothRight = Math.abs(st.left.offsetPTP) < 0.05 && Math.abs(st.right.offsetPTP) < 0.05;
      var so = !middle ? 'The oscilloscope is not in the middle, so one flash has further to travel than the other. That alone opens a gap: which flash comes first depends on where you stand.'
        : agree ? 'Both computers say their clocks are right, and the oscilloscope agrees with them.'
        : bothRight ? 'Both computers say their clocks are right. The oscilloscope says the flashes are apart. Neither computer can find that out for itself: it takes a third observer.'
        : 'The yard computers themselves report a clock error here.';
      $('foot').innerHTML =
        '<div class="cline"><h3>EACH YARD COMPUTER SAYS</h3><p class="seen big">Left: my clock error is ' + sf(st.left.offsetPTP) + ' ns. &nbsp; Right: my clock error is ' + sf(st.right.offsetPTP) + ' ns.</p></div>' +
        '<div class="cline"><h3>THE OSCILLOSCOPE SEES</h3><p class="big ' + (agree ? 'seen' : 'hid') + '"><b>' + (agree ? 'The two flashes arrive together.' : 'The two flashes arrive ' + f(Math.abs(st.te), 2) + ' ns apart.') + '</b></p></div>' +
        '<div class="cline"><h3>SO</h3><p class="big">' + so + '</p></div>';
    } else {
      var dTheta = st.left.theta - st.right.theta, dAir = st.airL - st.airR;
      $('foot').innerHTML =
        '<div class="fcol"><h3>WHAT THE OSCILLOSCOPE READS</h3><pre>' +
        'tₑ = (θL - θR) + (airL - airR)\n' +
        '   = (' + sf(st.left.theta, 2) + ' - ' + sf(st.right.theta, 2) + ') + (' + f(st.airL, 2) + ' - ' + f(st.airR, 2) + ')\n' +
        '<b class="' + (agree ? 'seen' : '') + '">   = ' + sf(dTheta, 2) + ' + ' + sf(dAir, 2) + ' = ' + sf(st.te, 2) + ' ns</b></pre>' +
        '<p class="note">' + (p.compensate ? 'θ = (TT to TR) - round trip / 2' : 'θ = (TT to TR), compensation off') +
        ' &nbsp; airL = 2ε(d + x)/c &nbsp; airR = 2(1 - ε)(d - x)/c</p>' +
        '<p class="note">Both paths start at the TT and end at one oscilloscope: tₑ is a cycle sum. In the middle with every split at one half, every term cancels.</p></div>' +
        '<div class="fcol"><h3>CHECKED AGAINST THE MATHEMATICS</h3>' +
        checks.map(function (k) { return '<p class="chk"><b class="' + (k[1] ? 'seen' : 'hid') + '">' + (k[1] ? '✓' : '✗') + '</b> ' + esc(k[0]) + '</p>'; }).join('') + '</div>';
    }
  }

  function render() {
    var st = R.derive(p);
    renderPanel('L', st); renderPanel('R', st); renderText(st);
    for (var i = 0; i < sliders.length; i++) sliders[i]();
    var hooks = window.BackyardHooks || [];          // v0.3.0: the sections below the rig follow the main screen
    for (var j = 0; j < hooks.length; j++) hooks[j](p, st, carol);
  }
  window.BackyardMain = { params: function () { return p; }, render: function () { render(); } };

  // ---- canvas
  var cv, ctx, LW = 700, LH = 640, scale = 1;
  function resize() {
    var wrap = cv.parentNode, cssW = wrap.clientWidth, dpr = window.devicePixelRatio || 1;
    LW = Math.max(cssW, 640); LH = Math.min(700, Math.max(640, Math.round(LW * 0.8)));
    scale = cssW / LW;
    var cssH = Math.round(LH * scale);
    cv.style.height = cssH + 'px';
    cv.width = Math.round(cssW * dpr); cv.height = Math.round(cssH * dpr);
    ctx.setTransform(dpr * scale, 0, 0, dpr * scale, 0, 0);
  }
  function label(s, x, y, o) {
    o = o || {};
    ctx.font = (o.bold ? 'bold ' : '') + (o.size || 13) + 'px ' + (o.mono ? MONO : SANS);
    ctx.fillStyle = o.color || '#fff';
    ctx.textAlign = o.anchor === 'l' ? 'left' : o.anchor === 'r' ? 'right' : 'center';
    ctx.textBaseline = 'middle';
    ctx.lineJoin = 'round'; ctx.strokeStyle = '#000'; ctx.lineWidth = 4; ctx.strokeText(s, x, y);   // dark edge so labels read over the cables
    ctx.fillText(s, x, y);
  }
  function line(x1, y1, x2, y2, color, width, dashed) {
    ctx.beginPath(); ctx.moveTo(x1, y1); ctx.lineTo(x2, y2);
    ctx.strokeStyle = color; ctx.lineWidth = width || 1.5; ctx.setLineDash(dashed ? [3, 4] : []); ctx.stroke(); ctx.setLineDash([]);
  }
  function dot(x, y, r, color, alpha) {
    ctx.globalAlpha = alpha === undefined ? 1 : alpha;
    ctx.beginPath(); ctx.arc(x, y, r, 0, 2 * Math.PI); ctx.fillStyle = color; ctx.fill(); ctx.globalAlpha = 1;
  }
  function box(x, y, w, h, color) {
    ctx.fillStyle = 'rgb(26,26,26)'; ctx.fillRect(x, y, w, h);
    ctx.strokeStyle = color; ctx.lineWidth = 2; ctx.strokeRect(x, y, w, h);
  }
  function cablePoints(ax, ay, bx, by, length) {
    var loops = Math.min(9, Math.max(0, (length - 20) / 10));
    var dx = bx - ax, dy = by - ay, span = Math.max(1, Math.sqrt(dx * dx + dy * dy));
    var nx = -dy / span, ny = dx / span, amp = loops > 0.2 ? 30 : 0, pts = [], steps = 240;
    for (var i = 0; i <= steps; i++) {
      var u = i / steps, off = amp * Math.sin(2 * Math.PI * loops * u) * Math.sin(Math.PI * u);
      pts.push([ax + dx * u + nx * off, ay + dy * u + ny * off]);
    }
    return pts;
  }
  function pointAlong(pts, ff) {
    ff = Math.min(1, Math.max(0, ff));
    var cum = [0], i;
    for (i = 1; i < pts.length; i++) {
      var ddx = pts[i][0] - pts[i - 1][0], ddy = pts[i][1] - pts[i - 1][1];
      cum.push(cum[i - 1] + Math.sqrt(ddx * ddx + ddy * ddy));
    }
    var target = ff * cum[cum.length - 1];
    for (i = 1; i < pts.length; i++) {
      if (cum[i] >= target) {
        var seg = cum[i] - cum[i - 1], u = seg > 0 ? (target - cum[i - 1]) / seg : 0;
        return [pts[i - 1][0] + (pts[i][0] - pts[i - 1][0]) * u, pts[i - 1][1] + (pts[i][1] - pts[i - 1][1]) * u];
      }
    }
    return pts[pts.length - 1];
  }
  function strokePoints(pts, color, width) {
    ctx.beginPath(); ctx.moveTo(pts[0][0], pts[0][1]);
    for (var i = 1; i < pts.length; i++) ctx.lineTo(pts[i][0], pts[i][1]);
    ctx.strokeStyle = color; ctx.lineWidth = width; ctx.stroke();
  }
  // A rotating clock: the hand is at twelve exactly when this clock reads "the second".
  function clock(cx, cy, r, reading, second, period, title, color) {
    ctx.beginPath(); ctx.arc(cx, cy, r, 0, 2 * Math.PI); ctx.fillStyle = 'rgb(20,20,20)'; ctx.fill();
    ctx.strokeStyle = color; ctx.lineWidth = 1.5; ctx.stroke();
    for (var k = 0; k < 12; k++) {
      var a = k / 12 * 2 * Math.PI, r1 = k === 0 ? r * 0.70 : r * 0.84;
      line(cx + r1 * Math.sin(a), cy - r1 * Math.cos(a), cx + r * Math.sin(a), cy - r * Math.cos(a), k === 0 ? C.sync : C.dim, k === 0 ? 2.5 : 1);
    }
    var ang = (reading - second) / period * 2 * Math.PI;
    line(cx, cy, cx + r * 0.82 * Math.sin(ang), cy - r * 0.82 * Math.cos(ang), '#fff', 2);
    dot(cx, cy, 2.5, '#fff');
    label(title, cx, cy - r - 11, { size: 11, color: color, bold: true });
    label(sf(reading - second) + ' ns', cx, cy + r + 11, { size: 11, mono: true });
  }
  function geom() {
    var w = LW, h = LH, trLx = w * 0.17, trRx = w * 0.83;
    var ledLx = trLx + 32 + 18, ledRx = trRx - 32 - 18, midX = w / 2, span = (ledRx - ledLx) / 2 - 16;
    return { w: w, h: h, baseY: h * 0.50, trLx: trLx, trRx: trRx, ledLx: ledLx, ledRx: ledRx, midX: midX, span: span,
             pdX: midX + p.scope * span, scY: Math.max(h * 0.19, 128) };
  }
  function onScope(x, y) {
    var g = geom();
    var inBox = Math.abs(x - g.pdX) <= 108 && y >= g.scY - 86 && y <= g.scY + 64;
    var inStem = Math.abs(x - g.pdX) <= 22 && y > g.scY + 56 && y <= g.baseY + 45;
    return inBox || inStem;
  }
  function drawMessages(ls, pts, t) {
    var pt;
    if (t >= ls.t1 && t <= ls.t2True && ls.out > 0) {
      pt = pointAlong(pts, (t - ls.t1) / ls.out); dot(pt[0], pt[1], 7, C.sync);
      label(expert ? 'Sync' : 'the time', pt[0] + 12, pt[1] - 12, { size: 10, color: C.sync, anchor: 'l' });
    }
    if (t >= ls.t3True && t <= ls.t4 && ls.back > 0) {
      pt = pointAlong(pts, 1 - (t - ls.t3True) / ls.back); dot(pt[0], pt[1], 7, C.req);
      label(expert ? 'Delay_Req' : 'the reply', pt[0] + 12, pt[1] - 12, { size: 10, color: C.req, anchor: 'l' });
    }
  }
  function drawScope(st, cx, cy, sw, sh) {
    ctx.fillStyle = 'rgb(8,23,13)'; ctx.fillRect(cx - sw / 2, cy - sh / 2, sw, sh);
    ctx.strokeStyle = '#fff'; ctx.lineWidth = 2; ctx.strokeRect(cx - sw / 2, cy - sh / 2, sw, sh);
    label(expert ? 'oscope' : 'oscilloscope', cx, cy - sh / 2 - 12, { size: 14, bold: true });
    var half = Math.max(10, Math.abs(st.te)), usable = sw / 2 - 14, centre = (st.arrL + st.arrR) / 2;
    var xL = cx + (st.arrL - centre) / half * usable, xR = cx + (st.arrR - centre) / half * usable;
    var y1 = cy - sh * 0.12, y2 = cy + sh * 0.36, step = 24;
    ctx.lineWidth = 2;
    ctx.beginPath(); ctx.moveTo(cx - sw / 2 + 6, y1); ctx.lineTo(xL, y1); ctx.lineTo(xL, y1 - step); ctx.lineTo(cx + sw / 2 - 6, y1 - step);
    ctx.strokeStyle = C.sync; ctx.stroke();
    ctx.beginPath(); ctx.moveTo(cx - sw / 2 + 6, y2); ctx.lineTo(xR, y2); ctx.lineTo(xR, y2 - step); ctx.lineTo(cx + sw / 2 - 6, y2 - step);
    ctx.strokeStyle = C.req; ctx.stroke();
    var topY = cy - sh / 2 - 26;
    line(xL, y1 - step, xL, topY - 16, C.sync, 1, true);
    line(xR, y2 - step, xR, topY - 16, C.req, 1, true);
    var zero = Math.abs(st.te) < 0.005;
    var txt = expert ? 'tₑ = ' + sf(st.te, 2) + ' ns' : 'gap between the flashes: ' + sf(st.te, 2) + ' ns';
    var tx = Math.min(LW - 8, Math.max(8, cx));
    ctx.font = 'bold 20px ' + MONO; var tw = ctx.measureText(txt).width / 2 + 8;
    tx = Math.min(LW - tw, Math.max(tw, cx));
    label(txt, tx, topY - 30, { size: 20, color: zero ? C.seen : '#fff', bold: true, mono: true });
    label('full width ' + f(2 * half * (sw / 2) / usable, 0) + ' ns', cx, cy + sh / 2 + 10, { size: 9, color: C.dim, mono: true });
  }
  function draw(now) {
    var st = R.derive(p), g = geom(), w = g.w, h = g.h;
    var tt = simTime(now), t = tt - Math.floor(tt / st.cycle) * st.cycle;
    ctx.fillStyle = '#000'; ctx.fillRect(0, 0, w, h);
    var baseY = g.baseY, trW = 64, trH = 92, trLx = g.trLx, trRx = g.trRx, ledLx = g.ledLx, ledRx = g.ledRx, midX = g.midX, span = g.span, pdX = g.pdX;
    var ttW = 92, ttX = midX, ttY = h * 0.86, scW = 200, scH = 112, scY = g.scY;
    var scX = Math.min(w - scW / 2 - 8, Math.max(scW / 2 + 8, pdX));

    var ptsL = cablePoints(ttX - ttW / 2 + 16, ttY - ttW / 2, trLx, baseY + trH / 2, p.lenL);
    var ptsR = cablePoints(ttX + ttW / 2 - 16, ttY - ttW / 2, trRx, baseY + trH / 2, p.lenR);
    strokePoints(ptsL, C.line, 2); strokePoints(ptsR, C.line, 2);
    var labL = pointAlong(ptsL, 0.55), labR = pointAlong(ptsR, 0.55);
    label(expert ? 'PTP' : 'cable', labL[0] - 52, labL[1], { size: 17, bold: true });
    label(f(p.lenL, 0) + ' m', labL[0] - 52, labL[1] + 18, { size: 11, color: C.dim, mono: true });
    label(expert ? 'PTP' : 'cable', labR[0] + 52, labR[1], { size: 17, bold: true });
    label(f(p.lenR, 0) + ' m', labR[0] + 52, labR[1] + 18, { size: 11, color: C.dim, mono: true });
    if (carol) {
      if (p.hidL !== 0) label('hidden ' + sf(p.hidL, 0) + ' ns', labL[0] - 52, labL[1] + 34, { size: 11, color: C.hidden, mono: true });
      if (p.hidR !== 0) label('hidden ' + sf(p.hidR, 0) + ' ns', labR[0] + 52, labR[1] + 34, { size: 11, color: C.hidden, mono: true });
    }
    drawMessages(st.left, ptsL, t); drawMessages(st.right, ptsR, t);

    box(ttX - ttW / 2, ttY - ttW / 2, ttW, ttW, '#fff');
    label(expert ? 'TT' : 'OFFICE', ttX, ttY - 6, { size: expert ? 30 : 18, bold: true });
    label(expert ? 'Time Transmitter (root)' : 'sends the time (TT)', ttX, ttY + 22, { size: 9, color: C.dim });
    clock(ttX + ttW / 2 + 62, ttY, 30, t, st.tSecond, st.cycle, expert ? 'TT clock' : 'office clock', '#fff');

    box(trLx - trW / 2, baseY - trH / 2, trW, trH, '#fff'); box(trRx - trW / 2, baseY - trH / 2, trW, trH, '#fff');
    label(expert ? 'TR' : 'YARD', trLx, baseY - 4, { size: expert ? 26 : 17, bold: true });
    label(expert ? 'TR' : 'YARD', trRx, baseY - 4, { size: expert ? 26 : 17, bold: true });
    label(expert ? 'Time Receiver' : 'sets its clock', trLx, baseY + 24, { size: 8, color: C.dim });
    label(expert ? 'Time Receiver' : 'sets its clock', trRx, baseY + 24, { size: 8, color: C.dim });
    var ckY = baseY - trH / 2 - 62;
    clock(trLx - 6, ckY, 30, t - st.left.theta, st.tSecond, st.cycle, expert ? 'left TR clock' : 'left yard clock', C.sync);
    clock(trRx + 6, ckY, 30, t - st.right.theta, st.tSecond, st.cycle, expert ? 'right TR clock' : 'right yard clock', C.req);
    if (carol) {
      var bt = expert ? 'behind TT by ' : 'really behind by ';
      label(bt + sf(st.left.theta) + ' ns', Math.max(trLx - 6, 92), ckY - 60, { size: 11, color: C.hidden, mono: true });
      label(bt + sf(st.right.theta) + ' ns', Math.min(trRx + 6, w - 92), ckY - 60, { size: 11, color: C.hidden, mono: true });
    }

    var litL = t >= st.fireL, litR = t >= st.fireR;
    line(trLx + trW / 2, baseY - 12, ledLx - 7, baseY - 12, C.line); line(trRx - trW / 2, baseY - 12, ledRx + 7, baseY - 12, C.line);
    if (litL) dot(ledLx, baseY - 12, 15, C.led, 0.30);
    if (litR) dot(ledRx, baseY - 12, 15, C.led, 0.30);
    dot(ledLx, baseY - 12, 7, litL ? C.led : 'rgb(64,64,64)'); dot(ledRx, baseY - 12, 7, litR ? C.led : 'rgb(64,64,64)');
    label(expert ? 'LED' : 'light', ledLx, baseY - 34, { size: 9, color: C.dim });
    label(expert ? 'LED' : 'light', ledRx, baseY - 34, { size: 9, color: C.dim });
    var fr;
    if (litL) { fr = st.airL > 0 ? Math.min(1, (t - st.fireL) / st.airL) : 1; ctx.globalAlpha = fr < 1 ? 1 : 0.45; line(ledLx, baseY - 12, ledLx + (pdX - 8 - ledLx) * fr, baseY - 12, C.led, 2); ctx.globalAlpha = 1; }
    if (litR) { fr = st.airR > 0 ? Math.min(1, (t - st.fireR) / st.airR) : 1; ctx.globalAlpha = fr < 1 ? 1 : 0.45; line(ledRx, baseY - 12, ledRx + (pdX + 8 - ledRx) * fr, baseY - 12, C.led, 2); ctx.globalAlpha = 1; }

    ctx.fillStyle = t >= st.arrL ? C.sync : 'rgb(77,77,77)'; ctx.fillRect(pdX - 12, baseY - 22, 9, 20);
    ctx.fillStyle = t >= st.arrR ? C.req : 'rgb(77,77,77)'; ctx.fillRect(pdX + 3, baseY - 22, 9, 20);
    ctx.strokeStyle = '#fff'; ctx.lineWidth = 1; ctx.strokeRect(pdX - 12, baseY - 22, 9, 20); ctx.strokeRect(pdX + 3, baseY - 22, 9, 20);
    line(pdX - 7, baseY - 22, scX - 7, scY + scH / 2, C.line); line(pdX + 7, baseY - 22, scX + 7, scY + scH / 2, C.line);

    var dimY = baseY + 30;
    line(ledLx, dimY, pdX - 4, dimY, C.line, 1); line(pdX + 4, dimY, ledRx, dimY, C.line, 1);
    line(ledLx, dimY - 7, ledLx, dimY + 7, C.line, 1); line(ledRx, dimY - 7, ledRx, dimY + 7, C.line, 1);
    line(pdX - 4, dimY - 9, pdX - 4, dimY + 9, C.line, 1); line(pdX + 4, dimY - 9, pdX + 4, dimY + 9, C.line, 1);
    var x = p.scope * p.d, atMiddle = Math.abs(p.scope) < 0.0001;
    label(atMiddle ? 'd = ' + f(p.d) + ' m' : 'd + x = ' + f(p.d + x, 2) + ' m', (ledLx + pdX) / 2, dimY + 16, { size: 13, mono: true });
    label(atMiddle ? 'd = ' + f(p.d) + ' m' : 'd - x = ' + f(p.d - x, 2) + ' m', (ledRx + pdX) / 2, dimY + 16, { size: 13, mono: true });
    ctx.globalAlpha = 0.7; line(midX, baseY + 6, midX, dimY + 30, C.seen, 1, true); ctx.globalAlpha = 1;
    label('middle', midX, dimY + 40, { size: 9, color: C.seen });
    if (st.sZero !== null && Math.abs(st.sZero) > 0.002) {
      var zx = midX + st.sZero * span;
      ctx.globalAlpha = 0.8; line(zx, baseY + 6, zx, dimY + 30, C.hidden, 1, true); ctx.globalAlpha = 1;
      label(expert ? 'te = 0 here' : 'no gap here', zx, dimY + 52, { size: 9, color: C.hidden });
    }
    drawScope(st, scX, scY, scW, scH);
    label('drag the oscilloscope sideways', 12, h - 12, { size: 10, color: C.dim, anchor: 'l' });
    label('cycle ' + f(t, 0) + ' of ' + f(st.cycle, 0) + ' ns', w - 12, h - 12, { size: 10, color: C.dim, mono: true, anchor: 'r' });

    // the five-step chains
    var phL = R.phase(t, st.left, st.fireL), phR = R.phase(t, st.right, st.fireR);
    setChain('L', phL); setChain('R', phR);
  }
  var lastPh = { L: -1, R: -1 };
  function setChain(side, ph) {
    var ch = $('chain' + side);
    if (lastPh[side] === ph && ch.querySelector('.active')) return;
    lastPh[side] = ph;
    var n = ch.children;
    for (var i = 0; i < n.length; i++) n[i].className = 'node' + (i === ph ? ' active' : '');
  }
  function frame(now) { draw(now); window.requestAnimationFrame(frame); }

  // ---- drag the oscilloscope
  var grabbed = false, grabOffset = 0;
  function pt(e) { var r = cv.getBoundingClientRect(); return [(e.clientX - r.left) / scale, (e.clientY - r.top) / scale]; }
  function wireDrag() {
    cv.addEventListener('pointerdown', function (e) {
      var q = pt(e);
      if (!onScope(q[0], q[1])) return;
      grabbed = true; grabOffset = geom().pdX - q[0];
      try { cv.setPointerCapture(e.pointerId); } catch (err) {}
      cv.style.cursor = 'grabbing'; e.preventDefault();
    });
    cv.addEventListener('pointermove', function (e) {
      var q = pt(e);
      if (!grabbed) { cv.style.cursor = onScope(q[0], q[1]) ? 'grab' : 'default'; return; }
      var g = geom(), s = Math.min(1, Math.max(-1, (q[0] + grabOffset - g.midX) / g.span));
      if (Math.abs(s) < 0.04) s = 0;
      p.scope = s; render(); e.preventDefault();
    });
    function end() { grabbed = false; cv.style.cursor = 'default'; }
    cv.addEventListener('pointerup', end); cv.addEventListener('pointercancel', end);
  }

  // ---- intro and FAQ
  function showIntro(on) { $('intro').hidden = !on; }
  function buildFAQ() {
    var items = window.BACKYARD_FAQ || [];
    $('faqBody').innerHTML = items.map(function (it) {
      // v0.2.1: optional links under an answer (only https URLs are rendered)
      var links = (it.links || []).filter(function (l) { return /^https:\/\//.test(l.url); }).map(function (l) {
        return '<p class="faqlink"><a href="' + esc(l.url) + '" target="_blank" rel="noopener">' + esc(l.label) + '</a></p>';
      }).join('');
      return '<h4>' + esc(it.q) + '</h4><p>' + esc(it.a) + '</p>' + links;
    }).join('');
  }

  function init() {
    $('panelL').innerHTML = panelHTML('L'); $('panelR').innerHTML = panelHTML('R');
    cv = $('rig'); ctx = cv.getContext('2d');
    $('ver').textContent = 'v' + (window.Backyard ? window.Backyard.version : R.version);

    $('btnYard').onclick = theYard; $('btnSwap').onclick = swapCables; $('btnTwo').onclick = stepTwo; $('btnHide').onclick = hideTwo;
    $('btnPause').onclick = function () { togglePause(); render(); };
    $('btnRestart').onclick = resetAll;
    $('segPlain').onclick = function () { setExpert(false); }; $('segExpert').onclick = function () { setExpert(true); };
    $('carol').onchange = function () { carol = $('carol').checked; render(); };
    $('btnMiddle').onclick = function () { p.scope = 0; render(); };
    $('comp').onchange = function () { p.compensate = $('comp').checked; restart(); render(); };
    $('lock').onchange = function () { p.lockGauge = $('lock').checked; render(); };
    $('btnWhat').onclick = function () { showIntro(true); };
    $('introX').onclick = function () { showIntro(false); };
    $('btnFAQ').onclick = function () { var d = $('faq'); if (d.showModal) d.showModal(); else d.setAttribute('open', ''); };
    $('faqX').onclick = function () { var d = $('faq'); if (d.close) d.close(); else d.removeAttribute('open'); };
    document.addEventListener('keydown', function (e) { if (e.key === 'Escape') showIntro(false); });

    slider($('scope'), function () { return p.scope; }, function (v) { p.scope = Math.abs(v) < 0.04 ? 0 : v; });
    slider($('d'), function () { return p.d; }, function (v) { p.d = v; });
    slider($('air'), function () { return p.epsAir; }, function (v) { p.epsAir = v; });
    slider($('speed'), function () { return speed; }, function (v) { setSpeed(v); });
    slider($('kappa'), function () { return p.kappa; }, function (v) { p.kappa = v; });
    slider($('gap'), function () { return p.evGap; }, function (v) { p.evGap = v; });
    ['L', 'R'].forEach(function (s) {
      slider($('len' + s), function () { return p['len' + s]; }, function (v) { p['len' + s] = v; });
      slider($('eps' + s), function () { return p['eps' + s]; }, function (v) { p['eps' + s] = v; });
      slider($('hid' + s), function () { return p['hid' + s]; }, function (v) { p['hid' + s] = v; });
      $('epsH' + s).onclick = function () { p['eps' + s] = 0.5; render(); };
      $('hid0' + s).onclick = function () { p['hid' + s] = 0; render(); };
    });

    buildFAQ(); wireDrag(); resize(); render();
    window.addEventListener('resize', resize);
    window.requestAnimationFrame(frame);
  }
  function setExpert(v) { expert = v; try { localStorage.setItem('kevinsbackyard.expert', v ? '1' : '0'); } catch (e) {} render(); }

  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', init); else init();
})();


// ---- Scale section (v0.2.0): one round trip, from a back yard to the Moon ----
(function () {
  'use strict';
  var R = window.Rig, rungs = R.rungs(), cur = 0, share = 0.5;
  function $(id) { return document.getElementById(id); }
  function row(k, v, cls) { return '<div class="row"><span>' + k + '</span><b class="' + cls + '">' + v + '</b></div>'; }
  function render() {
    var r = rungs[cur], L = R.scaleLink(r, share), f = R.fmtTime, half = L.rtt / 2;
    var bs = $('rungs').children;
    for (var i = 0; i < bs.length; i++) bs[i].className = i === cur ? 'sel' : '';
    $('sOut').style.width = (100 * L.eps) + '%';
    $('share').value = Math.round(share * 100);
    $('shareV').textContent = Math.round(share * 100) + '% out';
    var dist = r.metres >= 1000 ? (r.metres / 1000).toLocaleString('en-US') + ' km' : r.metres + ' m';
    $('sSeen').innerHTML =
      row('Distance (' + r.medium + ')', dist, 'soft') +
      row('Round trip, there and back', f(L.rtt), 'seen') +
      row('So it assumes, each way', f(half), 'seen') +
      row('Clock error it reports', '0', 'seen');
    $('sHid').innerHTML =
      row('Really took, out', f(L.out), 'hid') +
      row('Really took, back', f(L.back), 'hid') +
      row('Real clock error', (Math.abs(L.theta) < 1e-9 * L.rtt ? '0' : f(L.theta)), 'hid');
    $('sNote').innerHTML = r.note + ' The round trip is measured exactly. Whatever the split, both ends report a clock error of zero. ' +
      'The largest error that can hide here is <b>&plusmn;' + f(half) + '</b>, half the round trip.';
  }
  function init() {
    if (!$('scale')) return;
    rungs.forEach(function (r, i) {
      var b = document.createElement('button'); b.textContent = r.name; b.type = 'button';
      b.onclick = function () { cur = i; render(); }; $('rungs').appendChild(b);
    });
    $('share').oninput = function () { share = $('share').value / 100; render(); };
    $('shareHalf').onclick = function () { share = 0.5; render(); };
    render();
  }
  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', init); else init();
})();
