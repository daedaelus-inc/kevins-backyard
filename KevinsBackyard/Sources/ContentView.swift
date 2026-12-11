// ContentView.swift -- DAEDAELUS Kevin's Backyard
// Layout: the two TR panels on either side, Kevin's diagram in the middle,
// the oscope slider and the equation underneath.

import SwiftUI

struct ContentView: View {
    @ObservedObject var model: RigModel

    private static let projectPath = "CLAUDE-CODE/KEVINS-BACKYARD/KevinsBackyard"

    var scopeBinding: Binding<Double> {
        Binding(get: { model.p.scope },
                set: { v in model.p.scope = abs(v) < 0.04 ? 0 : v })
    }

    var speedBinding: Binding<Double> {
        Binding(get: { model.speed }, set: { model.setSpeed($0) })
    }

    var body: some View {
        // 02026-DEC-08: the top bar and the bottom bar are pinned; only the middle gives way.
        // On a short screen (MacBook Pro) the readouts box starts closed and can be reopened.
        GeometryReader { g in
            VStack(spacing: 0) {
                ScrollView(.horizontal, showsIndicators: false) { topBar.frame(minWidth: g.size.width) }
                    .fixedSize(horizontal: false, vertical: true)
                banner
                middle
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                if model.show == 0 || model.show == 1 {
                    ClosableDrawer(title: "READOUTS", isOpen: $model.readoutsOpen) {
                        VStack(spacing: 0) { consequenceStrip; footer }
                    }
                }
                bottomBar
            }
            .onAppear {
                if !model.readoutsDecided { model.readoutsDecided = true; model.readoutsOpen = g.size.height >= 1000 }
            }
        }
        .overlay(alignment: .top) {
            if model.show != 3 && !model.introSeen.contains(model.show) {
                IntroBox(show: model.show) { model.introSeen.insert(model.show) }
                    .padding(.top, 96)
            }
        }
        .sheet(isPresented: $model.showFAQ) {
            FAQSheet(isShown: $model.showFAQ, first: "The rig")
        }
        .background(Color(white: 0.10))
        .frame(minWidth: 1100, minHeight: 560)
    }

    @ViewBuilder var middle: some View {
        // 02026-DEC-09: the GPS screen moved to its own app, GPS Simulator (~/CLAUDE-CODE/GPS-SIMULATOR).
        if model.show == 3 {
            FitsTheScreen(minWidth: 1100, minHeight: 640) { FourMessagesView().id(model.resetCount) }
        } else {
            HStack(spacing: 0) {
                ResizableSide(key: "kevins.backyard.left", defaultWidth: 290, isLeft: true) {
                    ScrollView(.vertical) { SidePanel(model: model, isLeft: true) }
                }
                VStack(spacing: 0) {
                    RigCanvas(model: model).frame(minHeight: 260)
                    if model.show == 1 {
                        storyStrip
                    } else {
                        centreControls
                    }
                }
                ResizableSide(key: "kevins.backyard.right", defaultWidth: 290, isLeft: false) {
                    ScrollView(.vertical) { SidePanel(model: model, isLeft: false) }
                }
            }
        }
    }

