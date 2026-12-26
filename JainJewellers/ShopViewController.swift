import Photos
import UIKit
import WebKit

/// The live store in a native shell: glass tab bar, camera for Try me, sharing, saving and an offline screen.
final class ShopViewController: UIViewController {
    private struct Tab {
        let title: String
        let icon: String
        let path: String
        let owns: [String]
    }

    private let tabs = [
        Tab(title: "Home", icon: "house", path: "/", owns: ["/"]),
        Tab(title: "Shop", icon: "sparkles", path: "/shop", owns: ["/shop", "/c/", "/p/"]),
        Tab(title: "Try me", icon: "person.crop.square", path: "/try", owns: ["/try"]),
        Tab(title: "Bag", icon: "bag", path: "/bag", owns: ["/bag", "/checkout"]),
        Tab(title: "Account", icon: "person", path: "/account",
            owns: ["/account", "/login", "/register", "/order", "/track", "/saved"])
    ]

    private var web: WKWebView!
    private let tabBar = UITabBar()
    private let progress = UIProgressView(progressViewStyle: .bar)
    private let cover = UIView()
    private let offline = UIStackView()
    private var watchers: [NSKeyValueObservation] = []
    private var wanted = Shop.url("/")

    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = Shop.kohl
        makeWeb()
        makeTabs()
        makeCover()
        makeOffline()
        layout()
        load(Shop.url("/"))
    }

    // MARK: Building the screen

    private func makeWeb() {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        config.applicationNameForUserAgent = "JainJewellersApp/1.1 iOS"
        let bridge = """
        window.JJApp = {
          counts: (bag, saved) => webkit.messageHandlers.jj.postMessage({ do: 'counts', bag: bag }),
          share: (title, url) => webkit.messageHandlers.jj.postMessage({ do: 'share', title: title, url: url }),
          saveImage: (data) => webkit.messageHandlers.jj.postMessage({ do: 'save', data: data }),
          shareImage: (data) => webkit.messageHandlers.jj.postMessage({ do: 'shareImage', data: data })
        };
        """
        config.userContentController.addUserScript(
            WKUserScript(source: bridge, injectionTime: .atDocumentStart, forMainFrameOnly: true))
        config.userContentController.add(WeakHandler(self), name: "jj")

        web = WKWebView(frame: .zero, configuration: config)
        web.navigationDelegate = self
        web.uiDelegate = self
        web.allowsBackForwardNavigationGestures = true
        web.isOpaque = false
        web.backgroundColor = Shop.kohl
        web.scrollView.backgroundColor = Shop.kohl

        let refresh = UIRefreshControl()
        refresh.tintColor = Shop.gold
        refresh.addTarget(self, action: #selector(pulled), for: .valueChanged)
        web.scrollView.refreshControl = refresh

        watchers = [
            web.observe(\.estimatedProgress, options: .new) { [weak self] web, _ in
                self?.progress.isHidden = web.estimatedProgress >= 1
                self?.progress.progress = Float(web.estimatedProgress)
            },
            web.observe(\.url, options: .new) { [weak self] web, _ in
                self?.mark(web.url?.path ?? "/")
            }
        ]
    }

    private func makeTabs() {
        tabBar.items = tabs.enumerated().map { index, tab in
            UITabBarItem(title: tab.title, image: UIImage(systemName: tab.icon), tag: index)
        }
        tabBar.delegate = self
        tabBar.tintColor = Shop.gold
        tabBar.unselectedItemTintColor = UIColor(white: 0.78, alpha: 1)
        let look = UITabBarAppearance()
        look.configureWithDefaultBackground()
        look.backgroundEffect = UIBlurEffect(style: .systemChromeMaterialDark)
        tabBar.standardAppearance = look
        tabBar.scrollEdgeAppearance = look
        progress.progressTintColor = Shop.gold
        progress.trackTintColor = .clear
    }

    private func makeCover() {
        cover.backgroundColor = Shop.kohl
        let logo = UIImageView(image: UIImage(named: "Logo"))
        logo.translatesAutoresizingMaskIntoConstraints = false
        cover.addSubview(logo)
        NSLayoutConstraint.activate([
            logo.centerXAnchor.constraint(equalTo: cover.centerXAnchor),
            logo.centerYAnchor.constraint(equalTo: cover.centerYAnchor)
        ])
    }

    private func makeOffline() {
        let logo = UIImageView(image: UIImage(named: "Logo"))
        logo.contentMode = .scaleAspectFit
        let text = UILabel()
        text.text = "The shop could not open. Check your internet connection, then try again."
        text.font = .preferredFont(forTextStyle: .body)
        text.adjustsFontForContentSizeCategory = true
        text.textColor = UIColor(white: 0.93, alpha: 1)
        text.numberOfLines = 0
        text.textAlignment = .center
        var style = UIButton.Configuration.filled()
        style.title = "Try again"
        style.baseBackgroundColor = Shop.gold
        style.baseForegroundColor = Shop.kohl
        style.contentInsets = NSDirectionalEdgeInsets(top: 14, leading: 30, bottom: 14, trailing: 30)
        let again = UIButton(configuration: style, primaryAction: UIAction { [weak self] _ in
            guard let self else { return }
            self.load(self.wanted)
        })
        offline.axis = .vertical
        offline.alignment = .center
        offline.spacing = 26
        [logo, text, again].forEach(offline.addArrangedSubview)
        offline.isHidden = true
    }

    private func layout() {
        [web, offline, cover, progress, tabBar].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview($0)
        }
        let safe = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            web.topAnchor.constraint(equalTo: safe.topAnchor),
            web.leadingAnchor.constraint(equalTo: safe.leadingAnchor),
            web.trailingAnchor.constraint(equalTo: safe.trailingAnchor),
            web.bottomAnchor.constraint(equalTo: tabBar.topAnchor),
            tabBar.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tabBar.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tabBar.bottomAnchor.constraint(equalTo: safe.bottomAnchor),
            progress.topAnchor.constraint(equalTo: safe.topAnchor),
            progress.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            progress.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            offline.centerYAnchor.constraint(equalTo: safe.centerYAnchor),
            offline.leadingAnchor.constraint(equalTo: safe.leadingAnchor, constant: 32),
            offline.trailingAnchor.constraint(equalTo: safe.trailingAnchor, constant: -32),
            cover.topAnchor.constraint(equalTo: view.topAnchor),
            cover.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            cover.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            cover.trailingAnchor.constraint(equalTo: view.trailingAnchor)
        ])
        view.bringSubviewToFront(cover)
    }

    // MARK: Moving around

    private func load(_ url: URL) {
        wanted = url
        offline.isHidden = true
        web.isHidden = false
        web.load(URLRequest(url: url))
    }

    @objc private func pulled() {
        web.reload()
    }

    private func mark(_ path: String) {
        let index = tabs.firstIndex { tab in
            tab.owns.contains { $0 == "/" ? path == "/" || path.isEmpty : path.hasPrefix($0) }
        }
        tabBar.selectedItem = index.flatMap { tabBar.items?[$0] }
        // pulling down would fight with turning a piece in the mirror
        web.scrollView.refreshControl?.isEnabled = !path.hasPrefix("/try")
        web.scrollView.bounces = !path.hasPrefix("/try")
    }

    private func reveal() {
        guard cover.superview != nil else { return }
        UIView.animate(withDuration: 0.35, animations: { self.cover.alpha = 0 }, completion: { _ in
            self.cover.removeFromSuperview()
        })
    }

    private func failed(_ error: Error) {
        web.scrollView.refreshControl?.endRefreshing()
        let code = (error as NSError).code
        if code == NSURLErrorCancelled || code == 102 { return } // replaced by a new page, or handed to another app
        cover.removeFromSuperview()
        web.isHidden = true
        offline.isHidden = false
    }

    private func tell(_ title: String, _ message: String) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }

    private func openSheet(_ items: [Any]) {
        let sheet = UIActivityViewController(activityItems: items, applicationActivities: nil)
        sheet.popoverPresentationController?.sourceView = view
        sheet.popoverPresentationController?.sourceRect = CGRect(x: view.bounds.midX, y: view.bounds.midY, width: 1, height: 1)
        present(sheet, animated: true)
    }

    private static func image(_ text: Any?) -> UIImage? {
        let head = "data:image/jpeg;base64,"
        guard let text = text as? String, text.hasPrefix(head), text.count < 24_000_000,
              let data = Data(base64Encoded: String(text.dropFirst(head.count))) else { return nil }
        return UIImage(data: data)
    }

    private func save(_ image: UIImage) {
        PHPhotoLibrary.requestAuthorization(for: .addOnly) { [weak self] status in
            guard status == .authorized || status == .limited else {
                DispatchQueue.main.async { self?.tell("Photos are not allowed", "Turn on Photos for Jain Jewellers in Settings, then save again.") }
                return
            }
            PHPhotoLibrary.shared().performChanges({
                PHAssetChangeRequest.creationRequestForAsset(from: image)
            }, completionHandler: { done, _ in
                DispatchQueue.main.async {
                    if done {
                        UINotificationFeedbackGenerator().notificationOccurred(.success)
                        self?.tell("Saved", "Your look is in Photos.")
                    } else {
                        self?.tell("Not saved", "The picture could not be saved. Try again.")
                    }
                }
            })
        }
    }
}

