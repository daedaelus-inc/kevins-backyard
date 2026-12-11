// FourMessages.swift -- DAEDAELUS, v0.5 (02026-DEC-09)
// v0.5 (Paul, 07:31 PT): the last step is named as the FIFTH MESSAGE. After message 4 Bob cannot let go of the
// hand-over (he does not know message 4 landed); Alice's next slot, empty or not, is what releases him. Not an extra
// message: the first message of whatever comes next. See OAE-TR-0084 v1.1, "The Fifth Message".
// v0.4 (Paul, 22:40 PT, "Abutment"): closure is witnessed by the closer's NEXT slot, whatever it carries. An empty slot is a
// no-op (a stuttering step), so it cannot be what closes; equilibrium is the case of having nothing more to send.
// v0.3: the walk starts in EQUILIBRIUM (empty slots alternating) and ends in equilibrium. AS SPECIFIED (a slot holds a
// token or nothing, so an end inside a hand-over cannot send its slot empty); in the rig today empty slots are a
// separate channel (AEL_OP_SLOT), off unless a rate is chosen, and are not tied to the ladder.
// v0.2 (Paul, 21:08 and 21:16 PT): the two lists told a one-way (FITO) story. Each end is now drawn as a LADDER of
// blocks, with the rung names of the AELink ladder (ReversibleLadder.swift), a COMMIT POINT across both, and a
// "Step back" control: logical reversibility, one rung at a time, each step back allowed by a stated fact. Stepped
// back all the way, no trace remains. Past the commit point there is no stepping back. A lost message is settled
// by ladder movement: the two ends finish level.
// "Four messages: who knows what." One transfer between two ends, one message at a time, with what each
// end knows, and does not know yet, written beside it. Any one of the four can be lost.
// Asked for on 02026-DEC-04 after a cold showing of Kevin's Backyard.
// The SAME file is used in Kevin's Backyard and in the AELink Console: keep the two copies identical.
// A diagram, not live frames. The states follow the ladder in AELink (ael_ladder: initiator IDLE, WAIT_M2,
// WAIT_M4, COMMITTED; closer IDLE, PROMISED, COMMITTED; the closer commits when m3 lands).
// No clocks, no physics vocabulary.

import SwiftUI

struct FMKnow {
    let knows: [String]
    let unknown: [String]
}

struct FMStep {
    let title: String          // what just happened
    let msg: Int               // 0 none, 1...4 the message concerned
    let pos: Double            // where the message is: 0 = at Alice, 0.5 = on the cable, 1 = at Bob
    let alice: FMKnow
    let bob: FMKnow
}

struct FMLost {
    let title: String
    let alice: FMKnow
    let bob: FMKnow
    let doubt: String          // who is in doubt
    let timer: String          // what a timer would do
}

enum FM {
    static let names = ["", "prepare", "promise", "commit", "done"]
    static let says = ["", "\u{201C}I have something for you. Ready?\u{201D}", "\u{201C}Ready. I promise to take it.\u{201D}",
                       "\u{201C}Then it is yours: commit.\u{201D}", "\u{201C}Done. I have it.\u{201D}"]

    static let aAsked = FMKnow(knows: ["I asked Bob to get ready."],
                               unknown: ["Whether my question arrived."])
    static let aDecides = FMKnow(knows: ["My question arrived.", "Bob has promised."],
                                 unknown: ["Nothing. The next move is mine."])
    static let aSaidCommit = FMKnow(knows: ["My question arrived.", "Bob has promised.", "I have said commit."],
                                    unknown: ["Whether my commit arrived.", "So: whether Bob has it yet."])
    static let bNothing = FMKnow(knows: ["Nothing has been asked of me."], unknown: ["Nothing to wonder about yet."])
    static let bPromised = FMKnow(knows: ["Alice asked.", "I have promised."],
                                  unknown: ["Whether my promise arrived.", "Whether Alice will go on to commit."])
    static let bCommitted = FMKnow(knows: ["Alice said commit.", "I have it: I am committed.",
                                           "Alice cannot end any other way now."],
                                   unknown: ["Whether Alice has heard that yet."])