    var topBar: some View {
        HStack(spacing: 8) {
            Text("Kevin's Backyard").font(.system(size: 15, weight: .bold))
            Text("v" + Rig.version).font(.system(size: 11, design: .monospaced)).foregroundColor(.secondary)
            Text("SHOW").font(.system(size: 9, weight: .bold)).foregroundColor(.secondary).padding(.leading, 10)
            Picker("", selection: $model.show) {
                Text("Rig").tag(0)
                Text("Experiments 1-3").tag(1)
                Text("Four messages").tag(3)
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .frame(width: 330)
            .onChange(of: model.show) { _, newValue in
                if newValue == 1 { model.applyStep() } else { StoryVoice.shared.stop() }
            }
            // 02026-DEC-08: the TRY buttons folded into one drop-down so the bar fits a MacBook Pro.
            Menu {
                Button("Kevin's yard (100 m, 30 m)") { model.kevinsYard() }
                if model.expert {
                    Button("Swap the cables") { model.swapCables() }
                    Button("Assertion 2: trim, compensation off") { model.stepTwo() }
                }
                Divider()
                Button(model.delayHidden ? "Unhide the \(model.hiddenLabel) error" : "Hide a 2 \u{00B5}s clock error") { model.hideTwoMicroseconds() }
                Divider()
                Button("Timestamp paper, step 1: 750 ns error, order still right") { model.timestampPaper(step: 1) }
                Button("Timestamp paper, step 2: 2 \u{00B5}s error, order flips") { model.timestampPaper(step: 2) }
            } label: {
                Text(model.delayHidden ? "Try  (\(model.hiddenLabel) hidden)" : "Try")
            }
            .menuStyle(.borderedButton)
            .tint(model.delayHidden ? .orange : nil)
            .fixedSize()
            .padding(.leading, 10)
            .help("Preset settings: Kevin's yard, swap the cables, and hiding a 2 microsecond clock error from both ends")
            Spacer()
            Picker("", selection: $model.expert) {
                Text("Plain").tag(false)
                Text("Expert").tag(true)
            }
            .pickerStyle(.segmented).labelsHidden().frame(width: 130)
            .help("Plain: everyday words, fewer controls. Expert: the PTP names and every slider. The mathematics is the same.")
            Button(model.paused ? "Run" : "Pause") { model.togglePause() }
            Button("Restart") { model.resetAll() }
                .help("Put everything on this screen back to how it starts")
            Toggle(model.expert ? "Carol" : "Outside view", isOn: $model.carol).toggleStyle(.switch)
                .help("Show what neither computer can see for itself")
            Button("Develop") {
                let dir = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(Self.projectPath)
                NSWorkspace.shared.selectFile(nil, inFileViewerRootedAtPath: dir.path)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
    }

    var bannerTitle: String { model.show == 3 ? "FOUR MESSAGES" : model.show == 2 ? "GPS" : model.expert ? "KEVIN'S EXPERIMENT" : "THE EXPERIMENT" }
    var bannerText: String {
        model.show == 3
            ? "A hand-over between two ends of one cable. Each end can only know what has reached it. Four messages are what it takes for both to hold the same fact without guessing."
            : model.show == 2
            ? "The control segment exchanges signals with each satellite. Each satellite then broadcasts its time and position. A receiver only listens, and from four arrival times solves for where it is and for its own clock error."
            : model.delayHidden
            ? (model.expert
               ? "HIDDEN DELAY ON. \(model.hiddenDelayLabel) of extra delay is hidden in one direction of a cable, which makes a \(model.hiddenLabel) clock error. Both TRs still report offset 0, and the two LEDs now fire at different moments: only the oscilloscope sees it. Use Try > Unhide to go back."
               : "HIDDEN DELAY ON. One cable is \(model.hiddenDelayLabel) slower in one direction only, which puts its clock \(model.hiddenLabel) out. Both yard computers still report that their clocks are right, and the two lights now flash at different moments: only the oscilloscope sees it. Use Try > Unhide to go back.")
            : !model.expert
            ? "One computer in the office sends the time down two cables of different length to two computers in the yard. Each yard computer flashes a light on the second. Halfway between, an oscilloscope watches both lights and shows the gap between the flashes."
            : "The TT in the office is the root. PTP runs over two cables of different length to two TRs. Each TR lights its LED on the second. Halfway between, two photodiodes feed an oscilloscope. The gap between the rising edges is t\u{2091}."
    }

    var banner: some View {
        HStack {
            Text(bannerTitle).font(.system(size: 11, weight: .heavy))
            Text(bannerText)
                .font(.system(size: 11))
                .lineLimit(2)
            Spacer()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(Color(red: 0.12, green: 0.32, blue: 0.56))
    }

    var bottomBar: some View {
        HStack(spacing: 10) {
            Button("What is this screen?") { model.introSeen.remove(model.show) }
            Button("FAQ") { model.showFAQ = true }
            if (model.show == 0 || model.show == 1) && !model.readoutsOpen {
                Button("Show the readouts") { model.readoutsOpen = true }
                    .help("Open the box with the one-way latency, which-happened-first and the mathematics")
            }
            Text("Questions people ask about this screen, with the answers. GPS is now its own app: GPS Simulator.")
                .font(.system(size: 11)).foregroundColor(.secondary)
            Spacer()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 5)
        .background(Color(white: 0.16))
    }

    var centreControls: some View {
        let st = model.state
        return VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 10) {
                Text("Oscilloscope position").font(.system(size: 11, weight: .bold))
                Text("left").font(.system(size: 10)).foregroundColor(.secondary)
                Slider(value: scopeBinding, in: -1...1)
                Text("right").font(.system(size: 10)).foregroundColor(.secondary)
                Button("Middle") { model.p.scope = 0 }
                Text(String(format: "x = %+.2f m", model.p.scope * model.p.d))
                    .font(.system(size: 11, design: .monospaced))
                    .frame(width: 96, alignment: .trailing)
            }
            HStack(spacing: 10) {
                if model.expert {
                    Text(String(format: "d  %.1f m", model.p.d)).font(.system(size: 11)).frame(width: 70, alignment: .leading)
                    Slider(value: $model.p.d, in: 1...8, step: 0.5).frame(width: 130)
                    Text(String(format: "air split \u{03B5}  %.2f", st.epsAir)).font(.system(size: 11)).frame(width: 110, alignment: .leading)
                    Slider(value: $model.p.epsAir, in: 0.02...0.98).frame(width: 130).disabled(model.p.lockGauge)
                }
                Text(model.expert ? String(format: "speed  %.0f ns/s", model.speed) : "Animation speed").font(.system(size: 11)).frame(width: 120, alignment: .leading)
                Slider(value: speedBinding, in: 50...3000).frame(width: 130)
                if !model.expert {
                    Text("Drag the oscilloscope, or use the slider above. Then press Hide a 2 \u{00B5}s clock error at the top.")
                        .font(.system(size: 11)).foregroundColor(.secondary)
                }
                Spacer()
            }
            if model.expert { HStack(spacing: 10) {
                Toggle("PTP link-delay compensation", isOn: $model.p.compensate)
                Toggle("One convention for every path", isOn: $model.p.lockGauge)
                Text(String(format: "\u{03BA} = %+.2f", model.p.kappa)).font(.system(size: 11, design: .monospaced))
                Slider(value: $model.p.kappa, in: -0.95...0.95).frame(width: 220).disabled(!model.p.lockGauge)
                Spacer()
            }
            .font(.system(size: 11)) }
        }
        .padding(10)
        .background(Color(white: 0.13))
    }

    /// v0.8.0 (02026-DEC-05): what follows from trusting the clocks. Two lines.
    /// 1. The one-way latency a trace would report (green) beside what each direction really took (red).
    /// 2. Two events, one in each yard computer: their order by timestamp against the order the oscilloscope sees.
    func firstBy(_ g: Double) -> String {
        if abs(g) < 0.05 { return "together" }
        return (g > 0 ? "RIGHT" : "LEFT") + String(format: " first by %.0f ns", abs(g))
    }

    var consequenceStrip: some View {
        let st = model.state
        let c = Rig.consequence(model.p, st)
        let backwards = (c.gapStamp > 0.05 && c.gapScope < -0.05) || (c.gapStamp < -0.05 && c.gapScope > 0.05)
        let differ = abs(c.gapStamp - c.gapScope) > 0.05
        let traced = String(format: "Left cable: out %.1f ns, back %.1f ns.   Right cable: out %.1f ns, back %.1f ns.",
                            c.traceOutL, c.traceBackL, c.traceOutR, c.traceBackR)
        let really = String(format: "Really: %.1f / %.1f   and   %.1f / %.1f", st.left.out, st.left.back, st.right.out, st.right.back)
        let verdict = backwards ? "The timestamps have the order backwards."
                    : differ ? "Same order, but the timestamps have the gap wrong."
                    : "They agree."
        return VStack(alignment: .leading, spacing: 5) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text(model.expert ? "ONE-WAY LATENCY, AS TRACED" : "ONE-WAY LATENCY, AS A TRACE REPORTS IT")
                    .font(.system(size: 10, weight: .bold)).foregroundColor(.secondary).frame(width: 250, alignment: .leading)
                Text(traced).font(.system(size: 13)).foregroundColor(RigCanvas.colSeen)
                if model.carol {
                    Text(really).font(.system(size: 13, design: .monospaced)).foregroundColor(RigCanvas.colHidden)
                }
                Spacer()
            }
            .lineLimit(1)
            .minimumScaleFactor(0.75)
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text("WHICH HAPPENED FIRST?")
                    .font(.system(size: 10, weight: .bold)).foregroundColor(.secondary).frame(width: 250, alignment: .leading)
                Text(String(format: "Two events, one in each yard computer, %.0f ns apart.", abs(c.gapTrue)))
                    .font(.system(size: 13)).foregroundColor(Color(white: 0.8))
                Text("By their timestamps: " + firstBy(c.gapStamp) + ".")
                    .font(.system(size: 13)).foregroundColor(RigCanvas.colSeen)
                Text("By the oscilloscope: " + firstBy(c.gapScope) + ".")
                    .font(.system(size: 13)).foregroundColor(.white)
                Text(verdict)
                    .font(.system(size: 13, weight: .semibold)).foregroundColor(differ ? RigCanvas.colHidden : RigCanvas.colSeen)
                Spacer()
                if model.expert {
                    Text(String(format: "true gap %+.0f ns", model.p.evGap)).font(.system(size: 11, design: .monospaced))
                    Slider(value: $model.p.evGap, in: -3000...3000, step: 100).frame(width: 150)
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.75)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(white: 0.07))
    }

