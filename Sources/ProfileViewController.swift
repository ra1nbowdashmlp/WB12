import UIKit
import WebKit

/// Мини-превью стиля для выбора.
final class StyleOptionControl: PressableControl {
    let style: AppStyle
    var onTap: ((AppStyle) -> Void)?

    init(style: AppStyle, selected: Bool) {
        self.style = style
        super.init(frame: .zero)

        let preview = UIView()
        preview.translatesAutoresizingMaskIntoConstraints = false
        preview.layer.cornerRadius = 16
        preview.clipsToBounds = true
        preview.isUserInteractionEnabled = false
        preview.layer.borderWidth = selected ? 3 : 1
        preview.layer.borderColor = (selected ? Theme.accent : Theme.separator).cgColor
        addSubview(preview)

        let header = UIView()
        let card1 = UIView()
        let card2 = UIView()
        switch style {
        case .standard:
            preview.backgroundColor = rgb(0.075, 0.075, 0.095)
            header.backgroundColor = rgb(0.55, 0.10, 0.60)
            card1.backgroundColor = rgb(0.14, 0.14, 0.18)
            card2.backgroundColor = rgb(0.14, 0.14, 0.18)
        case .glass:
            let g = GradientView(colors: [rgb(0.93, 0.88, 1.0), rgb(0.80, 0.90, 1.0), rgb(1.0, 0.86, 0.94)])
            g.isUserInteractionEnabled = false
            preview.addSubview(g)
            NSLayoutConstraint.activate([
                g.topAnchor.constraint(equalTo: preview.topAnchor), g.bottomAnchor.constraint(equalTo: preview.bottomAnchor),
                g.leadingAnchor.constraint(equalTo: preview.leadingAnchor), g.trailingAnchor.constraint(equalTo: preview.trailingAnchor)
            ])
            header.backgroundColor = rgb(0.85, 0.35, 0.95, 0.9)
            card1.backgroundColor = rgb(1, 1, 1, 0.65)
            card2.backgroundColor = rgb(1, 1, 1, 0.65)
        case .skeuo:
            preview.backgroundColor = rgb(0.88, 0.85, 0.78)
            header.backgroundColor = rgb(0.40, 0.26, 0.16)
            card1.backgroundColor = rgb(0.97, 0.95, 0.90)
            card2.backgroundColor = rgb(0.97, 0.95, 0.90)
            card1.layer.borderWidth = 1
            card1.layer.borderColor = rgb(0.5, 0.42, 0.32).cgColor
            card2.layer.borderWidth = 1
            card2.layer.borderColor = rgb(0.5, 0.42, 0.32).cgColor
        }
        for v in [header, card1, card2] {
            v.translatesAutoresizingMaskIntoConstraints = false
            v.isUserInteractionEnabled = false
            preview.addSubview(v)
        }
        card1.layer.cornerRadius = 6
        card2.layer.cornerRadius = 6

        let title = UILabel()
        title.translatesAutoresizingMaskIntoConstraints = false
        title.text = style.title
        title.font = UIFont.systemFont(ofSize: 12, weight: selected ? .bold : .semibold)
        title.textColor = selected ? Theme.accent : Theme.textPrimary
        title.textAlignment = .center
        title.adjustsFontSizeToFitWidth = true
        title.minimumScaleFactor = 0.7
        title.isUserInteractionEnabled = false
        addSubview(title)

        NSLayoutConstraint.activate([
            preview.topAnchor.constraint(equalTo: topAnchor),
            preview.leadingAnchor.constraint(equalTo: leadingAnchor),
            preview.trailingAnchor.constraint(equalTo: trailingAnchor),
            preview.heightAnchor.constraint(equalToConstant: 96),
            header.topAnchor.constraint(equalTo: preview.topAnchor),
            header.leadingAnchor.constraint(equalTo: preview.leadingAnchor),
            header.trailingAnchor.constraint(equalTo: preview.trailingAnchor),
            header.heightAnchor.constraint(equalToConstant: 30),
            card1.topAnchor.constraint(equalTo: header.bottomAnchor, constant: 10),
            card1.leadingAnchor.constraint(equalTo: preview.leadingAnchor, constant: 8),
            card1.widthAnchor.constraint(equalTo: preview.widthAnchor, multiplier: 0.42),
            card1.bottomAnchor.constraint(equalTo: preview.bottomAnchor, constant: -8),
            card2.topAnchor.constraint(equalTo: header.bottomAnchor, constant: 10),
            card2.trailingAnchor.constraint(equalTo: preview.trailingAnchor, constant: -8),
            card2.widthAnchor.constraint(equalTo: preview.widthAnchor, multiplier: 0.42),
            card2.bottomAnchor.constraint(equalTo: preview.bottomAnchor, constant: -8),
            title.topAnchor.constraint(equalTo: preview.bottomAnchor, constant: 8),
            title.leadingAnchor.constraint(equalTo: leadingAnchor),
            title.trailingAnchor.constraint(equalTo: trailingAnchor),
            title.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])
        addTarget(self, action: #selector(tapped), for: .touchUpInside)
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    @objc private func tapped() { Haptic.tap(.medium); onTap?(style) }
}

final class ProfileViewController: UIViewController {

    override var preferredStatusBarStyle: UIStatusBarStyle { return Theme.statusBarStyle }

    override func viewDidLoad() {
        super.viewDidLoad()
        installBackground()

        let scroll = UIScrollView()
        scroll.translatesAutoresizingMaskIntoConstraints = false
        scroll.alwaysBounceVertical = true
        scroll.showsVerticalScrollIndicator = false
        view.addSubview(scroll)

        let stack = UIStackView()
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.axis = .vertical
        stack.spacing = 12
        scroll.addSubview(stack)

        let safe = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            scroll.topAnchor.constraint(equalTo: safe.topAnchor),
            scroll.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            scroll.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            stack.topAnchor.constraint(equalTo: scroll.topAnchor, constant: 14),
            stack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            stack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            stack.bottomAnchor.constraint(equalTo: scroll.bottomAnchor, constant: -130)
        ])

        let title = UILabel()
        title.text = "Профиль"
        title.font = UIFont.systemFont(ofSize: 32, weight: .heavy)
        title.textColor = Theme.textPrimary
        stack.addArrangedSubview(title)
        stack.setCustomSpacing(18, after: title)

        stack.addArrangedSubview(sectionLabel("АККАУНТ"))
        let account = ListRowControl(title: "Мой аккаунт", subtitle: "Войти или открыть личный кабинет")
        account.onTap = { [weak self] in self?.openWeb(Theme.profileURL, "Аккаунт") }
        let orders = ListRowControl(title: "Мои заказы", subtitle: "Статус и история доставок")
        orders.onTap = { [weak self] in self?.openWeb(Theme.ordersURL, "Заказы") }
        stack.addArrangedSubview(account)
        stack.addArrangedSubview(orders)

        stack.setCustomSpacing(22, after: orders)
        let styleLabel = sectionLabel("ОФОРМЛЕНИЕ")
        stack.addArrangedSubview(styleLabel)
        stack.addArrangedSubview(stylePicker())

        stack.setCustomSpacing(22, after: stack.arrangedSubviews[stack.arrangedSubviews.count - 1])
        stack.addArrangedSubview(sectionLabel("ДАННЫЕ"))
        let clearSearch = ListRowControl(title: "Очистить историю поиска")
        clearSearch.onTap = { [weak self] in
            UserDefaults.standard.removeObject(forKey: Theme.recentsKey)
            self?.toast("История поиска очищена")
        }
        let logout = ListRowControl(title: "Выйти из аккаунта", subtitle: "Удалить вход, cookies и данные сайта", destructive: true)
        logout.onTap = { [weak self] in self?.confirmLogout() }
        let about = ListRowControl(title: "О приложении", subtitle: "Версия 1.1 · developer by @ra1n_developer")
        about.onTap = { [weak self] in self?.showAbout() }
        [clearSearch, logout, about].forEach { stack.addArrangedSubview($0) }
    }