    static let steps: [FMStep] = [
        FMStep(title: "Equilibrium: the empty slots go back and forth", msg: 0, pos: 0,
               alice: FMKnow(knows: ["The link is alive: my empty slot keeps coming back.", "I have something to hand to Bob."], unknown: ["Whether Bob will take it."]),
               bob: FMKnow(knows: ["The link is alive: my empty slot keeps coming back.", "Nothing has been asked of me."], unknown: ["Nothing to wonder about yet."])),
        FMStep(title: "Message 1, prepare, is on the cable", msg: 1, pos: 0.5, alice: aAsked, bob: bNothing),
        FMStep(title: "Message 1 has arrived", msg: 1, pos: 1, alice: aAsked,
               bob: FMKnow(knows: ["Alice asked me to get ready."], unknown: ["Nothing. The next move is mine."])),
        FMStep(title: "Message 2, promise, is on the cable", msg: 2, pos: 0.5, alice: aAsked, bob: bPromised),
        FMStep(title: "Message 2 has arrived", msg: 2, pos: 0, alice: aDecides, bob: bPromised),
        FMStep(title: "Message 3, commit, is on the cable", msg: 3, pos: 0.5, alice: aSaidCommit, bob: bPromised),
        FMStep(title: "Message 3 has arrived", msg: 3, pos: 1, alice: aSaidCommit,
               bob: FMKnow(knows: ["Alice said commit.", "I have it: I am committed.", "Alice cannot end any other way now."],
                           unknown: ["Nothing. The next move is mine."])),
        FMStep(title: "Message 4, done, is on the cable", msg: 4, pos: 0.5, alice: aSaidCommit, bob: bCommitted),
        FMStep(title: "Message 4 has arrived: both ends hold the same fact", msg: 4, pos: 0,
               alice: FMKnow(knows: ["Bob has it: he is committed.", "I am committed.", "We are in the same state."],
                             unknown: ["Nothing."]),
               bob: FMKnow(knows: ["I am committed.", "Alice cannot end any other way."],
                           unknown: ["Whether Alice has heard me. Her next slot will tell me, empty or not."])),
        // v0.3 (Paul, 21:54 and 21:55 PT): start in equilibrium and end in equilibrium. The return of the empty slot
        // is an event: it confirms the link is still alive and that the other end has closed its side.
        FMStep(title: "Message 5 is Alice\u{2019}s next slot: it reaches Bob, empty, and Bob can let go", msg: 0, pos: 0,
               alice: FMKnow(knows: ["The hand-over is complete: Bob has it.", "The link is alive: my empty slot keeps coming back."],
                             unknown: ["Nothing."]),
               bob: FMKnow(knows: ["The hand-over is complete: I have it.", "Alice has closed her side: her next slot arrived.", "So I can let go of this hand-over: nothing can ask me about it again.", "It was empty: she has nothing more to hand over. We are back in equilibrium."],
                           unknown: ["Nothing."]))
    ]

    static let lost: [FMLost] = [
        FMLost(title: "", alice: aAsked, bob: bNothing, doubt: "", timer: ""),
        FMLost(title: "Message 1, prepare, was lost",
               alice: FMKnow(knows: ["I asked Bob to get ready."],
                             unknown: ["Whether my question arrived.", "Or whether it arrived and his answer was lost. From here the two look the same."]),
               bob: bNothing,
               doubt: "Alice is in doubt. Bob is not: nothing reached him, and nothing has changed anywhere.",
               timer: "Alice waits, gives up and sends again. If it was really the answer that was lost, Bob now has the same request twice."),
        FMLost(title: "Message 2, promise, was lost",
               alice: FMKnow(knows: ["I asked Bob to get ready."],
                             unknown: ["Whether my question arrived.", "I cannot tell this from losing message 1."]),
               bob: bPromised,
               doubt: "Both are in doubt. Bob has made a promise and cannot tell whether Alice heard it.",
               timer: "Alice gives up or sends again. Bob is left holding a promise for a transfer Alice may have abandoned, until his own timer guesses too."),
        FMLost(title: "Message 3, commit, was lost",
               alice: FMKnow(knows: ["Bob has promised.", "I have said commit."],
                             unknown: ["Whether my commit arrived.", "I cannot tell this from losing message 4."]),
               bob: FMKnow(knows: ["Alice asked.", "I have promised."],
                           unknown: ["Whether Alice ever said commit."]),
               doubt: "Both are in doubt, and this is the hard case: Alice has said commit and Bob never heard it.",
               timer: "Each end waits and then guesses what the other did. If the two guesses differ, one end believes the transfer happened and the other believes it did not."),
        FMLost(title: "Message 4, done, was lost",
               alice: FMKnow(knows: ["Bob has promised.", "I have said commit."],
                             unknown: ["Whether my commit arrived.", "I cannot tell this from losing message 3."]),
               bob: bCommitted,
               doubt: "Alice is in doubt. Bob is committed. The two ends now differ, and Alice cannot see it.",
               timer: "Alice gives up and backs out, or sends the whole thing again. Either way the two ends disagree, or the transfer is applied twice.")
    ]

