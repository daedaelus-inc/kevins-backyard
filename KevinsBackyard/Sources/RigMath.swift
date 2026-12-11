// RigMath.swift -- DAEDAELUS Kevin's Backyard. The mathematics only: Foundation, no SwiftUI, so it also builds on Linux.
// Split out of RigModel.swift on 02026-DEC-11 (no change to any formula). Checked against conformance/vectors.json in CI.
// The mathematics of Kevin Stanton's two-photodiode PTP experiment
// (Mulligan Stew, 02026-DEC-04; his email "The diagram from today").
// All times in nanoseconds. The TT (Time Transmitter) clock is the reference.
//
// One link (TT <-> TR over one cable):
//   out  = eps * RTT0 + max(hid, 0)        TT -> TR
//   back = (1 - eps) * RTT0 + max(-hid, 0) TR -> TT
//   RTT  = out + back                      the only thing either end can measure
//   theta = out - RTT/2   (PTP compensating)   or   theta = out   (compensation off)
//   theta is how far the TR clock is behind the TT clock. Neither end can see it.
// The air path between the two TRs (distance 2d, photodiodes at x = s*d from the middle):
//   airL = 2 * epsAir * (d + x) / c        left LED  -> photodiode
//   airR = 2 * (1 - epsAir) * (d - x) / c  right LED -> photodiode
// What the oscilloscope shows:
//   te = (thetaL - thetaR) + (airL - airR)

import Foundation

struct RigParams: Equatable {
    var lenL: Double = 100      // m, left cable  (Kevin: 100 m)
    var lenR: Double = 30       // m, right cable (Kevin: 30 m)
    var epsL: Double = 0.5      // Reichenbach split on the left cable, as stipulated
    var epsR: Double = 0.5      // Reichenbach split on the right cable
    var epsAir: Double = 0.5    // Reichenbach split on the air path, left-to-right
    var hidL: Double = 0        // ns of extra one-way delay hidden in the left link (+ outbound, - return)
    var hidR: Double = 0        // ns of extra one-way delay hidden in the right link
    var d: Double = 5           // m, half the distance between the two TRs
    var scope: Double = 0       // photodiode position, -1 (at left LED) ... 0 (middle) ... +1 (at right LED)
    var compensate: Bool = true // PTP link-delay compensation on (assertion 1) or off (assertion 2)
    var lockGauge: Bool = false // one convention (kappa) for every path, instead of three free splits
    var kappa: Double = 0       // the convention: t' = t - kappa * x / c, along the TR-TR axis
    var evGap: Double = 1000    // ns, ordering test: the left event really happens this long AFTER the right one
}

struct LinkState {
    var rtt0: Double
    var eps: Double
    var out: Double
    var back: Double
    var rtt: Double
    var mean: Double
    var theta: Double
    var offsetPTP: Double
    var t1: Double
    var t2True: Double
    var t3True: Double
    var t4: Double
    var t2Read: Double
    var t3Read: Double
}

struct RigState {
    var left: LinkState
    var right: LinkState
    var epsAir: Double
    var airL: Double
    var airR: Double
    var te: Double
    var sZero: Double?
    var tSecond: Double
    var fireL: Double
    var fireR: Double
    var arrL: Double
    var arrR: Double
    var cycle: Double
}

enum Rig {
    static let version = "0.9.1"
    static let nsPerMCable = 5.0          // Cat 5, about two thirds of c
    static let nsPerMAir = 3.33564095     // 1/c
    static let turnaround = 120.0
    static let tSync = 100.0

    static func clampEps(_ e: Double) -> Double { min(0.999, max(0.001, e)) }

    static func link(r0: Double, eps: Double, hid: Double, comp: Bool) -> LinkState {
        let out = eps * r0 + max(hid, 0)
        let back = (1 - eps) * r0 + max(-hid, 0)
        let rtt = out + back
        let theta = comp ? out - rtt / 2 : out
        let t1 = tSync
        let t2True = t1 + out
        let t3True = t2True + turnaround
        let t4 = t3True + back
        let t2Read = t2True - theta
        let t3Read = t3True - theta
        let offset = ((t2Read - t1) - (t4 - t3Read)) / 2
        return LinkState(rtt0: r0, eps: eps, out: out, back: back, rtt: rtt, mean: rtt / 2,
                         theta: theta, offsetPTP: offset, t1: t1, t2True: t2True, t3True: t3True,
                         t4: t4, t2Read: t2Read, t3Read: t3Read)
    }

