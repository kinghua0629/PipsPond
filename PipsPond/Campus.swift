import SwiftUI

enum Light: String {
    case day = "Daytime"
    case dusk = "Evening"
    case night = "Night"

    init(hour: Double) {
        self = (7..<17).contains(hour) ? .day : (17..<20).contains(hour) ? .dusk : .night
    }
}

struct Campus: View {
    let light: Light

    var body: some View {
        Canvas { context, size in
            context.scaleBy(x: size.width / 400, y: size.height / 280)
            let p = Pen(g: context)
            let dark = light == .night
            let sky =
                dark ? [0x344379, 0xA39BD0] : light == .dusk ? [0xFFAB85, 0xFFEDB6] : [0x84D7F2, 0xFFF8CB]
            let water =
                dark ? [0x5A7CAF, 0x284F71] : light == .dusk ? [0xFDC591, 0x4BA8A4] : [0x92E1D3, 0x38AEB2]
            let skyPath = Path(CGRect(x: 0, y: 0, width: 400, height: 148))
            context.fill(
                skyPath,
                with: .linearGradient(
                    .init(colors: sky.map(Color.init)), startPoint: .zero, endPoint: pt(0, 144)))
            let sun = Color(0xFFF4BE)
            p.oval(288, 59, 33, 33, sun.opacity(0.23))
            p.oval(288, 59, 23, 23, sun)
            if dark {
                p.oval(298, 51, 20, 20, Color(0x61699C))
                for i in 0..<32 {
                    p.shine(CGFloat(i * 59 % 397), CGFloat(i * 37 % 97), i % 3 == 0 ? 3 : 1.4, .paper)
                }
            } else {
                for (x, y, s) in [(48.0, 65.0, 0.89), (220, 33, 0.6), (336, 76, 1.15), (148, 77, 0.5)] {
                    let c = p.moved(x, y, scale: s)
                    c.shape(pt(-39, 0), .paper.opacity(0.87)) { v in
                        v.q(-35, -14, -20, -11)
                        v.c(-12, -35, 15, -30, 17, -13)
                        v.q(33, -16, 35, -5)
                        v.q(49, -5, 48, 0)
                    }
                }
                for x in [191.0, 208.0] {
                    let y = x == 191 ? 59.0 : 50.0
                    p.curve(Color(0x538D91), 1.7, pt(x - 5, y), pt(x, y + 4), pt(x + 5, y))
                }
            }
            p.oval(209, 142, 252, 45, Color(0x92BE95))
            p.library(dark: dark)
            for i in 0..<24 {
                let x = CGFloat(i * 19 - 12)
                let size = CGFloat((i * 23) % 16 + 8)
                p.oval(x, 138, size, size, Color(i % 2 == 0 ? 0x78AF67 : 0x98C967))
            }
            p.tree(18, 143, 1.0)
            p.tree(162, 141, 0.46)
            p.tree(312, 148, 0.76)
            p.tree(377, 148, 1.21)
            p.oval(195, 149, 260, 14, Color(0xB9D775))
            let lake = Path(CGRect(x: 0, y: 148, width: 400, height: 132))
            context.fill(
                lake,
                with: .linearGradient(
                    .init(colors: water.map(Color.init)), startPoint: pt(0, 148), endPoint: pt(0, 280)))
            p.box(0, 148, 400, 3, 0, .paper.opacity(0.56))
            for i in 0..<48 {
                let x = CGFloat(i * 89 % 415 - 10)
                let y = CGFloat(i * i * 7 % 130 + 152)
                p.box(
                    x, y, CGFloat(8 + i * 17 % 31), i % 4 == 0 ? 3 : 1.7, 1,
                    .white.opacity(i % 3 == 0 ? 0.55 : 0.27))
            }
            for (x, y, s) in [
                (23.0, 186.0, 0.82), (317, 178, 0.62), (376, 207, 1.1), (87, 210, 0.52), (300, 245, 0.88),
                (53, 260, 1.1),
            ] {
                p.moved(x, y, scale: s).lily(flower: s > 0.8)
            }
            for (x, y) in [(67.0, 174.0), (328, 221), (102, 240), (272, 167), (136, 190), (284, 257)] {
                p.shine(x, y, 5, .paper)
                p.shine(x + 6, y - 6, 2, .paper)
            }
            if dark { p.box(0, 85, 400, 195, 0, Color(0x162C66).opacity(0.18)) }
            for edge in [0.0, 400.0] {
                var b = p.moved(edge, 285)
                if edge > 0 { b.g.scaleBy(x: -1, y: 1) }
                for i in 0..<3 {
                    let r = b.moved(CGFloat(12 + i * 6), 0, angle: Double(i * 14 - 6))
                    let h = CGFloat(92 - i * 12)
                    r.curve(Color(0x326A4C), 3, pt(0, 0), pt(0, -h))
                    r.box(-4, -h - 12, 8, 25, 4, Color(0x96563D))
                    r.box(-2, -h - 10, 2, 16, 1, Color(0xE59E59))
                }
                for i in 0..<8 {
                    let r = b.moved(CGFloat(i * 7), 4, angle: Double(i * 17 % 84 - 12))
                    r.oval(0, -14, 11, CGFloat(25 + i * 11 % 20), Color([0x247562, 0x599F57, 0xA6CD54][i % 3]))
                }
            }
        }
        .accessibilityHidden(true)
    }
}

