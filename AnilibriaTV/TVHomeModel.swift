import Foundation
import Combine
import Security

struct TVShow: Identifiable, Hashable {
    let id: String
    let releaseID: String?
    let title: String
    let subtitle: String
    let description: String
    let imageURL: URL?
    let destination: URL?
    var year: Int? = nil
    var addedAt: Date? = nil
    var isOngoing: Bool = false
}

struct TVEpisode: Identifiable, Hashable {
    let id: String
    let title: String
    let videoURL: URL?
    let ordinal: Int?
    let publishedAt: Date?
}

struct TVFavoriteUpdate: Identifiable, Hashable {
    let id: String
    let show: TVShow
    let episode: TVEpisode
}

struct TVScheduleDay: Identifiable {
    let id: String
    let title: String
    let shows: [TVShow]
}

@MainActor
final class TVHomeModel: ObservableObject {
    @Published private(set) var promotions: [TVShow] = []
    @Published private(set) var schedule: [TVShow] = []
    @Published private(set) var scheduleDays: [TVScheduleDay] = []
    @Published private(set) var isLoading = false
    @Published private(set) var errorMessage: String?
    @Published private(set) var accountName: String?
    @Published private(set) var favorites: [TVShow] = []
    @Published private(set) var favoriteUpdates: [TVFavoriteUpdate] = []
    @Published private(set) var isAuthenticating = false
    @Published private(set) var authError: String?
    @Published private(set) var watchedEpisodeKeys: Set<String>

    init() {
        watchedEpisodeKeys = Set(UserDefaults.standard.stringArray(forKey: "watchedEpisodes") ?? [])
    }

    func restoreSession() async {
        guard let token = TVTokenStore.read() else { return }
        do {
            accountName = try await TVAPI.profile(token: token)
        } catch {
            if isUnauthorized(error) {
                TVTokenStore.delete()
            }
            authError = "Не удалось проверить сохранённую сессию: \(authErrorDetails(for: error))"
            return
        }

        do {
            favorites = try await TVAPI.favorites(token: token)
            await refreshFavoriteUpdates()
        } catch {
            favorites = []
            authError = "Сессия восстановлена, но избранное не загрузилось: \(authErrorDetails(for: error))"
        }
    }

    func signIn(login: String, password: String) async {
        guard !isAuthenticating else { return }
        let trimmedLogin = login
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
        guard !trimmedLogin.isEmpty, !password.isEmpty else {
            authError = "Введите логин и пароль."
            return
        }
        isAuthenticating = true
        authError = nil
        defer { isAuthenticating = false }

        let token: String
        do {
            token = try await TVAPI.login(login: trimmedLogin, password: password)
        } catch {
            authError = "Ошибка запроса входа: \(authErrorDetails(for: error))"
            return
        }

        do {
            try TVTokenStore.save(token)
        } catch {
            authError = "Не удалось сохранить сессию на устройстве: \(authErrorDetails(for: error))"
            return
        }

        do {
            accountName = try await TVAPI.profile(token: token)
        } catch {
            if isUnauthorized(error) {
                TVTokenStore.delete()
            }
            accountName = nil
            authError = "Сервер принял данные входа, но профиль не загрузился: \(authErrorDetails(for: error))"
            return
        }

        do {
            favorites = try await TVAPI.favorites(token: token)
            await refreshFavoriteUpdates()
        } catch {
            favorites = []
            authError = "Вход выполнен как \(accountName ?? "пользователь"), но избранное не загрузилось: \(authErrorDetails(for: error))"
        }
    }

    private func authErrorDetails(for error: Error) -> String {
        if let apiError = error as? TVAPIError {
            return "\(apiError.description) (HTTP \(apiError.statusCode))"
        }
        if let urlError = error as? URLError {
            return "Сетевая ошибка (\(urlError.code.rawValue)): \(urlError.localizedDescription)"
        }
        let nsError = error as NSError
        return "\(nsError.domain), код \(nsError.code)"
    }

    private func isUnauthorized(_ error: Error) -> Bool {
        guard let apiError = error as? TVAPIError else { return false }
        return apiError.statusCode == 401 || apiError.statusCode == 403
    }

