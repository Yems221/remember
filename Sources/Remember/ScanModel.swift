import Foundation
import Observation

/// État de l'analyse affiché par l'interface.
@MainActor @Observable
final class ScanModel {
    enum State {
        case idle
        case scanning(filesSeen: Int)
        case done(ScanResult)
    }

    private(set) var state: State = .idle

    var isScanning: Bool {
        if case .scanning = state { true } else { false }
    }

    func start() {
        guard !isScanning else { return }
        state = .scanning(filesSeen: 0)
        let scanner = Scanner(root: FileManager.default.homeDirectoryForCurrentUser)
        Task {
            let result = await scanner.scan { seen in
                Task { @MainActor [weak self] in self?.showProgress(seen) }
            }
            state = .done(result)
        }
    }

    private func showProgress(_ seen: Int) {
        if case .scanning = state { state = .scanning(filesSeen: seen) }
    }
}
