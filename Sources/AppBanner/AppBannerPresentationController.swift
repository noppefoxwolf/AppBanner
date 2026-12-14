import Foundation
import UIKit
import SwiftUI

protocol AppBannerPresentationControllerDelegate: AnyObject {
    func willAppearAppBannerController(_ controller: AppBannerPresentationController)
    func didAppearAppBannerController(_ controller: AppBannerPresentationController)
    func willDisappearAppBannerController(_ controller: AppBannerPresentationController)
    func didDisappearAppBannerController(_ controller: AppBannerPresentationController)
}

final class AppBannerPresentationController {
    weak var delegate: AppBannerPresentationControllerDelegate?

    enum Constants {
        static let appearDuration: TimeInterval = 0.45
        static let disappearDuration: TimeInterval = 0.28
        static let snapBackDuration: TimeInterval = 0.35
        static let springDamping: CGFloat = 0.82
        static let snapBackDamping: CGFloat = 0.78
        static let dismissVelocityThreshold: CGFloat = -500
        static let dismissMinDistance: CGFloat = 32
        static let dismissHeightFraction: CGFloat = 0.35
        static let rubberBandLimit: CGFloat = 48
        static let rubberBandCoefficient: CGFloat = 0.55
        static let offscreenMargin: CGFloat = 16
    }

    enum State {
        case idle
        case presenting
        case presented
        case dismissing
    }

    let id: String
    private let hostingController: UIHostingController<AnyView>
    var viewController: UIViewController { hostingController }
    var dismissTiming: AppBannerDismissTiming
    var onTap: (() -> Void)?

    weak var containerView: UIView?
    var topConstraint: NSLayoutConstraint?
    private(set) var state: State = .idle
    private var activeAnimator: UIViewPropertyAnimator?

