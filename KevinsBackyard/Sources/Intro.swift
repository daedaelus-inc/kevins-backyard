// Intro.swift -- DAEDAELUS Kevin's Backyard, v0.5.0 (02026-DEC-04)
// One plain-language box per screen: what this screen is, what to look at, what to press.
// Written after a first cold showing: the screen assumed networking vocabulary.

import SwiftUI

struct IntroText {
    let title: String
    let lead: String
    let points: [String]
    let last: String

    static func forScreen(_ show: Int) -> IntroText {
        switch show {
        case 1:
            return IntroText(
                title: "Experiments: the same rig, told as a story",
                lead: "Seventeen short steps in three experiments. Each step changes one thing on the rig and says what to watch.",
                points: [
                    "Turn on Voice (bottom right of the picture) to hear each step read aloud.",
                    "Press Next, or the right-arrow key, to move on. Back goes back.",
                    "The menu beside Next chooses the experiment: 1 shows the rig working, 2 shows what nobody on the rig can decide, 3 shows an error that only an outside observer can see.",
                ],
                last: "If you have not seen the rig before, look at the Rig screen first.")
        case 2:
            return IntroText(
                title: "GPS: the difference between listening and exchanging",
                lead: "Your phone finds its position by listening. It never talks to a satellite, and no satellite knows it exists.",
                points: [
                    "Each satellite (SV1 to SV4) broadcasts 'this is my time and my position'. The coloured circles are those broadcasts spreading out.",
                    "The phone (the white dot on the Earth) notes when each broadcast arrives. From four arrival times it works out where it is. That is listening: one way only.",
                    "The ground station (green triangle) is different: it exchanges messages with each satellite, back and forth, to keep the satellite clocks right. That is an exchange: two ways.",
                    "Left panel: how much a satellite clock runs fast or slow, and why. Right panel: what the phone works out, and what happens when one satellite's clock is wrong.",
                ],
                last: "Try the buttons on the right: 'SV2 100 ns' moves the position; 'all four 100 ns' does not.")
        default:
            return IntroText(
                title: "The rig: three computers, two cables, two lights",
                lead: "The office computer (bottom) has the master clock. It sets the clocks of two computers in the yard, over two cables: a long one on the left, a short one on the right. Engineers call the office computer the TT (time transmitter), the yard computers TRs (time receivers), and the way the clocks are set PTP, Precision Time Protocol.",
                points: [
                    "The dots on the cables are the messages that set the clocks. Each yard computer goes through the same five steps (the boxes at the top of each side panel); the one on the short cable finishes first.",
                    "Each yard computer flashes a light once a second. The box at the top, the oscilloscope, sits between the two lights and shows the gap between the two flashes. Zero means they flashed together. You can drag it sideways.",
                    "Green numbers: what that computer can measure for itself. Red numbers: what is really happening, which it cannot see.",
                    "Plain / Expert (top right) switches between everyday words and the engineers' names with every slider. The mathematics is the same.",
                ],
                last: "Four things to do. 1: see the gap at the top is zero: it works. 2: on the left, the round trip is 1000 and it assumes 500 each way: it can only time there-and-back. 3: press 'Hide a 2 \u{00B5}s clock error' (top): 4 \u{00B5}s of delay goes into one direction of the left cable, the gap jumps to 2000, and both side panels still say their clocks are right. Then read the two lines under the sliders: the one-way latency a trace would report, and which of two events came first.")
        }
    }
}

struct IntroBox: View {
    let show: Int
    let dismiss: () -> Void

    var body: some View {
        let t = IntroText.forScreen(show)
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                Text(t.title).font(.system(size: 19, weight: .bold)).foregroundColor(.white)
                Spacer()
                Button(action: dismiss) {
                    Text("\u{2715}").font(.system(size: 15, weight: .bold)).foregroundColor(.white)
                        .frame(width: 26, height: 26).background(Color(white: 0.3)).clipShape(Circle())
                }
                .buttonStyle(.plain).keyboardShortcut(.escape, modifiers: [])
                .help("Close (Esc). 'What is this screen?' at the bottom brings it back.")
            }
            Text(t.lead).font(.system(size: 15)).foregroundColor(.white).fixedSize(horizontal: false, vertical: true)
            ForEach(Array(t.points.enumerated()), id: \.offset) { _, p in
                HStack(alignment: .top, spacing: 8) {
                    Text("\u{2022}").foregroundColor(Color(red: 1.0, green: 0.82, blue: 0.3))
                    Text(p).font(.system(size: 14)).foregroundColor(Color(white: 0.9)).fixedSize(horizontal: false, vertical: true)
                }
            }
            Text(t.last).font(.system(size: 14, weight: .semibold)).foregroundColor(Color(red: 0.55, green: 0.95, blue: 0.6))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(18)
        .frame(width: 640)
        .background(Color(red: 0.07, green: 0.11, blue: 0.20).opacity(0.97))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color(red: 0.35, green: 0.55, blue: 0.95), lineWidth: 1.5))
        .cornerRadius(10)
        .shadow(color: .black.opacity(0.6), radius: 14, y: 4)
    }
}
