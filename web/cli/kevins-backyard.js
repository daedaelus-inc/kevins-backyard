#!/usr/bin/env node
// kevins-backyard.js -- the command-line simulator of Kevin's Backyard. DAEDAELUS, v0.3.0, 02026-DEC-11.
// Needs only Node.js (any version from 14 on). No packages, no network. Every number it prints is MODELLED.
//
//   node cli/kevins-backyard.js presets                       list the built-in experiments
//   node cli/kevins-backyard.js run <preset|file.json> [--out DIR]
//        run one experiment; writes DIR/trace.jsonl (TR-0096 Appendix B transitions), DIR/samples.jsonl
//        (one line per sync interval), DIR/manifest.json (TR-0096 5.3) and DIR/summary.md
//   node cli/kevins-backyard.js template > my-experiment.json  a scenario file to edit and run
//   node cli/kevins-backyard.js predict [--d 5 --lenL 100 --lenR 30 --extraM 20 --fibre 4.9 --ppb 50]
//        the pre-registered prediction sheet, as Markdown
//   node cli/kevins-backyard.js ntp [--lenL 100 --lenR 30 --epsL 0.5 --epsR 0.5 --hidL 0 --hidR 0]
//        the four NTP timestamps of each link and the interval the true offset must lie in
//   node cli/kevins-backyard.js classify <description.desc> <trace.jsonl>
//        TR-0096 section 3.8 on your own link: flaps, conformance, evidence, colour, per link end
'use strict';
const fs = require('fs'), path = require('path');
const Rig = require('../src/model.js'), B = require('../src/scenarios.js');
const argv = process.argv.slice(2), cmd = argv[0];
function opt(name, dflt) { const i = argv.indexOf('--' + name); return i >= 0 ? argv[i + 1] : dflt; }
function num(name, dflt) { const v = opt(name, null); return v == null ? dflt : Number(v); }
const f1 = x => (x == null ? '-' : (Math.round(x * 10) / 10).toFixed(1));

function summary(res) {
  const L = [];
  L.push(`# Kevin's Backyard: ${res.scenario.title || res.name}`, '');
  L.push('MODELLED. A prediction from stated parameters; nothing here was measured.', '');
  if (res.scenario.claim) L.push(res.scenario.claim, '');
  L.push('| interval | left yard | right yard | left reports | right reports | left clock really behind | right clock really behind | oscilloscope | stamps vs scope |');
  L.push('|---|---|---|---|---|---|---|---|---|');
  for (const s of res.samples)
    L.push(`| ${s.epoch} | ${s.L.yard} (${s.L.basis || '-'}) | ${s.R.yard} | ${s.L.reported == null ? 'no sync' : f1(s.L.reported)} | ${s.R.reported == null ? 'no sync' : f1(s.R.reported)} | ${f1(s.L.E)} | ${f1(s.R.E)} | ${f1(s.te)} ns | ${s.inverted ? 'INVERTED' : 'agree'} |`);
  L.push('', '## TR-0096 characterization (section 3.8, run on the trace)', '');
  for (const side of ['L', 'R']) for (const end of ['yard', 'office']) {
    const c = res.classification[side][end];
    const fl = c.flaps.map(f => `${f.colour} [${f.path.join(' > ')}] ${f.outcome}${f.G ? ', G=' + f.G : ''}`).join('; ') || 'no flaps';
    L.push(`- ${side === 'L' ? 'left' : 'right'} link, ${end} end: ${fl}${c.openOutage ? '; OPEN OUTAGE at ' + c.openOutage.path.slice(-1)[0] : ''}`);
  }
  return L.join('\n') + '\n';
}

