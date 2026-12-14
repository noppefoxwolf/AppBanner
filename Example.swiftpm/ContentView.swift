import SwiftUI
import AppBanner

@MainActor
@Observable
final class DemoBannerModel {
    var lastEvent: String = "Tap a button to test AppBanner"
    var isSheetPresented: Bool = false

    func showTimeIntervalBanner() {
        lastEvent = "Added TimeInterval banner (swipe up or wait 3s)"
        var content = AppBannerContent()
        content.title = "Hello, World!"
        content.body = "Swipe up to dismiss, or drag down for rubber-banding."
        let request = AppBannerRequest(
            identifier: UUID().uuidString,
            content: content,
            dismissTiming: TimeIntervalAppBannerDismissTiming(timeInterval: 3.0)
        )
        AppBannerCenter.current().add(request)
    }

    func showQueuedBanners() {
        lastEvent = "Queued 3 banners (FIFO)"
        for index in 1...3 {
            var content = AppBannerContent()
            content.title = "Notification \(index) / 3"
            content.body = "Displayed sequentially via FIFO queue."
            let request = AppBannerRequest(
                identifier: "queue-\(index)-\(UUID().uuidString)",
                content: content,
                dismissTiming: TimeIntervalAppBannerDismissTiming(timeInterval: 2.0)
            )
            AppBannerCenter.current().add(request)
        }
    }

    func showSameIdentifierUpdate() {
        let identifier = "sync-status"
        lastEvent = "Added '\(identifier)' (will update in 1.2s)"

        var initialContent = AppBannerContent()
        initialContent.title = "Syncing..."
        initialContent.body = "Updating the same identifier in place."
        let initialRequest = AppBannerRequest(
            identifier: identifier,
            content: initialContent,
            dismissTiming: TimeIntervalAppBannerDismissTiming(timeInterval: 5.0)
        )
        AppBannerCenter.current().add(initialRequest)

        Task { @MainActor in
            try? await Task.sleep(for: .seconds(1.2))
            var updatedContent = AppBannerContent()
            updatedContent.title = "Sync Completed"
            updatedContent.body = "Updated existing banner without re-entering."
            let updatedRequest = AppBannerRequest(
                identifier: identifier,
                content: updatedContent,
                dismissTiming: TimeIntervalAppBannerDismissTiming(timeInterval: 2.5)
            )
            AppBannerCenter.current().add(updatedRequest)
            self.lastEvent = "Updated '\(identifier)' in place"
        }
    }

    func showTappableBanner() {
        lastEvent = "Added tappable banner (tap the banner!)"
        var content = AppBannerContent()
        content.title = "New Message"
        content.body = "Tap this banner to trigger onTap action."
        let request = AppBannerRequest(
            identifier: UUID().uuidString,
            content: content,
            dismissTiming: TimeIntervalAppBannerDismissTiming(timeInterval: 5.0),
            onTap: { [weak self] in
                self?.lastEvent = "Banner tapped at \(Date.now.formatted(date: .omitted, time: .standard))"
            }
        )
        AppBannerCenter.current().add(request)
    }

    func showCustomContentViewBanner() {
        let identifier = "custom-\(UUID().uuidString)"
        lastEvent = "Added custom AppBannerContentView"
        let contentView = AppBannerContentView(
            icon: {
                Image(systemName: "bell.badge.fill")
                    .font(.title3)
                    .foregroundStyle(.tint)
            },
            titleText: {
                Text("Custom View")
            },
            bodyText: {
                Text("Built with public AppBannerContentView.init")
            },
            accessory: {
                Button("Close") {
                    AppBannerCenter.current().remove(identifier: identifier)
                    self.lastEvent = "Closed via accessory button"
                }
                .font(.caption2)
            }
        )
        let request = AppBannerRequest(
            identifier: identifier,
            contentView: contentView,
            dismissTiming: TimeIntervalAppBannerDismissTiming(timeInterval: 5.0)
        )
        AppBannerCenter.current().add(request)
    }