    private func sectionLabel(_ t: String) -> UILabel {
        let l = UILabel()
        l.text = t
        l.font = UIFont.systemFont(ofSize: 12, weight: .bold)
        l.textColor = Theme.textSecondary
        return l
    }

    private func stylePicker() -> UIView {
        let row = UIStackView()
        row.axis = .horizontal
        row.distribution = .fillEqually
        row.spacing = 12
        for st in AppStyle.all {
            let c = StyleOptionControl(style: st, selected: st == Theme.style)
            c.onTap = { [weak self] style in self?.apply(style) }
            row.addArrangedSubview(c)
        }
        let hint = UILabel()
        hint.text = Theme.style.subtitle
        hint.font = UIFont.systemFont(ofSize: 13)
        hint.textColor = Theme.textSecondary
        let box = UIStackView(arrangedSubviews: [row, hint])
        box.axis = .vertical
        box.spacing = 10
        return box
    }

    private func apply(_ style: AppStyle) {
        guard style != Theme.style else { return }
        Theme.style = style
        (UIApplication.shared.delegate as? AppDelegate)?.restart(tab: 3)
    }

    private func openWeb(_ url: URL, _ title: String) {
        navigationController?.pushViewController(WebPageViewController(url: url, title: title), animated: true)
    }

    private func confirmLogout() {
        let a = UIAlertController(title: "Выйти из аккаунта?",
                                  message: "Будут удалены сохранённый вход, cookies и данные сайта.",
                                  preferredStyle: .alert)
        a.addAction(UIAlertAction(title: "Отмена", style: .cancel))
        a.addAction(UIAlertAction(title: "Выйти", style: .destructive) { [weak self] _ in
            let types = WKWebsiteDataStore.allWebsiteDataTypes()
            WKWebsiteDataStore.default().removeData(ofTypes: types, modifiedSince: Date(timeIntervalSince1970: 0)) {
                UserDefaults.standard.removeObject(forKey: Theme.lastURLKey)
                DispatchQueue.main.async { self?.toast("Данные очищены") }
            }
        })
        present(a, animated: true)
    }

    private func showAbout() {
        let v = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.1"
        let a = UIAlertController(title: "WB Client",
                                  message: "Версия \(v)\ndeveloper by @ra1n_developer\n\nНеофициальный клиент. Каталог берётся из открытых данных Wildberries, покупка и вход выполняются на сайте внутри приложения.",
                                  preferredStyle: .alert)
        a.addAction(UIAlertAction(title: "OK", style: .default))
        present(a, animated: true)
    }

    private func toast(_ text: String) {
        let a = UIAlertController(title: nil, message: text, preferredStyle: .alert)
        a.addAction(UIAlertAction(title: "OK", style: .default))
        present(a, animated: true)
    }
}
