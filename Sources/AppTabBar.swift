import UIKit

enum TabIconKind { case catalog, heart, cart, profile }

/// Линейные иконки, нарисованные кодом (без эмодзи).
final class TabIconView: UIView {
    private let shape = CAShapeLayer()

    init(kind: TabIconKind) {
        super.init(frame: CGRect(x: 0, y: 0, width: 28, height: 28))
        isUserInteractionEnabled = false
        shape.frame = bounds
        shape.fillColor = nil
        shape.lineWidth = 2.1
        shape.lineCap = .round
        shape.lineJoin = .round
        shape.path = TabIconView.path(for: kind).cgPath
        layer.addSublayer(shape)
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func setColor(_ c: UIColor) { shape.strokeColor = c.cgColor }

    static func path(for kind: TabIconKind) -> UIBezierPath {
        let p = UIBezierPath()
        switch kind {
        case .catalog:
            for y in [7.0, 14.0, 21.0] as [CGFloat] {
                p.move(to: CGPoint(x: 4, y: y))
                p.addLine(to: CGPoint(x: 24, y: y))
            }
        case .heart:
            p.move(to: CGPoint(x: 14, y: 24.5))
            p.addCurve(to: CGPoint(x: 3.2, y: 10), controlPoint1: CGPoint(x: 8, y: 20.5), controlPoint2: CGPoint(x: 3.2, y: 15.5))
            p.addCurve(to: CGPoint(x: 14, y: 8.2), controlPoint1: CGPoint(x: 3.2, y: 3.5), controlPoint2: CGPoint(x: 11.5, y: 3.2))
            p.addCurve(to: CGPoint(x: 24.8, y: 10), controlPoint1: CGPoint(x: 16.5, y: 3.2), controlPoint2: CGPoint(x: 24.8, y: 3.5))
            p.addCurve(to: CGPoint(x: 14, y: 24.5), controlPoint1: CGPoint(x: 24.8, y: 15.5), controlPoint2: CGPoint(x: 20, y: 20.5))
            p.close()
        case .cart:
            p.move(to: CGPoint(x: 2.5, y: 5))
            p.addLine(to: CGPoint(x: 6, y: 5))
            p.addLine(to: CGPoint(x: 9, y: 17))
            p.addLine(to: CGPoint(x: 21.5, y: 17))
            p.addLine(to: CGPoint(x: 24.5, y: 8.5))
            p.addLine(to: CGPoint(x: 7, y: 8.5))
            p.move(to: CGPoint(x: 12.6, y: 22.5))
            p.addArc(withCenter: CGPoint(x: 11, y: 22.5), radius: 1.6, startAngle: 0, endAngle: .pi * 2, clockwise: true)
            p.move(to: CGPoint(x: 21.6, y: 22.5))
            p.addArc(withCenter: CGPoint(x: 20, y: 22.5), radius: 1.6, startAngle: 0, endAngle: .pi * 2, clockwise: true)
        case .profile:
            p.addArc(withCenter: CGPoint(x: 14, y: 14), radius: 12, startAngle: 0, endAngle: .pi * 2, clockwise: true)
            p.move(to: CGPoint(x: 17.6, y: 11))
            p.addArc(withCenter: CGPoint(x: 14, y: 11), radius: 3.6, startAngle: 0, endAngle: .pi * 2, clockwise: true)
            p.move(to: CGPoint(x: 7, y: 21.3))
            p.addQuadCurve(to: CGPoint(x: 21, y: 21.3), controlPoint: CGPoint(x: 14, y: 12.5))
        }
        return p
    }
}

final class TabItemView: UIControl {
    private let iconView: TabIconView
    private let titleLabel = UILabel()
    private let showsTitle: Bool

