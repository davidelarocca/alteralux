import Foundation
import Testing
@testable import AlteraluxUI

/// The zoom as the controls in the bar under the photo read it.
@MainActor
struct ZoomTests {
    private func model(scale: Double, fitScale: Double, isFitted: Bool) -> AppModel {
        let model = AppModel()
        model.viewerDidChange(ViewerZoom(scale: scale, fitScale: fitScale, isFitted: isFitted))
        return model
    }

    @Test func theNamedZoomsAreToldApart() {
        #expect(model(scale: 0.4, fitScale: 0.4, isFitted: true).zoomPreset == .fit)
        #expect(model(scale: 1, fitScale: 0.4, isFitted: false).zoomPreset == .actualSize)
        #expect(model(scale: 0.7, fitScale: 0.4, isFitted: false).zoomPreset == nil)
        // A small photo fits at 100%: it is fitted, and follows the window.
        #expect(model(scale: 1, fitScale: 1, isFitted: true).zoomPreset == .fit)
    }
}
