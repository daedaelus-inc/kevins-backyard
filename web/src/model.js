// model.js -- Kevin's Backyard (web), DAEDAELUS. v0.2.0, 02026-DEC-09 (v0.1.0, 02026-DEC-07: the yard).
// A line-for-line port of RigModel.swift from the DAEDAELUS Mac rig app, v0.8.2.
// All times in nanoseconds. The office clock (TT) is the reference.
//
// One link (office <-> yard over one cable):
//   out  = eps * RTT0 + max(hid, 0)        office -> yard
//   back = (1 - eps) * RTT0 + max(-hid, 0) yard -> office
//   RTT  = out + back                      the only thing either end can measure
//   theta = out - RTT/2   (PTP compensating)   or   theta = out   (compensation off)
//   theta is how far the yard clock is behind the office clock. Neither end can see it.
// The air path between the two yard computers (distance 2d, detector at x = s*d from the middle):
//   airL = 2 * epsAir * (d + x) / c        left light  -> detector
//   airR = 2 * (1 - epsAir) * (d - x) / c  right light -> detector
// What the oscilloscope shows:
//   te = (thetaL - thetaR) + (airL - airR)
//
// Keep this file in step with RigModel.swift. test/model.test.js runs the same seven
// identities the Mac app shows in its footer; both must pass before either is released.
(function (root, factory) {
  if (typeof module === 'object' && module.exports) module.exports = factory();
  else root.Rig = factory();
})(typeof self !== 'undefined' ? self : this, function () {
  'use strict';
  var nsPerMCable = 5.0;          // Cat 5, about two thirds of c
  var nsPerMAir = 3.33564095;     // 1/c
  var turnaround = 120.0;
  var tSync = 100.0;

  function defaults() {
    return { lenL: 100, lenR: 30, epsL: 0.5, epsR: 0.5, epsAir: 0.5, hidL: 0, hidR: 0, d: 5,
             scope: 0, compensate: true, lockGauge: false, kappa: 0, evGap: 1000 };
  }
  function clampEps(e) { return Math.min(0.999, Math.max(0.001, e)); }

  function link(r0, eps, hid, comp) {
    var out = eps * r0 + Math.max(hid, 0);
    var back = (1 - eps) * r0 + Math.max(-hid, 0);
    var rtt = out + back;
    var theta = comp ? out - rtt / 2 : out;
    var t1 = tSync;
    var t2True = t1 + out;
    var t3True = t2True + turnaround;
    var t4 = t3True + back;
    var t2Read = t2True - theta;
    var t3Read = t3True - theta;
    var offset = ((t2Read - t1) - (t4 - t3Read)) / 2;
    return { rtt0: r0, eps: eps, out: out, back: back, rtt: rtt, mean: rtt / 2, theta: theta,
             offsetPTP: offset, t1: t1, t2True: t2True, t3True: t3True, t4: t4,
             t2Read: t2Read, t3Read: t3Read };
  }

  function derive(p) {
    var r0L = 2 * nsPerMCable * p.lenL;
    var r0R = 2 * nsPerMCable * p.lenR;
    var eL = p.epsL, eR = p.epsR, eA = p.epsAir;
    if (p.lockGauge) {
      var shift = p.kappa * p.d * nsPerMAir;
      eL = 0.5 + shift / r0L;
      eR = 0.5 - shift / r0R;
      eA = (1 - p.kappa) / 2;
    }
    eL = clampEps(eL); eR = clampEps(eR); eA = clampEps(eA);
    var l = link(r0L, eL, p.hidL, p.compensate);
    var r = link(r0R, eR, p.hidR, p.compensate);
    var x = p.scope * p.d;
    var airL = 2 * eA * (p.d + x) * nsPerMAir;
    var airR = 2 * (1 - eA) * (p.d - x) * nsPerMAir;
    var dTheta = l.theta - r.theta;
    var te = dTheta + airL - airR;
    // te(x) = dTheta + (2x + 2d(2 epsAir - 1)) / c ; solve te = 0 for x
    var x0 = -(dTheta / nsPerMAir + 2 * p.d * (2 * eA - 1)) / 2;
    var s0 = x0 / p.d;
    var sZero = Math.abs(s0) <= 1 ? s0 : null;
    var lowTheta = Math.min(l.theta, r.theta);
    var tSecond = Math.max(l.t4, r.t4) + 300 + Math.max(0, -lowTheta);
    var fireL = tSecond + l.theta;
    var fireR = tSecond + r.theta;
    var arrL = fireL + airL;
    var arrR = fireR + airR;
    var cycle = Math.max(arrL, arrR) + 700;
    return { left: l, right: r, epsAir: eA, airL: airL, airR: airR, te: te, sZero: sZero,
             tSecond: tSecond, fireL: fireL, fireR: fireR, arrL: arrL, arrR: arrR, cycle: cycle };
  }

  // 0 waiting, 1 time message in flight or being turned round, 2 reply in flight, 3 clock set, 4 light on
  function phase(t, ls, fire) {
    if (t < ls.t1) return 0;
    if (t < ls.t3True) return 1;
    if (t < ls.t4) return 2;
    if (t < fire) return 3;
    return 4;
  }

  // What a system that trusts the two clocks would conclude.
  //   One-way latency as a trace reports it = receive stamp - send stamp.
  //   Ordering test: one event in each yard computer; the left one really happens evGap after the right one.
  //     gapStamp = evGap - (thetaL - thetaR)      gapScope = evGap + (airL - airR)
  //   All gaps are (left minus right); positive = the right one first.
  function consequence(p, st) {
    var l = st.left, r = st.right;
    return { traceOutL: l.t2Read - l.t1, traceBackL: l.t4 - l.t3Read,
             traceOutR: r.t2Read - r.t1, traceBackR: r.t4 - r.t3Read,
             gapTrue: p.evGap, gapStamp: p.evGap - (l.theta - r.theta),
             gapScope: p.evGap + (st.airL - st.airR) };
  }

  // The identities the rig must satisfy. Shown live in the Expert footer.
  function selfChecks() {
    var out = [], tol = 1e-6, i, j, p, st;
    var ok1 = true, pairs = [[100, 30], [30, 100], [150, 10], [42, 42]];
    for (i = 0; i < pairs.length; i++) {
      p = defaults(); p.lenL = pairs[i][0]; p.lenR = pairs[i][1];
      if (Math.abs(derive(p).te) > tol) ok1 = false;
    }
    out.push(['All splits one half: gap = 0 at the middle, whatever the cable lengths', ok1]);

    var ok2 = true;
    for (i = 0; i <= 12; i++) for (j = 0; j <= 8; j++) {
      p = defaults(); p.lockGauge = true; p.kappa = -0.9 + 0.15 * i; p.scope = -1 + 0.25 * j;
      var want = 2 * p.scope * p.d * nsPerMAir;
      if (Math.abs(derive(p).te - want) > tol) ok2 = false;
    }
    out.push(['One convention for every path: gap = 2x/c for every kappa (gauge invariance)', ok2]);

    var ok3 = true;
    for (i = 0; i <= 9; i++) {
      p = defaults(); p.epsL = 0.05 + 0.1 * i; p.hidR = -1500; st = derive(p);
      if (Math.abs(st.left.rtt - 1000) > tol) ok3 = false;
      if (Math.abs(st.left.offsetPTP) > tol) ok3 = false;
      if (Math.abs(st.right.offsetPTP) > tol) ok3 = false;
    }
    out.push(['Each end sees the same round trip and PTP offset 0, whatever the split or hidden delay', ok3]);

    p = defaults(); p.hidL = 4000; st = derive(p);
    out.push(['4000 ns hidden one way: both ends read offset 0, the oscilloscope reads 2000 ns',
              Math.abs(st.te - 2000) < tol && Math.abs(st.left.offsetPTP) < tol]);

    p = defaults(); p.lenL = 30; p.compensate = false;
    var ok5a = Math.abs(derive(p).te) < tol;
    p.epsL = 0.6; p.epsR = 0.4; st = derive(p);
    var ok5b = Math.abs(st.left.rtt - st.right.rtt) < tol && Math.abs(st.te - 60) < tol;
    out.push(['Equal round trips, compensation off: gap = 0 only if the two splits are equal', ok5a && ok5b]);

    var ok6 = true;
    for (i = 0; i <= 16; i++) for (j = 0; j <= 4; j++) {
      p = defaults(); p.hidL = -4000 + 500 * i; p.epsL = 0.1 + 0.2 * j; st = derive(p);
      var c6 = consequence(p, st), half = st.left.rtt / 2;
      if (Math.abs(c6.traceOutL - half) > tol) ok6 = false;
      if (Math.abs(c6.traceBackL - half) > tol) ok6 = false;
    }
    out.push(['One-way latency from the two timestamps is half the round trip, both ways, whatever is hidden', ok6]);

    p = defaults();
    var c7a = consequence(p, derive(p));
    p.hidL = 4000;
    var c7b = consequence(p, derive(p));
    out.push(["4000 ns hidden: two events 1000 ns apart are stamped in the opposite order to the oscilloscope's",
              Math.abs(c7a.gapStamp - 1000) < tol && Math.abs(c7a.gapScope - 1000) < tol &&
              Math.abs(c7b.gapStamp + 1000) < tol && Math.abs(c7b.gapScope - 1000) < tol]);
    return out;
  }

  // ---- Scale (v0.2.0, web only for now; to move into the shared Swift library) ----
  // One link, from a back yard to the Moon. The round trip is measured exactly by one clock.
  // How it divides between the way out and the way back cannot be measured. Each end assumes half.
  //   rtt   = 2 * metres * nsPerM            share = fraction of rtt spent going out (unknowable)
  //   theta = share * rtt - rtt / 2         the real clock error; PTP reports 0 for every share
  //   largest hidden error = rtt / 2        (share at 0 or 1)
  // It reuses link() unchanged: scaleLink(rung, share) = link(rtt, share, 0, true).
  var RUNGS = [
    { key: 'yard',  name: 'A back yard',               metres: 100,       nsPerM: nsPerMCable, medium: 'cable',
      note: 'The rig above. A cable across a yard.' },
    { key: 'dc',    name: 'Across a datacenter',       metres: 2000,      nsPerM: nsPerMCable, medium: 'fibre',
      note: 'Two kilometres of fibre between buildings on one campus.' },
    { key: 'metro', name: 'Across a city',             metres: 80000,     nsPerM: nsPerMCable, medium: 'fibre',
      note: 'Eighty kilometres of metro fibre.' },
    { key: 'wan',   name: 'One cloud region to another', metres: 1000000, nsPerM: nsPerMCable, medium: 'fibre',
      note: 'A thousand kilometres of long-haul fibre.' },
    { key: 'geo',   name: 'Up to a geostationary satellite', metres: 35786000, nsPerM: nsPerMAir, medium: 'radio',
      note: 'Straight up, 35,786 km, at the speed of light.' },
    { key: 'moon',  name: 'To the Moon',               metres: 384400000, nsPerM: nsPerMAir, medium: 'light',
      note: 'A laser pulse to a reflector on the Moon and back.' }
  ];
  function rungs() { return RUNGS.slice(); }
  function scaleLink(rung, share) { return link(2 * rung.metres * rung.nsPerM, clampEps(share), 0, true); }
  function scaleChecks() {
    var out = [], tol = 1e-9, i, j, ok1 = true, ok2 = true, ok3 = true;
    for (i = 0; i < RUNGS.length; i++) for (j = 1; j <= 99; j++) {
      var r = RUNGS[i], s = j / 100, l = scaleLink(r, s), rtt = 2 * r.metres * r.nsPerM;
      if (Math.abs(l.rtt - rtt) > tol * rtt) ok1 = false;
      if (Math.abs(l.offsetPTP) > tol * rtt) ok2 = false;
      if (Math.abs(l.theta - (s - 0.5) * rtt) > tol * rtt || Math.abs(l.theta) > rtt / 2) ok3 = false;
    }
    out.push(['Scale: every rung measures the same round trip whatever the split', ok1]);
    out.push(['Scale: every rung, every split, PTP reports offset 0', ok2]);
    out.push(['Scale: the real clock error is (share - 1/2) x round trip, never more than half the round trip', ok3]);
    return out;
  }
  // Times for people: ns, us, ms or s, three significant figures.
  function fmtTime(ns) {
    var a = Math.abs(ns), sgn = ns < 0 ? '-' : '';
    function f(v) { return v >= 100 ? v.toFixed(0) : v >= 10 ? v.toFixed(1) : v.toFixed(2); }
    if (a < 1e3) return sgn + f(a) + ' ns';
    if (a < 1e6) return sgn + f(a / 1e3) + ' \u00b5s';
    if (a < 1e9) return sgn + f(a / 1e6) + ' ms';
    return sgn + f(a / 1e9) + ' s';
  }

  return { version: '0.2.0', modelOf: "Mac rig app 0.8.2", nsPerMCable: nsPerMCable, nsPerMAir: nsPerMAir,
           defaults: defaults, link: link, derive: derive, phase: phase,
           consequence: consequence, selfChecks: selfChecks,
           rungs: rungs, scaleLink: scaleLink, scaleChecks: scaleChecks, fmtTime: fmtTime };
});
