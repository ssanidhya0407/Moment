import UIKit

class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?

    func scene(
        _ scene: UIScene,
        willConnectTo session: UISceneSession,
        options connectionOptions: UIScene.ConnectionOptions
    ) {
        guard let windowScene = (scene as? UIWindowScene) else { return }
        let window = UIWindow(windowScene: windowScene)
        
        // Check if user has completed onboarding
        let hasOnboarded = UserDefaults.standard.bool(forKey: "hasOnboarded")
        
        if hasOnboarded {
            // Show the journal timeline
            let rootVC = TimelineViewController()
            let nav = UINavigationController(rootViewController: rootVC)
            nav.navigationBar.prefersLargeTitles = true
            window.rootViewController = nav
        } else {
            // Show onboarding screen
            window.rootViewController = OnboardingViewController()
        }
        
        self.window = window
        window.makeKeyAndVisible()
    }
}
