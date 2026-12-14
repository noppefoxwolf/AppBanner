import Foundation
import Combine

public final class ProgressAppBannerDismissTiming: AppBannerDismissTiming {
    public let progress: Progress
    public override var enabledDismissGesture: Bool { false }

    private var cancellables: Set<AnyCancellable> = []

    public init(progress: Progress) {
        self.progress = progress
        super.init()
    }

    @MainActor deinit {
        stop()
    }

    public override func start() {
        // Clear previous observations just in case
        stop()

        // If already finished or cancelled, dismiss immediately
        if progress.isFinished || progress.isCancelled || progress.fractionCompleted >= 1.0 {
            dismissBanner()
            return
        }

        // Observe fractionCompleted to catch reaching 1.0
        progress
            .publisher(for: \.fractionCompleted)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] fractionCompleted in
                guard let self else { return }
                if fractionCompleted >= 1.0 {
                    self.dismissBanner()
                }
            }
            .store(in: &cancellables)

        // Observe isFinished for explicit completion
        progress
            .publisher(for: \.isFinished)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] isFinished in
                guard let self else { return }
                if isFinished {
                    self.dismissBanner()
                }
            }
            .store(in: &cancellables)

        // Observe isCancelled for cancellation
        progress
            .publisher(for: \.isCancelled)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] isCancelled in
                guard let self else { return }
                if isCancelled {
                    self.dismissBanner()
                }
            }
            .store(in: &cancellables)
    }

    public override func stop() {
        cancellables.removeAll()
    }
}
