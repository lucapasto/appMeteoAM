import AppKit
import SwiftUI

private final class WidgetPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

private final class DraggableHostingView<Content: View>: NSHostingView<Content> {
    override var mouseDownCanMoveWindow: Bool { true }
}

@MainActor
public final class WidgetWindowController: NSObject, NSWindowDelegate {
    private let store: WeatherStore
    private var panel: WidgetPanel?
    private var pickerWindow: NSWindow?
    nonisolated(unsafe) private var dragEventMonitor: Any?
    private var isDraggingPanel = false
    private var isMouseDownInPanel = false
    private var dragStartMouseLocation: CGPoint = .zero
    private var dragStartWindowOrigin: CGPoint = .zero
    private let shadowPadding: CGFloat = 28 // 14pt on each side

    public init(store: WeatherStore) {
        self.store = store
        super.init()

        store.onWindowPreferenceChanged = { [weak self] in
            self?.applyWindowPreferences()
        }
        store.onLayoutPreferenceChanged = { [weak self] in
            self?.resizePanelForCurrentWidgetSize()
        }

        setupPanel()
        setupDragMonitor()
        applyWindowPreferences()
    }

    deinit {
        if let dragEventMonitor {
            NSEvent.removeMonitor(dragEventMonitor)
        }
    }

    private func setupPanel() {
        let contentSize = currentPanelSize()
        let initialOrigin = defaultOrSavedOrigin(for: contentSize)
        let panel = WidgetPanel(
            contentRect: NSRect(origin: initialOrigin, size: contentSize),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )

        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = false
        panel.titleVisibility = .hidden
        panel.titlebarAppearsTransparent = true
        panel.isReleasedWhenClosed = false
        panel.hidesOnDeactivate = false
        panel.acceptsMouseMovedEvents = true
        panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
        panel.delegate = self

        let rootView = WidgetRootView(store: store) { [weak self] in
            self?.openLocationPicker()
        }
        let hostingView = DraggableHostingView(rootView: rootView)
        hostingView.frame = NSRect(origin: .zero, size: contentSize)
        hostingView.autoresizingMask = [.width, .height]
        panel.contentView = hostingView

        self.panel = panel
    }

    private func setupDragMonitor() {
        dragEventMonitor = NSEvent.addLocalMonitorForEvents(
            matching: [.leftMouseDown, .leftMouseDragged, .leftMouseUp]
        ) { [weak self] event in
            let type = event.type
            let pointInWindow = event.locationInWindow
            let eventWindowNumber = event.windowNumber
            let screenMouse = NSEvent.mouseLocation

            let shouldConsume = self?.handleDragEvent(
                type: type,
                windowNumber: eventWindowNumber,
                pointInWindow: pointInWindow,
                screenMouse: screenMouse
            ) ?? false

            return shouldConsume ? nil : event
        }
    }

    private func handleDragEvent(
        type: NSEvent.EventType,
        windowNumber: Int,
        pointInWindow: CGPoint,
        screenMouse: CGPoint
    ) -> Bool {
        guard let panel, panel.windowNumber == windowNumber, !store.isLocked else {
            return false
        }

        switch type {
        case .leftMouseDown:
            // Ignore clicks on the top-right hover controls capsule
            let topRightControlsZone = NSRect(
                x: panel.frame.width - 135,
                y: panel.frame.height - 56,
                width: 135,
                height: 56
            )
            if store.isHoveringWidget && topRightControlsZone.contains(pointInWindow) {
                return false
            }
            isMouseDownInPanel = true
            isDraggingPanel = false
            dragStartMouseLocation = screenMouse
            dragStartWindowOrigin = panel.frame.origin
            return false

        case .leftMouseDragged:
            guard isMouseDownInPanel else { return false }
            let dx = screenMouse.x - dragStartMouseLocation.x
            let dy = screenMouse.y - dragStartMouseLocation.y
            if !isDraggingPanel {
                if hypot(dx, dy) < 3 {
                    return false
                }
                isDraggingPanel = true
            }
            let newOrigin = CGPoint(
                x: dragStartWindowOrigin.x + dx,
                y: dragStartWindowOrigin.y + dy
            )
            panel.setFrameOrigin(newOrigin)
            NSCursor.closedHand.set()
            return true

        case .leftMouseUp:
            if isDraggingPanel {
                store.saveWindowOrigin(panel.frame.origin)
                NSCursor.arrow.set()
            }
            isMouseDownInPanel = false
            isDraggingPanel = false
            return false

        default:
            return false
        }
    }

