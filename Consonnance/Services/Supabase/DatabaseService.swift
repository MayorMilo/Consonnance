import Foundation
import Supabase

class DatabaseService {
    static let shared = DatabaseService()

    // MARK: - User

    func upsertUser(_ user: AppUser) async throws {
        try await supabase.from("users").upsert(user).execute()
    }

    func fetchUser(id: UUID) async throws -> AppUser {
        try await supabase.from("users").select().eq("id", value: id).single().execute().value
    }

    func fetchUserByInviteCode(_ code: String) async throws -> AppUser? {
        let response: [AppUser] = try await supabase
            .from("users")
            .select()
            .eq("invite_code", value: code)
            .limit(1)
            .execute()
            .value
        return response.first
    }

    // MARK: - Now Playing

    func upsertNowPlaying(_ nowPlaying: NowPlaying) async throws {
        try await supabase.from("now_playing").upsert(nowPlaying).execute()
    }

    func fetchNowPlaying(userIds: [UUID]) async throws -> [NowPlaying] {
        let idStrings = userIds.map { $0.uuidString }
        return try await supabase
            .from("now_playing")
            .select("*, track:tracks(*)")
            .in("user_id", values: idStrings)
            .execute()
            .value
    }

    // MARK: - Top Tracks

    func upsertTopTracks(_ tracks: [TopTrack]) async throws {
        try await supabase.from("top_tracks").upsert(tracks).execute()
    }

    func fetchTopTracks(userId: UUID, weekOf: String) async throws -> [TopTrack] {
        return try await supabase
            .from("top_tracks")
            .select("*, track:tracks(*)")
            .eq("user_id", value: userId)
            .eq("week_of", value: weekOf)
            .order("rank")
            .execute()
            .value
    }

    // MARK: - Friends

    func addFriend(currentUserId: UUID, friendId: UUID) async throws {
        let friendship = [
            "requester_id": currentUserId.uuidString,
            "addressee_id": friendId.uuidString,
            "status": "accepted"
        ]
        try await supabase.from("friendships").insert(friendship).execute()
    }

    func fetchFriends(userId: UUID) async throws -> [AppUser] {
        // Fetch via RPC to get bidirectional friends
        return try await supabase
            .rpc("get_friends", params: ["user_id_param": userId.uuidString])
            .execute()
            .value
    }
}
