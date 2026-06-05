import Foundation
import MusicKit

class AppleMusicService: ObservableObject {
    static let shared = AppleMusicService()

    @Published var isConnected = false
    @Published var authorizationStatus: MusicAuthorization.Status = .notDetermined

    func requestAuthorization() async {
        let status = await MusicAuthorization.request()
        await MainActor.run {
            self.authorizationStatus = status
            self.isConnected = status == .authorized
        }
    }

    // Returns (track, isCurrentlyPlaying).
    // isCurrentlyPlaying is true only when ApplicationMusicPlayer reports .playing
    // AND the queue has a current entry — Apple Music has no public "currently playing"
    // API so this only works while the app is in the foreground/active.
    // When not playing, falls back to the most recently played song.
    func fetchPlaybackState() async throws -> (track: Track, isPlaying: Bool)? {
        guard isConnected else { return nil }

        let player = ApplicationMusicPlayer.shared
        let isPlaying = player.state.playbackStatus == .playing

        // Try the live queue entry first (only meaningful when isPlaying)
        if isPlaying, let entry = player.queue.currentEntry, case .song(let song) = entry.item {
            return (trackFrom(song: song), true)
        }

        // Fall back to most recently played song
        if let recent = try await fetchRecentlyPlayed().first {
            return (recent, false)
        }

        return nil
    }

    func fetchRecentlyPlayed() async throws -> [Track] {
        guard isConnected else { return [] }
        var request = MusicRecentlyPlayedRequest<Song>()
        request.limit = 10
        let response = try await request.response()
        return response.items.map { trackFrom(song: $0) }
    }

    private func trackFrom(song: Song) -> Track {
        Track(
            id: song.id.rawValue,
            title: song.title,
            artist: song.artistName,
            albumTitle: song.albumTitle ?? "",
            artworkURL: song.artwork.map { artworkURL(for: $0) },
            platform: .appleMusic,
            durationMs: song.duration.map { Int($0 * 1000) }
        )
    }

    private func artworkURL(for artwork: Artwork) -> String {
        artwork.url(width: 300, height: 300)?.absoluteString ?? ""
    }
}