    func showProgressBanner() {
        lastEvent = "Started progress banner (completes at 100%)"
        let progress = Progress(totalUnitCount: 100)
        var content = AppBannerContent()
        content.title = "Uploading"
        content.body = "Closes automatically when finished."
        content.progress = progress
        let request = AppBannerRequest(
            identifier: UUID().uuidString,
            content: content,
            dismissTiming: ProgressAppBannerDismissTiming(progress: progress)
        )
        AppBannerCenter.current().add(request)

        Task { @MainActor in
            for i in 1...100 {
                try? await Task.sleep(for: .milliseconds(30))
                progress.completedUnitCount = Int64(i)
            }
        }
    }

    func showProgressCancelBanner() {
        lastEvent = "Started progress banner (cancels at 50%)"
        let progress = Progress(totalUnitCount: 100)
        var content = AppBannerContent()
        content.title = "Uploading"
        content.body = "Closes automatically when cancelled."
        content.progress = progress
        let request = AppBannerRequest(
            identifier: UUID().uuidString,
            content: content,
            dismissTiming: ProgressAppBannerDismissTiming(progress: progress)
        )
        AppBannerCenter.current().add(request)

        Task { @MainActor in
            for i in 1...50 {
                try? await Task.sleep(for: .milliseconds(30))
                progress.completedUnitCount = Int64(i)
            }
            progress.cancel()
        }
    }

    func showLongBodyBanner() {
        lastEvent = "Added long body banner"
        var content = AppBannerContent()
        content.title = "Long Body Banner"
        content.body = "This is a very long body of text intended to demonstrate how the banner handles multi-line content. It should wrap across multiple lines and remain readable without truncation. You can use this to verify layout and accessibility behavior in your app."
        let request = AppBannerRequest(
            identifier: UUID().uuidString,
            content: content,
            dismissTiming: TimeIntervalAppBannerDismissTiming()
        )
        AppBannerCenter.current().add(request)
    }

    func removeAllBanners() {
        AppBannerCenter.current().removeAll()
        lastEvent = "Removed all active and queued banners"
    }
}

struct ContentView: View {
    @State private var model = DemoBannerModel()

    var body: some View {
        NavigationStack {
            List {
                Section("Status") {
                    Text(model.lastEvent)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section("Notification Behavior") {
                    Button("TimeInterval (Swipe / Rubber-Band)") {
                        model.showTimeIntervalBanner()
                    }
                    Button("Queue 3 Banners (FIFO)") {
                        model.showQueuedBanners()
                    }
                    Button("Update Same Identifier") {
                        model.showSameIdentifierUpdate()
                    }
                    Button("Tappable Banner (onTap)") {
                        model.showTappableBanner()
                    }
                    Button("Custom Icon & Accessory View") {
                        model.showCustomContentViewBanner()
                    }
                    Button("Remove All Banners", role: .destructive) {
                        model.removeAllBanners()
                    }
                }

                Section("Progress & Layout") {
                    Button("Progress (Auto-Close at 100%)") {
                        model.showProgressBanner()
                    }
                    Button("Progress Cancel (Auto-Close at 50%)") {
                        model.showProgressCancelBanner()
                    }
                    Button("Long Body") {
                        model.showLongBodyBanner()
                    }
                }

                Section("Overlay Window") {
                    Button("Present Sheet & Test Banner") {
                        model.isSheetPresented = true
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Image(.image).resizable().scaledToFill().ignoresSafeArea())
            .navigationTitle("AppBanner Demo")
            .sheet(isPresented: $model.isSheetPresented) {
                VStack(spacing: 16) {
                    Text("Modal Sheet")
                        .font(.headline)
                    Text("Banners appear above this sheet via AppBannerOverlayWindow.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                    Button("Show Banner Over Sheet") {
                        model.showTimeIntervalBanner()
                    }
                    .buttonStyle(.borderedProminent)
                    Button("Close Sheet") {
                        model.isSheetPresented = false
                    }
                }
                .padding()
                .presentationDetents([.medium])
            }
        }
    }
}

#Preview {
    ContentView()
}