    private lazy var panGesture: UIPanGestureRecognizer = {
        let panGestureRecognizer = UIPanGestureRecognizer(target: self, action: #selector(handlePan(_:)))
        panGestureRecognizer.cancelsTouchesInView = false
        return panGestureRecognizer
    }()

    private lazy var tapGesture: UITapGestureRecognizer = {
        let tapGestureRecognizer = UITapGestureRecognizer(target: self, action: #selector(handleTap(_:)))
        tapGestureRecognizer.cancelsTouchesInView = false
        return tapGestureRecognizer
    }()

    init<ContentView: View>(
        id: String,
        _ contentView: ContentView,
        dismissTiming: AppBannerDismissTiming,
        onTap: (() -> Void)? = nil
    ) {
        let hostingController = UIHostingController(
            rootView: AnyView(contentView)
        )
        hostingController.view.backgroundColor = .clear
        hostingController.sizingOptions = .preferredContentSize
        hostingController.safeAreaRegions = []
        self.id = id
        self.hostingController = hostingController
        self.dismissTiming = dismissTiming
        self.onTap = onTap
    }

    func update<ContentView: View>(
        contentView: ContentView,
        dismissTiming: AppBannerDismissTiming,
        onTap: (() -> Void)?
    ) {
        guard state == .presenting || state == .presented else { return }

        self.dismissTiming.stop()
        self.dismissTiming.delegate = nil

        hostingController.rootView = AnyView(contentView)
        self.dismissTiming = dismissTiming
        self.dismissTiming.delegate = self
        self.onTap = onTap

        if let view = hostingController.view {
            updateGestureRecognizers(on: view)
        }
        containerView?.layoutIfNeeded()

        if state == .presented {
            self.dismissTiming.start()
        }
    }

    func present(in view: UIView) {
        guard state == .idle, let contentView = hostingController.view else { return }
        state = .presenting
        containerView = view
        dismissTiming.delegate = self
        delegate?.willAppearAppBannerController(self)

        prepareContentView(contentView)
        attach(contentView, to: view)
        view.layoutIfNeeded()

        if !UIAccessibility.isReduceMotionEnabled {
            topConstraint?.constant = hiddenTopOffset(in: view, contentView: contentView)
            view.layoutIfNeeded()
        }

        animateIn(contentView, on: view) { [weak self] in
            guard let self, self.state == .presenting else { return }
            self.activeAnimator = nil
            self.state = .presented
            self.delegate?.didAppearAppBannerController(self)
            self.dismissTiming.start()
        }
    }

    private func prepareContentView(_ contentView: UIView) {
        contentView.translatesAutoresizingMaskIntoConstraints = false
        contentView.alpha = 0
        contentView.transform = .identity
        contentView.isUserInteractionEnabled = true
        updateGestureRecognizers(on: contentView)
    }

    private func updateGestureRecognizers(on contentView: UIView) {
        if dismissTiming.enabledDismissGesture {
            if !(contentView.gestureRecognizers?.contains(panGesture) ?? false) {
                contentView.addGestureRecognizer(panGesture)
            }
        } else {
            contentView.removeGestureRecognizer(panGesture)
        }

        if onTap != nil {
            if !(contentView.gestureRecognizers?.contains(tapGesture) ?? false) {
                contentView.addGestureRecognizer(tapGesture)
            }
        } else {
            contentView.removeGestureRecognizer(tapGesture)
        }
    }

    private func attach(_ contentView: UIView, to view: UIView) {
        view.addSubview(contentView)
        let top = contentView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 0)
        top.isActive = true
        topConstraint = top
        NSLayoutConstraint.activate([
            contentView.centerXAnchor.constraint(equalTo: view.centerXAnchor)
        ])
    }

    private func hiddenTopOffset(in view: UIView, contentView: UIView) -> CGFloat {
        -(view.safeAreaInsets.top + max(contentView.bounds.height, 44) + Constants.offscreenMargin)
    }

    private func rubberBandOffset(for translation: CGFloat) -> CGFloat {
        let limit = Constants.rubberBandLimit
        let c = Constants.rubberBandCoefficient
        return (1.0 - (1.0 / ((translation * c / limit) + 1.0))) * limit
    }

    private func animateIn(_ contentView: UIView, on view: UIView, completion: @escaping () -> Void) {
        topConstraint?.constant = 0
        let animator: UIViewPropertyAnimator
        if UIAccessibility.isReduceMotionEnabled {
            animator = UIViewPropertyAnimator(duration: Constants.disappearDuration, curve: .easeOut) {
                contentView.alpha = 1
            }
        } else {
            let timing = UISpringTimingParameters(dampingRatio: Constants.springDamping, initialVelocity: .zero)
            animator = UIViewPropertyAnimator(duration: Constants.appearDuration, timingParameters: timing)
            animator.addAnimations {
                contentView.alpha = 1
                view.layoutIfNeeded()
            }
        }
        animator.addCompletion { position in
            guard position == .end else { return }
            completion()
        }
        activeAnimator = animator
        animator.startAnimation()
    }

    private func snapBack(on view: UIView) {
        activeAnimator?.stopAnimation(true)
        topConstraint?.constant = 0
        let timing = UISpringTimingParameters(dampingRatio: Constants.snapBackDamping, initialVelocity: .zero)
        let animator = UIViewPropertyAnimator(duration: Constants.snapBackDuration, timingParameters: timing)
        animator.addAnimations {
            view.layoutIfNeeded()
        }
        animator.addCompletion { [weak self] position in
            guard let self, position == .end else { return }
            self.activeAnimator = nil
            if self.state == .presented {
                self.dismissTiming.start()
            }
        }
        activeAnimator = animator
        animator.startAnimation()
    }

    private func cleanupAfterDismiss(_ contentView: UIView) {
        contentView.removeGestureRecognizer(panGesture)
        contentView.removeGestureRecognizer(tapGesture)
        contentView.removeFromSuperview()
        activeAnimator = nil
        topConstraint = nil
        state = .idle
        containerView = nil
        delegate?.didDisappearAppBannerController(self)
    }

    @objc private func handleTap(_ gesture: UITapGestureRecognizer) {
        guard gesture.state == .ended,
              state == .presented || state == .presenting,
              let onTap else { return }
        onTap()
        dismiss()
    }

    @objc private func handlePan(_ gesture: UIPanGestureRecognizer) {
        guard state == .presented,
              dismissTiming.enabledDismissGesture,
              let view = containerView,
              let contentView = hostingController.view,
              let topConstraint else { return }

        let translationY = gesture.translation(in: view).y
        let velocityY = gesture.velocity(in: view).y

        switch gesture.state {
        case .began:
            activeAnimator?.stopAnimation(true)
            activeAnimator = nil
            dismissTiming.stop()
        case .changed:
            if translationY <= 0 {
                topConstraint.constant = translationY
            } else {
                topConstraint.constant = rubberBandOffset(for: translationY)
            }
            view.layoutIfNeeded()
        case .ended, .cancelled, .failed:
            let bannerHeight = max(contentView.bounds.height, 44)
            let dismissThreshold = max(Constants.dismissMinDistance, bannerHeight * Constants.dismissHeightFraction)
            let shouldDismiss = gesture.state == .ended && (
                translationY < -dismissThreshold || velocityY < Constants.dismissVelocityThreshold
            )
            if shouldDismiss {
                dismiss(initialVelocityY: velocityY)
            } else {
                snapBack(on: view)
            }
        default:
            break
        }
    }

    public func dismiss() {
        dismiss(initialVelocityY: 0)
    }

    private func dismiss(initialVelocityY: CGFloat) {
        guard (state == .presented || state == .presenting),
              let view = containerView,
              let contentView = hostingController.view,
              let top = topConstraint else { return }

        activeAnimator?.stopAnimation(true)
        activeAnimator = nil
        state = .dismissing
        dismissTiming.stop()
        delegate?.willDisappearAppBannerController(self)

        let targetOffset = hiddenTopOffset(in: view, contentView: contentView)
        let animator: UIViewPropertyAnimator

        if UIAccessibility.isReduceMotionEnabled {
            animator = UIViewPropertyAnimator(duration: Constants.disappearDuration, curve: .easeIn) {
                contentView.alpha = 0
            }
        } else {
            let remainingDistance = max(abs(targetOffset - top.constant), 1)
            let normalizedVelocity = min(max(-initialVelocityY / remainingDistance, 0), 8)
            top.constant = targetOffset
            let timing = UISpringTimingParameters(
                dampingRatio: 1.0,
                initialVelocity: CGVector(dx: 0, dy: normalizedVelocity)
            )
            animator = UIViewPropertyAnimator(duration: Constants.disappearDuration, timingParameters: timing)
            animator.addAnimations {
                contentView.alpha = 0
                view.layoutIfNeeded()
            }
        }

        animator.addCompletion { [weak self] position in
            guard let self, position == .end else { return }
            self.cleanupAfterDismiss(contentView)
        }
        activeAnimator = animator
        animator.startAnimation()
    }
}

extension AppBannerPresentationController: AppBannerDismissTimingDelegate {
    func didFiredDismissTimingEvent(_ timing: AppBannerDismissTiming) {
        dismiss()
    }
}
