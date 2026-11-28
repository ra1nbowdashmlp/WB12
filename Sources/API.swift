import UIKit

enum APIError: Error {
    case http(Int)
    case network(String)
    case badResponse

    var message: String {
        switch self {
        case .http(let c):
            if c == 429 { return "Слишком много запросов (код 429). Подождите немного." }
            if c == 403 || c == 498 { return "Wildberries отклонил запрос (код \(c))." }
            return "Сервер ответил кодом \(c)."
        case .network(let s): return s
        case .badResponse: return "Неожиданный ответ сервера."
        }
    }

    var blocked: Bool {
        if case .http(let c) = self { return c == 403 || c == 429 || c == 498 }
        return false
    }
}

enum SortMode: String {
    case popular, rate, priceup, pricedown, newly
}

final class CancelToken {
    private(set) var cancelled = false
    func cancel() { cancelled = true }
}

// MARK: - Неофициальное API Wildberries

final class WBAPI {
    static let shared = WBAPI()
    private let session: URLSession
    private let versions = ["v18", "v13", "v9", "v5", "v4"]
    private let versionKey = "wb.searchVersion"

    private struct SearchProfile {
        let appType: String
        let dest: String
        let spp: String
    }

    private let profiles: [SearchProfile] = [
        SearchProfile(appType: "1", dest: "-1257786", spp: "30"),
        SearchProfile(appType: "1", dest: "-1257786", spp: "0"),
        SearchProfile(appType: "1", dest: "-2133462", spp: "30")
    ]

    private init() {
        let cfg = URLSessionConfiguration.default
        cfg.timeoutIntervalForRequest = 15
        cfg.httpShouldUsePipelining = true
        cfg.httpAdditionalHeaders = [
            "User-Agent": "Mozilla/5.0 (iPhone; CPU iPhone OS 16_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Mobile/15E148",
            "Accept": "application/json, text/plain, */*",
            "Accept-Language": "ru-RU,ru;q=0.9,en-US;q=0.8,en;q=0.7"
        ]
        session = URLSession(configuration: cfg)
    }

    func getJSON(_ url: URL, completion: @escaping (Result<Any, APIError>) -> Void) {
        session.dataTask(with: url) { data, response, error in
            if let error = error {
                completion(.failure(.network(error.localizedDescription)))
                return
            }
            let code = (response as? HTTPURLResponse)?.statusCode ?? 0
            guard code == 200, let data = data else {
                completion(.failure(.http(code)))
                return
            }
            guard let obj = try? JSONSerialization.jsonObject(with: data, options: []) else {
                completion(.failure(.badResponse))
                return
            }
            completion(.success(obj))
        }.resume()
    }

    private static func products(from obj: Any) -> [[String: Any]]? {
        guard let d = obj as? [String: Any] else { return nil }
        if let p = d["products"] as? [[String: Any]], !p.isEmpty { return p }
        if let data = d["data"] as? [String: Any], let p = data["products"] as? [[String: Any]], !p.isEmpty { return p }
        return nil
    }

    /// Поиск. Перебираем версии эндпоинта и профили параметров.
    func search(query: String, page: Int, sort: SortMode,
                completion: @escaping (Result<[Product], APIError>) -> Void) {
        var list = versions
        if let w = UserDefaults.standard.string(forKey: versionKey), let i = list.firstIndex(of: w) {
            list.remove(at: i)
            list.insert(w, at: 0)
        }
        attempt(list, 0, 0, query, page, sort, nil, completion)
    }

    private func attempt(_ list: [String], _ vIdx: Int, _ pIdx: Int,
                         _ query: String, _ page: Int, _ sort: SortMode,
                         _ lastError: APIError?,
                         _ completion: @escaping (Result<[Product], APIError>) -> Void) {
        guard vIdx < list.count else {
            DispatchQueue.main.async { completion(.failure(lastError ?? .badResponse)) }
            return
        }

        let nextProfile = pIdx + 1
        let nextV = nextProfile >= profiles.count ? vIdx + 1 : vIdx
        let nextP = nextProfile >= profiles.count ? 0 : nextProfile

        let profile = profiles[pIdx]
        var comps = URLComponents(string: "https://search.wb.ru/exactmatch/ru/common/\(list[vIdx])/search")!
        comps.queryItems = [
            URLQueryItem(name: "ab_testing", value: "false"),
            URLQueryItem(name: "appType", value: profile.appType),
            URLQueryItem(name: "curr", value: "rub"),
            URLQueryItem(name: "dest", value: profile.dest),
            URLQueryItem(name: "lang", value: "ru"),
            URLQueryItem(name: "page", value: "\(page)"),
            URLQueryItem(name: "query", value: query),
            URLQueryItem(name: "resultset", value: "catalog"),
            URLQueryItem(name: "sort", value: sort.rawValue),
            URLQueryItem(name: "spp", value: profile.spp),
            URLQueryItem(name: "suppressSpellcheck", value: "false")
        ]
        guard let url = comps.url else {
            attempt(list, nextV, nextP, query, page, sort, lastError ?? .badResponse, completion)
            return
        }

        getJSON(url) { result in
            switch result {
            case .success(let obj):
                if let items = WBAPI.products(from: obj) {
                    UserDefaults.standard.set(list[vIdx], forKey: self.versionKey)
                    let products = items.compactMap { Product(json: $0) }
                    DispatchQueue.main.async { completion(.success(products)) }
                } else {
                    self.attempt(list, nextV, nextP, query, page, sort, .badResponse, completion)
                }
            case .failure(let err):
                if case .http(429) = err {
                    DispatchQueue.main.async { completion(.failure(err)) }
                } else {
                    self.attempt(list, nextV, nextP, query, page, sort, err, completion)
                }
            }
        }
    }

