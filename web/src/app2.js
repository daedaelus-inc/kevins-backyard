// app2.js -- Kevin's Backyard (web), DAEDAELUS. v0.3.0, 02026-DEC-11.
// The sections below the rig: the testbed figure, NTP view, experiments over time with TR-0096 export,
// and the prediction sheet. Model: src/scenarios.js (window.Backyard). Everything shown is MODELLED.
(function () {
  'use strict';
  var B = window.Backyard, R = window.Rig;
  function $(id) { return document.getElementById(id); }
  function esc(s) { return String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;'); }
  function f1(x) { return x == null ? '–' : (Math.round(x * 10) / 10).toFixed(1); }
  function download(name, text, type) {
    var a = document.createElement('a');
    a.href = URL.createObjectURL(new Blob([text], { type: type || 'text/plain' }));
    a.download = name; document.body.appendChild(a); a.click();
    setTimeout(function () { URL.revokeObjectURL(a.href); a.remove(); }, 500);
  }

  // ---------------------------------------------------------------- 1. NTP view (follows the main screen)
  function ntpBar(n, carol) {
    var half = n.delta / 2, W = 100;
    function pos(v) { return Math.max(0, Math.min(W, 50 + 50 * v / (half || 1))); }
    return '<div class="ibar"><div class="iband" title="all the exchange can say: the true offset is in here"></div>' +
      '<div class="imark seenm" style="left:' + pos(n.thetaHat) + '%" title="theta-hat"></div>' +
      (carol ? '<div class="imark hidm" style="left:' + pos(n.trueOffset) + '%" title="true offset"></div>' : '') +
      '</div><div class="ilab"><span>' + f1(-half) + '</span><span>theta-hat ' + f1(n.thetaHat) + '</span><span>' + f1(half) + '</span></div>';
  }
  function renderNTP(p, st, carol) {
    var v = B.ntpView(p), rows = '';
    [['Left link', v.left], ['Right link', v.right]].forEach(function (x) {
      var n = x[1];
      rows += '<div class="ncol"><h3>' + x[0].toUpperCase() + '</h3>' +
        '<div class="mono ts">T1 ' + f1(n.T1) + '  T2 ' + f1(n.T2) + '  T3 ' + f1(n.T3) + '  T4 ' + f1(n.T4) + '</div>' +
        '<p><span class="seen">theta-hat = ((T2 − T1) + (T3 − T4)) / 2 = ' + f1(n.thetaHat) + ' ns</span><br>' +
        '<span class="seen">delta = (T4 − T1) − (T3 − T2) = ' + f1(n.delta) + ' ns</span><br>' +
        '<span class="seen">so the true offset lies in [' + f1(n.lo) + ', ' + f1(n.hi) + '] ns</span>' +
        (carol ? '<br><span class="hid">true offset ' + f1(n.trueOffset) + ' ns (' + Math.round(100 * n.used) + '% of the way to the edge)</span>' : '') +
        '</p>' + ntpBar(n, carol) + '</div>';
    });
    $('ntpCols').innerHTML = rows;
    $('ntpScope').innerHTML = 'Oscilloscope: <b class="hid">' + f1(v.te) + ' ns</b>. All the two exchanges together can say is that it lies between <b class="seen">' +
      f1(v.scopeLo) + '</b> and <b class="seen">' + f1(v.scopeHi) + '</b> ns. NTP carries half the round trip into its root distance, an error bound it publishes; PTP reports no such bound.';
  }

  // ---------------------------------------------------------------- 2-5. experiments over time
  var presets = B.presets(), cur = 0, lastRes = null;
  var STATE_COL = { SLAVE: '#3f9a4a', MASTER: '#3f9a4a', UNCALIBRATED: '#c9a227', LISTENING: '#8c6d1f', PRE_MASTER: '#8c6d1f',
                    HOLDOVER: '#c9731f', FAULTY: '#a33a30' };
  function runPreset(i) {
    cur = i;
    var sc = JSON.parse(JSON.stringify(presets[i]));
    sc.rig = Object.assign(R.defaults(), { scope: 0 });
    lastRes = B.run(sc);
    var btns = $('expBtns').querySelectorAll('button');
    for (var k = 0; k < btns.length; k++) btns[k].classList.toggle('sel', k === i);
    $('expClaim').textContent = presets[i].claim;
    drawTimeline(lastRes);
    renderTable(lastRes);
    renderClass(lastRes);
  }
  function drawTimeline(res) {
    var s = res.samples, n = s.length, W = 860, H = 250, x0 = 120, x1 = W - 20, y0 = 20, y1 = 150;
    var vals = [0]; s.forEach(function (e) { vals.push(e.te); if (e.L.reported != null) vals.push(e.L.reported); });
    var lo = Math.min.apply(null, vals), hi = Math.max.apply(null, vals); if (hi - lo < 10) { hi = lo + 10; }
    var pad = (hi - lo) * 0.15; lo -= pad; hi += pad;
    function X(k) { return x0 + (x1 - x0) * (k + 0.5) / n; }
    function Y(v) { return y1 - (y1 - y0) * (v - lo) / (hi - lo); }
    var svg = ['<svg viewBox="0 0 ' + W + ' ' + H + '" role="img" aria-label="Oscilloscope reading and reported offsets for each sync interval; the same numbers are in the table below">'];
    svg.push('<rect width="' + W + '" height="' + H + '" fill="#000"/>');
    [lo, 0, hi].forEach(function (v, i) {
      var yy = Y(v); svg.push('<line x1="' + x0 + '" x2="' + x1 + '" y1="' + yy + '" y2="' + yy + '" stroke="#333" stroke-dasharray="' + (i === 1 ? '0' : '3 3') + '"/>');
      svg.push('<text x="' + (x0 - 6) + '" y="' + (yy + 4) + '" fill="#8c8c8c" font-size="11" text-anchor="end">' + f1(v) + ' ns</text>');
    });
    var pr = '', pl = '';
    s.forEach(function (e, k) {
      pr += (k ? 'L' : 'M') + X(k) + ',' + Y(e.te);
      if (e.L.reported != null) pl += (pl && s[k - 1] && s[k - 1].L.reported != null ? 'L' : 'M') + X(k) + ',' + Y(e.L.reported);
    });
    svg.push('<path d="' + pl + '" stroke="rgb(115,230,128)" stroke-width="3" fill="none"/>');
    svg.push('<path d="' + pr + '" stroke="rgb(255,115,102)" stroke-width="2" fill="none"/>');
    var w0 = (x1 - x0) / n, firstInv = -1;
    s.forEach(function (e, k) {
      if (e.inverted) {
        svg.push('<rect x="' + (x0 + w0 * k) + '" y="' + y0 + '" width="' + w0 + '" height="' + (y1 - y0) + '" fill="rgba(255,209,77,.13)"/>');
        if (firstInv < 0) firstInv = k;
      }
    });
    if (firstInv >= 0) svg.push('<text x="' + (x0 + w0 * firstInv + 4) + '" y="' + (y0 + 14) + '" fill="#ffd14d" font-size="11">shaded: two events stamped in the wrong order</text>');
    s.forEach(function (e, k) { svg.push('<circle cx="' + X(k) + '" cy="' + Y(e.te) + '" r="3.5" fill="rgb(255,115,102)"/>'); });
    (res.scenario.events || []).forEach(function (ev) {
      var lab = ev.type === 'flap' ? 'flap' : ev.type === 'cut' ? (ev.dir === 'out' ? 'cut office\u2192yard' : 'cut yard\u2192office') :
                ev.type === 'path' ? (ev.dHid ? '+' + ev.dHid + ' ns one way' : 'path change') : 'to grandmaster ' + ev.to;
      var xx = x0 + w0 * ev.at;
      svg.push('<line x1="' + xx + '" x2="' + xx + '" y1="' + y0 + '" y2="' + (y1 + 80) + '" stroke="#ffd14d" stroke-dasharray="2 3"/>');
      svg.push('<text x="' + (xx + 3) + '" y="' + (y1 - 4) + '" fill="#ffd14d" font-size="10.5">' + (ev.link === 'L' ? 'left: ' : 'right: ') + lab + '</text>');
    });
    var rowsY = [[168, 'left yard', function (e) { return e.L.yard; }], [190, 'left office', function (e) { return e.L.office; }],
                 [212, 'right yard', function (e) { return e.R.yard; }]];
    rowsY.forEach(function (r) {
      svg.push('<text x="' + (x0 - 6) + '" y="' + (r[0] + 12) + '" fill="#bdbdbd" font-size="11" text-anchor="end">' + r[1] + '</text>');
      s.forEach(function (e, k) {
        var w = (x1 - x0) / n, st = r[2](e);
        svg.push('<rect x="' + (x0 + w * k + 1) + '" y="' + r[0] + '" width="' + (w - 2) + '" height="16" fill="' + (STATE_COL[st] || '#555') + '"><title>' + st + '</title></rect>');
      });
    });
    s.forEach(function (e, k) { if (k % 2 === 0) svg.push('<text x="' + X(k) + '" y="' + (H - 6) + '" fill="#8c8c8c" font-size="10" text-anchor="middle">' + k + '</text>'); });
    svg.push('<text x="' + x1 + '" y="14" fill="rgb(255,115,102)" font-size="11" text-anchor="end">red: the oscilloscope (outside view)</text>');
    svg.push('<text x="' + x0 + '" y="14" fill="rgb(115,230,128)" font-size="11">green: offset the left yard computer reports (gaps: no sync)</text>');
    svg.push('</svg>');
    $('expChart').innerHTML = svg.join('');
  }
  function renderTable(res) {
    var h = '<table class="tt"><thead><tr><th>interval</th><th>left yard</th><th>left office</th><th>right yard</th><th>left reports</th><th>right reports</th><th class="hidc">left really behind</th><th class="hidc">right really behind</th><th class="hidc">oscilloscope</th><th>stamps vs scope</th></tr></thead><tbody>';
    res.samples.forEach(function (e) {
      h += '<tr><td>' + e.epoch + '</td><td>' + e.L.yard + (e.L.basis === 'inferred' ? ' (stale delay)' : '') + '</td><td>' + e.L.office + '</td><td>' + e.R.yard +
           '</td><td class="seen">' + (e.L.reported == null ? 'no sync' : f1(e.L.reported)) + '</td><td class="seen">' + (e.R.reported == null ? 'no sync' : f1(e.R.reported)) +
           '</td><td class="hid">' + f1(e.L.E) + '</td><td class="hid">' + f1(e.R.E) + '</td><td class="hid">' + f1(e.te) + '</td><td>' + (e.inverted ? '<b class="warnc">order flipped</b>' : 'agree') + '</td></tr>';
    });
    $('expTable').innerHTML = h + '</tbody></table>';
  }
  function renderClass(res) {
    var out = [];
    ['L', 'R'].forEach(function (side) { ['yard', 'office'].forEach(function (end) {
      var c = res.classification[side][end];
      var txt = c.flaps.length ? c.flaps.map(function (f) {
        return '<span class="flap ' + f.colour + '">' + f.colour + '</span> ' + esc(f.path.join(' → ')) + ' <span class="note">(' + f.outcome + (f.G ? ', ' + f.G + ' decision on a timer' : '') + ')</span>';
      }).join('<br>') : '<span class="note">no flaps</span>';
      if (c.openOutage) txt += '<br><span class="flap red">open</span> outage, now ' + esc(c.openOutage.path.slice(-1)[0]);
      out.push('<div class="crec"><b>' + (side === 'L' ? 'Left' : 'Right') + ' link, ' + end + ' end</b><div>' + txt + '</div></div>');
    }); });
    $('expClass').innerHTML = out.join('');
  }

  // ---------------------------------------------------------------- 6. prediction sheet
  function predCfg() { return { d: parseFloat($('pd').value), extraM: parseFloat($('pext').value), ppb: parseFloat($('pppb').value), lenL: 100, lenR: 30, fibreNsPerM: 4.9 }; }
  function renderPred() {
    var cfg = predCfg();
    $('pdV').textContent = cfg.d + ' m'; $('pextV').textContent = cfg.extraM + ' m'; $('pppbV').textContent = cfg.ppb + ' ppb';
    var h = '<table class="tt pred"><thead><tr><th>#</th><th>Experiment</th><th>Prediction</th><th>If everything were symmetric</th><th>Depends on</th><th>What it shows</th></tr></thead><tbody>';
    B.predictionSheet(cfg).forEach(function (k) {
      h += '<tr><td><b>' + k.id + '</b></td><td><b>' + esc(k.title) + '</b><br><span class="note">' + esc(k.setup) + '</span></td><td class="mono">' + esc(k.formula) + '</td><td class="mono">' + (k.ideal == null ? '–' : k.ideal + ' ns') + '</td><td>' + esc(k.dependsOn) + '</td><td>' + esc(k.tests) + '</td></tr>';
    });
    $('predTable').innerHTML = h + '</tbody></table>';
  }
  function predMarkdown() {
    var cfg = predCfg(), L = ["# Kevin's Backyard: what the oscilloscope will read", '',
      'MODELLED prediction, written ' + new Date().toISOString().slice(0, 10) + ', before any rig was built. Kevin\'s Backyard ' + B.version + '.', '',
      'Unknowns: C = difference of the two cables\' one-way asymmetry (each with its office port) / 2; P = difference of the two yard computers\' timestamping asymmetry / 2; Z = LED and photodiode latency difference; Q = oscilloscope channel skew. te(x) = S + 2x/c, S = C + P + Z + Q.', '',
      '| # | Experiment | Setup | Prediction | If symmetric | Depends on | What it shows |', '|---|---|---|---|---|---|---|'];
    B.predictionSheet(cfg).forEach(function (k) { L.push('| ' + [k.id, k.title, k.setup, k.formula, k.ideal == null ? '-' : k.ideal + ' ns', k.dependsOn, k.tests].join(' | ') + ' |'); });
    return L.join('\n') + '\n';
  }

  function init() {
    if (!$('ntpCols')) return;
    $('testbedFig').innerHTML = window.BACKYARD_TESTBED || '';
    (window.BackyardHooks = window.BackyardHooks || []).push(renderNTP);
    $('expBtns').innerHTML = presets.map(function (p, i) { return '<button data-i="' + i + '">' + esc(p.title) + '</button>'; }).join('');
    $('expBtns').onclick = function (e) { var b = e.target.closest('button'); if (b) runPreset(+b.dataset.i); };
    $('dlTrace').onclick = function () { download('kevins-backyard-' + lastRes.name + '-trace.jsonl', B.toJSONL(lastRes.trace), 'application/x-ndjson'); };
    $('dlSamples').onclick = function () { download('kevins-backyard-' + lastRes.name + '-samples.jsonl', B.toJSONL(lastRes.samples), 'application/x-ndjson'); };
    $('dlManifest').onclick = function () { download('kevins-backyard-' + lastRes.name + '-manifest.json', JSON.stringify(B.manifest(lastRes), null, 1), 'application/json'); };
    $('dlDesc').onclick = function () { download('ptp-slave.desc', B.DESC_SLAVE + '\n'); };
    ['pd', 'pext', 'pppb'].forEach(function (id) { $(id).addEventListener('input', renderPred); });
    $('dlPred').onclick = function () { download('kevins-backyard-predictions.md', predMarkdown(), 'text/markdown'); };
    runPreset(0); renderPred();
    if (window.BackyardMain) window.BackyardMain.render();
  }
  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', init); else init();
})();
