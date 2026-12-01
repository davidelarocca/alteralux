import AlteraluxKit
import DesignSystem
import SwiftUI

// The controls of spektrafilm beyond the ones in view, each group's past its main control (ADR
// 0029): they open in place under it, behind "N more controls…", as Negs has them. Every slider
// starts from, and goes back to, the engine's default.

/// The other controls of a group, past its main one, opened in place (`MoreControls`); open or
/// folded as the user left it.
struct GroupMore<Content: View>: View {
    @AppStorage private var isExpanded: Bool
    private let count: Int
    private let content: Content

    /// - Parameters:
    ///   - key: the group, for whether it is open to be kept apart.
    ///   - count: how many controls `content` holds.
    init(_ key: String, count: Int, @ViewBuilder content: () -> Content) {
        _isExpanded = AppStorage(wrappedValue: false, "inspector.more.\(key)")
        self.count = count
        self.content = content()
    }

    var body: some View {
        MoreControls(count: count, isExpanded: $isExpanded) {
            content
        }
    }
}

/// A slider for a whole number, such as a count of layers or bounces.
private func whole(_ value: Binding<Int>) -> Binding<Double> {
    Binding(get: { Double(value.wrappedValue) }, set: { value.wrappedValue = Int($0.rounded()) })
}

/// What Apple's RAW decoder offers for the photo's camera, under a title of its own at the end of
/// the shot: highlight recovery and noise reduction in view, the color noise and the moiré past them.
struct RawDevelopmentGroup: View {
    @Environment(AppModel.self) private var model

    /// Whether the decoder offers any of its controls for the photo's camera.
    private static func offersAnything(_ defaults: RawDecodingDefaults) -> Bool {
        RawDevelopmentControls.offersMainControls(defaults) || RawDevelopmentControls.offersMoreControls(defaults)
    }

    var body: some View {
        @Bindable var model = model
        if let defaults = model.rawDefaults, Self.offersAnything(defaults) {
            InspectorSubheading("RAW development")
            RawDevelopmentControls()
            let more = [defaults.colorNoiseReduction, defaults.moireReduction].compactMap(\.self).count
            if more > 0 {
                GroupMore("raw", count: more) {
                    if let color = defaults.colorNoiseReduction {
                        ParameterSlider(
                            "Color noise", value: percent($model.colorNoiseReduction), in: 0 ... 100,
                            step: 1, defaultValue: color * 100, fractionDigits: 0, unit: "%",
                        )
                        .help("Takes away the colored speckles of the sensor's noise.")
                    }
                    if let moire = defaults.moireReduction {
                        ParameterSlider(
                            "Moiré reduction", value: percent($model.moireReduction), in: 0 ... 100,
                            step: 1, defaultValue: moire * 100, fractionDigits: 0, unit: "%",
                        )
                        .help("Takes away the colored ripples that fine patterns make on the sensor.")
                    }
                }
            }
        }
    }
}

/// The diffusion filter past its strength and kind: the parts of its glow.
struct DiffusionDetails: View {
    static let count = 8
    @Binding var filter: DiffusionFilterSettings

    var body: some View {
        let off: LocalizedStringKey = "Off: switch the diffusion filter on to shape it."
        Group {
            ParameterSlider("Filter scale", value: $filter.spatialScale, in: 0.1 ... 3, defaultValue: 1, unit: "×")
                .help("How far the whole glow reaches, as the filter would on a larger or smaller frame.")
            ParameterSlider("Glow", value: $filter.haloIntensity, in: 0 ... 2, defaultValue: 1)
                .help("The soft halo around the lights.")
            ParameterSlider("Glow size", value: $filter.haloSize, in: 0.1 ... 3, defaultValue: 1, unit: "×")
                .help("How wide the halo spreads.")
            ParameterSlider(
                "Glow warmth", value: $filter.haloWarmth, in: -1.5 ... 1.5, showsSign: true,
                ends: SliderEnds("Cooler", "Warmer"),
            )
            .help("The color of the halo, from cool to warm.")
            ParameterSlider("Core", value: $filter.coreIntensity, in: 0 ... 2, defaultValue: 1)
                .help("The bright glow right around each light.")
            ParameterSlider("Core size", value: $filter.coreSize, in: 0.1 ... 3, defaultValue: 1, unit: "×")
                .help("How wide that bright glow is.")
            ParameterSlider("Bloom", value: $filter.bloomIntensity, in: 0 ... 2, defaultValue: 1)
                .help("The faint veil the filter lays over the whole picture, which lifts the shadows.")
            ParameterSlider("Bloom size", value: $filter.bloomSize, in: 0.1 ... 3, defaultValue: 1, unit: "×")
                .help("How far that veil spreads.")
        }
        .governed(!filter.enabled, reason: off)
    }
}