    /// Step back (logical reversal), keyed by the step the viewer is on: where it goes, who moved, and why it is allowed.
    /// From ReversibleLadder.swift: initiator WAIT_M2 -> IDLE by its own fact; closer PROMISED -> IDLE by its own fact;
    /// initiator WAIT_M4 -> WAIT_M2 only on a carrier's certificate that m3 never landed. All three are done by the rig.
    static func back(from i: Int) -> (to: Int, why: String, alice: FMKnow, bob: FMKnow)? {
        switch i {
        case 1, 2:
            return (0, "Alice stepped back one rung, on her own fact: she never said commit, so nothing can have happened. Both ends are back where they started. No trace remains: the next try is the first time.",
                    FMKnow(knows: ["My question is taken back.", "Nothing of mine is outstanding."], unknown: ["Nothing."]),
                    FMKnow(knows: ["Nothing is asked of me."], unknown: ["Nothing."]))
        case 3, 4:
            return (2, "Bob stepped back one rung, on his own fact: he holds no commit, so he may take back his promise. Alice is still one rung down. Step back again and she returns too.",
                    FMKnow(knows: ["I asked Bob to get ready."], unknown: ["Whether Bob will promise."]),
                    FMKnow(knows: ["Alice asked.", "My promise is taken back: I hold no commit."], unknown: ["Nothing. The next move is mine."]))
        case 5:
            return (4, "Alice stepped back one rung. This step needs more than her own fact: a third cell, wired to both ends, certified that her commit never reached Bob. (Here it was still on the cable.)",
                    FMKnow(knows: ["Bob has promised.", "My commit is taken back: it never reached Bob."], unknown: ["Nothing. The next move is mine."]),
                    FMKnow(knows: ["Alice asked.", "I have promised."], unknown: ["Whether Alice will go on to commit."]))
        default:
            return nil
        }
    }

    /// A lost message, settled by this link: where the ladders end, and the facts that moved them.
    static func settle(_ m: Int) -> (to: Int, why: String) {
        switch m {
        case 1: return (0, "Settled without a timer. A fact from Bob's end reaches Alice: nothing arrived. On that fact Alice steps back one rung. The two ladders are level, at the top. No trace: the next try is the first time.")
        case 2: return (0, "Settled without a timer. One fact from each end crosses: Alice never said commit, and Bob holds no commit. Bob steps back, then Alice. The two ladders are level, at the top.")
        case 3: return (0, "Settled without a timer. A third cell, wired to both ends, carries one fact each way: Alice said commit, and Bob never received it. On that one statement Alice takes back her commit, Bob his promise, and Alice her question: three steps back, one rung at a time. Level, at the top.")
        default: return (8, "Settled without a timer. A third cell, wired to both ends, carries one fact each way: Bob holds the commit. On that statement Alice steps forward to Committed. The two ladders are level, at the bottom.")
        }
    }

    static let aliceRungs: [(String, String)] = [("Nothing sent", "IDLE"), ("Asked, waiting for the promise", "WAIT_M2"),
                                                  ("Said commit, waiting for done", "WAIT_M4"), ("Committed", "COMMITTED")]
    static let bobRungs: [(String, String)] = [("Nothing promised", "IDLE"), ("Promised", "PROMISED"), ("Committed", "COMMITTED")]
    static func aliceRung(_ i: Int) -> Int { i >= 9 ? 0 : i >= 8 ? 3 : i >= 5 ? 2 : i >= 1 ? 1 : 0 }
    static func bobRung(_ i: Int) -> Int { i >= 9 ? 0 : i >= 6 ? 2 : i >= 3 ? 1 : 0 }

    static let ours = "Nobody guesses and nothing times out. The end that is in doubt stays in doubt until a fact from the other end reaches it, carried by a third cell if the direct cable is the problem. Then both ends finish the same way."
}

