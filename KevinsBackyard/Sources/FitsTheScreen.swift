// FitsTheScreen.swift -- DAEDAELUS shared layout helper (02026-DEC-08)
// Why: on the MacBook Pro the windows were shorter than the content's minimum size, and
// SwiftUI then clipped BOTH edges, so the top bar (the screen menu) disappeared.
// This lays the content out at its minimum size and shrinks the whole picture to fit the
// window; only on a very small window does it scroll. On a big screen nothing changes. The same file is copied into
// every DAE app; keep the copies identical.

import SwiftUI
import AppKit

struct FitsTheScreen<Content: View>: View {
    let minWidth: CGFloat
    let minHeight: CGFloat
    /// Below this the content stops shrinking and scrolls instead, so text stays readable.
    var minScale: CGFloat = 0.72
    @ViewBuilder var content: () -> Content

    var body: some View {
        GeometryReader { g in
            // Lay the content out at no less than its minimum size, then shrink the whole
            // picture uniformly so it fits the window. Everything stays on screen, top bar included.
            let s = max(minScale, min(1, g.size.width / minWidth, g.size.height / minHeight))
            let w = max(g.size.width / s, minWidth)
            let h = max(g.size.height / s, minHeight)
            let fits = w * s <= g.size.width + 0.5 && h * s <= g.size.height + 0.5
            ScrollView([.horizontal, .vertical]) {
                content()
                    .frame(width: w, height: h)
                    .scaleEffect(s, anchor: .topLeading)
                    .frame(width: w * s, height: h * s, alignment: .topLeading)
            }
            .scrollDisabled(fits)
            .scrollIndicators(fits ? .hidden : .automatic)
        }
    }
}

/// A box at the bottom of a window that can be closed with an X and reopened from a small tab.
struct ClosableDrawer<Content: View>: View {
    let title: String
    @Binding var isOpen: Bool
    @ViewBuilder var content: () -> Content

    var body: some View {
        if isOpen {
            VStack(spacing: 0) {
                HStack {
                    Text(title).font(.system(size: 10, weight: .bold)).foregroundColor(.secondary)
                    Spacer()
                    Button { isOpen = false } label: {
                        Image(systemName: "xmark").font(.system(size: 10, weight: .bold))
                            .frame(width: 20, height: 20).background(Color(white: 0.3)).clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .help("Close this box. Reopen it from the button at the bottom, or the View menu.")
                }
                .padding(.horizontal, 12).padding(.top, 4)
                content()
            }
            .background(Color(white: 0.07))
            .overlay(Rectangle().frame(height: 1).foregroundColor(Color(white: 0.25)), alignment: .top)
        }
    }
}

/// 02026-DEC-08: open every window filling the screen the mouse pointer is on (menu bar and Dock excluded).
/// macOS otherwise reopens a window at the size it had last time, so a window last used on the
/// Studio Display came up too tall on the MacBook Pro and lost its top bar.
/// 02026-DEC-10: the screen is read ONCE, at launch (the one you clicked the menu bar on), and the window is placed
/// again after SwiftUI and macOS window restoration have run: placed only once, it was put back on the screen it was
/// last used on, so a launch from the DAE Launcher could open on a display nobody was looking at. Restoration is
/// turned off for the window, and the app is brought to the front.
private struct FillScreenOnLaunch: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView {
        let v = NSView()
        let mouse = NSEvent.mouseLocation
        let target = NSScreen.screens.first(where: { NSMouseInRect(mouse, $0.frame, false) })
        func place(front: Bool) {
            guard let w = v.window else { return }
            w.isRestorable = false
            guard let screen = target ?? w.screen ?? NSScreen.main else { return }
            if w.frame != screen.visibleFrame { w.setFrame(screen.visibleFrame, display: true, animate: false) }
            if front {
                w.makeKeyAndOrderFront(nil)
                if #available(macOS 14.0, *) { NSApp.activate() } else { NSApp.activate(ignoringOtherApps: true) }
            }
        }
        DispatchQueue.main.async { place(front: true) }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { place(front: false) }    // after restoration
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { place(front: false) }
        return v
    }
    func updateNSView(_ nsView: NSView, context: Context) {}
}

extension View {
    func fillsScreenOnLaunch() -> some View { background(FillScreenOnLaunch().frame(width: 0, height: 0)) }
}

/// 02026-DEC-08: a side panel that can be dragged wider or narrower, right down to the window edge.
/// The handle is the thin bar on the panel's inner edge. Drag it to the edge to hide the panel;
/// drag it back out to show it again; double-click it for the original width. Widths are remembered.
struct ResizableSide<Content: View>: View {
    let key: String              // where the width is remembered, e.g. "kevins.backyard.left"
    let defaultWidth: CGFloat
    let isLeft: Bool             // true: panel on the left, handle on its right edge
    var maxWidth: CGFloat = 700
    @ViewBuilder var content: () -> Content

    @AppStorage private var stored: Double
    @State private var dragStart: CGFloat? = nil

    init(key: String, defaultWidth: CGFloat, isLeft: Bool, maxWidth: CGFloat = 700, @ViewBuilder content: @escaping () -> Content) {
        self.key = key; self.defaultWidth = defaultWidth; self.isLeft = isLeft; self.maxWidth = maxWidth; self.content = content
        _stored = AppStorage(wrappedValue: Double(defaultWidth), "panelWidth." + key)
    }

    var body: some View {
        let w = CGFloat(stored)
        let handle = Rectangle()
            .fill(Color(white: 0.20))
            .frame(width: 7)
            .overlay(Capsule().fill(Color(white: 0.55)).frame(width: 2, height: 44))
            .contentShape(Rectangle())
            .onHover { inside in if inside { NSCursor.resizeLeftRight.push() } else { NSCursor.pop() } }
            .gesture(DragGesture(minimumDistance: 1, coordinateSpace: .global)
                .onChanged { v in
                    let start = dragStart ?? w
                    if dragStart == nil { dragStart = w }
                    var nw = start + (isLeft ? v.translation.width : -v.translation.width)
                    nw = min(max(nw, 0), maxWidth)
                    stored = Double(nw < 60 ? 0 : nw)          // near the edge it snaps shut
                }
                .onEnded { _ in dragStart = nil })
            .onTapGesture(count: 2) { stored = Double(defaultWidth) }
            .help("Drag to resize this panel, or drag to the edge to hide it. Double-click for the original width.")
        HStack(spacing: 0) {
            if !isLeft { handle }
            if w > 0 { content().frame(width: w).clipped() }
            if isLeft { handle }
        }
    }
}