// MARK: - Tab bar

extension ShopViewController: UITabBarDelegate {
    func tabBar(_ tabBar: UITabBar, didSelect item: UITabBarItem) {
        UISelectionFeedbackGenerator().selectionChanged()
        load(Shop.url(tabs[item.tag].path))
    }
}

// MARK: - Messages from the store

extension ShopViewController: WKScriptMessageHandler {
    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        guard message.frameInfo.isMainFrame, message.frameInfo.securityOrigin.host == Shop.host,
              let body = message.body as? [String: Any], let action = body["do"] as? String else { return }
        switch action {
        case "counts":
            let bag = (body["bag"] as? NSNumber)?.intValue ?? 0
            tabBar.items?[3].badgeValue = bag > 0 ? String(bag) : nil
        case "share":
            if let text = body["url"] as? String, let url = URL(string: text), url.host == Shop.host { openSheet([url]) }
        case "save":
            if let image = Self.image(body["data"]) { save(image) }
        case "shareImage":
            if let image = Self.image(body["data"]) { openSheet([image]) }
        default:
            break
        }
    }
}

/// Keeps the web view from holding the screen in memory.
private final class WeakHandler: NSObject, WKScriptMessageHandler {
    weak var target: WKScriptMessageHandler?

    init(_ target: WKScriptMessageHandler) {
        self.target = target
    }

    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        target?.userContentController(controller, didReceive: message)
    }
}

