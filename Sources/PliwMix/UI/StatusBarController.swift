import AppKit
import SwiftUI

@MainActor
public final class StatusBarController: NSObject, NSPopoverDelegate {
    private let statusItem: NSStatusItem
    private let popover: NSPopover
    private let viewModel: MixerViewModel
    private let embeddedInSuite: Bool
    private var eventMonitor: Any?

    public init(viewModel: MixerViewModel, embeddedInSuite: Bool = false) {
        self.viewModel = viewModel
        self.embeddedInSuite = embeddedInSuite
        self.statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        self.popover = NSPopover()
        super.init()

        configurePopover()
        configureStatusButton()
    }

    public func teardown() {
        closePopover()
        popover.contentViewController = nil
        NSStatusBar.system.removeStatusItem(statusItem)
    }

    public func togglePopover() {
        if popover.isShown {
            closePopover()
        } else {
            showPopover()
        }
    }

    public func showPopover() {
        guard let button = statusItem.button else { return }
        if popover.contentViewController == nil {
            let contentView = MixerPopoverView(viewModel: viewModel, embeddedInSuite: embeddedInSuite) {
                NSApplication.shared.terminate(nil)
            }
            let hosting = NSHostingController(rootView: contentView)
            hosting.sizingOptions = [.preferredContentSize]
            popover.contentViewController = hosting
        }
        NSApp.activate(ignoringOtherApps: true)
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        popover.contentViewController?.view.window?.makeKey()
        viewModel.setPopoverOpen(true)
        installOutsideClickMonitor()
    }

    public func closePopover() {
        popover.performClose(nil)
        viewModel.setPopoverOpen(false)
        removeOutsideClickMonitor()
    }

    public func popoverDidClose(_ notification: Notification) {
        viewModel.setPopoverOpen(false)
        removeOutsideClickMonitor()
        if embeddedInSuite {
            popover.contentViewController = nil
        }
    }

    // MARK: - Private

    private func configurePopover() {
        popover.behavior = .transient
        popover.animates = true
        popover.delegate = self
        if !embeddedInSuite {
            let contentView = MixerPopoverView(viewModel: viewModel, embeddedInSuite: false) {
                NSApplication.shared.terminate(nil)
            }
            popover.contentViewController = NSHostingController(rootView: contentView)
        }
    }

    private func configureStatusButton() {
        guard let button = statusItem.button else { return }
        let config = NSImage.SymbolConfiguration(pointSize: 13.5, weight: .semibold)
        let img = NSImage(systemSymbolName: "speaker.wave.2", accessibilityDescription: "Pliw Mix")?
            .withSymbolConfiguration(config)
        img?.isTemplate = true
        button.image = img
        button.imagePosition = .imageOnly
        button.title = ""
        // Omit `button.toolTip` intentionally to avoid the macOS floating stuck-tooltip bug.
        button.toolTip = nil
        button.target = self
        button.action = #selector(handleStatusItemClick(_:))
        button.sendAction(on: [.leftMouseUp, .rightMouseUp])
    }

    @objc private func handleStatusItemClick(_ sender: NSStatusBarButton) {
        guard let event = NSApp.currentEvent else {
            togglePopover()
            return
        }
        if event.type == .rightMouseUp || event.modifierFlags.contains(.control) {
            showContextMenu(from: sender)
        } else {
            togglePopover()
        }
    }

    private func showContextMenu(from button: NSStatusBarButton) {
        closePopover()
        let menu = NSMenu()
        let openItem = NSMenuItem(title: L10n.t("เปิด Pliw Mix", "Open Pliw Mix"), action: #selector(menuOpenPopover), keyEquivalent: "")
        openItem.target = self
        menu.addItem(openItem)

        let resetItem = NSMenuItem(title: L10n.t("รีเซ็ตทุกแอปเป็น 100%", "Reset All Apps to 100%"), action: #selector(menuResetAll), keyEquivalent: "")
        resetItem.target = self
        resetItem.isEnabled = viewModel.hasAnyCustomSetting
        menu.addItem(resetItem)

        if !embeddedInSuite {
            menu.addItem(.separator())

            let quitItem = NSMenuItem(title: L10n.t("ออกจาก Pliw Mix", "Quit Pliw Mix"), action: #selector(menuQuit), keyEquivalent: "q")
            quitItem.target = self
            menu.addItem(quitItem)
        }

        statusItem.menu = menu
        button.performClick(nil)
        statusItem.menu = nil
    }

    @objc private func menuOpenPopover() {
        showPopover()
    }

    @objc private func menuResetAll() {
        viewModel.resetAllApps()
    }

    @objc private func menuQuit() {
        NSApplication.shared.terminate(nil)
    }

    private func installOutsideClickMonitor() {
        removeOutsideClickMonitor()
        eventMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            Task { @MainActor [weak self] in
                if self?.popover.isShown == true {
                    self?.closePopover()
                }
            }
        }
    }

    private func removeOutsideClickMonitor() {
        if let monitor = eventMonitor {
            NSEvent.removeMonitor(monitor)
            eventMonitor = nil
        }
    }
}