    static func derive(_ p: RigParams) -> RigState {
        let r0L = 2 * nsPerMCable * p.lenL
        let r0R = 2 * nsPerMCable * p.lenR
        var eL = p.epsL
        var eR = p.epsR
        var eA = p.epsAir
        if p.lockGauge {
            let shift = p.kappa * p.d * nsPerMAir
            eL = 0.5 + shift / r0L
            eR = 0.5 - shift / r0R
            eA = (1 - p.kappa) / 2
        }
        eL = clampEps(eL)
        eR = clampEps(eR)
        eA = clampEps(eA)
        let l = link(r0: r0L, eps: eL, hid: p.hidL, comp: p.compensate)
        let r = link(r0: r0R, eps: eR, hid: p.hidR, comp: p.compensate)
        let x = p.scope * p.d
        let airL = 2 * eA * (p.d + x) * nsPerMAir
        let airR = 2 * (1 - eA) * (p.d - x) * nsPerMAir
        let dTheta = l.theta - r.theta
        let te = dTheta + airL - airR
        // te(x) = dTheta + (2x + 2d(2 epsAir - 1)) / c ; solve te = 0 for x
        let x0 = -(dTheta / nsPerMAir + 2 * p.d * (2 * eA - 1)) / 2
        let s0 = x0 / p.d
        let sZero: Double? = abs(s0) <= 1 ? s0 : nil
        let lowTheta = min(l.theta, r.theta)
        let tSecond = max(l.t4, r.t4) + 300 + max(0, -lowTheta)
        let fireL = tSecond + l.theta
        let fireR = tSecond + r.theta
        let arrL = fireL + airL
        let arrR = fireR + airR
        let cycle = max(arrL, arrR) + 700
        return RigState(left: l, right: r, epsAir: eA, airL: airL, airR: airR, te: te, sZero: sZero,
                        tSecond: tSecond, fireL: fireL, fireR: fireR, arrL: arrL, arrR: arrR, cycle: cycle)
    }

    /// 0 idle, 1 Sync in flight or being turned round, 2 Delay_Req in flight, 3 locked and waiting, 4 LED lit
    static func phase(_ t: Double, _ ls: LinkState, fire: Double) -> Int {
        if t < ls.t1 { return 0 }
        if t < ls.t3True { return 1 }
        if t < ls.t4 { return 2 }
        if t < fire { return 3 }
        return 4
    }

