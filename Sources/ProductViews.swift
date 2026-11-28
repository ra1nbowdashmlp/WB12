import UIKit

// MARK: - Карточка товара в сетке

final class ProductCell: UICollectionViewCell {
    static let reuseID = "ProductCell"

    static func height(forWidth w: CGFloat) -> CGFloat { return (w * 4 / 3).rounded() + 100 }

    private(set) var product: Product?
    private let imageView: RemoteImageView = RemoteImageView(frame: .zero)
    private let heartButton = UIButton(type: .custom)
    private let badge = UIView()
    private let badgeLabel = UILabel()
    private let priceLabel = UILabel()
    private let oldPriceLabel = UILabel()
    private let nameLabel = UILabel()
    private let ratingLabel = UILabel()
    private let skeleton = UIView()
    private var skeletonBlocks: [ShimmerView] = []

    override init(frame: CGRect) {
        super.init(frame: frame)
        contentView.addSurface(radius: 16)
        imageView.layer.cornerRadius = 16
        if #available(iOS 11.0, *) {
            imageView.layer.maskedCorners = CACornerMask([.layerMinXMinYCorner, .layerMaxXMinYCorner])
        }
        contentView.addSubview(imageView)

        heartButton.backgroundColor = UIColor.white.withAlphaComponent(0.92)
        heartButton.layer.cornerRadius = 17
        heartButton.titleLabel?.font = UIFont.systemFont(ofSize: 19)
        heartButton.addTarget(self, action: #selector(heartTapped), for: .touchUpInside)
        contentView.addSubview(heartButton)

        badge.backgroundColor = Theme.pink
        badge.layer.cornerRadius = 9
        badgeLabel.font = UIFont.systemFont(ofSize: 12, weight: .bold)
        badgeLabel.textColor = .white
        badge.addSubview(badgeLabel)
        contentView.addSubview(badge)

        priceLabel.font = UIFont.systemFont(ofSize: 17, weight: .heavy)
        contentView.addSubview(priceLabel)
        oldPriceLabel.font = UIFont.systemFont(ofSize: 12)
        oldPriceLabel.textColor = Theme.textSecondary
        contentView.addSubview(oldPriceLabel)

        nameLabel.font = UIFont.systemFont(ofSize: 13)
        nameLabel.textColor = Theme.textSecondary
        nameLabel.numberOfLines = 2
        contentView.addSubview(nameLabel)

        ratingLabel.font = UIFont.systemFont(ofSize: 12, weight: .semibold)
        ratingLabel.textColor = Theme.textSecondary
        contentView.addSubview(ratingLabel)

        skeleton.backgroundColor = .clear
        for _ in 0..<3 {
            let b = ShimmerView()
            skeletonBlocks.append(b)
            skeleton.addSubview(b)
        }
        skeleton.isHidden = true
        contentView.addSubview(skeleton)
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func layoutSubviews() {
        super.layoutSubviews()
        let w = contentView.bounds.width
        let imgH = (w * 4 / 3).rounded()
        imageView.frame = CGRect(x: 0, y: 0, width: w, height: imgH)
        heartButton.frame = CGRect(x: w - 42, y: 8, width: 34, height: 34)

        badgeLabel.sizeToFit()
        badge.frame = CGRect(x: 8, y: 8, width: badgeLabel.bounds.width + 14, height: 20)
        badgeLabel.frame = CGRect(x: 7, y: 0, width: badgeLabel.bounds.width, height: 20)

        let pw = priceLabel.sizeThatFits(CGSize(width: w, height: 22)).width
        priceLabel.frame = CGRect(x: 10, y: imgH + 9, width: min(pw, w - 20), height: 22)
        let ow = oldPriceLabel.sizeThatFits(CGSize(width: w, height: 22)).width
        oldPriceLabel.frame = CGRect(x: priceLabel.frame.maxX + 6, y: imgH + 11, width: min(ow, max(0, w - priceLabel.frame.maxX - 14)), height: 18)
        nameLabel.frame = CGRect(x: 10, y: imgH + 35, width: w - 20, height: 34)
        ratingLabel.frame = CGRect(x: 10, y: imgH + 72, width: w - 20, height: 16)

        skeleton.frame = contentView.bounds
        if skeletonBlocks.count == 3 {
            skeletonBlocks[0].frame = CGRect(x: 0, y: 0, width: w, height: imgH)
            skeletonBlocks[1].frame = CGRect(x: 10, y: imgH + 12, width: w * 0.5, height: 16)
            skeletonBlocks[2].frame = CGRect(x: 10, y: imgH + 38, width: w - 20, height: 30)
        }
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        imageView.reset()
        product = nil
    }

    func configureSkeleton() {
        product = nil
        skeleton.isHidden = false
        contentView.bringSubviewToFront(skeleton)
    }

    func configure(_ p: Product) {
        skeleton.isHidden = true
        product = p
        imageView.set(nm: p.id)

        if p.price > 0 {
            priceLabel.text = Fmt.rub(p.price)
            priceLabel.textColor = p.oldPrice != nil ? Theme.accent : Theme.textPrimary
        } else {
            priceLabel.text = "Нет в наличии"
            priceLabel.textColor = Theme.textSecondary
        }
        if let old = p.oldPrice {
            oldPriceLabel.attributedText = NSAttributedString(string: Fmt.rub(old), attributes: [
                .strikethroughStyle: NSUnderlineStyle.single.rawValue,
                .foregroundColor: Theme.textSecondary,
                .font: UIFont.systemFont(ofSize: 12)
            ])
        } else {
            oldPriceLabel.attributedText = nil
            oldPriceLabel.text = nil
        }
        nameLabel.text = p.title
        if p.feedbacks > 0 {
            ratingLabel.text = "★ " + String(format: "%.1f", p.rating).replacingOccurrences(of: ".", with: ",") + "  ·  " + Fmt.number(p.feedbacks)
        } else {
            ratingLabel.text = "Новинка"
        }
        if let d = p.discountPercent {
            badgeLabel.text = "−\(d)%"
            badge.isHidden = false
        } else {
            badge.isHidden = true
        }
        updateHeart(animated: false)
        setNeedsLayout()
    }

    private func updateHeart(animated: Bool) {
        let fav = product.map { FavoritesStore.shared.contains($0.id) } ?? false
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

    @objc private func heartTapped() {
        guard let p = product else { return }
        let fav = FavoritesStore.shared.toggle(p)
        Haptic.tap(fav ? .medium : .light)
        updateHeart(animated: true)
    }
}

// MARK: - Сетка товаров (2 колонки) с состояниями

final class ProductGridView: UIView, UICollectionViewDataSource, UICollectionViewDelegateFlowLayout {

    var onSelect: ((Product) -> Void)?
    var onNearEnd: (() -> Void)?
    var onPrimary: (() -> Void)?
    var onSecondary: (() -> Void)?

    private(set) var products: [Product] = []
    private var showingSkeleton = false
    let collection: UICollectionView

    private let stateView = UIView()
    private let stateIcon = StateIconView(glyph: "!")
    private let stateTitle = UILabel()
    private let stateMessage = UILabel()
    private let primaryButton = UIButton(type: .custom)
    private let secondaryButton = UIButton(type: .system)
    private let spinner = UIActivityIndicatorView(style: Theme.style == .standard ? .white : .gray)

    override init(frame: CGRect) {
        let layout = UICollectionViewFlowLayout()
        layout.minimumInteritemSpacing = 14
        layout.minimumLineSpacing = 18
        layout.sectionInset = UIEdgeInsets(top: 14, left: 16, bottom: 0, right: 16)
        collection = UICollectionView(frame: .zero, collectionViewLayout: layout)
        super.init(frame: frame)

        collection.translatesAutoresizingMaskIntoConstraints = false
        collection.backgroundColor = .clear
        collection.dataSource = self
        collection.delegate = self
        collection.alwaysBounceVertical = true
        collection.showsVerticalScrollIndicator = false
        collection.contentInset.bottom = 120
        collection.register(ProductCell.self, forCellWithReuseIdentifier: ProductCell.reuseID)
        addSubview(collection)

        spinner.translatesAutoresizingMaskIntoConstraints = false
        spinner.hidesWhenStopped = true
        addSubview(spinner)

        buildStateView()

        NSLayoutConstraint.activate([
            collection.topAnchor.constraint(equalTo: topAnchor),
            collection.bottomAnchor.constraint(equalTo: bottomAnchor),
            collection.leadingAnchor.constraint(equalTo: leadingAnchor),
            collection.trailingAnchor.constraint(equalTo: trailingAnchor),
            spinner.centerXAnchor.constraint(equalTo: centerXAnchor),
            spinner.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -100)
        ])
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    private func buildStateView() {
        stateView.translatesAutoresizingMaskIntoConstraints = false
        stateView.isHidden = true
        addSubview(stateView)

        stateTitle.font = UIFont.systemFont(ofSize: 20, weight: .bold)
        stateTitle.textColor = Theme.textPrimary
        stateTitle.textAlignment = .center
        stateTitle.numberOfLines = 0
        stateMessage.font = UIFont.systemFont(ofSize: 14)
        stateMessage.textColor = Theme.textSecondary
        stateMessage.textAlignment = .center
        stateMessage.numberOfLines = 0

        primaryButton.setTitleColor(.white, for: .normal)
        primaryButton.titleLabel?.font = UIFont.systemFont(ofSize: 17, weight: .semibold)
        primaryButton.contentEdgeInsets = UIEdgeInsets(top: 14, left: 36, bottom: 14, right: 36)
        primaryButton.backgroundColor = Theme.accent
        primaryButton.layer.cornerRadius = 25
        primaryButton.addTarget(self, action: #selector(primaryTapped), for: .touchUpInside)

        secondaryButton.titleLabel?.font = UIFont.systemFont(ofSize: 15, weight: .semibold)
        secondaryButton.setTitleColor(Theme.accent, for: .normal)
        secondaryButton.addTarget(self, action: #selector(secondaryTapped), for: .touchUpInside)

        let stack = UIStackView(arrangedSubviews: [stateIcon, stateTitle, stateMessage, primaryButton, secondaryButton])
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.axis = .vertical
        stack.alignment = .center
        stack.spacing = 12
        stack.setCustomSpacing(22, after: stateMessage)
        stateView.addSubview(stack)

        NSLayoutConstraint.activate([
            stateView.topAnchor.constraint(equalTo: topAnchor),
            stateView.bottomAnchor.constraint(equalTo: bottomAnchor),
            stateView.leadingAnchor.constraint(equalTo: leadingAnchor),
            stateView.trailingAnchor.constraint(equalTo: trailingAnchor),
            stack.centerXAnchor.constraint(equalTo: stateView.centerXAnchor),
            stack.centerYAnchor.constraint(equalTo: stateView.centerYAnchor, constant: -50),
            stack.leadingAnchor.constraint(greaterThanOrEqualTo: stateView.leadingAnchor, constant: 28),
            stack.trailingAnchor.constraint(lessThanOrEqualTo: stateView.trailingAnchor, constant: -28)
        ])
    }

    @objc private func primaryTapped() { onPrimary?() }
    @objc private func secondaryTapped() { onSecondary?() }

    // MARK: API

    func showSkeleton() {
        showingSkeleton = true
        products = []
        hideState()
        collection.reloadData()
        collection.setContentOffset(CGPoint(x: 0, y: -collection.contentInset.top), animated: false)
    }

    func setProducts(_ items: [Product]) {
        showingSkeleton = false
        products = items
        hideState()
        collection.reloadData()
    }

    func append(_ more: [Product]) {
        guard !more.isEmpty, !showingSkeleton else { return }
        let start = products.count
        products.append(contentsOf: more)
        let paths = (start..<products.count).map { IndexPath(item: $0, section: 0) }
        collection.performBatchUpdates({ self.collection.insertItems(at: paths) }, completion: nil)
    }

    func setLoadingMore(_ on: Bool) {
        if on { spinner.startAnimating() } else { spinner.stopAnimating() }
    }

    func showState(glyph: String, title: String, message: String, primary: String? = nil, secondary: String? = nil) {
        showingSkeleton = false
        products = []
        collection.reloadData()
        stateIcon.setGlyph(glyph)
        stateTitle.text = title
        stateMessage.text = message
        primaryButton.setTitle(primary, for: .normal)
        primaryButton.isHidden = primary == nil
        secondaryButton.setTitle(secondary, for: .normal)
        secondaryButton.isHidden = secondary == nil
        stateView.alpha = 0
        stateView.isHidden = false
        UIView.animate(withDuration: 0.3) { self.stateView.alpha = 1 }
    }

    func hideState() { stateView.isHidden = true }

    // MARK: DataSource / Layout

    func collectionView(_ cv: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return showingSkeleton ? 6 : products.count
    }

    func collectionView(_ cv: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = cv.dequeueReusableCell(withReuseIdentifier: ProductCell.reuseID, for: indexPath) as! ProductCell
        if showingSkeleton {
            cell.configureSkeleton()
        } else if indexPath.item < products.count {
            cell.configure(products[indexPath.item])
        }
        return cell
    }

    func collectionView(_ cv: UICollectionView, layout l: UICollectionViewLayout,
                        sizeForItemAt indexPath: IndexPath) -> CGSize {
        let w = floor((cv.bounds.width - 16 * 2 - 14) / 2)
        return CGSize(width: w, height: ProductCell.height(forWidth: w))
    }

    func collectionView(_ cv: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        guard !showingSkeleton, indexPath.item < products.count else { return }
        Haptic.tap()
        onSelect?(products[indexPath.item])
    }

    func collectionView(_ cv: UICollectionView, willDisplay cell: UICollectionViewCell, forItemAt indexPath: IndexPath) {
        if !showingSkeleton && indexPath.item >= products.count - 6 { onNearEnd?() }
    }
}

// MARK: - Горизонтальная лента товаров (для главной)

final class ProductRowView: UIView, UICollectionViewDataSource, UICollectionViewDelegateFlowLayout {
    static let itemWidth: CGFloat = 148
    static var rowHeight: CGFloat { return ProductCell.height(forWidth: itemWidth) + 8 }

    var onSelect: ((Product) -> Void)?
    var onRetry: (() -> Void)?

    private var products: [Product] = []
    private var loading = true
    private let collection: UICollectionView
    private let errorButton = UIButton(type: .custom)

    override init(frame: CGRect) {
        let layout = UICollectionViewFlowLayout()
        layout.scrollDirection = .horizontal
        layout.minimumLineSpacing = 12
        layout.sectionInset = UIEdgeInsets(top: 0, left: 20, bottom: 0, right: 20)
        collection = UICollectionView(frame: .zero, collectionViewLayout: layout)
        super.init(frame: frame)
        translatesAutoresizingMaskIntoConstraints = false

        collection.translatesAutoresizingMaskIntoConstraints = false
        collection.backgroundColor = .clear
        collection.showsHorizontalScrollIndicator = false
        collection.alwaysBounceHorizontal = true
        collection.dataSource = self
        collection.delegate = self
        collection.register(ProductCell.self, forCellWithReuseIdentifier: ProductCell.reuseID)
        addSubview(collection)

        errorButton.translatesAutoresizingMaskIntoConstraints = false
        errorButton.titleLabel?.numberOfLines = 0
        errorButton.titleLabel?.textAlignment = .center
        errorButton.titleLabel?.font = UIFont.systemFont(ofSize: 14)
        errorButton.setTitleColor(Theme.textSecondary, for: .normal)
        errorButton.layer.cornerRadius = 18
        errorButton.addSurface(radius: 18)
        errorButton.isHidden = true
        errorButton.addTarget(self, action: #selector(retryTapped), for: .touchUpInside)
        addSubview(errorButton)

        NSLayoutConstraint.activate([
            heightAnchor.constraint(equalToConstant: ProductRowView.rowHeight),
            collection.topAnchor.constraint(equalTo: topAnchor),
            collection.bottomAnchor.constraint(equalTo: bottomAnchor),
            collection.leadingAnchor.constraint(equalTo: leadingAnchor, constant: -20),
            collection.trailingAnchor.constraint(equalTo: trailingAnchor, constant: 20),
            errorButton.topAnchor.constraint(equalTo: topAnchor),
            errorButton.leadingAnchor.constraint(equalTo: leadingAnchor),
            errorButton.trailingAnchor.constraint(equalTo: trailingAnchor),
            errorButton.heightAnchor.constraint(equalToConstant: 90)
        ])
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    @objc private func retryTapped() { onRetry?() }

    func showLoading() {
        loading = true
        errorButton.isHidden = true
        collection.isHidden = false
        collection.reloadData()
    }

    func set(_ items: [Product]) {
        loading = false
        products = items
        errorButton.isHidden = true
        collection.isHidden = false
        collection.alpha = 0
        collection.reloadData()
        UIView.animate(withDuration: 0.35) { self.collection.alpha = 1 }
    }

    func showError(_ text: String) {
        loading = false
        products = []
        collection.isHidden = true
        errorButton.setTitle("Не удалось загрузить\n\(text)\nНажмите, чтобы повторить", for: .normal)
        errorButton.isHidden = false
    }

    func collectionView(_ cv: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return loading ? 4 : products.count
    }

    func collectionView(_ cv: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = cv.dequeueReusableCell(withReuseIdentifier: ProductCell.reuseID, for: indexPath) as! ProductCell
        if loading { cell.configureSkeleton() } else { cell.configure(products[indexPath.item]) }
        return cell
    }

    func collectionView(_ cv: UICollectionView, layout l: UICollectionViewLayout,
                        sizeForItemAt indexPath: IndexPath) -> CGSize {
        return CGSize(width: ProductRowView.itemWidth, height: ProductCell.height(forWidth: ProductRowView.itemWidth))
    }

    func collectionView(_ cv: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        guard !loading, indexPath.item < products.count else { return }
        Haptic.tap()
        onSelect?(products[indexPath.item])
    }
}
