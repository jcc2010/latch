import AppKit

/// A blank window over every display. Built up front: building it on first use took 315 ms.
@MainActor
final class CoverWindow {
    private var windows: [NSWindow] = []
    private var isUp = false
    private var observer: NSObjectProtocol?

    init() {
        build()
        observer = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.build() }
        }
    }

    func show() {
        guard !isUp else { return }
        isUp = true
        windows.forEach { $0.orderFrontRegardless() }
        CATransaction.flush()
    }

    func hide() {
        guard isUp else { return }
        isUp = false
        windows.forEach { $0.orderOut(nil) }
    }

    private func build() {
        windows.forEach { $0.orderOut(nil) }
        windows = NSScreen.screens.map(Self.window)
        if isUp { windows.forEach { $0.orderFrontRegardless() } }
    }

    private static func window(on screen: NSScreen) -> NSWindow {
        let window = NSWindow(contentRect: screen.frame, styleMask: .borderless, backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.level = .screenSaver
        window.backgroundColor = .windowBackgroundColor
        window.isOpaque = true
        window.animationBehavior = .none
        window.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary]
        let config = NSImage.SymbolConfiguration(pointSize: 48, weight: .regular)
        let image = NSImage(systemSymbolName: "lock.fill", accessibilityDescription: "Locked")?.withSymbolConfiguration(config)
        let icon = NSImageView(image: image ?? NSImage())
        icon.contentTintColor = .secondaryLabelColor
        icon.frame = NSRect(origin: .zero, size: screen.frame.size)
        icon.autoresizingMask = [.width, .height]
        window.contentView = icon
        return window
    }
}
