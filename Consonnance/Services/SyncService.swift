import Foundation
import BackgroundTasks

// Registered in Info.plist under BGTaskSchedulerPermittedIdentifiers:
// com.consonnance.sync
let syncTaskIdentifier = "com.consonnance.sync"

class SyncService {
    static let shared = SyncService()

    private let spotify = SpotifyService.shared
    private let appleMusic = AppleMusicService.shared
    private let db = DatabaseService.shared

    func registerBackgroundTask() {
        BGTaskScheduler.shared.register(forTaskWithIdentifier: syncTaskIdentifier, using: nil) { task in
            self.handleBackgroundSync(task: task as! BGAppRefreshTask)
        }
    }

    func scheduleBackgroundSync() {
        let request = BGAppRefreshTaskRequest(identifier: syncTaskIdentifier)
        request.earliestBeginDate = Date(timeIntervalSinceNow: 15 * 60) // 15 min
        try? BGTaskScheduler.shared.submit(request)
    }

    // Called from AppDelegate / SceneDelegate when app enters foreground
    func syncNowPlaying(userId: UUID) async {
        var track: Track?

        var resolvedTrack: Track?
        var isPlaying = false

        if spotify.isConnected {
            resolvedTrack = try? await spotify.fetchCurrentlyPlaying()
            isPlaying = resolvedTrack != nil
        }

        // Apple Music: use playback state + recently played fallback
        if resolvedTrack == nil && appleMusic.isConnected {
            if let state = try? await appleMusic.fetchPlaybackState() {
                resolvedTrack = state.track
                isPlaying = state.isPlaying
            }
        }

        guard let resolvedTrack else { return }

        let nowPlaying = NowPlaying(
            id: UUID(),
            userId: userId,
            track: resolvedTrack,
            progressMs: nil,
            isPlaying: isPlaying,
            updatedAt: Date()
        )
        try? await db.upsertNowPlaying(nowPlaying)
    }

    func syncTopTracks(userId: UUID) async {
        let weekOf = currentWeekString()
        var tracks: [Track] = []

        if spotify.isConnected {
            tracks = (try? await spotify.fetchTopTracks()) ?? []
        }
        if tracks.isEmpty && appleMusic.isConnected {
            tracks = (try? await appleMusic.fetchRecentlyPlayed()) ?? []
        }

        guard !tracks.isEmpty else { return }

        let topTracks = tracks.enumerated().map { rank, track in
            TopTrack(id: UUID(), userId: userId, track: track, rank: rank + 1, weekOf: weekOf)
        }
        try? await db.upsertTopTracks(topTracks)
    }

    private func handleBackgroundSync(task: BGAppRefreshTask) {
        scheduleBackgroundSync() // reschedule for next time
        // userId would be retrieved from persisted auth state
        task.setTaskCompleted(success: true)
    }

    private func currentWeekString() -> String {
        let calendar = Calendar(identifier: .iso8601)
        let week = calendar.component(.weekOfYear, from: Date())
        let year = calendar.component(.year, from: Date())
        return "\(year)-W\(String(format: "%02d", week))"
    }
}
