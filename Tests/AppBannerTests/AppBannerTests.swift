import Foundation
import Testing
@testable import AppBanner

@MainActor
private final class MockDismissTimingDelegate: AppBannerDismissTimingDelegate {
    var dismissCount = 0

    func didFiredDismissTimingEvent(_ timing: AppBannerDismissTiming) {
        dismissCount += 1
    }
}

@Suite("Dismiss Timing")
@MainActor
struct DismissTimingTests {
    @Test func progressDismissesImmediatelyWhenAlreadyFinished() {
        let progress = Progress(totalUnitCount: 10)
        progress.completedUnitCount = 10
        let timing = ProgressAppBannerDismissTiming(progress: progress)
        let delegate = MockDismissTimingDelegate()
        timing.delegate = delegate

        timing.start()

        #expect(delegate.dismissCount == 1)
    }

    @Test func progressDismissesImmediatelyWhenAlreadyCancelled() {
        let progress = Progress(totalUnitCount: 10)
        progress.cancel()
        let timing = ProgressAppBannerDismissTiming(progress: progress)
        let delegate = MockDismissTimingDelegate()
        timing.delegate = delegate

        timing.start()

        #expect(delegate.dismissCount == 1)
    }

    @Test func progressDismissesWhenCompleted() async throws {
        let progress = Progress(totalUnitCount: 10)
        let timing = ProgressAppBannerDismissTiming(progress: progress)
        let delegate = MockDismissTimingDelegate()
        timing.delegate = delegate

        timing.start()
        #expect(delegate.dismissCount == 0)

        progress.completedUnitCount = 10
        try await Task.sleep(for: .milliseconds(50))

        #expect(delegate.dismissCount >= 1)
        timing.stop()
    }

    @Test func progressDismissesWhenCancelled() async throws {
        let progress = Progress(totalUnitCount: 10)
        let timing = ProgressAppBannerDismissTiming(progress: progress)
        let delegate = MockDismissTimingDelegate()
        timing.delegate = delegate

        timing.start()
        #expect(delegate.dismissCount == 0)

        progress.cancel()
        try await Task.sleep(for: .milliseconds(50))

        #expect(delegate.dismissCount == 1)
        timing.stop()
    }

    @Test func timeIntervalDismissesAfterDelay() async throws {
        let timing = TimeIntervalAppBannerDismissTiming(timeInterval: 0.05)
        let delegate = MockDismissTimingDelegate()
        timing.delegate = delegate

        timing.start()
        #expect(delegate.dismissCount == 0)

        try await Task.sleep(for: .milliseconds(120))
        #expect(delegate.dismissCount == 1)
    }

    @Test func timeIntervalStopCancelsPendingDismiss() async throws {
        let timing = TimeIntervalAppBannerDismissTiming(timeInterval: 0.05)
        let delegate = MockDismissTimingDelegate()
        timing.delegate = delegate

        timing.start()
        timing.stop()

        try await Task.sleep(for: .milliseconds(120))
        #expect(delegate.dismissCount == 0)
    }
}
