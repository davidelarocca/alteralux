import AlteraluxEngine
import AlteraluxKit
import DesignSystem
import SwiftUI

/// The pages of the inspector (ADR 0027, ADR 0030): what a photographer sets on any photo, the lab
/// that develops it on film, and the recipes to give it. The pages of adjustments hold parts of
/// them, one section each, in the order of the analog process (ADR 0016).
enum InspectorPage: String, CaseIterable {
    /// The photo as the camera took it, set right before the film sees it.
    case basics
    /// The film, the print and the scan.
    case lab
    /// The recipes, as tiles of the photo developed with each.
    case recipes

    /// The parts of the adjustments the page shows, in their order.
    var parts: [DevelopPart] {
        switch self {
        case .basics: [.shot]
        case .lab: [.film, .print, .scan]
        case .recipes: []
        }
    }

    /// Whether the page shows adjustments, and not the recipes.
    var isAdjustments: Bool {
        self != .recipes
    }

    /// The page's name on the control that chooses it.
    var title: LocalizedStringKey {
        switch self {
        case .basics: "Basics"
        case .lab: "Lab"
        case .recipes: "Recipes"
        }
    }
}

/// What the inspector shows, and how the toolbar's buttons change it: the adjustments, on their
/// page last chosen, or the recipes. A button shows its page, or closes the inspector when its
/// page is already shown, as the inspectors' buttons of Keynote and Pages do.
struct InspectorChoice: Equatable {
    var isOpen: Bool
    var page: InspectorPage
    /// The page of adjustments last shown: the adjustments' button comes back to it.
    var adjustmentsPage: InspectorPage

    /// Whether the inspector shows adjustments: the adjustments' button is on.
    var showsAdjustments: Bool {
        isOpen && page.isAdjustments
    }

    /// Whether the inspector shows the recipes: the recipes' button is on.
    var showsRecipes: Bool {
        isOpen && page == .recipes
    }

    /// The adjustments' button: on shows the adjustments, off closes the inspector.
    mutating func showAdjustments(_ shown: Bool) {
        if shown, !page.isAdjustments {
            page = adjustmentsPage.isAdjustments ? adjustmentsPage : .basics
        }
        isOpen = shown
    }

    /// The recipes' button: on shows the recipes, off closes the inspector.
    mutating func showRecipes(_ shown: Bool) {
        if shown {
            page = .recipes
        }
        isOpen = shown
    }

    /// A page chosen in the inspector itself.
    mutating func choose(_ page: InspectorPage) {
        self.page = page
        if page.isAdjustments {
            adjustmentsPage = page
        }
    }
}

