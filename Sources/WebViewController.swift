import UIKit
import WebKit

/// Веб-часть: WKWebView + прогресс, скелетон загрузки, pull-to-refresh, экран ошибки.
final class WebViewController: UIViewController, WKNavigationDelegate, WKUIDelegate {

    var onScrollDirection: ((Bool) -> Void)?   // true — прятать таб-бар
    var onCanGoBackChanged: ((Bool) -> Void)?
    var canGoBack: Bool { return webView.canGoBack }
    var bottomInset: CGFloat = 100

    private let webView: WKWebView
    private let progressBar = GradientProgressBar()
    private let skeleton = SkeletonView()
    private let errorView = UIView()
    private let errorLabel = UILabel()
    private let refresh = UIRefreshControl()

    private var observers: [NSKeyValueObservation] = []
    private var trustedHosts = Set<String>()
    private var lastFailedURL: URL?
    private var lastOffset: CGFloat = 0
    private var skeletonToken = 0

    init() {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default()
        webView = WKWebView(frame: .zero, configuration: config)
        super.init(nibName: nil, bundle: nil)
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .white
        buildUI()

        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.allowsBackForwardNavigationGestures = true

        refresh.tintColor = Theme.purple
        refresh.addTarget(self, action: #selector(pulled), for: .valueChanged)
        webView.scrollView.refreshControl = refresh
        webView.scrollView.contentInset.bottom = bottomInset
        webView.scrollView.scrollIndicatorInsets.bottom = bottomInset

        observers = [
            webView.observe(\.estimatedProgress) { [weak self] w, _ in
                self?.progressBar.setProgress(CGFloat(w.estimatedProgress))
            },
            webView.observe(\.canGoBack) { [weak self] w, _ in
                self?.onCanGoBackChanged?(w.canGoBack)
            },
            webView.scrollView.observe(\.contentOffset) { [weak self] sv, _ in
                guard let self = self else { return }
                let y = sv.contentOffset.y
                let delta = y - self.lastOffset
                if y <= 0 {
                    self.onScrollDirection?(false)
                } else if delta > 10 && y > 60 {
                    self.onScrollDirection?(true)
                } else if delta < -10 {
                    self.onScrollDirection?(false)
                }
                self.lastOffset = y
            }
        ]
    }

    // MARK: - Публичное API

    func load(_ url: URL) {
        errorView.isHidden = true
        showSkeleton()
        webView.load(URLRequest(url: url))
    }

    func goBack() { webView.goBack() }

    func reloadPage() {
        if webView.url != nil { webView.reload() } else if let u = lastFailedURL { load(u) }
    }

    // MARK: - UI

    private func buildUI() {
        webView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(webView)

        skeleton.translatesAutoresizingMaskIntoConstraints = false
        skeleton.isHidden = true
        skeleton.alpha = 0
        view.addSubview(skeleton)

        errorView.translatesAutoresizingMaskIntoConstraints = false
        errorView.backgroundColor = Theme.background
        errorView.isHidden = true
        view.addSubview(errorView)

        view.addSubview(progressBar)

        let emoji = UILabel()
        emoji.text = "😕"
        emoji.font = UIFont.systemFont(ofSize: 60)
        let title = UILabel()
        title.text = "Не удалось открыть страницу"
        title.font = UIFont.systemFont(ofSize: 20, weight: .bold)
        title.textColor = Theme.textPrimary
        title.textAlignment = .center
        title.numberOfLines = 0
        errorLabel.font = UIFont.systemFont(ofSize: 14)
        errorLabel.textColor = Theme.textSecondary
        errorLabel.textAlignment = .center
        errorLabel.numberOfLines = 0

        let retry = UIButton(type: .custom)
        retry.setTitle("Повторить", for: .normal)
        retry.setTitleColor(.white, for: .normal)
        retry.titleLabel?.font = UIFont.systemFont(ofSize: 17, weight: .semibold)
        retry.contentEdgeInsets = UIEdgeInsets(top: 14, left: 40, bottom: 14, right: 40)
        retry.layer.cornerRadius = 25
        retry.clipsToBounds = true
        retry.backgroundColor = Theme.purple
        retry.addTarget(self, action: #selector(retryTapped), for: .touchUpInside)

        let errStack = UIStackView(arrangedSubviews: [emoji, title, errorLabel, retry])
        errStack.translatesAutoresizingMaskIntoConstraints = false
        errStack.axis = .vertical
        errStack.alignment = .center
        errStack.spacing = 12
        errStack.setCustomSpacing(24, after: errorLabel)
        errorView.addSubview(errStack)

        let safe = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            webView.topAnchor.constraint(equalTo: safe.topAnchor),
            webView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            webView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            webView.trailingAnchor.constraint(equalTo: view.trailingAnchor),

            skeleton.topAnchor.constraint(equalTo: webView.topAnchor),
            skeleton.bottomAnchor.constraint(equalTo: webView.bottomAnchor),
            skeleton.leadingAnchor.constraint(equalTo: webView.leadingAnchor),
            skeleton.trailingAnchor.constraint(equalTo: webView.trailingAnchor),

            errorView.topAnchor.constraint(equalTo: webView.topAnchor),
            errorView.bottomAnchor.constraint(equalTo: webView.bottomAnchor),
            errorView.leadingAnchor.constraint(equalTo: webView.leadingAnchor),
            errorView.trailingAnchor.constraint(equalTo: webView.trailingAnchor),
            errStack.centerXAnchor.constraint(equalTo: errorView.centerXAnchor),
            errStack.centerYAnchor.constraint(equalTo: errorView.centerYAnchor, constant: -40),
            errStack.leadingAnchor.constraint(greaterThanOrEqualTo: errorView.leadingAnchor, constant: 28),
            errStack.trailingAnchor.constraint(lessThanOrEqualTo: errorView.trailingAnchor, constant: -28),

            progressBar.topAnchor.constraint(equalTo: safe.topAnchor),
            progressBar.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            progressBar.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            progressBar.heightAnchor.constraint(equalToConstant: 3)
        ])
    }

