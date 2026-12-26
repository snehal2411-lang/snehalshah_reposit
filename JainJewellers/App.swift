import UIKit

@main
final class AppDelegate: UIResponder, UIApplicationDelegate {
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        true
    }
}

final class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options: UIScene.ConnectionOptions) {
        guard let scene = scene as? UIWindowScene else { return }
        let window = UIWindow(windowScene: scene)
        window.tintColor = Shop.gold
        window.rootViewController = ShopViewController()
        window.makeKeyAndVisible()
        self.window = window
    }
}

enum Shop {
    static let host = "jainjewellers.online"
    static let kohl = UIColor(red: 27 / 255, green: 25 / 255, blue: 24 / 255, alpha: 1)
    static let gold = UIColor(red: 243 / 255, green: 215 / 255, blue: 104 / 255, alpha: 1)

    static func url(_ path: String) -> URL {
        URL(string: "https://\(host)\(path)")!
    }
}