/// The grain past its size: how soft it is and in how many layers it forms.
struct GrainDetails: View {
    static let count = 2
    @Binding var settings: DevelopSettings

    var body: some View {
        Group {
            ParameterSlider("Grain softness", value: $settings.grainDetail.blur, in: 0 ... 3, defaultValue: 0.65, unit: "px")
                .help("Softens the grain: 0 is crisp, higher is smoother.")
            ParameterSlider(
                "Grain layers", value: whole($settings.grainDetail.subLayers), in: 1 ... 4,
                step: 1, defaultValue: 1, fractionDigits: 0,
            )
            .help("In how many layers the grain forms: more layers make it finer and less regular.")
        }
        .governed(!settings.grainEnabled, reason: "Off: switch Grain on to shape it.")
    }
}

/// The color separation past its amount: how far each layer holds back its neighbors.
struct SeparationDetails: View {
    static let count = 3
    @Binding var settings: DevelopSettings

    var body: some View {
        Group {
            ParameterSlider(
                "Reach", value: $settings.couplersDetail.diffusionSize, in: 0 ... 100,
                step: 1, defaultValue: 20, fractionDigits: 0, unit: "µm",
            )
            .help("How far each layer holds back its neighbors: wider gives softer, larger halos of color at the edges.")
            ParameterSlider(
                "Long reach", value: $settings.couplersDetail.diffusionTail, in: 0 ... 400,
                step: 5, defaultValue: 200, fractionDigits: 0, unit: "µm",
            )
            .help("The faint, far part of that reach.")
            ParameterSlider("Weight of the long reach", value: $settings.couplersDetail.tailWeight, in: 0 ... 1, defaultValue: 0.06)
                .help("How much the far part counts against the near one.")
        }
        .governed(!settings.couplersEnabled, reason: "Off: switch Color separation on to shape it.")
    }
}

/// The halation past its amount: its size, the scatter it carries, and its reflections.
struct HalationDetails: View {
    static let count = 6
    @Binding var settings: DevelopSettings

    var body: some View {
        // The engine applies the scatter inside the halation: one switch turns both off.
        let off: LocalizedStringKey = "Off with Halation: the film spreads light in one go, so the scatter stops too."
        Group {
            ParameterSlider(
                "Halation size", value: $settings.halationDetail.halationScale, in: 0.1 ... 5, defaultValue: 1, unit: "×",
            )
            .help("How wide the red glow spreads around the lights.")
            ParameterSlider("Scatter", value: $settings.scatterAmount, in: 0 ... 3, defaultValue: 1)
                .help("Light spreading inside the emulsion, which softens fine detail.")
            ParameterSlider("Scatter size", value: $settings.halationDetail.scatterScale, in: 0.1 ... 5, defaultValue: 1, unit: "×")
                .help("How far that light spreads.")
            ParameterSlider(
                "Reflections off the film base", value: whole($settings.halationDetail.bounces), in: 1 ... 5,
                step: 1, defaultValue: 3, fractionDigits: 0,
            )
            .help("How many times light bounces off the back of the film: more reflections, wider halos.")
            ParameterSlider(
                "Fading of each reflection", value: $settings.halationDetail.bounceDecay, in: 0 ... 1, defaultValue: 0.5,
            )
            .help("How much light each reflection loses: higher fades the outer halos faster.")
            Toggle("Take the halo's light from the highlights", isOn: $settings.halationDetail.renormalize)
                .help("The light the halo spreads is taken from the light that made it, so the highlights do not grow brighter.")
        }
        .governed(!settings.halationEnabled, reason: off)
    }
}

