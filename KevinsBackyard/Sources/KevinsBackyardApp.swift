// KevinsBackyardApp.swift -- DAEDAELUS Kevin's Backyard, v0.1.0 (02026-DEC-04)
// Kevin Stanton's two-photodiode PTP experiment as a rig you can move.

import SwiftUI

@main
struct KevinsBackyardApp: App {
    // A plain reference, not @StateObject: the App must not observe the model, or every tick rebuilds the menu bar
    // and closes an open menu (same fix as AELink Console v0.30.16). The views still observe it.
    // made exactly once (a static is created on first use), and held without observing
    private static let sharedModel = RigModel()
    private let model = Self.sharedModel

    var body: some Scene {
        WindowGroup("Kevin's Backyard") {
            ContentView(model: model)
                .fillsScreenOnLaunch()
                .preferredColorScheme(.dark)
        }
        .defaultSize(width: 1500, height: 940)
        // 02026-DEC-08: every on-screen control is also in the menu bar, so nothing is lost
        // if the window is ever too small to show the top bar.
        .commands { RigCommands(model: model) }
    }
}

struct RigCommands: Commands {
    let model: RigModel

    var body: some Commands {
        CommandMenu("Show") {
            Button("Rig") { model.show = 0 }.keyboardShortcut("1")
            Button("Experiments 1-3") { model.show = 1; model.applyStep() }.keyboardShortcut("2")
            Button("Four messages") { model.show = 3 }.keyboardShortcut("3")
            Divider()
            Button("Plain or Expert") { model.expert.toggle() }.keyboardShortcut("e")
            Button("Outside view (Carol) on or off") { model.carol.toggle() }.keyboardShortcut("k")
            Button("Readouts box open or closed") { model.readoutsOpen.toggle() }.keyboardShortcut("r")
            Divider()
            Button("Run or Pause") { model.togglePause() }.keyboardShortcut(".")
            Button("Restart") { model.resetAll() }.keyboardShortcut("r", modifiers: [.command, .shift])
        }
        CommandMenu("Try") {
            Button("Kevin's yard (100 m, 30 m)") { model.kevinsYard() }
            Button("Swap the cables") { model.swapCables() }
            Button("Assertion 2: trim, compensation off") { model.stepTwo() }
            Button("Hide or unhide the 2 \u{00B5}s clock error") { model.hideTwoMicroseconds() }
            Divider()
            Button("Timestamp paper, step 1: 750 ns error, order still right") { model.timestampPaper(step: 1) }
            Button("Timestamp paper, step 2: 2 \u{00B5}s error, order flips") { model.timestampPaper(step: 2) }
        }
        CommandGroup(after: .help) {
            Button("What is this screen?") { model.introSeen.remove(model.show) }
            Button("FAQ") { model.showFAQ = true }.keyboardShortcut("/", modifiers: [.command, .shift])
        }
    }
}