if (cmd === 'presets') {
  for (const p of B.presets()) console.log(`${p.name.padEnd(26)} ${p.title}`);
} else if (cmd === 'template') {
  const t = B.defaultsScenario(); t.name = 'my-experiment'; t.title = 'My experiment';
  t.events = [{ at: 4, type: 'flap', link: 'L', down: 2, dHid: 40 }];
  t._help = { types: { flap: '{at, link, down, dHid, dLen}', cut: '{at, link, dir: out|back, len}', path: '{at, link, dHid, dLen}', gm: '{at, link, to: A|B}' },
              units: 'ns, metres, sync intervals', rig: 'lenL, lenR (m), epsL, epsR (hidden split, 0.5 = even), hidL, hidR (hidden one-way ns), d (m), scope (-1..1)' };
  console.log(JSON.stringify(t, null, 1));
} else if (cmd === 'run') {
  const what = argv[1]; if (!what) { console.error('run <preset|file.json>'); process.exit(2); }
  let sc = B.presets().find(p => p.name === what);
  if (!sc) sc = Object.assign(B.defaultsScenario(), JSON.parse(fs.readFileSync(what, 'utf8')));
  const res = B.run(sc), out = opt('out', null);
  if (out) {
    fs.mkdirSync(out, { recursive: true });
    fs.writeFileSync(path.join(out, 'trace.jsonl'), B.toJSONL(res.trace));
    fs.writeFileSync(path.join(out, 'samples.jsonl'), B.toJSONL(res.samples));
    fs.writeFileSync(path.join(out, 'manifest.json'), JSON.stringify(B.manifest(res), null, 1) + '\n');
    fs.writeFileSync(path.join(out, 'ptp-slave.desc'), B.DESC_SLAVE + '\n');
    fs.writeFileSync(path.join(out, 'ptp-master.desc'), B.DESC_MASTER + '\n');
    fs.writeFileSync(path.join(out, 'summary.md'), summary(res));
    console.log(`wrote ${out}/: trace.jsonl (${res.trace.length} transitions), samples.jsonl (${res.samples.length}), manifest.json, summary.md, 2 descriptions`);
  } else process.stdout.write(summary(res));
} else if (cmd === 'predict') {
  const cfg = { d: num('d', 5), lenL: num('lenL', 100), lenR: num('lenR', 30), extraM: num('extraM', 20), fibreNsPerM: num('fibre', 4.9), ppb: num('ppb', 50) };
  console.log("# Kevin's Backyard: what the oscilloscope will read (pre-registered prediction)\n");
  console.log(`MODELLED, ${new Date().toISOString().slice(0, 10)}. Unknowns: C = difference of the two cables' one-way asymmetry (each with its office port) / 2, P = difference of the two yard computers' timestamping asymmetry / 2, Z = LED + photodiode latency difference, Q = scope channel skew. te(x) = S + 2x/c, S = C + P + Z + Q.\n`);
  console.log('| # | experiment | prediction | if everything were symmetric | depends on | what it tests |\n|---|---|---|---|---|---|');
  for (const k of B.predictionSheet(cfg)) console.log(`| ${k.id} | ${k.title}: ${k.setup} | ${k.formula} | ${k.ideal == null ? '-' : k.ideal + ' ns'} | ${k.dependsOn} | ${k.tests} |`);
} else if (cmd === 'ntp') {
  const p = Rig.defaults();
  for (const k of ['lenL', 'lenR', 'epsL', 'epsR', 'hidL', 'hidR', 'd', 'scope']) p[k] = num(k, p[k]);
  const v = B.ntpView(p);
  for (const [nm, n] of [['left', v.left], ['right', v.right]])
    console.log(`${nm}: T1 ${f1(n.T1)}  T2 ${f1(n.T2)}  T3 ${f1(n.T3)}  T4 ${f1(n.T4)}  theta-hat ${f1(n.thetaHat)}  delta ${f1(n.delta)}  true offset in [${f1(n.lo)}, ${f1(n.hi)}]  actual ${f1(n.trueOffset)} (${Math.round(100 * n.used)}% of the half-width)`);
  console.log(`oscilloscope: ${f1(v.te)} ns; all the two exchanges can say is that it lies in [${f1(v.scopeLo)}, ${f1(v.scopeHi)}]`);
} else if (cmd === 'classify') {
  const d = B.parseDesc(fs.readFileSync(argv[1], 'utf8'));
  const recs = fs.readFileSync(argv[2], 'utf8').split('\n').filter(Boolean).map(l => JSON.parse(l));
  const groups = {};
  for (const r of recs) (groups[r.link + ' / ' + r.end] = groups[r.link + ' / ' + r.end] || []).push(r);
  for (const [g, rs] of Object.entries(groups)) {
    const c = B.classifyEnd(rs, d);
    console.log(`${g}: ${rs.length} transitions, ${c.flaps.length} flaps, G = ${c.G}, sequence gaps ${c.seqGaps}${c.openOutage ? ', open outage' : ''}`);
    for (const f of c.flaps) console.log(`   ${f.colour.padEnd(6)} ${f.path.join(' > ')}  (${f.outcome}${f.nonconf ? ', ' + f.nonconf + ' nonconforming' : ''})`);
  }
} else {
  console.log(fs.readFileSync(__filename, 'utf8').split('\n').slice(1, 17).map(l => l.replace(/^\/\/ ?/, '')).join('\n'));
}
