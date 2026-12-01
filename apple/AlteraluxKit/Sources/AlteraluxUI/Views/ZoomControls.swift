import DesignSystem
import SwiftUI

/// The zoom, at the trailing end of the bar under the photo (ADR 0030): fit and 100% in the
/// system's segmented control, a step out and a step in, and the scale between them. Where the
/// bar is narrow the steps are left out: the View menu, a mouse's wheel and a trackpad still zoom.
struct ZoomControls: View {
    @Environment(AppModel.self) private var model
    /// Whether the steps out and in are left out, for a narrow bar.
    var isCompact = false

    /// Room for "800%", so the controls do not move while the scale changes.
    private static let scaleWidth: CGFloat = 40

    var body: some View {
        HStack(spacing: Spacing.s) {
            Picker("Zoom", selection: preset) {
                Text("Fit").tag(ZoomPreset?.some(.fit))
                Text("100%").tag(ZoomPreset?.some(.actualSize))
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .fixedSize()
            if !isCompact {
                step(.zoomOut, title: "Zoom Out", systemImage: "minus")
            }
            Text(model.viewerZoom.scale, format: .percent.precision(.fractionLength(0)))
                .font(Typography.technical)
                .foregroundStyle(.secondary)
                .frame(width: Self.scaleWidth)
                .accessibilityLabel("Zoom")
            if !isCompact {
                step(.zoomIn, title: "Zoom In", systemImage: "plus")
            }
        }
        .fixedSize()
        .disabled(!model.canZoom)
    }

    private func step(_ command: ZoomCommand, title: LocalizedStringKey, systemImage: String) -> some View {
        Button {
            model.zoom(command)
        } label: {
            Label(title, systemImage: systemImage)
                .labelStyle(.iconOnly)
        }
        .buttonStyle(.borderless)
        .help(title)
    }

    /// Fit or 100% when the viewer shows one of them, nothing in between.
    private var preset: Binding<ZoomPreset?> {
        Binding(
            get: { model.zoomPreset },
            set: { preset in
                switch preset {
                case .fit: model.zoom(.fit)
                case .actualSize: model.zoom(.actualSize)
                case nil: break
                }
            },
        )
    }
}
