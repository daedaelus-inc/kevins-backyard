# Kevin's Backyard (web + command line)

Version 0.3.0, 02026-DEC-11. Named for Kevin Stanton, with his permission (Mulligan Stew, 02026-DEC-11). Formerly "Backyard PTP".
MODELLED: Kevin has not built the rig. Every number is a prediction from stated parameters.

## New in v0.3.0: the IETF review list
1. NTP view: T1-T4, theta-hat, delta, and the band the true offset must lie in (follows the main rig live).
2. Flap that changes the asymmetry (TR-0096 D12): +40 ns one way after a flap moves the scope 20 ns; both report 0.
3. Silent one-way cuts (TR-0096 D4): yard-to-office cut + 40 ns path change moves the clock the full 40 ns with no flap counted;
   office-to-yard cut gives SLAVE for two silent intervals, then HOLDOVER on a timeout (G = 1), office never notices.
4. Staggered grandmaster switch (A 2 ns ahead, B 4 ns behind): 6 ns window where events 5 ns apart are stamped in the wrong order.
5. Export: TR-0096 Appendix B `trace.jsonl`, per-interval `samples.jsonl`, `manifest.json` (TR-0096 5.3), port descriptions.
   `cli/kevins-backyard.js` does the same headless, plus `classify` for anyone's own trace (TR-0096 5.6).
6. MODELLED badge; prediction sheet K1-K10 (`predict`), with unknowns C, P, Z, Q and the swaps that separate C and Q.
7. Narrow claim strip; testbed figure (`src/testbed.svg`) with TR-0096 observation points P0-P6; Einstein FAQ entries dropped.
Files: `src/scenarios.js` (model additions, 8 self-checks), `src/app2.js` (sections), `src/testbed.svg`, `src/faq-extra.json`.
Test: `node test/model.test.js` (30 checks + ALL PASS line). Checked in headless Chromium at 1400 x 1050 and 390 x 844: no errors.
Public repository: https://github.com/daedaelus-inc/kevins-backyard (created 02026-DEC-11).
v0.2.1 sources: `_superseded.noindex/v0.2.1-pre-ietf-02026-DEC-11/`.


Version 0.2.0, 02026-DEC-09 (v0.1.0, 02026-DEC-07). For Steve Kompolt, who looks after the DAEDAELUS web sites.

Kevin's Backyard is the web version of the DAEDAELUS Mac rig app's main screen. An office computer sets the clocks of two yard computers over two cables; each flashes a light on the second; an oscilloscope between the lights shows the gap between the flashes. The visitor drags the oscilloscope, changes cable lengths, and presses "Hide a 2 us clock error" to see that both computers still report their clocks are right while the oscilloscope shows the flashes 2000 ns apart.

## New in v0.2.0 (02026-DEC-09)

A **Scale** section below the rig: "one round trip, from a back yard to the Moon". Six distances (a back yard, a datacenter, a city, one cloud region to another, a geostationary satellite, the Moon). Each end measures the round trip exactly and reports a clock error of zero; a slider sets how the round trip really divides, and the real error moves up to half the round trip: about 0.5 us in the yard, 1.28 s at the Moon. Model: `rungs()`, `scaleLink()`, `scaleChecks()` in `src/model.js`, reusing `link()` unchanged; three new checks in the test (22 checks, ALL PASS). Web only for now; it moves into the shared Swift library next. Checked in headless Chromium at 1400 x 1050 and 390 x 844: no console errors. Files before the change: `_superseded.noindex/v0.1.0-02026-DEC-07/`.

## What to deploy

**`dist/index.html`. One file, about 68 KB. That is the whole thing.**

- No server code, no build step on the site, no libraries, no fonts, no images, no network requests of any kind.
- No cookies and no analytics. It writes one key to `localStorage` (`kevinsbackyard.expert`, "0" or "1") to remember Plain/Expert, and works without it.
- Put it at any URL (for example `/backyard-ptp/`), or embed it: `<iframe src="/backyard-ptp/" style="width:100%;height:1100px;border:0" title="Kevin's Backyard"></iframe>`. On a phone the page is taller (about 5000 px at 390 wide), so a full page is better than an iframe there.
- It is dark by design (an instrument panel). It does not follow the site's light/dark theme.

## Folder

| Path | What it is |
|---|---|
| `dist/index.html` | The deliverable. Built file; do not edit by hand. |
| `src/model.js` | The mathematics. A line-for-line port of the Mac app's `RigModel.swift` (v0.8.2). |
| `src/app.js` | The screen: drawing, panels, controls, intro box, FAQ. |
| `src/style.css` | Styles. |
| `src/index.template.html` | Page skeleton; `build.py` drops the other files into it. |
| `src/faq.json` | The twelve FAQ entries, taken from the Mac app's FAQ. |
| `build.py` | `python3 build.py` writes `dist/index.html`. Python 3 only, no packages. |
| `test/model.test.js` | `node test/model.test.js`. Must print ALL PASS before any release. |

## Rules that keep it honest

1. **One model, two front ends.** `src/model.js` and the Mac app's `RigModel.swift` must give the same numbers. The test runs the same seven identities the Mac app shows in its Expert footer, plus fixed numbers read off the Mac app (hidden 4000 ns: round trip 5000, traced 2500 each way, really 4500 / 500, oscilloscope 2000). If the Swift model changes, change `model.js` in the same sitting and re-run the test.
2. **Names.** Kevin Stanton gave permission on 02026-DEC-11; the footer carries the credit line. (Before that the build refused any personal name.)
3. **Edit `src/`, then build.** Never edit `dist/index.html`.

## What was checked

- `node test/model.test.js`: 22 checks, ALL PASS (14 for the rig, 8 for Scale).
- Loaded in headless Chrome at 1400 x 1050 and at 390 x 844: no console errors; intro box closes; Hide/Unhide, Plain/Expert, FAQ (12 entries), Restart and dragging the oscilloscope all work; the on-screen numbers match the Mac app.
- Not checked: Safari, Firefox, real phones, screen readers. The diagram is a canvas; every number in it is repeated as text below it, and the controls are ordinary buttons and sliders with labels.

## Not in this version

The Mac app's other tabs: Experiments 1-3 (the narrated story), GPS, and Four messages. Also the recorded voice. The Mac app itself is unchanged.

## Open for Paul and Steve

- Where it lives (daedaelus.com, the research site, or GitHub Pages).
- A credit line, once permission is given.
- Whether the page should carry the site's header and footer, or stand alone.
- A licence line, if the source is to be public.

Source of truth: `~/CLAUDE-CODE/KEVINS-BACKYARD/web/` on Paul's Mac.
