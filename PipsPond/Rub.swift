import CoreGraphics
import Foundation

/// Recognizes a pointer rubbing back and forth over one spot. Passing across once doesn't count.
struct Rub {
    static let turnsNeeded = 4
    private static let patience: TimeInterval = 0.8
    private var anchor: CGPoint?
    private var heading: CGVector?
    private var turns = 0
    private var lastTouch: TimeInterval = 0

    /// Returns true once each time the rubbing is long enough.
    mutating func move(to point: CGPoint, spot: CGPoint, radius: CGFloat, at time: TimeInterval) -> Bool {
        // Strokes may overshoot the spot. Only a long pause starts over.
        guard hypot(point.x - spot.x, point.y - spot.y) <= radius else { return false }
        if time - lastTouch > Self.patience { self = Rub() }
        lastTouch = time
        guard let from = anchor else {
            anchor = point
            return false
        }
        let stroke = CGVector(dx: point.x - from.x, dy: point.y - from.y)
        guard hypot(stroke.dx, stroke.dy) >= 3 else { return false }
        anchor = point
        guard let last = heading else {
            heading = stroke
            return false
        }
        // Compare with the last turn, so rubbing in circles counts too.
        guard stroke.dx * last.dx + stroke.dy * last.dy < 0 else { return false }
        heading = stroke
        turns += 1
        guard turns >= Self.turnsNeeded else { return false }
        self = Rub()
        return true
    }
}
