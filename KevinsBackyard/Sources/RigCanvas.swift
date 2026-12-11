// RigCanvas.swift -- DAEDAELUS Kevin's Backyard
// Kevin Stanton's diagram ("2026-12-04 KBS"), drawn with his labels:
// TT (Time Transmitter, the root), two TRs (Time Receivers), PTP on both cables,
// d and d, the photodiode pair, the oscope, and t_e.

import SwiftUI

struct RigCanvas: View {
    @ObservedObject var model: RigModel

    static let colSync = Color(red: 1.0, green: 0.86, blue: 0.25)
    static let colReq = Color(red: 0.35, green: 0.85, blue: 1.0)
    static let colLine = Color(white: 0.78)
    static let colDim = Color(white: 0.45)
    static let colSeen = Color(red: 0.45, green: 0.90, blue: 0.50)
    static let colHidden = Color(red: 1.0, green: 0.45, blue: 0.40)
    static let colLED = Color(red: 1.0, green: 0.20, blue: 0.15)

    @State private var grabbed = false
    @State private var grabOffset = 0.0

    var body: some View {
        GeometryReader { geo in
            TimelineView(.animation) { tl in
                Canvas { context, size in
                    drawRig(context, size, tl.date)
                }
            }
            .background(Color.black)
            .contentShape(Rectangle())
            .gesture(scopeDrag(geo.size))
            .onContinuousHover { phase in
                if case .active(let pt) = phase, onScope(pt, geo.size) { NSCursor.openHand.set() }
                else { NSCursor.arrow.set() }
            }
        }
    }

    // v0.5.2: the oscope and its photodiode pair can be dragged side to side.
    // The same numbers as drawRig uses: keep the two in step.
    func scopeGeometry(_ size: CGSize) -> (midX: Double, span: Double, pdX: Double, scY: Double, baseY: Double) {
        let w = Double(size.width), h = Double(size.height)
        let ledLx = w * 0.17 + 32 + 18
        let ledRx = w * 0.83 - 32 - 18
        let span = (ledRx - ledLx) / 2 - 16
        return (w / 2, span, w / 2 + model.p.scope * span, h * 0.19, h * 0.50)
    }

    func onScope(_ pt: CGPoint, _ size: CGSize) -> Bool {
        let g = scopeGeometry(size)
        let x = Double(pt.x), y = Double(pt.y)
        let inBox = abs(x - g.pdX) <= 100 + 8 && y >= g.scY - 56 - 30 && y <= g.scY + 56 + 8
        let inStem = abs(x - g.pdX) <= 22 && y > g.scY + 56 && y <= g.baseY + 45
        return inBox || inStem
    }

    func scopeDrag(_ size: CGSize) -> some Gesture {
        DragGesture(minimumDistance: 1)
            .onChanged { v in
                let g = scopeGeometry(size)
                if !grabbed {
                    guard onScope(v.startLocation, size) else { return }
                    grabbed = true
                    grabOffset = g.pdX - Double(v.startLocation.x)
                    NSCursor.closedHand.set()
                }
                let s = (Double(v.location.x) + grabOffset - g.midX) / g.span
                var snapped = min(1.0, max(-1.0, s))
                if abs(snapped) < 0.04 { snapped = 0 }   // same snap to the middle as the slider
                model.p.scope = snapped
            }
            .onEnded { _ in grabbed = false; NSCursor.arrow.set() }
    }

    // MARK: helpers

    func label(_ ctx: GraphicsContext, _ s: String, _ x: Double, _ y: Double,
               size: Double = 13, color: Color = .white, bold: Bool = false,
               mono: Bool = false, anchor: UnitPoint = .center) {
        let font = Font.system(size: size, weight: bold ? .bold : .regular,
                               design: mono ? .monospaced : .default)
        ctx.draw(Text(s).font(font).foregroundColor(color), at: CGPoint(x: x, y: y), anchor: anchor)
    }