    // MARK: - Скелетон

    private func showSkeleton() {
        skeletonToken += 1
        let token = skeletonToken
        skeleton.isHidden = false
        UIView.animate(withDuration: 0.2) { self.skeleton.alpha = 1 }
        // Страховка: не держим скелетон дольше 10 секунд
        DispatchQueue.main.asyncAfter(deadline: .now() + 10) { [weak self] in
            if self?.skeletonToken == token { self?.hideSkeleton() }
        }
    }

    private func hideSkeleton() {
        UIView.animate(withDuration: 0.4, animations: {
            self.skeleton.alpha = 0
        }, completion: { _ in
            if self.skeleton.alpha == 0 { self.skeleton.isHidden = true }
        })
    }

    // MARK: - Кнопки

    @objc private func pulled() {
        Haptic.tap()
        if webView.url != nil { webView.reload() } else { refresh.endRefreshing() }
    }

    @objc private func retryTapped() {
        guard let url = lastFailedURL ?? webView.url else { return }
        load(url)
    }

    // MARK: - WKNavigationDelegate

    func webView(_ webView: WKWebView,
                 decidePolicyFor navigationAction: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let url = navigationAction.request.url else { decisionHandler(.allow); return }
        let scheme = url.scheme?.lowercased() ?? ""
        if ["http", "https", "about", "blob", "data"].contains(scheme) {
            decisionHandler(.allow)
        } else {
            if scheme == "tel" || scheme == "mailto" {
                UIApplication.shared.open(url, options: [:], completionHandler: nil)
            }
            decisionHandler(.cancel)
        }
    }

    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        errorView.isHidden = true
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        hideSkeleton()
        refresh.endRefreshing()
        if let u = webView.url, u.scheme?.hasPrefix("http") == true {
            UserDefaults.standard.set(u.absoluteString, forKey: Theme.lastURLKey)
        }
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        handle(error)
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        handle(error)
    }

    private func handle(_ error: Error) {
        refresh.endRefreshing()
        let ns = error as NSError
        if ns.domain == NSURLErrorDomain && ns.code == NSURLErrorCancelled { return }
        if ns.domain == "WebKitErrorDomain" && ns.code == 102 { return }

        hideSkeleton()
        let failing = ns.userInfo[NSURLErrorFailingURLErrorKey] as? URL
        let certCodes = [NSURLErrorSecureConnectionFailed,
                         NSURLErrorServerCertificateHasBadDate,
                         NSURLErrorServerCertificateUntrusted,
                         NSURLErrorServerCertificateHasUnknownRoot,
                         NSURLErrorServerCertificateNotYetValid]
        if ns.domain == NSURLErrorDomain, certCodes.contains(ns.code),
           let url = failing, let host = url.host, !trustedHosts.contains(host) {
            askToTrust(host: host, url: url, message: ns.localizedDescription)
            return
        }
        showError(ns.localizedDescription, url: failing)
    }

    private func showError(_ text: String, url: URL?) {
        lastFailedURL = url
        errorLabel.text = text
        errorView.alpha = 0
        errorView.isHidden = false
        UIView.animate(withDuration: 0.3) { self.errorView.alpha = 1 }
    }

    /// На старых iOS нет части корневых сертификатов. Пользователь может явно
    /// разрешить подключение к конкретному сайту (только на время работы приложения).
    private func askToTrust(host: String, url: URL, message: String) {
        let alert = UIAlertController(
            title: "Сертификат сайта не распознан",
            message: "Устройство не доверяет сертификату \(host). На старых версиях iOS это частая ситуация. Продолжить только для этого сайта?",
            preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Отмена", style: .cancel) { [weak self] _ in
            self?.showError(message, url: url)
        })
        alert.addAction(UIAlertAction(title: "Продолжить", style: .destructive) { [weak self] _ in
            self?.trustedHosts.insert(host)
            self?.load(url)
        })
        present(alert, animated: true)
    }

    func webView(_ webView: WKWebView,
                 didReceive challenge: URLAuthenticationChallenge,
                 completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) {
        let space = challenge.protectionSpace
        if space.authenticationMethod == NSURLAuthenticationMethodServerTrust,
           let trust = space.serverTrust, trustedHosts.contains(space.host) {
            completionHandler(.useCredential, URLCredential(trust: trust))
        } else {
            completionHandler(.performDefaultHandling, nil)
        }
    }

    // MARK: - WKUIDelegate

    func webView(_ webView: WKWebView,
                 createWebViewWith configuration: WKWebViewConfiguration,
                 for navigationAction: WKNavigationAction,
                 windowFeatures: WKWindowFeatures) -> WKWebView? {
        if navigationAction.targetFrame == nil || navigationAction.targetFrame?.isMainFrame == false {
            webView.load(navigationAction.request)
        }
        return nil
    }

    func webView(_ webView: WKWebView, runJavaScriptAlertPanelWithMessage message: String,
                 initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping () -> Void) {
        let a = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        a.addAction(UIAlertAction(title: "OK", style: .default) { _ in completionHandler() })
        present(a, animated: true)
    }

    func webView(_ webView: WKWebView, runJavaScriptConfirmPanelWithMessage message: String,
                 initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (Bool) -> Void) {
        let a = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        a.addAction(UIAlertAction(title: "Отмена", style: .cancel) { _ in completionHandler(false) })
        a.addAction(UIAlertAction(title: "OK", style: .default) { _ in completionHandler(true) })
        present(a, animated: true)
    }
}
