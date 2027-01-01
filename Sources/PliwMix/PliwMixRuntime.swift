import AppKit
import SwiftUI

@MainActor
public final class PliwMixRuntime: NSObject {
    public private(set) var isRunning = false
    private var viewModel: MixerViewModel?
    private var statusBarController: StatusBarController?

    public override init() {
        super.init()
    }

    public func start() {
        guard !isRunning else { return }
        isRunning = true
        let vm = MixerViewModel()
        self.viewModel = vm
        self.statusBarController = StatusBarController(viewModel: vm, embeddedInSuite: true)
    }

    public func stop() {
        guard isRunning else { return }
        isRunning = false
        statusBarController?.teardown()
        statusBarController = nil
        viewModel?.shutdown()
        viewModel = nil
    }

    public func setLanguageCode(_ code: String) {
        L10n.shared.language = (code == "th") ? .th : .en
    }

    public func openMixerWindow() {
        if !isRunning {
            start()
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { [weak self] in
            self?.statusBarController?.showPopover()
        }
    }
}