/// The pre-flash past its amount: its own filters.
struct PreflashDetails: View {
    static let count = 2
    @Binding var settings: DevelopSettings

    var body: some View {
        Group {
            ParameterSlider(
                "Pre-flash yellow filter", value: $settings.preflashYellowShift, in: -50 ... 50,
                step: 1, fractionDigits: 0, showsSign: true, ends: SliderEnds("Yellower", "Bluer"),
            )
            .help("The yellow filter of the pre-flash alone: it colors the greyed whites.")
            ParameterSlider(
                "Pre-flash magenta filter", value: $settings.preflashMagentaShift, in: -50 ... 50,
                step: 1, fractionDigits: 0, showsSign: true, ends: SliderEnds("More magenta", "Greener"),
            )
            .help("The magenta filter of the pre-flash alone.")
        }
        .governed(settings.preflashExposure == 0, reason: "Off: raise Pre-flash to color it.")
    }
}

/// The glare past its amount: how uneven and how soft it falls.
struct GlareDetails: View {
    static let count = 2
    @Binding var glare: GlareSettings

    var body: some View {
        Group {
            ParameterSlider("Glare roughness", value: $glare.roughness, in: 0 ... 2, defaultValue: 0.7)
                .help("How unevenly the stray light falls: higher is blotchier.")
            ParameterSlider("Glare softness", value: $glare.blur, in: 0 ... 5, defaultValue: 0.5, unit: "px")
                .help("How soft the stray light's edges are.")
        }
        .governed(!glare.enabled, reason: "Off: switch Glare on to shape it.")
    }
}

/// The paper's curves past its contrast: each layer's, each color's, and a tired developer.
struct PrintCurvesDetails: View {
    static let count = 6
    @Binding var curves: PrintCurvesSettings

    var body: some View {
        Group {
            ParameterSlider("Contrast of the fast layer", value: $curves.gammaFast, in: 0.5 ... 2, defaultValue: 1, unit: "×")
                .help("The contrast of the paper's fast emulsion, which sets the lighter tones.")
            ParameterSlider("Contrast of the slow layer", value: $curves.gammaSlow, in: 0.5 ... 2, defaultValue: 1, unit: "×")
                .help("The contrast of the paper's slow emulsion, which sets the deeper tones.")
            ParameterSlider("Red contrast", value: $curves.gammaRed, in: 0.5 ... 2, defaultValue: 1, unit: "×")
                .help("The contrast of the paper's red-sensitive layer alone: it shifts colors between light and dark tones.")
            ParameterSlider("Green contrast", value: $curves.gammaGreen, in: 0.5 ... 2, defaultValue: 1, unit: "×")
                .help("The contrast of the green-sensitive layer alone.")
            ParameterSlider("Blue contrast", value: $curves.gammaBlue, in: 0.5 ... 2, defaultValue: 1, unit: "×")
                .help("The contrast of the blue-sensitive layer alone.")
            ParameterSlider(
                "Exhausted developer", value: percent($curves.developerExhaustion), in: 0 ... 100,
                step: 1, fractionDigits: 0, unit: "%",
            )
            .help("A tired developer: it flattens the deepest blacks of the print.")
        }
        .governed(!curves.enabled, reason: "Off: switch Paper contrast on to rebuild the paper's curves.")
    }
}

/// The scanner past its sharpening: the sharpening's radius, its blur, its white and black points.
struct ScannerDetails: View {
    static let count = 4
    @Binding var settings: DevelopSettings

