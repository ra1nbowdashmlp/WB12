import UIKit

/// Корневой экран: главная (нативная) + веб-часть + плавающий таб-бар + анимированный сплеш.
final class RootViewController: UIViewController {

    private let homeVC = HomeViewController()
    private let webVC = WebViewController()
    private let tabBar = FloatingTabBar(items: [
        FloatingTabBar.Item(icon: "🏠", title: "Главная"),
        FloatingTabBar.Item(icon: "🛍️", title: "Каталог"),
        FloatingTabBar.Item(icon: "🛒", title: "Корзина"),
        FloatingTabBar.Item(icon: "❤️", title: "Избранное"),
        FloatingTabBar.Item(icon: "👤", title: "Профиль")
    ])
    private let backButton = UIButton(type: .custom)

    private var currentTab = 0
    private var loadedTab = -1
    private var barHidden = false
    private var lightStatus = true
    private var splash: UIView?
    private var splashStarted = false

    override var preferredStatusBarStyle: UIStatusBarStyle { return lightStatus ? .lightContent : .default }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .white

        embed(webVC)
        embed(homeVC)
        setupTabBar()
        setupBackButton()
        setupSplash()

        homeVC.onOpen = { [weak self] url, tab in self?.open(url, tab: tab) }
        homeVC.onDataCleared = { [weak self] in self?.loadedTab = -1 }
        webVC.onScrollDirection = { [weak self] hide in self?.handleScroll(hide: hide) }
        webVC.onCanGoBackChanged = { [weak self] _ in self?.updateBackButton() }
        tabBar.onSelect = { [weak self] index in self?.tabTapped(index) }
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        if !splashStarted {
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
            tabBar.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            tabBar.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            tabBar.heightAnchor.constraint(equalToConstant: 64),
            tabBar.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -10)
        ])
    }

    private func setupBackButton() {
        backButton.translatesAutoresizingMaskIntoConstraints = false
        backButton.backgroundColor = .white
        backButton.layer.cornerRadius = 23
        backButton.layer.shadowColor = Theme.shadow.cgColor
        backButton.layer.shadowOpacity = 0.25
        backButton.layer.shadowRadius = 12
        backButton.layer.shadowOffset = CGSize(width: 0, height: 5)
        backButton.setTitle("←", for: .normal)
        backButton.setTitleColor(Theme.purple, for: .normal)
        backButton.titleLabel?.font = UIFont.systemFont(ofSize: 22, weight: .bold)
        backButton.addTarget(self, action: #selector(backTapped), for: .touchUpInside)
        backButton.alpha = 0
        backButton.isUserInteractionEnabled = false
        view.addSubview(backButton)
        NSLayoutConstraint.activate([
            backButton.widthAnchor.constraint(equalToConstant: 46),
            backButton.heightAnchor.constraint(equalToConstant: 46),
            backButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 18),
            backButton.bottomAnchor.constraint(equalTo: tabBar.topAnchor, constant: -12)
        ])
    }

    // MARK: - Сплеш

    private var splashLogo: UIImageView?
    private var splashRing: UIView?
    private var splashTitle: UILabel?

    private func setupSplash() {
        let s = GradientView(colors: [Theme.pink, Theme.violet],
                             start: CGPoint(x: 1, y: 0), end: CGPoint(x: 0, y: 1))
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
            self.homeVC.playEntrance()
        })
    }

    // MARK: - Навигация

    private func url(forTab tab: Int) -> URL {
        switch tab {
        case 1: return Theme.homeURL
        case 2: return Theme.cartURL
        case 3: return Theme.favoritesURL
        default: return Theme.profileURL
        }
    }

    /// Открыть конкретный адрес в нужной вкладке (из поиска, чипов, плиток).
    func open(_ url: URL, tab: Int) {
        tabBar.select(tab, animated: true)
        showWeb(tab: tab, url: url, force: true)
    }

    private func tabTapped(_ index: Int) {
        if index == 0 { showHome(); return }
        if index == loadedTab {
            if currentTab == index { webVC.load(url(forTab: index)) } // повторный тап — в корень вкладки
            showWeb(tab: index, url: nil, force: false)
        } else {
            showWeb(tab: index, url: url(forTab: index), force: true)
        }
    }

    private func showWeb(tab: Int, url: URL?, force: Bool) {
        currentTab = tab
        if force, let url = url {
            webVC.load(url)
            loadedTab = tab
        }
        lightStatus = false
        UIView.animate(withDuration: 0.3) { self.setNeedsStatusBarAppearanceUpdate() }
        homeVC.view.isUserInteractionEnabled = false
        UIView.animate(withDuration: 0.35, delay: 0, options: [.curveEaseInOut], animations: {
            self.homeVC.view.alpha = 0
        }, completion: nil)
        tabBar.setHidden(false)
        barHidden = false
        updateBackButton()
    }

    private func showHome() {
        currentTab = 0
        lightStatus = true
        UIView.animate(withDuration: 0.3) { self.setNeedsStatusBarAppearanceUpdate() }
        homeVC.view.isUserInteractionEnabled = true
        UIView.animate(withDuration: 0.35, delay: 0, options: [.curveEaseInOut], animations: {
            self.homeVC.view.alpha = 1
        }, completion: nil)
        tabBar.setHidden(false)
        barHidden = false
        updateBackButton()
    }

    // MARK: - Кнопка «назад» и скролл

    private func handleScroll(hide: Bool) {
        guard currentTab != 0 else { return }
        barHidden = hide
        tabBar.setHidden(hide)
        UIView.animate(withDuration: 0.35, delay: 0, usingSpringWithDamping: 0.85,
                       initialSpringVelocity: 0.2, options: [.beginFromCurrentState], animations: {
            self.backButton.transform = hide ? CGAffineTransform(translationX: 0, y: 76) : .identity
        }, completion: nil)
    }

    private func updateBackButton() {
        let show = webVC.canGoBack && currentTab != 0
        backButton.isUserInteractionEnabled = show
        if show && backButton.alpha < 0.5 {
            backButton.transform = CGAffineTransform(scaleX: 0.3, y: 0.3)
        }
        UIView.animate(withDuration: 0.45, delay: 0, usingSpringWithDamping: 0.6,
                       initialSpringVelocity: 0.8, options: [.beginFromCurrentState], animations: {
            self.backButton.alpha = show ? 1 : 0
            self.backButton.transform = show ? (self.barHidden ? CGAffineTransform(translationX: 0, y: 76) : .identity)
                                             : CGAffineTransform(scaleX: 0.3, y: 0.3)
        }, completion: nil)
    }

    @objc private func backTapped() {
        Haptic.tap()
        webVC.goBack()
    }
}
