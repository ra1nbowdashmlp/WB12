import UIKit

enum Theme {
    static let site = "https://www.wildberries.ru"
    static let lastURLKey = "lastURL"
    static let recentsKey = "recentSearches"

    static let pink = UIColor(red: 1.0, green: 0.31, blue: 0.85, alpha: 1)
    static let purple = UIColor(red: 0.72, green: 0.16, blue: 0.95, alpha: 1)
    static let violet = UIColor(red: 0.42, green: 0.0, blue: 1.0, alpha: 1)
    static let background = UIColor(red: 0.96, green: 0.95, blue: 0.99, alpha: 1)
    static let textPrimary = UIColor(red: 0.10, green: 0.07, blue: 0.20, alpha: 1)
    static let textSecondary = UIColor(red: 0.46, green: 0.43, blue: 0.60, alpha: 1)
    static let shadow = UIColor(red: 0.30, green: 0.10, blue: 0.60, alpha: 1)

    static func url(_ path: String) -> URL { return URL(string: site + path)! }
    static var homeURL: URL { return url("/") }
    static var cartURL: URL { return url("/lk/basket") }
    static var favoritesURL: URL { return url("/lk/favorites") }
    static var ordersURL: URL { return url("/lk/myorders/delivery") }
    static var profileURL: URL { return url("/lk") }

    static func searchURL(_ query: String) -> URL {
        var allowed = CharacterSet.urlQueryAllowed
        allowed.remove(charactersIn: "&+=#")
        let enc = query.addingPercentEncoding(withAllowedCharacters: allowed) ?? query
        return URL(string: site + "/catalog/0/search.aspx?search=" + enc)!
    }
}

enum Haptic {
    static func tap(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .light) {
        UIImpactFeedbackGenerator(style: style).impactOccurred()
    }
}

// MARK: - Градиент

final class GradientView: UIView {
    override class var layerClass: AnyClass { return CAGradientLayer.self }

    init(colors: [UIColor],
         start: CGPoint = CGPoint(x: 0, y: 0),
         end: CGPoint = CGPoint(x: 1, y: 1)) {
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        if let g = layer as? CAGradientLayer {
            g.colors = colors.map { $0.cgColor }
            g.startPoint = start
            g.endPoint = end
        }
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    /// «Дыхание» — плавный переход цветов туда-обратно.
    func startBreathing(to colors: [UIColor], duration: CFTimeInterval = 4) {
        guard let g = layer as? CAGradientLayer else { return }
        let a = CABasicAnimation(keyPath: "colors")
        a.fromValue = g.colors
        a.toValue = colors.map { $0.cgColor }
        a.duration = duration
        a.autoreverses = true
        a.repeatCount = .infinity
        a.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        g.add(a, forKey: "breath")
    }
}

// MARK: - Шиммер (скелетон загрузки)

final class ShimmerView: UIView {
    override class var layerClass: AnyClass { return CAGradientLayer.self }

    override init(frame: CGRect) {
        super.init(frame: frame)
        let base = UIColor(red: 0.91, green: 0.89, blue: 0.96, alpha: 1)
        let hi = UIColor(red: 0.98, green: 0.97, blue: 1.0, alpha: 1)
        if let g = layer as? CAGradientLayer {
            g.colors = [base.cgColor, hi.cgColor, base.cgColor]
            g.startPoint = CGPoint(x: 0, y: 0.5)
            g.endPoint = CGPoint(x: 1, y: 0.5)
            g.locations = [0, 0.5, 1]
        }
        layer.cornerRadius = 16
        clipsToBounds = true
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        if window != nil { startAnimating() }
    }

    func startAnimating() {
        guard let g = layer as? CAGradientLayer else { return }
        g.removeAnimation(forKey: "shimmer")
        let a = CABasicAnimation(keyPath: "locations")
        a.fromValue = [-0.6, -0.3, 0.0]
        a.toValue = [1.0, 1.3, 1.6]
        a.duration = 1.3
        a.repeatCount = .infinity
        g.add(a, forKey: "shimmer")
    }
}

final class SkeletonView: UIView {
    private var blocks: [ShimmerView] = []

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .white
        for _ in 0..<8 {
            let b = ShimmerView()
            blocks.append(b)
            addSubview(b)
        }
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func layoutSubviews() {
        super.layoutSubviews()
        let w = bounds.width
        let m: CGFloat = 16
        blocks[0].frame = CGRect(x: m, y: 12, width: w - 2 * m, height: 44)
        blocks[1].frame = CGRect(x: m, y: 68, width: w - 2 * m, height: 150)
        let cw = (w - 3 * m) / 2
        var y: CGFloat = 234
        for row in 0..<3 {
            for col in 0..<2 {
                let i = 2 + row * 2 + col
                blocks[i].frame = CGRect(x: m + CGFloat(col) * (cw + m), y: y, width: cw, height: 190)
            }
            y += 206
        }
    }
}

// MARK: - Полоска прогресса

final class GradientProgressBar: UIView {
    private let fill = GradientView(colors: [Theme.pink, Theme.violet],
                                    start: CGPoint(x: 0, y: 0.5), end: CGPoint(x: 1, y: 0.5))
    private var progress: CGFloat = 0