    var body: some View {
        ParameterSlider("Sharpening radius", value: $settings.sharpenRadius, in: 0 ... 3, defaultValue: 0.7, unit: "px")
            .help("How wide the edges the sharpening finds: small for fine detail, larger for outlines.")
        ParameterSlider("Scanner blur", value: $settings.scanner.lensBlur, in: 0 ... 5, unit: "px")
            .help("Softens the scan, as a scanner's own lens would. 0 is sharp.")
        // Each point has its switch on its own slider, as the grain and the halation have.
        ParameterSlider(
            "White point", value: percent($settings.scanner.whiteLevel), in: 50 ... 100,
            step: 0.5, defaultValue: 98, fractionDigits: 1, isOn: $settings.scanner.correctsWhite, unit: "%",
        )
        .help("Makes the brightest tones of the scan pure white, from this level up: lower brightens the scan.")
        ParameterSlider(
            "Black point", value: percent($settings.scanner.blackLevel), in: 0 ... 50,
            step: 0.5, defaultValue: 1, fractionDigits: 1, isOn: $settings.scanner.correctsBlack, unit: "%",
        )
        .help("Makes the deepest tones of the scan pure black, from this level down: higher deepens the shadows.")
    }
}

/// How colors enter the film and leave the scan: spektrafilm's color science, for the few who
/// change it.
struct ColorDetails: View {
    static let count = 4
    @Binding var color: ColorSettings

    var body: some View {
        WindowPopUp(
            "Colors outside the screen", selection: $color.outputGamut,
            options: OutputGamutCompression.allCases.map { WindowPopUpOption($0, title: $0.title) },
        )
        .help("How colors the screen cannot show are brought inside it (gamut compression).")
        WindowPopUp(
            "Colors outside the film", selection: $color.inputGamut,
            options: InputGamutCompression.allCases.map { WindowPopUpOption($0, title: String(localized: $0.title)) },
        )
        .help("How colors of the photo the film could not see are brought inside what it can (input gamut compression).")
        Toggle("Modern color adaptation (CAT16)", isOn: $color.cat16)
            .help("Adapts the photo's colors to the film's light with CAT16 rather than the older CAT02: better blues and violets.")
        WindowPopUp(
            "From colors to light", selection: $color.upsampling,
            options: SpectralUpsampling.allCases.map { WindowPopUpOption($0, title: String(localized: $0.title)) },
        )
        .help("How the photo's colors become the spectrum of light that reaches the film's layers (spectral upsampling).")
    }
}

// MARK: - Titles

extension MeteringMethod {
    var title: LocalizedStringResource {
        switch self {
        case .average: "Average"
        case .median: "Median"
        case .centerWeighted: "Center-weighted"
        case .partial: "Partial"
        case .matrix: "Matrix"
        case .multiZone: "Multi-zone"
        case .highlightWeighted: "Highlight-weighted"
        }
    }
}

extension DiffusionFamily {
    /// The filters' own names.
    var title: String {
        switch self {
        case .blackProMist: "Black Pro-Mist"
        case .glimmerglass: "Glimmerglass"
        case .proMist: "Pro-Mist"
        case .cinebloom: "CineBloom"
        }
    }
}

extension OutputGamutCompression {
    /// What each does, then its technical name.
    var title: String {
        switch self {
        case .off: String(localized: "Clipped (off)")
        case .oklch: String(localized: "Gentle (OKLCh)")
        case .oklrab: String(localized: "Gentle, keeping lightness (OKLrab)")
        case .cam16ucs: String(localized: "Perceptual, spektrafilm's (CAM16-UCS)")
        case .acesRGC: String(localized: "Cinema (ACES RGC)")
        }
    }
}

extension InputGamutCompression {
    var title: LocalizedStringResource {
        switch self {
        case .off: "Left as they are (off)"
        case .towardLocus: "Brought toward real colors (xy)"
        }
    }
}

extension SpectralUpsampling {
    /// What each does, then its technical name.
    var title: LocalizedStringResource {
        switch self {
        case .hanatos2025: "Spectral, spektrafilm's (Hanatos 2025)"
        case .arctic2026Alpha: "Memory colors, experimental (Arctic 2026)"
        case .mallett2019: "Fast (Mallett 2019)"
        }
    }
}
