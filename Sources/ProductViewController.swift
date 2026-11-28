import UIKit

/// Экраны, при показе которых плавающий таб-бар прячется.
protocol HidesFloatingTabBar: AnyObject {}

final class ProductViewController: UIViewController, UIScrollViewDelegate, HidesFloatingTabBar {

    private var product: Product
    private let galleryHeight: CGFloat

    private let scroll = UIScrollView()
    private let gallery = UIScrollView()
    private var galleryImages: [RemoteImageView] = []
    private var requestedPages = Set<Int>()
    private let pagePill = UIView()
    private let pageLabel = UILabel()
    private let infoStack = UIStackView()
    private let heartButton = UIButton(type: .custom)
    private let loadingBlock = UIStackView()
    private var descLabel: UILabel?
    private var descToggle: UIButton?

    override var preferredStatusBarStyle: UIStatusBarStyle { return .default }

    init(product: Product) {
        self.product = product
        galleryHeight = min((UIScreen.main.bounds.width * 4 / 3).rounded(), 520)
        super.init(nibName: nil, bundle: nil)
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func viewDidLoad() {
        super.viewDidLoad()
        installBackground()
        buildUI()
        buildInfo()
        rebuildGallery(count: min(max(product.picCount, 1), 12))
        loadDetails()
        NotificationCenter.default.addObserver(self, selector: #selector(favChanged),
                                               name: .favoritesChanged, object: nil)
    }

    deinit { NotificationCenter.default.removeObserver(self) }

    // MARK: - Каркас

    private func buildUI() {
        scroll.translatesAutoresizingMaskIntoConstraints = false
        scroll.showsVerticalScrollIndicator = false
        scroll.alwaysBounceVertical = true
        scroll.contentInset.bottom = 100
        if #available(iOS 11.0, *) { scroll.contentInsetAdjustmentBehavior = .never }
        view.addSubview(scroll)

        let content = UIView()
        content.translatesAutoresizingMaskIntoConstraints = false
        scroll.addSubview(content)

        gallery.translatesAutoresizingMaskIntoConstraints = false
        gallery.isPagingEnabled = true
        gallery.showsHorizontalScrollIndicator = false
        gallery.delegate = self
        gallery.backgroundColor = Theme.field
        content.addSubview(gallery)

        let card = UIView()
        card.translatesAutoresizingMaskIntoConstraints = false
        card.addSurface(radius: 28, blurry: true, corners: [.layerMinXMinYCorner, .layerMaxXMinYCorner])
        content.addSubview(card)

        pagePill.translatesAutoresizingMaskIntoConstraints = false
        pagePill.backgroundColor = UIColor.black.withAlphaComponent(0.45)
        pagePill.layer.cornerRadius = 12
        pageLabel.translatesAutoresizingMaskIntoConstraints = false
        pageLabel.font = UIFont.systemFont(ofSize: 12, weight: .semibold)
        pageLabel.textColor = .white
        pagePill.addSubview(pageLabel)
        content.addSubview(pagePill)

        infoStack.translatesAutoresizingMaskIntoConstraints = false
        infoStack.axis = .vertical
        infoStack.spacing = 14
        card.addSubview(infoStack)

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

            gallery.topAnchor.constraint(equalTo: content.topAnchor),
            gallery.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            gallery.trailingAnchor.constraint(equalTo: content.trailingAnchor),
            gallery.heightAnchor.constraint(equalToConstant: galleryHeight),

            card.topAnchor.constraint(equalTo: gallery.bottomAnchor, constant: -28),
            card.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            card.trailingAnchor.constraint(equalTo: content.trailingAnchor),
            card.bottomAnchor.constraint(equalTo: content.bottomAnchor),

            pagePill.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -16),
            pagePill.bottomAnchor.constraint(equalTo: gallery.bottomAnchor, constant: -44),
            pagePill.heightAnchor.constraint(equalToConstant: 24),
            pageLabel.leadingAnchor.constraint(equalTo: pagePill.leadingAnchor, constant: 10),
            pageLabel.trailingAnchor.constraint(equalTo: pagePill.trailingAnchor, constant: -10),
            pageLabel.centerYAnchor.constraint(equalTo: pagePill.centerYAnchor),

            infoStack.topAnchor.constraint(equalTo: card.topAnchor, constant: 24),
            infoStack.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 20),
            infoStack.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -20),
            infoStack.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -32)
        ])

        buildTopButtons()
        buildBuyBar()
    }

    private func circleButton(_ title: String, size: CGFloat) -> UIButton {
        let b = UIButton(type: .custom)
        b.translatesAutoresizingMaskIntoConstraints = false
        b.setTitle(title, for: .normal)
        b.titleLabel?.font = UIFont.systemFont(ofSize: size, weight: .semibold)
        b.setTitleColor(Theme.textPrimary, for: .normal)
        b.backgroundColor = UIColor.white.withAlphaComponent(0.95)
        b.layer.cornerRadius = 21
        b.layer.shadowColor = Theme.shadow.cgColor
        b.layer.shadowOpacity = 0.2
        b.layer.shadowRadius = 8
        b.layer.shadowOffset = CGSize(width: 0, height: 3)
        b.widthAnchor.constraint(equalToConstant: 42).isActive = true
        b.heightAnchor.constraint(equalToConstant: 42).isActive = true
        return b
    }

    private func buildTopButtons() {
        let back = circleButton("‹", size: 30)
        back.addTarget(self, action: #selector(backTapped), for: .touchUpInside)
        view.addSubview(back)
        heartButton.translatesAutoresizingMaskIntoConstraints = false
        heartButton.backgroundColor = UIColor.white.withAlphaComponent(0.95)
        heartButton.layer.cornerRadius = 21
        heartButton.layer.shadowColor = Theme.shadow.cgColor
        heartButton.layer.shadowOpacity = 0.2
        heartButton.layer.shadowRadius = 8
        heartButton.layer.shadowOffset = CGSize(width: 0, height: 3)
        heartButton.titleLabel?.font = UIFont.systemFont(ofSize: 22)
        heartButton.addTarget(self, action: #selector(heartTapped), for: .touchUpInside)
        view.addSubview(heartButton)
        let safe = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            back.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 14),
            back.topAnchor.constraint(equalTo: safe.topAnchor, constant: 8),
            heartButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -14),
            heartButton.topAnchor.constraint(equalTo: safe.topAnchor, constant: 8),
            heartButton.widthAnchor.constraint(equalToConstant: 42),
            heartButton.heightAnchor.constraint(equalToConstant: 42)
        ])
        updateHeart(animated: false)
    }

    private func buildBuyBar() {
        let bar = UIView()
        bar.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(bar)
        bar.addSurface(radius: 0, blurry: true)

        let priceTitle = UILabel()
        priceTitle.translatesAutoresizingMaskIntoConstraints = false
        priceTitle.text = "Цена"
        priceTitle.font = UIFont.systemFont(ofSize: 12)
        priceTitle.textColor = Theme.textSecondary
        let price = UILabel()
        price.translatesAutoresizingMaskIntoConstraints = false
        price.text = product.price > 0 ? Fmt.rub(product.price) : "—"
        price.font = UIFont.systemFont(ofSize: 22, weight: .heavy)
        price.textColor = Theme.textPrimary
        bar.addSubview(priceTitle)
        bar.addSubview(price)

        let buy = UIButton(type: .custom)
        buy.translatesAutoresizingMaskIntoConstraints = false
        buy.layer.cornerRadius = 26
        buy.clipsToBounds = true
        let bg = GradientView(colors: [Theme.pink, Theme.violet], start: CGPoint(x: 1, y: 0), end: CGPoint(x: 0, y: 1))
        bg.isUserInteractionEnabled = false
        buy.addSubview(bg)
        buy.setTitle("Купить на сайте", for: .normal)
        buy.setTitleColor(.white, for: .normal)
        buy.titleLabel?.font = UIFont.systemFont(ofSize: 17, weight: .bold)
        buy.addTarget(self, action: #selector(buyTapped), for: .touchUpInside)
        buy.addTarget(self, action: #selector(pressDown(_:)), for: [.touchDown, .touchDragEnter])
        buy.addTarget(self, action: #selector(pressUp(_:)), for: [.touchUpInside, .touchUpOutside, .touchCancel, .touchDragExit])
        bar.addSubview(buy)
        NSLayoutConstraint.activate([
            bg.topAnchor.constraint(equalTo: buy.topAnchor),
            bg.bottomAnchor.constraint(equalTo: buy.bottomAnchor),
            bg.leadingAnchor.constraint(equalTo: buy.leadingAnchor),
            bg.trailingAnchor.constraint(equalTo: buy.trailingAnchor)
        ])
        if let label = buy.titleLabel { buy.bringSubviewToFront(label) }

        let safe = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            bar.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            bar.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            bar.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            bar.topAnchor.constraint(equalTo: safe.bottomAnchor, constant: -76),
            priceTitle.leadingAnchor.constraint(equalTo: bar.leadingAnchor, constant: 20),
            priceTitle.topAnchor.constraint(equalTo: bar.topAnchor, constant: 14),
            price.leadingAnchor.constraint(equalTo: bar.leadingAnchor, constant: 20),
            price.topAnchor.constraint(equalTo: priceTitle.bottomAnchor, constant: 0),
            buy.trailingAnchor.constraint(equalTo: bar.trailingAnchor, constant: -20),
            buy.topAnchor.constraint(equalTo: bar.topAnchor, constant: 12),
            buy.heightAnchor.constraint(equalToConstant: 52),
            buy.leadingAnchor.constraint(greaterThanOrEqualTo: price.trailingAnchor, constant: 16),
            buy.widthAnchor.constraint(equalToConstant: 210)
        ])
    }

    // MARK: - Информация

    private func buildInfo() {
        // Цена
        let priceLabel = UILabel()
        priceLabel.text = product.price > 0 ? Fmt.rub(product.price) : "Нет в наличии"
        priceLabel.font = UIFont.systemFont(ofSize: product.price > 0 ? 32 : 24, weight: .heavy)
        priceLabel.textColor = product.oldPrice != nil ? Theme.purple : Theme.textPrimary
        let row = UIStackView(arrangedSubviews: [priceLabel])
        row.axis = .horizontal
        row.alignment = .center
        row.spacing = 10
        if let old = product.oldPrice {
            let l = UILabel()
            l.attributedText = NSAttributedString(string: Fmt.rub(old), attributes: [
                .strikethroughStyle: NSUnderlineStyle.single.rawValue,
                .foregroundColor: Theme.textSecondary,
                .font: UIFont.systemFont(ofSize: 16)
            ])
            row.addArrangedSubview(l)
        }
        if let d = product.discountPercent {
            let badge = UILabel()
            badge.text = "  −\(d)%  "
            badge.font = UIFont.systemFont(ofSize: 14, weight: .bold)
            badge.textColor = .white
            badge.backgroundColor = Theme.purple
            badge.layer.cornerRadius = 10
            badge.clipsToBounds = true
            row.addArrangedSubview(badge)
        }
        row.addArrangedSubview(UIView())
        infoStack.addArrangedSubview(row)

        // Бренд и название
        if !product.brand.isEmpty {
            let b = UILabel()
            b.text = product.brand
            b.font = UIFont.systemFont(ofSize: 15, weight: .bold)
            b.textColor = Theme.purple
            infoStack.addArrangedSubview(b)
            infoStack.setCustomSpacing(4, after: row)
        }
        let name = UILabel()
        name.text = product.name.isEmpty ? "Товар" : product.name
        name.font = UIFont.systemFont(ofSize: 18)
        name.textColor = Theme.textPrimary
        name.numberOfLines = 0
        infoStack.addArrangedSubview(name)

        // Рейтинг и продавец
        var meta: [String] = []
        if product.feedbacks > 0 {
            meta.append("★ " + String(format: "%.1f", product.rating).replacingOccurrences(of: ".", with: ",")
                        + " · " + Fmt.reviews(product.feedbacks))
        }
        if !product.supplier.isEmpty { meta.append("Продавец: " + product.supplier) }
        if !meta.isEmpty {
            let m = UILabel()
            m.text = meta.joined(separator: "\n")
            m.numberOfLines = 0
            m.font = UIFont.systemFont(ofSize: 14)
            m.textColor = Theme.textSecondary
            infoStack.addArrangedSubview(m)
        }

        // Заглушка, пока грузятся описание и характеристики
        loadingBlock.axis = .vertical
        loadingBlock.spacing = 10
        for h in [18, 18, 18, 120] as [CGFloat] {
            let s = ShimmerView()
            s.translatesAutoresizingMaskIntoConstraints = false
            s.heightAnchor.constraint(equalToConstant: h).isActive = true
            loadingBlock.addArrangedSubview(s)
        }
        infoStack.addArrangedSubview(loadingBlock)
    }

    private func sectionTitle(_ text: String) -> UILabel {
        let l = UILabel()
        l.text = text
        l.font = UIFont.systemFont(ofSize: 20, weight: .bold)
        l.textColor = Theme.textPrimary
        return l
    }

    private func loadDetails() {
        WBAPI.shared.fetchDetail(nm: product.id) { [weak self] detail in
            guard let self = self else { return }
            self.loadingBlock.removeFromSuperview()
            if let d = detail {
                if let n = d.photoCount, n > self.galleryImages.count { self.rebuildGallery(count: min(n, 15)) }
                self.showDetail(d)
            } else {
                let l = UILabel()
                l.text = "Описание сейчас недоступно. Полную информацию можно посмотреть на сайте."
                l.numberOfLines = 0
                l.font = UIFont.systemFont(ofSize: 14)
                l.textColor = Theme.textSecondary
                self.infoStack.addArrangedSubview(l)
            }
            if let imt = self.product.imtId ?? detail?.imtId {
                WBAPI.shared.fetchReviews(imtId: imt) { [weak self] reviews in self?.showReviews(reviews) }
            }
        }
    }

    private func showDetail(_ d: ProductDetail) {
        if !d.description.isEmpty {
            infoStack.addArrangedSubview(sectionTitle("Описание"))
            let l = UILabel()
            l.text = d.description
            l.numberOfLines = 5
            l.font = UIFont.systemFont(ofSize: 15)
            l.textColor = Theme.textPrimary
            infoStack.addArrangedSubview(l)
            descLabel = l
            if d.description.count > 220 {
                let t = UIButton(type: .system)
                t.setTitle("Читать полностью", for: .normal)
                t.titleLabel?.font = UIFont.systemFont(ofSize: 15, weight: .semibold)
                t.setTitleColor(Theme.purple, for: .normal)
                t.contentHorizontalAlignment = .left
                t.addTarget(self, action: #selector(toggleDescription), for: .touchUpInside)
                infoStack.addArrangedSubview(t)
                descToggle = t
            }
        }
        if !d.options.isEmpty {
            infoStack.addArrangedSubview(sectionTitle("Характеристики"))
            let list = UIStackView()
            list.axis = .vertical
            list.spacing = 10
            for (n, v) in d.options.prefix(16) {
                let nameL = UILabel()
                nameL.text = n
                nameL.font = UIFont.systemFont(ofSize: 14)
                nameL.textColor = Theme.textSecondary
                nameL.numberOfLines = 0
                let valueL = UILabel()
                valueL.text = v
                valueL.font = UIFont.systemFont(ofSize: 14, weight: .medium)
                valueL.textColor = Theme.textPrimary
                valueL.numberOfLines = 0
                let r = UIStackView(arrangedSubviews: [nameL, valueL])
                r.axis = .horizontal
                r.alignment = .top
                r.spacing = 12
                nameL.widthAnchor.constraint(equalTo: r.widthAnchor, multiplier: 0.42).isActive = true
                list.addArrangedSubview(r)
            }
            infoStack.addArrangedSubview(list)
        }
    }

    private func showReviews(_ reviews: [Review]) {
        guard !reviews.isEmpty else { return }
        infoStack.addArrangedSubview(sectionTitle("Отзывы"))
        for r in reviews {
            let card = UIView()
            card.backgroundColor = Theme.field
            card.layer.cornerRadius = 16

            let head = UILabel()
            head.text = String(repeating: "★", count: r.rating) + String(repeating: "☆", count: 5 - r.rating) + "  " + r.name
            head.font = UIFont.systemFont(ofSize: 13, weight: .semibold)
            head.textColor = Theme.purple
            let body = UILabel()
            body.text = r.text
            body.numberOfLines = 6
            body.font = UIFont.systemFont(ofSize: 14)
            body.textColor = Theme.textPrimary

            let s = UIStackView(arrangedSubviews: [head, body])
            s.translatesAutoresizingMaskIntoConstraints = false
            s.axis = .vertical
            s.spacing = 6
            card.addSubview(s)
            NSLayoutConstraint.activate([
                s.topAnchor.constraint(equalTo: card.topAnchor, constant: 12),
                s.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -12),
                s.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 14),
                s.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -14)
            ])
            card.alpha = 0
            infoStack.addArrangedSubview(card)
            UIView.animate(withDuration: 0.4) { card.alpha = 1 }
        }
    }

    // MARK: - Галерея

    private func rebuildGallery(count: Int) {
        galleryImages.forEach { $0.removeFromSuperview() }
        galleryImages = []
        requestedPages = []
        for _ in 0..<max(count, 1) {
            let iv = RemoteImageView()
            gallery.addSubview(iv)
            galleryImages.append(iv)
        }
        view.setNeedsLayout()
        updatePage(0)
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let w = gallery.bounds.width
        guard w > 0 else { return }
        for (i, iv) in galleryImages.enumerated() {
            iv.frame = CGRect(x: CGFloat(i) * w, y: 0, width: w, height: galleryHeight)
        }
        gallery.contentSize = CGSize(width: w * CGFloat(galleryImages.count), height: galleryHeight)
    }

    private func updatePage(_ p: Int) {
        guard !galleryImages.isEmpty else { return }
        let idx = max(0, min(p, galleryImages.count - 1))
        pageLabel.text = "\(idx + 1) / \(galleryImages.count)"
        pagePill.isHidden = galleryImages.count < 2
        for j in [idx - 1, idx, idx + 1] where j >= 0 && j < galleryImages.count {
            if requestedPages.insert(j).inserted {
                galleryImages[j].set(nm: product.id, index: j + 1, size: "c516x688")
            }
        }
    }

    func scrollViewDidScroll(_ s: UIScrollView) {
        guard s === gallery, gallery.bounds.width > 0 else { return }
        updatePage(Int((gallery.contentOffset.x / gallery.bounds.width).rounded()))
    }

    // MARK: - Действия

    @objc private func backTapped() {
        Haptic.tap()
        navigationController?.popViewController(animated: true)
    }

    @objc private func heartTapped() {
        let fav = FavoritesStore.shared.toggle(product)
        Haptic.tap(fav ? .medium : .light)
        updateHeart(animated: true)
    }

    @objc private func favChanged() { updateHeart(animated: false) }

    private func updateHeart(animated: Bool) {
        let fav = FavoritesStore.shared.contains(product.id)
        heartButton.setTitle(fav ? "♥" : "♡", for: .normal)
        heartButton.setTitleColor(fav ? Theme.pink : Theme.textSecondary, for: .normal)
        if animated {
            heartButton.transform = CGAffineTransform(scaleX: 0.5, y: 0.5)
            UIView.animate(withDuration: 0.5, delay: 0, usingSpringWithDamping: 0.4,
                           initialSpringVelocity: 0.9, options: [], animations: {
                self.heartButton.transform = .identity
            }, completion: nil)
        }
    }

    @objc private func toggleDescription() {
        guard let label = descLabel, let toggle = descToggle else { return }
        let expand = label.numberOfLines != 0
        label.numberOfLines = expand ? 0 : 5
        toggle.setTitle(expand ? "Свернуть" : "Читать полностью", for: .normal)
        UIView.animate(withDuration: 0.3) { self.view.layoutIfNeeded() }
    }

    @objc private func buyTapped() {
        Haptic.tap(.medium)
        let page = WebPageViewController(url: product.webURL, title: "Оформление")
        navigationController?.pushViewController(page, animated: true)
    }

    @objc private func pressDown(_ b: UIButton) {
        UIView.animate(withDuration: 0.15, delay: 0, usingSpringWithDamping: 0.7, initialSpringVelocity: 0.5,
                       options: [.allowUserInteraction], animations: {
            b.transform = CGAffineTransform(scaleX: 0.96, y: 0.96)
        }, completion: nil)
    }

    @objc private func pressUp(_ b: UIButton) {
        UIView.animate(withDuration: 0.25, delay: 0, usingSpringWithDamping: 0.6, initialSpringVelocity: 0.8,
                       options: [.allowUserInteraction], animations: {
            b.transform = .identity
        }, completion: nil)
    }
}

