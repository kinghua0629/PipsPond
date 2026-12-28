import CoreGraphics
import Foundation

/// A short walk on one display. Paths stay near the height Pip was dragged to.
struct Stroll {
    let start: CGPoint
    let end: CGPoint
    let length: CGFloat
    var duration: TimeInterval { length / 37 }
    var facesLeft: Bool { end.x < start.x }

    init?(frame: CGRect, visible: CGRect, seat: CGPoint, horizontal: CGFloat, vertical: CGFloat) {
        let xMax = visible.maxX - frame.width
        let yMax = visible.maxY - frame.height
        guard visible.contains(frame), xMax > visible.minX else { return nil }
        start = frame.origin
        let x = start.x + horizontal
        let destination = (visible.minX...xMax).contains(x) ? x : start.x - horizontal
        end = CGPoint(
            x: min(xMax, max(visible.minX, destination)),
            y: min(yMax, max(visible.minY, seat.y + vertical)))
        length = hypot(end.x - start.x, end.y - start.y)
        guard length >= 12 else { return nil }
    }

    func sample(after elapsed: TimeInterval) -> (origin: CGPoint, phase: CGFloat) {
        let t = max(0, min(1, elapsed / duration))
        // Ease in and out. The animation follows distance, including at lower frame rates.
        let u = t * t * (3 - 2 * t)
        let point = CGPoint(x: start.x + (end.x - start.x) * u, y: start.y + (end.y - start.y) * u)
        return (point, u * length * .pi / 18)
    }
}