    func line(_ ctx: GraphicsContext, _ x1: Double, _ y1: Double, _ x2: Double, _ y2: Double,
              color: Color, width: Double = 1.5, dashed: Bool = false) {
        var path = Path()
        path.move(to: CGPoint(x: x1, y: y1))
        path.addLine(to: CGPoint(x: x2, y: y2))
        if dashed {
            ctx.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: width, dash: [3, 4]))
        } else {
            ctx.stroke(path, with: .color(color), lineWidth: width)
        }
    }

    func dot(_ ctx: GraphicsContext, _ x: Double, _ y: Double, _ r: Double, _ color: Color) {
        let rect = CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r)
        ctx.fill(Path(ellipseIn: rect), with: .color(color))
    }

    func boxStroke(_ ctx: GraphicsContext, _ rect: CGRect, color: Color, width: Double = 2) {
        ctx.fill(Path(rect), with: .color(Color(white: 0.10)))
        ctx.stroke(Path(rect), with: .color(color), lineWidth: width)
    }

    func cablePoints(_ ax: Double, _ ay: Double, _ bx: Double, _ by: Double, length: Double) -> [CGPoint] {
        let loops = min(9.0, max(0.0, (length - 20.0) / 10.0))
        let dx = bx - ax
        let dy = by - ay
        let span = max(1.0, (dx * dx + dy * dy).squareRoot())
        let nx = -dy / span
        let ny = dx / span
        let amp = loops > 0.2 ? 30.0 : 0.0
        var pts: [CGPoint] = []
        let steps = 240
        for i in 0...steps {
            let u = Double(i) / Double(steps)
            let wave = sin(2 * Double.pi * loops * u)
            let envelope = sin(Double.pi * u)
            let off = amp * wave * envelope
            let px = ax + dx * u + nx * off
            let py = ay + dy * u + ny * off
            pts.append(CGPoint(x: px, y: py))
        }
        return pts
    }

    func pointAlong(_ pts: [CGPoint], _ f: Double) -> CGPoint {
        guard pts.count > 1 else { return pts.first ?? CGPoint(x: 0, y: 0) }
        let ff = min(1.0, max(0.0, f))
        var cum: [Double] = [0]
        for i in 1..<pts.count {
            let ddx = Double(pts[i].x) - Double(pts[i - 1].x)
            let ddy = Double(pts[i].y) - Double(pts[i - 1].y)
            cum.append(cum[i - 1] + (ddx * ddx + ddy * ddy).squareRoot())
        }
        let target = ff * cum[cum.count - 1]
        for i in 1..<pts.count {
            if cum[i] >= target {
                let seg = cum[i] - cum[i - 1]
                let u = seg > 0 ? (target - cum[i - 1]) / seg : 0.0
                let ax = Double(pts[i - 1].x)
                let ay = Double(pts[i - 1].y)
                let bx = Double(pts[i].x)
                let by = Double(pts[i].y)
                return CGPoint(x: ax + (bx - ax) * u, y: ay + (by - ay) * u)
            }
        }
        return pts[pts.count - 1]
    }

    func strokePoints(_ ctx: GraphicsContext, _ pts: [CGPoint], color: Color, width: Double) {
        guard pts.count > 1 else { return }
        var path = Path()
        path.move(to: pts[0])
        for i in 1..<pts.count { path.addLine(to: pts[i]) }
        ctx.stroke(path, with: .color(color), lineWidth: width)
    }

    /// A rotating clock: the hand is at twelve exactly when this clock reads "the second".
    func clock(_ ctx: GraphicsContext, _ cx: Double, _ cy: Double, _ r: Double,
               reading: Double, second: Double, period: Double, title: String, color: Color) {
        let face = CGRect(x: cx - r, y: cy - r, width: 2 * r, height: 2 * r)
        ctx.fill(Path(ellipseIn: face), with: .color(Color(white: 0.08)))
        ctx.stroke(Path(ellipseIn: face), with: .color(color), lineWidth: 1.5)
        for k in 0..<12 {
            let a = Double(k) / 12.0 * 2 * Double.pi
            let r1 = k == 0 ? r * 0.70 : r * 0.84
            line(ctx, cx + r1 * sin(a), cy - r1 * cos(a), cx + r * sin(a), cy - r * cos(a),
                 color: k == 0 ? Self.colSync : Self.colDim, width: k == 0 ? 2.5 : 1)
        }
        let frac = (reading - second) / period
        let ang = frac * 2 * Double.pi
        line(ctx, cx, cy, cx + r * 0.82 * sin(ang), cy - r * 0.82 * cos(ang), color: .white, width: 2)
        dot(ctx, cx, cy, 2.5, .white)
        label(ctx, title, cx, cy - r - 11, size: 11, color: color, bold: true)
        label(ctx, String(format: "%+.1f ns", reading - second), cx, cy + r + 11,
              size: 11, color: .white, mono: true)
    }

    // MARK: the drawing

    func drawRig(_ ctx: GraphicsContext, _ size: CGSize, _ date: Date) {
        let st = model.state
        let p = model.p
        let t = model.cycleTime(date, cycle: st.cycle)
        let w = Double(size.width)
        let h = Double(size.height)

        // Geometry
        let baseY = h * 0.50
        let trW = 64.0
        let trH = 92.0
        let trLx = w * 0.17
        let trRx = w * 0.83
        let ledLx = trLx + trW / 2 + 18
        let ledRx = trRx - trW / 2 - 18
        let midX = w / 2
        let span = (ledRx - ledLx) / 2 - 16
        let pdX = midX + p.scope * span
        let ttW = 92.0
        let ttX = midX
        let ttY = h * 0.86
        let scW = 200.0
        let scH = 112.0
        let scY = h * 0.19
        let scX = min(w - scW / 2 - 8, max(scW / 2 + 8, pdX))

        // Cables: left and right, both labelled PTP as Kevin drew them
        let ptsL = cablePoints(ttX - ttW / 2 + 16, ttY - ttW / 2, trLx, baseY + trH / 2, length: p.lenL)
        let ptsR = cablePoints(ttX + ttW / 2 - 16, ttY - ttW / 2, trRx, baseY + trH / 2, length: p.lenR)
        strokePoints(ctx, ptsL, color: Self.colLine, width: 2)
        strokePoints(ctx, ptsR, color: Self.colLine, width: 2)
        let labL = pointAlong(ptsL, 0.55)
        let labR = pointAlong(ptsR, 0.55)
        label(ctx, model.expert ? "PTP" : "cable", Double(labL.x) - 52, Double(labL.y), size: 17, color: .white, bold: true)
        label(ctx, String(format: "%.0f m", p.lenL), Double(labL.x) - 52, Double(labL.y) + 18,
              size: 11, color: Self.colDim, mono: true)
        label(ctx, model.expert ? "PTP" : "cable", Double(labR.x) + 52, Double(labR.y), size: 17, color: .white, bold: true)
        label(ctx, String(format: "%.0f m", p.lenR), Double(labR.x) + 52, Double(labR.y) + 18,
              size: 11, color: Self.colDim, mono: true)
        if model.carol {
            if p.hidL != 0 {
                label(ctx, String(format: "hidden %+.0f ns", p.hidL), Double(labL.x) - 52, Double(labL.y) + 34,
                      size: 11, color: Self.colHidden, mono: true)
            }
            if p.hidR != 0 {
                label(ctx, String(format: "hidden %+.0f ns", p.hidR), Double(labR.x) + 52, Double(labR.y) + 34,
                      size: 11, color: Self.colHidden, mono: true)
            }
        }

        // PTP messages in flight
        drawMessages(ctx, st.left, ptsL, t)
        drawMessages(ctx, st.right, ptsR, t)

        // TT, the root
        let ttRect = CGRect(x: ttX - ttW / 2, y: ttY - ttW / 2, width: ttW, height: ttW)
        boxStroke(ctx, ttRect, color: .white)
        label(ctx, model.expert ? "TT" : "OFFICE", ttX, ttY - 6, size: model.expert ? 30 : 18, color: .white, bold: true)
        label(ctx, model.expert ? "Time Transmitter (root)" : "sends the time (TT)", ttX, ttY + 22, size: 9, color: Self.colDim)
        clock(ctx, ttX + ttW / 2 + 62, ttY, 30, reading: t, second: st.tSecond, period: st.cycle,
              title: model.expert ? "TT clock" : "office clock", color: .white)

        // The two TRs
        let rectL = CGRect(x: trLx - trW / 2, y: baseY - trH / 2, width: trW, height: trH)
        let rectR = CGRect(x: trRx - trW / 2, y: baseY - trH / 2, width: trW, height: trH)
        boxStroke(ctx, rectL, color: .white)
        boxStroke(ctx, rectR, color: .white)
        label(ctx, model.expert ? "TR" : "YARD", trLx, baseY - 4, size: model.expert ? 26 : 17, color: .white, bold: true)
        label(ctx, model.expert ? "TR" : "YARD", trRx, baseY - 4, size: model.expert ? 26 : 17, color: .white, bold: true)
        label(ctx, model.expert ? "Time Receiver" : "sets its clock (TR)", trLx, baseY + 24, size: 8, color: Self.colDim)
        label(ctx, model.expert ? "Time Receiver" : "sets its clock (TR)", trRx, baseY + 24, size: 8, color: Self.colDim)
        clock(ctx, trLx - 6, baseY - trH / 2 - 62, 30, reading: t - st.left.theta, second: st.tSecond,
              period: st.cycle, title: model.expert ? "left TR clock" : "left yard clock", color: Self.colSync)
        clock(ctx, trRx + 6, baseY - trH / 2 - 62, 30, reading: t - st.right.theta, second: st.tSecond,
              period: st.cycle, title: model.expert ? "right TR clock" : "right yard clock", color: Self.colReq)
        if model.carol {
            label(ctx, String(format: model.expert ? "behind TT by %+.1f ns" : "really behind by %+.1f ns", st.left.theta), trLx - 6, baseY - trH / 2 - 122,
                  size: 11, color: Self.colHidden, mono: true)
            label(ctx, String(format: model.expert ? "behind TT by %+.1f ns" : "really behind by %+.1f ns", st.right.theta), trRx + 6, baseY - trH / 2 - 122,
                  size: 11, color: Self.colHidden, mono: true)
        }

        // LEDs: lit on the second, by each TR's own clock
        let litL = t >= st.fireL
        let litR = t >= st.fireR
        line(ctx, trLx + trW / 2, baseY - 12, ledLx - 7, baseY - 12, color: Self.colLine)
        line(ctx, trRx - trW / 2, baseY - 12, ledRx + 7, baseY - 12, color: Self.colLine)
        if litL { dot(ctx, ledLx, baseY - 12, 15, Self.colLED.opacity(0.30)) }
        if litR { dot(ctx, ledRx, baseY - 12, 15, Self.colLED.opacity(0.30)) }
        dot(ctx, ledLx, baseY - 12, 7, litL ? Self.colLED : Color(white: 0.25))
        dot(ctx, ledRx, baseY - 12, 7, litR ? Self.colLED : Color(white: 0.25))
        label(ctx, model.expert ? "LED" : "light", ledLx, baseY - 34, size: 9, color: Self.colDim)
        label(ctx, model.expert ? "LED" : "light", ledRx, baseY - 34, size: 9, color: Self.colDim)

        // Light in the air
        if litL {
            let f = st.airL > 0 ? min(1.0, (t - st.fireL) / st.airL) : 1.0
            let endX = ledLx + (pdX - 8 - ledLx) * f
            line(ctx, ledLx, baseY - 12, endX, baseY - 12, color: Self.colLED.opacity(f < 1 ? 1.0 : 0.45), width: 2)
        }
        if litR {
            let f = st.airR > 0 ? min(1.0, (t - st.fireR) / st.airR) : 1.0
            let endX = ledRx + (pdX + 8 - ledRx) * f
            line(ctx, ledRx, baseY - 12, endX, baseY - 12, color: Self.colLED.opacity(f < 1 ? 1.0 : 0.45), width: 2)
        }

        // Photodiode pair, back to back, and the leads up to the oscope
        let pdL = CGRect(x: pdX - 12, y: baseY - 22, width: 9, height: 20)
        let pdR = CGRect(x: pdX + 3, y: baseY - 22, width: 9, height: 20)
        ctx.fill(Path(pdL), with: .color(t >= st.arrL ? Self.colSync : Color(white: 0.3)))
        ctx.fill(Path(pdR), with: .color(t >= st.arrR ? Self.colReq : Color(white: 0.3)))
        ctx.stroke(Path(pdL), with: .color(.white), lineWidth: 1)
        ctx.stroke(Path(pdR), with: .color(.white), lineWidth: 1)
        line(ctx, pdX - 7, baseY - 22, scX - 7, scY + scH / 2, color: Self.colLine)
        line(ctx, pdX + 7, baseY - 22, scX + 7, scY + scH / 2, color: Self.colLine)

        // d and d, as Kevin marked them
        let dimY = baseY + 30
        line(ctx, ledLx, dimY, pdX - 4, dimY, color: Self.colLine, width: 1)
        line(ctx, pdX + 4, dimY, ledRx, dimY, color: Self.colLine, width: 1)
        line(ctx, ledLx, dimY - 7, ledLx, dimY + 7, color: Self.colLine, width: 1)
        line(ctx, ledRx, dimY - 7, ledRx, dimY + 7, color: Self.colLine, width: 1)
        line(ctx, pdX - 4, dimY - 9, pdX - 4, dimY + 9, color: Self.colLine, width: 1)
        line(ctx, pdX + 4, dimY - 9, pdX + 4, dimY + 9, color: Self.colLine, width: 1)
        let x = p.scope * p.d
        let atMiddle = abs(p.scope) < 0.0001
        let leftText = atMiddle ? String(format: "d = %.1f m", p.d) : String(format: "d + x = %.2f m", p.d + x)
        let rightText = atMiddle ? String(format: "d = %.1f m", p.d) : String(format: "d - x = %.2f m", p.d - x)
        label(ctx, leftText, (ledLx + pdX) / 2, dimY + 16, size: 13, color: .white, mono: true)
        label(ctx, rightText, (ledRx + pdX) / 2, dimY + 16, size: 13, color: .white, mono: true)
        // the true middle, and the place where te would read zero
        line(ctx, midX, baseY + 6, midX, dimY + 30, color: Self.colSeen.opacity(0.7), width: 1, dashed: true)
        label(ctx, "middle", midX, dimY + 40, size: 9, color: Self.colSeen)
        if let s0 = st.sZero, abs(s0) > 0.002 {
            let zx = midX + s0 * span
            line(ctx, zx, baseY + 6, zx, dimY + 30, color: Self.colHidden.opacity(0.8), width: 1, dashed: true)
            label(ctx, model.expert ? "te = 0 here" : "no gap here", zx, dimY + 52, size: 9, color: Self.colHidden)
        }

        drawScope(ctx, st, scX, scY, scW, scH)

        label(ctx, "after Kevin Stanton's diagram, 2026-12-04 KBS", 12, h - 12, size: 10,
              color: Self.colDim, anchor: .leading)
        label(ctx, String(format: "cycle %.0f of %.0f ns", t, st.cycle), w - 12, h - 12, size: 10,
              color: Self.colDim, mono: true, anchor: .trailing)
    }

    func drawMessages(_ ctx: GraphicsContext, _ ls: LinkState, _ pts: [CGPoint], _ t: Double) {
        if t >= ls.t1 && t <= ls.t2True && ls.out > 0 {
            let pt = pointAlong(pts, (t - ls.t1) / ls.out)
            dot(ctx, Double(pt.x), Double(pt.y), 7, Self.colSync)
            label(ctx, model.expert ? "Sync" : "the time", Double(pt.x) + 12, Double(pt.y) - 12, size: 10, color: Self.colSync, anchor: .leading)
        }
        if t >= ls.t3True && t <= ls.t4 && ls.back > 0 {
            let pt = pointAlong(pts, 1 - (t - ls.t3True) / ls.back)
            dot(ctx, Double(pt.x), Double(pt.y), 7, Self.colReq)
            label(ctx, model.expert ? "Delay_Req" : "the reply", Double(pt.x) + 12, Double(pt.y) - 12, size: 10, color: Self.colReq, anchor: .leading)
        }
    }

    /// The oscope: channel 1 is the left-facing photodiode, channel 2 the right-facing one.
    func drawScope(_ ctx: GraphicsContext, _ st: RigState, _ cx: Double, _ cy: Double, _ sw: Double, _ sh: Double) {
        let rect = CGRect(x: cx - sw / 2, y: cy - sh / 2, width: sw, height: sh)
        ctx.fill(Path(rect), with: .color(Color(red: 0.03, green: 0.09, blue: 0.05)))
        ctx.stroke(Path(rect), with: .color(.white), lineWidth: 2)
        label(ctx, model.expert ? "oscope" : "oscilloscope", cx, cy - sh / 2 - 12, size: 14, color: .white, bold: true)
        let half = max(10.0, abs(st.te))
        let usable = sw / 2 - 14
        let centre = (st.arrL + st.arrR) / 2
        let xL = cx + (st.arrL - centre) / half * usable
        let xR = cx + (st.arrR - centre) / half * usable
        let y1 = cy - sh * 0.12
        let y2 = cy + sh * 0.36
        let step = 24.0
        var tr1 = Path()
        tr1.move(to: CGPoint(x: cx - sw / 2 + 6, y: y1))
        tr1.addLine(to: CGPoint(x: xL, y: y1))
        tr1.addLine(to: CGPoint(x: xL, y: y1 - step))
        tr1.addLine(to: CGPoint(x: cx + sw / 2 - 6, y: y1 - step))
        ctx.stroke(tr1, with: .color(Self.colSync), lineWidth: 2)
        var tr2 = Path()
        tr2.move(to: CGPoint(x: cx - sw / 2 + 6, y: y2))
        tr2.addLine(to: CGPoint(x: xR, y: y2))
        tr2.addLine(to: CGPoint(x: xR, y: y2 - step))
        tr2.addLine(to: CGPoint(x: cx + sw / 2 - 6, y: y2 - step))
        ctx.stroke(tr2, with: .color(Self.colReq), lineWidth: 2)
        // t_e: the gap between the two rising edges
        let topY = cy - sh / 2 - 26
        line(ctx, xL, y1 - step, xL, topY - 16, color: Self.colSync, width: 1, dashed: true)
        line(ctx, xR, y2 - step, xR, topY - 16, color: Self.colReq, width: 1, dashed: true)
        let big = abs(st.te) < 0.005
        label(ctx, String(format: model.expert ? "t\u{2091} = %+.2f ns" : "gap between the flashes: %+.2f ns", st.te), cx, topY - 30, size: 20,
              color: big ? Self.colSeen : .white, bold: true, mono: true)
        label(ctx, String(format: "full width %.0f ns", 2 * half * (sw / 2) / usable), cx, cy + sh / 2 + 10,
              size: 9, color: Self.colDim, mono: true)
    }
}
