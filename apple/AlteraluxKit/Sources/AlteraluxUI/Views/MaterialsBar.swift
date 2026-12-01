import DesignSystem
import SwiftUI

/// The bar under the photo on screen (ADR 0030): its film and its paper, each a button that opens
/// its list above it, inside the window, with the lock between them that keeps the paper when the
/// film changes; and the zoom at the trailing end. Where the bar is narrow the buttons' captions
/// go first, then the zoom's steps, then the names are shortened.
struct MaterialsBar: View {
    @Environment(AppModel.self) private var model
    @State private var showsFilms = false
    @State private var showsPapers = false
    /// The bar's width, and where each button is in it: the lists are kept inside it.
    @State private var width: CGFloat = 0
    @State private var filmFrame = CGRect.zero
    @State private var paperFrame = CGRect.zero
    /// The room above the bar, up to the window's top edge: the lists grow into it.
    @State private var room: CGFloat?

    /// The bar's coordinate space, where the buttons are measured.
    private nonisolated static let space = "materials"
    /// The least room between a list and the bar's ends, in points.
    static let edgeMargin = Spacing.s

    var body: some View {
        // The first of these that fits the bar's width is drawn.
        ViewThatFits(in: .horizontal) {
            row(showsCaptions: true, compactZoom: false)
            row(showsCaptions: false, compactZoom: false)
            row(showsCaptions: false, compactZoom: true)
        }
        .padding(.horizontal, Spacing.m)
        .padding(.vertical, Spacing.s)
        .frame(maxWidth: .infinity, alignment: .leading)
        .coordinateSpace(.named(Self.space))
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
        .onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).minY } action: { room = $0 }
        .background(.bar)
    }

    private func row(showsCaptions: Bool, compactZoom: Bool) -> some View {
        HStack(spacing: Spacing.s) {
            Group {
                filmButton(showsCaption: showsCaptions)
                lock
                paperButton(showsCaption: showsCaptions)
            }
            .disabled(model.films.isEmpty)
            Spacer(minLength: Spacing.m)
            ZoomControls(isCompact: compactZoom)
        }
    }

    private func filmButton(showsCaption: Bool) -> some View {
        Button {
            showsFilms = true
        } label: {
            MaterialLabel(caption: Text("Film"), name: model.selectedFilm?.displayName ?? "", showsCaption: showsCaption)
        }
        .help("Choose the film")
        .accessibilityLabel(Text("Film"))
        .accessibilityValue(Text(verbatim: model.selectedFilm?.displayName ?? ""))
        .onGeometryChange(for: CGRect.self) { $0.frame(in: .named(Self.space)) } action: { filmFrame = $0 }
        .popover(
            isPresented: $showsFilms,
            attachmentAnchor: .point(Self.anchor(for: filmFrame, listWidth: FilmPicker.size.width, in: width)),
            arrowEdge: .top,
        ) {
            FilmPicker(room: room)
        }
    }

    private var lock: some View {
        @Bindable var lock = model.paperLock
        return Toggle(isOn: $lock.isClosed) {
            Label("Keep the Paper", systemImage: lock.isClosed ? "lock.fill" : "lock.open")
        }
        .toggleStyle(.button)
        .labelStyle(.iconOnly)
        .help("Keep the paper when the film changes")
    }

    private func paperButton(showsCaption: Bool) -> some View {
        Button {
            showsPapers = true
        } label: {
            MaterialLabel(caption: Text("Paper"), name: paperName, showsCaption: showsCaption)
        }
        .help("Choose the paper, or none to scan the film directly")
        .accessibilityLabel(Text("Paper"))
        .accessibilityValue(Text(verbatim: paperName))
        .onGeometryChange(for: CGRect.self) { $0.frame(in: .named(Self.space)) } action: { paperFrame = $0 }
        .popover(
            isPresented: $showsPapers,
            attachmentAnchor: .point(Self.anchor(for: paperFrame, listWidth: PaperPicker.width, in: width)),
            arrowEdge: .top,
        ) {
            PaperPicker(room: room)
        }
    }

    /// The paper as its button names it: none while the film is scanned directly.
    private var paperName: String {
        model.settings.scanFilm ? String(localized: "None") : model.selectedPaper?.displayName ?? ""
    }

    /// Where on `button` a list `listWidth` wide points its arrow: the button's middle, moved
    /// along the button as far as the list, centered on its arrow, needs to stay inside the bar.
    static func anchor(for button: CGRect, listWidth: CGFloat, in barWidth: CGFloat) -> UnitPoint {
        guard button.width > 0, barWidth > 0 else { return .top }
        let lowest = listWidth / 2 + edgeMargin
        let highest = barWidth - listWidth / 2 - edgeMargin
        let middle = lowest <= highest ? min(max(button.midX, lowest), highest) : barWidth / 2
        let along = (middle - button.minX) / button.width
        return UnitPoint(x: min(max(along, 0), 1), y: 0)
    }
}

/// What a button of the bar shows: what it chooses, the name chosen, and the mark of a pop-up
/// choice. The name is shortened when the bar has no more room.
private struct MaterialLabel: View {
    let caption: Text
    let name: String
    let showsCaption: Bool

    var body: some View {
        HStack(spacing: Spacing.xs) {
            if showsCaption {
                caption
                    .foregroundStyle(.secondary)
            }
            Text(verbatim: name)
                .fontWeight(.semibold)
                .lineLimit(1)
            // The mark of a pop-up choice, as on the system's pop-up buttons.
            Image(systemName: "chevron.up.chevron.down")
                .imageScale(.small)
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
        }
    }
}
