import SwiftUI

public struct AppBannerRequest: Identifiable {
    public let id: String
    public let contentView: any View
    public let dismissTiming: AppBannerDismissTiming
    public let onTap: (() -> Void)?
    public let accessibilityAnnouncement: String?

    public init<ContentView: View>(
        identifier: String,
        contentView: ContentView,
        dismissTiming: AppBannerDismissTiming = TimeIntervalAppBannerDismissTiming(),
        accessibilityAnnouncement: String? = nil,
        onTap: (() -> Void)? = nil
    ) {
        self.id = identifier
        self.contentView = contentView
        self.dismissTiming = dismissTiming
        self.accessibilityAnnouncement = accessibilityAnnouncement
        self.onTap = onTap
    }
}

public extension AppBannerRequest {
    init(
        identifier: String,
        content: AppBannerContent,
        dismissTiming: AppBannerDismissTiming = TimeIntervalAppBannerDismissTiming(),
        onTap: (() -> Void)? = nil
    ) {
        let contentView = AppBannerContentView(
            icon: { EmptyView() },
            titleText: { Text(content.title) },
            bodyText: { (content.body).map({ Text($0) }) },
            accessory: { EmptyView() },
            progress: content.progress
        )
        let announcement = [content.title, content.body]
            .compactMap { $0 }
            .filter { !$0.isEmpty }
            .joined(separator: ". ")
        self.init(
            identifier: identifier,
            contentView: contentView,
            dismissTiming: dismissTiming,
            accessibilityAnnouncement: announcement.isEmpty ? nil : announcement,
            onTap: onTap
        )
    }
}
