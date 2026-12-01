import AppKit
import DesignSystem
import SwiftUI

/// The root view of the main window: the main screen plus the window's
/// minimum size (see `docs/LAYOUT_CONTRACT.md`).
public struct MainWindow: View {
    /// The scene's identifier.
    public static let id = "main"
    /// The smallest size the window can be resized to, in points.
    public static let minimumSize = CGSize(width: 900, height: 600)
    /// The size of a new window, in points.
    public static let defaultSize = CGSize(width: 1280, height: 820)

    public init() {}

    public var body: some View {
        MainScreen()
            .frame(minWidth: Self.minimumSize.width, minHeight: Self.minimumSize.height)
            // The sliders take the keys as the system's controls do: only with "Keyboard
            // navigation" on. Moved with the pointer, they leave the arrows to the photos.
            .environment(\.slidersTakeKeyboardFocus, NSApplication.shared.isFullKeyboardAccessEnabled)
    }
}

/// The main screen: the library, or the photo being developed.
struct MainScreen: View {
    @Environment(AppModel.self) private var model
    /// The window's undo manager: the one the Edit menu acts on.
    @Environment(\.undoManager) private var undoManager

    var body: some View {
        @Bindable var model = model

        Group {
            if model.showsLibrary {
                LibraryScreen()
            } else {
                DevelopScreen()
            }
        }
        .fileImporter(
            isPresented: $model.isImporterPresented,
            allowedContentTypes: AppModel.openableTypes,
            allowsMultipleSelection: true,
        ) { result in
            if case let .success(urls) = result {
                model.open(urls)
            }
        }
        // Photos dropped on the window are opened, folders are added to the library.
        .dropDestination(for: URL.self) { urls, _ in
            guard !urls.isEmpty else { return false }
            model.take(urls)
            return true
        }
        .onChange(of: model.settings) { model.settingsDidChange() }
        .onChange(of: undoManager, initial: true) { model.history.undoManager = undoManager }
        .sheet(isPresented: $model.isExportPresented) { ExportSheet() }
        .alert("Something went wrong", isPresented: isAlertPresented) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(model.alertMessage ?? "")
        }
        .task { await model.start() }
    }

    private var isAlertPresented: Binding<Bool> {
        Binding(
            get: { model.alertMessage != nil },
            set: {
                if !$0 {
                    model.alertMessage = nil
                }
            },
        )
    }
}

/// The photo being developed, with the zoom floating over it, its film and paper under it and the
/// strip of photos below them, and the adjustments and the recipes in an inspector on the right.
struct DevelopScreen: View {
    @Environment(AppModel.self) private var model
    /// A photo opens on its own, the whole window for it; the adjustments are a click away and
    /// stay open from one photo to the next once opened.
    @State private var showsInspector = false
    /// The inspector's page on screen, and its page of adjustments last shown: kept between
    /// launches.
    @AppStorage("inspector.page") private var page = InspectorPage.basics
    @AppStorage("inspector.adjustmentsPage") private var adjustmentsPage = InspectorPage.basics
    /// The strip of the photos under the photo, which the View menu hides for more room.
    @AppStorage(DevelopScreen.showsStripKey) private var showsStrip = true
    static let showsStripKey = "develop.showsStrip"

    /// Width of the adjustments inspector, in points.
    private enum InspectorWidth {
        static let minimum: CGFloat = 280
        static let ideal: CGFloat = 320
        static let maximum: CGFloat = 440
    }

    var body: some View {
        VStack(spacing: 0) {
            PhotoStage()
                .contextMenu { DevelopPhotoMenu() }
                // The arrows go through the photos; not while one is cropped.
                .modifier(StepThroughPhotosKeys { offset in
                    guard !model.isCropping, model.canSelectAdjacent(offset: offset) else { return false }
                    model.selectAdjacent(offset: offset)
                    return true
                })
            // While a photo is cropped, its controls float over the bottom of the photo.
            if !model.isCropping, model.hasPhoto {
                Divider()
                MaterialsBar()
            }
            if !model.isCropping, !model.photos.isEmpty, showsStrip {
                Divider()
                FilmstripView()
            }
        }
        .inspector(isPresented: $showsInspector) {
            InspectorView(choice: inspector)
                .inspectorColumnWidth(
                    min: InspectorWidth.minimum, ideal: InspectorWidth.ideal, max: InspectorWidth.maximum,
                )
        }
        // Escape goes back to the library, as in Photos. A sheet or a list over the window
        // takes its own Escape first, and so do the crop controls.
        .background {
            if model.hasLibrary, !model.isCropping, !model.isPickingNeutralOnPhoto {
                Button("Library") { model.showLibrary() }
                    .keyboardShortcut(.cancelAction)
                    .opacity(0)
                    .accessibilityHidden(true)
            }
        }
        .modifier(HoldToCompare())
        .navigationTitle(model.selection?.name ?? "alteralux")
        .navigationSubtitle(model.materialsSummary)
        .toolbar {
            MainToolbar(model: model, inspector: inspector)
        }
    }

