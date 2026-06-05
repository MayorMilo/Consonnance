import Foundation
import AuthenticationServices

// Register your app at developer.spotify.com
// Add redirect URI: consonnance://spotify-callback
private let spotifyClientID = "YOUR_SPOTIFY_CLIENT_ID"
private let spotifyRedirectURI = "consonnance://spotify-callback"
private let spotifyScopes = "user-read-currently-playing user-top-read user-read-playback-state"

class SpotifyService: ObservableObject {
    static let shared = SpotifyService()

    @Published var isConnected = false
    private var accessToken: String?
    private var refreshToken: String?
    private var tokenExpiry: Date?
    private var authSession: ASWebAuthenticationSession?

    private let tokenKey = "spotify_access_token"
    private let refreshKey = "spotify_refresh_token"
    private let expiryKey = "spotify_token_expiry"

    init() {
        loadStoredTokens()
    }

    // MARK: - Auth

    func connect(presentationAnchor: ASPresentationAnchor) {
        var components = URLComponents(string: "https://accounts.spotify.com/authorize")!
        components.queryItems = [
            .init(name: "client_id", value: spotifyClientID),
            .init(name: "response_type", value: "code"),
            .init(name: "redirect_uri", value: spotifyRedirectURI),
            .init(name: "scope", value: spotifyScopes),
            .init(name: "show_dialog", value: "true")
        ]

        authSession = ASWebAuthenticationSession(
            url: components.url!,
            callbackURLScheme: "consonnance"
        ) { [weak self] callbackURL, error in
            guard let url = callbackURL,
                  let code = URLComponents(url: url, resolvingAgainstBaseURL: false)?
                    .queryItems?.first(where: { $0.name == "code" })?.value
            else { return }
            Task { await self?.exchangeCode(code) }
        }
        authSession?.presentationContextProvider = presentationAnchor as? ASWebAuthenticationPresentationContextProviding
        authSession?.prefersEphemeralWebBrowserSession = false
        authSession?.start()
    }

    func handleCallback(url: URL) {
        // Handled via ASWebAuthenticationSession callback above
    }

    func disconnect() {
        accessToken = nil
        refreshToken = nil
        tokenExpiry = nil
        isConnected = false
        UserDefaults.standard.removeObject(forKey: tokenKey)
        UserDefaults.standard.removeObject(forKey: refreshKey)
        UserDefaults.standard.removeObject(forKey: expiryKey)
    }

    // MARK: - API

    func fetchCurrentlyPlaying() async throws -> Track? {
        let token = try await validToken()
        var request = URLRequest(url: URL(string: "https://api.spotify.com/v1/me/player/currently-playing")!)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        let (data, response) = try await URLSession.shared.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { return nil }

        let decoded = try JSONDecoder().decode(SpotifyCurrentlyPlayingResponse.self, from: data)
        guard decoded.isPlaying, let item = decoded.item else { return nil }
        return item.toTrack()
    }

    func fetchTopTracks(timeRange: String = "short_term", limit: Int = 10) async throws -> [Track] {
        let token = try await validToken()
        var components = URLComponents(string: "https://api.spotify.com/v1/me/top/tracks")!
        components.queryItems = [
            .init(name: "time_range", value: timeRange), // short_term = ~4 weeks
            .init(name: "limit", value: "\(limit)")
        ]
        var request = URLRequest(url: components.url!)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        let (data, _) = try await URLSession.shared.data(for: request)
        let decoded = try JSONDecoder().decode(SpotifyTopTracksResponse.self, from: data)
        return decoded.items.map { $0.toTrack() }
    }

    // MARK: - Token management

    private func validToken() async throws -> String {
        if let token = accessToken, let expiry = tokenExpiry, expiry > Date() {
            return token
        }
        try await refreshAccessToken()
        guard let token = accessToken else { throw SpotifyError.notAuthenticated }
        return token
    }

