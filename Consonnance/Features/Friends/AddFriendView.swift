import SwiftUI

struct AddFriendView: View {
    @ObservedObject var vm: FriendsViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var code = ""
    @FocusState private var isFocused: Bool

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                VStack(spacing: 8) {
                    Image(systemName: "person.badge.plus")
                        .font(.system(size: 44))
                        .foregroundStyle(.green)
                    Text("Enter Invite Code")
                        .font(.title2.bold())
                    Text("Ask a friend for their 8-character invite code")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.top, 8)

                TextField("e.g. ABCD1234", text: $code)
                    .font(.title3.monospacedDigit())
                    .multilineTextAlignment(.center)
                    .textInputAutocapitalization(.characters)
                    .autocorrectionDisabled()
                    .padding()
                    .background(.quaternary, in: RoundedRectangle(cornerRadius: 12))
                    .focused($isFocused)
                    .onChange(of: code) { _, new in
                        code = String(new.uppercased().prefix(8))
                        if code.count == 8 {
                            isFocused = false
                            Task { await vm.lookupInviteCode(code) }
                        }
                    }

                // Result
                switch vm.addFriendStatus {
                case .searching:
                    ProgressView()
                case .found(let user):
                    FoundUserCard(user: user) {
                        Task { await vm.addFriend(user) }
                    }
                case .notFound:
                    Label("No user found with that code", systemImage: "xmark.circle")
                        .foregroundStyle(.red)
                        .font(.subheadline)
                case .added:
                    Label("Friend added!", systemImage: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                        .font(.subheadline)
                        .onAppear {
                            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { dismiss() }
                        }
                case .error(let msg):
                    Text(msg).foregroundStyle(.red).font(.caption)
                case .idle:
                    EmptyView()
                }

                Spacer()
            }
            .padding(.horizontal, 24)
            .navigationTitle("Add Friend")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        vm.resetAddStatus()
                        dismiss()
                    }
                }
            }
            .onAppear { isFocused = true }
        }
    }
}

struct FoundUserCard: View {
    let user: AppUser
    let onAdd: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            AvatarView(url: user.avatarURL, name: user.displayName, size: 48)
            VStack(alignment: .leading, spacing: 2) {
                Text(user.displayName).font(.headline)
                Text("@\(user.username)").font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            Button("Add", action: onAdd)
                .buttonStyle(.borderedProminent)
                .tint(.green)
        }
        .padding()
        .background(.quaternary, in: RoundedRectangle(cornerRadius: 12))
    }
}