    func fetchDetail(nm: Int, completion: @escaping (ProductDetail?) -> Void) {
        Basket.shared.fetch(nm: nm, path: "info/ru/card.json", token: nil) { data in
            var detail: ProductDetail?
            if let data = data,
               let obj = (try? JSONSerialization.jsonObject(with: data, options: [])) as? [String: Any] {
                detail = ProductDetail(json: obj)
            }
            DispatchQueue.main.async { completion(detail) }
        }
    }

    func fetchReviews(imtId: Int, completion: @escaping ([Review]) -> Void) {
        let hosts = ["feedbacks1", "feedbacks2"]
        func attempt(_ i: Int) {
            guard i < hosts.count, let url = URL(string: "https://\(hosts[i]).wb.ru/feedbacks/v1/\(imtId)") else {
                DispatchQueue.main.async { completion([]) }
                return
            }
            self.getJSON(url) { result in
                if case .success(let obj) = result,
                   let d = obj as? [String: Any],
                   let arr = d["feedbacks"] as? [[String: Any]] {
                    let reviews = Array(arr.compactMap { Review(json: $0) }.prefix(6))
                    DispatchQueue.main.async { completion(reviews) }
                } else {
                    attempt(i + 1)
                }
            }
        }
        attempt(0)
    }
}

// MARK: - Серверы картинок (basket-XX): номер сервера вычисляем и проверяем

final class Basket {
    static let shared = Basket()
    private let lock = NSLock()
    private var known: [Int: Int] = [:]   // vol -> номер basket
    private let session: URLSession

    private init() {
        let cfg = URLSessionConfiguration.default
        cfg.timeoutIntervalForRequest = 8
        cfg.urlCache = URLCache(memoryCapacity: 20 * 1024 * 1024, diskCapacity: 150 * 1024 * 1024, diskPath: "wbimages")
        cfg.requestCachePolicy = .returnCacheDataElseLoad
        cfg.httpMaximumConnectionsPerHost = 6
        cfg.httpAdditionalHeaders = [
            "User-Agent": "Mozilla/5.0 (iPhone; CPU iPhone OS 16_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Mobile/15E148",
            "Accept": "image/webp,image/png,image/*,*/*;q=0.8",
            "Accept-Language": "ru-RU,ru;q=0.9"
        ]
        session = URLSession(configuration: cfg)
    }

    private func guess(vol: Int) -> Int {
        let bounds = [143, 287, 431, 719, 1007, 1061, 1115, 1169, 1313, 1601, 1655, 1919, 2045, 2189, 2405, 2621,
                      2837, 3053, 3269, 3485, 3701, 3917, 4133, 4349, 4565, 4781, 4997, 5213, 5429, 5645, 5861, 6077]
        for (i, b) in bounds.enumerated() where vol <= b { return i + 1 }
        return bounds.count + 1 + (vol - bounds[bounds.count - 1] - 1) / 216
    }

    private func candidates(vol: Int) -> [Int] {
        lock.lock()
        var lo = 1, hi = 80
        for (v, b) in known {
            if v <= vol { lo = max(lo, b) }
            if v >= vol { hi = min(hi, b) }
        }
        lock.unlock()
        if lo > hi { lo = 1; hi = 80 }
        let g = min(max(guess(vol: vol), lo), hi)
        let inner = Array(lo...hi).sorted { abs($0 - g) < abs($1 - g) }
        let rest = (1...80).filter { $0 < lo || $0 > hi }.sorted { abs($0 - g) < abs($1 - g) }
        return Array((inner + rest).prefix(30))
    }