    func signOut() {
        TVTokenStore.delete()
        accountName = nil
        favorites = []
        favoriteUpdates = []
        authError = nil
    }

    func load() async {
        guard !isLoading else { return }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        async let loadedPromotions = try? TVAPI.promotions()
        async let loadedSchedule = try? TVAPI.schedule()
        async let loadedScheduleWeek = try? TVAPI.scheduleWeek()
        let (promotionsResult, scheduleResult, scheduleWeekResult) = await (loadedPromotions, loadedSchedule, loadedScheduleWeek)
        promotions = promotionsResult ?? []
        schedule = scheduleResult ?? []
        scheduleDays = scheduleWeekResult ?? []
        if promotions.isEmpty && schedule.isEmpty && scheduleDays.isEmpty {
            errorMessage = "Не удалось загрузить ленту. Проверьте подключение и повторите попытку."
        }
    }

    func episodes(for show: TVShow) async throws -> [TVEpisode] {
        guard let releaseID = show.releaseID else { return [] }
        return try await TVAPI.episodes(releaseID: releaseID)
    }

    func refreshFavorites() async {
        guard let token = TVTokenStore.read() else {
            accountName = nil
            favorites = []
            return
        }
        do {
            favorites = try await TVAPI.favorites(token: token)
            authError = nil
            await refreshFavoriteUpdates()
        } catch {
            authError = "Не удалось обновить избранное. Проверьте подключение к сети."
        }
    }

    func refreshFavoriteUpdates() async {
        guard accountName != nil else {
            favoriteUpdates = []
            return
        }

        var updates: [TVFavoriteUpdate] = []
        for show in favorites.prefix(30) {
            guard let releaseID = show.releaseID else { continue }
            do {
                let episodes = try await TVAPI.episodes(releaseID: releaseID)
                guard let latest = latestUnwatchedEpisode(show: show, episodes: episodes) else { continue }
                updates.append(TVFavoriteUpdate(id: "\(show.id)-\(latest.id)", show: show, episode: latest))
            } catch {
                continue
            }
        }
        favoriteUpdates = updates
    }

    func markEpisodeWatched(show: TVShow, episode: TVEpisode) {
        let key = episodeProgressKey(show: show, episode: episode)
        watchedEpisodeKeys.insert(key)
        var watched = UserDefaults.standard.stringArray(forKey: "watchedEpisodes") ?? []
        if !watched.contains(key) {
            watched.append(key)
            UserDefaults.standard.set(watched, forKey: "watchedEpisodes")
        }
        UserDefaults.standard.removeObject(forKey: "episodeProgress:\(key)")
        favoriteUpdates.removeAll { $0.show.id == show.id }
    }

    func isEpisodeWatched(show: TVShow, episode: TVEpisode) -> Bool {
        watchedEpisodeKeys.contains(episodeProgressKey(show: show, episode: episode))
    }

    func episodeProgressKey(show: TVShow, episode: TVEpisode) -> String {
        "\(show.id):\(episode.id)"
    }

    func episodeResumeTime(show: TVShow, episode: TVEpisode) -> Double {
        let key = episodeProgressKey(show: show, episode: episode)
        return UserDefaults.standard.double(forKey: "episodeProgress:\(key)")
    }

    func saveEpisodeProgress(show: TVShow, episode: TVEpisode, seconds: Double) {
        let key = episodeProgressKey(show: show, episode: episode)
        UserDefaults.standard.set(seconds, forKey: "episodeProgress:\(key)")
        if seconds > 0 {
            objectWillChange.send()
        }
    }

    private func latestUnwatchedEpisode(show: TVShow, episodes: [TVEpisode]) -> TVEpisode? {
        guard let latest = episodes.sorted(by: {
            ($0.ordinal ?? 0) > ($1.ordinal ?? 0)
        }).first else { return nil }

        if isEpisodeWatched(show: show, episode: latest) { return nil }

        let now = Date()
        let recentWindow = 24 * 60 * 60
        if show.isOngoing {
            return latest
        }
        if let publishedAt = latest.publishedAt,
           abs(publishedAt.timeIntervalSince(now)) <= Double(recentWindow) {
            return latest
        }
        return nil
    }
}

