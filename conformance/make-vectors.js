// make-vectors.js -- writes conformance/vectors.json: the contract every implementation of the
// Kevin's Backyard model must meet (JavaScript, Swift, and any future Python, Rust or C port).
// Inputs are rig parameters; outputs are every number derive() and consequence() produce.
// Regenerate ONLY when the model is meant to change, and say why in the commit message:
//   node conformance/make-vectors.js
'use strict';
const fs = require('fs'), path = require('path');
const R = require('../web/src/model.js'), B = require('../web/src/scenarios.js');
const LINK = ['rtt0', 'eps', 'out', 'back', 'rtt', 'mean', 'theta', 'offsetPTP', 't1', 't2True', 't3True', 't4', 't2Read', 't3Read'];
const STATE = ['epsAir', 'airL', 'airR', 'te', 'sZero', 'tSecond', 'fireL', 'fireR', 'arrL', 'arrR', 'cycle'];
const CONS = ['traceOutL', 'traceBackL', 'traceOutR', 'traceBackR', 'gapTrue', 'gapStamp', 'gapScope'];
function pick(o, keys) { const r = {}; for (const k of keys) r[k] = o[k] === undefined ? null : o[k]; return r; }
const cases = [];
function add(name, change) {
  const p = Object.assign(R.defaults(), change), st = R.derive(p), c = R.consequence(p, st);
  cases.push({ name, input: p, output: { left: pick(st.left, LINK), right: pick(st.right, LINK), state: pick(st, STATE), consequence: pick(c, CONS) } });
}
add('default yard', {});
add('cables swapped', { lenL: 30, lenR: 100 });
add('equal cables, compensation off', { lenL: 30, compensate: false });
add('equal cables, compensation off, splits 0.6 / 0.4', { lenL: 30, compensate: false, epsL: 0.6, epsR: 0.4 });
add('hide 4000 ns out on the left', { hidL: 4000 });
add('hide 4000 ns back on the right', { hidR: -4000 });
add('timestamp paper step 1', { hidL: 1500 });
add('detector at the right light', { scope: 1 });
add('detector at the left light, d = 8', { scope: -1, d: 8 });
add('air split 0.3, detector at 0.4', { epsAir: 0.3, scope: 0.4 });
for (const k of [-0.9, -0.3, 0, 0.45, 0.9]) add('one convention, kappa ' + k + ', detector at 0.5', { lockGauge: true, kappa: k, scope: 0.5 });
for (const e of [0.05, 0.25, 0.75, 0.95]) add('left split ' + e + ' with 1500 ns hidden back on the right', { epsL: e, hidR: -1500 });
add('clamped split (eps 1.2 -> 0.999)', { epsL: 1.2 });
add('ordering gap -2500', { evGap: -2500, hidL: 3000 });
const selfChecks = R.selfChecks().map(([n, ok]) => ({ name: n, pass: ok }));
const out = { contract: "Kevin's Backyard model conformance", model: R.version, units: 'ns, m', tolerance: { abs: 1e-6, rel: 1e-9 },
              note: 'Every implementation must reproduce every output within tolerance, and every selfCheck must pass. sZero null means no zero inside the rig.',
              cases, selfChecks };
fs.writeFileSync(path.join(__dirname, 'vectors.json'), JSON.stringify(out, null, 1) + '\n');
// Scenario results: the contract for the Swift port of scenarios.js (not yet ported).
const sc = B.presets().map(p => { const r = B.run(p); return { name: p.name, samples: r.samples.map(s => ({ epoch: s.epoch, te: s.te, L: s.L, R: s.R, inverted: s.inverted })),
  flaps: Object.fromEntries(['L', 'R'].map(k => [k, Object.fromEntries(['yard', 'office'].map(e => [e, r.classification[k][e].flaps.map(f => ({ path: f.path, colour: f.colour, outcome: f.outcome, G: f.G }))]))])) }; });
fs.writeFileSync(path.join(__dirname, 'scenario-vectors.json'), JSON.stringify({ contract: "Kevin's Backyard scenarios", version: B.version, presets: sc }, null, 1) + '\n');
console.log(`vectors.json: ${cases.length} cases, ${selfChecks.length} self-checks; scenario-vectors.json: ${sc.length} presets`);
