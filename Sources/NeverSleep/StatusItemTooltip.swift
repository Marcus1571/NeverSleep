// Adapted from syrtis `StatusItemTooltip.swift` (github.com/Nanako0129/syrtis, PR #641),
// MIT License, Copyright (c) 2024 handlecusion (original tokcat project).
import AppKit

/// A status item's tooltip that cannot outlive the hover.
///
/// `NSView.toolTip` can leave a tooltip stranded on macOS 27 (an AppKit regression seen
/// across many apps, Apple Developer Forums threads 856187 / 836113): AppKit starts a
/// 1.5 s timer when the pointer enters and, when it fires, shows the tooltip wherever the
/// pointer is without checking it is still over the view. If the exit event never
/// arrives, nothing removes it.
///
/// A tooltip owner is asked for the text at the moment of display, so this answers ""
/// (AppKit then shows nothing) once the pointer has left. While the tooltip is up it
/// watches the pointer itself instead of trusting the exit event. New text only takes
/// effect on the next display: handing AppKit new text redraws a visible tooltip at the
/// pointer. syrtis measured 10/10 stranded with plain `toolTip`, 0/10 with this.
final class StatusItemTooltip: NSObject, NSViewToolTipOwner {
    private weak var view: NSView?
    private let isPointerOver: (NSView) -> Bool
    private var tag: NSView.ToolTipTag?
    private var installedRect: NSRect = .zero
    private var frameObserver: NSObjectProtocol?
    private var pointerWatch: Timer?

    /// nil removes the tooltip.
    var text: String? {
        didSet { if (text == nil) != (oldValue == nil) { reinstall() } }
    }

    var isInstalled: Bool { tag != nil }
    var isWatchingPointer: Bool { pointerWatch != nil }

    init(view: NSView, isPointerOver: @escaping (NSView) -> Bool = StatusItemTooltip.isPointerOver) {
        self.view = view
        self.isPointerOver = isPointerOver
        super.init()
        // A tooltip rect is fixed, unlike `toolTip`, and the item's width can change. Only a real
        // size change re-installs: an icon swapped at 33 Hz (DiskLED-plus) posts frame notifications
        // with unchanged bounds, and re-installing would take a hovered tooltip down.
        view.postsFrameChangedNotifications = true
        frameObserver = NotificationCenter.default.addObserver(
            forName: NSView.frameDidChangeNotification, object: view, queue: .main
        ) { [weak self] _ in
            guard let self, let view = self.view, view.bounds != self.installedRect else { return }
            self.reinstall()
        }
    }

    /// AppKit does not retain a tooltip owner: call before dropping this.
    func tearDown() {
        if let frameObserver { NotificationCenter.default.removeObserver(frameObserver) }
        frameObserver = nil
        text = nil
    }

    func view(_ view: NSView, stringForToolTip tag: NSView.ToolTipTag, point: NSPoint,
              userData data: UnsafeMutableRawPointer?) -> String {
        guard let text, isPointerOver(view) else { return "" }
        watchPointer()
        return text
    }

    /// Takes the tooltip down once the pointer has left.
    func dismissIfPointerLeft() {
        if let view, isPointerOver(view) { return }
        reinstall()
    }

    private func watchPointer() {
        pointerWatch?.invalidate()
        let timer = Timer(timeInterval: 0.25, repeats: true) { [weak self] _ in self?.dismissIfPointerLeft() }
        RunLoop.main.add(timer, forMode: .common)
        pointerWatch = timer
    }

    /// Removing the rect also hides its tooltip and cancels a pending one.
    private func reinstall() {
        pointerWatch?.invalidate()
        pointerWatch = nil
        if let tag { view?.removeToolTip(tag) }
        tag = nil
        guard text != nil, let view else { return }
        installedRect = view.bounds
        tag = view.addToolTip(view.bounds, owner: self, userData: nil)
    }

    /// Tests the window, not the button: a status item has a window of its own, and the
    /// button does not reach its top edge.
    static func isPointerOver(_ view: NSView) -> Bool {
        guard let window = view.window else { return false }
        return isPointer(NSEvent.mouseLocation, inside: window.frame)
    }

    /// `NSMouseInRect`, not `contains`: a pointer pushed against the top of the screen
    /// reads exactly `maxY`, which `contains` excludes.
    static func isPointer(_ location: NSPoint, inside frame: NSRect) -> Bool {
        NSMouseInRect(location, frame, false)
    }
}
