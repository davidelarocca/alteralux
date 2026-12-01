import Foundation

// The zoom of the viewer as the zoom controls read it.

extension AppModel {
    /// Which of the named zooms the viewer is showing, if any.
    var zoomPreset: ZoomPreset? {
        if viewerZoom.isFitted {
            return .fit
        }
        return abs(viewerZoom.scale - 1) < Self.actualSizeTolerance ? .actualSize : nil
    }

    /// A scale counts as 100% within this distance: the readout shows whole percents.
    private static let actualSizeTolerance = 0.005
}
