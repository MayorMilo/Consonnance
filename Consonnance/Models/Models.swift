import Foundation

// MARK: - User

struct AppUser: Codable, Identifiable {
    let id: UUID
    var username: String
    var displayName: String
    var avatarURL: String?
    var spotifyConnected: Bool
    var appleMusicConnected: Bool
    var inviteCode: String
    var createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id, username
        case displayName = "display_name"
        case avatarURL = "avatar_url"
        case spotifyConnected = "spotify_connected"
        case appleMusicConnected = "apple_music_connected"
        case inviteCode = "invite_code"
        case createdAt = "created_at"
    }
}

// MARK: - Track

struct Track: Codable, Identifiable, Equatable {
    let id: String
    var title: String
    var artist: String
    var albumTitle: String
    var artworkURL: String?
    var platform: MusicPlatform
    var durationMs: Int?

    enum CodingKeys: String, CodingKey {
        case id, title, artist
        case albumTitle = "album_title"
        case artworkURL = "artwork_url"
        case platform
        case durationMs = "duration_ms"
    }
}

enum MusicPlatform: String, Codable {
    case spotify
    case appleMusic = "apple_music"
}

// MARK: - Now Playing

struct NowPlaying: Codable, Identifiable {
    let id: UUID
    var userId: UUID
    var track: Track
    var progressMs: Int?
    var isPlaying: Bool
    var updatedAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case userId = "user_id"
        case track
        case progressMs = "progress_ms"
        case isPlaying = "is_playing"
        case updatedAt = "updated_at"
    }
}

// MARK: - Top Track

struct TopTrack: Codable, Identifiable {
    let id: UUID
    var userId: UUID
    var track: Track
    var rank: Int
    var weekOf: String // ISO8601 week string "2024-W23"

    enum CodingKeys: String, CodingKey {
        case id
        case userId = "user_id"
        case track, rank
        case weekOf = "week_of"
    }
}

// MARK: - Friend

struct Friendship: Codable, Identifiable {
    let id: UUID
    var requesterId: UUID
    var addresseeId: UUID
    var status: FriendshipStatus
    var createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case requesterId = "requester_id"
        case addresseeId = "addressee_id"
        case status
        case createdAt = "created_at"
    }
}

enum FriendshipStatus: String, Codable {
    case accepted
}

// MARK: - Feed Item (denormalized for display)

struct FeedItem: Identifiable {
    let id: UUID
    var user: AppUser
    var nowPlaying: NowPlaying?
    var topTracks: [TopTrack]
}
