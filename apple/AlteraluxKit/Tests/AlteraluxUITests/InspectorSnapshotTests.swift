import DesignSystem
import SwiftUI
import Testing

// Visual regression for the inspector's components (see ComponentSnapshotTests.swift).

private let components = "apple/DesignSystem/Sources/DesignSystem/Components"

extension WindowedTests {
    @MainActor
    struct InspectorSectionSnapshots {
        private let source = "\(components)/InspectorSection.swift"
        private let sizes = ["320x160"]

        private func section(_ title: LocalizedStringKey, isExpanded: Bool, summary: String) -> some View {
            Form {
                InspectorSection(title, isExpanded: .constant(isExpanded), summary: summary) {
                    Toggle("Automatic metering", isOn: .constant(true))
                }
            }
            .formStyle(.grouped)
        }

        @Test func expanded() {
            #expect(Snapshot.verify("InspectorSection", sizes: sizes, state: "expanded", source: source) {
                section("Camera", isExpanded: true, summary: "+0.3 · 35 mm")
            } == [])
        }

        @Test func collapsedShowsItsValues() {
            #expect(Snapshot.verify("InspectorSection", sizes: sizes, state: "collapsed", source: source) {
                section("Camera", isExpanded: false, summary: "+0.3 · 35 mm")
            } == [])
        }

        @Test func longText() {
            #expect(Snapshot.verify("InspectorSection", sizes: sizes, state: "long-text", source: source) {
                section("A section with a long title", isExpanded: false, summary: "a long summary of many values that cannot all fit")
            } == [])
        }

        /// Changed from its defaults: a dot after the title and, open, the Reset button.
        @Test func modified() {
            #expect(Snapshot.verify("InspectorSection", sizes: sizes, state: "modified", source: source) {
                Form {
                    InspectorSection(
                        "Shot", isExpanded: .constant(true), isModified: true, reset: {},
                        content: { Toggle("Automatic metering", isOn: .constant(false)) },
                    )
                }
                .formStyle(.grouped)
            } == [])
        }

        @Test func rightToLeft() {
            #expect(Snapshot.verify("InspectorSection", sizes: sizes, state: "collapsed", locale: "ar", source: source) {
                section("Camera", isExpanded: false, summary: "+0.3 · 35 mm")
            } == [])
        }
    }

    @MainActor
    struct InspectorSubheadingSnapshots {
        private let source = "\(components)/InspectorSubheading.swift"
        private let sizes = ["320x200"]

        @Test func withAndWithoutANote() {
            #expect(Snapshot.verify("InspectorSubheading", sizes: sizes, state: "note", source: source) {
                Form {
                    Section {
                        InspectorSubheading("Grain")
                        Toggle("Grain layers", isOn: .constant(true))
                        InspectorSubheading("Diffusion filter", note: "Off: switch the diffusion filter on to adjust it.")
                    }
                }
                .formStyle(.grouped)
            } == [])
        }

        /// The title with its mode's switch on the row: on with nothing under it, off with the
        /// control it governs, and with a line.
        @Test func withASwitch() {
            #expect(Snapshot.verify("InspectorSubheading", sizes: sizes, state: "switch", source: source) {
                Form {
                    Section {
                        InspectorSubheading(
                            "Exposure", isOn: .constant(true), switchTitle: "Auto", switchLabel: "Automatic exposure",
                        )
                        InspectorSubheading(
                            "White balance", isOn: .constant(false), switchTitle: "Auto",
                            switchLabel: "Automatic white balance", note: "The camera chose it itself.",
                        )
                        Toggle("A control it governs", isOn: .constant(true))
                    }
                }
                .formStyle(.grouped)
            } == [])
        }

        /// A small control of the group's own before the switch: the white balance's dropper,
        /// off and on.
        @Test func withAControlBeforeTheSwitch() {
            #expect(Snapshot.verify("InspectorSubheading", sizes: sizes, state: "accessory", source: source) {
                Form {
                    Section {
                        ForEach([false, true], id: \.self) { isPicking in
                            InspectorSubheading(
                                "White balance", isOn: .constant(!isPicking), switchTitle: "Auto",
                                switchLabel: "Automatic white balance",
                            ) {
                                Toggle("Pick a gray point", systemImage: "eyedropper", isOn: .constant(isPicking))
                                    .toggleStyle(.button)
                                    .labelStyle(.iconOnly)
                                    .buttonStyle(.borderless)
                            }
                        }
                    }
                }
                .formStyle(.grouped)
            } == [])
        }
    }

    /// The line under a group's main control that opens its other controls in place.
    @MainActor
    struct MoreControlsSnapshots {
        private let source = "\(components)/MoreControls.swift"

        private func group(count: Int, isExpanded: Bool) -> some View {
            Form {
                Section {
                    ParameterSlider("Glare", value: .constant(3), in: 0 ... 20, defaultValue: 3, isOn: .constant(true))
                    MoreControls(count: count, isExpanded: .constant(isExpanded)) {
                        ParameterSlider("Glare roughness", value: .constant(0.7), in: 0 ... 2, defaultValue: 0.7)
                        if count > 1 {
                            ParameterSlider("Glare softness", value: .constant(0.5), in: 0 ... 5, defaultValue: 0.5)
                        }
                    }
                }
            }
            .formStyle(.grouped)
        }

        @Test func closedSaysHowManyThereAre() {
            #expect(Snapshot.verify("MoreControls", sizes: ["320x160"], state: "closed", source: source) {
                group(count: 2, isExpanded: false)
            } == [])
        }

        @Test func oneMoreControl() {
            #expect(Snapshot.verify("MoreControls", sizes: ["320x160"], state: "one", source: source) {
                group(count: 1, isExpanded: false)
            } == [])
        }

        @Test func openShowsThemAboveTheLine() {
            #expect(Snapshot.verify("MoreControls", sizes: ["320x280"], state: "open", source: source) {
                group(count: 2, isExpanded: true)
            } == [])
        }

        @Test func disabled() {
            #expect(Snapshot.verify("MoreControls", sizes: ["320x160"], state: "disabled", source: source) {
                group(count: 2, isExpanded: false).disabled(true)
            } == [])
        }

        @Test func rightToLeft() {
            #expect(Snapshot.verify("MoreControls", sizes: ["320x160"], state: "closed", locale: "ar", source: source) {
                group(count: 2, isExpanded: false)
            } == [])
        }
    }
}
