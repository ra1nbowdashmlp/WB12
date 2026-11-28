import UIKit

final class FavoritesViewController: UIViewController {
    private let grid = ProductGridView()
    private let titleLabel = UILabel()
    private let countLabel = UILabel()

    override var preferredStatusBarStyle: UIStatusBarStyle { return Theme.statusBarStyle }

    override func viewDidLoad() {
        super.viewDidLoad()
        installBackground()

        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.text = "Избранное"
        titleLabel.font = UIFont.systemFont(ofSize: 32, weight: .heavy)
        titleLabel.textColor = Theme.textPrimary
        view.addSubview(titleLabel)

        countLabel.translatesAutoresizingMaskIntoConstraints = false
        countLabel.font = UIFont.systemFont(ofSize: 14)
        countLabel.textColor = Theme.textSecondary
        view.addSubview(countLabel)

        grid.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(grid)

        let safe = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            titleLabel.topAnchor.constraint(equalTo: safe.topAnchor, constant: 14),
            titleLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            countLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 2),
            countLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            grid.topAnchor.constraint(equalTo: countLabel.bottomAnchor, constant: 4),
            grid.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            grid.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            grid.trailingAnchor.constraint(equalTo: view.trailingAnchor)
        ])

        grid.onSelect = { [weak self] p in
            self?.navigationController?.pushViewController(ProductViewController(product: p), animated: true)
        }
        NotificationCenter.default.addObserver(self, selector: #selector(reload),
                                               name: .favoritesChanged, object: nil)
    }

    deinit { NotificationCenter.default.removeObserver(self) }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        reload()
    }

    @objc private func reload() {
        let items = FavoritesStore.shared.items
        if items.isEmpty {
            countLabel.text = "Пока ничего нет"
            grid.showState(glyph: "♡", title: "Здесь пока пусто",
                           message: "Нажимайте на сердечко у товара — он появится в избранном.")
        } else {
            countLabel.text = "\(Fmt.number(items.count)) " + (items.count == 1 ? "товар" : "товаров")
            grid.setProducts(items)
        }
    }
}
