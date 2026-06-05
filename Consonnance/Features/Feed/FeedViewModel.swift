import Foundation

@MainActor
class FeedViewModel: ObservableObject {
    @Published var feedItems: [FeedItem] = []
    @Published var isLoading = false
    @Published var expandedTopTracks: Set<UUID> = []

    private let db = DatabaseService.shared
    private var pollingTask: Task<Void, Never>?

    func load(currentUserId: UUID) async {
        isLoading = true
        defer { isLoading = false }
        await refresh(currentUserId: currentUserId)
        startPolling(currentUserId: currentUserId)
    }

    func refresh(currentUserId: UUID) async {
        do {
            let friends = try await db.fetchFriends(userId: currentUserId)
            let friendIds = friends.map(\.id)
            guard !friendIds.isEmpty else {
                feedItems = []
                return
            }

            let nowPlayingList = try await db.fetchNowPlaying(userIds: friendIds)
            let weekOf = currentWeekString()

            var items: [FeedItem] = []
            for friend in friends {
                let np = nowPlayingList.first(where: { $0.userId == friend.id })
                let tops = try await db.fetchTopTracks(userId: friend.id, weekOf: weekOf)
                items.append(FeedItem(id: friend.id, user: friend, nowPlaying: np, topTracks: tops))
            }
            feedItems = items
        } catch {
            // Keep existing data on error
        }
    }

    func toggleTopTracks(for userId: UUID) {
        if expandedTopTracks.contains(userId) {
            expandedTopTracks.remove(userId)
        } else {
            expandedTopTracks.insert(userId)
        }
    }

    func stopPolling() {
        pollingTask?.cancel()
    }

    private func startPolling(currentUserId: UUID) {
        pollingTask?.cancel()
        pollingTask = Task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(30))
                guard !Task.isCancelled else { break }
                await refresh(currentUserId: currentUserId)
            }
        }
    }

    private func currentWeekString() -> String {
        let calendar = Calendar(identifier: .iso8601)
        let week = calendar.component(.weekOfYear, from: Date())
        let year = calendar.component(.year, from: Date())
        return "\(year)-W\(String(format: "%02d", week))"
    }
}