    private func currentPanelSize() -> CGSize {
        let base = store.widgetSize.dimensions
        return CGSize(width: base.width + shadowPadding, height: base.height + shadowPadding)
    }

    private func defaultOrSavedOrigin(for size: CGSize) -> CGPoint {
        if let saved = store.savedWindowOrigin(), isOriginVisibleOnAnyScreen(saved, size: size) {
            return saved
        }
        if let screen = NSScreen.main ?? NSScreen.screens.first {
            let visible = screen.visibleFrame
            return CGPoint(
                x: visible.maxX - size.width - 20,
                y: visible.maxY - size.height - 20
            )
        }
        return CGPoint(x: 100, y: 100)
    }

    private func isOriginVisibleOnAnyScreen(_ origin: CGPoint, size: CGSize) -> Bool {
        let rect = NSRect(origin: origin, size: size)
        return NSScreen.screens.contains { $0.visibleFrame.intersects(rect) }
    }

    public func applyWindowPreferences() {
        guard let panel else { return }

        // Handled explicitly by setupDragMonitor() so SwiftUI/NSHostingView never blocks dragging.
        panel.isMovableByWindowBackground = false
        panel.isMovable = !store.isLocked

        switch store.pinMode {
        case .desktop:
            let desktopIconLevel = Int(CGWindowLevelForKey(.desktopIconWindow))
            panel.level = NSWindow.Level(rawValue: desktopIconLevel + 1)
        case .floating:
            panel.level = .floating
        case .normal:
            panel.level = .normal
        }

        if store.isWidgetVisible {
            panel.orderFront(nil)
        } else {
            panel.orderOut(nil)
        }
    }

    private func resizePanelForCurrentWidgetSize() {
        guard let panel else { return }
        let newSize = currentPanelSize()
        let oldFrame = panel.frame
        // Anchor top-right corner so widget grows/shrinks neatly away from screen edge
        let newOrigin = CGPoint(
            x: oldFrame.maxX - newSize.width,
            y: oldFrame.maxY - newSize.height
        )
        let newFrame = NSRect(origin: newOrigin, size: newSize)
        panel.setFrame(newFrame, display: true, animate: true)
        store.saveWindowOrigin(newOrigin)
    }

    public func resetPosition() {
        guard let panel else { return }
        let size = currentPanelSize()
        if let screen = NSScreen.main ?? NSScreen.screens.first {
            let visible = screen.visibleFrame
            let origin = CGPoint(
                x: visible.maxX - size.width - 20,
                y: visible.maxY - size.height - 20
            )
            panel.setFrameOrigin(origin)
            store.saveWindowOrigin(origin)
            store.isWidgetVisible = true
            panel.orderFront(nil)
        }
    }

    public func openLocationPicker() {
        if let existing = pickerWindow, existing.isVisible {
            NSApp.activate(ignoringOtherApps: true)
            existing.makeKeyAndOrderFront(nil)
            return
        }

        let pickerModel = LocationPickerModel()
        let pickerView = LocationPickerView(store: store, model: pickerModel) { [weak self] in
            self?.pickerWindow?.close()
        }
        let hosting = NSHostingController(rootView: pickerView)
        let window = NSWindow(contentViewController: hosting)
        window.title = "Scegli località – MeteoAM"
        window.styleMask = [.titled, .closable]
        window.isReleasedWhenClosed = false
        window.level = .floating
        window.center()

        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
        self.pickerWindow = window
    }

    public func windowDidMove(_ notification: Notification) {
        guard let panel else { return }
        store.saveWindowOrigin(panel.frame.origin)
    }
}
