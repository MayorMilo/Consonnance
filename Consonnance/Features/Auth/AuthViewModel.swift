import Foundation
import Supabase

@MainActor
class AuthViewModel: ObservableObject {
    @Published var isAuthenticated = false
    @Published var currentUser: AppUser?
    @Published var isLoading = false
    @Published var errorMessage: String?

    init() {
        Task { await checkSession() }
    }

    func checkSession() async {
        do {
            let session = try await supabase.auth.session
            isAuthenticated = true
            currentUser = try await DatabaseService.shared.fetchUser(id: session.user.id)
        } catch {
            isAuthenticated = false
        }
    }

    func signInWithApple() async {
        isLoading = true
        defer { isLoading = false }
        do {
            try await supabase.auth.signInWithOAuth(provider: .apple)
            await checkSession()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func signOut() async {
        try? await supabase.auth.signOut()
        isAuthenticated = false
        currentUser = nil
    }

    func createProfile(username: String, displayName: String) async {
        guard let session = try? await supabase.auth.session else { return }
        isLoading = true
        defer { isLoading = false }
        do {
            let user = AppUser(
                id: session.user.id,
                username: username,
                displayName: displayName,
                avatarURL: nil,
                spotifyConnected: false,
                appleMusicConnected: false,
                inviteCode: generateInviteCode(),
                createdAt: Date()
            )
            try await DatabaseService.shared.upsertUser(user)
            currentUser = user
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func generateInviteCode() -> String {
        let chars = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
        return String((0..<8).map { _ in chars.randomElement()! })
    }
}
