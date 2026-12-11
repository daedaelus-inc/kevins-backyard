// Run: node test/model.test.js   (exit code 0 = pass)
// The same seven identities as the Mac app's footer, plus fixed numbers read off the Mac app.
const R = require('../src/model.js');
let ok = true;
for (const [name, pass] of R.selfChecks()) { console.log((pass ? 'PASS  ' : 'FAIL  ') + name); ok = ok && pass; }
const near = (a, b) => Math.abs(a - b) < 1e-6;
function expect(name, cond) { console.log((cond ? 'PASS  ' : 'FAIL  ') + name); ok = ok && cond; }
let p = R.defaults(), st = R.derive(p);
expect('default yard: round trips 1000 / 300 ns', near(st.left.rtt, 1000) && near(st.right.rtt, 300));
expect('default yard: assumed each way 500 / 150 ns', near(st.left.mean, 500) && near(st.right.mean, 150));
expect('default yard: gap 0, both clock errors 0', near(st.te, 0) && near(st.left.theta, 0) && near(st.right.theta, 0));
p.hidL = 4000; st = R.derive(p); const c = R.consequence(p, st);
expect('hidden 4000: round trip 5000, traced 2500 each way, really 4500 / 500', near(st.left.rtt, 5000) && near(c.traceOutL, 2500) && near(c.traceBackL, 2500) && near(st.left.out, 4500) && near(st.left.back, 500));
expect('hidden 4000: left clock really behind by 2000, reports 0', near(st.left.theta, 2000) && near(st.left.offsetPTP, 0));
expect('hidden 4000: stamps say LEFT first by 1000, oscilloscope says RIGHT first by 1000', near(c.gapStamp, -1000) && near(c.gapScope, 1000));
p = R.defaults(); p.scope = 1; st = R.derive(p);
expect('detector at the right light: gap = 2d/c = 33.36 ns', Math.abs(st.te - 33.3564095) < 1e-6);
for (const [name, pass] of R.scaleChecks()) expect(name, pass);
const rg = R.rungs(), byKey = k => rg.find(r => r.key === k);
let L = R.scaleLink(byKey('yard'), 0.5);
expect('scale, yard: round trip 1000 ns (same as the rig above), error 0 at half', near(L.rtt, 1000) && near(L.theta, 0));
L = R.scaleLink(byKey('moon'), 0.5);
expect('scale, Moon: round trip 2.5645 s', Math.abs(L.rtt / 1e9 - 2.5645) < 1e-4);
L = R.scaleLink(byKey('moon'), 0.35);
expect('scale, Moon, 35% out: real error -0.385 s, PTP reports 0', Math.abs(L.theta / 1e9 + 0.38468) < 1e-4 && Math.abs(L.offsetPTP) < 1e-3);
L = R.scaleLink(byKey('geo'), 0.5);
expect('scale, geostationary: round trip 238.7 ms', Math.abs(L.rtt / 1e6 - 238.74) < 0.01);
expect('fmtTime: 1000 ns, 20 us, 2.56 s', R.fmtTime(1000) === '1.00 \u00b5s' && R.fmtTime(20000) === '20.0 \u00b5s' && R.fmtTime(2.5645e9) === '2.56 s');
const B = require('../src/scenarios.js');
for (const [name, pass] of B.scenarioChecks()) expect(name, pass);
console.log(ok ? 'ALL PASS' : 'FAILED'); process.exit(ok ? 0 : 1);