extension Pen {
    fileprivate func library(dark: Bool) {
        let b = moved(96, 137)
        let cream = Color(0xFFF1CF)
        let roof = Color(0x586779)
        b.box(-65, -37, 130, 37, 1, Color(0xD88063))
        b.polygon([pt(-69, -37), pt(-57, -51), pt(57, -51), pt(69, -37)], roof)
        b.box(-67, -38, 134, 3, 0, cream)
        b.box(-11, -62, 22, 18, 0, cream)
        b.box(-8, -75, 16, 17, 1, cream)
        b.oval(0, -74, 8, 8, roof)
        b.box(-10, -74, 20, 2, 1, cream)
        b.curve(roof, 1.5, pt(0, -82), pt(0, -91))
        b.polygon([pt(0, -92), pt(14, -89), pt(0, -86)], Color(0xEA5344))
        for i in -1...1 { b.box(CGFloat(i * 5 - 1), -70, 2.6, 7, 1, roof) }
        for i in -5...5 {
            for row in 0...1 {
                let x = CGFloat(i * 11 - 3)
                let y = CGFloat(row * 14 - 31)
                b.box(x - 1, y - 1, 8, 12, 0.6, cream)
                b.box(x, y, 6, 10, 0.6, dark ? Color(0xFFCC58) : Color(0x668395))
            }
        }
        b.box(-23, -34, 46, 36, 0, Color(0xAE6051))
        b.box(-5, -22, 10, 22, 4, roof)
        for i in [-20, -12, 12, 20] { b.box(CGFloat(i - 2), -34, 4, 35, 0, cream) }
        b.polygon([pt(-29, -35), pt(0, -54), pt(29, -35)], cream, 2, cream)
        b.oval(0, -43, 4, 4, roof)
        b.box(-28, -3, 56, 4, 1, cream)
    }

    fileprivate func tree(_ x: CGFloat, _ y: CGFloat, _ scale: CGFloat) {
        let t = moved(x, y, scale: scale)
        let trunk = Color(0x836445)
        t.oval(0, -52, 36, 35, Color(0x549658))
        t.oval(-19, -45, 23, 23, Color(0x599952))
        t.oval(21, -48, 22, 24, Color(0x7AB850))
        t.oval(-7, -68, 29, 26, Color(0x86C354))
        t.oval(10, -78, 20, 18, Color(0xA9CF54))
        t.curve(trunk, 6, pt(0, 0), pt(-2, -41))
        t.curve(trunk, 3, pt(0, -17), pt(15, -43))
        t.curve(trunk, 3, pt(0, -26), pt(-15, -48))
        for i in 0..<10 {
            t.oval(
                CGFloat((i * 31) % 54 - 25), CGFloat(i * 17 % 33 - 81), 3, 1.8, Color(0xDAEB82).opacity(0.72))
        }
    }

    fileprivate func lily(flower: Bool) {
        oval(0, 3, 24, 7, Color(0x217D76).opacity(0.56))
        oval(0, 0, 24, 7, Color(0x69AF4E))
        oval(0, -2, 23, 6, Color(0xADDA63))
        polygon([pt(-22, 4), pt(-2, -2), pt(-13, 6)], Color(0x69AF4E))
        if flower {
            for i in -2...2 {
                moved(2, -3, angle: Double(i * 31)).oval(0, -7, 4.5, 8, Color(i % 2 == 0 ? 0xFF97AA : 0xFFE6DB))
            }
            oval(2, -5, 4, 2.5, Color(0xFFCD50))
        }
    }
}
