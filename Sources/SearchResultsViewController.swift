import UIKit

final class SearchResultsViewController: UIViewController, UITextFieldDelegate {

    private var query: String
    private var sort: SortMode = .popular
    private var page = 1
    private var loading = false
    private var finished = false
    private var seen = Set<Int>()
    private var requestID = 0

    private let topBar = UIView()
    private let searchField = UITextField()
    private let chipsStack = UIStackView()
    private let grid = ProductGridView()

    private let sorts: [(SortMode, String)] = [
        (.popular, "Популярные"), (.priceup, "Дешевле"), (.pricedown, "Дороже"),
        (.rate, "По рейтингу"), (.newly, "Новинки")
    ]

    override var preferredStatusBarStyle: UIStatusBarStyle { return Theme.statusBarStyle }

    init(query: String) {
        self.query = query
        super.init(nibName: nil, bundle: nil)
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func viewDidLoad() {
        super.viewDidLoad()
        installBackground()
        buildUI()
        searchField.text = query
        rebuildChips()
        wireGrid()
        start()
    }

    // MARK: UI

    private func buildUI() {
        grid.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(grid)

        topBar.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(topBar)
        topBar.addSurface(radius: 0, blurry: true)

        let back = UIButton(type: .custom)
        back.translatesAutoresizingMaskIntoConstraints = false
        back.setTitle("‹", for: .normal)
        back.setTitleColor(Theme.textPrimary, for: .normal)
        back.titleLabel?.font = UIFont.systemFont(ofSize: 30, weight: .medium)
        back.backgroundColor = Theme.field
        back.layer.cornerRadius = 20
        back.addTarget(self, action: #selector(backTapped), for: .touchUpInside)
        topBar.addSubview(back)

        let field = UIView()
        field.translatesAutoresizingMaskIntoConstraints = false
        field.backgroundColor = Theme.field
        field.layer.cornerRadius = 22
        topBar.addSubview(field)

        searchField.translatesAutoresizingMaskIntoConstraints = false
        searchField.font = UIFont.systemFont(ofSize: 16)
        searchField.textColor = Theme.textPrimary
        searchField.attributedPlaceholder = NSAttributedString(
            string: "Что ищем?", attributes: [.foregroundColor: Theme.textSecondary])
        searchField.keyboardAppearance = Theme.keyboardAppearance
        searchField.returnKeyType = .search
        searchField.clearButtonMode = .whileEditing
        searchField.delegate = self
        field.addSubview(searchField)

        let scroller = UIScrollView()
        scroller.translatesAutoresizingMaskIntoConstraints = false
        scroller.showsHorizontalScrollIndicator = false
        scroller.alwaysBounceHorizontal = true
        topBar.addSubview(scroller)
        chipsStack.translatesAutoresizingMaskIntoConstraints = false
        chipsStack.axis = .horizontal
        chipsStack.spacing = 8
        scroller.addSubview(chipsStack)

        let safe = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            topBar.topAnchor.constraint(equalTo: view.topAnchor),
            topBar.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            topBar.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            topBar.bottomAnchor.constraint(equalTo: safe.topAnchor, constant: 112),

            back.leadingAnchor.constraint(equalTo: topBar.leadingAnchor, constant: 12),
            back.topAnchor.constraint(equalTo: safe.topAnchor, constant: 8),
            back.widthAnchor.constraint(equalToConstant: 40),
            back.heightAnchor.constraint(equalToConstant: 40),

            field.leadingAnchor.constraint(equalTo: back.trailingAnchor, constant: 10),
            field.trailingAnchor.constraint(equalTo: topBar.trailingAnchor, constant: -14),
            field.centerYAnchor.constraint(equalTo: back.centerYAnchor),
            field.heightAnchor.constraint(equalToConstant: 40),
            searchField.leadingAnchor.constraint(equalTo: field.leadingAnchor, constant: 16),
            searchField.trailingAnchor.constraint(equalTo: field.trailingAnchor, constant: -10),
            searchField.centerYAnchor.constraint(equalTo: field.centerYAnchor),

            scroller.leadingAnchor.constraint(equalTo: topBar.leadingAnchor),
            scroller.trailingAnchor.constraint(equalTo: topBar.trailingAnchor),
            scroller.topAnchor.constraint(equalTo: safe.topAnchor, constant: 56),
            scroller.heightAnchor.constraint(equalToConstant: 50),
            chipsStack.leadingAnchor.constraint(equalTo: scroller.leadingAnchor, constant: 14),
            chipsStack.trailingAnchor.constraint(equalTo: scroller.trailingAnchor, constant: -14),
            chipsStack.topAnchor.constraint(equalTo: scroller.topAnchor, constant: 4),
            chipsStack.bottomAnchor.constraint(equalTo: scroller.bottomAnchor, constant: -6),

            grid.topAnchor.constraint(equalTo: topBar.bottomAnchor),
            grid.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            grid.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            grid.trailingAnchor.constraint(equalTo: view.trailingAnchor)
        ])
    }