    init(kind: TabIconKind, title: String) {
        iconView = TabIconView(kind: kind)
        showsTitle = Theme.style != .standard
        super.init(frame: .zero)
        titleLabel.text = title
        titleLabel.font = UIFont.systemFont(ofSize: 10, weight: .semibold)
        titleLabel.textAlignment = .center
        titleLabel.isHidden = !showsTitle
        addSubview(iconView)
        addSubview(titleLabel)
        setSelected(false, animated: false)
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func layoutSubviews() {
        super.layoutSubviews()
        if showsTitle {
            iconView.center = CGPoint(x: bounds.midX, y: bounds.midY - 8)
            titleLabel.frame = CGRect(x: 0, y: bounds.midY + 8, width: bounds.width, height: 14)
        } else {
            iconView.center = CGPoint(x: bounds.midX, y: bounds.midY)
        }
    }

    func setSelected(_ selected: Bool, animated: Bool) {
        let color: UIColor
        switch Theme.style {
        case .standard: color = selected ? Theme.accent : rgb(0.46, 0.45, 0.54)
        case .glass: color = selected ? .white : Theme.textSecondary
        case .skeuo: color = selected ? rgb(1.0, 0.90, 0.95) : rgb(0.72, 0.72, 0.75)
        }
        let apply = {
            self.iconView.setColor(color)
            self.titleLabel.textColor = color
        }
        if animated {
            UIView.transition(with: self, duration: 0.22, options: .transitionCrossDissolve, animations: apply, completion: nil)
            if selected {
                iconView.transform = CGAffineTransform(scaleX: 0.6, y: 0.6)
                UIView.animate(withDuration: 0.55, delay: 0, usingSpringWithDamping: 0.45,
                               initialSpringVelocity: 0.9, options: [], animations: {
                    self.iconView.transform = .identity
                }, completion: nil)
            }
        } else {
            apply()
        }
        if Theme.style == .skeuo {
            iconView.layer.shadowColor = (selected ? Theme.pink : UIColor.black).cgColor
            iconView.layer.shadowOpacity = selected ? 0.9 : 0.6
            iconView.layer.shadowRadius = selected ? 5 : 0
            iconView.layer.shadowOffset = selected ? .zero : CGSize(width: 0, height: -1)
        }
    }
}

/// Таб-бар в трёх стилях: стандартный (как в WB), Liquid Glass (плавающая стеклянная таблетка),
/// скевоморфный (глянцевый металл).
final class AppTabBar: UIView {
    struct Item {
        let kind: TabIconKind
        let title: String
    }

    var onSelect: ((Int) -> Void)?
    private(set) var selectedIndex = 0
    private var views: [TabItemView] = []
    private var barHidden = false
    private var barFrame: CGRect = .zero

    private let bg = UIView()
    private let shadowHost = UIView()
    private var blur: UIVisualEffectView?
    private let barGradient = CAGradientLayer()
    private let gloss = CAGradientLayer()
    private let topLine = CALayer()
    private let indicator = GradientView(colors: [Theme.pink, Theme.violet],
                                         start: CGPoint(x: 1, y: 0), end: CGPoint(x: 0, y: 1))