    /// Скачивает файл `path` товара nm, подбирая нужный basket-сервер.
    func fetch(nm: Int, path: String, token: CancelToken?, completion: @escaping (Data?) -> Void) {
        let vol = nm / 100000
        let list = candidates(vol: vol)
        step(list, 0, nm, vol, path, token, 0, completion)
    }

    private func step(_ list: [Int], _ i: Int, _ nm: Int, _ vol: Int, _ path: String,
                      _ token: CancelToken?, _ netFails: Int, _ completion: @escaping (Data?) -> Void) {
        if token?.cancelled == true || i >= list.count || netFails >= 3 {
            completion(nil)
            return
        }
        let b = list[i]
        let part = nm / 1000
        let urlString = "https://basket-\(String(format: "%02d", b)).wbbasket.ru/vol\(vol)/part\(part)/\(nm)/\(path)"
        guard let url = URL(string: urlString) else {
            step(list, i + 1, nm, vol, path, token, netFails, completion)
            return
        }
        session.dataTask(with: url) { data, response, error in
            if token?.cancelled == true { completion(nil); return }
            if error != nil {
                self.step(list, i + 1, nm, vol, path, token, netFails + 1, completion)
                return
            }
            let code = (response as? HTTPURLResponse)?.statusCode ?? 0
            if code == 200, let data = data, !data.isEmpty {
                self.lock.lock(); self.known[vol] = b; self.lock.unlock()
                completion(data)
            } else {
                self.step(list, i + 1, nm, vol, path, token, netFails, completion)
            }
        }.resume()
    }
}

// MARK: - Загрузка картинок (стандартный UIImage + кэш в памяти)

final class ImageLoader {
    static let shared = ImageLoader()
    private let cache = NSCache<NSString, UIImage>()

    private init() { cache.countLimit = 250 }

    @discardableResult
    func load(nm: Int, index: Int, size: String, completion: @escaping (UIImage?) -> Void) -> CancelToken {
        let token = CancelToken()
        let key = "\(nm)-\(index)-\(size)" as NSString
        if let img = cache.object(forKey: key) {
            completion(img)
            return token
        }
        Basket.shared.fetch(nm: nm, path: "images/\(size)/\(index).webp", token: token) { [weak self] data in
            guard let data = data, !token.cancelled else {
                DispatchQueue.main.async { if !token.cancelled { completion(nil) } }
                return
            }
            DispatchQueue.global(qos: .userInitiated).async {
                let img = ImageLoader.decode(data)
                if let img = img { self?.cache.setObject(img, forKey: key) }
                DispatchQueue.main.async { if !token.cancelled { completion(img) } }
            }
        }
        return token
    }

    static func decode(_ data: Data) -> UIImage? {
        UIImage(data: data)
    }
}

/// UIImageView, который сам грузит фото товара, показывает шиммер и плавно проявляет картинку.
final class RemoteImageView: UIImageView {
    private let shimmer = ShimmerView()
    private let placeholder = UILabel()
    private var token: CancelToken?
    private var currentKey = ""

    override init(frame: CGRect = .zero) {
        super.init(frame: frame)
        contentMode = .scaleAspectFill
        clipsToBounds = true
        backgroundColor = Theme.field
        shimmer.frame = bounds
        shimmer.layer.cornerRadius = 0
        shimmer.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        addSubview(shimmer)
        placeholder.text = "нет фото"
        placeholder.textColor = Theme.textSecondary
        placeholder.font = UIFont.systemFont(ofSize: 12)
        placeholder.textAlignment = .center
        placeholder.frame = bounds
        placeholder.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        placeholder.isHidden = true
        addSubview(placeholder)
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func set(nm: Int, index: Int = 1, size: String = "c246x328") {
        let key = "\(nm)-\(index)-\(size)"
        if key == currentKey && image != nil { return }
        token?.cancel()
        currentKey = key
        image = nil
        placeholder.isHidden = true
        shimmer.isHidden = false
        shimmer.alpha = 1
        token = ImageLoader.shared.load(nm: nm, index: index, size: size) { [weak self] img in
            guard let self = self, self.currentKey == key else { return }
            if let img = img {
                self.image = img
                UIView.animate(withDuration: 0.3, animations: { self.shimmer.alpha = 0 },
                               completion: { _ in if self.image != nil { self.shimmer.isHidden = true } })
            } else {
                self.shimmer.isHidden = true
                self.placeholder.isHidden = false
            }
        }
    }

    func reset() {
        token?.cancel()
        token = nil
        currentKey = ""
        image = nil
        placeholder.isHidden = true
        shimmer.isHidden = false
        shimmer.alpha = 1
    }
}
