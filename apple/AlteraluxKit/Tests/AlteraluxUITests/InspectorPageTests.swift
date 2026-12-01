import AlteraluxKit
import Testing
@testable import AlteraluxUI

/// The inspector's pages (ADR 0027, ADR 0030), and the toolbar's buttons that show them.
struct InspectorPageTests {
    @Test func everyPartOfTheAdjustmentsIsOnOnePageInTheOrderOfTheProcess() {
        let shown = InspectorPage.allCases.flatMap(\.parts)
        // Each part once: none left without a page, none on both.
        #expect(shown.count == DevelopPart.allCases.count)
        #expect(Set(shown.map { "\($0)" }) == Set(DevelopPart.allCases.map { "\($0)" }))
        // Read across the pages, the sections follow the analog process (ADR 0016).
        #expect(shown == DevelopPart.allCases)
        #expect(InspectorPage.basics.parts == [.shot])
    }

    @Test func theRecipesPageHoldsNoAdjustments() {
        #expect(InspectorPage.recipes.parts.isEmpty)
        #expect(!InspectorPage.recipes.isAdjustments)
        #expect(InspectorPage.basics.isAdjustments && InspectorPage.lab.isAdjustments)
    }

    /// Each of the toolbar's buttons shows its pages, or closes the inspector when they are
    /// already shown; the adjustments come back on their page last chosen.
    @Test func theToolbarsButtonsShowTheirPagesOrCloseTheInspector() {
        var choice = InspectorChoice(isOpen: false, page: .lab, adjustmentsPage: .lab)

        choice.showRecipes(true)
        #expect(choice.isOpen && choice.page == .recipes && choice.showsRecipes && !choice.showsAdjustments)

        // From the recipes, the adjustments' button shows the adjustments: it does not close.
        choice.showAdjustments(true)
        #expect(choice.isOpen && choice.page == .lab && choice.showsAdjustments)

        choice.showAdjustments(false)
        #expect(!choice.isOpen && !choice.showsAdjustments && !choice.showsRecipes)

        // Closed on the recipes, the adjustments' button opens on the adjustments.
        choice.showRecipes(true)
        choice.showRecipes(false)
        choice.showAdjustments(true)
        #expect(choice.isOpen && choice.page == .lab)
    }

    @Test func aPageChosenInTheInspectorIsRemembered() {
        var choice = InspectorChoice(isOpen: true, page: .lab, adjustmentsPage: .lab)
        choice.choose(.basics)
        choice.choose(.recipes)
        #expect(choice.page == .recipes && choice.adjustmentsPage == .basics)
        choice.showAdjustments(true)
        #expect(choice.page == .basics)
    }
}