struct FourMessagesView: View {
    @State private var i = 0
    @State private var lostMsg = 0          // 0 = nothing lost; 1...4 = that message was lost
    @State private var backNote: String? = nil      // set when the viewer arrived here by stepping back, or by settling
    @State private var backAlice: FMKnow? = nil
    @State private var backBob: FMKnow? = nil
    @State private var cameBack = false     // the last move was a reversal
    @State private var completed = 0        // hand-overs completed since the screen opened (the token moved)
    @State private var backWho = 0          // which end moved back: 1 Alice, 2 Bob, 3 both (its lit rung is drawn orange)

    private let green = Color(red: 0.36, green: 0.80, blue: 0.45)
    private let amber = Color(red: 1.0, green: 0.66, blue: 0.20)
    private let red = Color(red: 1.0, green: 0.38, blue: 0.33)
    private let aliceCol = Color(red: 1.0, green: 0.82, blue: 0.25)
    private let bobCol = Color(red: 0.35, green: 0.80, blue: 1.0)

    private var step: FMStep { FM.steps[i] }
    private var onCable: Bool { lostMsg == 0 && step.pos == 0.5 && backNote == nil }
    private var alice: FMKnow { lostMsg > 0 ? FM.lost[lostMsg].alice : (backAlice ?? step.alice) }
    private var bob: FMKnow { lostMsg > 0 ? FM.lost[lostMsg].bob : (backBob ?? step.bob) }
    private var finished: Bool { lostMsg == 0 && i == FM.steps.count - 1 }
    private var pastCommit: Bool { i >= 6 && i <= 8 }
    private var atRest: Bool { lostMsg == 0 && (i == 0 || i == FM.steps.count - 1) }
    private var canStepBack: Bool { lostMsg == 0 && FM.back(from: i) != nil }

    private func clearBack() { backNote = nil; backAlice = nil; backBob = nil; cameBack = false; backWho = 0 }

    private func forward() {
        guard lostMsg == 0, i < FM.steps.count - 1 else { return }
        clearBack()
        i += 1
        if i == FM.steps.count - 1 { completed += 1 }
    }

    private func stepBack() {
        guard lostMsg == 0, let b = FM.back(from: i) else { return }
        backWho = (i == 3 || i == 4) ? 2 : 1
        i = b.to
        backNote = b.why; backAlice = b.alice; backBob = b.bob; cameBack = true
    }

    private func settle() {
        guard lostMsg > 0 else { return }
        let r = FM.settle(lostMsg)
        let m = lostMsg
        lostMsg = 0
        i = r.to
        backNote = r.why
        cameBack = m != 4
        backWho = m != 4 ? 3 : 0
        if m != 4 {
            backAlice = FMKnow(knows: ["Nothing of mine is outstanding."], unknown: ["Nothing."])
            backBob = FMKnow(knows: ["Nothing is asked of me."], unknown: ["Nothing."])
        } else { backAlice = nil; backBob = nil }
    }