    override init(frame: CGRect) {
        super.init(frame: frame)
        translatesAutoresizingMaskIntoConstraints = false
        isUserInteractionEnabled = false
        fill.translatesAutoresizingMaskIntoConstraints = true
        addSubview(fill)
        alpha = 0
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func setProgress(_ p: CGFloat) {
        progress = p
        if p < 1 { alpha = 1 }
        UIView.animate(withDuration: 0.25) {
            self.fill.frame = CGRect(x: 0, y: 0, width: self.bounds.width * p, height: self.bounds.height)
        }
        if p >= 1 {
            UIView.animate(withDuration: 0.3, delay: 0.3, options: [], animations: {
                self.alpha = 0
            }, completion: { _ in
                if self.progress >= 1 {
                    self.fill.frame = CGRect(x: 0, y: 0, width: 0, height: self.bounds.height)
                }
            })
        }
    }
}

// MARK: - Базовый «нажимаемый» контрол

class PressableControl: UIControl {
    var shadowCornerRadius: CGFloat = 20

    override init(frame: CGRect) {
        super.init(frame: frame)
        translatesAutoresizingMaskIntoConstraints = false
        layer.shadowColor = Theme.shadow.cgColor
        layer.shadowOpacity = 0.14
        layer.shadowRadius = 14
        layer.shadowOffset = CGSize(width: 0, height: 6)
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func layoutSubviews() {
        super.layoutSubviews()
        layer.shadowPath = UIBezierPath(roundedRect: bounds, cornerRadius: shadowCornerRadius).cgPath
    }

    override var isHighlighted: Bool {
        didSet {
            UIView.animate(withDuration: 0.18, delay: 0,
                           usingSpringWithDamping: 0.7, initialSpringVelocity: 0.5,
                           options: [.allowUserInteraction, .beginFromCurrentState], animations: {
                self.transform = self.isHighlighted ? CGAffineTransform(scaleX: 0.95, y: 0.95) : .identity
            }, completion: nil)
        }
    }
}

// MARK: - Карточка (горизонтальная)

final class CardView: PressableControl {
    var onTap: (() -> Void)?

