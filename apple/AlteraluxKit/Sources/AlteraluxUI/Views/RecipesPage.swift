import AlteraluxKit
import DesignSystem
import SwiftUI

/// The recipes as tiles, on a page of the inspector (ADR 0030): each tile the photo on screen as
/// the recipe would develop it, with the recipe's name and its film and paper under it. A click
/// gives the recipe to the photo, and the tile of the recipe the photo has is outlined. A tile's
/// menu changes the recipe and shows it in the recipes' window. Under the tiles, the look on
/// screen is saved as a new recipe, and the window of the recipes opens.
struct RecipesPage: View {
    @Environment(AppModel.self) private var model
    @Environment(\.openWindow) private var openWindow
    /// The recipe being saved, changed or duplicated in the editor.
    @State private var editing: RecipeDraft?
    @State private var deleting: Recipe?
    /// The width the tiles are laid out in.
    @State private var width: CGFloat = 0

    /// The tiles side by side.
    private static let columns = 2

    var body: some View {
        VStack(spacing: 0) {
            if model.recipes.isEmpty {
                ContentUnavailableView {
                    Label("No Recipes", systemImage: "camera.filters")
                } description: {
                    Text("Save the look of this photo as a recipe, to give it to other photos with a click.")
                }
                .frame(maxHeight: .infinity)
            } else {
                tiles
            }
            Divider()
            VStack(spacing: Spacing.s) {
                Button {
                    editing = RecipeDraft(recipe: model.newRecipe(), kind: .new)
                } label: {
                    Text("Save as New Recipe…")
                        .frame(maxWidth: .infinity)
                }
                .disabled(!model.hasPhoto)
                Button {
                    openWindow(id: RecipesWindow.id)
                } label: {
                    Text("Manage Recipes…")
                        .frame(maxWidth: .infinity)
                }
            }
            .padding(Spacing.m)
        }
        .modifier(RecipeManagement(editing: $editing, deleting: $deleting))
    }

    private var tiles: some View {
        ScrollView {
            LazyVGrid(
                columns: Array(repeating: GridItem(.flexible(), spacing: Spacing.m, alignment: .top), count: Self.columns),
                alignment: .leading, spacing: Spacing.m,
            ) {
                ForEach(model.recipes) { recipe in
                    RecipeTile(
                        recipe: recipe, size: tileSize,
                        edit: { editing = RecipeDraft(recipe: recipe, kind: .edit) },
                        duplicate: { editing = RecipeDraft(recipe: model.copy(of: recipe), kind: .duplicate) },
                        delete: { deleting = recipe },
                        show: {
                            model.show(recipe)
                            openWindow(id: RecipesWindow.id)
                        },
                    )
                }
            }
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
            .padding(Spacing.m)
        }
        // Thin scroll bars, as the photo's: wide ones would stay with a mouse.
        .thinScrollBars()
    }

    /// Each tile as wide as its column, in the shape of the photo on screen.
    private var tileSize: CGSize {
        let columns = CGFloat(Self.columns)
        let tileWidth = max((width - Spacing.m * (columns - 1)) / columns, 1)
        let aspect = model.photoSize.map { $0.width / max($0.height, 1) } ?? RecipeTile.defaultAspect
        return CGSize(width: tileWidth, height: (tileWidth / max(aspect, 0.01)).rounded())
    }
}

/// One recipe as a tile: the photo on screen developed with it, its name and its film and paper.
private struct RecipeTile: View {
    @Environment(AppModel.self) private var model
    let recipe: Recipe
    let size: CGSize
    let edit: () -> Void
    let duplicate: () -> Void
    let delete: () -> Void
    let show: () -> Void

    @State private var image: CGImage?
    /// The photo `image` was made from: another photo's image does not stay while this one's is made.
    @State private var imagePhoto: URL?

    /// The shape of a tile until the photo's is known: a 35 mm frame.
    static let defaultAspect: CGFloat = 1.5

    var body: some View {
        let hasLook = model.hasLook(of: recipe)
        let materials = model.materials(of: recipe.look)
        Button {
            model.apply(recipe)
        } label: {
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                ThumbnailCell(image: image, isSelected: hasLook, size: size)
                    .padding(.bottom, Spacing.xxs)
                Text(verbatim: recipe.name)
                    .lineLimit(1)
                Text(verbatim: materials)
                    .font(Typography.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            .frame(width: size.width, alignment: .leading)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        // The caption under a narrow tile is shortened: the tooltip has it whole.
        .help(Text(verbatim: materials))
        .contextMenu {
            RecipeMenuItems(edit: edit, duplicate: duplicate, delete: delete)
            Divider()
            Button("Show in Recipes", action: show)
        }
        .accessibilityLabel(Text(verbatim: recipe.name))
        .accessibilityValue(Text(verbatim: materials))
        .accessibilityAddTraits(hasLook ? .isSelected : [])
        // The menu's actions, for whoever reaches the tile without a pointer.
        .accessibilityAction(named: Text("Edit…"), edit)
        .accessibilityAction(named: Text("Duplicate…"), duplicate)
        .accessibilityAction(named: Text("Delete…"), delete)
        .accessibilityAction(named: Text("Show in Recipes"), show)
        .task(id: request) { await load() }
    }

    /// Thumbnails are asked for in the two sizes of the library's grid, in pixels, so the ones
    /// kept are found again.
    private var pixels: Int {
        max(size.width, size.height) <= 160 ? 320 : 640
    }

    private var request: TileRequest {
        TileRequest(
            photo: model.selection?.url, settings: recipe.applied(to: model.settings), pixels: pixels,
        )
    }

    /// The photo developed with the recipe: at once when it is kept, made otherwise.
    private func load() async {
        guard let developed = model.tileRequest(for: recipe, maxDimension: pixels) else {
            image = nil
            return
        }
        if imagePhoto != developed.photo {
            image = nil
        }
        if let kept = await model.keptDevelopedThumbnail(developed) {
            image = kept
            imagePhoto = developed.photo
            return
        }
        if let made = await model.developedThumbnail(developed), !Task.isCancelled {
            image = made
            imagePhoto = developed.photo
        }
    }

    /// What a tile's image is made from: asked again when any of it changes.
    private struct TileRequest: Equatable {
        let photo: URL?
        let settings: DevelopSettings
        let pixels: Int
    }
}