    var experimentBinding: Binding<Int> {
        Binding(get: { model.expIndex }, set: { model.chooseExperiment($0) })
    }

    var storyStrip: some View {
        let st = model.state
        let exp = model.experiment
        let step = model.step
        return VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text("Experiment \(model.expIndex + 1) of \(Story.experiments.count)")
                    .font(.system(size: 11, design: .monospaced)).foregroundColor(.secondary)
                Text("step \(model.stepIndex + 1) of \(exp.steps.count)")
                    .font(.system(size: 11, design: .monospaced)).foregroundColor(.secondary)
                Text(step.title).font(.system(size: 17, weight: .bold))
                Spacer()
                Toggle("Voice", isOn: $model.voiceOn).toggleStyle(.switch)
                Text("\(StoryVoice.recordedCount()) of \(StoryVoice.totalSteps()) recorded")
                    .font(.system(size: 10, design: .monospaced)).foregroundColor(.secondary)
                Button("Back") { model.backStep() }
                    .keyboardShortcut(.leftArrow, modifiers: [])
                    .disabled(model.atFirstStep)
                Button("Next") { model.nextStep() }
                    .keyboardShortcut(.rightArrow, modifiers: [])
                    .disabled(model.atLastStep)
                Picker("", selection: experimentBinding) {
                    ForEach(0..<Story.experiments.count, id: \.self) { i in
                        Text(Story.experiments[i].name).tag(i)
                    }
                }
                .labelsHidden()
                .frame(width: 270)
            }
            Text(step.say)
                .font(.system(size: 15))
                .fixedSize(horizontal: false, vertical: true)
            Text(step.watch)
                .font(.system(size: 13, design: .monospaced))
                .foregroundColor(RigCanvas.colSync)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 18) {
                Text(String(format: "NOW   t\u{2091} = %+.2f ns", st.te))
                    .foregroundColor(abs(st.te) < 0.005 ? RigCanvas.colSeen : .white)
                Text(String(format: "round trips %.0f / %.0f ns", st.left.rtt, st.right.rtt))
                    .foregroundColor(RigCanvas.colSeen)
                Text(String(format: "PTP offsets %+.1f / %+.1f ns", st.left.offsetPTP, st.right.offsetPTP))
                    .foregroundColor(RigCanvas.colSeen)
                Text(String(format: "x = %+.2f m", model.p.scope * model.p.d))
                Spacer()
                Text(exp.claim).foregroundColor(.secondary).lineLimit(1)
            }
            .font(.system(size: 11, design: .monospaced))
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.black)
    }

    var footer: some View {
        let st = model.state
        let dTheta = st.left.theta - st.right.theta
        let dAir = st.airL - st.airR
        if !model.expert { return AnyView(plainFooter) }
        return AnyView(HStack(alignment: .top, spacing: 24) {
            VStack(alignment: .leading, spacing: 3) {
                Text("WHAT THE OSCILLOSCOPE READS").font(.system(size: 10, weight: .bold)).foregroundColor(.secondary)
                Text("t\u{2091} = (\u{03B8}L - \u{03B8}R) + (airL - airR)")
                    .font(.system(size: 13, design: .monospaced))
                Text(String(format: "   = (%+.2f - %+.2f) + (%.2f - %.2f)", st.left.theta, st.right.theta, st.airL, st.airR))
                    .font(.system(size: 13, design: .monospaced))
                Text(String(format: "   = %+.2f + %+.2f = %+.2f ns", dTheta, dAir, st.te))
                    .font(.system(size: 13, weight: .bold, design: .monospaced))
                    .foregroundColor(abs(st.te) < 0.005 ? RigCanvas.colSeen : .white)
                Text(model.p.compensate
                     ? "\u{03B8} = (TT to TR) - round trip / 2      airL = 2\u{03B5}(d + x)/c      airR = 2(1 - \u{03B5})(d - x)/c"
                     : "\u{03B8} = (TT to TR), compensation off      airL = 2\u{03B5}(d + x)/c      airR = 2(1 - \u{03B5})(d - x)/c")
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundColor(.secondary)
                Text("Both paths start at the TT and end at one oscilloscope: t\u{2091} is a cycle sum. In the middle with every split at one half, every term cancels.")
                    .font(.system(size: 10))
                    .foregroundColor(.secondary)
            }
            Spacer()
            VStack(alignment: .leading, spacing: 2) {
                Text("CHECKED AGAINST THE MATHEMATICS").font(.system(size: 10, weight: .bold)).foregroundColor(.secondary)
                ForEach(0..<model.checks.count, id: \.self) { i in
                    HStack(spacing: 6) {
                        Text(model.checks[i].1 ? "\u{2713}" : "\u{2717}")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(model.checks[i].1 ? RigCanvas.colSeen : RigCanvas.colHidden)
                        Text(model.checks[i].0).font(.system(size: 10)).foregroundColor(Color(white: 0.8))
                    }
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(Color.black))
    }

    /// v0.7.0, Plain mode: the same result as the formula, in three sentences.
    var plainFooter: some View {
        let st = model.state
        let agree = abs(st.te) < 0.005
        let middle = abs(model.p.scope) < 0.0001
        let bothSayRight = abs(st.left.offsetPTP) < 0.05 && abs(st.right.offsetPTP) < 0.05
        let verdict: String = {
            if !middle { return "The oscilloscope is not in the middle, so one flash has further to travel than the other. That alone opens a gap: which flash comes first depends on where you stand." }
            if agree { return "Both computers say their clocks are right, and the oscilloscope agrees with them." }
            if bothSayRight { return "Both computers say their clocks are right. The oscilloscope says the flashes are apart. Neither computer can find that out for itself: it takes a third observer." }
            return "The yard computers themselves report a clock error here."
        }()
        return VStack(alignment: .leading, spacing: 5) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text("EACH YARD COMPUTER SAYS").font(.system(size: 10, weight: .bold)).foregroundColor(.secondary).frame(width: 190, alignment: .leading)
                Text(String(format: "Left: my clock error is %+.1f ns.   Right: my clock error is %+.1f ns.", st.left.offsetPTP, st.right.offsetPTP))
                    .font(.system(size: 14)).foregroundColor(RigCanvas.colSeen)
            }
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text("THE OSCILLOSCOPE SEES").font(.system(size: 10, weight: .bold)).foregroundColor(.secondary).frame(width: 190, alignment: .leading)
                Text(agree ? "The two flashes arrive together." : String(format: "The two flashes arrive %.2f ns apart.", abs(st.te)))
                    .font(.system(size: 14, weight: .semibold)).foregroundColor(agree ? RigCanvas.colSeen : RigCanvas.colHidden)
            }
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text("SO").font(.system(size: 10, weight: .bold)).foregroundColor(.secondary).frame(width: 190, alignment: .leading)
                Text(verdict).font(.system(size: 14)).fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, minHeight: 104, alignment: .leading)
        .background(Color.black)
    }
}