private struct TVAPIError: LocalizedError, CustomStringConvertible {
    let statusCode: Int
    let message: String?

    var description: String {
        if let message, !message.isEmpty {
            return "Ошибка входа: \(message)"
        }
        switch statusCode {
        case 401, 403:
            return "Неверный логин или пароль."
        case 422:
            return "Сервер отклонил данные входа. Проверьте логин и пароль."
        default:
            return "Не удалось войти. Проверьте подключение к сети и попробуйте снова."
        }
    }

    var errorDescription: String? { description }
}

private enum TVAPI {
    private static let baseURL = URL(string: "https://aniliberty.top/api/v1")!
    private static let mediaBaseURL = URL(string: "https://aniliberty.top")!

    static func promotions() async throws -> [TVShow] {
        let data = try await request("media/promotions")
        let response = try JSONSerialization.jsonObject(with: data)
        let rows = (response as? [[String: Any]])
            ?? ((response as? [String: Any])?["data"] as? [[String: Any]])
            ?? []
        return rows.compactMap { row in
            let release = row["release"] as? [String: Any]
            let name = nestedString(release, keys: ["name", "main"])
                ?? string(row["title"])
            guard let name, !name.isEmpty else { return nil }

            let image = string(row["image"]) ?? string(row["preview"])
                ?? nestedString(row, keys: ["image", "preview"])
                ?? nestedString(row, keys: ["image", "src"])
                ?? nestedString(release, keys: ["poster", "src"])
                ?? nestedString(release, keys: ["poster", "preview"])
            let destination = string(row["url"])
            let summary = string(row["description"]) ?? ""
            let subtitle = string(release?["year"]).map { "Релиз • \($0)" } ?? "Подборка Anilibria"

            return TVShow(
                id: string(row["id"]) ?? name,
                releaseID: string(release?["id"]) ?? string(release?["alias"]),
                title: name,
                subtitle: subtitle,
                description: summary,
                imageURL: imageURL(image),
                destination: destination.flatMap(URL.init(string:))
            )
        }
    }

    static func schedule() async throws -> [TVShow] {
        let data = try await request("anime/schedule/now")
        let root = try JSONSerialization.jsonObject(with: data) as? [String: Any] ?? [:]
        let rows = root["today"] as? [[String: Any]] ?? []
        return rows.compactMap { scheduleShow(from: $0) }
    }

    static func scheduleWeek() async throws -> [TVScheduleDay] {
        let data = try await request("anime/schedule/week")
        let response = try JSONSerialization.jsonObject(with: data)
        let rows = (response as? [[String: Any]])
            ?? ((response as? [String: Any])?["data"] as? [[String: Any]])
            ?? []
        let scheduled = rows.compactMap { row -> (Int?, TVShow)? in
            guard let show = scheduleShow(from: row) else { return nil }
            let release = row["release"] as? [String: Any] ?? [:]
            let publishDay = release["publish_day"] as? [String: Any]
            let dayValue = string(publishDay?["value"]) ?? string(release["publish_day"])
            return (dayValue.flatMap(Int.init), show)
        }

        let dayNames = [1: "Понедельник", 2: "Вторник", 3: "Среда", 4: "Четверг", 5: "Пятница", 6: "Суббота", 7: "Воскресенье"]
        var days = (1...7).compactMap { day -> TVScheduleDay? in
            let shows = scheduled.filter { $0.0 == day }.map(\.1)
            guard !shows.isEmpty else { return nil }
            return TVScheduleDay(id: String(day), title: dayNames[day]!, shows: shows)
        }
        let withoutDay = scheduled.filter { !(1...7).contains($0.0 ?? 0) }.map(\.1)
        if !withoutDay.isEmpty {
            days.append(TVScheduleDay(id: "unknown", title: "День не указан", shows: withoutDay))
        }
        return days
    }

