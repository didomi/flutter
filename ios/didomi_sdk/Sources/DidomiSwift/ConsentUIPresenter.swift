import UIKit

/// Displays the consent UI in manual mode (`handleConsentUIAutomatically = false`).
///
/// The view controller received with the `onConsentUIReady` event is kept as pending UI, and presented from the top-most
/// view controller when the app calls `showConsentUI`. While a consent UI presented by the plugin is displayed, the next
/// pending UI (e.g. the preferences opened from the notice) is presented right away.
/// The plugin dismisses the view controllers it presented when the SDK triggers the `onConsentUIFinished` event.
class ConsentUIPresenter {

    /// True when the SDK was initialized with `handleConsentUIAutomatically = false`.
    /// In automatic mode, the iOS SDK also triggers `onConsentUIFinished` (e.g. when standalone preferences are closed):
    /// the consent UI events are then ignored, as on Android where they are only triggered in manual mode.
    var isManualMode = false

    /// View controller received with the last `onConsentUIReady` event, until it is displayed
    private var pendingController: UIViewController?

    /// View controllers presented by the plugin, until their `onConsentUIFinished` event
    private var presentedControllers: [UIViewController] = []

    /// True if a consent UI presented by the plugin is currently displayed
    private var isDisplayingConsentUI: Bool {
        presentedControllers.contains { $0.presentingViewController != nil }
    }

    /// The SDK triggered `onConsentUIReady`: keep the view controller, and present it right away if a consent UI is already displayed
    func onConsentUIReady(_ controller: UIViewController?) {
        runOnMainThread {
            guard let controller = controller else { return }
            self.pendingController = controller
            if self.isDisplayingConsentUI {
                self.show()
            }
        }
    }

    /// Present the pending consent UI from the top-most view controller
    func show() {
        runOnMainThread {
            guard let controller = self.pendingController else {
                NSLog("Didomi Flutter - showConsentUI: no consent UI is pending (wait for the onConsentUIReady event)")
                return
            }
            guard controller.presentingViewController == nil else {
                // Already being presented
                return
            }
            guard let presenter = self.topViewController() else {
                NSLog("Didomi Flutter - showConsentUI: no view controller available to present the consent UI")
                return
            }
            // UIKit rejects a presentation while the top-most controller is being presented or dismissed: present once the
            // transition is over: retry on the next main loop turn, once UIKit has updated the hierarchy
            if let coordinator = presenter.transitionCoordinator {
                coordinator.animate(alongsideTransition: nil) { _ in DispatchQueue.main.async { self.show() } }
                return
            }
            if presenter.isBeingPresented || presenter.isBeingDismissed {
                DispatchQueue.main.async { self.show() }
                return
            }
            self.presentedControllers.append(controller)
            // The controller stays pending until it is displayed, so that a failed presentation can be retried
            presenter.present(controller, animated: true) {
                if self.pendingController === controller {
                    self.pendingController = nil
                }
            }
        }
    }

    /// The SDK triggered `onConsentUIFinished`: dismiss the view controller if it was presented by the plugin
    func onConsentUIFinished(_ controller: UIViewController?) {
        runOnMainThread {
            guard let controller = controller else {
                // No controller in the event: end the whole session
                self.pendingController = nil
                let controllers = self.presentedControllers
                self.presentedControllers.removeAll()
                controllers.forEach { self.dismiss($0) }
                return
            }
            if self.pendingController === controller {
                self.pendingController = nil
            }
            // Only dismiss what the plugin presented, and forget it before dismissing it:
            // dismissing a controller of the SDK can make it trigger this event again
            guard let index = self.presentedControllers.firstIndex(where: { $0 === controller }) else { return }
            self.presentedControllers.remove(at: index)
            self.dismiss(controller)
        }
    }

    /// Dismiss a controller presented by the plugin, once its presentation is over if it is still animating
    private func dismiss(_ controller: UIViewController) {
        if let coordinator = controller.transitionCoordinator {
            coordinator.animate(alongsideTransition: nil) { _ in self.dismiss(controller) }
            return
        }
        // Ask the presenting controller: dismissing a controller that presented another one would only dismiss the latter.
        // This also dismisses the controllers presented over it, whose finished event the SDK may skip: forget them
        controller.presentingViewController?.dismiss(animated: true) {
            self.presentedControllers.removeAll { $0.presentingViewController == nil }
        }
    }

    /// The top-most view controller of the key window, used to present the consent UI
    private func topViewController() -> UIViewController? {
        var topController = UIApplication.shared.rootViewController
        while let presentedController = topController?.presentedViewController {
            topController = presentedController
        }
        return topController
    }

    private func runOnMainThread(_ action: @escaping () -> Void) {
        if Thread.isMainThread {
            action()
        } else {
            DispatchQueue.main.async(execute: action)
        }
    }
}
