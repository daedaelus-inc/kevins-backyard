// check-js.js -- the JavaScript model against conformance/vectors.json and scenario-vectors.json.
// Exit 0 = conforms. Runs the same on macOS, Linux and Windows (Node 14 or later).
'use strict';
const V = require('./vectors.json'), S = require('./scenario-vectors.json');
const R = require('../web/src/model.js'), B = require('../web/src/scenarios.js');
let fails = 0, n = 0;
function close(a, b) { if (a === null || b === null || a === undefined || b === undefined) return a == b; return Math.abs(a - b) <= V.tolerance.abs + V.tolerance.rel * Math.abs(b); }
function cmp(where, got, want) { for (const k of Object.keys(want)) { n++; if (!close(got[k], want[k])) { fails++; console.log(`FAIL ${where}.${k}: got ${got[k]} want ${want[k]}`); } } }
for (const c of V.cases) {
  const st = R.derive(c.input), cs = R.consequence(c.input, st);
  cmp(c.name + ' left', st.left, c.output.left); cmp(c.name + ' right', st.right, c.output.right);
  cmp(c.name + ' state', st, c.output.state); cmp(c.name + ' consequence', cs, c.output.consequence);
}
for (const [name, ok] of R.selfChecks()) { n++; if (!ok) { fails++; console.log('FAIL self-check: ' + name); } }
for (const p of S.presets) {
  const sc = B.presets().find(x => x.name === p.name), r = B.run(sc);
  p.samples.forEach((s, i) => { n++; const g = r.samples[i]; if (!close(g.te, s.te) || g.L.yard !== s.L.yard || g.inverted !== s.inverted) { fails++; console.log(`FAIL scenario ${p.name} interval ${i}`); } });
  for (const k of ['L', 'R']) for (const e of ['yard', 'office']) { n++;
    const got = r.classification[k][e].flaps.map(f => f.colour + ':' + f.path.join('>')).join(','), want = p.flaps[k][e].map(f => f.colour + ':' + f.path.join('>')).join(',');
    if (got !== want) { fails++; console.log(`FAIL scenario ${p.name} ${k} ${e}: ${got} vs ${want}`); } }
}
console.log(fails ? `JavaScript model: ${fails} of ${n} checks FAILED` : `JavaScript model conforms: ${n} checks`);
process.exit(fails ? 1 : 0);
