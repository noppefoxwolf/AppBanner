import UIKit
import SwiftUI

public final class AppBannerCenter {
    private struct QueuedRequest {
        var request: AppBannerRequest
        weak var windowScene: UIWindowScene?
    }

    static let shared = AppBannerCenter()

    public static func current() -> AppBannerCenter {
        shared
    }

    private var activeWindowScene: UIWindowScene? {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first { $0.activationState == .foregroundActive }
    }

    private var overlayWindow: AppBannerOverlayWindow?
    private var activeController: AppBannerPresentationController?
    private var pendingRequests: [QueuedRequest] = []

    public func add(_ request: AppBannerRequest, in windowScene: UIWindowScene? = nil) {
        // Update active banner in place if identifier matches
        if let activeController, activeController.id == request.id, activeController.state != .dismissing {
            activeController.update(
                contentView: request.contentView,
                dismissTiming: request.dismissTiming,
                onTap: request.onTap
            )
            postAccessibilityAnnouncementIfNeeded(for: request)
            return
        }

        // Replace queued request in place if identifier matches
        if let existingIndex = pendingRequests.firstIndex(where: { $0.request.id == request.id }) {
            pendingRequests[existingIndex] = QueuedRequest(request: request, windowScene: windowScene)
            return
        }

        // Queue if another banner is currently displayed
        if activeController != nil {
            pendingRequests.append(QueuedRequest(request: request, windowScene: windowScene))
            return
        }

        present(request, in: windowScene)
    }

    public func remove(identifier: String) {
        remove(identifiers: [identifier])
    }

    public func remove(identifiers: [String]) {
        let idSet = Set(identifiers)
        pendingRequests.removeAll { idSet.contains($0.request.id) }
        if let activeController, idSet.contains(activeController.id) {
            activeController.dismiss()
        }
    }

    public func removeAll() {
        pendingRequests.removeAll()
        activeController?.dismiss()
    }

    private func present(_ request: AppBannerRequest, in windowScene: UIWindowScene?) {
        guard let targetScene = windowScene ?? activeWindowScene else {
            overlayWindow?.isHidden = true
            overlayWindow = nil
            return
        }

        let window = prepareOverlayWindow(for: targetScene)
        guard let containerView = window.rootViewController?.view else { return }

        let presentationController = AppBannerPresentationController(
            id: request.id,
            request.contentView,
            dismissTiming: request.dismissTiming,
            onTap: request.onTap
        )
        presentationController.delegate = self
        activeController = presentationController
        presentationController.present(in: containerView)
        postAccessibilityAnnouncementIfNeeded(for: request)
    }

    private func prepareOverlayWindow(for windowScene: UIWindowScene) -> AppBannerOverlayWindow {
        if let overlayWindow, overlayWindow.windowScene === windowScene {
            overlayWindow.isHidden = false
            return overlayWindow
        }
        overlayWindow?.isHidden = true
        let newWindow = AppBannerOverlayWindow(windowScene: windowScene)
        newWindow.isHidden = false
        self.overlayWindow = newWindow
        return newWindow
    }

    private func postAccessibilityAnnouncementIfNeeded(for request: AppBannerRequest) {
        guard let announcement = request.accessibilityAnnouncement, !announcement.isEmpty else { return }
        UIAccessibility.post(notification: .announcement, argument: announcement)
    }
}

extension AppBannerCenter: AppBannerPresentationControllerDelegate {
    func willAppearAppBannerController(_ controller: AppBannerPresentationController) {}

    func didAppearAppBannerController(_ controller: AppBannerPresentationController) {}

    func willDisappearAppBannerController(_ controller: AppBannerPresentationController) {}

    func didDisappearAppBannerController(_ controller: AppBannerPresentationController) {
        guard activeController === controller else { return }
        activeController = nil

        if !pendingRequests.isEmpty {
            let next = pendingRequests.removeFirst()
            present(next.request, in: next.windowScene)
        } else {
            overlayWindow?.isHidden = true
            overlayWindow = nil
        }
    }
}
