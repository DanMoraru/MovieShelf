import Foundation

/// TMDB configuration.
///
/// The API key is NOT stored in code (the course rules say never to push keys to GitHub).
/// It's read at runtime from, in order:
///  1. The `TMDB_API_KEY` environment variable in the Xcode scheme
///     (Product > Scheme > Edit Scheme > Run > Arguments > Environment Variables).
///  2. `Config/Secrets.plist`, which is listed in .gitignore.
///     Create it by copying `Config/Secrets.example.plist` (see README).
///
/// Both the short v3 "API Key" and the long v4 "API Read Access Token" work.
enum APIConfig {
    /// The key to use, or nil if none has been set up.
    static var tmdbAPIKey: String? {
        let candidates = [ProcessInfo.processInfo.environment["TMDB_API_KEY"], keyFromSecretsFile()]
        for candidate in candidates {
            let key = cleaned(candidate)
            if isUsable(key) { return key }
        }
        return nil
    }

    static let tmdbBaseURL = "https://api.themoviedb.org/3"
    static let tmdbImageBaseURL = "https://image.tmdb.org/t/p"

    // MARK: Helpers

    /// Reads `TMDB_API_KEY` from Secrets.plist in the app bundle.
    private static func keyFromSecretsFile() -> String? {
        guard
            let url = Bundle.main.url(forResource: "Secrets", withExtension: "plist"),
            let data = try? Data(contentsOf: url),
            let plist = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any]
        else { return nil }
        return plist["TMDB_API_KEY"] as? String
    }

    /// Removes spaces, line breaks and stray quotes left over from copy-pasting.
    private static func cleaned(_ value: String?) -> String {
        (value ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .trimmingCharacters(in: CharacterSet(charactersIn: "\"'“”"))
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// A placeholder like "YOUR_TMDB_API_KEY" isn't a real key.
    private static func isUsable(_ key: String) -> Bool {
        !key.isEmpty && !key.uppercased().hasPrefix("YOUR_")
    }
}