/// The adjustments, in a form of the system's controls, and the recipes, on three pages chosen at
/// the top (ADR 0027, ADR 0030): the basics (the shot: exposure, highlights and shadows, white
/// balance, lens), the lab (the film, the print and the scan) and the recipes. The film and the
/// paper are chosen under the photo. A collapsed section shows its values.
struct InspectorView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.locale) private var locale

    /// What the inspector shows: the page, which the toolbar's buttons change too.
    @Binding var choice: InspectorChoice
    @AppStorage("inspector.shot.isExpanded") private var showsShot = true
    @AppStorage("inspector.film.isExpanded") private var showsFilm = true
    @AppStorage("inspector.print.isExpanded") private var showsPrint = true
    @AppStorage("inspector.scan.isExpanded") private var showsScan = true

    var body: some View {
        VStack(spacing: 0) {
            // Above the page, so it stays in view while the page scrolls.
            Picker("Adjustments", selection: Binding(get: { choice.page }, set: { choice.choose($0) })) {
                ForEach(InspectorPage.allCases, id: \.self) { page in
                    Text(page.title).tag(page)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .fixedSize()
            .padding(.vertical, Spacing.s)
            .help("Basics: what any photo needs before the film. Lab: the film, the print and the scan. Recipes: looks saved to give to other photos.")
            if choice.page == .recipes {
                RecipesPage()
            } else {
                adjustments
            }
        }
    }

    /// The page of adjustments chosen, in a form.
    private var adjustments: some View {
        Form {
            ForEach(choice.page.parts, id: \.self) { part in
                section(part)
            }
            Section {
                Button("Reset Adjustments") { model.resetAdjustments() }
            }
        }
        .formStyle(.grouped)
        // Thin scroll bars, as the photo's: wide ones would stay with a mouse.
        .thinScrollBars()
        // The same margin on both sides, wide enough for the scroll bar when the system always
        // shows it: the controls keep clear of it and the form stays centered without it.
        .contentMargins(.horizontal, Spacing.s, for: .scrollContent)
        .disabled(model.films.isEmpty)
    }

    /// The values of the sections, for their titles while they are collapsed.
    private var summary: InspectorSummary {
        InspectorSummary(
            settings: model.settings, locale: locale, blackAndWhitePrint: model.selectedPaper?.isBlackAndWhite == true,
        )
    }

    /// The section of one part of the adjustments, with its closed groups of details under it.
    @ViewBuilder
    private func section(_ part: DevelopPart) -> some View {
        @Bindable var model = model
        switch part {
        case .shot:
            InspectorSection(
                "Shot", isExpanded: $showsShot, summary: summary.shot(whiteBalance: shownWhiteBalance),
                isModified: model.isModified(.shot), reset: model.resetter(.shot),
            ) {
                ExposureControls()
                SceneToneControls(tone: $model.settings.sceneTone)
                WhiteBalanceControls()
                LensControls(settings: $model.settings)
                RawDevelopmentGroup()
            }
        case .film:
            InspectorSection(
                "Film", isExpanded: $showsFilm, summary: summary.film(formatName: formatName),
                isModified: model.isModified(.film), reset: model.resetter(.film),
            ) {
                FilmControls(settings: $model.settings, developmentTimes: model.filmDevelopmentTimes)
            }
        case .print:
            InspectorSection(
                "Print", isExpanded: $showsPrint, summary: summary.print,
                isModified: model.isModified(.print), reset: model.resetter(.print),
            ) {
                PrintControls(
                    settings: $model.settings, scansFilm: scansFilm,
                    isBlackAndWhite: model.selectedPaper?.isBlackAndWhite == true,
                    developmentTimes: model.printDevelopmentTimes,
                )
            }
        case .scan:
            InspectorSection(
                "Scan", isExpanded: $showsScan, summary: summary.scan,
                isModified: model.isModified(.scan), reset: model.resetter(.scan),
            ) {
                ParameterSlider(
                    "Sharpening", value: $model.settings.sharpenAmount, in: 0 ... 2,
                    step: 0.05, defaultValue: 0.7,
                )
                .help("How much the scanner sharpens the edges; 0 leaves the scan as soft as the film made it.")
                GroupMore("scanner", count: ScannerDetails.count) {
                    ScannerDetails(settings: $model.settings)
                }
                InspectorSubheading("Color (advanced)", note: "Color science: the defaults are spektrafilm's own.")
                GroupMore("color", count: ColorDetails.count) {
                    ColorDetails(color: $model.settings.color)
                }
            }
        }
    }

    /// Whether the film is scanned directly: the same choice as "None" among the papers under the
    /// photo, made through the model so that the paper kept by the lock follows it.
    private var scansFilm: Binding<Bool> {
        Binding(
            get: { model.settings.scanFilm },
            set: { $0 ? model.scanFilmDirectly() : model.choosePaper(model.settings.paperID) },
        )
    }

    /// The white balance the shot section's summary shows: `nil` when it cannot be chosen.
    private var shownWhiteBalance: InspectorSummary.ShownWhiteBalance? {
        guard model.canAdjustWhiteBalance else { return nil }
        return .init(
            value: WhiteBalance(temperature: model.temperature, tint: model.tint),
            isAutomatic: model.isWhiteBalanceAutomatic,
        )
    }

    /// The film format in the reader's language, for the summary of the film section.
    private var formatName: String {
        guard let format = FilmFormat(rawValue: model.settings.filmFormatMM) else { return "" }
        return String(localized: format.title)
    }
}

/// The film: its frame, its development and its grain. Its halation is with the lens, in the shot
/// (ADR 0018).
private struct FilmControls: View {
    @Binding var settings: DevelopSettings
    /// The times the film was measured at, when it can be developed for longer or shorter.
    let developmentTimes: [Double]

    var body: some View {
        WindowPopUp(
            "Film format", selection: $settings.filmFormatMM,
            options: FilmFormat.allCases.map { WindowPopUpOption($0.rawValue, title: String(localized: $0.title)) },
        )
        .help("Smaller formats show more grain and wider halos.")
        if !developmentTimes.isEmpty {
            DevelopmentTimePicker("Development", time: $settings.filmDevelopmentTime, times: developmentTimes)
                .help("Developed longer, the film gains contrast; shorter, it loses it.")
        }
        // Each effect of the film: its main control with its switch, the rest past it (ADR 0029).
        ParameterSlider(
            "Grain", value: $settings.grainParticleArea, in: 0.05 ... 1,
            defaultValue: 0.2, isOn: $settings.grainEnabled, unit: "µm²",
        )
        .help("The size of the film's silver grains: larger is coarser and more visible.")
        GroupMore("grain", count: GrainDetails.count) {
            GrainDetails(settings: $settings)
        }
        ParameterSlider(
            "Color separation", value: $settings.couplersAmount, in: 0 ... 2,
            defaultValue: 1, isOn: $settings.couplersEnabled,
        )
        .help("How much the film's layers hold each other back as they develop (DIR couplers): purer colors and crisper edges.")
        GroupMore("separation", count: SeparationDetails.count) {
            SeparationDetails(settings: $settings)
        }
    }
}

/// The print: whether there is one and whether the lab compensates the exposure, and how it is
/// exposed and filtered under the enlarger: what spektrafilm's own interface has in view. Its
/// paper is chosen under the photo.
private struct PrintControls: View {
    @Binding var settings: DevelopSettings
    /// Whether the film is scanned directly, without a print.
    @Binding var scansFilm: Bool
    /// A black and white paper has no color to filter.
    let isBlackAndWhite: Bool
    /// The times the paper was measured at, when it can be developed for longer or shorter.
    let developmentTimes: [Double]

    var body: some View {
        Toggle("Scan the film directly", isOn: $scansFilm)
            .help("Skip the print. The usual choice for slide film.")
        if !scansFilm {
            Toggle("The lab compensates the exposure", isOn: $settings.printCompensatesExposure)
                .help("Prints to a normal density, as a lab would: the shot's exposure then changes the negative, not the brightness.")
            ParameterSlider(
                "Print exposure", value: stops($settings.printExposure), in: -2.3 ... 1.5,
                step: 0.1, fractionDigits: 1, showsSign: true, unit: "stop", ends: SliderEnds("Lighter", "Darker"),
            )
            .help("How long the paper is exposed under the enlarger: more light makes a darker print.")
            if !isBlackAndWhite {
                ParameterSlider(
                    "Yellow filter", value: $settings.yellowFilterShift, in: -50 ... 50,
                    step: 1, fractionDigits: 0, showsSign: true, ends: SliderEnds("Yellower", "Bluer"),
                )
                .help("The enlarger's yellow filter: more filter makes the print bluer, less makes it yellower.")
                ParameterSlider(
                    "Magenta filter", value: $settings.magentaFilterShift, in: -50 ... 50,
                    step: 1, fractionDigits: 0, showsSign: true, ends: SliderEnds("More magenta", "Greener"),
                )
                .help("The enlarger's magenta filter: more filter makes the print greener, less makes it more magenta.")
            }
            if !developmentTimes.isEmpty {
                DevelopmentTimePicker("Paper development", time: $settings.printDevelopmentTime, times: developmentTimes)
                    .help("Developed longer, the paper gains contrast; shorter, it loses it.")
            }
            // Each effect of the print: its main control, with its switch where it has one, the
            // rest past it (ADR 0029).
            ParameterSlider(
                "Pre-flash", value: percent($settings.preflashExposure), in: 0 ... 50,
                step: 0.5, fractionDigits: 1, unit: "%",
            )
            .help("A faint even exposure of the paper before the print: it softens the highlights and greys the whites. A few percent is a lot.")
            GroupMore("preflash", count: PreflashDetails.count) {
                PreflashDetails(settings: $settings)
            }
            ParameterSlider(
                "Glare", value: percent($settings.printGlare.percent), in: 0 ... 20, step: 0.5,
                defaultValue: 3, fractionDigits: 1, isOn: $settings.printGlare.enabled, unit: "%",
            )
            .help("Stray light in the enlarger and on the paper, which veils the shadows.")
            GroupMore("glare", count: GlareDetails.count) {
                GlareDetails(glare: $settings.printGlare)
            }
            ParameterSlider(
                "Paper contrast", value: $settings.printCurves.gamma, in: 0.5 ... 2,
                defaultValue: 1, isOn: $settings.printCurves.enabled, unit: "×",
            )
            .help("The paper's contrast, as a harder or softer grade would give. Its switch rebuilds the paper's curves from its model so they can be changed.")
            GroupMore("curves", count: PrintCurvesDetails.count) {
                PrintCurvesDetails(curves: $settings.printCurves)
            }
        }
    }
}

/// A multiplier of exposure as stops: 2 is +1, 0.5 is -1.
private func stops(_ multiplier: Binding<Double>) -> Binding<Double> {
    Binding(
        get: { log2(max(multiplier.wrappedValue, 0.01)) },
        set: { multiplier.wrappedValue = pow(2, $0) },
    )
}

/// The time a black and white material is developed for, among those it was measured at. With
/// none chosen the engine takes the middle one, which the picker shows.
private struct DevelopmentTimePicker: View {
    private let title: LocalizedStringKey
    @Binding private var time: Double?
    private let times: [Double]

    init(_ title: LocalizedStringKey, time: Binding<Double?>, times: [Double]) {
        self.title = title
        _time = time
        self.times = times
    }

    var body: some View {
        WindowPopUp(
            title, selection: Binding(get: { time ?? times[(times.count - 1) / 2] }, set: { time = $0 }),
            options: times.map { minutes in
                WindowPopUpOption(
                    minutes,
                    title: Measurement(value: minutes, unit: UnitDuration.minutes).formatted(.measurement(width: .abbreviated)),
                )
            },
        )
    }
}
