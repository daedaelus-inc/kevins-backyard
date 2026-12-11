# Kevin's Backyard

An office computer sets the clocks of two yard computers over two cables. Each yard computer flashes a light on
the second, and an oscilloscope between the lights shows the gap. Both computers can report that their clocks
are right while the oscilloscope shows they are not: the two ends of a link can agree and both be wrong, and
only a third observer sees it.

After an experiment proposed by Kevin Stanton (4 December 2026), named with his permission.
DAEDAELUS. Everything here is MODELLED: the rig has not been built, and every number is a prediction.

## Five minutes, any computer

You need a web browser. For the simulator you also need Node.js 14 or later (nodejs.org; Windows, Linux or Mac).
Nothing else: no packages, no network.

| To do this | Run |
|---|---|
| See it | open `web/dist/index.html` in a browser |
| List the experiments | `node web/cli/kevins-backyard.js presets` |
| Run one, keep the results | `node web/cli/kevins-backyard.js run flap-changes-asymmetry --out results` |
| Write your own experiment | `node web/cli/kevins-backyard.js template > mine.json`, edit it, then `run mine.json --out results` |
| The prediction sheet | `node web/cli/kevins-backyard.js predict` |
| Check your own equipment's trace | `node web/cli/kevins-backyard.js classify your.desc your-trace.jsonl` (formats: OAE-TR-0096 Appendices A and B) |
| Check the model | `node web/test/model.test.js` and `node conformance/check-js.js` |

You should see `ALL PASS` and `JavaScript model conforms`.

## One model, several implementations

The model exists in JavaScript (`web/src/model.js`, `web/src/scenarios.js`) and Swift
(`KevinsBackyard/Sources/RigMath.swift`, used by the Mac app). Neither is the reference. The reference is
`conformance/vectors.json`: inputs and every expected output, plus the self-checks. An implementation in any
language (Python, Rust, C, ...) is correct when it reproduces those numbers within the stated tolerance.
`conformance/check-js.js` and `conformance/swift/main.swift` are the two checkers so far.
`conformance/scenario-vectors.json` does the same for the four time-series experiments (JavaScript only so far).

Change the model on purpose only: edit it, run `node conformance/make-vectors.js`, and say in the commit why the
numbers moved. The automatic checks fail if the vectors and the model disagree.

## Automatic checks

`.github/workflows/ci.yml` runs on every push, on GitHub's own machines: the web page, model and simulator on
macOS, Linux and Windows; the Swift model against the vectors on Linux and macOS; and a build of the Mac app.
Nobody needs a Windows or Linux machine of their own to know the code works there.

## The Mac app

`KevinsBackyard/` is a SwiftUI app for macOS 14 or later (Apple silicon). `bash KevinsBackyard/build.sh` builds
and opens it. It has the narrated experiments and the Four messages view; the web page has the newer
flap, one-way-cut and grandmaster experiments, the NTP view and the predictions.

## Where it comes from

OAE-TR-0096, What Is a Link Flap? (Open Compute Project contribution draft) defines the flap, the evidence grades,
the observation points P0-P6 and the trace format used here.

## Licence

Code is licensed under the [Apache License 2.0](LICENSE). Documentation, figures (including `web/src/testbed.svg`),
narration scripts and prediction sheets are licensed under
[CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
[![CC BY 4.0](https://licensebuttons.net/l/by/4.0/88x31.png)](https://creativecommons.org/licenses/by/4.0/)
Copyright 2026 DAEDAELUS, Inc. See [NOTICE](NOTICE).
