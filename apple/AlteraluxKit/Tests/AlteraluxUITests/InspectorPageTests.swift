import AlteraluxKit
import Testing
@testable import AlteraluxUI

/// The inspector's two pages (ADR 0027).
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
}