    private func rebuildChips() {
        chipsStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        for (mode, title) in sorts {
            let chip = ChipControl(text: title, query: mode.rawValue, tinted: mode == sort)
            chip.onTap = { [weak self] raw in
                guard let self = self, let m = SortMode(rawValue: raw), m != self.sort else { return }
                self.sort = m
                self.rebuildChips()
                self.start()
            }
            chipsStack.addArrangedSubview(chip)
        }
    }

    private func wireGrid() {
        grid.onSelect = { [weak self] p in
            self?.navigationController?.pushViewController(ProductViewController(product: p), animated: true)
        }
        grid.onNearEnd = { [weak self] in
            guard let self = self, !self.loading, !self.finished else { return }
            self.grid.setLoadingMore(true)
            self.fetch(reset: false)
        }
        grid.onPrimary = { [weak self] in self?.start() }
        grid.onSecondary = { [weak self] in
            guard let self = self else { return }
            let page = WebPageViewController(url: Theme.searchURL(self.query), title: "Поиск на сайте")
            self.navigationController?.pushViewController(page, animated: true)
        }
    }

    // MARK: Загрузка

    private func start() {
        requestID += 1
        page = 1
        finished = false
        loading = false
        seen.removeAll()
        grid.showSkeleton()
        fetch(reset: true)
    }

    private func fetch(reset: Bool) {
        guard !loading else { return }
        loading = true
        let id = requestID
        let p = page
        WBAPI.shared.search(query: query, page: p, sort: sort) { [weak self] result in
            guard let self = self, id == self.requestID else { return }
            self.loading = false
            self.grid.setLoadingMore(false)
            switch result {
            case .success(let items):
                let fresh = items.filter { self.seen.insert($0.id).inserted }
                if fresh.isEmpty { self.finished = true }
                if reset {
                    if fresh.isEmpty {
                        self.grid.showState(glyph: "?", title: "Ничего не нашлось",
                                            message: "Попробуйте изменить запрос или фильтр.")
                    } else {
                        self.grid.setProducts(fresh)
                    }
                } else {
                    self.grid.append(fresh)
                }
                self.page += 1
            case .failure(let err):
                if reset {
                    self.grid.showState(glyph: "!", title: "Не удалось загрузить",
                                        message: err.message,
                                        primary: "Повторить", secondary: "Открыть поиск на сайте")
                }
            }
        }
    }

    // MARK: Действия

    @objc private func backTapped() {
        Haptic.tap()
        navigationController?.popViewController(animated: true)
    }

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        let q = (textField.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        textField.resignFirstResponder()
        guard !q.isEmpty else { return true }
        query = q
        var recents = UserDefaults.standard.stringArray(forKey: Theme.recentsKey) ?? []
        recents = recents.filter { $0.lowercased() != q.lowercased() }
        recents.insert(q, at: 0)
        UserDefaults.standard.set(Array(recents.prefix(10)), forKey: Theme.recentsKey)
        start()
        return true
    }
}
