import AppKit

/// Manages borderless black windows that cover selected monitors.
/// The active target (main / other displays / all) is read from UserDefaults
/// each time `toggle()` is called so changes in Settings take effect immediately.
final class BlackScreenManager: NSObject {
    private var blackWindows: [NSWindow] = []
    private var screenChangeObserver: Any?

    override init() {
        super.init()
        screenChangeObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.handleScreenChange()
        }
    }

    deinit {
        if let obs = screenChangeObserver {
            NotificationCenter.default.removeObserver(obs)
        }
    }

    var isActive: Bool { !blackWindows.isEmpty }

    func toggle() {
        if isActive {
            hide()
        } else {
            show()
        }
    }

    func hide() {
        blackWindows.forEach { $0.orderOut(nil) }
        blackWindows.removeAll()
    }

    // MARK: - Private

    private func screensToBlank() -> [NSScreen] {
        let target = UserDefaults.standard.string(forKey: "blackScreenTarget") ?? "external"
        switch target {
        case "main":
            return NSScreen.screens.filter { $0 == NSScreen.main }
        case "all":
            return NSScreen.screens
        default: // "external"
            return NSScreen.screens.filter { $0 != NSScreen.main }
        }
    }

    private func show() {
        let screens = screensToBlank()
        guard !screens.isEmpty else { return }
        for screen in screens {
            let window = makeBlackWindow(for: screen)
            window.orderFrontRegardless()
            blackWindows.append(window)
        }
    }

    private func makeBlackWindow(for screen: NSScreen) -> NSWindow {
        let window = NSWindow(
            contentRect: .zero,
            styleMask: .borderless,
            backing: .buffered,
            defer: false
        )
        // Set frame explicitly after init so it lands on the correct screen.
        window.setFrame(screen.frame, display: false)
        window.backgroundColor = .black
        window.level = .screenSaver
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        window.isOpaque = true
        window.hasShadow = false
        window.ignoresMouseEvents = false
        window.acceptsMouseMovedEvents = false

        // Explicit black fill view ensures backgroundColor renders.
        let fill = NSView(frame: NSRect(origin: .zero, size: screen.frame.size))
        fill.wantsLayer = true
        fill.layer?.backgroundColor = NSColor.black.cgColor
        window.contentView = fill

        return window
    }

    private func handleScreenChange() {
        guard isActive else { return }
        hide()
        show()
    }
}
