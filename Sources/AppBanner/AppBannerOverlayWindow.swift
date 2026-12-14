import UIKit

final class AppBannerOverlayWindow: UIWindow {
    override init(windowScene: UIWindowScene) {
        super.init(windowScene: windowScene)
        let rootViewController = UIViewController()
        rootViewController.view.backgroundColor = .clear
        self.rootViewController = rootViewController
        self.backgroundColor = .clear
        self.windowLevel = .statusBar + 1
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        let hitView = super.hitTest(point, with: event)
        if hitView === self || hitView === rootViewController?.view {
            return nil
        }
        return hitView
    }
}
