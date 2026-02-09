import SwiftUI

/// Home view with a top-down 50/50 split for Create and My Crafts.
/// Uses extra-large tappable areas for VoiceOver users.
struct MainTabView: View {
    @EnvironmentObject private var appState: AppState
    @State private var showCreate = false
    @State private var showCrafts = false
    private let speedOptions: [(label: String, value: Double)] = [
        ("1x", 1.0),
        ("2x", 2.0),
        ("3x", 3.0),
        ("5x", 5.0)
    ]

    var body: some View {
        ZStack {
            VStack(spacing: 0) {
                SplitActionButton(
                    title: "Create",
                    subtitle: "Build a new craft",
                    iconName: "wand.and.stars",
                    accent: .hearcraftPrimary
                ) {
                    showCreate = true
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                Divider()
                    .background(Color.hearcraftSecondary.opacity(0.25))

                SplitActionButton(
                    title: "My Crafts",
                    subtitle: "Your assistants and presets",
                    iconName: "square.stack.3d.up",
                    accent: .hearcraftSecondary
                ) {
                    showCrafts = true
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.hearcraftBackground)
            .ignoresSafeArea(.container, edges: [.bottom])
        }
        .safeAreaInset(edge: .top) {
            VStack(spacing: 8) {
                SpeedCycleButton(
                    title: "Speech Speed",
                    currentLabel: speedLabel(for: appState.userProfile.speechSpeed)
                ) {
                    let nextValue = nextSpeedValue(from: appState.userProfile.speechSpeed)
                    appState.updateUserProfile(speechSpeed: nextValue)
                }
                .padding(.horizontal, 20)
                .padding(.top, 6)
            }
            .padding(.bottom, 10)
            .background(Color.hearcraftBackground.opacity(0.98))
        }
        .fullScreenCover(isPresented: $showCreate) {
            CreateAssistantView()
        }
        .fullScreenCover(isPresented: $showCrafts) {
            AssistantListView()
        }
    }
}

/// Large split button component
struct SplitActionButton: View {
    let title: String
    let subtitle: String
    let iconName: String
    let accent: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 24) {
                Image(systemName: iconName)
                    .font(.system(size: 54, weight: .semibold))
                    .foregroundColor(accent)
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 8) {
                    Text(title)
                        .font(.largeTitle.bold())
                        .foregroundColor(.hearcraftText)
                        .minimumScaleFactor(0.8)

                    Text(subtitle)
                        .font(.title3)
                        .foregroundColor(.hearcraftSecondary)
                        .minimumScaleFactor(0.8)
                }

                Spacer()
            }
            .padding(.horizontal, 28)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(accent.opacity(0.08))
            .contentShape(Rectangle())
        }
        .buttonStyle(ScaleButtonStyle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title). \(subtitle).")
        .accessibilityHint("Double tap to open \(title)")
    }
}

/// Floating speed control bar for default speech speed
struct SpeedCycleButton: View {
    let title: String
    let currentLabel: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: "speaker.wave.2.fill")
                    .font(.system(size: 26, weight: .semibold))
                    .foregroundColor(.hearcraftPrimary)

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(.hearcraftSecondary)

                    Text(currentLabel)
                        .font(.system(size: 30, weight: .bold))
                        .foregroundColor(.hearcraftText)
                }

                Spacer(minLength: 12)

                Text("Tap to change")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.hearcraftPrimary)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 18)
            .frame(maxWidth: .infinity, minHeight: 88)
            .background(Color.white.opacity(0.95))
            .cornerRadius(18)
            .shadow(color: Color.black.opacity(0.08), radius: 10, y: 6)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(title) \(currentLabel). Double tap to change.")
    }
}

private extension MainTabView {
    func speedLabel(for value: Double) -> String {
        if let match = speedOptions.min(by: { abs($0.value - value) < abs($1.value - value) }) {
            return match.label
        }
        return "1x"
    }

    func nextSpeedValue(from value: Double) -> Double {
        let sorted = speedOptions.map { $0.value }
        let currentIndex = sorted.enumerated()
            .min(by: { abs($0.element - value) < abs($1.element - value) })?
            .offset ?? 0
        let nextIndex = (currentIndex + 1) % sorted.count
        return sorted[nextIndex]
    }
}

struct MainTabView_Previews: PreviewProvider {
    static var previews: some View {
        MainTabView()
    }
}
