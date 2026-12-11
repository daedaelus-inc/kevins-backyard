// scenarios.js -- Kevin's Backyard (web + command line), DAEDAELUS. v0.3.0, 02026-DEC-11.
// Everything here is MODELLED. Nothing in this file has been measured: Kevin's backyard rig has not
// been built yet. Each function predicts what an instrument WOULD show, from stated parameters.
//
// Builds on model.js (the line-for-line port of the Mac app's RigModel.swift) and does not change it.
// All times in nanoseconds. Reference = the office clock of grandmaster A.
//
// Conventions
//   E   = how far a yard clock is BEHIND the reference (hidden from every end of every link).
//   A fresh two-way exchange over a path (out, back) with a grandmaster that is itself g behind
//   the reference sets  E = g + out - (out + back)/2.   The yard then reports offset 0.
//   te  = what the oscilloscope between the two lights reads = (E_L - E_R) + (airL - airR).
//
// The seven things added in v0.3.0 (IETF review list, 02026-DEC-11):
//   1 ntpView        four timestamps, theta-hat, delta, and the interval the true offset must lie in
//   2 flap           a link goes down and returns with a different one-way delay (TR-0096 disturbance D12)
//   3 cut            one direction only fails (TR-0096 D4): out (office->yard) or back (yard->office)
//   4 gmSwitch       a yard computer changes grandmaster mid-run; the clock steps; event order can invert
//   5 trace export   TR-0096 Appendix B JSON lines (transitions) + per-epoch samples + a manifest
//   6 predictions    the pre-registered prediction sheet for the rig Kevin would build
//   7 classify       TR-0096 section 3.8 run over the trace: flaps, conformance, evidence, colour
(function (root, factory) {
  if (typeof module === 'object' && module.exports) module.exports = factory(require('./model.js'));
  else root.Backyard = factory(root.Rig);
})(typeof self !== 'undefined' ? self : this, function (Rig) {
  'use strict';
  var C_NS_PER_M = Rig.nsPerMAir;      // 1/c in ns per metre
  var VERSION = '0.3.0';

  // ---------------------------------------------------------------- 1. NTP view
  // The four timestamps of one exchange, read on the clocks as they stand after the exchange.
  //   theta-hat = ((T2 - T1) + (T3 - T4)) / 2       (yard minus office, as NTP writes it)
  //   delta     = (T4 - T1) - (T3 - T2)              (round trip less the turnaround)
  // With non-negative one-way delays the true offset lies in [theta-hat - delta/2, theta-hat + delta/2].
  // That interval is all the exchange can say. Where in it the truth sits is the hidden split.
  function ntpOf(ls) {
    var T1 = ls.t1, T2 = ls.t2Read, T3 = ls.t3Read, T4 = ls.t4;
    var thetaHat = ((T2 - T1) + (T3 - T4)) / 2;
    var delta = (T4 - T1) - (T3 - T2);
    var trueOffset = -ls.theta;                    // yard minus office
    var lo = thetaHat - delta / 2, hi = thetaHat + delta / 2;
    return { T1: T1, T2: T2, T3: T3, T4: T4, thetaHat: thetaHat, delta: delta, lo: lo, hi: hi,
             trueOffset: trueOffset, inside: trueOffset >= lo - 1e-9 && trueOffset <= hi + 1e-9,
             used: delta > 0 ? Math.abs(trueOffset - thetaHat) / (delta / 2) : 0 };
  }
  function ntpView(p) {
    var st = Rig.derive(p), L = ntpOf(st.left), R = ntpOf(st.right);
    var air = st.airL - st.airR;
    // The scope gap can be anywhere in air +/- (deltaL + deltaR)/2 for all either exchange can tell.
    return { left: L, right: R, te: st.te, scopeLo: air - (L.delta + R.delta) / 2,
             scopeHi: air + (L.delta + R.delta) / 2 };
  }

  // ---------------------------------------------------------------- paths and grandmasters
  function pathOf(lenM, nsPerM, eps, hid) {
    var r0 = 2 * nsPerM * lenM;
    var out = eps * r0 + Math.max(hid, 0), back = (1 - eps) * r0 + Math.max(-hid, 0);
    return { lenM: lenM, nsPerM: nsPerM, eps: eps, hid: hid, out: out, back: back, rtt: out + back };
  }

  // ---------------------------------------------------------------- port descriptions (TR-0096 Appendix A)
  var DESC_SLAVE = [
    '# PTP slave-only port of a yard computer, as Kevin\'s Backyard models it',
    'link ptp-slave',
    'provenance MODELLED from IEEE 1588-2019 port states; no instrument here has observed them',
    '# service predicate: the yard clock is being corrected by a full two-way exchange with a grandmaster',
    'state SLAVE in',
    'state UNCALIBRATED',
    'state LISTENING',
    'state HOLDOVER -- LISTENING with the clock free-running after an announce-receipt timeout',
    'state FAULTY',
    'edge SLAVE FAULTY down -- link event',
    'edge SLAVE HOLDOVER down -- announce-receipt timeout',
    'edge SLAVE UNCALIBRATED side -- grandmaster change',
    'edge FAULTY LISTENING side',
    'edge LISTENING UNCALIBRATED up',
    'edge HOLDOVER UNCALIBRATED up',
    'edge UNCALIBRATED SLAVE up',
    'edge HOLDOVER SLAVE skip -- resume without recalibration'
  ].join('\n');
  var DESC_MASTER = [
    '# PTP master port of the office computer',
    'link ptp-master',
    'provenance MODELLED from IEEE 1588-2019 port states',
    'state MASTER in',
    'state FAULTY',
    'state LISTENING',
    'state PRE_MASTER',
    'edge MASTER FAULTY down -- link event',
    'edge FAULTY LISTENING side',
    'edge LISTENING PRE_MASTER up',
    'edge PRE_MASTER MASTER up'
  ].join('\n');
  function parseDesc(text) {
    var d = { link: '', provenance: '', states: {}, inService: {}, edges: {} };
    text.split('\n').forEach(function (raw) {
      var line = raw.replace(/--.*$/, '').trim();
      if (!line || line[0] === '#') return;
      var w = line.split(/\s+/);
      if (w[0] === 'link') d.link = w[1];
      else if (w[0] === 'provenance') d.provenance = w[1];
      else if (w[0] === 'state') { d.states[w[1]] = true; if (w[2] === 'in') d.inService[w[1]] = true; }
      else if (w[0] === 'edge') d.edges[w[1] + '>' + w[2]] = w[3];
    });
    return d;
  }

  // ---------------------------------------------------------------- 2-4. the epoch engine
  // One epoch = one sync interval. Events are listed by the epoch at which they take effect.
  //   {at, type:'flap', link:'L'|'R', down:n, dHid:ns, dLen:m}   both directions down for n epochs;
  //        on return the path has dHid more one-way delay (out if > 0, back if < 0) and dLen more metres
  //   {at, type:'cut', link, dir:'out'|'back', len:n}            one direction only, for n epochs
  //   {at, type:'path', link, dHid, dLen}                        path changes with no outage
  //   {at, type:'gm', link, to:'A'|'B'}                          the yard computer changes grandmaster
  function defaultsScenario() {
    return { rig: Rig.defaults(), epochs: 16, syncNs: 1e9, announceTimeout: 3, resumeSkip: false,
             driftPpb: { L: 0, R: 0 }, gm: { A: { offset: 0 }, B: { offset: 6, lenM: null } },   // offset = how far that grandmaster is BEHIND the reference
             evGap: 1000, events: [], name: 'custom' };
  }
  function clone(o) { return JSON.parse(JSON.stringify(o)); }

  function run(scIn) {
    var sc = clone(scIn), p = sc.rig, ns = Rig.nsPerMCable;
    var st0 = Rig.derive(p);                      // air path and starting splits as the main screen has them
    var air = st0.airL - st0.airR;
    var sides = {
      L: { path: pathOf(p.lenL, ns, st0.left.eps, p.hidL), gm: 'A' },
      R: { path: pathOf(p.lenR, ns, st0.right.eps, p.hidR), gm: 'A' }
    };
    var trace = [], samples = [], seq = { L: { yard: 0, office: 0 }, R: { yard: 0, office: 0 } };
    function rec(link, end, from, to, basis, k, label, x) {
      var r = { link: link === 'L' ? 'office:left' : 'office:right', end: end,
                desc: end === 'yard' ? 'ptp-slave.desc@1' : 'ptp-master.desc@1',
                seq: ++seq[link][end], from: from, to: to, basis: basis, label: label || 'spontaneous',
                txn_open: false, x: x || {} };
      r.x.epoch = k; trace.push(r);
    }
    function gmOffset(name) { return sc.gm[name] ? sc.gm[name].offset : 0; }
    function gmPath(side) {
      var s = sides[side];
      if (s.gm === 'B' && sc.gm.B && sc.gm.B.lenM != null)
        return pathOf(sc.gm.B.lenM, ns, s.path.eps, s.path.hid);
      return s.path;
    }
    ['L', 'R'].forEach(function (k) {
      var s = sides[k], pa = gmPath(k);
      s.yard = 'SLAVE'; s.office = 'MASTER';
      s.E = gmOffset(s.gm) + pa.out - pa.rtt / 2; s.mStored = pa.rtt / 2;
      s.down = 0; s.cut = null; s.cutLeft = 0; s.silent = 0; s.reported = 0;
    });
    for (var k = 0; k < sc.epochs; k++) {
      sc.events.filter(function (e) { return e.at === k; }).forEach(function (e) {
        var s = sides[e.link], lab = e.label || 'injected';
        if (e.type === 'flap') {
          s.down = e.down || 1; s.pending = { dHid: e.dHid || 0, dLen: e.dLen || 0 };
          rec(e.link, 'yard', s.yard, 'FAULTY', 'link_event', k, lab); s.yard = 'FAULTY';
          rec(e.link, 'office', s.office, 'FAULTY', 'link_event', k, lab); s.office = 'FAULTY';
        } else if (e.type === 'cut') {
          s.cut = e.dir; s.cutLeft = e.len || 1; s.silent = 0; s.cutLabel = lab;
        } else if (e.type === 'path') {
          s.path = pathOf(s.path.lenM + (e.dLen || 0), ns, s.path.eps, s.path.hid + (e.dHid || 0));
        } else if (e.type === 'gm') {
          if (s.yard === 'SLAVE') { rec(e.link, 'yard', 'SLAVE', 'UNCALIBRATED', 'frame', k, lab, { gm: e.to }); s.yard = 'UNCALIBRATED'; }
          s.gm = e.to;
        }
      });
      ['L', 'R'].forEach(function (side) {
        var s = sides[side], pa, drift = (sc.driftPpb[side] || 0) * 1e-9 * sc.syncNs, basis = null;
        if (s.down > 0) {                                  // link down both ways: clock free-runs
          s.E += drift; s.reported = null; s.down -= 1; s.basis = null;
          if (s.down === 0) {                              // it comes back with the changed path
            s.path = pathOf(s.path.lenM + s.pending.dLen, ns, s.path.eps, s.path.hid + s.pending.dHid);
            rec(side, 'office', 'FAULTY', 'LISTENING', 'link_event', k); rec(side, 'office', 'LISTENING', 'PRE_MASTER', 'frame', k);
            rec(side, 'office', 'PRE_MASTER', 'MASTER', 'frame', k); s.office = 'MASTER';
            rec(side, 'yard', 'FAULTY', 'LISTENING', 'link_event', k); s.yard = 'LISTENING'; s.returning = true;
          }
          return;
        }
        pa = gmPath(side);
        if (s.cut === 'out') {                             // no Sync, no Announce reach the yard
          s.E += drift; s.silent += 1; s.reported = null;
          if (s.yard === 'SLAVE' && s.silent >= sc.announceTimeout) {
            rec(side, 'yard', 'SLAVE', 'HOLDOVER', 'GUESS', k, s.cutLabel, { why: 'announce-receipt timeout' }); s.yard = 'HOLDOVER';
          }
        } else if (s.cut === 'back') {                     // Sync arrives; Delay_Resp never comes back
          s.E = gmOffset(s.gm) + pa.out - s.mStored;       // servo uses the stale mean path delay
          s.reported = 0; basis = 'inferred';
        } else {                                           // full exchange
          if (s.yard === 'LISTENING' || s.yard === 'HOLDOVER' || s.yard === 'UNCALIBRATED') {
            if (s.yard === 'HOLDOVER' && sc.resumeSkip) rec(side, 'yard', 'HOLDOVER', 'SLAVE', 'frame', k);
            else {
              if (s.yard !== 'UNCALIBRATED') rec(side, 'yard', s.yard, 'UNCALIBRATED', 'frame', k);
              rec(side, 'yard', 'UNCALIBRATED', 'SLAVE', 'frame', k);
            }
            s.yard = 'SLAVE';
          }
          s.E = gmOffset(s.gm) + pa.out - pa.rtt / 2; s.mStored = pa.rtt / 2; s.reported = 0; basis = 'frame';
        }
        if (s.cut && --s.cutLeft <= 0) { s.cut = null; s.silent = 0; }
        s.basis = basis;
      });
      var dE = sides.L.E - sides.R.E, te = dE + air;
      var gapStamp = sc.evGap - dE, gapScope = sc.evGap + air;
      samples.push({ epoch: k, te: te,
        L: { yard: sides.L.yard, office: sides.L.office, E: sides.L.E, reported: sides.L.reported, gm: sides.L.gm,
             out: gmPath('L').out, back: gmPath('L').back, basis: sides.L.basis || null },
        R: { yard: sides.R.yard, office: sides.R.office, E: sides.R.E, reported: sides.R.reported, gm: sides.R.gm,
             out: gmPath('R').out, back: gmPath('R').back, basis: sides.R.basis || null },
        gapStamp: gapStamp, gapScope: gapScope, inverted: (gapStamp > 0) !== (gapScope > 0) });
    }
    return { name: sc.name, scenario: scIn, samples: samples, trace: trace,
             classification: { L: classify(trace, 'office:left'), R: classify(trace, 'office:right') } };
  }

  // ---------------------------------------------------------------- 7. TR-0096 section 3.8, mechanically
  var GRADE = { link_event: 'direct', frame: 'direct', carrier: 'corroborated', operator: 'corroborated',
                count: 'inferred', reach: 'inferred', GUESS: 'suspected', none: 'unknown' };
  function classify(trace, linkId) {
    var out = {};
    ['yard', 'office'].forEach(function (end) {
      out[end] = classifyEnd(trace.filter(function (r) { return r.link === linkId && r.end === end; }),
                             parseDesc(end === 'yard' ? DESC_SLAVE : DESC_MASTER));
    });
    return out;
  }
  // Bring your own trace (TR-0096 5.6): any description text, any records of ONE link end.
  function classifyEnd(records, d) {
      var recs = records.slice().sort(function (a, b) { return a.seq - b.seq; });
      var flaps = [], open = null, G = 0;
      recs.forEach(function (r) {
        var from = d.states[r.from] ? r.from : 'UNKNOWN', to = d.states[r.to] ? r.to : 'UNKNOWN';
        var kind = d.edges[from + '>' + to];
        var conforming = !!kind && kind !== 'skip';
        var grade = GRADE[r.basis] || 'unknown';
        if (grade === 'suspected') G += 1;
        if (!open && d.inService[from] && !d.inService[to]) open = { path: [from], steps: [], nonconf: 0, G: 0, startEpoch: r.x ? r.x.epoch : null };
        if (open) {
          open.path.push(to); open.steps.push({ from: from, to: to, kind: kind || 'undescribed', conforming: conforming, grade: grade });
          if (!conforming) open.nonconf += 1;
          if (grade === 'suspected') open.G += 1;
          if (d.inService[to]) {
            var retGrade = grade;
            open.outcome = (retGrade === 'direct' || retGrade === 'corroborated') ? 'restored' : 'not verified';
            open.colour = open.nonconf > 0 ? 'red' : 'yellow';
            open.endEpoch = r.x ? r.x.epoch : null; flaps.push(open); open = null;
          }
        } else if (!conforming) {
          flaps.push({ path: [from, to], steps: [{ from: from, to: to, kind: kind || 'undescribed', conforming: false, grade: grade }],
                       nonconf: 1, G: grade === 'suspected' ? 1 : 0, outcome: 'n/a', colour: 'red', note: 'nonconforming edge inside service' });
        }
      });
      var gaps = 0;
      for (var i = 1; i < recs.length; i++) if (recs[i].seq !== recs[i - 1].seq + 1) gaps += 1;
      return { flaps: flaps, openOutage: open, G: G, seqGaps: gaps, records: recs.length };
  }

  // ---------------------------------------------------------------- 5. export
  function manifest(res) {
    return { tool: "Kevin's Backyard", version: VERSION, model: 'model.js ' + Rig.version + ' + scenarios.js ' + VERSION,
             provenance: 'MODELLED', measured: false,
             note: 'Prediction from stated parameters. No instrument has observed any of these numbers.',
             descriptions: { 'ptp-slave.desc@1': DESC_SLAVE, 'ptp-master.desc@1': DESC_MASTER },
             colourMapping: 'TR-0096 v0.7 Ch.3 (short edges yellow)',
             debounce: 'none', holdDown: 'none', flapSuppression: 'none', automaticRecovery: 'none',
             clock: 'ideal oscillators unless driftPpb is set; one-step ideal servo',
             parameters: res.scenario };
  }
  function toJSONL(arr) { return arr.map(function (o) { return JSON.stringify(o); }).join('\n') + '\n'; }

  // ---------------------------------------------------------------- presets (the IETF list, items 2-4)
  function presets() {
    var list = [], s;
    s = defaultsScenario(); s.name = 'flap-changes-asymmetry';
    s.title = 'A flap that changes the asymmetry (TR-0096 D12)';
    s.events = [{ at: 4, type: 'flap', link: 'L', down: 3, dHid: 40 }];
    s.claim = 'The left cable goes down for three sync intervals and comes back with 40 ns more delay one way. Both yard computers report offset 0 before and after. The oscilloscope moves by 20 ns and stays there.';
    list.push(s);
    s = defaultsScenario(); s.name = 'one-way-cut-back';
    s.title = 'Silent one-way cut, yard to office (TR-0096 D4)';
    s.events = [{ at: 4, type: 'cut', link: 'L', dir: 'back', len: 8 }, { at: 7, type: 'path', link: 'L', dHid: 40 }];
    s.claim = 'Delay responses stop reaching the left yard computer. It keeps its last path delay and stays in SLAVE. When the path then gains 40 ns one way, the clock moves the full 40 ns, not 20, and the computer still reports offset 0. No flap is counted at either end: neither port ever left service. When the return direction comes back, the error falls to the usual 20 ns.';
    list.push(s);
    s = defaultsScenario(); s.name = 'one-way-cut-out';
    s.title = 'Silent one-way cut, office to yard (TR-0096 D4)';
    s.driftPpb = { L: 50, R: 0 };
    s.events = [{ at: 4, type: 'cut', link: 'L', dir: 'out', len: 8 }];
    s.claim = 'Nothing reaches the left yard computer. For two intervals it still says SLAVE while its clock runs free; on the third it gives up (a timeout: a decision taken on no evidence). The office never notices. The oscilloscope drifts 50 ns per second with a 50 ppb oscillator.';
    list.push(s);
    s = defaultsScenario(); s.name = 'grandmaster-switch';
    s.title = 'Grandmaster switch, staggered';
    s.gm = { A: { offset: -2 }, B: { offset: 4, lenM: null } };   // offset = how far the grandmaster is BEHIND true: A 2 ns ahead, B 4 ns behind
    s.evGap = 5;
    s.events = [{ at: 5, type: 'gm', link: 'L', to: 'B' }, { at: 9, type: 'gm', link: 'R', to: 'B' }];
    s.claim = 'Grandmaster A is 2 ns ahead of true, B is 4 ns behind. The left yard computer moves to B four intervals before the right one does. For those four intervals the lights are 6 ns apart, and two events 5 ns apart are stamped in the wrong order. Both computers report offset 0 throughout.';
    list.push(s);
    return list;
  }

  // ---------------------------------------------------------------- 6. the prediction sheet
  // Unknowns (none of them visible to either end of either link):
  //   C = (aL_cable - aR_cable)/2   half the difference of the two cables' one-way asymmetries, each cable counted
  //                                 with the office port it is plugged into (they move together in K3)
  //   P = (aL_phy - aR_phy)/2       half the difference of the two yard computers' transmit/receive timestamp asymmetries
  //   Z = zL - zR                    LED driver + LED + photodiode latency, left box minus right box
  //   Q                              oscilloscope channel skew (Q, not K, so as not to clash with the K1-K10 labels)
  // What the oscilloscope reads with the detector x metres right of the middle:
  //   te(x) = S + 2x/c,   S = C + P + Z + Q
  function predictionSheet(cfg) {
    cfg = cfg || {};
    var d = cfg.d != null ? cfg.d : 5, lenL = cfg.lenL || 100, lenR = cfg.lenR || 30;
    var fibreNsPerM = cfg.fibreNsPerM || 4.9, extraM = cfg.extraM || 20, ppb = cfg.ppb || 50;
    var g = 2 * d * C_NS_PER_M, dly = extraM * fibreNsPerM;
    function r(x) { return Math.round(x * 1000) / 1000; }
    return [
      { id: 'K1', title: 'Detector at the middle', setup: lenL + ' m and ' + lenR + ' m cables, detector midway between the lights (d = ' + d + ' m)',
        formula: 'te = S', ideal: 0, dependsOn: 'C, P, Z, Q', tests: 'With everything symmetric the reading is 0 whatever the cable lengths: PTP doing its job. Any other value is S, and nothing either yard computer reports says how S divides.' },
      { id: 'K2', title: 'Detector at the left light, then at the right light', setup: 'move the photodiode pair from x = -d to x = +d',
        formula: 'te(+d) - te(-d) = 4d/c', ideal: r(2 * g), dependsOn: 'nothing unknown', tests: 'A geometry check of the instrument: ' + r(2 * g) + ' ns exactly at d = ' + d + ' m. It calibrates the scope and its sign before anything else is believed.' },
      { id: 'K3', title: 'Swap the two cables between the yard computers', setup: 'computers stay where they are; the ' + lenL + ' m cable (with its office port) now reaches the right computer, the ' + lenR + ' m the left',
        formula: 'te = -C + P + Z + Q', ideal: 0, dependsOn: 'C, P, Z, Q', tests: '(K1 - K3)/2 = C, the cables\' share. With symmetric cables K3 = K1: cable length does not matter.' },
      { id: 'K4', title: 'Swap the scope channels', setup: 'left photodiode to channel 2, right to channel 1',
        formula: 'te = -(C + P + Z) + Q', ideal: 0, dependsOn: 'C, P, Z, Q', tests: '(K1 + K4)/2 = Q, the scope\'s own skew, removed from everything after.' },
      { id: 'K5', title: 'Swap the two yard computers, each with its own LED', setup: 'cables stay where they are; the two computers change places, each taking its LED with it',
        formula: 'te = C - P - Z + Q', ideal: 0, dependsOn: 'C, P, Z, Q', tests: 'With K1, K3 and K4 this gives P + Z, but never P and Z apart: the timestamping asymmetry and the light-path latency travel together in one box. Separating them needs a direct LED latency calibration.' },
      { id: 'K6', title: 'Insert a known one-way delay', setup: 'split the left link into two simplex fibres and make the office-to-yard one ' + extraM + ' m longer (' + r(dly) + ' ns at ' + fibreNsPerM + ' ns/m)',
        formula: 'te shifts by +Δ/2; both yard computers still report 0', ideal: r(dly / 2), dependsOn: 'nothing unknown', tests: 'The central prediction: the scope moves by ' + r(dly / 2) + ' ns and nothing in either clock-setting exchange changes except the round trip, which grows by ' + r(dly) + ' ns.' },
      { id: 'K7', title: 'Unplug and replug the left cable (a flap)', setup: 'pull the left cable for a few seconds, then reconnect',
        formula: 'te_after - te_before = (change in the left link\'s asymmetry)/2', ideal: 0, dependsOn: 'how the PHY re-locks', tests: 'If the PHY re-locks with the same internal delays the scope returns to K1. Any change shows on the scope and not in either yard computer\'s report. Its size cannot be predicted from outside the PHY; that it is invisible to the yard computer can.' },
      { id: 'K8', title: 'Cut only the yard-to-office fibre, then lengthen the office-to-yard fibre', setup: 'K6 hardware; disconnect the return fibre first',
        formula: 'te shifts by the full Δ, not Δ/2', ideal: r(dly), dependsOn: 'the yard computer keeping its last path delay (linuxptp does)', tests: 'Without Delay_Resp the yard computer keeps the old mean path delay and stays in SLAVE. The scope moves ' + r(dly) + ' ns. Compare K6: the same hardware change, twice the error, and the same report of 0.' },
      { id: 'K9', title: 'Cut only the office-to-yard fibre', setup: 'disconnect the outgoing fibre at the office',
        formula: 'te(t) = te0 + y t, y = the left oscillator\'s frequency error', ideal: null, dependsOn: 'y', tests: 'The left computer says SLAVE until its announce-receipt timeout, then holds over. The office notices nothing: one end down, one end up. With y = ' + ppb + ' ppb the scope drifts ' + ppb + ' ns per second.' },
      { id: 'K10', title: 'Two grandmasters, switch one yard computer', setup: 'a second office computer B; move the left yard computer from A to B',
        formula: 'te steps by (gB - gA) + (change in left path asymmetry)/2, g = how far each grandmaster runs behind true', ideal: null, dependsOn: 'gB - gA', tests: 'Both yard computers report 0 before and after the switch; the scope steps. Events closer together than the step are stamped in the wrong order.' }
    ];
  }

  // ---------------------------------------------------------------- self-checks for this file
  function scenarioChecks() {
    var out = [], tol = 1e-6, i, j, p, ok;
    ok = true;
    for (i = 0; i <= 9; i++) for (j = -4; j <= 4; j++) {
      p = Rig.defaults(); p.epsL = 0.05 + 0.1 * i; p.hidL = 1000 * j;
      var v = ntpView(p);
      if (!v.left.inside || !v.right.inside) ok = false;
      if (v.te < v.scopeLo - tol || v.te > v.scopeHi + tol) ok = false;
      if (Math.abs(v.left.thetaHat) > tol) ok = false;
    }
    out.push(['NTP view: theta-hat 0 and the true offset inside +/- delta/2 for every split and hidden delay', ok]);
    var P = presets(), res, s;
    res = run(P[0]); s = res.samples;
    out.push(['Flap +40 ns one way: scope moves 20 ns, both yard computers report 0 before and after, one yellow flap at each end of the left link',
      Math.abs(s[2].te) < tol && Math.abs(s[12].te - 20) < tol && s[2].L.reported === 0 && s[12].L.reported === 0 &&
      res.classification.L.yard.flaps.length === 1 && res.classification.L.yard.flaps[0].colour === 'yellow' &&
      res.classification.L.office.flaps.length === 1]);
    res = run(P[1]); s = res.samples;
    out.push(['Back-direction cut, then +40 ns one way: clock moves the full 40 ns, yard stays SLAVE and reports 0',
      Math.abs(s[8].te - 40) < tol && s[8].L.yard === 'SLAVE' && s[8].L.reported === 0 && s[8].L.basis === 'inferred' &&
      Math.abs(s[14].te - 20) < tol]);
    res = run(P[2]); s = res.samples;
    out.push(['Forward-direction cut: SLAVE for two silent intervals, HOLDOVER on the third (a GUESS), office still MASTER, scope drifts 50 ns per interval',
      s[5].L.yard === 'SLAVE' && s[6].L.yard === 'HOLDOVER' && s[6].L.office === 'MASTER' && Math.abs(s[6].te - 150) < tol &&
      res.classification.L.yard.G === 1 && res.classification.L.yard.flaps[0].colour === 'yellow']);
    res = run(P[3]); s = res.samples;
    out.push(['Staggered grandmaster switch (A +2, B -4): scope 0, then 6 ns for four intervals, then 0; events 5 ns apart invert only in the window',
      Math.abs(s[4].te) < tol && Math.abs(s[6].te - 6) < tol && Math.abs(s[10].te) < tol &&
      !s[4].inverted && s[6].inverted && !s[10].inverted]);
    var sk = defaultsScenario(); sk.resumeSkip = true; sk.events = [{ at: 2, type: 'cut', link: 'L', dir: 'out', len: 5 }];
    res = run(sk);
    out.push(['Resume from holdover without recalibration is a skip: one red flap',
      res.classification.L.yard.flaps.length === 1 && res.classification.L.yard.flaps[0].colour === 'red']);
    var ps = predictionSheet({ d: 5 });
    out.push(['Prediction K2: detector moved light to light reads 4d/c = 66.713 ns at d = 5 m', Math.abs(ps[1].ideal - 66.713) < 0.001]);
    p = Rig.defaults(); p.hidL = 98; var st = Rig.derive(p);
    out.push(['Prediction K6 agrees with the rig model: 98 ns extra one way moves the scope 49 ns, both report 0',
      Math.abs(st.te - 49) < tol && Math.abs(st.left.offsetPTP) < tol && Math.abs(ps[5].ideal - 49) < tol]);
    return out;
  }

  return { version: VERSION, ntpOf: ntpOf, ntpView: ntpView, pathOf: pathOf, run: run, classify: classify, classifyEnd: classifyEnd,
           parseDesc: parseDesc, DESC_SLAVE: DESC_SLAVE, DESC_MASTER: DESC_MASTER, defaultsScenario: defaultsScenario,
           presets: presets, predictionSheet: predictionSheet, manifest: manifest, toJSONL: toJSONL,
           scenarioChecks: scenarioChecks };
});
