import Foundation

enum TMDBError: LocalizedError {
    case missingAPIKey
    case invalidURL
    /// HTTP status plus TMDB's own `status_code` / `status_message`, when it sends one.
    case http(status: Int, tmdbCode: Int?, message: String?)
    case decoding(Error)

    var errorDescription: String? {
        switch self {
        case .missingAPIKey:
            return "No TMDB API key found. Copy Config/Secrets.example.plist to Config/Secrets.plist, paste your key into it, then run the app again (see README)."
        case .invalidURL:
            return "Couldn't build the request URL."
        case .http(let status, let tmdbCode, let message):
            var text = "TMDB error (HTTP \(status)"
            if let tmdbCode { text += ", code \(tmdbCode)" }
            text += ")"
            if let message { text += ": \(message)" }
            if tmdbCode == 32 {
                text += "\nVerify your TMDB email address, then try again."
            } else if status == 401 {
                text += "\nCheck that the full key is pasted in Config/APIConfig.swift."
            }
            return text
        case .decoding(let error):
            return "Couldn't read TMDB's response: \(error.localizedDescription)"
        }
    }
}

/// The JSON body TMDB sends with errors, e.g. {"status_code":7,"status_message":"Invalid API key..."}.
private struct TMDBErrorBody: Decodable {
    let statusCode: Int?
    let statusMessage: String?
}

/// The built-in lists shown on the Discover tab.
enum MovieCategory: String, CaseIterable, Identifiable {
    case trending, popular, topRated, nowPlaying, upcoming

    var id: String { rawValue }

    var title: String {
        switch self {
        case .trending: return "Trending"
        case .popular: return "Popular"
        case .topRated: return "Top Rated"
        case .nowPlaying: return "In Theaters"
        case .upcoming: return "Upcoming"
        }
    }

    var path: String {
        switch self {
        case .trending: return "trending/movie/week"
        case .popular: return "movie/popular"
        case .topRated: return "movie/top_rated"
        case .nowPlaying: return "movie/now_playing"
        case .upcoming: return "movie/upcoming"
        }
    }
}

/// Thin async/await wrapper around the TMDB v3 REST API.
struct TMDBService {
    static let shared = TMDBService()

    var session: URLSession = .shared

    // MARK: Endpoints

    func searchMovies(query: String, page: Int = 1) async throws -> TMDBPagedResponse<TMDBMovie> {
        try await get("search/movie", query: [
            "query": query,
            "page": String(page),
            "include_adult": "false",
        ])
    }

    func movies(in category: MovieCategory, page: Int = 1) async throws -> TMDBPagedResponse<TMDBMovie> {
        try await get(category.path, query: ["page": String(page)])
    }

    func discover(genreID: Int, page: Int = 1) async throws -> TMDBPagedResponse<TMDBMovie> {
        try await get("discover/movie", query: [
            "with_genres": String(genreID),
            "sort_by": "popularity.desc",
            "include_adult": "false",
            "page": String(page),
        ])
    }

    func genres() async throws -> [TMDBGenre] {
        let list: TMDBGenreList = try await get("genre/movie/list", query: [:])
        return list.genres
    }

    func movieDetail(id: Int) async throws -> TMDBMovieDetail {
        try await get("movie/\(id)", query: ["append_to_response": "credits"])
    }

    // MARK: Images

    /// Sizes: posters w92/w154/w185/w342/w500/w780, backdrops w300/w780/w1280, profiles w45/w185.
    static func imageURL(path: String?, size: String = "w342") -> URL? {
        guard let path, !path.isEmpty else { return nil }
        return URL(string: "\(APIConfig.tmdbImageBaseURL)/\(size)\(path)")
    }

    // MARK: Networking

    private func get<T: Decodable>(_ path: String, query: [String: String]) async throws -> T {
        guard let key = APIConfig.tmdbAPIKey else { throw TMDBError.missingAPIKey }
        guard var components = URLComponents(string: "\(APIConfig.tmdbBaseURL)/\(path)") else {
            throw TMDBError.invalidURL
        }

        // v3 keys are 32 characters; v4 read-access tokens are long JWTs sent as a Bearer header.
        let usesBearerToken = key.count > 40

        var items = query.map { URLQueryItem(name: $0.key, value: $0.value) }
        items.append(URLQueryItem(name: "language", value: "en-US"))
        if !usesBearerToken {
            items.append(URLQueryItem(name: "api_key", value: key))
        }
        components.queryItems = items

        guard let url = components.url else { throw TMDBError.invalidURL }

        var request = URLRequest(url: url)
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        if usesBearerToken {
            request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
        }

        let (data, response) = try await session.data(for: request)

        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase

        if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
            let body = try? decoder.decode(TMDBErrorBody.self, from: data)
            #if DEBUG
            print("TMDB \(http.statusCode) for /\(path): \(String(data: data, encoding: .utf8) ?? "")")
            #endif
            throw TMDBError.http(status: http.statusCode, tmdbCode: body?.statusCode, message: body?.statusMessage)
        }
        do {
            return try decoder.decode(T.self, from: data)
        } catch {
            throw TMDBError.decoding(error)
        }
    }
}

extension Error {
    /// True when a request was cancelled on purpose (e.g. the user kept typing).
    var isCancellation: Bool {
        self is CancellationError || (self as? URLError)?.code == .cancelled
    }
}
