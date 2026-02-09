import SwiftUI

/// Card component for displaying an assistant
/// Minimum 80pt height with warm background and large text
struct AssistantCard: View {
    let assistant: AssistantConfig
    var isCommunity: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 10) {
                Text(assistant.name)
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundColor(.hearcraftText)
                    .lineLimit(2)

                Text(assistant.displayDescription)
                    .font(.system(size: 17))
                    .foregroundColor(.hearcraftSecondary)
                    .lineLimit(3)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 22)
            .padding(.vertical, 20)
            .frame(minHeight: 96)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(
                        isCommunity
                            ? Color.hearcraftSecondary.opacity(0.08)
                            : Color.hearcraftPrimary.opacity(0.08)
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(
                        isCommunity
                            ? Color.hearcraftSecondary.opacity(0.15)
                            : Color.hearcraftPrimary.opacity(0.2),
                        lineWidth: 1
                    )
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(CardButtonStyle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(assistant.name). \(assistant.displayDescription)")
        .accessibilityHint("Double tap to open \(assistant.name)")
        .accessibilityAddTraits(.isButton)
    }
}

/// Custom button style for cards
struct CardButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
            .opacity(configuration.isPressed ? 0.9 : 1.0)
            .animation(.easeInOut(duration: 0.15), value: configuration.isPressed)
    }
}

struct AssistantCard_Previews: PreviewProvider {
    static var previews: some View {
        VStack(spacing: 16) {
            AssistantCard(
                assistant: AssistantConfig.sampleAssistant,
                action: {}
            )

            AssistantCard(
                assistant: AssistantConfig.sampleAssistant,
                isCommunity: true,
                action: {}
            )
        }
        .padding()
        .background(Color.hearcraftBackground)
    }
}
