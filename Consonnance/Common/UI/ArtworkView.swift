import SwiftUI

struct ArtworkView: View {
    let url: String?
    let size: CGFloat

    var body: some View {
        Group {
            if let urlString = url, let imageURL = URL(string: urlString) {
                AsyncImage(url: imageURL) { phase in
                    switch phase {
                    case .success(let image):
                        image.resizable().scaledToFill()
                    default:
                        placeholderArtwork
                    }
                }
            } else {
                placeholderArtwork
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: size * 0.18))
    }

    private var placeholderArtwork: some View {
        ZStack {
            Color.secondary.opacity(0.2)
            Image(systemName: "music.note")
                .foregroundStyle(.secondary)
                .font(.system(size: size * 0.35))
        }
    }
}

struct AvatarView: View {
    let url: String?
    let name: String
    let size: CGFloat

    var body: some View {
        Group {
            if let urlString = url, let imageURL = URL(string: urlString) {
                AsyncImage(url: imageURL) { phase in
                    if case .success(let image) = phase {
                        image.resizable().scaledToFill()
                    } else {
                        initialsView
                    }
                }
            } else {
                initialsView
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
    }

    private var initialsView: some View {
        ZStack {
            Circle().fill(Color.accentColor.opacity(0.2))
            Text(initials)
                .font(.system(size: size * 0.38, weight: .semibold))
                .foregroundStyle(.accent)
        }
    }

    private var initials: String {
        name.split(separator: " ")
            .prefix(2)
            .compactMap(\.first)
            .map(String.init)
            .joined()
            .uppercased()
    }
}

struct PlatformBadge: View {
    let user: AppUser

    var body: some View {
        HStack(spacing: 4) {
            if user.spotifyConnected {
                Circle()
                    .fill(.green)
                    .frame(width: 8, height: 8)
            }
            if user.appleMusicConnected {
                Circle()
                    .fill(.pink)
                    .frame(width: 8, height: 8)
            }
        }
    }
}
