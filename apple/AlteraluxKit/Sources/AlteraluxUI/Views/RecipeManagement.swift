import AlteraluxKit
import SwiftUI

/// What changes a recipe kept, the same wherever a recipe offers it (the recipes' window, a tile
/// of the recipes' page): the editor's sheet that changes it or duplicates it, and the question
/// before it is deleted.
struct RecipeManagement: ViewModifier {
    @Environment(AppModel.self) private var model
    /// The recipe being changed or duplicated in the editor.
    @Binding var editing: RecipeDraft?
    /// The recipe about to be deleted, until the question is answered.
    @Binding var deleting: Recipe?

    func body(content: Content) -> some View {
        content
            .sheet(item: $editing) { draft in
                RecipeEditor(draft: draft)
            }
            .confirmationDialog(
                "Delete the recipe “\(deleting?.name ?? "")”?", isPresented: isDeleting,
            ) {
                Button("Delete", role: .destructive) {
                    guard let recipe = deleting else { return }
                    deleting = nil
                    Task { await model.delete(recipe) }
                }
            } message: {
                Text("The photos that received it keep their adjustments, and the files it wrote stay where they are.")
            }
    }

    private var isDeleting: Binding<Bool> {
        Binding(
            get: { deleting != nil },
            set: {
                if !$0 {
                    deleting = nil
                }
            },
        )
    }
}

/// The items of a recipe's context menu that change it: Edit…, Duplicate… and Delete….
struct RecipeMenuItems: View {
    let edit: () -> Void
    let duplicate: () -> Void
    let delete: () -> Void

    var body: some View {
        Button("Edit…", action: edit)
        Button("Duplicate…", action: duplicate)
        Button("Delete…", role: .destructive, action: delete)
    }
}