// MARK: - Pages, links and the camera

extension ShopViewController: WKNavigationDelegate, WKUIDelegate {
    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let url = action.request.url, let scheme = url.scheme?.lowercased() else { return decisionHandler(.cancel) }
        if ["about", "blob", "data"].contains(scheme) { return decisionHandler(.allow) }
        if scheme == "https" || scheme == "http" {
            let host = url.host ?? ""
            let inside = host == Shop.host || host == "www.\(Shop.host)" || host.hasSuffix(".razorpay.com")
            let main = action.targetFrame?.isMainFrame ?? true
            if inside || !main { return decisionHandler(.allow) }
        }
        decisionHandler(.cancel)
        UIApplication.shared.open(url) { [weak self] opened in
            if !opened { self?.tell("Nothing to open this", "No app on this iPhone can open that link.") }
        }
    }

    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        if let url = webView.url, url.host == Shop.host { wanted = url }
    }

    func webView(_ webView: WKWebView, didCommit navigation: WKNavigation!) {
        reveal()
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        webView.scrollView.refreshControl?.endRefreshing()
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        failed(error)
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        failed(error)
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        webView.reload()
    }

    /// Links that ask for a new window open in the same one.
    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
                 for action: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        if action.targetFrame == nil { webView.load(action.request) }
        return nil
    }

    /// Only our own store may use the camera. iOS still asks the customer the first time.
    @available(iOS 15.0, *)
    func webView(_ webView: WKWebView, requestMediaCapturePermissionFor origin: WKSecurityOrigin,
                 initiatedByFrame frame: WKFrameInfo, type: WKMediaCaptureType,
                 decisionHandler: @escaping (WKPermissionDecision) -> Void) {
        decisionHandler(origin.host == Shop.host && type == .camera ? .grant : .deny)
    }

    func webView(_ webView: WKWebView, runJavaScriptConfirmPanelWithMessage message: String,
                 initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (Bool) -> Void) {
        let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel) { _ in completionHandler(false) })
        alert.addAction(UIAlertAction(title: "OK", style: .default) { _ in completionHandler(true) })
        present(alert, animated: true)
    }
}