    var body: some View {
        VStack(spacing: 12) {
            VStack(spacing: 4) {
                Text("Four messages: who knows what").font(.system(size: 31, weight: .bold))
                Text("One hand-over between two ends of a cable. It starts in equilibrium (each end\u{2019}s empty slot going out and back; picture an empty bucket) and ends there. Step forward sends one message at a time; each end moves down its own ladder. Step back takes one rung back, above the commit point. A message on the cable can be lost.")
                    .font(.system(size: 17)).foregroundStyle(.secondary).multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            HStack(alignment: .top, spacing: 16) {
                endPanel("ALICE", "the end that is handing over", aliceCol, alice, isAlice: true)
                VStack(spacing: 10) {
                    Text(lostMsg > 0 ? FM.lost[lostMsg].title : (backNote != nil ? (cameBack ? "Stepped back" : "Settled") : step.title))
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundStyle(lostMsg > 0 ? red : (backNote != nil && cameBack ? amber : Color.primary))
                    lane
                    messageList
                }
                .frame(minWidth: 400, maxWidth: .infinity)
                endPanel("BOB", "the end that is receiving", bobCol, bob, isAlice: false)
            }
            outcome
            controls
        }
        .padding(22)
        .frame(maxWidth: 1800)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    // MARK: the two ladders

    /// Rows are shared by both ladders so that the commit point is one line across:
    /// row 0: nothing sent / nothing promised; row 1: asked / promised; row 2: said commit / (Bob waits);
    /// COMMIT POINT; row 3: committed / committed.
    private func endPanel(_ name: String, _ role: String, _ col: Color, _ k: FMKnow, isAlice: Bool) -> some View {
        let lit = isAlice ? FM.aliceRung(lostMsg > 0 ? 2 * lostMsg - 1 : i) : FM.bobRung(lostMsg > 0 ? 2 * lostMsg - 1 : i)
        let rows: [Int?] = isAlice ? [0, 1, 2, 3] : [0, 1, nil, 2]
        return VStack(alignment: .leading, spacing: 5) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text(name).font(.system(size: 26, weight: .heavy)).foregroundStyle(col)
                Text(role).font(.system(size: 14)).foregroundStyle(.secondary)
            }
            ForEach(0..<4, id: \.self) { r in
                if r == 3 { commitLine }
                if let rung = rows[r] {
                    let t = isAlice ? FM.aliceRungs[rung] : FM.bobRungs[rung]
                    rungBlock(rung + 1, t.0, t.1, lit: rung == lit, col: col, committed: t.1 == "COMMITTED", orange: backWho == 3 || backWho == (isAlice ? 1 : 2))
                } else {
                    Text("Bob waits here: nothing for him to do until the commit arrives")
                        .font(.system(size: 12)).foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity).frame(height: 46)
                }
            }
            Text("KNOWS").font(.system(size: 13, weight: .bold)).foregroundStyle(green).padding(.top, 6)
            ForEach(k.knows, id: \.self) { s in bullet(s, green) }
            Text("DOES NOT KNOW YET").font(.system(size: 13, weight: .bold)).foregroundStyle(amber).padding(.top, 3)
            ForEach(k.unknown, id: \.self) { s in bullet(s, amber) }
            Spacer(minLength: 0)
        }
        .padding(14)
        .frame(width: 430, height: 520, alignment: .topLeading)
        .background(RoundedRectangle(cornerRadius: 10).fill(Color.gray.opacity(0.14)))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(col.opacity(0.7), lineWidth: 1.5))
    }

    private func rungBlock(_ n: Int, _ plain: String, _ state: String, lit: Bool, col: Color, committed: Bool, orange: Bool) -> some View {
        let fill: Color = lit ? (orange ? amber : (committed ? green : col)) : Color.gray.opacity(0.22)
        return HStack(spacing: 8) {
            Text("\(n)").font(.system(size: 15, weight: .bold, design: .monospaced))
            Text(plain).font(.system(size: 16, weight: .semibold))
            Spacer(minLength: 4)
            Text(state).font(.system(size: 11, design: .monospaced)).opacity(0.75)
        }
        .foregroundStyle(lit ? Color.black : Color.primary.opacity(0.6))
        .padding(.horizontal, 10)
        .frame(maxWidth: .infinity).frame(height: 46)
        .background(RoundedRectangle(cornerRadius: 6).fill(fill))
        .animation(.easeInOut(duration: 0.35), value: lit)
    }

    private var commitLine: some View {
        HStack(spacing: 6) {
            Rectangle().fill(red.opacity(0.8)).frame(height: 2)
            Text("COMMIT POINT").font(.system(size: 11, weight: .heavy)).foregroundStyle(red).fixedSize()
            Rectangle().fill(red.opacity(0.8)).frame(height: 2)
        }
        .frame(height: 16)
        .help("Above this line an end can step back, one rung at a time. Below it there is no stepping back: a committed hand-over is undone only by a new hand-over in the other direction.")
    }

    private func bullet(_ s: String, _ col: Color) -> some View {
        HStack(alignment: .top, spacing: 6) {
            Circle().fill(col).frame(width: 7, height: 7).padding(.top, 7)
            Text(s).font(.system(size: 16)).fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: the cable

    private var lane: some View {
        GeometryReader { g in
            let w = g.size.width
            let pos = lostMsg > 0 ? 0.5 : step.pos
            let m = lostMsg > 0 ? lostMsg : (backNote != nil ? 0 : step.msg)
            let toBob = m == 1 || m == 3
            ZStack {
                Rectangle().fill(Color.gray.opacity(0.6)).frame(height: 2)
                if atRest {
                    TimelineView(.animation) { tl in
                        let t = tl.date.timeIntervalSinceReferenceDate
                        let a = (sin(t * 1.5) + 1) / 2
                        let b = (sin(t * 1.5 + Double.pi) + 1) / 2
                        ZStack {
                            emptySlot("Alice\u{2019}s slot: empty", aliceCol).position(x: 110 + (w - 220) * a, y: g.size.height / 2 - 22)
                            emptySlot("Bob\u{2019}s slot: empty", bobCol).position(x: 110 + (w - 220) * b, y: g.size.height / 2 + 22)
                        }
                    }
                    Text("equilibrium: each end\u{2019}s empty slot goes out and comes back. Every return confirms the link is alive.")
                        .font(.system(size: 13)).foregroundStyle(.secondary)
                        .position(x: w / 2, y: g.size.height - 8)
                } else if m > 0 {
                    VStack(spacing: 3) {
                        Text(FM.says[m]).font(.system(size: 16)).foregroundStyle(.secondary)
                        HStack(spacing: 5) {
                            if lostMsg > 0 { Image(systemName: "xmark.circle.fill") }
                            if !toBob { Image(systemName: "arrow.left") }
                            Text("\(m)  \(FM.names[m])").font(.system(size: 18, weight: .bold))
                            if toBob { Image(systemName: "arrow.right") }
                        }
                        .padding(.horizontal, 10).padding(.vertical, 5)
                        .background(Capsule().fill(lostMsg > 0 ? red : (toBob ? aliceCol : bobCol)))
                        .foregroundStyle(.black)
                        Text(lostMsg > 0 ? "lost on the cable" : (pos == 0.5 ? "on the cable" : "arrived"))
                            .font(.system(size: 14)).foregroundStyle(lostMsg > 0 ? red : Color.secondary)
                    }
                    .position(x: 100 + (w - 200) * pos, y: g.size.height / 2)
                    .animation(.easeInOut(duration: 0.6), value: i)
                } else if backNote != nil {
                    Text(cameBack ? "a rung was taken back: not yet back to equilibrium" : "nothing on the cable")
                        .font(.system(size: 14)).foregroundStyle(cameBack ? amber : Color.secondary)
                        .position(x: w / 2, y: g.size.height / 2 + 18)
                }
            }
        }
        .frame(height: 130)
    }

    /// An empty slot: picture an empty bucket. An outline with nothing in it.
    private func emptySlot(_ label: String, _ col: Color) -> some View {
        Text(label).font(.system(size: 13, weight: .semibold)).foregroundStyle(col)
            .padding(.horizontal, 10).padding(.vertical, 4)
            .overlay(Capsule().stroke(col, style: StrokeStyle(lineWidth: 2, dash: [5, 4])))
    }

    private var messageList: some View {
        VStack(alignment: .leading, spacing: 5) {
            ForEach(1...4, id: \.self) { m in
                let arrived = lostMsg == 0 ? (i >= 2 * m) : (m < lostMsg)
                let flying = lostMsg == 0 && i == 2 * m - 1 && backNote == nil
                HStack(spacing: 8) {
                    Image(systemName: lostMsg == m ? "xmark.circle.fill" : (arrived ? "checkmark.circle.fill" : (flying ? "circle.dotted" : "circle")))
                        .foregroundStyle(lostMsg == m ? red : (arrived ? green : Color.secondary))
                    Text("\(m)  \(FM.names[m])").font(.system(size: 17, weight: .semibold)).frame(width: 120, alignment: .leading)
                    Text(m == 1 || m == 3 ? "Alice to Bob" : "Bob to Alice").font(.system(size: 15)).foregroundStyle(.secondary)
                    Text(lostMsg == m ? "lost" : (arrived ? "arrived" : (flying ? "on the cable" : "not sent")))
                        .font(.system(size: 15)).foregroundStyle(lostMsg == m ? red : Color.secondary)
                }
            }
            Text("Hand-overs completed: \(completed)").font(.system(size: 15, weight: .semibold)).foregroundStyle(green).padding(.top, 8)
            Text(atRest ? "In equilibrium: nothing is in doubt at either end."
                 : (pastCommit && lostMsg == 0 ? "Past the commit point: no stepping back. Undo is a new hand-over the other way."
                 : "Above the commit point: either end can still step back."))
                .font(.system(size: 14, weight: .semibold)).foregroundStyle(atRest ? green : (pastCommit && lostMsg == 0 ? red : amber))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.top, 4)
    }

    // MARK: what just happened

    @ViewBuilder
    private var outcome: some View {
        if lostMsg > 0 {
            VStack(alignment: .leading, spacing: 8) {
                line("WHO IS IN DOUBT", FM.lost[lostMsg].doubt, amber)
                line("WITH A TIMER", FM.lost[lostMsg].timer + " The two ladders can end at different heights.", red)
                line("WITH THIS LINK", FM.ours + " Press \u{201C}Settle it\u{201D} to watch the ladders move.", green)
                line("EQUILIBRIUM", "Has not returned: no empty slot is coming back on this cable. That absence is not waited out with a timer. A third cell sees the broken exchange as an event.", Color.secondary)
            }
            .padding(14)
            .frame(maxWidth: 1300, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 10).fill(Color.gray.opacity(0.14)))
        } else if let note = backNote {
            VStack(alignment: .leading, spacing: 8) {
                line(cameBack ? "STEPPED BACK" : "SETTLED", note, cameBack ? amber : green)
                if i == 0 {
                    line("NO TRACE", "Both ends are on their top rung, exactly as before the first message. Nothing has to be cleaned up, and nothing was guessed. Step forward starts a first attempt, not a retry.", green)
                    line("EQUILIBRIUM", "The empty slots are going back and forth again. The same event ends a completed hand-over and a reversed one; the only difference is whether the token moved (hand-overs completed: \(completed)).", Color.secondary)
                }
            }
            .padding(14)
            .frame(maxWidth: 1300, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 10).fill(Color.gray.opacity(0.14)))
        } else if finished {
            VStack(alignment: .leading, spacing: 8) {
                line("WHAT YOU JUST SAW", "Equilibrium, four messages, equilibrium. Each message removed one \u{201C}does not know yet\u{201D} and moved one end one rung down. The last doubt, whether Alice heard \u{201C}done\u{201D}, was removed by no extra message: her next slot arrived. This time it was empty. Had she another hand-over ready, that slot would have carried its \u{201C}prepare\u{201D}, and one hand-over would run into the next with no pause. Neither end guessed. Start again, and this time step back before the commit point.", green)
                line("AS SPECIFIED", "An end does not send its next slot, empty or carrying a new hand-over, while it still holds an open one. The empty slot itself carries nothing and changes nothing. In today\u{2019}s rig the empty slots run as a separate channel and are not yet tied to the ladder.", Color.secondary)
                line("THE SAME SHAPE", "A clock-setting exchange closes a loop with four timestamps and gets a number both ends accept. A hand-over closes a loop with four messages and gets a fact both ends hold.", Color.secondary)
            }
            .padding(14)
            .frame(maxWidth: 1300, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 10).fill(Color.gray.opacity(0.14)))
        } else {
            Text(onCable ? "This message is on the cable. Neither end knows yet whether it will arrive."
                 : (i == 6 || i == 7 ? "The commit has reached Bob. From here the hand-over can only finish."
                    : (i == 8 ? "One doubt is left: Bob does not yet know that Alice heard him. Step forward." : " ")))
                .font(.system(size: 17)).foregroundStyle(.secondary).frame(height: 56)
        }
    }

    private func line(_ head: String, _ text: String, _ col: Color) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text(head).font(.system(size: 14, weight: .bold)).foregroundStyle(col).frame(width: 185, alignment: .leading).padding(.top, 3)
            Text(text).font(.system(size: 17)).fixedSize(horizontal: false, vertical: true)
        }
    }

    private var controls: some View {
        HStack(spacing: 10) {
            Button("Start again") { lostMsg = 0; clearBack(); i = 0 }
            Button("Step back") { stepBack() }
                .disabled(!canStepBack)
                .keyboardShortcut(.leftArrow, modifiers: [])
                .help(pastCommit ? "Past the commit point there is no stepping back" : "Take one rung back (a protocol step, not an undo of the picture)")
            Button(finished ? "Finished" : "Step forward") { forward() }
                .disabled(lostMsg > 0 || finished)
                .keyboardShortcut(.rightArrow, modifiers: [])
            Button("Lose this message") { clearBack(); lostMsg = step.msg }
                .disabled(!onCable)
                .help("Only while a message is on the cable")
            if lostMsg > 0 {
                Button("Settle it") { settle() }
                Button("Put the message back") { lostMsg = 0 }
            }
            Text(lostMsg > 0 ? "Settle it shows how this link ends the doubt."
                 : "One step at a time, in either direction. Left and right arrow keys also work.")
                .font(.system(size: 15)).foregroundStyle(.secondary)
        }
        .controlSize(.large)
    }
}
