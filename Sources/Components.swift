import UIKit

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

// MARK: - Поверхность (карточка) в трёх стилях

final class SurfaceView: UIView {
    var cornerRadius: CGFloat
    var corners: CACornerMask = [.layerMinXMinYCorner, .layerMaxXMinYCorner, .layerMinXMaxYCorner, .layerMaxXMaxYCorner]
    private let flat: Bool
    private let blurry: Bool
    private let gradient = CAGradientLayer()
    private let sheen = CAGradientLayer()
    private let stitch = CAShapeLayer()
    private var blurView: UIVisualEffectView?

    init(cornerRadius: CGFloat = 20, flat: Bool = false, blurry: Bool = false) {
        self.cornerRadius = cornerRadius
        self.flat = flat
        self.blurry = blurry
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        isUserInteractionEnabled = false
        layer.addSublayer(gradient)
        layer.addSublayer(stitch)
        restyle()
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func restyle() {
        blurView?.removeFromSuperview()
        blurView = nil
        sheen.removeFromSuperlayer()
        gradient.isHidden = true
        stitch.isHidden = true
        layer.cornerRadius = cornerRadius
        layer.borderWidth = 0
        layer.shadowOpacity = 0
        if #available(iOS 11.0, *) { layer.maskedCorners = corners }

        switch Theme.style {
        case .standard:
            backgroundColor = Theme.card
            layer.borderWidth = 0.5
            layer.borderColor = Theme.separator.cgColor

        case .glass:
            backgroundColor = rgb(1, 1, 1, blurry ? 0.10 : 0.50)
            sheen.colors = [rgb(1, 1, 1, 0.65).cgColor, rgb(1, 1, 1, 0.08).cgColor]
            sheen.startPoint = CGPoint(x: 0, y: 0)
            sheen.endPoint = CGPoint(x: 0.7, y: 1)
            sheen.cornerRadius = cornerRadius
            if #available(iOS 11.0, *) { sheen.maskedCorners = corners }
            if blurry {
                let v = UIVisualEffectView(effect: UIBlurEffect(style: .extraLight))
                v.frame = bounds
                v.autoresizingMask = [.flexibleWidth, .flexibleHeight]
                v.layer.cornerRadius = cornerRadius
                v.clipsToBounds = true
                if #available(iOS 11.0, *) { v.layer.maskedCorners = corners }
                insertSubview(v, at: 0)
                blurView = v
                v.contentView.layer.addSublayer(sheen)
            } else {
                layer.insertSublayer(sheen, at: 0)
            }
            layer.borderWidth = 1
            layer.borderColor = rgb(1, 1, 1, 0.8).cgColor
            if !flat {
                layer.shadowColor = Theme.shadow.cgColor
                layer.shadowOpacity = 0.16
                layer.shadowRadius = 16
                layer.shadowOffset = CGSize(width: 0, height: 8)
            }

        case .skeuo:
            backgroundColor = Theme.card
            gradient.isHidden = false
            gradient.colors = [rgb(1.0, 0.99, 0.96).cgColor, rgb(0.89, 0.86, 0.79).cgColor]
            gradient.startPoint = CGPoint(x: 0.5, y: 0)
            gradient.endPoint = CGPoint(x: 0.5, y: 1)
            gradient.cornerRadius = cornerRadius
            if #available(iOS 11.0, *) { gradient.maskedCorners = corners }
            layer.borderWidth = 1
            layer.borderColor = rgb(0.50, 0.42, 0.32).cgColor
            stitch.isHidden = false
            stitch.fillColor = nil
            stitch.strokeColor = rgb(0.55, 0.45, 0.33, 0.6).cgColor
            stitch.lineWidth = 1
            stitch.lineDashPattern = [4, 3]
            if !flat {
                layer.shadowColor = Theme.shadow.cgColor
                layer.shadowOpacity = 0.32
                layer.shadowRadius = 3
                layer.shadowOffset = CGSize(width: 0, height: 2)
            }
        }
        setNeedsLayout()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        gradient.frame = bounds
        sheen.frame = bounds
        stitch.frame = bounds
        stitch.path = UIBezierPath(roundedRect: bounds.insetBy(dx: 4, dy: 4),
                                   cornerRadius: max(cornerRadius - 4, 2)).cgPath
        layer.shadowPath = UIBezierPath(roundedRect: bounds, cornerRadius: cornerRadius).cgPath
    }
}

extension UIView {
    @discardableResult
    func addSurface(radius: CGFloat = 20, flat: Bool = false, blurry: Bool = false,
                    corners: CACornerMask? = nil) -> SurfaceView {
        let s = SurfaceView(cornerRadius: radius, flat: flat, blurry: blurry)
        if let c = corners {
            s.corners = c
            s.restyle()
        }
        insertSubview(s, at: 0)
        NSLayoutConstraint.activate([
            s.topAnchor.constraint(equalTo: topAnchor),
            s.bottomAnchor.constraint(equalTo: bottomAnchor),
            s.leadingAnchor.constraint(equalTo: leadingAnchor),
            s.trailingAnchor.constraint(equalTo: trailingAnchor)
        ])
        return s
    }
}

// MARK: - Фон экрана по стилю

enum Linen {
    static let image: UIImage = {
        let size = CGSize(width: 96, height: 96)
        UIGraphicsBeginImageContextWithOptions(size, true, 0)
        defer { UIGraphicsEndImageContext() }
        guard let ctx = UIGraphicsGetCurrentContext() else { return UIImage() }
        rgb(0.89, 0.86, 0.79).setFill()
        ctx.fill(CGRect(origin: .zero, size: size))
        for i in stride(from: 0, to: 96, by: 2) {
            rgb(0.45, 0.36, 0.25, 0.06).setFill()
            ctx.fill(CGRect(x: 0, y: CGFloat(i), width: 96, height: 1))
            ctx.fill(CGRect(x: CGFloat(i), y: 0, width: 1, height: 96))
        }
        for _ in 0..<420 {
            let dark = Bool.random()
            (dark ? rgb(0.35, 0.27, 0.18, 0.10) : rgb(1, 1, 1, 0.18)).setFill()
            ctx.fill(CGRect(x: CGFloat.random(in: 0..<96), y: CGFloat.random(in: 0..<96), width: 1, height: 1))
        }
        return UIGraphicsGetImageFromCurrentImageContext() ?? UIImage()
    }()
}

final class StyleBackgroundView: UIView {
    private let base = CAGradientLayer()
    private let blob1 = CAGradientLayer()
    private let blob2 = CAGradientLayer()
    private let blob3 = CAGradientLayer()

