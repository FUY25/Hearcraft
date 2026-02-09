import SwiftUI

/// List of assistant cards with community section
/// Features large, tappable cards with minimum 80pt height
struct AssistantListView: View {
    @EnvironmentObject private var appState: AppState
    @Environment(\.dismiss) private var dismiss
    @State private var selectedAssistant: AssistantConfig? = nil
    @State private var isManaging = false
    @State private var pendingDelete: AssistantConfig? = nil

    var body: some View {
        NavigationStack {
            ZStack {
                Color.hearcraftBackground
                    .ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        // My Assistants section
                        SectionHeader(title: "My Crafts")

                        if appState.myAssistants.isEmpty {
                            EmptyStateCard()
                        } else {
                            ForEach(appState.myAssistants) { assistant in
                                VStack(spacing: 12) {
                                    AssistantCard(assistant: assistant) {
                                        guard !isManaging else { return }
                                        selectedAssistant = assistant
                                    }

                                    if isManaging {
                                        VStack(spacing: 10) {
                                            ShareLink(item: sharePayload(for: assistant)) {
                                                Text("Share \(assistant.name)")
                                                    .font(.system(size: 18, weight: .semibold))
                                                    .frame(maxWidth: .infinity)
                                                    .padding(.vertical, 12)
                                                    .foregroundColor(.hearcraftText)
                                                    .background(Color.hearcraftPrimary.opacity(0.16))
                                                    .cornerRadius(14)
                                            }
                                            .accessibilityLabel("Share \(assistant.name)")
                                            .accessibilityHint("Double tap to share this craft.")

                                            Button(role: .destructive) {
                                                pendingDelete = assistant
                                            } label: {
                                                Text("Delete \(assistant.name)")
                                                    .font(.system(size: 18, weight: .semibold))
                                                    .frame(maxWidth: .infinity)
                                                    .padding(.vertical, 12)
                                                    .foregroundColor(.white)
                                                    .background(Color.red.opacity(0.85))
                                                    .cornerRadius(14)
                                            }
                                            .accessibilityLabel("Delete \(assistant.name)")
                                            .accessibilityHint("Double tap to delete this craft.")
                                        }
                                    }
                                }
                            }
                        }

                        // Community section
                        SectionHeader(title: "Community")
                            .padding(.top, 16)

                        ForEach(appState.communityAssistants) { assistant in
                            AssistantCard(assistant: assistant, isCommunity: true) {
                                selectedAssistant = assistant
                            }
                        }

                        // Bottom padding for tab bar
                        Spacer()
                            .frame(height: 20)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 20)
                }

            }
            .navigationTitle("My Crafts")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: { isManaging.toggle() }) {
                        Text(isManaging ? "Done" : "Manage")
                            .font(.system(size: 18, weight: .bold))
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .background(Color.hearcraftPrimary.opacity(0.14))
                            .cornerRadius(12)
                    }
                    .accessibilityLabel(isManaging ? "Done managing crafts" : "Manage crafts")
                }
            }
            .fullScreenCover(item: $selectedAssistant) { assistant in
                AssistantRuntimeView(assistant: assistant)
            }
            .alert(item: $pendingDelete) { assistant in
                Alert(
                    title: Text("Delete \(assistant.name)?"),
                    message: Text("This will permanently remove the craft."),
                    primaryButton: .destructive(Text("Delete")) {
                        appState.deleteAssistant(assistant)
                    },
                    secondaryButton: .cancel()
                )
            }
            .task {
                await appState.loadCommunityAssistants()
            }
        }
        .safeAreaInset(edge: .bottom) {
            VStack {
                HomeButton {
                    dismiss()
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 8)
            }
            .frame(maxWidth: .infinity)
            .padding(.top, 6)
            .background(Color.hearcraftBackground.opacity(0.96))
        }
    }

    private func sharePayload(for assistant: AssistantConfig) -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        if let data = try? encoder.encode(assistant),
           let json = String(data: data, encoding: .utf8) {
            return json
        }
        return """
        Hearcraft Craft: \(assistant.name)
        \(assistant.displayDescription)
        """
    }
}

/// Section header component
struct SectionHeader: View {
    let title: String

    var body: some View {
        Text(title)
            .font(.system(size: 22, weight: .bold))
            .foregroundColor(.hearcraftText)
            .accessibilityAddTraits(.isHeader)
    }
}

/// Empty state when no assistants exist
struct EmptyStateCard: View {
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "plus.circle.dashed")
                .font(.system(size: 48))
                .foregroundColor(.hearcraftSecondary)

            Text("No crafts yet")
                .font(.system(size: 18, weight: .medium))
                .foregroundColor(.hearcraftSecondary)

            Text("Create your first craft")
                .font(.system(size: 16))
                .foregroundColor(.hearcraftSecondary.opacity(0.8))
        }
        .frame(maxWidth: .infinity)
        .frame(minHeight: 120)
        .background(Color.hearcraftSecondary.opacity(0.1))
        .cornerRadius(16)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("No crafts yet. Create your first craft.")
    }
}

struct AssistantListView_Previews: PreviewProvider {
    static var previews: some View {
        AssistantListView()
            .environmentObject(AppState())
    }
}
