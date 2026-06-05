import Foundation

@MainActor
class FriendsViewModel: ObservableObject {
    @Published var friends: [AppUser] = []
    @Published var isLoading = false
    @Published var addFriendStatus: AddFriendStatus = .idle

    private var currentUserId: UUID?

    enum AddFriendStatus: Equatable {
        case idle
        case searching
        case found(AppUser)
        case added
        case notFound
        case error(String)
    }

    func load(currentUserId: UUID) async {
        self.currentUserId = currentUserId
        isLoading = true
        defer { isLoading = false }
        do {
            friends = try await DatabaseService.shared.fetchFriends(userId: currentUserId)
        } catch {
            // silent fail
        }
    }

    func lookupInviteCode(_ code: String) async {
        addFriendStatus = .searching
        do {
            if let user = try await DatabaseService.shared.fetchUserByInviteCode(code.uppercased()) {
                addFriendStatus = .found(user)
            } else {
                addFriendStatus = .notFound
            }
        } catch {
            addFriendStatus = .error(error.localizedDescription)
        }
    }

    func addFriend(_ friend: AppUser) async {
        guard let currentUserId else { return }
        do {
            try await DatabaseService.shared.addFriend(currentUserId: currentUserId, friendId: friend.id)
            friends.append(friend)
            addFriendStatus = .added
        } catch {
            addFriendStatus = .error(error.localizedDescription)
        }
    }

    func resetAddStatus() {
        addFriendStatus = .idle
    }
}
