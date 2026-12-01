import AlteraluxKit
import CoreGraphics
import Foundation
import ImageIO
import Testing
import UniformTypeIdentifiers
@testable import AlteraluxUI

/// The paper the app pairs with a film when the user chooses the film.
@MainActor
struct MaterialsTests {
    private func startedModel() async -> AppModel {
        let model = AppModel(dataDirectory: WindowedTests.engineData)
        await model.start()
        return model
    }

    @Test func aBlackAndWhiteNegativeGetsABlackAndWhitePaper() async throws {
        let model = await startedModel()
        let film = try #require(model.films.first { $0.isBlackAndWhite && !$0.isPositive })

        model.chooseFilm(film.id)

        #expect(!model.settings.scanFilm)
        #expect(model.selectedPaper?.isBlackAndWhite == true)
    }

    @Test func aColorFilmChosenAfterwardsGoesBackToItsPaper() async throws {
        let model = await startedModel()
        let blackAndWhite = try #require(model.films.first { $0.isBlackAndWhite && !$0.isPositive })
        let color = try #require(model.films.first { $0.id == "kodak_portra_400" })

        model.chooseFilm(blackAndWhite.id)
        model.chooseFilm(color.id)

        #expect(model.settings.paperID == color.targetPrint)
        #expect(model.selectedPaper?.isBlackAndWhite == false)
    }

    /// A black and white film or paper measured at several development times offers them; a
    /// time chosen goes back to the middle one when the material changes, and a color film
    /// offers none.
    @Test func developmentTimesAreOfferedForTheMaterialsMeasuredAtSeveral() async throws {
        let model = await startedModel()
        let film = try #require(model.films.first { $0.isBlackAndWhite && !$0.isPositive && $0.developmentTimesMin.count > 1 })
        model.chooseFilm(film.id)
        #expect(model.filmDevelopmentTimes == film.developmentTimesMin)

        model.settings.filmDevelopmentTime = film.developmentTimesMin.last
        model.settings.printDevelopmentTime = model.printDevelopmentTimes.last
        if let otherPaper = model.papers.first(where: { $0.isBlackAndWhite && $0.id != model.settings.paperID }) {
            model.choosePaper(otherPaper.id)
            #expect(model.settings.printDevelopmentTime == nil)
            #expect(model.settings.filmDevelopmentTime == film.developmentTimesMin.last)
        }
        model.chooseFilm("kodak_portra_400")
        #expect(model.settings.filmDevelopmentTime == nil && model.filmDevelopmentTimes.isEmpty)
    }

    // MARK: - The paper kept (the lock under the photo)

    /// Two color papers neither film recommends, and a film that recommends another one.
    private func keptPaperSetting(_ model: AppModel) throws -> (kept: String, other: String) {
        let kept = try #require(model.papers.first { $0.id == "fujifilm_crystal_archive_typeii" })
        let other = try #require(model.papers.first { $0.id == "kodak_supra_endura" })
        return (kept.id, other.id)
    }

    @Test func withThePaperKeptAnotherFilmKeepsIt() async throws {
        let model = await startedModel()
        let papers = try keptPaperSetting(model)
        let ektar = try #require(model.films.first { $0.id == "kodak_ektar_100" })
        model.paperLock.isClosed = true
        model.choosePaper(papers.kept)
        model.settings.printDevelopmentTime = 3

        model.chooseFilm(ektar.id)

        #expect(ektar.targetPrint != papers.kept)
        #expect(model.settings.filmID == ektar.id)
        #expect(model.settings.paperID == papers.kept && !model.settings.scanFilm)
        // The paper did not change, so neither did its development time.
        #expect(model.settings.printDevelopmentTime == 3)
    }

    @Test func withThePaperKeptASlideIsScannedAndThePaperComesBack() async throws {
        let model = await startedModel()
        let papers = try keptPaperSetting(model)
        let slide = try #require(model.films.first { $0.isPositive && !$0.isBlackAndWhite })
        model.paperLock.isClosed = true
        model.choosePaper(papers.kept)

        model.chooseFilm(slide.id)
        #expect(model.settings.scanFilm)

        model.chooseFilm("kodak_portra_400")
        #expect(!model.settings.scanFilm && model.settings.paperID == papers.kept)
    }