    init(icon: String, title: String, subtitle: String, filled: Bool = false) {
        super.init(frame: .zero)
        shadowCornerRadius = 22

        let container: UIView
        if filled {
            container = GradientView(colors: [Theme.pink, Theme.violet],
                                     start: CGPoint(x: 1, y: 0), end: CGPoint(x: 0, y: 1))
        } else {
            container = UIView()
            container.backgroundColor = .white
        }
        container.translatesAutoresizingMaskIntoConstraints = false
        container.layer.cornerRadius = 22
        container.clipsToBounds = true
        container.isUserInteractionEnabled = false
        addSubview(container)

        let badge = UIView()
        badge.translatesAutoresizingMaskIntoConstraints = false
        badge.layer.cornerRadius = 16
        badge.backgroundColor = filled ? UIColor.white.withAlphaComponent(0.22)
                                       : Theme.purple.withAlphaComponent(0.12)
        let iconLabel = UILabel()
        iconLabel.translatesAutoresizingMaskIntoConstraints = false
        iconLabel.text = icon
        iconLabel.font = UIFont.systemFont(ofSize: 26)
        badge.addSubview(iconLabel)

        let titleLabel = UILabel()
        titleLabel.text = title
        titleLabel.font = UIFont.systemFont(ofSize: 17, weight: .bold)
        titleLabel.textColor = filled ? .white : Theme.textPrimary

        let subtitleLabel = UILabel()
        subtitleLabel.text = subtitle
        subtitleLabel.font = UIFont.systemFont(ofSize: 13)
        subtitleLabel.numberOfLines = 0
        subtitleLabel.textColor = filled ? UIColor.white.withAlphaComponent(0.85) : Theme.textSecondary

        let texts = UIStackView(arrangedSubviews: [titleLabel, subtitleLabel])
        texts.axis = .vertical
        texts.spacing = 3

        let arrow = UILabel()
        arrow.text = "›"
        arrow.font = UIFont.systemFont(ofSize: 30, weight: .light)
        arrow.textColor = filled ? UIColor.white.withAlphaComponent(0.9) : Theme.textSecondary
        arrow.setContentHuggingPriority(.required, for: .horizontal)

        let row = UIStackView(arrangedSubviews: [badge, texts, arrow])
        row.translatesAutoresizingMaskIntoConstraints = false
        row.axis = .horizontal
        row.alignment = .center
        row.spacing = 14
        row.isLayoutMarginsRelativeArrangement = true
        row.layoutMargins = UIEdgeInsets(top: 16, left: 16, bottom: 16, right: 18)
        row.isUserInteractionEnabled = false
        container.addSubview(row)

        NSLayoutConstraint.activate([
            container.topAnchor.constraint(equalTo: topAnchor),
            container.bottomAnchor.constraint(equalTo: bottomAnchor),
            container.leadingAnchor.constraint(equalTo: leadingAnchor),
            container.trailingAnchor.constraint(equalTo: trailingAnchor),
            row.topAnchor.constraint(equalTo: container.topAnchor),
            row.bottomAnchor.constraint(equalTo: container.bottomAnchor),
            row.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            row.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            badge.widthAnchor.constraint(equalToConstant: 52),
            badge.heightAnchor.constraint(equalToConstant: 52),
            iconLabel.centerXAnchor.constraint(equalTo: badge.centerXAnchor),
            iconLabel.centerYAnchor.constraint(equalTo: badge.centerYAnchor)
        ])
        addTarget(self, action: #selector(tapped), for: .touchUpInside)
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    @objc private func tapped() { Haptic.tap(); onTap?() }
}

// MARK: - Плитка (вертикальная)

final class TileView: PressableControl {
    var onTap: (() -> Void)?

    init(icon: String, title: String, subtitle: String) {
        super.init(frame: .zero)
        shadowCornerRadius = 24

        let container = UIView()
        container.translatesAutoresizingMaskIntoConstraints = false
        container.backgroundColor = .white
        container.layer.cornerRadius = 24
        container.clipsToBounds = true
        container.isUserInteractionEnabled = false
        addSubview(container)

        let badge = GradientView(colors: [Theme.pink.withAlphaComponent(0.20), Theme.violet.withAlphaComponent(0.20)],
                                 start: CGPoint(x: 1, y: 0), end: CGPoint(x: 0, y: 1))
        badge.layer.cornerRadius = 16
        badge.clipsToBounds = true
        container.addSubview(badge)

        let iconLabel = UILabel()
        iconLabel.translatesAutoresizingMaskIntoConstraints = false
        iconLabel.text = icon
        iconLabel.font = UIFont.systemFont(ofSize: 26)
        badge.addSubview(iconLabel)

        let titleLabel = UILabel()
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.text = title
        titleLabel.font = UIFont.systemFont(ofSize: 16, weight: .bold)
        titleLabel.textColor = Theme.textPrimary
        container.addSubview(titleLabel)

        let subLabel = UILabel()
        subLabel.translatesAutoresizingMaskIntoConstraints = false
        subLabel.text = subtitle
        subLabel.font = UIFont.systemFont(ofSize: 12)
        subLabel.textColor = Theme.textSecondary
        container.addSubview(subLabel)

        NSLayoutConstraint.activate([
            container.topAnchor.constraint(equalTo: topAnchor),
            container.bottomAnchor.constraint(equalTo: bottomAnchor),
            container.leadingAnchor.constraint(equalTo: leadingAnchor),
            container.trailingAnchor.constraint(equalTo: trailingAnchor),

            badge.topAnchor.constraint(equalTo: container.topAnchor, constant: 16),
            badge.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 16),
            badge.widthAnchor.constraint(equalToConstant: 48),
            badge.heightAnchor.constraint(equalToConstant: 48),
            iconLabel.centerXAnchor.constraint(equalTo: badge.centerXAnchor),
            iconLabel.centerYAnchor.constraint(equalTo: badge.centerYAnchor),

            titleLabel.topAnchor.constraint(equalTo: badge.bottomAnchor, constant: 12),
            titleLabel.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 16),
            titleLabel.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -10),
            subLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 2),
            subLabel.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 16),
            subLabel.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -10),

            heightAnchor.constraint(equalToConstant: 134)
        ])
        addTarget(self, action: #selector(tapped), for: .touchUpInside)
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    @objc private func tapped() { Haptic.tap(); onTap?() }
}

// MARK: - Чип

final class ChipControl: PressableControl {
    var onTap: ((String) -> Void)?
    let query: String

    init(text: String, query: String, tinted: Bool = false) {
        self.query = query
        super.init(frame: .zero)
        shadowCornerRadius = 20
        layer.shadowOpacity = 0.08
        layer.shadowRadius = 8
        layer.shadowOffset = CGSize(width: 0, height: 3)

        let bg = UIView()
        bg.translatesAutoresizingMaskIntoConstraints = false
        bg.backgroundColor = tinted ? Theme.purple.withAlphaComponent(0.12) : .white
        bg.layer.cornerRadius = 20
        bg.isUserInteractionEnabled = false
        addSubview(bg)

        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.text = text
        label.font = UIFont.systemFont(ofSize: 15, weight: .semibold)
        label.textColor = tinted ? Theme.purple : Theme.textPrimary
        label.isUserInteractionEnabled = false
        addSubview(label)

        NSLayoutConstraint.activate([
            bg.topAnchor.constraint(equalTo: topAnchor),
            bg.bottomAnchor.constraint(equalTo: bottomAnchor),
            bg.leadingAnchor.constraint(equalTo: leadingAnchor),
            bg.trailingAnchor.constraint(equalTo: trailingAnchor),
            label.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 16),
            label.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -16),
            label.topAnchor.constraint(equalTo: topAnchor, constant: 10),
            label.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -10)
        ])
        addTarget(self, action: #selector(tapped), for: .touchUpInside)
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    @objc private func tapped() { Haptic.tap(); onTap?(query) }
}