    private func setupBlob(_ b: CAGradientLayer, _ c: UIColor) {
        b.type = .radial
        b.colors = [c.cgColor, c.withAlphaComponent(0).cgColor]
        b.startPoint = CGPoint(x: 0.5, y: 0.5)
        b.endPoint = CGPoint(x: 1, y: 1)
        layer.addSublayer(b)
    }

    init() {
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        isUserInteractionEnabled = false
        switch Theme.style {
        case .standard:
            backgroundColor = Theme.background
            setupBlob(blob1, rgb(0.62, 0.20, 0.92, 0.28))
        case .glass:
            base.colors = [rgb(0.93, 0.90, 1.0).cgColor, rgb(0.86, 0.93, 1.0).cgColor, rgb(1.0, 0.90, 0.96).cgColor]
            base.startPoint = CGPoint(x: 0, y: 0)
            base.endPoint = CGPoint(x: 1, y: 1)
            layer.addSublayer(base)
            setupBlob(blob1, rgb(1.0, 0.35, 0.80, 0.55))
            setupBlob(blob2, rgb(0.35, 0.55, 1.0, 0.50))
            setupBlob(blob3, rgb(0.70, 0.30, 1.0, 0.45))
        case .skeuo:
            backgroundColor = UIColor(patternImage: Linen.image)
        }
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func layoutSubviews() {
        super.layoutSubviews()
        let w = bounds.width, h = bounds.height
        base.frame = bounds
        switch Theme.style {
        case .standard:
            blob1.frame = CGRect(x: -80, y: -140, width: 460, height: 460)
        case .glass:
            blob1.frame = CGRect(x: -100, y: -100, width: 420, height: 420)
            blob2.frame = CGRect(x: w - 260, y: h * 0.30, width: 420, height: 420)
            blob3.frame = CGRect(x: -140, y: h - 340, width: 460, height: 460)
        case .skeuo:
            break
        }
    }
}

extension UIViewController {
    /// Ставит фон текущего стиля под всё содержимое экрана.
    func installBackground() {
        view.backgroundColor = Theme.background
        let bg = StyleBackgroundView()
        view.insertSubview(bg, at: 0)
        NSLayoutConstraint.activate([
            bg.topAnchor.constraint(equalTo: view.topAnchor),
            bg.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            bg.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            bg.trailingAnchor.constraint(equalTo: view.trailingAnchor)
        ])
    }
}

// MARK: - Шиммер (скелетон загрузки)

final class ShimmerView: UIView {
    override class var layerClass: AnyClass { return CAGradientLayer.self }

