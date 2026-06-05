import SwiftUI

struct ProfileView: View {
    @EnvironmentObject var authVM: AuthViewModel
    @EnvironmentObject var spotifyService: SpotifyService
    @StateObject private var appleMusicService = AppleMusicService.shared
    @State private var showShareSheet = false
    @State private var syncTask: Task<Void, Never>?

    var body: some View {
        NavigationStack {
            List {
                // Profile header
                Section {
                    if let user = authVM.currentUser {
                        HStack(spacing: 16) {
                            AvatarView(url: user.avatarURL, name: user.displayName, size: 60)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(user.displayName).font(.title3.bold())
                                Text("@\(user.username)").font(.subheadline).foregroundStyle(.secondary)
                            }
                        }
                        .padding(.vertical, 4)

                        // Invite code
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Your invite code").font(.caption).foregroundStyle(.secondary)
                                Text(user.inviteCode)
                                    .font(.system(.body, design: .monospaced).bold())
                                    .foregroundStyle(.green)
                            }
                            Spacer()
                            Button {
                                showShareSheet = true
                            } label: {
                                Image(systemName: "square.and.arrow.up")
                            }
                        }
                    }
                }

                // Connected services
                Section("Music Services") {
                    SpotifyConnectRow()
                    AppleMusicConnectRow()
                }

                Section {
                    Button(role: .destructive) {
                        Task { await authVM.signOut() }
                    } label: {
                        Label("Sign Out", systemImage: "rectangle.portrait.and.arrow.right")
                    }
                }
            }
            .navigationTitle("Profile")
        }
        .sheet(isPresented: $showShareSheet) {
            if let code = authVM.currentUser?.inviteCode {
                ShareSheet(items: ["Join me on Consonnance! My invite code is \(code)"])
            }
        }
    }
}

struct SpotifyConnectRow: View {
    @EnvironmentObject var spotifyService: SpotifyService
    @State private var anchor: SpotifyAuthAnchor? = SpotifyAuthAnchor()

    var body: some View {
        HStack {
            Image(systemName: "music.note")
                .foregroundStyle(.green)
                .frame(width: 28)
            Text("Spotify")
            Spacer()
            if spotifyService.isConnected {
                Label("Connected", systemImage: "checkmark.circle.fill")
                    .font(.subheadline)
                    .foregroundStyle(.green)
                    .onTapGesture { spotifyService.disconnect() }
            } else {
                Button("Connect") {
                    if let anchor {
                        spotifyService.connect(presentationAnchor: anchor.window)
                    }
                }
                .buttonStyle(.bordered)
                .tint(.green)
            }
        }
    }
}

struct AppleMusicConnectRow: View {
    @ObservedObject var service = AppleMusicService.shared

    var body: some View {
        HStack {
            Image(systemName: "applelogo")
                .foregroundStyle(.pink)
                .frame(width: 28)
            Text("Apple Music")
            Spacer()
            if service.isConnected {
                Label("Connected", systemImage: "checkmark.circle.fill")
                    .font(.subheadline)
                    .foregroundStyle(.green)
            } else {
                Button("Connect") {
                    Task { await service.requestAuthorization() }
                }
                .buttonStyle(.bordered)
                .tint(.pink)
            }
        }
    }
}

// Provides an ASPresentationAnchor for Spotify OAuth sheet
class SpotifyAuthAnchor {
    var window: UIWindow {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first?.windows.first ?? UIWindow()
    }
}

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ vc: UIActivityViewController, context: Context) {}
}
