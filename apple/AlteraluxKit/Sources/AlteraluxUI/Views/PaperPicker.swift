import AlteraluxEngine
import DesignSystem
import SwiftUI

/// The list to choose the paper from, opened from the paper's button under the photo: "None",
/// which scans the film directly, then the papers grouped by kind, as the films' list shows the
/// films. A click chooses; the arrow keys move through the list, Return chooses the highlighted
/// row and Escape closes it.
struct PaperPicker: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    /// The room above the button the list opens from, up to the window's top edge, when known.
    let room: CGFloat?

    /// The row the arrow keys have reached: the list's selection.
    @State private var highlightedID: String?
    @FocusState private var isFocused: Bool

    /// The width of the list, in points.
    static let width: CGFloat = 300
    /// The height of a row, in points: the list is as tall as its rows.
    static let rowHeight: CGFloat = 28
    /// The height a kind's title adds, with the space above it, in points.
    static let titleHeight: CGFloat = 48
    /// The list's margins above and under its rows, in points.
    static let verticalMargins: CGFloat = 24
    /// The tag of "None" among the papers' identifiers.
    static let noneID = "alteralux.scan-film-directly"

    init(room: CGFloat? = nil) {
        self.room = room
    }

    /// As tall as its rows, or as the room above the button leaves, whichever is less.
    static func height(rows: Int, titles: Int, room: CGFloat?) -> CGFloat {
        let wanted = CGFloat(rows) * rowHeight + CGFloat(titles) * titleHeight + verticalMargins
        guard let room else { return wanted }
        return min(wanted, max(room - FilmPicker.roomReserve, rowHeight * 4))
    }

    private var chosenID: String {
        model.settings.scanFilm ? Self.noneID : model.settings.paperID
    }

    var body: some View {
        let groups = model.paperGroups
        List(selection: $highlightedID) {
            Section {
                MaterialRow(name: String(localized: "None: scan the film directly"), isChosen: chosenID == Self.noneID) {
                    choose(Self.noneID)
                } leading: {
                    EmptyView()
                }
                .tag(Self.noneID)
            }
            ForEach(groups) { group in
                Section {
                    ForEach(group.papers, id: \.id) { paper in
                        MaterialRow(name: paper.displayName, isChosen: chosenID == paper.id) {
                            choose(paper.id)
                        } leading: {
                            EmptyView()
                        }
                        .tag(paper.id)
                    }
                } header: {
                    title(of: group.kind)
                }
            }
        }
        // Thin scroll bars, as the photo's: wide ones would stay with a mouse.
        .thinScrollBars()
        .scrollContentBackground(.hidden)
        .focused($isFocused)
        .onKeyPress(.return) {
            guard let highlightedID else { return .ignored }
            choose(highlightedID)
            return .handled
        }
        .frame(
            width: Self.width,
            height: Self.height(rows: 1 + groups.map(\.papers.count).reduce(0, +), titles: groups.count, room: room),
        )
        .onAppear {
            highlightedID = chosenID
            isFocused = true
        }
    }

    private func choose(_ id: String) {
        if id == Self.noneID {
            model.scanFilmDirectly()
        } else {
            model.choosePaper(id)
        }
        dismiss()
    }

    private func title(of kind: PaperKind) -> Text {
        switch kind {
        case .color: Text("Color Papers")
        case .motionPicture: Text("Motion Picture Prints")
        case .blackAndWhite: Text("Black and White")
        }
    }
}
