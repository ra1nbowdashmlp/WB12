import UIKit

/// Каталог: шапка, поиск, популярные запросы, недавние запросы и ленты товаров.
final class HomeViewController: UIViewController, UITextFieldDelegate {

    private final class RowSection {
        let title: String
        let query: String
        let view = ProductRowView()
        var loaded = false
        init(title: String, query: String) {
            self.title = title
            self.query = query
        }
    }

    private let scroll = UIScrollView()
    private let greetingLabel = UILabel()
    private let searchBar = UIView()
    private let searchField = UITextField()
    private let recentsStack = UIStackView()
    private let recentsSection = UIStackView()
    private var sections: [RowSection] = []
    private var animatedViews: [UIView] = []
    private var floaters: [UIView] = []
    private var played = false
    private var rowsStarted = false

    override var preferredStatusBarStyle: UIStatusBarStyle { return .lightContent }

    override func viewDidLoad() {
        super.viewDidLoad()
        installBackground()
        buildUI()
        for v in animatedViews {
            v.alpha = 0
            v.transform = CGAffineTransform(translationX: 0, y: 30)
        }
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        greetingLabel.text = greetingText()
        reloadRecents()
        if !rowsStarted {
            rowsStarted = true
            loadRows(from: 0)
        }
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

        // Шапка
        let header = GradientView(colors: Theme.headerColors, start: CGPoint(x: 1, y: 0), end: CGPoint(x: 0, y: 1))
        header.clipsToBounds = true
        header.layer.cornerRadius = 32
        if #available(iOS 11.0, *) { header.layer.maskedCorners = [.layerMinXMaxYCorner, .layerMaxXMaxYCorner] }
        if Theme.style != .skeuo {
            header.startBreathing(to: [Theme.violet, Theme.headerColors[0]])
        }
        content.addSubview(header)

        for s in [210, 120, 70] as [CGFloat] {
            let c = UIView()
            c.translatesAutoresizingMaskIntoConstraints = false
            c.backgroundColor = UIColor.white.withAlphaComponent(s > 100 ? 0.10 : 0.13)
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
        if Theme.style == .skeuo {
            titleLabel.shadowColor = rgb(0, 0, 0, 0.45)
            titleLabel.shadowOffset = CGSize(width: 0, height: -1)
        }

        let subLabel = UILabel()
        subLabel.translatesAutoresizingMaskIntoConstraints = false
        subLabel.text = "Ищи, сравнивай, заказывай"
        subLabel.font = UIFont.systemFont(ofSize: 14)
        subLabel.textColor = UIColor.white.withAlphaComponent(0.85)

        [greetingLabel, titleLabel, subLabel].forEach { header.addSubview($0) }
        animatedViews.append(contentsOf: [greetingLabel, titleLabel, subLabel])

        buildSearchBar()

        // Секции
        let popular = sectionStack(title: "Популярное", body: chipScroller(wrapping: popularChips()))

        recentsSection.axis = .vertical
        recentsSection.spacing = 10
        recentsSection.addArrangedSubview(sectionTitle("Вы искали"))
        recentsSection.addArrangedSubview(chipScroller(wrapping: recentsStack))
        recentsStack.axis = .horizontal
        recentsStack.spacing = 10

        var stackViews: [UIView] = [searchBar, popular, recentsSection]
        animatedViews.append(contentsOf: [searchBar, popular, recentsSection])

        let defs: [(String, String)] = [
            ("Хиты продаж", "хит"), ("Кроссовки", "кроссовки"), ("Наушники", "наушники"),
            ("Детям", "игрушки"), ("Для дома", "для дома")
        ]
        for (i, d) in defs.enumerated() {
            let sec = RowSection(title: d.0, query: d.1)
            sections.append(sec)
            sec.view.onSelect = { [weak self] p in
                self?.navigationController?.pushViewController(ProductViewController(product: p), animated: true)
            }
            sec.view.onRetry = { [weak self] in
                guard let self = self else { return }
                for s in self.sections where !s.loaded { s.view.showLoading() }
                self.loadRows(from: i)
            }
            let all = UIButton(type: .system)
            all.setTitle("Все ›", for: .normal)
            all.titleLabel?.font = UIFont.systemFont(ofSize: 15, weight: .semibold)
            all.setTitleColor(Theme.accent, for: .normal)
            all.tag = i
            all.addTarget(self, action: #selector(allTapped(_:)), for: .touchUpInside)
            let head = UIStackView(arrangedSubviews: [sectionTitle(d.0), all])
            head.axis = .horizontal
            head.alignment = .center
            let box = UIStackView(arrangedSubviews: [head, sec.view])
            box.axis = .vertical
            box.spacing = 10
            stackViews.append(box)
            animatedViews.append(box)
        }

        let stack = UIStackView(arrangedSubviews: stackViews)
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.axis = .vertical
        stack.spacing = 26
        stack.setCustomSpacing(24, after: searchBar)
        content.addSubview(stack)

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

            greetingLabel.topAnchor.constraint(equalTo: header.topAnchor, constant: 62),
            greetingLabel.leadingAnchor.constraint(equalTo: header.leadingAnchor, constant: 24),
            titleLabel.topAnchor.constraint(equalTo: greetingLabel.bottomAnchor, constant: 6),
            titleLabel.leadingAnchor.constraint(equalTo: header.leadingAnchor, constant: 24),
            subLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 8),
            subLabel.leadingAnchor.constraint(equalTo: header.leadingAnchor, constant: 24),
            header.bottomAnchor.constraint(equalTo: subLabel.bottomAnchor, constant: 78),

            stack.topAnchor.constraint(equalTo: header.bottomAnchor, constant: -30),
            stack.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 20),
            stack.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -20),
            stack.bottomAnchor.constraint(equalTo: content.bottomAnchor, constant: -120)
        ])
    }

    private func buildSearchBar() {
        searchBar.translatesAutoresizingMaskIntoConstraints = false
        searchBar.addSurface(radius: 28, blurry: true)

        let glass = UILabel()
        glass.translatesAutoresizingMaskIntoConstraints = false
        glass.text = "⌕"
        glass.font = UIFont.systemFont(ofSize: 26, weight: .regular)
        glass.textColor = Theme.textSecondary

        searchField.translatesAutoresizingMaskIntoConstraints = false
        searchField.attributedPlaceholder = NSAttributedString(
            string: "Что ищем?", attributes: [.foregroundColor: Theme.textSecondary])
        searchField.font = UIFont.systemFont(ofSize: 17)
        searchField.textColor = Theme.textPrimary
        searchField.keyboardAppearance = Theme.keyboardAppearance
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
        if let l = go.titleLabel { go.bringSubviewToFront(l) }

        [glass, searchField, go].forEach { searchBar.addSubview($0) }
        NSLayoutConstraint.activate([
            searchBar.heightAnchor.constraint(equalToConstant: 56),
            glass.leadingAnchor.constraint(equalTo: searchBar.leadingAnchor, constant: 18),
            glass.centerYAnchor.constraint(equalTo: searchBar.centerYAnchor),
            go.trailingAnchor.constraint(equalTo: searchBar.trailingAnchor, constant: -8),
            go.centerYAnchor.constraint(equalTo: searchBar.centerYAnchor),
            go.widthAnchor.constraint(equalToConstant: 40),
            go.heightAnchor.constraint(equalToConstant: 40),
            searchField.leadingAnchor.constraint(equalTo: glass.trailingAnchor, constant: 8),
            searchField.trailingAnchor.constraint(equalTo: go.leadingAnchor, constant: -6),
            searchField.centerYAnchor.constraint(equalTo: searchBar.centerYAnchor)
        ])
    }

    // MARK: - Помощники

    private func sectionTitle(_ text: String) -> UILabel {
        let l = UILabel()
        l.text = text
        l.font = UIFont.systemFont(ofSize: 20, weight: .bold)
        l.textColor = Theme.textPrimary
        if Theme.style == .skeuo {
            l.shadowColor = rgb(1, 1, 1, 0.8)
            l.shadowOffset = CGSize(width: 0, height: 1)
        }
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
            ("Платья", "платья"), ("Кроссовки", "кроссовки"), ("Смартфоны", "смартфон"),
            ("Наушники", "наушники"), ("Для дома", "для дома"), ("Косметика", "косметика"),
            ("Игрушки", "игрушки"), ("Часы", "часы"), ("Рюкзаки", "рюкзак"), ("Куртки", "куртка")
        ]
        let stack = UIStackView()
        stack.axis = .horizontal
        stack.spacing = 10
        for (text, q) in items {
            let chip = ChipControl(text: text, query: q)
            chip.onTap = { [weak self] query in self?.openSearch(query) }
            stack.addArrangedSubview(chip)
        }
        return stack
    }

    /// Лента чипов, выходящая за поля до краёв экрана.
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

    private func openSearch(_ q: String) {
        navigationController?.pushViewController(SearchResultsViewController(query: q), animated: true)
    }

    // MARK: - Ленты товаров (по очереди, чтобы не перегружать API)

    private func loadRows(from index: Int) {
        guard index < sections.count else { return }
        let sec = sections[index]
        sec.view.showLoading()
        WBAPI.shared.search(query: sec.query, page: 1, sort: .popular) { [weak self] result in
            guard let self = self else { return }
            switch result {
            case .success(let items):
                sec.loaded = true
                sec.view.set(Array(items.prefix(12)))
                self.loadRows(from: index + 1)
            case .failure(let err):
                for s in self.sections[index...] where !s.loaded { s.view.showError(err.message) }
            }
        }
    }

    @objc private func allTapped(_ b: UIButton) {
        Haptic.tap()
        guard b.tag < sections.count else { return }
        openSearch(sections[b.tag].query)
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
            let chip = ChipControl(text: q, query: q, tinted: true)
            chip.onTap = { [weak self] query in self?.openSearch(query) }
            recentsStack.addArrangedSubview(chip)
        }
        if !r.isEmpty {
            let clear = ChipControl(text: "Очистить", query: "", tinted: false)
            clear.onTap = { [weak self] _ in
                UserDefaults.standard.removeObject(forKey: Theme.recentsKey)
                self?.reloadRecents()
            }
            recentsStack.addArrangedSubview(clear)
        }
    }

    // MARK: - Поиск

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
        openSearch(q)
    }

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        submitSearch()
        return true
    }

    private func greetingText() -> String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5..<12: return "Доброе утро"
        case 12..<18: return "Добрый день"
        case 18..<23: return "Добрый вечер"
        default: return "Не спится?"
        }
    }
}
