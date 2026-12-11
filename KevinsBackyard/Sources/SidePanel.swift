// SidePanel.swift -- DAEDAELUS Kevin's Backyard
// One panel per Time Receiver: its PTP chain (which state it is in now),
// what that end can write on its own tape, and what it cannot see.

import SwiftUI

struct SidePanel: View {
    @ObservedObject var model: RigModel
    let isLeft: Bool

    var accent: Color { isLeft ? RigCanvas.colSync : RigCanvas.colReq }

    func bind(_ kp: WritableKeyPath<RigParams, Double>) -> Binding<Double> {
        Binding(get: { model.p[keyPath: kp] }, set: { model.p[keyPath: kp] = $0 })
    }

    var body: some View {
        let st = model.state
        let ls = isLeft ? st.left : st.right
        let fire = isLeft ? st.fireL : st.fireR
        let lenKP: WritableKeyPath<RigParams, Double> = isLeft ? \RigParams.lenL : \RigParams.lenR
        let epsKP: WritableKeyPath<RigParams, Double> = isLeft ? \RigParams.epsL : \RigParams.epsR
        let hidKP: WritableKeyPath<RigParams, Double> = isLeft ? \RigParams.hidL : \RigParams.hidR
        let hid = isLeft ? model.p.hidL : model.p.hidR
        let len = isLeft ? model.p.lenL : model.p.lenR

        VStack(alignment: .leading, spacing: 8) {
            Text(model.expert ? (isLeft ? "Left TR  (Time Receiver)" : "Right TR  (Time Receiver)")
                              : (isLeft ? "Left yard computer" : "Right yard computer"))
                .font(.system(size: 15, weight: .bold))
                .foregroundColor(accent)
            Text(model.expert ? "PTP with the TT, as this end lives it"
                              : "Setting its clock from the office computer. Both sides run the same steps; the shorter cable finishes first.")
                .fixedSize(horizontal: false, vertical: true)
                .font(.system(size: 10))
                .foregroundColor(.secondary)

            TimelineView(.animation) { tl in
                let t = model.cycleTime(tl.date, cycle: st.cycle)
                let ph = Rig.phase(t, ls, fire: fire)
                VStack(spacing: 5) {
                    if model.expert {
                        chainNode("LISTENING", "waiting for the TT", active: ph == 0)
                        chainNode("SYNC", "TT stamps t1, this end stamps t2", active: ph == 1)
                        chainNode("DELAY_REQ", "this end stamps t3, TT stamps t4", active: ph == 2)
                        chainNode("LOCKED", "offset corrected, counting to the second", active: ph == 3)
                        chainNode("LED ON", "the second, by this clock", active: ph == 4)
                    } else {
                        chainNode("1  WAITING", "to hear from the office", active: ph == 0)
                        chainNode("2  OFFICE SAYS THE TIME", "office notes when it sent, yard notes when it arrived", active: ph == 1)
                        chainNode("3  YARD REPLIES", "yard notes when it sent, office notes when it arrived", active: ph == 2)
                        chainNode("4  CLOCK SET", "allowing half the round trip for the cable", active: ph == 3)
                        chainNode("5  LIGHT FLASHES", "on the second, by this computer's own clock", active: ph == 4)
                    }
                }
            }
            .padding(8)
            .background(Color.black)

            Text(model.expert ? "ON ITS OWN TAPE (measured)" : "WHAT THIS COMPUTER CAN MEASURE")
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(RigCanvas.colSeen)
            if model.expert {
                row("t2 - t1  (latency out, as traced)", String(format: "%.1f ns", ls.t2Read - ls.t1), RigCanvas.colSeen)
                row("t4 - t3  (latency back, as traced)", String(format: "%.1f ns", ls.t4 - ls.t3Read), RigCanvas.colSeen)
                row("round trip (window)", String(format: "%.1f ns", ls.rtt), RigCanvas.colSeen)
                row("meanPathDelay", String(format: "%.1f ns", ls.mean), RigCanvas.colSeen)
                row("offsetFromMaster", String(format: "%+.1f ns", ls.offsetPTP), RigCanvas.colSeen)
            } else {
                row("round trip, there and back", String(format: "%.1f ns", ls.rtt), RigCanvas.colSeen)
                row("so it assumes, each way", String(format: "%.1f ns", ls.mean), RigCanvas.colSeen)
                row("a trace reports, office to yard", String(format: "%.1f ns", ls.t2Read - ls.t1), RigCanvas.colSeen)
                row("a trace reports, yard to office", String(format: "%.1f ns", ls.t4 - ls.t3Read), RigCanvas.colSeen)
                row("clock error it reports", String(format: "%+.1f ns", ls.offsetPTP), RigCanvas.colSeen)
            }

            if model.carol {
                Text(model.expert ? "WHAT NEITHER END CAN SEE (Carol's view)" : "WHAT NEITHER END CAN SEE")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(RigCanvas.colHidden)
                    .padding(.top, 4)
                if model.expert {
                    row("split  \u{03B5}", String(format: "%.3f", ls.eps), RigCanvas.colHidden)
                    row("TT to TR", String(format: "%.1f ns", ls.out), RigCanvas.colHidden)
                    row("TR to TT", String(format: "%.1f ns", ls.back), RigCanvas.colHidden)
                    row("asymmetry a", String(format: "%+.1f ns", ls.out - ls.back), RigCanvas.colHidden)
                    row("this clock is behind TT by", String(format: "%+.1f ns", ls.theta), RigCanvas.colHidden)
                } else {
                    row("the way out really took", String(format: "%.1f ns", ls.out), RigCanvas.colHidden)
                    row("the way back really took", String(format: "%.1f ns", ls.back), RigCanvas.colHidden)
                    row("so this clock is really behind by", String(format: "%+.1f ns", ls.theta), RigCanvas.colHidden)
                }
            }

            Divider().padding(.vertical, 2)

            Text(String(format: "Cable length  %.0f m", len)).font(.system(size: 11))
            Slider(value: bind(lenKP), in: 10...150, step: 1)

            if model.expert {
            Text(String(format: "Reichenbach split \u{03B5} on this cable  %.2f", ls.eps)).font(.system(size: 11))
            Slider(value: bind(epsKP), in: 0.02...0.98)
                .disabled(model.p.lockGauge)
            HStack {
                Button("\u{03B5} = 1/2") { model.p[keyPath: epsKP] = 0.5 }
                    .disabled(model.p.lockGauge)
                if model.p.lockGauge {
                    Text("set by \u{03BA}").font(.system(size: 10)).foregroundColor(.secondary)
                }
            }

            Text(String(format: "Hidden one-way delay  %+.0f ns", hid)).font(.system(size: 11))
            Slider(value: bind(hidKP), in: -4000...4000, step: 50)
            HStack {
                Button("none") { model.p[keyPath: hidKP] = 0 }
                Text("+ on the way out, - on the way back").font(.system(size: 9)).foregroundColor(.secondary)
            }
            } else if hid != 0 {
                Text(String(format: "Extra delay hidden in this cable, one way only: %.0f ns", abs(hid)))
                    .font(.system(size: 11, weight: .semibold)).foregroundColor(RigCanvas.colHidden)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)
        }
        .padding(12)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(Color(white: 0.13))
    }

    func chainNode(_ title: String, _ sub: String, active: Bool) -> some View {
        VStack(spacing: 1) {
            Text(title)
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .foregroundColor(active ? .black : Color(white: 0.75))
            Text(sub)
                .font(.system(size: 9))
                .foregroundColor(active ? Color(white: 0.15) : Color(white: 0.45))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 5)
        .background(active ? accent : Color(white: 0.16))
        .cornerRadius(5)
    }

    func row(_ name: String, _ value: String, _ color: Color) -> some View {
        HStack {
            Text(name).font(.system(size: 11)).foregroundColor(Color(white: 0.8))
            Spacer()
            Text(value).font(.system(size: 11, design: .monospaced)).foregroundColor(color)
        }
    }
}