    init(items: [Item]) {
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        backgroundColor = .clear

        switch Theme.style {
        case .standard:
            bg.backgroundColor = rgb(0.09, 0.09, 0.11)
            topLine.backgroundColor = rgb(0.2, 0.2, 0.24).cgColor
            bg.layer.addSublayer(topLine)
            addSubview(bg)

        case .glass:
            shadowHost.backgroundColor = rgb(1, 1, 1, 0.4)
            shadowHost.layer.shadowColor = Theme.shadow.cgColor
            shadowHost.layer.shadowOpacity = 0.25
            shadowHost.layer.shadowRadius = 22
            shadowHost.layer.shadowOffset = CGSize(width: 0, height: 10)
            addSubview(shadowHost)
            let v = UIVisualEffectView(effect: UIBlurEffect(style: .extraLight))
            v.clipsToBounds = true
            v.layer.borderWidth = 1
            v.layer.borderColor = rgb(1, 1, 1, 0.85).cgColor
            blur = v
            addSubview(v)
            indicator.translatesAutoresizingMaskIntoConstraints = true
            indicator.clipsToBounds = true
            addSubview(indicator)

        case .skeuo:
            barGradient.colors = [rgb(0.40, 0.40, 0.44).cgColor, rgb(0.18, 0.18, 0.21).cgColor, rgb(0.08, 0.08, 0.10).cgColor]
            barGradient.locations = [0, 0.5, 1]
            gloss.colors = [rgb(1, 1, 1, 0.28).cgColor, rgb(1, 1, 1, 0.04).cgColor]
            topLine.backgroundColor = rgb(1, 1, 1, 0.55).cgColor
            bg.layer.addSublayer(barGradient)
            bg.layer.addSublayer(gloss)
            bg.layer.addSublayer(topLine)
            addSubview(bg)
            indicator.translatesAutoresizingMaskIntoConstraints = true
            indicator.clipsToBounds = true
            indicator.layer.borderWidth = 1
            indicator.layer.borderColor = rgb(0, 0, 0, 0.6).cgColor
            addSubview(indicator)
        }

        for (i, item) in items.enumerated() {
            let v = TabItemView(kind: item.kind, title: item.title)
            v.tag = i
            v.addTarget(self, action: #selector(itemTapped(_:)), for: .touchUpInside)
            addSubview(v)
            views.append(v)
        }
        views[0].setSelected(true, animated: false)
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
        return barFrame.contains(point)
    }

    private var itemsRect: CGRect {
        return barFrame
    }

    private func indicatorFrame(for index: Int) -> CGRect {
        let w = itemsRect.width / CGFloat(max(views.count, 1))
        let inset: CGFloat = Theme.style == .glass ? 6 : 5
        return CGRect(x: itemsRect.minX + CGFloat(index) * w + inset, y: itemsRect.minY + inset,
                      width: w - inset * 2, height: itemsRect.height - inset * 2)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let safeB = safeAreaInsets.bottom
        switch Theme.style {
        case .standard, .skeuo:
            let h: CGFloat = 54
            let full = CGRect(x: 0, y: bounds.height - h - safeB, width: bounds.width, height: h + safeB)
            bg.frame = full
            barFrame = CGRect(x: 0, y: full.minY, width: bounds.width, height: h)
            topLine.frame = CGRect(x: 0, y: 0, width: bounds.width, height: Theme.style == .skeuo ? 1 : 0.5)
            barGradient.frame = bg.bounds
            gloss.frame = CGRect(x: 0, y: 0, width: bounds.width, height: bg.bounds.height / 2)
        case .glass:
            let h: CGFloat = 64
            barFrame = CGRect(x: 16, y: bounds.height - safeB - 10 - h, width: bounds.width - 32, height: h)
            shadowHost.frame = barFrame
            shadowHost.layer.cornerRadius = h / 2
            blur?.frame = barFrame
            blur?.layer.cornerRadius = h / 2
        }
        let w = barFrame.width / CGFloat(max(views.count, 1))
        for (i, v) in views.enumerated() {
            v.frame = CGRect(x: barFrame.minX + CGFloat(i) * w, y: barFrame.minY, width: w, height: barFrame.height)
        }
        if Theme.style != .standard {
            indicator.frame = indicatorFrame(for: selectedIndex)
            indicator.layer.cornerRadius = Theme.style == .glass ? indicator.bounds.height / 2 : 12
        }
    }

    func select(_ index: Int, animated: Bool) {
        guard index != selectedIndex, index >= 0, index < views.count else { return }
        let old = selectedIndex
        selectedIndex = index
        views[old].setSelected(false, animated: animated)
        views[index].setSelected(true, animated: animated)
        guard Theme.style != .standard else { return }
        let target = indicatorFrame(for: index)
        if animated {
            UIView.animate(withDuration: 0.55, delay: 0, usingSpringWithDamping: 0.66,
                           initialSpringVelocity: 0.8, options: [.beginFromCurrentState], animations: {
                self.indicator.frame = target
            }, completion: nil)
        } else {
            indicator.frame = target
        }
    }

    func setHidden(_ hide: Bool) {
        guard hide != barHidden else { return }
        barHidden = hide
        UIView.animate(withDuration: 0.38, delay: 0, usingSpringWithDamping: 0.85,
                       initialSpringVelocity: 0.2, options: [.beginFromCurrentState], animations: {
            self.transform = hide ? CGAffineTransform(translationX: 0, y: 150) : .identity
            self.alpha = hide ? 0 : 1
        }, completion: nil)
    }

    @objc private func itemTapped(_ sender: UIControl) {
        Haptic.tap()
        let i = sender.tag
        select(i, animated: true)
        onSelect?(i)
    }
}
