import UIKit

func rgb(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1) -> UIColor {
    return UIColor(red: r, green: g, blue: b, alpha: a)
}

enum AppStyle: String {
    case standard, glass, skeuo

    static let all: [AppStyle] = [.standard, .glass, .skeuo]

    var title: String {
        switch self {
        case .standard: return "Стандартный"
        case .glass: return "Liquid Glass"
        case .skeuo: return "Скевоморфизм"
        }
    }
    var subtitle: String {
        switch self {
        case .standard: return "Тёмный, как в приложении WB"
        case .glass: return "Стекло, размытие и блики"
        case .skeuo: return "Кожа, швы и тиснение"
        }
    }
}

enum Theme {
    static let site = "https://www.wildberries.ru"
    static let lastURLKey = "lastURL"
    static let recentsKey = "recentSearches"
    static let styleKey = "app.style"

    // MARK: Стиль

    private static var cachedStyle: AppStyle?
    static var style: AppStyle {
        get {
            if let c = cachedStyle { return c }
            let s = AppStyle(rawValue: UserDefaults.standard.string(forKey: styleKey) ?? "") ?? .standard
            cachedStyle = s
            return s
        }
        set {
            cachedStyle = newValue
            UserDefaults.standard.set(newValue.rawValue, forKey: styleKey)
        }
    }

    // Фирменные цвета
    static let pink = rgb(1.0, 0.31, 0.85)
    static let violet = rgb(0.42, 0.0, 1.0)

    // MARK: Палитра по стилям

    static var background: UIColor {
        switch style {
        case .standard: return rgb(0.075, 0.075, 0.095)
        case .glass: return rgb(0.93, 0.92, 0.99)
        case .skeuo: return rgb(0.88, 0.85, 0.78)
        }
    }
    static var card: UIColor {
        switch style {
        case .standard: return rgb(0.12, 0.12, 0.15)
        case .glass: return rgb(1, 1, 1, 0.5)
        case .skeuo: return rgb(0.97, 0.95, 0.90)
        }
    }
    /// Фон полей ввода и вторичных плашек
    static var field: UIColor {
        switch style {
        case .standard: return rgb(0.17, 0.17, 0.21)
        case .glass: return rgb(1, 1, 1, 0.55)
        case .skeuo: return rgb(0.93, 0.90, 0.84)
        }
    }
    static var textPrimary: UIColor {
        switch style {
        case .standard: return rgb(0.96, 0.95, 0.98)
        case .glass: return rgb(0.11, 0.10, 0.22)
        case .skeuo: return rgb(0.20, 0.14, 0.10)
        }
    }
    static var textSecondary: UIColor {
        switch style {
        case .standard: return rgb(0.62, 0.60, 0.70)
        case .glass: return rgb(0.38, 0.36, 0.52)
        case .skeuo: return rgb(0.45, 0.38, 0.30)
        }
    }
    static var accent: UIColor {
        switch style {
        case .standard: return rgb(0.74, 0.46, 0.97)
        case .glass: return rgb(0.55, 0.22, 0.95)
        case .skeuo: return rgb(0.50, 0.15, 0.72)
        }
    }
    static var purple: UIColor { return accent }
    static var separator: UIColor {
        switch style {
        case .standard: return rgb(0.22, 0.22, 0.27)
        case .glass: return rgb(1, 1, 1, 0.7)
        case .skeuo: return rgb(0.55, 0.47, 0.36)
        }
    }
    static var shadow: UIColor {
        switch style {
        case .standard: return .black
        case .glass: return rgb(0.30, 0.10, 0.60)
        case .skeuo: return rgb(0.25, 0.15, 0.05)
        }
    }
    static var headerColors: [UIColor] {
        switch style {
        case .standard: return [rgb(0.80, 0.07, 0.67), rgb(0.28, 0.07, 0.46)]
        case .glass: return [pink, rgb(0.45, 0.20, 1.0)]
        case .skeuo: return [rgb(0.47, 0.31, 0.20), rgb(0.26, 0.16, 0.10)]
        }
    }
    static var statusBarStyle: UIStatusBarStyle { return style == .standard ? .lightContent : .default }
    static var keyboardAppearance: UIKeyboardAppearance { return style == .standard ? .dark : .light }

    // MARK: Адреса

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
