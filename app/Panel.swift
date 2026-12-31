// 메뉴 막대 아이콘을 누르면 뜨는 패널. 앱이 켜질 때 한 번 만들어 두고 다시 쓴다.
import AppKit
import SwiftUI

final class Panel: NSPanel {
    var onClose: () -> Void = {}
    private var outsideClicks: Any?
    private var otherApps: NSObjectProtocol?
    private var anchor: NSStatusBarButton?
    private var closedAt = Date.distantPast

    init(_ view: some View) {
        super.init(contentRect: NSRect(x: 0, y: 0, width: 320, height: 480), styleMask: [.borderless, .nonactivatingPanel],
                   backing: .buffered, defer: false)
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        level = .popUpMenu
        animationBehavior = .none
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        let host = NSHostingView(rootView: view.onGeometryChange(for: CGSize.self, of: \.size) { [weak self] in self?.fit($0) })
        host.sizingOptions = []
        contentView = host
        fit(host.fittingSize)
    }

    override var canBecomeKey: Bool { true }

    func open(under button: NSStatusBarButton) {
        // 아이콘을 눌러 닫을 때 그 클릭을 바깥 클릭으로도 받을 수 있다. 같은 클릭으로 다시 열지 않는다.
        guard Date().timeIntervalSince(closedAt) > 0.2 else { return }
        anchor = button
        place()
        makeKeyAndOrderFront(nil)
        outsideClicks = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            MainActor.assumeIsolated { self?.close() }
        }
        otherApps = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.close() }
        }
    }

    override func close() {
        guard isVisible else { return }
        if let outsideClicks { NSEvent.removeMonitor(outsideClicks) }
        outsideClicks = nil
        if let otherApps { NSWorkspace.shared.notificationCenter.removeObserver(otherApps) }
        otherApps = nil
        closedAt = Date()
        orderOut(nil)
        onClose()
    }

    override func cancelOperation(_ sender: Any?) { close() }

    /// 화면이 바뀌어 높이가 달라져도 위쪽은 그대로 둔다.
    private func fit(_ size: CGSize) {
        guard size.height > 0, size != frame.size else { return }
        setFrame(NSRect(x: frame.minX, y: frame.maxY - size.height, width: size.width, height: size.height), display: true)
        invalidateShadow()
    }

    private func place() {
        guard let anchor, let window = anchor.window else { return }
        let icon = window.convertToScreen(anchor.convert(anchor.bounds, to: nil))
        var x = icon.midX - frame.width / 2
        if let screen = window.screen?.visibleFrame { x = max(screen.minX + 8, min(x, screen.maxX - frame.width - 8)) }
        setFrameTopLeftPoint(NSPoint(x: x, y: icon.minY - 6))
    }
}
