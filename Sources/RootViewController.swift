import UIKit

final class NavController: UINavigationController, UIGestureRecognizerDelegate, UINavigationControllerDelegate {
    var onWillShow: ((UIViewController) -> Void)?
    var onDidShow: (() -> Void)?

    override func viewDidLoad() {
        super.viewDidLoad()
        isNavigationBarHidden = true
        delegate = self
        interactivePopGestureRecognizer?.delegate = self
    }

    func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        return viewControllers.count > 1
    }

    func navigationController(_ nc: UINavigationController, willShow vc: UIViewController, animated: Bool) {
        onWillShow?(vc)
    }

    func navigationController(_ nc: UINavigationController, didShow vc: UIViewController, animated: Bool) {
        onDidShow?()
    }
}

/// Корень приложения: вкладки Каталог / Избранное / Корзина (сайт) / Профиль + анимированный сплеш.
final class RootViewController: UIViewController {

    private let startTab: Int
    private let showSplash: Bool

    private let nav = NavController()
    private let homeVC = HomeViewController()
    private let favVC = FavoritesViewController()
    private let profileVC = ProfileViewController()
    private let webVC = WebViewController()
    private let tabBar = AppTabBar(items: [
        AppTabBar.Item(kind: .catalog, title: "Каталог"),
        AppTabBar.Item(kind: .heart, title: "Избранное"),
        AppTabBar.Item(kind: .cart, title: "Корзина"),
        AppTabBar.Item(kind: .profile, title: "Профиль")
    ])
    private let backButton = UIButton(type: .custom)

    private var currentTab = 0
    private var webLoaded = false
    private var barHidden = false
    private var splash: UIView?
    private var splashLogo: UIImageView?
    private var splashRing: UIView?
    private var splashTitle: UILabel?
    private var splashStarted = false

    init(startTab: Int = 0, splash: Bool = true) {
        self.startTab = startTab
        showSplash = splash
        super.init(nibName: nil, bundle: nil)
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override var preferredStatusBarStyle: UIStatusBarStyle {
        if splash != nil { return .lightContent }
        if currentTab == 2 { return .default }
        return nav.topViewController?.preferredStatusBarStyle ?? .default
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        installBackground()

        embed(webVC)
        embed(nav)
        nav.setViewControllers([homeVC], animated: false)

        setupTabBar()
        setupBackButton()

        nav.onWillShow = { [weak self] vc in
            guard let self = self else { return }
            self.tabBar.setHidden(vc is HidesFloatingTabBar)
        }
        nav.onDidShow = { [weak self] in self?.setNeedsStatusBarAppearanceUpdate() }
        webVC.onScrollDirection = { [weak self] hide in self?.handleScroll(hide: hide) }
        webVC.onCanGoBackChanged = { [weak self] _ in self?.updateBackButton() }
        tabBar.onSelect = { [weak self] i in self?.tabTapped(i) }

        if startTab != 0 {
            tabBar.select(startTab, animated: false)
            switchTo(startTab)
        }
        if showSplash { setupSplash() }
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        if showSplash && !splashStarted {
            splashStarted = true
            playSplash()
        }
    }

    // MARK: - Сборка

    private func embed(_ child: UIViewController) {
        addChild(child)
        child.view.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(child.view)
        NSLayoutConstraint.activate([
            child.view.topAnchor.constraint(equalTo: view.topAnchor),
            child.view.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            child.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            child.view.trailingAnchor.constraint(equalTo: view.trailingAnchor)
        ])
        child.didMove(toParent: self)
    }

    private func setupTabBar() {
        view.addSubview(tabBar)
        NSLayoutConstraint.activate([
            tabBar.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tabBar.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tabBar.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            tabBar.heightAnchor.constraint(equalToConstant: 120)
        ])
    }

    private func setupBackButton() {
        backButton.translatesAutoresizingMaskIntoConstraints = false
        backButton.setTitle("←", for: .normal)
        backButton.setTitleColor(Theme.accent, for: .normal)
        backButton.titleLabel?.font = UIFont.systemFont(ofSize: 22, weight: .bold)
        backButton.layer.cornerRadius = 23
        backButton.addSurface(radius: 23, blurry: true)
        backButton.addTarget(self, action: #selector(backTapped), for: .touchUpInside)
        backButton.alpha = 0
        backButton.isUserInteractionEnabled = false
        view.addSubview(backButton)
        NSLayoutConstraint.activate([
            backButton.widthAnchor.constraint(equalToConstant: 46),
            backButton.heightAnchor.constraint(equalToConstant: 46),
            backButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 18),
            backButton.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -86)
        ])
    }

    // MARK: - Сплеш

