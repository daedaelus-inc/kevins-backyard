// FAQ.swift -- DAEDAELUS Kevin's Backyard, v0.4.0 (02026-DEC-04)
// Questions people have asked while being shown the rig, with the answers given.
// Add to this list whenever a new question comes up in front of an audience.
// v0.8.2 (02026-DEC-05): two entries on Einstein's embankment (Paul, 11:55 PT).

import SwiftUI

// v0.9.1 (02026-DEC-10): an entry may carry clickable links (shown in blue under the answer),
// the same way the GPS Simulator links Ashby 2003.
struct FAQLink {
    let label: String
    let url: String
}

struct FAQItem {
    let topic: String
    let q: String
    let a: String
    var links: [FAQLink] = []
}

enum FAQ {
    static let topics = ["The rig"]  // GPS entries moved to GPS Simulator 02026-DEC-09

    static let items: [FAQItem] = [
        FAQItem(topic: "The rig", q: "Four messages, then a fifth? Why does Bob need Alice\u{2019}s next slot?",
                a: "After message 4 Alice knows the hand-over is complete, but Bob does not know his message 4 arrived. If it was lost, Alice will send her commit again, so Bob must keep the hand-over in memory to answer it. A fifth message would let Bob forget, but only by putting the same doubt on Alice, and so on: no number of messages ends it. Something else has to stand in for the last one. TCP uses a timer: after closing, one end waits (TIME-WAIT) before forgetting. On an OAE link nothing extra is sent: Alice\u{2019}s next slot, whatever it carries, is the fifth message, and when she has nothing more to hand over it is simply empty. In the hardware the four acknowledgement rungs (Shannon, Spekkens, Turing, Metcalfe) ride one 64-byte frame, so the next frame\u{2019}s first rung releases the last frame. If the cable is cut before that slot comes, a third node reports the break. See OAE-TR-0084, The Fifth Message."),
        FAQItem(topic: "The rig", q: "What is t\u{2091}?",
                a: "Kevin's symbol for the time between the two rising edges on the oscilloscope: the difference in arrival time of the light from the two LEDs."),
        FAQItem(topic: "The rig", q: "Why does t\u{2091} not change when the cables are swapped?",
                a: "PTP measures the round trip on each cable and assumes half of it is the delay out. If that is true of both cables, each TR clock is set correctly whatever the cable length, so the LEDs fire together and the cable lengths drop out."),
        FAQItem(topic: "The rig", q: "What is the Reichenbach split, epsilon?",
                a: "The fraction of a round trip assigned to the outward leg. Einstein's choice is one half. Reichenbach pointed out that any value strictly between 0 and 1 agrees with every round-trip measurement. On the rig there is one split for each cable and one for the air path."),
        FAQItem(topic: "The rig", q: "What does 'One convention for every path' do, and what is kappa?",
                a: "It ties the three splits together so that they describe one consistent choice of one-way speeds everywhere, set by a single number kappa. With it on, moving kappa shifts the TR clocks against the TT clock and changes no reading on any tape or on the oscilloscope."),
        FAQItem(topic: "The rig", q: "What is the hidden one-way delay?",
                a: "Extra delay in one direction of one link only: a longer fibre one way, a slow receiver, a queue. It is physical, not a convention. Both ends of that link still measure a consistent round trip and PTP still reports offset zero. The TR clock is wrong by half the hidden delay, and only the oscilloscope shows it."),
        FAQItem(topic: "The rig", q: "What does the Carol switch do?",
                a: "Carol is the observer who sees both ends at once. With Carol on, the red numbers appear: the split on each path, the two one-way delays, and how far each TR clock is from the TT clock. No instrument on the rig records any of them. With Carol off you see only what the two ends can write down."),
        FAQItem(topic: "The rig", q: "Does this show that PTP is wrong?",
                a: "No. Experiment 1 shows the rig behaving exactly as Kevin said. What the rig shows is the limit of what a small t\u{2091} tells you: that the loop closes. It is not a measurement of a one-way delay, and it does not detect a delay hidden in one direction unless a third instrument is there to see it."),
        FAQItem(topic: "The rig", q: "Why can the convention only move a TR clock by about 17 ns?",
                a: "A convention shifts a clock by at most the straight-line distance between the two ends divided by c, however long the cable between them. The TRs here are 5 m from the middle, which is about 17 ns. Anything larger is not a convention; it is hardware."),
        FAQItem(topic: "The rig", q: "What is the one-way latency line showing?",
                a: "What a tracing system would report for the trip in each direction: the receive timestamp minus the send timestamp, read from the two clocks after they have been set. It always comes out as half the round trip, the same in both directions, because that is what the clocks were set to assume. The red figures beside it are what each direction really took. Hide a delay in one direction and the red figures move apart while the green ones stay equal."),
        FAQItem(topic: "The rig", q: "What is the 'which happened first' line showing?",
                a: "Two events, one in each yard computer, 1000 ns apart, the right one first. Each computer stamps its event with its own clock and flashes its light. The line compares the order given by the two timestamps with the order in which the two flashes reach the oscilloscope. With nothing hidden they agree. Press Hide a 2 \u{00B5}s clock error and the left clock is 2000 ns behind without knowing it, so the timestamps put the left event first. This is a model: it shows the arithmetic, and it is not a measurement."),
        FAQItem(topic: "The rig", q: "Is this Einstein's train and lightning?",
                a: "It is the first half of it. In his popular book of 1916, Einstein has lightning strike a railway embankment at two places, A and B, and puts an observer at the midpoint M. If the two flashes reach M together, the strikes are called simultaneous. On the rig the two LEDs are the strikes and the detector on the oscilloscope is the observer at M. The train comes in his next section and adds motion. Nothing on the rig moves."),
        FAQItem(topic: "The rig", q: "What does the rig show that the embankment does not?",
                a: "The step Einstein states and most readers pass over. The midpoint test works only if light takes the same time from A to M as from B to M. He says this is not something known about light: it is a stipulation he makes freely, in order to have a definition of simultaneity. The rig puts that stipulation on a control. Turn on 'One convention for every path' and move kappa: the clocks shift and no reading changes. Hide a clock error: PTP's own four timestamps do not change either. (Relativity: The Special and General Theory, section 8; the train is section 9.)"),
        FAQItem(topic: "The rig", q: "Has anyone measured this in a real system?",
                a: "In effect, yes, in a 2026 preprint on AI inference pipelines. The authors added 1, 2, 3, 5 and more milliseconds of clock offset at one stage. Up to 3 ms their own causality-health signal stayed green and no timestamp went backwards, yet every latency reported for that link was wrong by the amount they added. From 5 ms the timestamps went backwards. Try > Timestamp paper, steps 1 and 2, shows the same two regimes on this rig at nanosecond scale: first an error smaller than the gap between the two events (order still right, one-way latency wrong, nothing flags it), then a larger one (the order flips). In both the paper and the rig, the true order was known from the messages; the clocks could only agree with it or contradict it. A companion preprint proves that PTP preserves causal order if every timestamp error is bounded: that is the premise, not a measurement, and the bound comes from PTP's own estimate, which cannot see a delay hidden in one direction.",
                links: [
                    FAQLink(label: "arXiv:2604.21361  Time, Causality, and Observability Failures in Distributed AI Inference Systems", url: "https://arxiv.org/abs/2604.21361"),
                    FAQLink(label: "arXiv:2609.23301  Accurate Distributed Tracing for Large-Scale AI Infrastructure (TempoTrace)", url: "https://arxiv.org/abs/2609.23301")
                ])
    ]
}

