import UIKit

@UIApplicationMain
class AppDelegate: UIResponder, UIApplicationDelegate {
    var window: UIWindow?

    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        let window = UIWindow(frame: UIScreen.main.bounds)
        window.tintColor = Theme.accent
        window.rootViewController = RootViewController()
        window.makeKeyAndVisible()
        self.window = window
        return true
    }

    /// Пересобирает интерфейс после смены стиля.
    func restart(tab: Int) {
        guard let window = window else { return }
        window.tintColor = Theme.accent
        let root = RootViewController(startTab: tab, splash: false)
        UIView.transition(with: window, duration: 0.55, options: .transitionCrossDissolve, animations: {
            window.rootViewController = root
        }, completion: nil)
    }
}