    private func setupSplash() {
        let s = GradientView(colors: [Theme.pink, Theme.violet], start: CGPoint(x: 1, y: 0), end: CGPoint(x: 0, y: 1))
        s.translatesAutoresizingMaskIntoConstraints = true
        s.frame = view.bounds
        s.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(s)

        let ring = UIView(frame: CGRect(x: 0, y: 0, width: 132, height: 132))
        ring.center = CGPoint(x: view.bounds.midX, y: view.bounds.midY - 20)
        ring.layer.cornerRadius = 30
        ring.layer.borderColor = UIColor.white.cgColor
        ring.layer.borderWidth = 3
        ring.alpha = 0
        ring.autoresizingMask = [.flexibleTopMargin, .flexibleBottomMargin, .flexibleLeftMargin, .flexibleRightMargin]
        s.addSubview(ring)

        let logo = UIImageView(image: UIImage(named: "Logo"))
        logo.frame = CGRect(x: 0, y: 0, width: 132, height: 132)
        logo.center = ring.center
        logo.autoresizingMask = ring.autoresizingMask
        logo.layer.shadowColor = UIColor.black.cgColor
        logo.layer.shadowOpacity = 0.3
        logo.layer.shadowRadius = 24
        logo.layer.shadowOffset = CGSize(width: 0, height: 12)
        logo.alpha = 0
        logo.transform = CGAffineTransform(scaleX: 0.2, y: 0.2).rotated(by: -0.5)
        s.addSubview(logo)

        let title = UILabel()
        title.text = "WB Client"
        title.font = UIFont.systemFont(ofSize: 26, weight: .heavy)
        title.textColor = .white
        title.textAlignment = .center
        title.frame = CGRect(x: 0, y: logo.frame.maxY + 28, width: view.bounds.width, height: 34)
        title.autoresizingMask = [.flexibleWidth, .flexibleTopMargin, .flexibleBottomMargin]
        title.alpha = 0
        title.transform = CGAffineTransform(translationX: 0, y: 16)
        s.addSubview(title)

        splash = s
        splashLogo = logo
        splashRing = ring
        splashTitle = title
    }

    private func playSplash() {
        guard let s = splash, let logo = splashLogo, let ring = splashRing, let title = splashTitle else { return }

        UIView.animate(withDuration: 0.9, delay: 0.1, usingSpringWithDamping: 0.55,
                       initialSpringVelocity: 0.8, options: [], animations: {
            logo.alpha = 1
            logo.transform = .identity
        }, completion: nil)
        UIView.animate(withDuration: 0.6, delay: 0.5, options: [.curveEaseOut], animations: {
            title.alpha = 1
            title.transform = .identity
        }, completion: nil)
        ring.alpha = 0.7
        UIView.animate(withDuration: 1.1, delay: 0.6, options: [.curveEaseOut, .repeat], animations: {
            ring.transform = CGAffineTransform(scaleX: 2.6, y: 2.6)
            ring.alpha = 0
        }, completion: nil)
        UIView.animate(withDuration: 0.55, delay: 2.0, options: [.curveEaseIn], animations: {
            s.alpha = 0
            logo.transform = CGAffineTransform(scaleX: 1.25, y: 1.25)
        }, completion: { _ in
            ring.layer.removeAllAnimations()
            s.removeFromSuperview()
            self.splash = nil
            self.setNeedsStatusBarAppearanceUpdate()
            self.homeVC.playEntrance()
        })
    }

    // MARK: - Вкладки

    private func rootFor(_ tab: Int) -> UIViewController {
        switch tab {
        case 1: return favVC
        case 3: return profileVC
        default: return homeVC
        }
    }

    private func tabTapped(_ i: Int) {
        if i == currentTab {
            if i == 2 { webVC.load(Theme.cartURL) } else { nav.popToRootViewController(animated: true) }
            return
        }
        switchTo(i)
    }

    private func switchTo(_ i: Int) {
        currentTab = i
        if i == 2 {
            if !webLoaded {
                webLoaded = true
                webVC.load(Theme.cartURL)
            }
            nav.view.isUserInteractionEnabled = false
            UIView.animate(withDuration: 0.3) { self.nav.view.alpha = 0 }
        } else {
            nav.setViewControllers([rootFor(i)], animated: false)
            nav.view.isUserInteractionEnabled = true
            UIView.animate(withDuration: 0.3) { self.nav.view.alpha = 1 }
        }
        tabBar.setHidden(false)
        barHidden = false
        UIView.animate(withDuration: 0.3) { self.setNeedsStatusBarAppearanceUpdate() }
        updateBackButton()
    }

    // MARK: - Кнопка «назад» (для сайта) и скролл

    private func handleScroll(hide: Bool) {
        guard currentTab == 2 else { return }
        barHidden = hide
        tabBar.setHidden(hide)
        UIView.animate(withDuration: 0.35, delay: 0, usingSpringWithDamping: 0.85,
                       initialSpringVelocity: 0.2, options: [.beginFromCurrentState], animations: {
            self.backButton.transform = hide ? CGAffineTransform(translationX: 0, y: 90) : .identity
        }, completion: nil)
    }

    private func updateBackButton() {
        let show = webVC.canGoBack && currentTab == 2
        backButton.isUserInteractionEnabled = show
        if show && backButton.alpha < 0.5 {
            backButton.transform = CGAffineTransform(scaleX: 0.3, y: 0.3)
        }
        UIView.animate(withDuration: 0.45, delay: 0, usingSpringWithDamping: 0.6,
                       initialSpringVelocity: 0.8, options: [.beginFromCurrentState], animations: {
            self.backButton.alpha = show ? 1 : 0
            self.backButton.transform = show ? (self.barHidden ? CGAffineTransform(translationX: 0, y: 90) : .identity)
                                             : CGAffineTransform(scaleX: 0.3, y: 0.3)
        }, completion: nil)
    }

    @objc private func backTapped() {
        Haptic.tap()
        webVC.goBack()
    }
}