    override init(frame: CGRect) {
        super.init(frame: frame)
        let dark = Theme.style == .standard
        let base = dark ? rgb(0.17, 0.17, 0.21) : rgb(0.91, 0.89, 0.96)
        let hi = dark ? rgb(0.26, 0.26, 0.32) : rgb(0.98, 0.97, 1.0)
        if let g = layer as? CAGradientLayer {
            g.colors = [base.cgColor, hi.cgColor, base.cgColor]
            g.startPoint = CGPoint(x: 0, y: 0.5)
            g.endPoint = CGPoint(x: 1, y: 0.5)
            g.locations = [0, 0.5, 1]
        }
        layer.cornerRadius = 12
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
        backgroundColor = Theme.style == .standard ? Theme.background : .white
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

// MARK: - Нажимаемый контрол

class PressableControl: UIControl {
    override init(frame: CGRect) {
        super.init(frame: frame)
        translatesAutoresizingMaskIntoConstraints = false
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override var isHighlighted: Bool {
        didSet {
            UIView.animate(withDuration: 0.18, delay: 0,
                           usingSpringWithDamping: 0.7, initialSpringVelocity: 0.5,
                           options: [.allowUserInteraction, .beginFromCurrentState], animations: {
                self.transform = self.isHighlighted ? CGAffineTransform(scaleX: 0.96, y: 0.96) : .identity
            }, completion: nil)
        }
    }
}

/// Чип без эмодзи: просто текст в «таблетке».
final class ChipControl: PressableControl {
    var onTap: ((String) -> Void)?
    let query: String

    init(text: String, query: String, tinted: Bool = false) {
        self.query = query
        super.init(frame: .zero)

        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.text = text
        label.font = UIFont.systemFont(ofSize: 15, weight: .semibold)
        label.isUserInteractionEnabled = false
        if tinted {
            let bg = UIView()
            bg.translatesAutoresizingMaskIntoConstraints = false
            bg.isUserInteractionEnabled = false
            bg.backgroundColor = Theme.accent.withAlphaComponent(0.18)
            bg.layer.cornerRadius = 20
            bg.layer.borderWidth = 1
            bg.layer.borderColor = Theme.accent.withAlphaComponent(0.6).cgColor
            addSubview(bg)
            NSLayoutConstraint.activate([
                bg.topAnchor.constraint(equalTo: topAnchor), bg.bottomAnchor.constraint(equalTo: bottomAnchor),
                bg.leadingAnchor.constraint(equalTo: leadingAnchor), bg.trailingAnchor.constraint(equalTo: trailingAnchor)
            ])
            label.textColor = Theme.accent
        } else {
            addSurface(radius: 20, flat: true)
            label.textColor = Theme.textPrimary
        }
        addSubview(label)
        NSLayoutConstraint.activate([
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

/// Строка меню (профиль, настройки).
final class ListRowControl: PressableControl {
    var onTap: (() -> Void)?

    init(title: String, subtitle: String? = nil, destructive: Bool = false) {
        super.init(frame: .zero)
        addSurface(radius: 18)

        let t = UILabel()
        t.text = title
        t.font = UIFont.systemFont(ofSize: 17, weight: .semibold)
        t.textColor = destructive ? rgb(0.95, 0.30, 0.38) : Theme.textPrimary
        let texts = UIStackView(arrangedSubviews: [t])
        texts.axis = .vertical
        texts.spacing = 3
        if let sub = subtitle {
            let s = UILabel()
            s.text = sub
            s.font = UIFont.systemFont(ofSize: 13)
            s.textColor = Theme.textSecondary
            s.numberOfLines = 0
            texts.addArrangedSubview(s)
        }
        let arrow = UILabel()
        arrow.text = "›"
        arrow.font = UIFont.systemFont(ofSize: 28, weight: .light)
        arrow.textColor = Theme.textSecondary
        arrow.setContentHuggingPriority(.required, for: .horizontal)

        let row = UIStackView(arrangedSubviews: [texts, arrow])
        row.translatesAutoresizingMaskIntoConstraints = false
        row.axis = .horizontal
        row.alignment = .center
        row.spacing = 10
        row.isLayoutMarginsRelativeArrangement = true
        row.layoutMargins = UIEdgeInsets(top: 16, left: 18, bottom: 16, right: 16)
        row.isUserInteractionEnabled = false
        addSubview(row)
        NSLayoutConstraint.activate([
            row.topAnchor.constraint(equalTo: topAnchor), row.bottomAnchor.constraint(equalTo: bottomAnchor),
            row.leadingAnchor.constraint(equalTo: leadingAnchor), row.trailingAnchor.constraint(equalTo: trailingAnchor)
        ])
        addTarget(self, action: #selector(tapped), for: .touchUpInside)
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    @objc private func tapped() { Haptic.tap(); onTap?() }
}

/// Круглая иконка-символ для пустых состояний (вместо эмодзи).
final class StateIconView: UIView {
    private let label = UILabel()

    init(glyph: String) {
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        let bg = GradientView(colors: [Theme.pink, Theme.violet], start: CGPoint(x: 1, y: 0), end: CGPoint(x: 0, y: 1))
        bg.layer.cornerRadius = 42
        bg.clipsToBounds = true
        addSubview(bg)
        label.translatesAutoresizingMaskIntoConstraints = false
        label.text = glyph
        label.font = UIFont.systemFont(ofSize: 40, weight: .bold)
        label.textColor = .white
        addSubview(label)
        NSLayoutConstraint.activate([
            widthAnchor.constraint(equalToConstant: 84), heightAnchor.constraint(equalToConstant: 84),
            bg.topAnchor.constraint(equalTo: topAnchor), bg.bottomAnchor.constraint(equalTo: bottomAnchor),
            bg.leadingAnchor.constraint(equalTo: leadingAnchor), bg.trailingAnchor.constraint(equalTo: trailingAnchor),
            label.centerXAnchor.constraint(equalTo: centerXAnchor), label.centerYAnchor.constraint(equalTo: centerYAnchor)
        ])
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func setGlyph(_ g: String) { label.text = g }
}
