import SwiftUI

struct TogglePill: View {
    let title: String
    let active: Bool
    let action: () -> Void

    init(_ title: String, active: Bool, action: @escaping () -> Void) {
        self.title = title
        self.active = active
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.callout.weight(.semibold))
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(active ? Color.accentColor : Color.secondary.opacity(0.25))
                )
                .foregroundColor(active ? .white : .primary)
        }
        .buttonStyle(.plain)
    }
}
