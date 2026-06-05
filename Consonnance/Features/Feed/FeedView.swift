import SwiftUI

struct FeedView: View {
    @EnvironmentObject var authVM: AuthViewModel
    @StateObject private var vm = FeedViewModel()

    var body: some View {
        NavigationStack {
            Group {
                if vm.isLoading && vm.feedItems.isEmpty {
                    ProgressView()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if vm.feedItems.isEmpty {
                    EmptyFeedView()
                } else {
                    ScrollView {
                        LazyVStack(spacing: 12) {
                            ForEach(vm.feedItems) { item in
                                FeedCard(
                                    item: item,
                                    isTopTracksExpanded: vm.expandedTopTracks.contains(item.id),
                                    onToggleTopTracks: { vm.toggleTopTracks(for: item.id) }
                                )
                            }
                        }
                        .padding(.horizontal)
                        .padding(.top, 8)
                    }
                    .refreshable {
                        if let userId = authVM.currentUser?.id {
                            await vm.refresh(currentUserId: userId)
                        }
                    }
                }
            }
            .navigationTitle("Feed")
            .navigationBarTitleDisplayMode(.large)
        }
        .task {
            if let userId = authVM.currentUser?.id {
                await vm.load(currentUserId: userId)
            }
        }
        .onDisappear { vm.stopPolling() }
    }
}

// MARK: - Feed Card

struct FeedCard: View {
    let item: FeedItem
    let isTopTracksExpanded: Bool
    let onToggleTopTracks: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // User header
            HStack(spacing: 12) {
                AvatarView(url: item.user.avatarURL, name: item.user.displayName, size: 40)
                VStack(alignment: .leading, spacing: 2) {
                    Text(item.user.displayName)
                        .font(.headline)
                    PlaybackStatusLabel(nowPlaying: item.nowPlaying, username: item.user.username)
                }
                Spacer()
                PlatformBadge(user: item.user)
            }
            .padding(.horizontal, 16)
            .padding(.top, 16)

            // Now Playing / Last Played
            if let np = item.nowPlaying {
                NowPlayingRow(nowPlaying: np)
                    .padding(.horizontal, 16)
                    .padding(.top, 12)
            }

            // Top Tracks toggle
            if !item.topTracks.isEmpty {
                Divider().padding(.top, 12)

                Button(action: onToggleTopTracks) {
                    HStack {
                        Image(systemName: "chart.bar.fill")
                            .font(.caption)
                        Text("Top tracks this week")
                            .font(.subheadline.weight(.medium))
                        Spacer()
                        Image(systemName: isTopTracksExpanded ? "chevron.up" : "chevron.down")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .foregroundStyle(.primary)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                }

                if isTopTracksExpanded {
                    VStack(spacing: 0) {
                        ForEach(Array(item.topTracks.prefix(10).enumerated()), id: \.element.id) { index, topTrack in
                            TopTrackRow(rank: index + 1, track: topTrack.track)
                            if index < min(item.topTracks.count, 10) - 1 {
                                Divider().padding(.leading, 52)
                            }
                        }
                    }
                    .padding(.bottom, 8)
                }
            } else {
                Spacer().frame(height: 16)
            }
        }
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
    }
}

// MARK: - Playback status label (header subtitle)

struct PlaybackStatusLabel: View {
    let nowPlaying: NowPlaying?
    let username: String

    var body: some View {
        if let np = nowPlaying {
            if np.isPlaying {
                HStack(spacing: 4) {
                    Image(systemName: "waveform")
                        .font(.caption2)
                        .foregroundStyle(.green)
                        .symbolEffect(.variableColor.iterative)
                    Text("Currently listening")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            } else {
                HStack(spacing: 4) {
                    Image(systemName: "clock")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    Text("Last played")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        } else {
            Text("@\(username)")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}

// MARK: - Now Playing Row

struct NowPlayingRow: View {
    let nowPlaying: NowPlaying

    var body: some View {
        HStack(spacing: 12) {
            ArtworkView(url: nowPlaying.track.artworkURL, size: 52)
            VStack(alignment: .leading, spacing: 3) {
                // "Last played" prefix for Apple Music when not actively playing
                if !nowPlaying.isPlaying && nowPlaying.track.platform == .appleMusic {
                    Text("Last played")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
                Text(nowPlaying.track.title)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                Text(nowPlaying.track.artist)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer()
        }
    }
}

// MARK: - Top Track Row

struct TopTrackRow: View {
    let rank: Int
    let track: Track

    var body: some View {
        HStack(spacing: 12) {
            Text("\(rank)")
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)
                .frame(width: 20, alignment: .trailing)
            ArtworkView(url: track.artworkURL, size: 36)
            VStack(alignment: .leading, spacing: 2) {
                Text(track.title)
                    .font(.subheadline)
                    .lineLimit(1)
                Text(track.artist)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer()
            Image(systemName: track.platform == .spotify ? "music.note" : "applelogo")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
    }
}

// MARK: - Empty state

struct EmptyFeedView: View {
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "person.2.slash")
                .font(.system(size: 48))
                .foregroundStyle(.secondary)
            Text("No friends yet")
                .font(.title3.bold())
            Text("Add friends to see what they're listening to")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(32)
    }
}
