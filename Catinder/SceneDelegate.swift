import UIKit

final class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?

    func scene(
        _ scene: UIScene,
        willConnectTo session: UISceneSession,
        options connectionOptions: UIScene.ConnectionOptions
    ) {
        guard let windowScene = scene as? UIWindowScene else { return }

        let persistence = CatinderPersistence()
        if ProcessInfo.processInfo.environment["CATINDER_RESET"] == "1" {
            persistence.reset()
        }

        let scenario = ProcessInfo.processInfo.environment["CATINDER_SCENARIO"]
        let service = FixtureCatService(failFirst: scenario == "fail-first")
        let appController = CatinderViewController(service: service, persistence: persistence)
        let navigationController = UINavigationController(rootViewController: appController)
        navigationController.navigationBar.prefersLargeTitles = true

        let window = UIWindow(windowScene: windowScene)
        window.rootViewController = navigationController
        window.makeKeyAndVisible()
        self.window = window
    }
}
