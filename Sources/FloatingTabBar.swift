import UIKit

final class TabItemView: UIControl {
    private let iconLabel = UILabel()
    private let titleLabel = UILabel()

    init(icon: String, title: String) {
        super.init(frame: .zero)
        iconLabel.text = icon
        iconLabel.font = UIFont.systemFont(ofSize: 21)
        iconLabel.textAlignment = .center
        titleLabel.text = title
        titleLabel.font = UIFont.systemFont(ofSize: 10, weight: .semibold)
        titleLabel.textAlignment = .center
        addSubview(iconLabel)
        addSubview(titleLabel)
        setSelected(false, animated: false)
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func layoutSubviews() {
        super.layoutSubviews()
        iconLabel.frame = CGRect(x: 0, y: 9, width: bounds.width, height: 26)
        titleLabel.frame = CGRect(x: 0, y: bounds.height - 25, width: bounds.width, height: 14)
    }

    func setSelected(_ selected: Bool, animated: Bool) {
        let changes = {
            self.titleLabel.textColor = selected ? .white : Theme.textSecondary
            self.iconLabel.alpha = selected ? 1 : 0.55
        }
        if animated {
            UIView.transition(with: self, duration: 0.25, options: .transitionCrossDissolve, animations: changes, completion: nil)
            if selected {
                iconLabel.transform = CGAffineTransform(scaleX: 0.55, y: 0.55)
                UIView.animate(withDuration: 0.55, delay: 0, usingSpringWithDamping: 0.45,
                               initialSpringVelocity: 0.9, options: [], animations: {
                    self.iconLabel.transform = .identity
                }, completion: nil)
            }
        } else {
            changes()
        }
    }
}

/// Плавающая «таблетка»-таб-бар с анимированным индикатором.
final class FloatingTabBar: UIView {
    struct Item {
        let icon: String
        let title: String
    }

    var onSelect: ((Int) -> Void)?
    private(set) var selectedIndex = 0
    private var views: [TabItemView] = []
    private let indicator = GradientView(colors: [Theme.pink, Theme.violet],
                                         start: CGPoint(x: 1, y: 0), end: CGPoint(x: 0, y: 1))
    private var barHidden = false

    init(items: [Item]) {
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        backgroundColor = .white
        layer.cornerRadius = 32
        layer.shadowColor = Theme.shadow.cgColor
        layer.shadowOpacity = 0.22
        layer.shadowRadius = 22
        layer.shadowOffset = CGSize(width: 0, height: 10)

        indicator.translatesAutoresizingMaskIntoConstraints = true
        indicator.clipsToBounds = true
        addSubview(indicator)

        for (i, item) in items.enumerated() {
            let v = TabItemView(icon: item.icon, title: item.title)
            v.tag = i
            v.addTarget(self, action: #selector(itemTapped(_:)), for: .touchUpInside)
            addSubview(v)
            views.append(v)
        }
        views[0].setSelected(true, animated: false)
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    private func indicatorFrame(for index: Int) -> CGRect {
        let w = bounds.width / CGFloat(max(views.count, 1))
        return CGRect(x: CGFloat(index) * w + 5, y: 7, width: w - 10, height: bounds.height - 14)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let w = bounds.width / CGFloat(max(views.count, 1))
        for (i, v) in views.enumerated() {
            v.frame = CGRect(x: CGFloat(i) * w, y: 0, width: w, height: bounds.height)
        }
        indicator.frame = indicatorFrame(for: selectedIndex)
        indicator.layer.cornerRadius = indicator.bounds.height / 2
        layer.shadowPath = UIBezierPath(roundedRect: bounds, cornerRadius: 32).cgPath
    }

    func select(_ index: Int, animated: Bool) {
        guard index != selectedIndex, index >= 0, index < views.count else { return }
        let old = selectedIndex
        selectedIndex = index
        views[old].setSelected(false, animated: animated)
        views[index].setSelected(true, animated: animated)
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
            self.transform = hide ? CGAffineTransform(translationX: 0, y: 130) : .identity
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
