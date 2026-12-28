import SwiftUI

extension Color {
    init(_ rgb: Int) {
        self.init(
            red: Double(rgb >> 16 & 255) / 255, green: Double(rgb >> 8 & 255) / 255,
            blue: Double(rgb & 255) / 255)
    }
    static let pine = Color(0x20463C)
    static let muted = Color(0x59736A)
    static let paper = Color(0xFFFDF4)
}

// Illustrations use a local coordinate system. A copied pen can be moved, scaled or rotated.
struct Pen {
    var g: GraphicsContext

    func moved(_ x: CGFloat, _ y: CGFloat, scale: CGFloat = 1, angle: Double = 0) -> Pen {
        var p = self
        p.g.translateBy(x: x, y: y)
        p.g.rotate(by: .degrees(angle))
        p.g.scaleBy(x: scale, y: scale)
        return p
    }

    func paint(_ path: Path, _ color: Color, _ line: CGFloat = 0, _ edge: Color = .pine) {
        g.fill(path, with: .color(color))
        if line > 0 {
            g.stroke(path, with: .color(edge), style: .init(lineWidth: line, lineCap: .round, lineJoin: .round))
        }
    }

    func oval(
        _ x: CGFloat, _ y: CGFloat, _ rx: CGFloat, _ ry: CGFloat, _ color: Color,
        _ line: CGFloat = 0, _ edge: Color = .pine
    ) {
        paint(Path(ellipseIn: CGRect(x: x - rx, y: y - ry, width: 2 * rx, height: 2 * ry)), color, line, edge)
    }

    func box(
        _ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ r: CGFloat,
        _ color: Color, _ line: CGFloat = 0, _ edge: Color = .pine
    ) {
        paint(Path(roundedRect: .init(x: x, y: y, width: w, height: h), cornerRadius: r), color, line, edge)
    }

    func polygon(_ points: [CGPoint], _ color: Color, _ line: CGFloat = 0, _ edge: Color = .pine) {
        var path = Path()
        path.addLines(points)
        path.closeSubpath()
        paint(path, color, line, edge)
    }

    func curve(_ color: Color, _ width: CGFloat, _ points: CGPoint...) {
        var path = Path()
        path.move(to: points[0])
        if points.count == 3 {
            path.addQuadCurve(to: points[2], control: points[1])
        } else if points.count == 4 {
            path.addCurve(to: points[3], control1: points[1], control2: points[2])
        } else {
            path.addLine(to: points[1])
        }
        g.stroke(path, with: .color(color), style: .init(lineWidth: width, lineCap: .round))
    }

    func shape(
        _ start: CGPoint, _ color: Color, _ line: CGFloat = 0, _ edge: Color = .pine,
        _ draw: (inout Path) -> Void
    ) {
        var path = Path()
        path.move(to: start)
        draw(&path)
        path.closeSubpath()
        paint(path, color, line, edge)
    }

    func shine(_ x: CGFloat, _ y: CGFloat, _ radius: CGFloat, _ color: Color) {
        let p = moved(x, y, scale: radius)
        p.shape(pt(0, -1), color) { s in
            s.q(0.08, -0.08, 0.8, 0)
            s.q(0.08, 0.08, 0, 1)
            s.q(-0.08, 0.08, -0.8, 0)
            s.q(-0.08, -0.08, 0, -1)
        }
    }
}

func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }

extension Path {
    mutating func q(_ x: CGFloat, _ y: CGFloat, _ endX: CGFloat, _ endY: CGFloat) {
        addQuadCurve(to: pt(endX, endY), control: pt(x, y))
    }
    mutating func c(_ a: CGFloat, _ b: CGFloat, _ x: CGFloat, _ y: CGFloat, _ endX: CGFloat, _ endY: CGFloat) {
        addCurve(to: pt(endX, endY), control1: pt(a, b), control2: pt(x, y))
    }
    mutating func l(_ x: CGFloat, _ y: CGFloat) { addLine(to: pt(x, y)) }
}
