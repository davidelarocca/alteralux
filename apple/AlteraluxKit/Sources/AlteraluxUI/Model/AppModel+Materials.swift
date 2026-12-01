import AlteraluxEngine
import AlteraluxKit
import Foundation

// The film and the paper of the selected photo: what they are, choosing them, and what follows
// from the choice.

extension AppModel {
    /// The selected film as the list shows it, with its kind and its speed.
    var selectedFilmEntry: FilmEntry? {
        filmCatalogue.entry(id: settings.filmID)
    }

    var selectedFilm: StockInfo? {
        films.first { $0.id == settings.filmID }
    }

    var selectedPaper: StockInfo? {
        papers.first { $0.id == settings.paperID }
    }

    /// "Portra 400 → Portra Endura", shown under the window title.
    var materialsSummary: String {
        hasPhoto ? materials(of: settings) : ""
    }

    /// The film and the paper of `settings` as the user reads them: "Portra 400 → Portra Endura",
    /// or the film alone when it is scanned directly.
    func materials(of settings: DevelopSettings) -> String {
        guard let film = films.first(where: { $0.id == settings.filmID }) else { return "" }
        guard !settings.scanFilm, let paper = papers.first(where: { $0.id == settings.paperID }) else {
            return film.displayName
        }
        return "\(film.displayName) → \(paper.displayName)"
    }

    /// Chooses a film and applies what follows from it. While the paper can change, slides are
    /// scanned directly, negatives are printed on the paper their profile recommends, and black
    /// and white negatives on a black and white print stock. While the paper is kept (the lock
    /// beside it), it stays, unless the film cannot be printed on it: a slide is still scanned
    /// and a black and white negative still takes a black and white paper, and the paper kept
    /// comes back with the next film that can be printed on it.
    func chooseFilm(_ id: String) {
        let before = PaperChoice(of: settings)
        settings.filmID = id
        // A time chosen for another film may not be one this film was measured at.
        settings.filmDevelopmentTime = nil
        guard let film = selectedFilm else { return }
        let photo = selection?.url
        if paperLock.isClosed {
            let wanted = paperLock.held[photo] ?? before
            let given = paper(for: film, wanting: wanted)
            paperLock.held[photo] = given == wanted ? nil : wanted
            give(given)
            return
        }
        paperLock.held[photo] = nil
        settings.printDevelopmentTime = nil
        settings.scanFilm = film.isPositive
        if let target = film.targetPrint, papers.contains(where: { $0.id == target }) {
            settings.paperID = target
            return
        }
        // The black and white profiles recommend no paper, and on a color paper they print
        // orange: a neutral gray comes out as a strong orange. Pair them with a black and white
        // print stock.
        let blackAndWhitePaper = papers.first(where: \.isBlackAndWhite)
        if film.isBlackAndWhite, selectedPaper?.isBlackAndWhite != true, let blackAndWhitePaper {
            settings.paperID = blackAndWhitePaper.id
        }
    }

    /// What `film` is printed on while the paper is kept and `wanted` is the paper: that paper,
    /// unless the film cannot be printed on it (see `chooseFilm(_:)`).
    private func paper(for film: StockInfo, wanting wanted: PaperChoice) -> PaperChoice {
        var given = wanted
        // On a color paper a black and white negative prints orange (see above).
        let printsOrange = film.isBlackAndWhite && !wanted.scansFilm
            && papers.first(where: { $0.id == wanted.paperID })?.isBlackAndWhite != true
        if film.isPositive {
            // A slide is the picture itself: it is scanned.
            given.scansFilm = true
        } else if printsOrange, let blackAndWhitePaper = papers.first(where: \.isBlackAndWhite) {
            given.paperID = blackAndWhitePaper.id
        }
        return given
    }

    /// Chooses the paper the film is printed on, by hand: the film is printed, not scanned
    /// directly, and the paper starts from its own middle development time. While the paper is
    /// kept, it is the paper kept from now on.
    func choosePaper(_ id: String) {
        paperLock.held[selection?.url] = nil
        give(PaperChoice(scansFilm: false, paperID: id))
    }

    /// Scans the film directly, without a print: "None" in the list of the papers. The paper
    /// stays chosen for when the film is printed again.
    func scanFilmDirectly() {
        paperLock.held[selection?.url] = nil
        give(PaperChoice(scansFilm: true, paperID: settings.paperID))
    }

    /// Prints the photo on `choice`; another paper starts from its own middle development time.
    private func give(_ choice: PaperChoice) {
        guard choice != PaperChoice(of: settings) else { return }
        if choice.paperID != settings.paperID {
            settings.printDevelopmentTime = nil
        }
        settings.paperID = choice.paperID
        settings.scanFilm = choice.scansFilm
    }

    /// The papers as their list shows them: by kind, each kind's papers by name.
    var paperGroups: [PaperGroup] {
        PaperKind.allCases.compactMap { kind in
            let members = papers
                .filter { PaperKind(of: $0) == kind }
                .sorted { $0.displayName.localizedStandardCompare($1.displayName) == .orderedAscending }
            return members.isEmpty ? nil : PaperGroup(kind: kind, papers: members)
        }
    }

    /// The development times the selected film was measured at, when it is more than one.
    var filmDevelopmentTimes: [Double] {
        let times = selectedFilm?.developmentTimesMin ?? []
        return times.count > 1 ? times : []
    }

    /// The development times the selected paper was measured at, when it is more than one.
    var printDevelopmentTimes: [Double] {
        let times = selectedPaper?.developmentTimesMin ?? []
        return times.count > 1 ? times : []
    }

    /// Restores the default adjustments, keeping the chosen film and paper.
    func resetAdjustments() {
        var fresh = DevelopSettings()
        fresh.filmID = settings.filmID
        fresh.paperID = settings.paperID
        fresh.scanFilm = settings.scanFilm
        settings = fresh
    }

    /// The name proposed for an exported file: the photo's name, the film as the user reads it,
    /// and the format's extension ("IMG_0042 Kodak Portra 400.jpg").
    nonisolated static func exportFileName(
        source: URL, film: String, format: ExportOptions.Format,
    ) -> String {
        "\(exportName(source: source, film: film)).\(format.fileExtension)"
    }

    /// The name of an exported file without its extension: the photo's name and the film, or
    /// what a recipe's `files` name them.
    ///
    /// - Parameter namesKind: put the kind of the original after its name ("IMG_0042 CR3 Kodak
    ///   Portra 400"): for a photo with a twin of another kind beside it, as a camera that
    ///   saves RAW and JPEG leaves, whose exports would otherwise take the same name.
    nonisolated static func exportName(source: URL, film: String, namesKind: Bool = false, files: RecipeFiles? = nil) -> String {
        var baseName = source.deletingPathExtension().lastPathComponent
        if namesKind, !source.pathExtension.isEmpty {
            baseName += " \(source.pathExtension.uppercased())"
        }
        // A film's name must not read as a path in the save panel.
        let filmName = film.replacing("/", with: "-").replacing(":", with: "-")
        return files?.fileName(photoName: baseName, film: filmName) ?? "\(baseName) \(filmName)"
    }
}
