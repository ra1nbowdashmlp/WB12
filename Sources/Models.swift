import UIKit

func jsonInt(_ v: Any?) -> Int? {
    if let n = v as? NSNumber { return n.intValue }
    if let s = v as? String { return Int(s) }
    return nil
}

func jsonDouble(_ v: Any?) -> Double? {
    if let n = v as? NSNumber { return n.doubleValue }
    if let s = v as? String { return Double(s) }
    return nil
}

/// Форматирование цен и чисел.
enum Fmt {
    static let formatter: NumberFormatter = {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.groupingSeparator = "\u{00A0}"
        f.maximumFractionDigits = 0
        return f
    }()

    static func number(_ n: Int) -> String {
        return formatter.string(from: NSNumber(value: n)) ?? "\(n)"
    }

    static func rub(_ v: Double) -> String {
        return (formatter.string(from: NSNumber(value: v.rounded())) ?? "\(Int(v))") + "\u{00A0}₽"
    }

    static func reviews(_ n: Int) -> String {
        let m10 = n % 10, m100 = n % 100
        let word: String
        if m100 >= 11 && m100 <= 14 { word = "отзывов" }
        else if m10 == 1 { word = "отзыв" }
        else if m10 >= 2 && m10 <= 4 { word = "отзыва" }
        else { word = "отзывов" }
        return number(n) + " " + word
    }
}

struct Product: Codable {
    let id: Int
    var name: String
    var brand: String
    var supplier: String
    var price: Double
    var oldPrice: Double?
    var rating: Double
    var feedbacks: Int
    var imtId: Int?
    var picCount: Int

    var discountPercent: Int? {
        guard let old = oldPrice, old > price, price > 0 else { return nil }
        return Int(((old - price) / old * 100).rounded())
    }

    var title: String {
        let n = name.isEmpty ? "Товар" : name
        return brand.isEmpty ? n : brand + " / " + n
    }

    var webURL: URL { return Theme.url("/catalog/\(id)/detail.aspx") }

    /// Разбор товара из JSON поиска WB. Формат у WB меняется, поэтому читаем «мягко».
    init?(json: [String: Any]) {
        guard let nm = jsonInt(json["id"]) ?? jsonInt(json["nmId"]), nm > 0 else { return nil }
        id = nm
        name = (json["name"] as? String) ?? ""
        brand = (json["brand"] as? String) ?? ""
        supplier = (json["supplier"] as? String) ?? ""

        var cur: Double?
        var old: Double?
        if let sizes = json["sizes"] as? [[String: Any]] {
            for s in sizes {
                if let p = s["price"] as? [String: Any] {
                    let product = jsonDouble(p["product"]) ?? jsonDouble(p["total"])
                    if let product = product, product > 0 {
                        cur = product / 100
                        old = jsonDouble(p["basic"]).map { $0 / 100 }
                        break
                    }
                }
            }
        }
        if cur == nil, let s = jsonDouble(json["salePriceU"]), s > 0 {
            cur = s / 100
            old = jsonDouble(json["priceU"]).map { $0 / 100 }
        }
        let current = cur ?? 0
        price = current
        if let o = old, o > current, current > 0 { oldPrice = o } else { oldPrice = nil }

        rating = jsonDouble(json["reviewRating"]) ?? jsonDouble(json["nmReviewRating"]) ?? jsonDouble(json["rating"]) ?? 0
        feedbacks = jsonInt(json["feedbacks"]) ?? jsonInt(json["nmFeedbacks"]) ?? 0
        imtId = jsonInt(json["root"]) ?? jsonInt(json["imt_id"])
        picCount = max(1, jsonInt(json["pics"]) ?? 1)
    }
}

struct ProductDetail {
    var description: String
    var options: [(String, String)]
    var photoCount: Int?
    var imtId: Int?

    init(json: [String: Any]) {
        description = (json["description"] as? String) ?? ""
        var opts: [(String, String)] = []
        if let list = json["options"] as? [[String: Any]] {
            for i in list {
                if let n = i["name"] as? String, let v = i["value"] { opts.append((n, "\(v)")) }
            }
        }
        if opts.isEmpty, let groups = json["grouped_options"] as? [[String: Any]] {
            for g in groups {
                if let list = g["options"] as? [[String: Any]] {
                    for i in list {
                        if let n = i["name"] as? String, let v = i["value"] { opts.append((n, "\(v)")) }
                    }
                }
            }
        }
        options = opts
        photoCount = jsonInt((json["media"] as? [String: Any])?["photo_count"])
        imtId = jsonInt(json["imt_id"])
    }
}

struct Review {
    let name: String
    let text: String
    let rating: Int

    init?(json: [String: Any]) {
        let t = ((json["text"] as? String) ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { return nil }
        text = t
        rating = max(1, min(5, jsonInt(json["productValuation"]) ?? 5))
        name = ((json["wbUserDetails"] as? [String: Any])?["name"] as? String) ?? "Покупатель"
    }
}

// MARK: - Избранное (хранится на устройстве)

extension Notification.Name {
    static let favoritesChanged = Notification.Name("favoritesChanged")
}

final class FavoritesStore {
    static let shared = FavoritesStore()
    private let key = "favorites.v1"
    private(set) var items: [Product] = []

    private init() {
        if let d = UserDefaults.standard.data(forKey: key),
           let arr = try? JSONDecoder().decode([Product].self, from: d) {
            items = arr
        }
    }

    func contains(_ id: Int) -> Bool { return items.contains { $0.id == id } }

    @discardableResult
    func toggle(_ p: Product) -> Bool {
        let nowFavorite: Bool
        if let i = items.firstIndex(where: { $0.id == p.id }) {
            items.remove(at: i)
            nowFavorite = false
        } else {
            items.insert(p, at: 0)
            nowFavorite = true
        }
        if let d = try? JSONEncoder().encode(items) { UserDefaults.standard.set(d, forKey: key) }
        NotificationCenter.default.post(name: .favoritesChanged, object: nil)
        return nowFavorite
    }
}