struct FAQSheet: View {
    @Binding var isShown: Bool
    let first: String

    var orderedTopics: [String] {
        [first] + FAQ.topics.filter { $0 != first }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Questions people ask").font(.system(size: 18, weight: .bold))
                Spacer()
                Button("Close") { isShown = false }.keyboardShortcut(.cancelAction)
            }
            .padding(16)
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    ForEach(orderedTopics, id: \.self) { topic in
                        Text(topic.uppercased())
                            .font(.system(size: 11, weight: .heavy))
                            .foregroundColor(RigCanvas.colSync)
                        ForEach(0..<FAQ.items.count, id: \.self) { i in
                            if FAQ.items[i].topic == topic {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(FAQ.items[i].q).font(.system(size: 14, weight: .bold))
                                    Text(FAQ.items[i].a)
                                        .font(.system(size: 13))
                                        .foregroundColor(Color(white: 0.85))
                                        .fixedSize(horizontal: false, vertical: true)
                                    ForEach(0..<FAQ.items[i].links.count, id: \.self) { k in
                                        if let u = URL(string: FAQ.items[i].links[k].url) {
                                            Link(FAQ.items[i].links[k].label, destination: u)
                                                .font(.system(size: 12))
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .frame(width: 760, height: 640)
        .background(Color(white: 0.11))
    }
}
