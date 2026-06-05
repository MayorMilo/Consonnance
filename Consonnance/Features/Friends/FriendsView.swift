import SwiftUI

struct FriendsView: View {
    @EnvironmentObject var authVM: AuthViewModel
    @StateObject private var vm = FriendsViewModel()
    @State private var showAddFriend = false

    var body: some View {
        NavigationStack {
            Group {
                if vm.friends.isEmpty && !vm.isLoading {
                    EmptyFriendsView(onAdd: { showAddFriend = true })
                } else {
                    List(vm.friends) { friend in
                        FriendRow(friend: friend)
                    }
                    .listStyle(.plain)
                }
            }
            .navigationTitle("Friends")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showAddFriend = true
                    } label: {
                        Image(systemName: "person.badge.plus")
                    }
                }
            }
            .sheet(isPresented: $showAddFriend) {
                AddFriendView(vm: vm)
            }
        }
        .task {
            if let userId = authVM.currentUser?.id {
                await vm.load(currentUserId: userId)
            }
        }
    }
}

struct FriendRow: View {
    let friend: AppUser

    var body: some View {
        HStack(spacing: 12) {
            AvatarView(url: friend.avatarURL, name: friend.displayName, size: 44)
            VStack(alignment: .leading, spacing: 2) {
                Text(friend.displayName)
                    .font(.headline)
                Text("@\(friend.username)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            HStack(spacing: 4) {
                if friend.spotifyConnected {
                    Image(systemName: "music.note")
                        .font(.caption)
                        .foregroundStyle(.green)
                }
                if friend.appleMusicConnected {
                    Image(systemName: "applelogo")
                        .font(.caption)
                        .foregroundStyle(.pink)
                }
            }
        }
        .padding(.vertical, 4)
    }
}

struct EmptyFriendsView: View {
    let onAdd: () -> Void

    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "person.2")
                .font(.system(size: 48))
                .foregroundStyle(.secondary)
            Text("Add your first friend")
                .font(.title3.bold())
            Text("Share your invite code or enter a friend's code to get started.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
            Button("Add Friend", action: onAdd)
                .buttonStyle(.borderedProminent)
        }
    }
}
