import SwiftUI

/// The controls of a group past its main one, in a form: a line under the main control says how
/// many they are ("3 more controls…") and opens them in place, above it; open, the same line folds
/// them again ("Fewer controls"). The group stays one control long until its details are wanted,
/// and they open where they belong, not in a section of their own.
///
/// Place it in a form's section, right after the group's main control; its content is rows of that
/// section. The caller keeps whether it is open, so it can be remembered.
public struct MoreControls<Content: View>: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.isEnabled) private var isEnabled
    @Binding private var isExpanded: Bool
    private let count: Int
    private let content: Content

    /// - Parameters:
    ///   - count: how many controls `content` holds, for the line that opens them.
    ///   - isExpanded: whether they are shown.
    public init(count: Int, isExpanded: Binding<Bool>, @ViewBuilder content: () -> Content) {
        self.count = count
        _isExpanded = isExpanded
        self.content = content()
    }

    public var body: some View {
        if isExpanded {
            content
        }
        Button {
            withAnimation(Motion.moving(Motion.quick, reduced: reduceMotion)) {
                isExpanded.toggle()
            }
        } label: {
            Text(title)
        }
        .buttonStyle(.borderless)
        .font(Typography.caption)
        // In the accent color, as a link: a gray line would read as a note. Dimmed with its form.
        .foregroundStyle(isEnabled ? AnyShapeStyle(.tint) : AnyShapeStyle(.tertiary))
        .help(isExpanded ? "Folds these controls away again" : "Shows the other controls of this group here")
    }

    private var title: LocalizedStringKey {
        if isExpanded {
            return "Fewer controls"
        }
        return count == 1 ? "1 more control…" : "\(count) more controls…"
    }
}

#Preview("More controls") {
    @Previewable @State var closed = false
    @Previewable @State var open = true
    @Previewable @State var one = false

    Form {
        Section {
            ParameterSlider("Grain", value: .constant(0.2), in: 0.05 ... 1, defaultValue: 0.2, isOn: .constant(true))
            MoreControls(count: 2, isExpanded: $closed) {
                ParameterSlider("Grain softness", value: .constant(0.65), in: 0 ... 3, defaultValue: 0.65)
                ParameterSlider("Grain layers", value: .constant(1), in: 1 ... 4, step: 1, defaultValue: 1)
            }
        }
        Section {
            ParameterSlider("Glare", value: .constant(3), in: 0 ... 20, defaultValue: 3, isOn: .constant(true))
            MoreControls(count: 2, isExpanded: $open) {
                ParameterSlider("Glare roughness", value: .constant(0.7), in: 0 ... 2, defaultValue: 0.7)
                ParameterSlider("Glare softness", value: .constant(0.5), in: 0 ... 5, defaultValue: 0.5)
            }
        }
        Section {
            Toggle("Lens correction", isOn: .constant(true))
            MoreControls(count: 1, isExpanded: $one) {
                ParameterSlider("Lens blur", value: .constant(0), in: 0 ... 100, step: 1)
            }
        }
    }
    .formStyle(.grouped)
    .frame(width: 320)
}

#Preview("More controls, disabled") {
    @Previewable @State var closed = false

    Form {
        Section {
            ParameterSlider("Glare", value: .constant(3), in: 0 ... 20, defaultValue: 3, isOn: .constant(false))
            MoreControls(count: 2, isExpanded: $closed) {
                ParameterSlider("Glare roughness", value: .constant(0.7), in: 0 ... 2, defaultValue: 0.7)
                ParameterSlider("Glare softness", value: .constant(0.5), in: 0 ... 5, defaultValue: 0.5)
            }
        }
    }
    .formStyle(.grouped)
    .disabled(true)
    .frame(width: 320)
}
