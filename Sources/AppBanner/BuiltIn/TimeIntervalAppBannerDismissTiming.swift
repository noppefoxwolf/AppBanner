import Foundation

public final class TimeIntervalAppBannerDismissTiming: AppBannerDismissTiming {
    public let timeInterval: TimeInterval
    public override var enabledDismissGesture: Bool { true }
    private var timer: Timer?

    public init(timeInterval: TimeInterval = 3.0) {
        self.timeInterval = timeInterval
    }

    @MainActor deinit {
        stop()
    }

    public override func start() {
        stop()
        let timer = Timer(timeInterval: timeInterval, repeats: false) { [weak self] _ in
            guard let self else { return }
            DispatchQueue.main.async {
                self.dismissBanner()
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    public override func stop() {
        timer?.invalidate()
        timer = nil
    }
}
