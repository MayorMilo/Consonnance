import SwiftUI
import Supabase

@main
struct ConsonnanceApp: App {
    @StateObject private var authVM = AuthViewModel()
    @StateObject private var spotifyService = SpotifyService.shared

    var body: some Scene {
        WindowGroup {
            Group {
                if authVM.isAuthenticated {
                    MainTabView()
                        .environmentObject(authVM)
                        .environmentObject(spotifyService)
                } else {
                    AuthView()
                        .environmentObject(authVM)
                }
            }
            .onOpenURL { url in
                spotifyService.handleCallback(url: url)
            }
        }
    }
}
