// Story.swift -- DAEDAELUS Kevin's Backyard, v0.2.0 (02026-DEC-04)
// Presentation: three experiments, each a short ladder of steps.
// Every step starts from Kevin's yard (RigParams()) and applies its own settings,
// so Back and Next always land on the same state.

import SwiftUI

struct StoryStep {
    let title: String
    let say: String
    let watch: String
    let carol: Bool
    let apply: (inout RigParams) -> Void
}

struct Experiment {
    let name: String
    let claim: String
    let steps: [StoryStep]
}

enum Story {
    static let experiments: [Experiment] = [
        Experiment(
            name: "1  What the rig measures",
            claim: "Kevin is right: the rig works, and t\u{2091} does not care how long the cables are.",
            steps: [
                StoryStep(
                    title: "Kevin's yard",
                    say: "One computer in the office is the root, the TT. It runs PTP over a 100 m cable and a 30 m cable to two TRs in the yard. Each TR lights its LED on the second. Halfway between them two photodiodes feed an oscilloscope.",
                    watch: "Three clocks, two cables, one oscilloscope. Nothing hidden is shown yet.",
                    carol: false,
                    apply: { _ in }),
                StoryStep(
                    title: "What each end writes down",
                    say: "PTP gives each link four timestamps. Two are on the TT's tape and two on the TR's. From them each end gets one number it can trust: the round trip. The side panels show it, 1000 ns on the left and 300 ns on the right.",
                    watch: "Side panels: SYNC then DELAY_REQ. offsetFromMaster settles at 0 on both sides.",
                    carol: false,
                    apply: { _ in }),
                StoryStep(
                    title: "The oscilloscope in the middle",
                    say: "Both LEDs fire and the two rising edges land together. The cables differ by 70 m, about 350 ns of flight, and none of it shows.",
                    watch: "t\u{2091} = 0.00 ns, although one cable is more than three times the other.",
                    carol: false,
                    apply: { _ in }),
                StoryStep(
                    title: "Swap the cables (Kevin's assertion 1)",
                    say: "Put the long cable on the right and the short one on the left. The round trips change sides. The edges do not move.",
                    watch: "Round trips are now 300 ns left and 1000 ns right. t\u{2091} is still 0.00 ns.",
                    carol: false,
                    apply: { p in p.lenL = 30; p.lenR = 100 }),
                StoryStep(
                    title: "Move the oscilloscope",
                    say: "Slide the photodiodes 2.5 m to the right. Light from the left LED now has further to go. The oscilloscope reads the difference in the two air paths and nothing else.",
                    watch: "t\u{2091} = 2x/c = +16.68 ns. In the middle the two air terms cancel.",
                    carol: false,
                    apply: { p in p.scope = 0.5 }),
                StoryStep(
                    title: "Trim the cable, switch compensation off (Kevin's assertion 2)",
                    say: "Cut the long cable until PTP reports the same round trip on both links, then stop PTP correcting for link delay at all. Both TRs are now late by the same amount. The edges still land together.",
                    watch: "Both round trips 300 ns. Compensation off. t\u{2091} = 0.00 ns.",
                    carol: false,
                    apply: { p in p.lenL = 30; p.lenR = 30; p.compensate = false }),
                StoryStep(
                    title: "What was measured",
                    say: "Each signal left the TT, went down a cable, crossed the air and arrived at one oscilloscope. Two paths with the same start and the same end. The oscilloscope compares them on its own time base. That is a closed loop, and a closed loop is something a single instrument can measure.",
                    watch: "t\u{2091} is a cycle sum. Experiment 2 asks what it does not contain.",
                    carol: false,
                    apply: { _ in })
            ]),
        Experiment(
            name: "2  What nobody on the rig can see",
            claim: "Change the one-way split everywhere at once: every tape and the oscilloscope stay exactly the same.",
            steps: [
                StoryStep(
                    title: "Turn Carol on",
                    say: "Carol sees what no instrument on the rig records: how each round trip divides into out and back, and how far each TR clock sits from the TT clock. Einstein's choice is one half on every path.",
                    watch: "Red numbers are Carol's. Split 0.500 everywhere. Both TR clocks behind the TT by 0.0 ns.",
                    carol: true,
                    apply: { p in p.lockGauge = true; p.kappa = 0 }),
                StoryStep(
                    title: "Choose a different convention",
                    say: "Now suppose light runs faster to the left than to the right, on every path at once: both cables and the air. This is Reichenbach's family, one member for each value of kappa.",
                    watch: "Left TR is now 10 ns behind the TT, right TR 10 ns ahead. Green numbers: unchanged. t\u{2091} = 0.00 ns.",
                    carol: true,
                    apply: { p in p.lockGauge = true; p.kappa = 0.6 }),
                StoryStep(
                    title: "And the opposite one",
                    say: "Reverse it. The two TR clocks exchange places, 20 ns apart the other way round. Every reading on every tape is what it was.",
                    watch: "Left TR 10 ns ahead, right TR 10 ns behind. Round trips, offsets and t\u{2091}: unchanged.",
                    carol: true,
                    apply: { p in p.lockGauge = true; p.kappa = -0.6 }),
                StoryStep(
                    title: "Move the oscilloscope again",
                    say: "With the unequal convention still in force, slide the photodiodes 2.5 m to the right. The reading is the one from Experiment 1.",
                    watch: "t\u{2091} = +16.68 ns, the same as with every split at one half.",
                    carol: true,
                    apply: { p in p.lockGauge = true; p.kappa = -0.6; p.scope = 0.5 }),
                StoryStep(
                    title: "What the rig cannot answer",
                    say: "Did the two LEDs fire at the same time? Under one convention yes, under another they are 20 ns apart, and no reading on the rig prefers either. A small t\u{2091} says the loop closes. It does not say the two TRs share a now, and it is not a measurement of the one-way delay.",
                    watch: "The convention can move a TR clock by at most d/c, about 17 ns here, however long the cable.",
                    carol: true,
                    apply: { p in p.lockGauge = true; p.kappa = 0.6 })
            ]),
        Experiment(
            name: "3  What only a third witness can see",
            claim: "A delay hidden in one direction of one link is invisible to both ends of that link. Only the oscilloscope finds it.",
            steps: [
                StoryStep(
                    title: "Unbalance one cable only",
                    say: "This time change the split on the left cable alone: 70 percent of the round trip going out, 30 percent coming back. That is not a convention, because only one path changed. Think of a longer fibre in one direction, or a slow receiver.",
                    watch: "Left round trip still 1000 ns, offsetFromMaster still 0. The oscilloscope reads t\u{2091} = +200 ns.",
                    carol: true,
                    apply: { p in p.epsL = 0.7 }),
                StoryStep(
                    title: "Hide two microseconds",
                    say: "Put 4000 ns of extra delay in the outbound direction of the left link. PTP sees a longer round trip, halves it, and reports that all is well. The left TR is now 2 microseconds late.",
                    watch: "Both ends read offset 0. The oscilloscope reads t\u{2091} = +2000 ns.",
                    carol: true,
                    apply: { p in p.hidL = 4000 }),
                StoryStep(
                    title: "The same, without Carol",
                    say: "Turn Carol off and look only at what the two ends of the link have. Every number on both tapes is consistent. Nothing on either side says anything is wrong.",
                    watch: "Green numbers only. The single sign of trouble is on the oscilloscope.",
                    carol: false,
                    apply: { p in p.hidL = 4000 }),
                StoryStep(
                    title: "The middle moves",
                    say: "Make the hidden delay small, 20 ns. The edges are 10 ns apart in the true middle. Slide the photodiodes 1.5 m to the left and they line up again, in the wrong place.",
                    watch: "t\u{2091} = 0.00 ns at x = -1.50 m. With unequal delays the place where the edges meet is not the midpoint.",
                    carol: true,
                    apply: { p in p.hidL = 20; p.scope = -0.29979 }),
                StoryStep(
                    title: "Take the oscilloscope away",
                    say: "A data centre has the cables and the PTP and no photodiodes in the yard. What is left is two ends, each with a round trip and an offset of zero. The oscilloscope was a third party closing a loop. Without one, the hidden delay has no witness.",
                    watch: "Kevin's instrument is the thing a fabric is missing. Next: a path whose two directions differ and change from packet to packet.",
                    carol: false,
                    apply: { p in p.hidL = 4000 })
            ])
    ]
}
