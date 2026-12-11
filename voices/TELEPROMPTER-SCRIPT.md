# Kevin's Backyard: recording script (Paul's voice)

Spoken form of RECORDING-SCRIPT.md, read by the Teleprompter app (units written out). One recording per step,
saved by the app into `paul/` under the name shown.
A step with no recording is silent. If a line is reworded later, only that one file needs re-recording.
Generated from `KevinsBackyard/Sources/Story.swift` on 02026-DEC-04 (v0.4.0).

## Experiment 1  What the rig measures

### e1-s1.m4a  (Kevin's yard, about 18 seconds)

One computer in the office is the root, the TT. It runs PTP over a 100 metre cable and a 30 metre cable to two TRs in the yard. Each TR lights its LED on the second. Halfway between them two photodiodes feed an oscilloscope.

### e1-s2.m4a  (What each end writes down, about 18 seconds)

PTP gives each link four timestamps. Two are on the TT's tape and two on the TR's. From them each end gets one number it can trust: the round trip. The side panels show it, 1000 nanoseconds on the left and 300 nanoseconds on the right.

### e1-s3.m4a  (The oscilloscope in the middle, about 10 seconds)

Both LEDs fire and the two rising edges land together. The cables differ by 70 metres, about 350 nanoseconds of flight, and none of it shows.

### e1-s4.m4a  (Swap the cables (Kevin's assertion 1), about 10 seconds)

Put the long cable on the right and the short one on the left. The round trips change sides. The edges do not move.

### e1-s5.m4a  (Move the oscilloscope, about 12 seconds)

Slide the photodiodes 2.5 metres to the right. Light from the left LED now has further to go. The oscilloscope reads the difference in the two air paths and nothing else.

### e1-s6.m4a  (Trim the cable, switch compensation off (Kevin's assertion 2), about 15 seconds)

Cut the long cable until PTP reports the same round trip on both links, then stop PTP correcting for link delay at all. Both TRs are now late by the same amount. The edges still land together.

### e1-s7.m4a  (What was measured, about 21 seconds)

Each signal left the TT, went down a cable, crossed the air and arrived at one oscilloscope. Two paths with the same start and the same end. The oscilloscope compares them on its own time base. That is a closed loop, and a closed loop is something a single instrument can measure.

## Experiment 2  What nobody on the rig can see

### e2-s1.m4a  (Turn Carol on, about 15 seconds)

Carol sees what no instrument on the rig records: how each round trip divides into out and back, and how far each TR clock sits from the TT clock. Einstein's choice is one half on every path.

### e2-s2.m4a  (Choose a different convention, about 13 seconds)

Now suppose light runs faster to the left than to the right, on every path at once: both cables and the air. This is Reichenbach's family, one member for each value of kappa.

### e2-s3.m4a  (And the opposite one, about 10 seconds)

Reverse it. The two TR clocks exchange places, 20 nanoseconds apart the other way round. Every reading on every tape is what it was.

### e2-s4.m4a  (Move the oscilloscope again, about 9 seconds)

With the unequal convention still in force, slide the photodiodes 2.5 metres to the right. The reading is the one from Experiment 1.

### e2-s5.m4a  (What the rig cannot answer, about 22 seconds)

Did the two LEDs fire at the same time? Under one convention yes, under another they are 20 nanoseconds apart, and no reading on the rig prefers either. A small t-sub-e says the loop closes. It does not say the two TRs share a now, and it is not a measurement of the one-way delay.

## Experiment 3  What only a third witness can see

### e3-s1.m4a  (Unbalance one cable only, about 18 seconds)

This time change the split on the left cable alone: 70 percent of the round trip going out, 30 percent coming back. That is not a convention, because only one path changed. Think of a longer fibre in one direction, or a slow receiver.

### e3-s2.m4a  (Hide two microseconds, about 14 seconds)

Put 4000 nanoseconds of extra delay in the outbound direction of the left link. PTP sees a longer round trip, halves it, and reports that all is well. The left TR is now 2 microseconds late.

### e3-s3.m4a  (The same, without Carol, about 12 seconds)

Turn Carol off and look only at what the two ends of the link have. Every number on both tapes is consistent. Nothing on either side says anything is wrong.

### e3-s4.m4a  (The middle moves, about 14 seconds)

Make the hidden delay small, 20 nanoseconds. The edges are 10 nanoseconds apart in the true middle. Slide the photodiodes 1.5 metres to the left and they line up again, in the wrong place.

### e3-s5.m4a  (Take the oscilloscope away, about 19 seconds)

A data centre has the cables and the PTP and no photodiodes in the yard. What is left is two ends, each with a round trip and an offset of zero. The oscilloscope was a third party closing a loop. Without one, the hidden delay has no witness.

Total: about 625 words, roughly 4 minutes of speech.