    private static func scheduleShow(from row: [String: Any]) -> TVShow? {
        let release = row["release"] as? [String: Any] ?? [:]
        guard let name = nestedString(release, keys: ["name", "main"]), !name.isEmpty else {
            return nil
        }
        let image = nestedString(release, keys: ["poster", "src"])
            ?? nestedString(release, keys: ["poster", "preview"])
        let episode = row["next_release_episode_number"]
        let episodeText = episode.map { "Новый эпизод • серия \(string($0) ?? "")" }
            ?? "В расписании"
        let releaseID = string(release["id"]) ?? string(release["alias"])
        return TVShow(
            id: releaseID ?? name,
            releaseID: releaseID,
            title: name,
            subtitle: episodeText,
            description: string(release["description"]) ?? "",
            imageURL: imageURL(image),
            destination: nil
        )
    }

    static func episodes(releaseID: String) async throws -> [TVEpisode] {
        let data = try await request("anime/releases/\(releaseID)")
        let release = try JSONSerialization.jsonObject(with: data) as? [String: Any] ?? [:]
        let rows = release["episodes"] as? [[String: Any]] ?? []
        return rows.enumerated().map { index, row in
            let ordinal = string(row["ordinal"])
                .flatMap(Int.init)
                ?? (string(row["ordinal"])).flatMap(Int.init)
            let publishedAt = ["created_at", "published_at", "updated_at"]
                .compactMap { string(row[$0]) }
                .compactMap(parseDate)
                .first
            let name = string(row["name"]) ?? string(row["name_english"])
            let title: String
            if let name, !name.isEmpty, let ordinal {
                title = "Серия \(ordinal) — \(name)"
            } else if let name, !name.isEmpty {
                title = name
            } else {
                title = "Серия \(ordinal.map(String.init) ?? String(index + 1))"
            }
            let videoURL = ["hls_1080", "hls_720", "hls_480"]
                .compactMap { imageURL(string(row[$0])) }
                .first
            return TVEpisode(
                id: string(row["id"]) ?? String(index),
                title: title,
                videoURL: videoURL,
                ordinal: ordinal,
                publishedAt: publishedAt
            )
        }
    }

    static func login(login: String, password: String) async throws -> String {
        let body = try JSONSerialization.data(withJSONObject: ["login": login, "password": password])
        let data = try await request("accounts/users/auth/login", method: "POST", body: body)
        let response = try JSONSerialization.jsonObject(with: data) as? [String: Any] ?? [:]
        guard let token = string(response["token"]), !token.isEmpty else {
            throw URLError(.userAuthenticationRequired)
        }
        return token
    }

    static func profile(token: String) async throws -> String {
        let data = try await request("accounts/users/me/profile", token: token)
        let response = try JSONSerialization.jsonObject(with: data) as? [String: Any] ?? [:]
        guard let name = string(response["nickname"]), !name.isEmpty else {
            throw URLError(.userAuthenticationRequired)
        }
        return name
    }

    static func favorites(token: String) async throws -> [TVShow] {
        let limit = 50
        var page = 1
        var shows: [TVShow] = []
        while page <= 100 {
            let data = try await request(
                "accounts/users/me/favorites/releases",
                query: [URLQueryItem(name: "page", value: String(page)), URLQueryItem(name: "limit", value: String(limit))],
                token: token
            )
            let response = try JSONSerialization.jsonObject(with: data)
            let rows = (response as? [[String: Any]])
                ?? ((response as? [String: Any])?["data"] as? [[String: Any]])
                ?? []
            shows.append(contentsOf: rows.compactMap(favoriteShow(from:)))
            guard rows.count == limit else { break }
            page += 1
        }
        return shows
    }