    @Test func withThePaperKeptBlackAndWhiteTakesItsOwnPaperAndColorGivesItBack() async throws {
        let model = await startedModel()
        let papers = try keptPaperSetting(model)
        let blackAndWhite = try #require(model.films.first { $0.isBlackAndWhite && !$0.isPositive })
        model.paperLock.isClosed = true
        model.choosePaper(papers.kept)

        // On the color paper it would print orange.
        model.chooseFilm(blackAndWhite.id)
        #expect(model.selectedPaper?.isBlackAndWhite == true && !model.settings.scanFilm)

        model.chooseFilm("kodak_gold_200")
        #expect(model.settings.paperID == papers.kept)
    }

    /// A paper chosen by hand is the one kept from then on, even a black and white one under a
    /// color film.
    @Test func aPaperChosenByHandIsTheOneKept() async throws {
        let model = await startedModel()
        let papers = try keptPaperSetting(model)
        let blackAndWhite = try #require(model.films.first { $0.isBlackAndWhite && !$0.isPositive })
        let blackAndWhitePaper = try #require(model.papers.first { $0.isBlackAndWhite })
        model.paperLock.isClosed = true
        model.choosePaper(papers.kept)
        model.chooseFilm(blackAndWhite.id)

        model.choosePaper(papers.other)
        model.chooseFilm("kodak_portra_400")
        #expect(model.settings.paperID == papers.other)

        model.choosePaper(blackAndWhitePaper.id)
        model.chooseFilm("kodak_gold_200")
        #expect(model.settings.paperID == blackAndWhitePaper.id)
    }

    /// Open, the lock forgets the paper it held: the film brings its own again.
    @Test func withTheLockOpenTheFilmBringsItsPaper() async throws {
        let model = await startedModel()
        let papers = try keptPaperSetting(model)
        let blackAndWhite = try #require(model.films.first { $0.isBlackAndWhite && !$0.isPositive })
        let portra = try #require(model.films.first { $0.id == "kodak_portra_400" })
        model.paperLock.isClosed = true
        model.choosePaper(papers.kept)
        model.chooseFilm(blackAndWhite.id)

        model.paperLock.isClosed = false
        model.chooseFilm(portra.id)
        #expect(model.settings.paperID == portra.targetPrint)
    }

    /// "None" in the papers' list scans the film directly and keeps the paper for later; a
    /// paper chosen prints the film again.
    @Test func noneScansTheFilmAndAPaperPrintsItAgain() async throws {
        let model = await startedModel()
        let papers = try keptPaperSetting(model)
        model.choosePaper(papers.kept)

        model.scanFilmDirectly()
        #expect(model.settings.scanFilm && model.settings.paperID == papers.kept)

        model.choosePaper(papers.other)
        #expect(!model.settings.scanFilm && model.settings.paperID == papers.other)
    }

    /// The lock stays as it was left from one launch to the next.
    @Test func theLockIsKeptBetweenLaunches() throws {
        let suite = "alteralux-tests-paper-lock-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        #expect(!PaperLock(preferences: defaults).isClosed)

        PaperLock(preferences: defaults).isClosed = true

        #expect(PaperLock(preferences: defaults).isClosed)
    }

    /// The papers' list: the color papers, then cinema's print films, then black and white,
    /// where Kodak's 2302 is, though it is a cinema stock too.
    @Test func thePapersAreListedByKind() async {
        let model = await startedModel()
        let groups = model.paperGroups
        #expect(groups.map(\.kind) == [.color, .motionPicture, .blackAndWhite])
        #expect(groups.flatMap(\.papers).count == model.papers.count)
        #expect(groups.last?.papers.map(\.id) == ["kodak_2302"])
        #expect(groups.first?.papers.contains { $0.id == "kodak_portra_endura" } == true)
    }

    // MARK: - The bar's lists