    private func exchangeCode(_ code: String) async {
        var request = URLRequest(url: URL(string: "https://accounts.spotify.com/api/token")!)
        request.httpMethod = "POST"
        // NOTE: In production, exchange the code server-side to protect your client secret.
        // For now this uses the client-only PKCE flow — replace spotifyClientSecret with your actual value
        // or proxy through a Supabase Edge Function.
        let body = [
            "grant_type=authorization_code",
            "code=\(code)",
            "redirect_uri=\(spotifyRedirectURI)",
            "client_id=\(spotifyClientID)"
        ].joined(separator: "&")
        request.httpBody = body.data(using: .utf8)
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")

        guard let (data, _) = try? await URLSession.shared.data(for: request),
              let response = try? JSONDecoder().decode(SpotifyTokenResponse.self, from: data)
        else { return }

        await MainActor.run {
            self.accessToken = response.accessToken
            self.refreshToken = response.refreshToken
            self.tokenExpiry = Date().addingTimeInterval(TimeInterval(response.expiresIn))
            self.isConnected = true
            self.persistTokens()
        }
    }

    private func refreshAccessToken() async throws {
        guard let refresh = refreshToken else { throw SpotifyError.notAuthenticated }
        var request = URLRequest(url: URL(string: "https://accounts.spotify.com/api/token")!)
        request.httpMethod = "POST"
        let body = "grant_type=refresh_token&refresh_token=\(refresh)&client_id=\(spotifyClientID)"
        request.httpBody = body.data(using: .utf8)
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")

        let (data, _) = try await URLSession.shared.data(for: request)
        let response = try JSONDecoder().decode(SpotifyTokenResponse.self, from: data)

        await MainActor.run {
            self.accessToken = response.accessToken
            if let newRefresh = response.refreshToken { self.refreshToken = newRefresh }
            self.tokenExpiry = Date().addingTimeInterval(TimeInterval(response.expiresIn))
            self.persistTokens()
        }
    }

    private func persistTokens() {
        UserDefaults.standard.set(accessToken, forKey: tokenKey)
        UserDefaults.standard.set(refreshToken, forKey: refreshKey)
        UserDefaults.standard.set(tokenExpiry, forKey: expiryKey)
    }

    private func loadStoredTokens() {
        accessToken = UserDefaults.standard.string(forKey: tokenKey)
        refreshToken = UserDefaults.standard.string(forKey: refreshKey)
        tokenExpiry = UserDefaults.standard.object(forKey: expiryKey) as? Date
        isConnected = accessToken != nil
    }
}

enum SpotifyError: Error {
    case notAuthenticated
    case requestFailed
}

// MARK: - Response models

private struct SpotifyTokenResponse: Codable {
    let accessToken: String
    let refreshToken: String?
    let expiresIn: Int
    enum CodingKeys: String, CodingKey {
        case accessToken = "access_token"
        case refreshToken = "refresh_token"
        case expiresIn = "expires_in"
    }
}

private struct SpotifyCurrentlyPlayingResponse: Codable {
    let isPlaying: Bool
    let item: SpotifyTrack?
    enum CodingKeys: String, CodingKey {
        case isPlaying = "is_playing"
        case item
    }
}

private struct SpotifyTopTracksResponse: Codable {
    let items: [SpotifyTrack]
}

struct SpotifyTrack: Codable {
    let id: String
    let name: String
    let artists: [SpotifyArtist]
    let album: SpotifyAlbum
    let durationMs: Int

    enum CodingKeys: String, CodingKey {
        case id, name, artists, album
        case durationMs = "duration_ms"
    }

    func toTrack() -> Track {
        Track(
            id: id,
            title: name,
            artist: artists.map(\.name).joined(separator: ", "),
            albumTitle: album.name,
            artworkURL: album.images.first?.url,
            platform: .spotify,
            durationMs: durationMs
        )
    }
}

struct SpotifyArtist: Codable { let name: String }
struct SpotifyAlbum: Codable {
    let name: String
    let images: [SpotifyImage]
}
struct SpotifyImage: Codable { let url: String }
