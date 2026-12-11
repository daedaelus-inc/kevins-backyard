// RigModel.swift -- DAEDAELUS Kevin's Backyard. The observable screen state; the mathematics is in RigMath.swift (02026-DEC-11).

import SwiftUI

final class RigModel: ObservableObject {
    @Published var p = RigParams()
    @Published var carol = true
    /// v0.7.0 (a first-time viewer, 02026-DEC-04: "I don't know what listening, sync, delay request, locked, LED on signify").
    /// Plain is the default: everyday labels, and the controls a newcomer cannot use are hidden. Expert is the
    /// screen as it was up to v0.6.1. The mathematics is the same in both.
    @Published var expert: Bool = UserDefaults.standard.bool(forKey: "expertMode") {
        didSet { UserDefaults.standard.set(expert, forKey: "expertMode") }
    }
    @Published var speed: Double = 300      // simulated ns per real second
    @Published var paused = false
    private var epoch = Date()
    private var held: Double = 0
    let checks: [(String, Bool)] = Rig.selfChecks()

    // Presentation (v0.2.0)
    // Window chrome that the menu bar must also reach (02026-DEC-08).
    @Published var showFAQ = false
    @Published var introSeen: Set<Int> = []        // screens whose intro box has been closed
    @Published var readoutsOpen = true             // the bottom box; closed automatically on a short screen
    var readoutsDecided = false
    @Published var show: Int = 0            // 0 = the rig, 1 = presentation, 3 = four messages (2 was GPS: moved to GPS Simulator 02026-DEC-09)
    @Published var expIndex: Int = 0
    @Published var stepIndex: Int = 0

    var experiment: Experiment { Story.experiments[expIndex] }
    var step: StoryStep { experiment.steps[stepIndex] }

    @Published var voiceOn = false {
        didSet {
            if voiceOn && show == 1 { StoryVoice.shared.play(StoryVoice.key(expIndex, stepIndex)) }
            if !voiceOn { StoryVoice.shared.stop() }
        }
    }

    func applyStep() {
        var q = RigParams()
        step.apply(&q)
        p = q
        carol = step.carol
        restart()
        if voiceOn { StoryVoice.shared.play(StoryVoice.key(expIndex, stepIndex)) }
    }

    func nextStep() {
        if stepIndex < experiment.steps.count - 1 {
            stepIndex += 1
        } else if expIndex < Story.experiments.count - 1 {
            expIndex += 1
            stepIndex = 0
        }
        applyStep()
    }

    func backStep() {
        if stepIndex > 0 {
            stepIndex -= 1
        } else if expIndex > 0 {
            expIndex -= 1
            stepIndex = Story.experiments[expIndex].steps.count - 1
        }
        applyStep()
    }

    func chooseExperiment(_ i: Int) {
        expIndex = i
        stepIndex = 0
        applyStep()
    }

    var atFirstStep: Bool { expIndex == 0 && stepIndex == 0 }
    var atLastStep: Bool {
        expIndex == Story.experiments.count - 1 && stepIndex == experiment.steps.count - 1
    }

    var state: RigState { Rig.derive(p) }

    func simTime(_ date: Date) -> Double {
        paused ? held : held + date.timeIntervalSince(epoch) * speed
    }

    func cycleTime(_ date: Date, cycle: Double) -> Double {
        let t = simTime(date)
        return t - floor(t / cycle) * cycle
    }

    func togglePause() {
        let now = Date()
        if paused {
            epoch = now
        } else {
            held = held + now.timeIntervalSince(epoch) * speed
        }
        paused.toggle()
    }

    func setSpeed(_ s: Double) {
        let now = Date()
        if !paused {
            held = held + now.timeIntervalSince(epoch) * speed
            epoch = now
        }
        speed = s
    }

    func restart() {
        held = 0
        epoch = Date()
    }

    /// v0.5.3: the Restart button. Everything on the current screen goes back to how it
    /// starts: the rig to Kevin's yard, the story to experiment 1 step 1, GPS to its defaults.
    @Published var resetCount = 0
    func resetAll() {
        beforeHide = nil
        paused = false
        speed = 300
        if show == 1 {
            expIndex = 0
            stepIndex = 0
            applyStep()
        } else if show == 0 {
            p = RigParams()
            carol = true
            restart()
        }
        resetCount += 1
    }

    // Presets
    func kevinsYard() { p = RigParams(); restart() }

    func swapCables() {
        var q = p
        q.lenL = p.lenR; q.lenR = p.lenL
        q.epsL = p.epsR; q.epsR = p.epsL
        q.hidL = p.hidR; q.hidR = p.hidL
        p = q
        restart()
    }

    func stepTwo() {
        var q = p
        let short = min(p.lenL, p.lenR)
        q.lenL = short; q.lenR = short
        q.compensate = false
        p = q
        restart()
    }

    /// True while any extra one-way delay is in a link (set by the button or by a slider).
    var delayHidden: Bool { p.hidL != 0 || p.hidR != 0 }
    private var beforeHide: RigParams? = nil

    /// v0.5.1: the button is a switch. On: remember the settings, then Kevin's yard with
    /// 4000 ns hidden one way. Off: put back what was there before (or just clear the delay).
    /// v0.9.1: the hidden clock error as a label, e.g. "2 \u{00B5}s" or "750 ns" (half the hidden one-way delay).
    var hiddenLabel: String {
        let e = max(abs(p.hidL), abs(p.hidR)) / 2
        return e >= 1000 ? String(format: "%.0f \u{00B5}s", e / 1000) : String(format: "%.0f ns", e)
    }

    /// v0.9.1: the hidden one-way delay as a label, e.g. "4 \u{00B5}s" or "1.5 \u{00B5}s".
    var hiddenDelayLabel: String {
        let d = max(abs(p.hidL), abs(p.hidR))
        if d < 1000 { return String(format: "%.0f ns", d) }
        return d.truncatingRemainder(dividingBy: 1000) == 0 ? String(format: "%.0f \u{00B5}s", d / 1000) : String(format: "%.1f \u{00B5}s", d / 1000)
    }

    /// v0.9.1 (02026-DEC-10): the two regimes of arXiv:2604.21361 at nanosecond scale.
    /// Step 1: 1500 ns hidden on the left cable, so the left clock is 750 ns behind: less than the
    /// 1000 ns between the two events, so the order is still right but every one-way figure is wrong.
    /// Step 2: 4000 ns hidden, clock 2000 ns behind: more than the gap, so the order flips.
    func timestampPaper(step: Int) {
        if !delayHidden { beforeHide = p }
        var q = RigParams()
        q.hidL = step == 1 ? 1500 : 4000
        p = q
        restart()
    }

    func hideTwoMicroseconds() {
        if delayHidden {
            if let b = beforeHide, b.hidL == 0, b.hidR == 0 { p = b }
            else { var q = p; q.hidL = 0; q.hidR = 0; p = q }
            beforeHide = nil
        } else {
            beforeHide = p
            var q = RigParams()
            q.hidL = 4000
            p = q
        }
        restart()
    }
}