    /// What the inspector shows, for the toolbar's buttons and the inspector's own pages.
    private var inspector: Binding<InspectorChoice> {
        Binding(
            get: { InspectorChoice(isOpen: showsInspector, page: page, adjustmentsPage: adjustmentsPage) },
            set: { choice in
                showsInspector = choice.isOpen
                page = choice.page
                adjustmentsPage = choice.adjustmentsPage
            },
        )
    }
}

/// The toolbar while developing: on the leading side the way back to the library (or open, while
/// no folder was added), then previous and next, beside the
/// window's title (the photo's name over its film and paper); on the trailing side, in groups
/// of their own, undo and redo; crop and compare; the recipes and export; the adjustments. The
/// recipes and the adjustments are the inspector's: each shows its pages, or closes it.
private struct MainToolbar: ToolbarContent {
    @Bindable var model: AppModel
    @Binding var inspector: InspectorChoice

    var body: some ToolbarContent {
        ToolbarItem(placement: .navigation) {
            if model.hasLibrary {
                Button {
                    model.showLibrary()
                } label: {
                    Label("Library", systemImage: "square.grid.2x2")
                }
                .help("Back to the library")
            } else {
                Button {
                    model.isImporterPresented = true
                } label: {
                    Label("Open…", systemImage: "folder")
                }
                .help("Open photos")
            }
        }

        ToolbarItemGroup(placement: .navigation) {
            Button {
                model.selectAdjacent(offset: -1)
            } label: {
                Label("Previous Photo", systemImage: "chevron.backward")
            }
            .help("Previous Photo")
            .disabled(!model.canSelectAdjacent(offset: -1))

            Button {
                model.selectAdjacent(offset: 1)
            } label: {
                Label("Next Photo", systemImage: "chevron.forward")
            }
            .help("Next Photo")
            .disabled(!model.canSelectAdjacent(offset: 1))
        }

        ToolbarItemGroup(placement: .primaryAction) {
            Button {
                model.undo()
            } label: {
                Label("Undo", systemImage: "arrow.uturn.backward")
            }
            .help("Undo the last change")
            .disabled(!model.canUndo)

            Button {
                model.redo()
            } label: {
                Label("Redo", systemImage: "arrow.uturn.forward")
            }
            .help("Redo the change")
            .disabled(!model.canRedo)
        }

        ToolbarSpacer(.fixed, placement: .primaryAction)

        ToolbarItemGroup(placement: .primaryAction) {
            Toggle(isOn: cropping) {
                Label("Crop", systemImage: "crop")
            }
            .help("Crop and straighten the photo")
            .disabled(!model.canCrop)

            Toggle(isOn: $model.showsOriginal) {
                Label("Original", systemImage: "circle.lefthalf.filled")
            }
            .help("Compare with the original, or hold M")
            .disabled(!model.canCompare)
        }

        ToolbarSpacer(.fixed, placement: .primaryAction)

        ToolbarItemGroup(placement: .primaryAction) {
            Toggle(isOn: Binding(get: { inspector.showsRecipes }, set: { inspector.showRecipes($0) })) {
                Label("Recipes", systemImage: "camera.filters")
            }
            .help("Give this photo a recipe, or save its look as one")
            .disabled(!model.hasPhoto)

            Button {
                model.presentExport()
            } label: {
                Label("Export…", systemImage: "square.and.arrow.up")
            }
            .help("Export the developed photo")
            .disabled(!model.canPresentExport)
        }

        ToolbarSpacer(.fixed, placement: .primaryAction)

        ToolbarItem(placement: .primaryAction) {
            Toggle(isOn: Binding(get: { inspector.showsAdjustments }, set: { inspector.showAdjustments($0) })) {
                Label("Adjustments", systemImage: "slider.horizontal.3")
            }
            .help("Show or hide the adjustments")
        }
    }

    /// On while the crop controls are shown: turned off, it keeps the frame chosen.
    private var cropping: Binding<Bool> {
        Binding(
            get: { model.isCropping },
            set: { $0 ? model.beginCrop() : model.confirmCrop() },
        )
    }
}
