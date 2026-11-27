import UIKit
import WebKit

/// Нативная главная: анимированная шапка, поиск, популярное, недавние запросы, плитки.
final class HomeViewController: UIViewController, UITextFieldDelegate {

    var onOpen: ((URL, Int) -> Void)?
    var onDataCleared: (() -> Void)?

    private let scroll = UIScrollView()
    private let greetingLabel = UILabel()
    private let searchBar = UIView()
    private let searchField = UITextField()
    private let recentsStack = UIStackView()
    private let recentsSection = UIStackView()
    private var continueCard: CardView!
    private var animatedViews: [UIView] = []
    private var floaters: [UIView] = []
    private var played = false

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = Theme.background
        buildUI()
        // Начальное состояние для входной анимации
        for v in animatedViews {
            v.alpha = 0
            v.transform = CGAffineTransform(translationX: 0, y: 30)
        }
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        greetingLabel.text = greetingText()
        reloadRecents()
        continueCard.isHidden = savedURL() == nil
    }

    // MARK: - Анимации

    func playEntrance() {
        guard !played else { return }
        played = true
        for (i, v) in animatedViews.enumerated() {
            UIView.animate(withDuration: 0.75, delay: 0.06 * Double(i),
                           usingSpringWithDamping: 0.78, initialSpringVelocity: 0.4,
                           options: [], animations: {
                v.alpha = 1
                v.transform = .identity
            }, completion: nil)
        }
        let shifts: [(CGFloat, CGFloat, TimeInterval)] = [(-16, 22, 4.5), (14, -18, 5.5), (-10, -14, 3.8)]
        for (i, f) in floaters.enumerated() where i < shifts.count {
            let s = shifts[i]
            UIView.animate(withDuration: s.2, delay: 0,
                           options: [.autoreverse, .repeat, .curveEaseInOut, .allowUserInteraction], animations: {
                f.transform = CGAffineTransform(translationX: s.0, y: s.1)
            }, completion: nil)
        }
    }

    // MARK: - Сборка UI

    private func buildUI() {
        scroll.translatesAutoresizingMaskIntoConstraints = false
        scroll.alwaysBounceVertical = true
        scroll.showsVerticalScrollIndicator = false
        scroll.keyboardDismissMode = .onDrag
        if #available(iOS 11.0, *) { scroll.contentInsetAdjustmentBehavior = .never }
        view.addSubview(scroll)

        let content = UIView()
        content.translatesAutoresizingMaskIntoConstraints = false
        scroll.addSubview(content)

        // --- Шапка
        let header = GradientView(colors: [Theme.pink, Theme.violet],
                                  start: CGPoint(x: 1, y: 0), end: CGPoint(x: 0, y: 1))
        header.clipsToBounds = true
        header.startBreathing(to: [Theme.purple, Theme.violet])
        content.addSubview(header)

        let sizes: [CGFloat] = [210, 120, 70]
        for s in sizes {
            let c = UIView()
            c.translatesAutoresizingMaskIntoConstraints = false
            c.backgroundColor = UIColor.white.withAlphaComponent(s > 100 ? 0.11 : 0.14)
            c.layer.cornerRadius = s / 2
            header.addSubview(c)
            c.widthAnchor.constraint(equalToConstant: s).isActive = true
            c.heightAnchor.constraint(equalToConstant: s).isActive = true
            floaters.append(c)
        }
        NSLayoutConstraint.activate([
            floaters[0].trailingAnchor.constraint(equalTo: header.trailingAnchor, constant: 70),
            floaters[0].topAnchor.constraint(equalTo: header.topAnchor, constant: -30),
            floaters[1].trailingAnchor.constraint(equalTo: header.trailingAnchor, constant: -50),
            floaters[1].bottomAnchor.constraint(equalTo: header.bottomAnchor, constant: -50),
            floaters[2].leadingAnchor.constraint(equalTo: header.leadingAnchor, constant: 30),
            floaters[2].bottomAnchor.constraint(equalTo: header.bottomAnchor, constant: -70)
        ])

        greetingLabel.translatesAutoresizingMaskIntoConstraints = false
        greetingLabel.font = UIFont.systemFont(ofSize: 15, weight: .semibold)
        greetingLabel.textColor = UIColor.white.withAlphaComponent(0.9)

        let titleLabel = UILabel()
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.text = "Найдётся\nвсё"
        titleLabel.numberOfLines = 2
        titleLabel.font = UIFont.systemFont(ofSize: 40, weight: .heavy)
        titleLabel.textColor = .white

        let subLabel = UILabel()
        subLabel.translatesAutoresizingMaskIntoConstraints = false
        subLabel.text = "Ищи, сравнивай, заказывай"
        subLabel.font = UIFont.systemFont(ofSize: 14)
        subLabel.textColor = UIColor.white.withAlphaComponent(0.85)

        [greetingLabel, titleLabel, subLabel].forEach { header.addSubview($0) }
        animatedViews.append(contentsOf: [greetingLabel, titleLabel, subLabel])

        // --- Поиск
        buildSearchBar()

        // --- Секции
        let popular = sectionStack(title: "Популярное",
                                   body: chipScroller(for: popularChips()))

        recentsSection.axis = .vertical
        recentsSection.spacing = 10
        let recentsTitle = sectionTitle("Вы искали")
        recentsStack.axis = .horizontal
        recentsStack.spacing = 10
        recentsSection.addArrangedSubview(recentsTitle)
        recentsSection.addArrangedSubview(chipScroller(wrapping: recentsStack))

        let tilesTitle = sectionTitle("Быстрый доступ")
        let tile1 = tile("🛒", "Корзина", "Ваши товары", tab: 2, url: Theme.cartURL)
        let tile2 = tile("❤️", "Избранное", "Сохранённое", tab: 3, url: Theme.favoritesURL)
        let tile3 = tile("📦", "Заказы", "Статус доставки", tab: 4, url: Theme.ordersURL)
        let tile4 = tile("👤", "Профиль", "Аккаунт", tab: 4, url: Theme.profileURL)
        let row1 = tileRow(tile1, tile2)
        let row2 = tileRow(tile3, tile4)

        continueCard = CardView(icon: "🛍️", title: "Продолжить покупки",
                                subtitle: "Вернуться на последнюю страницу", filled: true)
        continueCard.onTap = { [weak self] in
            if let u = self?.savedURL() { self?.onOpen?(u, 1) }
        }

        let clearCard = CardView(icon: "🧹", title: "Выйти из аккаунта",
                                 subtitle: "Очистить вход, cookies и данные сайта")
        clearCard.onTap = { [weak self] in self?.confirmClear() }

        let stack = UIStackView(arrangedSubviews: [searchBar, popular, recentsSection,
                                                   tilesTitle, row1, row2, continueCard, clearCard])
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.axis = .vertical
        stack.spacing = 14
        stack.setCustomSpacing(24, after: searchBar)
        stack.setCustomSpacing(24, after: popular)
        stack.setCustomSpacing(24, after: recentsSection)
        stack.setCustomSpacing(10, after: tilesTitle)
        stack.setCustomSpacing(24, after: row2)
        content.addSubview(stack)

        animatedViews.append(contentsOf: [searchBar, popular, recentsSection, tilesTitle, row1, row2, continueCard, clearCard])

        NSLayoutConstraint.activate([
            scroll.topAnchor.constraint(equalTo: view.topAnchor),
            scroll.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            scroll.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: view.trailingAnchor),

            content.topAnchor.constraint(equalTo: scroll.topAnchor),
            content.bottomAnchor.constraint(equalTo: scroll.bottomAnchor),
            content.leadingAnchor.constraint(equalTo: scroll.leadingAnchor),
            content.trailingAnchor.constraint(equalTo: scroll.trailingAnchor),
            content.widthAnchor.constraint(equalTo: scroll.widthAnchor),

            header.topAnchor.constraint(equalTo: content.topAnchor),
            header.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            header.trailingAnchor.constraint(equalTo: content.trailingAnchor),

            greetingLabel.topAnchor.constraint(equalTo: header.topAnchor, constant: 66),
            greetingLabel.leadingAnchor.constraint(equalTo: header.leadingAnchor, constant: 24),
            titleLabel.topAnchor.constraint(equalTo: greetingLabel.bottomAnchor, constant: 6),
            titleLabel.leadingAnchor.constraint(equalTo: header.leadingAnchor, constant: 24),
            subLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 8),
            subLabel.leadingAnchor.constraint(equalTo: header.leadingAnchor, constant: 24),
            header.bottomAnchor.constraint(equalTo: subLabel.bottomAnchor, constant: 78),

            stack.topAnchor.constraint(equalTo: header.bottomAnchor, constant: -30),
            stack.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 20),
            stack.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -20),
            stack.bottomAnchor.constraint(equalTo: content.bottomAnchor, constant: -130)
        ])
    }

    private func buildSearchBar() {
        searchBar.translatesAutoresizingMaskIntoConstraints = false
        searchBar.backgroundColor = .white
        searchBar.layer.cornerRadius = 28
        searchBar.layer.shadowColor = Theme.shadow.cgColor
        searchBar.layer.shadowOpacity = 0.22
        searchBar.layer.shadowRadius = 18
        searchBar.layer.shadowOffset = CGSize(width: 0, height: 8)

        let glass = UILabel()
        glass.translatesAutoresizingMaskIntoConstraints = false
        glass.text = "🔍"
        glass.font = UIFont.systemFont(ofSize: 18)

        searchField.translatesAutoresizingMaskIntoConstraints = false
        searchField.placeholder = "Что ищем?"
        searchField.font = UIFont.systemFont(ofSize: 17)
        searchField.textColor = Theme.textPrimary
        searchField.returnKeyType = .search
        searchField.clearButtonMode = .whileEditing
        searchField.delegate = self

        let go = UIButton(type: .custom)
        go.translatesAutoresizingMaskIntoConstraints = false
        go.layer.cornerRadius = 20
        go.clipsToBounds = true
        let goBg = GradientView(colors: [Theme.pink, Theme.violet],
                                start: CGPoint(x: 1, y: 0), end: CGPoint(x: 0, y: 1))
        goBg.isUserInteractionEnabled = false
        go.addSubview(goBg)
        go.setTitle("→", for: .normal)
        go.setTitleColor(.white, for: .normal)
        go.titleLabel?.font = UIFont.systemFont(ofSize: 20, weight: .bold)
        go.addTarget(self, action: #selector(submitSearch), for: .touchUpInside)
        NSLayoutConstraint.activate([
            goBg.topAnchor.constraint(equalTo: go.topAnchor),
            goBg.bottomAnchor.constraint(equalTo: go.bottomAnchor),
            goBg.leadingAnchor.constraint(equalTo: go.leadingAnchor),
            goBg.trailingAnchor.constraint(equalTo: go.trailingAnchor)
        ])
        go.bringSubviewToFront(go.titleLabel!)

        [glass, searchField, go].forEach { searchBar.addSubview($0) }
        NSLayoutConstraint.activate([
            searchBar.heightAnchor.constraint(equalToConstant: 56),
            glass.leadingAnchor.constraint(equalTo: searchBar.leadingAnchor, constant: 18),
            glass.centerYAnchor.constraint(equalTo: searchBar.centerYAnchor),
            go.trailingAnchor.constraint(equalTo: searchBar.trailingAnchor, constant: -8),
            go.centerYAnchor.constraint(equalTo: searchBar.centerYAnchor),
            go.widthAnchor.constraint(equalToConstant: 40),
            go.heightAnchor.constraint(equalToConstant: 40),
            searchField.leadingAnchor.constraint(equalTo: glass.trailingAnchor, constant: 10),
            searchField.trailingAnchor.constraint(equalTo: go.leadingAnchor, constant: -6),
            searchField.centerYAnchor.constraint(equalTo: searchBar.centerYAnchor)
        ])
    }

    // MARK: - Помощники для секций

    private func sectionTitle(_ text: String) -> UILabel {
        let l = UILabel()
        l.text = text
        l.font = UIFont.systemFont(ofSize: 20, weight: .bold)
        l.textColor = Theme.textPrimary
        return l
    }

    private func sectionStack(title: String, body: UIView) -> UIStackView {
        let s = UIStackView(arrangedSubviews: [sectionTitle(title), body])
        s.axis = .vertical
        s.spacing = 10
        return s
    }

    private func popularChips() -> UIStackView {
        let items: [(String, String)] = [
            ("👗  Платья", "платья"), ("👟  Кроссовки", "кроссовки"), ("📱  Смартфоны", "смартфон"),
            ("🎧  Наушники", "наушники"), ("🏠  Для дома", "для дома"), ("💄  Косметика", "косметика"),
            ("🧸  Игрушки", "игрушки"), ("⌚️  Часы", "часы"), ("🎒  Рюкзаки", "рюкзак"), ("🧥  Куртки", "куртка")
        ]
        let stack = UIStackView()
        stack.axis = .horizontal
        stack.spacing = 10
        for (text, q) in items {
            let chip = ChipControl(text: text, query: q)
            chip.onTap = { [weak self] query in self?.onOpen?(Theme.searchURL(query), 1) }
            stack.addArrangedSubview(chip)
        }
        return stack
    }

    private func chipScroller(for stack: UIStackView) -> UIView { return chipScroller(wrapping: stack) }

    /// Горизонтальная лента чипов, выходящая за поля до краёв экрана.
    private func chipScroller(wrapping stack: UIStackView) -> UIView {
        let container = UIView()
        container.translatesAutoresizingMaskIntoConstraints = false
        let sv = UIScrollView()
        sv.translatesAutoresizingMaskIntoConstraints = false
        sv.showsHorizontalScrollIndicator = false
        sv.alwaysBounceHorizontal = true
        container.addSubview(sv)
        stack.translatesAutoresizingMaskIntoConstraints = false
        sv.addSubview(stack)
        NSLayoutConstraint.activate([
            container.heightAnchor.constraint(equalToConstant: 54),
            sv.topAnchor.constraint(equalTo: container.topAnchor),
            sv.bottomAnchor.constraint(equalTo: container.bottomAnchor),
            sv.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: -20),
            sv.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: 20),
            stack.topAnchor.constraint(equalTo: sv.topAnchor, constant: 5),
            stack.bottomAnchor.constraint(equalTo: sv.bottomAnchor, constant: -9),
            stack.leadingAnchor.constraint(equalTo: sv.leadingAnchor, constant: 20),
            stack.trailingAnchor.constraint(equalTo: sv.trailingAnchor, constant: -20)
        ])
        return container
    }

    private func tile(_ icon: String, _ title: String, _ subtitle: String, tab: Int, url: URL) -> TileView {
        let t = TileView(icon: icon, title: title, subtitle: subtitle)
        t.onTap = { [weak self] in self?.onOpen?(url, tab) }
        return t
    }

    private func tileRow(_ a: UIView, _ b: UIView) -> UIStackView {
        let s = UIStackView(arrangedSubviews: [a, b])
        s.axis = .horizontal
        s.distribution = .fillEqually
        s.spacing = 14
        return s
    }

    // MARK: - Недавние запросы

    private func loadRecents() -> [String] {
        return UserDefaults.standard.stringArray(forKey: Theme.recentsKey) ?? []
    }

    private func saveRecent(_ q: String) {
        var r = loadRecents().filter { $0.lowercased() != q.lowercased() }
        r.insert(q, at: 0)
        UserDefaults.standard.set(Array(r.prefix(10)), forKey: Theme.recentsKey)
    }

    private func reloadRecents() {
        recentsStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        let r = loadRecents()
        recentsSection.isHidden = r.isEmpty
        for q in r {
            let chip = ChipControl(text: "🕘  " + q, query: q, tinted: true)
            chip.onTap = { [weak self] query in self?.onOpen?(Theme.searchURL(query), 1) }
            recentsStack.addArrangedSubview(chip)
        }
        if !r.isEmpty {
            let clear = ChipControl(text: "Очистить ✕", query: "", tinted: true)
            clear.onTap = { [weak self] _ in
                UserDefaults.standard.removeObject(forKey: Theme.recentsKey)
                self?.reloadRecents()
            }
            recentsStack.addArrangedSubview(clear)
        }
    }

    // MARK: - Действия

    @objc private func submitSearch() {
        let q = (searchField.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else {
            let shake = CAKeyframeAnimation(keyPath: "transform.translation.x")
            shake.values = [0, -9, 9, -6, 6, 0]
            shake.duration = 0.35
            searchBar.layer.add(shake, forKey: "shake")
            Haptic.tap(.medium)
            return
        }
        searchField.resignFirstResponder()
        searchField.text = ""
        saveRecent(q)
        reloadRecents()
        Haptic.tap()
        onOpen?(Theme.searchURL(q), 1)
    }

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        submitSearch()
        return true
    }

    private func greetingText() -> String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5..<12: return "Доброе утро ☀️"
        case 12..<18: return "Добрый день 👋"
        case 18..<23: return "Добрый вечер 🌆"
        default: return "Не спится? 🌙"
        }
    }

    private func savedURL() -> URL? {
        guard let s = UserDefaults.standard.string(forKey: Theme.lastURLKey) else { return nil }
        return URL(string: s)
    }

    private func confirmClear() {
        let alert = UIAlertController(title: "Выйти из аккаунта?",
                                      message: "Будут удалены сохранённый вход, cookies и данные сайта.",
                                      preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Отмена", style: .cancel))
        alert.addAction(UIAlertAction(title: "Выйти", style: .destructive) { [weak self] _ in
            let types = WKWebsiteDataStore.allWebsiteDataTypes()
            WKWebsiteDataStore.default().removeData(ofTypes: types,
                                                    modifiedSince: Date(timeIntervalSince1970: 0)) {
                UserDefaults.standard.removeObject(forKey: Theme.lastURLKey)
                DispatchQueue.main.async {
                    self?.continueCard.isHidden = true
                    self?.onDataCleared?()
                    let done = UIAlertController(title: "Готово", message: "Данные очищены.", preferredStyle: .alert)
                    done.addAction(UIAlertAction(title: "OK", style: .default))
                    self?.present(done, animated: true)
                }
            }
        })
        present(alert, animated: true)
    }
}
