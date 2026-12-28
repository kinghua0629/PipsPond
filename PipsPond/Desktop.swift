import AppKit
import SwiftUI

@main @MainActor
final class Desktop: NSObject, NSApplicationDelegate, NSWindowDelegate, NSPopoverDelegate {
    private let model = Companion()
    private let gait = DesktopGait()
    private var seat = CGPoint.zero
    private var walkTask: Task<Void, Never>?
    private var nextWalk: TimeInterval = 0
    private var manualMove = false
    private var returnToSeat = false
    private var focusing = false
    private var roaming = NSMenuItem()
    private var canRoam: Bool {
        roaming.state == .on && !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
    }
    private let status = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let panel = NSPanel(
        contentRect: NSRect(x: 0, y: 0, width: 126, height: 126),
        styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
    private let bubble = NSPanel(
        contentRect: NSRect(x: 0, y: 0, width: 284, height: 82),
        styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
    private let tools = NSPanel(
        contentRect: NSRect(x: 0, y: 0, width: 130, height: 46),
        styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
    private var hovering = false
    private var rub = Rub()
    private var hideTask: Task<Void, Never>?
    private let pond = NSPopover()
    private var pondClosing: UUID?
    private let pondAnchor = NSView(frame: NSRect(x: 0, y: 0, width: 1, height: 1))
    private var welcome: NSWindow?
    private var visibility = NSMenuItem()
    private var frameIndex = 0
    private var frames: [NSImage] = []
    private let defaults = UserDefaults.standard

    static func main() {
        let app = NSApplication.shared
        let delegate = Desktop()
        app.delegate = delegate
        withExtendedLifetime(delegate) { app.run() }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        setupMenu()
        for window in [panel, bubble, tools] {
            window.backgroundColor = .clear
            window.isOpaque = false
            window.hasShadow = false
            window.level = .floating
            window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
            window.hidesOnDeactivate = false
            window.isReleasedWhenClosed = false
        }
        bubble.ignoresMouseEvents = true
        let host = DragHost(rootView: PetView(model: model, gait: gait))
        host.sizingOptions = []
        host.hover = { [weak self] over in self?.hover(over) }
        tools.contentView = NSHostingView(
            rootView: QuickBar(
                model: model,
                open: { [weak self] in
                    self?.openPond()
                }, hover: { [weak self] over in self?.hover(over) }))
        host.pressed = { [weak self] down in
            self?.manualMove = down
            if down { self?.stopWalking() }
        }
        host.clicked = { [weak self] in self?.togglePond() }
        host.pointed = { [weak self] point in self?.feelRub(at: point) }
        host.moved = { [weak self] end in
            guard let self else { return }
            if end {
                self.clamp()
                self.seat = self.panel.frame.origin
                self.returnToSeat = false
                self.defaults.set(NSStringFromPoint(self.seat), forKey: "position")
            }
            self.updateBubble()
        }
        panel.contentView = host
        host.addSubview(pondAnchor)
        panel.setContentSize(NSSize(width: 126, height: 126))
        bubble.contentView = NSHostingView(rootView: Speech(model: model))
        if let position = defaults.string(forKey: "position") {
            panel.setFrameOrigin(NSPointFromString(position))
        } else if let frame = NSScreen.main?.visibleFrame {
            panel.setFrameOrigin(NSPoint(x: frame.maxX - 185, y: frame.minY + 46))
        }
        clamp()
        seat = panel.frame.origin
        pond.animates = false
        pond.behavior = .transient
        pond.delegate = self
        pond.contentViewController = NSHostingController(rootView: PondPanel(model: model, gait: gait))
        gait.pondVisible = false
        NotificationCenter.default.addObserver(
            self, selector: #selector(checkVisibility), name: NSWindow.didChangeOcclusionStateNotification,
            object: nil)
        model.didUpdate = { [weak self] in self?.refresh() }
        NSWorkspace.shared.notificationCenter.addObserver(
            self, selector: #selector(woke), name: NSWorkspace.didWakeNotification, object: nil)
        if defaults.bool(forKey: "welcomed") { showPet() } else { showWelcome() }
        model.tick()
        refresh()
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if welcome?.isVisible == true { showWelcome() } else { showPet() }
        return true
    }

    // Hidden, closed or fully covered windows stop redrawing Pip.
    @objc private func checkVisibility() {
        let pondWindow = pond.contentViewController?.view.window
        gait.petVisible = panel.occlusionState.contains(.visible)
        gait.pondVisible = pond.isShown && pondWindow?.occlusionState.contains(.visible) == true
    }

    @objc private func woke() {
        stopWalking()
        model.tick()
        clamp()
        refresh()
    }
    func applicationDidChangeScreenParameters(_ notification: Notification) {
        stopWalking()
        clamp()
        if !NSScreen.screens.contains(where: {
            $0.visibleFrame.contains(CGRect(origin: seat, size: panel.frame.size))
        }) {
            seat = panel.frame.origin
        }
        updateBubble()
    }

    private func setupMenu() {
        frames = (0...2).map { statusTurtle($0) }
        status.button?.imagePosition = .imageLeading
        status.button?.image = frames[0]
        status.button?.toolTip = "Pip’s Pond"
        let menu = NSMenu()
        func item(_ title: String, _ selector: Selector, _ key: String = "") -> NSMenuItem {
            let entry = menu.addItem(withTitle: title, action: selector, keyEquivalent: key)
            entry.target = self
            return entry
        }
        visibility = item("Show Pip", #selector(togglePet))
        _ = item("Open Pond", #selector(openPond))
        _ = item("Rub Pip’s Nose", #selector(rubNose))
        roaming = item("Desktop walks", #selector(toggleWalks))
        roaming.state = defaults.bool(forKey: "disableWalks") ? .off : .on
        _ = item("Welcome", #selector(showWelcome))
        menu.addItem(.separator())
        _ = item("Quit Pip’s Pond", #selector(quit), "q")
        status.menu = menu
        let timer = Timer(timeInterval: 0.65, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.startWalkIfReady()
                if !self.focusing && !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion {
                    self.frameIndex = 1 - self.frameIndex
                    self.updateIcon()
                }
            }
        }
        RunLoop.main.add(timer, forMode: .common)
    }

    private func updateIcon() {
        guard !frames.isEmpty else { return }
        let icon = frames[model.pond.sleeping ? 2 : frameIndex]
        if status.button?.image !== icon { status.button?.image = icon }
    }

    @objc private func toggleWalks() {
        roaming.state = roaming.state == .on ? .off : .on
        defaults.set(roaming.state == .off, forKey: "disableWalks")
        stopWalking()
    }

    private var readyToWalk: Bool {
        panel.isVisible && !pond.isShown && !hovering && !manualMove && !focusing && !model.pond.sleeping
            && model.trick == nil && model.message == nil && canRoam
    }

    private func stopWalking(delay: Double = 2) {
        walkTask?.cancel()
        walkTask = nil
        gait.phase = nil
        nextWalk = ProcessInfo.processInfo.systemUptime + delay
    }

    private func startWalkIfReady() {
        guard walkTask == nil, readyToWalk, ProcessInfo.processInfo.systemUptime >= nextWalk,
            let screen = panel.screen, !panel.frame.insetBy(dx: -12, dy: -12).contains(NSEvent.mouseLocation)
        else { return }
        let distance = CGFloat.random(in: 105...235) * (Bool.random() ? 1 : -1)
        guard
            let path = Stroll(
                frame: panel.frame, visible: screen.visibleFrame, seat: seat,
                horizontal: distance, vertical: .random(in: -34...34))
        else { return }
        gait.facesLeft = path.facesLeft
        let start = ProcessInfo.processInfo.systemUptime
        walkTask = Task { @MainActor [weak self] in
            guard let self else { return }
            while !Task.isCancelled && readyToWalk {
                let elapsed = ProcessInfo.processInfo.systemUptime - start
                let position = path.sample(after: elapsed)
                let nearPet = CGRect(origin: position.origin, size: panel.frame.size).insetBy(dx: -12, dy: -12)
                if nearPet.contains(NSEvent.mouseLocation) { break }
                panel.setFrameOrigin(position.origin)
                gait.phase = position.phase
                if elapsed >= path.duration { break }
                try? await Task.sleep(for: .milliseconds(40))
            }
            if !Task.isCancelled { stopWalking(delay: Double.random(in: 3...7)) }
        }
    }

    private func settleForFocus() {
        guard returnToSeat, !manualMove, !pond.isShown, panel.isVisible else { return }
        returnToSeat = false
        if canRoam {
            panel.setFrameOrigin(seat)
            clamp()
        }
        gait.facesLeft = panel.frame.midX > (panel.screen?.visibleFrame.midX ?? 0)
    }

    private func refresh() {
        if focusing != (model.pond.focusEnd != nil) {
            focusing = model.pond.focusEnd != nil
            stopWalking()
            returnToSeat = focusing
        }
        settleForFocus()
        updateIcon()
        status.button?.title = model.remaining.map { (model.onBreak ? " Rest " : " ") + $0 } ?? ""
        status.button?.font = .monospacedDigitSystemFont(ofSize: 12, weight: .medium)
        visibility.title = panel.isVisible ? "Hide Pip" : "Show Pip"
        updateBubble()
    }

    @objc private func showWelcome() {
        stopWalking()
        pond.close()
        hover(false, immediate: true)
        panel.orderOut(nil)
        bubble.orderOut(nil)
        if welcome == nil {
            let content = Welcome { [weak self] demo in
                guard let self else { return }
                self.model.setDemo(demo)
                self.welcome?.close()
                if demo { self.openPond() }
            }
            let window = NSWindow(contentViewController: NSHostingController(rootView: content))
            window.styleMask = [.titled, .closable, .fullSizeContentView]
            window.titlebarAppearsTransparent = true
            window.titleVisibility = .hidden
            window.isMovableByWindowBackground = true
            window.setContentSize(window.contentView?.fittingSize ?? NSSize(width: 420, height: 610))
            window.isReleasedWhenClosed = false
            window.delegate = self
            window.title = "Pip’s Pond"
            window.center()
            welcome = window
        }
        NSApp.activate()
        welcome?.makeKeyAndOrderFront(nil)
    }

    func windowWillClose(_ notification: Notification) {
        if notification.object as? NSWindow === welcome {
            welcome?.orderOut(nil)
            welcome = nil
            defaults.set(true, forKey: "welcomed")
            showPet()
        }
    }

    @objc private func quit() { NSApp.terminate(nil) }

    @objc private func togglePet() {
        if panel.isVisible {
            stopWalking()
            pond.close()
            hover(false, immediate: true)
            panel.orderOut(nil)
            bubble.orderOut(nil)
        } else {
            showPet()
        }
        refresh()
    }

    private func showPet() {
        if let welcome {
            welcome.close()
            return
        }
        stopWalking()
        clamp()
        panel.orderFrontRegardless()
        refresh()
    }

    private func clamp() {
        let screen =
            NSScreen.screens.first { $0.frame.contains(NSPoint(x: panel.frame.midX, y: panel.frame.midY)) }
            ?? NSScreen.main
        guard let area = screen?.visibleFrame else { return }
        panel.setFrameOrigin(
            NSPoint(
                x: min(max(panel.frame.minX, area.minX), area.maxX - panel.frame.width),
                y: min(max(panel.frame.minY, area.minY), area.maxY - panel.frame.height)))
    }

    private func feelRub(at point: CGPoint) {
        guard !model.pond.sleeping, !manualMove else { return }
        let nose = Pip.nose(in: panel.frame.size, facesLeft: gait.facesLeft, seated: focusing)
        if rub.move(to: point, spot: nose, radius: 18, at: ProcessInfo.processInfo.systemUptime) {
            model.rubNose()
        }
    }

    // For anyone who can't, or would rather not, rub with the pointer.
    @objc private func rubNose() {
        if !panel.isVisible { showPet() }
        stopWalking()
        model.rubNose()
    }

    private func togglePond() {
        if pond.isShown { pond.performClose(nil) } else { openPond() }
    }

    @objc private func openPond() {
        showPet()
        guard let view = panel.contentView else { return }
        if pondClosing != nil { pond.close() }
        let opening = !pond.isShown
        gait.pondVisible = true
        model.tick()
        bubble.orderOut(nil)
        hover(false, immediate: true)
        NSApp.activate()
        let left = panel.frame.midX > (panel.screen?.visibleFrame.midX ?? 0)
        // Keep the desktop pet visible next to the popover and still while it is open.
        gait.facesLeft = left
        let x = left ? view.bounds.minX : view.bounds.maxX - 1
        pondAnchor.setFrameOrigin(NSPoint(x: x, y: view.bounds.midY))
        pond.show(relativeTo: pondAnchor.bounds, of: pondAnchor, preferredEdge: left ? .minX : .maxX)
        if opening { animatePond(opening: true) }
    }

    /// Slides the whole popover window out from Pip, or back again. Moving the window
    /// keeps its rounded corners, arrow and shadow together.
    private func animatePond(opening: Bool, completion: @escaping @MainActor () -> Void = {}) {
        guard !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion,
            let window = pond.contentViewController?.view.window
        else {
            pond.contentViewController?.view.window?.alphaValue = 1
            return completion()
        }
        let open = window.frame.origin
        let nearPip = NSPoint(x: open.x + (panel.frame.midX > window.frame.midX ? 36 : -36), y: open.y)
        if opening {
            window.alphaValue = 0
            window.setFrameOrigin(nearPip)
        }
        NSAnimationContext.runAnimationGroup { context in
            context.duration = opening ? 0.28 : 0.2
            context.timingFunction =
                opening
                ? CAMediaTimingFunction(controlPoints: 0.2, 0.9, 0.3, 1) : CAMediaTimingFunction(name: .easeIn)
            window.animator().alphaValue = opening ? 1 : 0
            window.animator().setFrame(
                NSRect(origin: opening ? open : nearPip, size: window.frame.size), display: false)
        } completionHandler: {
            MainActor.assumeIsolated { completion() }
        }
    }

    // Outside clicks and performClose ask first, so the pond can slide back before it closes.
    func popoverShouldClose(_ popover: NSPopover) -> Bool {
        guard pondClosing == nil else { return false }
        let id = UUID()
        pondClosing = id
        animatePond(opening: false) { [weak self] in
            guard let self, self.pondClosing == id else { return }
            self.pond.close()
        }
        return false
    }

    func popoverDidShow(_ notification: Notification) {
        // Some macOS versions center the arrow on the containing window instead.
        guard let pop = pond.contentViewController?.view.window,
              let area = panel.screen?.visibleFrame else { return }
        let left = panel.frame.midX > area.midX
        let edge = left ? panel.frame.minX - pop.frame.width - 4 : panel.frame.maxX + 4
        let target = max(area.minX, min(area.maxX - pop.frame.width, edge))
        if pop.frame.intersects(panel.frame) {
            pop.setFrameOrigin(NSPoint(x:target,y:pop.frame.minY))
        }
    }

    func popoverDidClose(_ notification: Notification) {
        pondClosing = nil
        gait.pondVisible = false
        settleForFocus()
        stopWalking()
        updateBubble()
    }

    private func hover(_ over: Bool, immediate: Bool = false) {
        hideTask?.cancel()
        if over {
            stopWalking()
            hovering = true
            updateBubble()
        } else if immediate {
            hovering = false
            tools.orderOut(nil)
        } else {
            hideTask = Task {
                try? await Task.sleep(for: .milliseconds(400))
                guard !Task.isCancelled else { return }
                if tools.isVisible && tools.frame.contains(NSEvent.mouseLocation) {
                    hover(false)
                    return
                }
                hovering = false
                tools.orderOut(nil)
                updateBubble()
            }
        }
    }

    private func updateBubble() {
        if hovering, panel.isVisible, !pond.isShown, let frame = panel.screen?.visibleFrame {
            let y = panel.frame.minY - tools.frame.height + 4
            let toolY = y < frame.minY ? panel.frame.maxY - 4 : y
            let x = min(
                max(panel.frame.midX - tools.frame.width / 2, frame.minX), frame.maxX - tools.frame.width)
            tools.setFrameOrigin(NSPoint(x: x, y: toolY))
            tools.orderFrontRegardless()
        }
        guard panel.isVisible, !pond.isShown, model.message != nil || hovering, let screen = panel.screen else {
            bubble.orderOut(nil)
            return
        }
        let area = screen.visibleFrame
        let x = min(max(panel.frame.midX - bubble.frame.width / 2, area.minX), area.maxX - bubble.frame.width)
        let y =
            panel.frame.maxY + bubble.frame.height > area.maxY
            ? panel.frame.minY - bubble.frame.height : panel.frame.maxY - 5
        let offset: CGFloat =
            tools.isVisible
                && tools.frame.intersects(
                    NSRect(x: x, y: y, width: bubble.frame.width, height: bubble.frame.height))
            ? (y < panel.frame.midY ? -42 : 42) : 0
        bubble.setFrameOrigin(NSPoint(x: x, y: y + offset))
        bubble.orderFrontRegardless()
    }
}

final class DragHost: NSHostingView<PetView> {
    var hover: ((Bool) -> Void)?
    private var tracker: NSTrackingArea?
    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let tracker { removeTrackingArea(tracker) }
        let area = NSTrackingArea(
            rect: bounds, options: [.activeAlways, .mouseEnteredAndExited, .mouseMoved, .inVisibleRect], owner: self)
        addTrackingArea(area)
        tracker = area
    }
    override func mouseEntered(with event: NSEvent) { hover?(true) }
    override func mouseExited(with event: NSEvent) { hover?(false) }
    override func mouseMoved(with event: NSEvent) {
        super.mouseMoved(with: event)
        let p = convert(event.locationInWindow, from: nil)
        pointed?(isFlipped ? p : CGPoint(x: p.x, y: bounds.height - p.y))
    }
    var pointed: ((CGPoint) -> Void)?
    var pressed: ((Bool) -> Void)?
    var clicked: (() -> Void)?
    var moved: ((Bool) -> Void)?
    private var origin = NSPoint.zero
    private var start = NSPoint.zero
    private var dragged = false
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override var mouseDownCanMoveWindow: Bool { false }
    override func mouseDown(with event: NSEvent) {
        pressed?(true)
        start = event.window?.convertPoint(toScreen: event.locationInWindow) ?? NSEvent.mouseLocation
        origin = window?.frame.origin ?? .zero
        dragged = false
    }
    override func mouseDragged(with event: NSEvent) {
        let p = event.window?.convertPoint(toScreen: event.locationInWindow) ?? NSEvent.mouseLocation
        let dx = p.x - start.x
        let dy = p.y - start.y
        guard dragged || hypot(dx, dy) > 3 else { return }
        dragged = true
        window?.setFrameOrigin(NSPoint(x: origin.x + dx, y: origin.y + dy))
        moved?(false)
    }
    override func mouseUp(with event: NSEvent) {
        if !dragged { mouseDragged(with: event) }
        pressed?(false)
        if dragged { moved?(true) } else { clicked?() }
    }
}

private func statusTurtle(_ frame: Int) -> NSImage {
    let image = NSImage(size: NSSize(width: 26, height: 18), flipped: false) { _ in
        NSColor.black.setFill()
        func oval(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) {
            NSBezierPath(ovalIn: NSRect(x: x, y: y, width: w, height: h)).fill()
        }
        oval(1, 4, 18, 12)
        if frame != 2 {
            oval(16, 5, 9, 8)
            oval(frame == 0 ? 2 : 5, 1, 5, 6)
            oval(frame == 0 ? 14 : 11, 1, 5, 6)
        }
        NSGraphicsContext.current?.cgContext.setBlendMode(.clear)
        if frame != 2 { oval(21, 9, 1.8, 1.8) }
        NSBezierPath(roundedRect: .init(x: 1, y: 6, width: 18, height: 1.3), xRadius: 0.6, yRadius: 0.6).fill()
        oval(6, 10, 3, 3)
        oval(11, 9, 2.5, 2.5)
        return true
    }
    image.isTemplate = true
    return image
}