// MARK: - Сайт внутри приложения (покупка, оформление, поиск на сайте)

final class WebPageViewController: UIViewController, HidesFloatingTabBar {
    private let url: URL
    private let pageTitle: String
    private let web = WebViewController()
    private let topBar = GradientView(colors: [Theme.pink, Theme.violet],
                                      start: CGPoint(x: 1, y: 0), end: CGPoint(x: 0, y: 1))

    override var preferredStatusBarStyle: UIStatusBarStyle { return .lightContent }

    init(url: URL, title: String) {
        self.url = url
        pageTitle = title
        super.init(nibName: nil, bundle: nil)
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .white

        web.bottomInset = 0
        addChild(web)
        web.view.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(web.view)
        web.didMove(toParent: self)

        view.addSubview(topBar)
        let back = UIButton(type: .custom)
        back.translatesAutoresizingMaskIntoConstraints = false
        back.setTitle("‹", for: .normal)
        back.titleLabel?.font = UIFont.systemFont(ofSize: 32, weight: .medium)
        back.setTitleColor(.white, for: .normal)
        back.addTarget(self, action: #selector(backTapped), for: .touchUpInside)
        let title = UILabel()
        title.translatesAutoresizingMaskIntoConstraints = false
        title.text = pageTitle
        title.font = UIFont.systemFont(ofSize: 17, weight: .bold)
        title.textColor = .white
        let reload = UIButton(type: .custom)
        reload.translatesAutoresizingMaskIntoConstraints = false
        reload.setTitle("↻", for: .normal)
        reload.titleLabel?.font = UIFont.systemFont(ofSize: 24, weight: .semibold)
        reload.setTitleColor(.white, for: .normal)
        reload.addTarget(self, action: #selector(reloadTapped), for: .touchUpInside)
        [back, title, reload].forEach { topBar.addSubview($0) }

        let safe = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            topBar.topAnchor.constraint(equalTo: view.topAnchor),
            topBar.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            topBar.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            topBar.bottomAnchor.constraint(equalTo: safe.topAnchor, constant: 52),

            back.leadingAnchor.constraint(equalTo: topBar.leadingAnchor, constant: 8),
            back.bottomAnchor.constraint(equalTo: topBar.bottomAnchor, constant: -4),
            back.widthAnchor.constraint(equalToConstant: 44),
            back.heightAnchor.constraint(equalToConstant: 44),
            reload.trailingAnchor.constraint(equalTo: topBar.trailingAnchor, constant: -8),
            reload.bottomAnchor.constraint(equalTo: topBar.bottomAnchor, constant: -4),
            reload.widthAnchor.constraint(equalToConstant: 44),
            reload.heightAnchor.constraint(equalToConstant: 44),
            title.centerXAnchor.constraint(equalTo: topBar.centerXAnchor),
            title.centerYAnchor.constraint(equalTo: back.centerYAnchor),

            web.view.topAnchor.constraint(equalTo: topBar.bottomAnchor),
            web.view.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            web.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            web.view.trailingAnchor.constraint(equalTo: view.trailingAnchor)
        ])
        web.load(url)
    }

    @objc private func backTapped() {
        Haptic.tap()
        if web.canGoBack { web.goBack() } else { navigationController?.popViewController(animated: true) }
    }

    @objc private func reloadTapped() { web.reloadPage() }
}