    /// The identities the rig must satisfy. Evaluated live and shown in the footer.
    static func selfChecks() -> [(String, Bool)] {
        var out: [(String, Bool)] = []
        let tol = 1e-6

        var ok1 = true
        for pair in [(100.0, 30.0), (30.0, 100.0), (150.0, 10.0), (42.0, 42.0)] {
            var p = RigParams()
            p.lenL = pair.0
            p.lenR = pair.1
            if abs(derive(p).te) > tol { ok1 = false }
        }
        out.append(("All splits one half: te = 0 at the middle, whatever the cable lengths (Kevin 1)", ok1))

        var ok2 = true
        for k in stride(from: -0.9, through: 0.9, by: 0.15) {
            for s in stride(from: -1.0, through: 1.0, by: 0.25) {
                var p = RigParams()
                p.lockGauge = true
                p.kappa = k
                p.scope = s
                let want = 2 * s * p.d * nsPerMAir
                if abs(derive(p).te - want) > tol { ok2 = false }
            }
        }
        out.append(("One convention for every path: te = 2x/c for every kappa (gauge invariance)", ok2))

        var ok3 = true
        for e in stride(from: 0.05, through: 0.95, by: 0.1) {
            var p = RigParams()
            p.epsL = e
            p.hidR = -1500
            let st = derive(p)
            if abs(st.left.rtt - 1000) > tol { ok3 = false }
            if abs(st.left.offsetPTP) > tol { ok3 = false }
            if abs(st.right.offsetPTP) > tol { ok3 = false }
        }
        out.append(("Each end sees the same round trip and PTP offset 0, whatever the split or hidden delay", ok3))

        var p4 = RigParams()
        p4.hidL = 4000
        let st4 = derive(p4)
        let ok4 = abs(st4.te - 2000) < tol && abs(st4.left.offsetPTP) < tol
        out.append(("4000 ns hidden one way: both ends read offset 0, the oscilloscope reads 2000 ns", ok4))

        var p5 = RigParams()
        p5.lenL = 30
        p5.compensate = false
        let ok5a = abs(derive(p5).te) < tol
        p5.epsL = 0.6
        p5.epsR = 0.4
        let st5 = derive(p5)
        let ok5b = abs(st5.left.rtt - st5.right.rtt) < tol && abs(st5.te - 60) < tol
        out.append(("Equal round trips, compensation off: te = 0 only if the two splits are equal (Kevin 2)", ok5a && ok5b))

        var ok6 = true
        for h in stride(from: -4000.0, through: 4000.0, by: 500.0) {
            for e in stride(from: 0.1, through: 0.9, by: 0.2) {
                var p6 = RigParams()
                p6.hidL = h
                p6.epsL = e
                let st6 = derive(p6)
                let c6 = consequence(p6, st6)
                let half = st6.left.rtt / 2
                if abs(c6.traceOutL - half) > tol { ok6 = false }
                if abs(c6.traceBackL - half) > tol { ok6 = false }
            }
        }
        out.append(("One-way latency from the two timestamps is half the round trip, both ways, whatever is hidden", ok6))

        var p7 = RigParams()
        let c7a = consequence(p7, derive(p7))
        p7.hidL = 4000
        let c7b = consequence(p7, derive(p7))
        let ok7a = abs(c7a.gapStamp - 1000) < tol && abs(c7a.gapScope - 1000) < tol
        let ok7b = abs(c7b.gapStamp + 1000) < tol && abs(c7b.gapScope - 1000) < tol
        out.append(("4000 ns hidden: two events 1000 ns apart are stamped in the opposite order to the oscilloscope's", ok7a && ok7b))
        return out
    }
}

/// v0.8.0 (02026-DEC-05): what a system that trusts the two clocks would conclude.
///   One-way latency as a trace reports it = receive stamp - send stamp, the two stamps
///   taken on the two clocks after PTP has set them:
///     out  = t2Read - t1 = out_true - theta      back = t4 - t3Read = back_true + theta
///   With compensation on, both equal RTT/2 whatever the split or the hidden delay.
///   Ordering test: one event in each TR; the left one really happens evGap after the right one.
///   Each TR stamps its event on its own clock (a clock behind by theta reads theta less):
///     gapStamp = evGap - (thetaL - thetaR)
///   Each event also flashes that TR's LED; the oscilloscope sees the two flashes
///     gapScope = evGap + (airL - airR)
///   so gapScope - gapStamp = te. All gaps are (left minus right); positive = the right one first.
struct Consequence {
    var traceOutL: Double
    var traceBackL: Double
    var traceOutR: Double
    var traceBackR: Double
    var gapTrue: Double
    var gapStamp: Double
    var gapScope: Double
}

extension Rig {
    static func consequence(_ p: RigParams, _ st: RigState) -> Consequence {
        let l = st.left
        let r = st.right
        let gapStamp = p.evGap - (l.theta - r.theta)
        let gapScope = p.evGap + (st.airL - st.airR)
        return Consequence(traceOutL: l.t2Read - l.t1, traceBackL: l.t4 - l.t3Read,
                           traceOutR: r.t2Read - r.t1, traceBackR: r.t4 - r.t3Read,
                           gapTrue: p.evGap, gapStamp: gapStamp, gapScope: gapScope)
    }
}