    private static func favoriteShow(from row: [String: Any]) -> TVShow? {
        let id = string(row["id"])
        let alias = string(row["alias"])
        let name = nestedString(row, keys: ["name", "main"])
            ?? nestedString(row, keys: ["name", "english"])
        guard let name, !name.isEmpty else { return nil }
        let image = nestedString(row, keys: ["poster", "src"])
            ?? nestedString(row, keys: ["poster", "preview"])
        let year = (row["year"] as? NSNumber)?.intValue ?? (row["year"] as? String).flatMap(Int.init)
        let season = nestedString(row, keys: ["season", "description"])
            ?? nestedString(row, keys: ["season", "value"])
            ?? year.map(String.init) ?? ""
        let subtitle = [season, string(row["episodes_total"]).map { "\($0) серий" }]
            .compactMap { $0 }
            .filter { !$0.isEmpty }
            .joined(separator: " • ")
        let addedAt = ["added_at", "favorite_added_at", "created_at"]
            .compactMap { string(row[$0]) }
            .compactMap(parseDate)
            .first
        let isOngoing: Bool = {
            if let value = row["is_ongoing"] as? Bool { return value }
            if let value = row["is_ongoing"] as? NSNumber { return value.boolValue }
            if let status = row["status"] as? [String: Any] {
                let value = TVAPI.string(status["value"])
                    ?? TVAPI.string(status["description"])
                return value?.lowercased().contains("онго") == true
                    || value?.lowercased().contains("ongoing") == true
            }
            return false
        }()
        return TVShow(
            id: id ?? alias ?? name,
            releaseID: alias ?? id,
            title: name,
            subtitle: subtitle,
            description: string(row["description"]) ?? "",
            imageURL: imageURL(image),
            destination: nil,
            year: year,
            addedAt: addedAt,
            isOngoing: isOngoing
        )
    }

    private static func request(
        _ path: String,
        query: [URLQueryItem] = [],
        method: String = "GET",
        token: String? = nil,
        body: Data? = nil
    ) async throws -> Data {
        var components = URLComponents(url: baseURL.appendingPathComponent(path), resolvingAgainstBaseURL: false)!
        components.queryItems = query.isEmpty ? nil : query
        guard let url = components.url else { throw URLError(.badURL) }
        var request = URLRequest(url: url)
        request.timeoutInterval = 20
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpMethod = method
        request.httpBody = body
        if let token {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw URLError(.badServerResponse)
        }
        guard (200..<300).contains(httpResponse.statusCode) else {
            var message: String?
            if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
                if let error = string(json["error"]) ?? string(json["message"]) {
                    message = error
                } else if let errors = json["errors"] as? [String: Any] {
                    message = errors.values.compactMap { value in
                        if let values = value as? [String], let first = values.first { return first }
                        return string(value)
                    }.first
                }
            }
            throw TVAPIError(statusCode: httpResponse.statusCode, message: message)
        }
        return data
    }

    private static func string(_ value: Any?) -> String? {
        if let value = value as? String { return value }
        if let value = value as? NSNumber { return value.stringValue }
        return nil
    }

    private static func parseDate(_ value: String) -> Date? {
        let fractional = ISO8601DateFormatter()
        fractional.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = fractional.date(from: value) { return date }
        let standard = ISO8601DateFormatter()
        return standard.date(from: value)
    }

    private static func nestedString(_ value: [String: Any]?, keys: [String]) -> String? {
        guard var current = value else { return nil }
        for key in keys {
            guard let next = current[key] as? [String: Any] else {
                return string(current[key])
            }
            current = next
        }
        return nil
    }

    private static func imageURL(_ value: String?) -> URL? {
        guard let value, !value.isEmpty else { return nil }
        if value.hasPrefix("//") { return URL(string: "https:\(value)") }
        if let url = URL(string: value), url.scheme != nil { return url }
        let path = value.hasPrefix("/") ? String(value.dropFirst()) : value
        return URL(string: path, relativeTo: mediaBaseURL)?.absoluteURL
    }
}

private enum TVTokenStore {
    private static let service = "ME.Anilibria-TV.account"
    private static let account = "api-token"

    static func read() -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var result: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    static func save(_ token: String) throws {
        let data = Data(token.utf8)
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        let attributes: [String: Any] = [kSecValueData as String: data]
        let status = SecItemUpdate(query as CFDictionary, attributes as CFDictionary)
        if status == errSecItemNotFound {
            var insert = query
            insert[kSecValueData as String] = data
            let insertStatus = SecItemAdd(insert as CFDictionary, nil)
            guard insertStatus == errSecSuccess else { throw URLError(.cannotWriteToFile) }
        } else if status != errSecSuccess {
            throw URLError(.cannotWriteToFile)
        }
    }

    static func delete() {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        SecItemDelete(query as CFDictionary)
    }
}