    /// The papers' list is as tall as its rows, and no taller than the room above the bar.
    @Test func thePapersListFitsItsRowsAndTheRoom() {
        let wanted = PaperPicker.height(rows: 10, titles: 3, room: nil)
        #expect(wanted == 10 * PaperPicker.rowHeight + 3 * PaperPicker.titleHeight + PaperPicker.verticalMargins)
        #expect(PaperPicker.height(rows: 10, titles: 3, room: 300) == 300 - FilmPicker.roomReserve)
        #expect(PaperPicker.height(rows: 10, titles: 3, room: 2000) == wanted)
    }

    /// A list opened from a button near the bar's leading end moves its arrow along the button,
    /// so that the list, centered on its arrow, stays inside the bar; one from the middle of a
    /// wide bar points at the button's middle.
    @Test func theListsOfTheBarStayInsideIt() {
        let width: CGFloat = 300
        let bar: CGFloat = 580
        let nearTheEdge = CGRect(x: 12, y: 6, width: 220, height: 24)
        let anchor = MaterialsBar.anchor(for: nearTheEdge, listWidth: width, in: bar)
        let middle = nearTheEdge.minX + anchor.x * nearTheEdge.width
        #expect(middle - width / 2 >= MaterialsBar.edgeMargin - 0.001)
        #expect((0 ... 1).contains(anchor.x))

        let inTheMiddle = CGRect(x: 240, y: 6, width: 100, height: 24)
        #expect(MaterialsBar.anchor(for: inTheMiddle, listWidth: width, in: 900).x == 0.5)

        let nearTheOtherEdge = CGRect(x: 400, y: 6, width: 170, height: 24)
        let other = MaterialsBar.anchor(for: nearTheOtherEdge, listWidth: width, in: bar)
        let otherMiddle = nearTheOtherEdge.minX + other.x * nearTheOtherEdge.width
        #expect(otherMiddle + width / 2 <= bar - MaterialsBar.edgeMargin + 0.001)
    }

    /// The reason for the pairing: on the paper the app picks, a neutral gray stays neutral. On
    /// a color paper it came out orange (about 178, 124, 61 in sRGB).
    @Test func aGrayDevelopedOnBlackAndWhiteFilmStaysNeutral() async throws {
        let model = await startedModel()
        let film = try #require(model.films.first { $0.isBlackAndWhite && !$0.isPositive })
        model.chooseFilm(film.id)
        var settings = model.settings
        settings.grainEnabled = false

        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("alteralux-gray-\(UUID().uuidString).png")
        defer { try? FileManager.default.removeItem(at: url) }
        try writeGray(to: url)
        let renderer = try FilmRenderer(dataDirectory: WindowedTests.engineData, backend: .cpu)
        let developed = try await renderer.render(ImageLoader.load(url), settings: settings, quality: .full)

        let pixel = try meanColor(of: developed.cgImage)
        #expect(abs(pixel.red - pixel.blue) <= 3, "red and blue should match: \(pixel)")
        #expect(abs(pixel.red - pixel.green) <= 3, "red and green should match: \(pixel)")
    }

    private func writeGray(to url: URL) throws {
        let context = try #require(
            CGContext(
                data: nil, width: 96, height: 64, bitsPerComponent: 8, bytesPerRow: 0,
                space: CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue,
            ),
        )
        context.setFillColor(gray: 0.5, alpha: 1)
        context.fill(CGRect(x: 0, y: 0, width: 96, height: 64))
        let image = try #require(context.makeImage())
        let destination = try #require(
            CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil),
        )
        CGImageDestinationAddImage(destination, image, nil)
        try #require(CGImageDestinationFinalize(destination))
    }

    /// The image averaged into one sRGB pixel.
    private func meanColor(of image: CGImage) throws -> MeanColor {
        var bytes = [UInt8](repeating: 0, count: 4)
        try bytes.withUnsafeMutableBytes { buffer in
            let context = try #require(
                CGContext(
                    data: buffer.baseAddress, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
                    space: CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB(),
                    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue,
                ),
            )
            context.interpolationQuality = .medium
            context.draw(image, in: CGRect(x: 0, y: 0, width: 1, height: 1))
        }
        return MeanColor(red: Int(bytes[0]), green: Int(bytes[1]), blue: Int(bytes[2]))
    }
}

private struct MeanColor {
    let red: Int
    let green: Int
    let blue: Int
}
