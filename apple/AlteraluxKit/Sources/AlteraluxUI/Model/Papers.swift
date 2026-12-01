import AlteraluxEngine
import AlteraluxKit
import Foundation
import Observation

/// What a photo is printed on, as the paper's button under it shows: a paper, or none while the
/// film is scanned directly. The paper stays chosen while the film is scanned, for when it is
/// printed again.
struct PaperChoice: Equatable {
    var scansFilm: Bool
    var paperID: String

    init(scansFilm: Bool, paperID: String) {
        self.scansFilm = scansFilm
        self.paperID = paperID
    }

    init(of settings: DevelopSettings) {
        self.init(scansFilm: settings.scanFilm, paperID: settings.paperID)
    }
}

/// The lock beside the paper under the photo: closed, choosing another film keeps the paper
/// (see `AppModel.chooseFilm(_:)`). It belongs to the app, not to a photo, and is kept between
/// launches.
@MainActor
@Observable
final class PaperLock {
    /// Whether the paper stays when the film changes.
    var isClosed: Bool {
        didSet {
            preferences?.set(isClosed, forKey: Self.key)
            if !isClosed {
                held = [:]
            }
        }
    }

    /// For each photo, the paper wanted while the lock is closed, when the film chosen since
    /// cannot be printed on it: given back with the next film that can.
    @ObservationIgnored var held: [URL?: PaperChoice] = [:]

    @ObservationIgnored private let preferences: UserDefaults?
    static let key = "develop.keepsPaper"

    /// - Parameter preferences: where the lock is kept between launches; `nil` keeps it nowhere.
    init(preferences: UserDefaults?) {
        self.preferences = preferences
        isClosed = preferences?.bool(forKey: Self.key) ?? false
    }
}

/// The kinds the papers are grouped by in their list, in the list's order.
enum PaperKind: CaseIterable {
    /// The color papers of a still photographer's lab.
    case color
    /// The color print films of cinema.
    case motionPicture
    /// The black and white print stocks.
    case blackAndWhite

    /// Black and white comes first: Kodak's 2302 is a black and white cinema print film, and it
    /// is looked for among the black and white papers.
    init(of stock: StockInfo) {
        if stock.isBlackAndWhite {
            self = .blackAndWhite
        } else if stock.isMotionPicture {
            self = .motionPicture
        } else {
            self = .color
        }
    }
}

/// The papers of one kind, as their list shows them.
struct PaperGroup: Identifiable {
    let kind: PaperKind
    let papers: [StockInfo]

    var id: PaperKind {
        kind
    }
}
