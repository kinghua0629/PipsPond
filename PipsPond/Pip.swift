import SwiftUI

enum Trick { case swim, snack, wave, luck }

struct Pip: View {
    var mood: Mood = .calm
    var asleep = false
    var worn: Set<Accessory> = []
    var trick: Trick?
    var snack = Fruit.strawberry
    var progress: CGFloat = 0
    var seated = false
    var restingFrame = false
    var stridePhase: CGFloat?
    /// False while nobody can see Pip, so nothing is redrawn.
    var visible = true
    @Environment(\.accessibilityReduceMotion) private var reduce

    // Measured from the middle of the 236-unit drawing, facing right.
    private static let nose = pt(66, -71)
    private static let seatDrop: CGFloat = 21

    /// Where Pip's nose is in a view of the given size, from the top left.
    static func nose(in size: CGSize, facesLeft: Bool, seated: Bool) -> CGPoint {
        let s = min(size.width, size.height) / 236
        return pt(
            size.width / 2 + nose.x * s * (facesLeft ? -1 : 1),
            size.height / 2 + (nose.y + (seated ? seatDrop : 0)) * s)
    }

    var body: some View {
        let still = reduce || restingFrame
        // Walks and tricks already redraw Pip for every step, so breathing only needs its own
        // frames in between. A few per second are enough for such a small movement.
        TimelineView(Breathing(paused: still || !visible || trick != nil || stridePhase != nil)) { _ in
            let time = still ? 0 : Date.now.timeIntervalSinceReferenceDate
            Canvas { context, size in
                let s = min(size.width, size.height) / 236
                let p = Pen(g: context).moved(size.width / 2, size.height / 2, scale: s)
                let breath = sin(time * 2.3)
                let step = reduce ? 0 : sin(stridePhase ?? 0)
                let lift = reduce || stridePhase == nil ? 0 : cos(stridePhase ?? 0)
                let bounce = reduce ? 0 : sin(progress * .pi)
                let action = bounce * sin(progress * 6 * .pi)
                p.oval(2, 97, 92, 10, .black.opacity(0.15))
                let shell = p.moved(
                    0, -4 * bounce - 3 * abs(lift), angle: trick == .swim ? action * 7 : 2.5 * step)
                if asleep {
                    shell.moved(0, breath * 2).sleepingShell()
                    for i in 0..<3 {
                        let letter = Text("z").font(
                            .system(size: CGFloat(16 + i * 4), weight: .black, design: .rounded)
                        )
                        .foregroundColor(.pine)
                        context.draw(letter, at: pt(CGFloat(40 + i * 16), CGFloat(-27 - i * 22) + breath * 4))
                    }
                } else {
                    shell.turtle(
                        worn: worn, mood: mood, breath: breath,
                        blinking: time.truncatingRemainder(dividingBy: 4.7) > 4.47,
                        wave: trick == .wave ? bounce : 0, wiggle: action,
                        bite: trick == .snack ? bounce : 0, step: step, lift: lift, seated: seated)
                    if trick == .snack && progress < 0.75 {
                        shell.moved(45, 72 - bounce * (seated ? 97 : 119), scale: 0.9 - bounce * 0.44)
                            .fruit(snack)
                    }
                    if trick == .luck {
                        // Reduce Motion shows the shine without the pulse.
                        shell.moved(Self.nose.x, Self.nose.y + (seated ? Self.seatDrop : 0))
                            .luckyShine(reduce ? 0.8 : bounce, turn: reduce ? 0 : progress * 40)
                    }
                    if trick == .swim {
                        shell.oval(0, 87, 104, 12, Color(0xB6F9F0).opacity(0.9))
                        for i in [-1.0, 1.0] {
                            shell.oval(95 * i, 63 + action * 14, 8, 6, .paper)
                            shell.oval(106 * i, 42 - action * 16, 4, 5, .paper)
                        }
                    }
                }
            }
        }
        .accessibilityLabel(asleep ? "Pip sleeping in a shell" : "Pip the terrapin")
    }
}

private struct Breathing: TimelineSchedule {
    let paused: Bool

    func entries(from start: Date, mode: TimelineScheduleMode) -> AnyIterator<Date> {
        var next: Date? = start
        return AnyIterator {
            defer { next = paused ? nil : next?.addingTimeInterval(1 / 4) }
            return next
        }
    }
}

extension Pen {
    private var caramel: Color { Color(0xAE754C) }
    private var honey: Color { Color(0xFFCA28) }
    private var scarlet: Color { Color(0xC82332) }
    private var ink: Color { Color(0x211E22) }

    func sleepingShell() {
        oval(0, 69, 84, 23, ink)
        oval(0, 66, 77, 18, honey, 5)
        shape(pt(-88, 64), scarlet, 5, ink) { s in
            s.c(-84, -57, 84, -57, 88, 64)
            s.q(0, 90, -88, 64)
        }
        polygon(
            [pt(-43, 29), pt(-20, 3), pt(20, 3), pt(43, 29), pt(29, 67), pt(-29, 67)], Color(0xF03C3F), 6, ink)
        for side in [-1.0, 1.0] {
            curve(ink, 5, pt(side * 43, 29), pt(side * 77, 24))
            curve(ink, 5, pt(side * 20, 3), pt(side * 26, -22))
        }
        curve(Color(0xFF8070), 6, pt(-55, 8), pt(-43, -5), pt(-32, -7))
        curve(honey, 8, pt(-86, 64), pt(0, 83), pt(86, 64))
    }

    // Each part is drawn in the same 248-unit artboard. Rotate arms at the shoulders
    // and move feet independently so the planted foot stays close to the ground.
    func turtle(
        worn: Set<Accessory>, mood: Mood, breath: CGFloat, blinking: Bool,
        wave: CGFloat, wiggle: CGFloat, bite: CGFloat, step: CGFloat = 0, lift: CGFloat = 0,
        seated: Bool = false
    ) {
        let size = 1.07
        let p = moved(-124 * size, -124 * size, scale: size)
        let body = p.moved(0, seated ? 20 : 0)
        body.shellPattern()
        if worn.contains(.backpack) { body.moved(57, 116, scale: 0.92, angle: -12).bag() }
        for side in [-1.0, 1.0] {
            let dx = side * step * 14
            let dy = -max(0, lift * side) * 13 + abs(lift) * 3 + side * wiggle * 6
            var leg = p.moved(121, 0)
            leg.g.scaleBy(x: side, y: 1)
            leg.leg(dx: dx * side, dy: dy, sitting: seated)
        }
        body.chest()
        let right = body.moved(168, 91, angle: step * 24 + wiggle * 18 - wave * 67)
        right.moved(-168, -91).farArm()
        let left = body.moved(77, 80, angle: -step * 23 - wiggle * 14)
        left.moved(-77, -80).nearArm()
        let head = body.moved(112, 80 + breath * 1.8, angle: wave * -6 + step * 2).moved(-112, -80)
        head.profile(mood: mood, blink: blinking, bite: bite)
        if worn.contains(.scarf) { body.moved(128, 92, scale: 0.82, angle: 9).scarf() }
        if worn.contains(.cap) {
            var cap = head.moved(146, 41, scale: 0.60, angle: -1)
            cap.g.scaleBy(x: -1, y: 1)
            cap.cap()
        }
    }

    private func shellPattern() {
        let shellColor = Color(0x30232A)
        shape(pt(128, 43), shellColor, 4.6, ink) { s in
            s.c(78, 28, 36, 64, 38, 114)
            s.c(39, 154, 65, 182, 99, 184)
            s.l(126, 122)
        }
        for i in 0..<6 {
            let a = Double(i) * 23 - 62
            let tile = moved(119, 112, angle: a).moved(-66, 0)
            tile.polygon(
                [pt(-4, 0), pt(2, -11), pt(11, -12), pt(14, -2), pt(7, 11), pt(0, 9)], Color(0xC0283B), 2, ink)
            tile.curve(ink, 1.8, pt(1, 5), pt(7, -6), pt(9, 1))
        }
        shape(pt(128, 42), honey, 4, ink) { s in
            s.c(83, 27, 41, 131, 70, 174)
            s.l(92, 177)
            s.l(123, 78)
            s.l(135, 47)
        }
    }

    private func leg(dx: CGFloat, dy: CGFloat, sitting: Bool) {
        if sitting {
            shape(pt(20, 178), caramel, 4, ink) { v in
                v.q(39, 162, 65, 177)
                v.q(83, 184, 73, 201)
                v.q(58, 219, 21, 200)
            }
            oval(54, 191, 26, 22, caramel, 4, ink)
            oval(54, 194, 18, 13, Color(0x824632))
            for i in -1...1 {
                let toe = moved(54 + CGFloat(i * 13), i == 0 ? 173 : 177)
                toe.shape(pt(-6, 4), honey, 2.4, ink) { v in
                    v.q(0, -12, 6, 4)
                    v.q(0, 7, -6, 4)
                }
            }
            return
        }
        let hip: CGFloat = 149
        let x: CGFloat = 49 + dx
        let y = 208 + dy
        shape(pt(9, hip + 16), caramel, 4, ink) { s in
            s.q(34, hip - 14, 53, hip + 4)
            s.c(61, hip + 14, x + 23, y - 31, x + 21, y - 20)
            s.c(x + 32, y - 11, x + 35, y + 1, x + 25, y + 3)
            s.q(x + 8, y + 6, x - 16, y + 4)
            s.q(x - 27, y + 3, x - 20, y - 8)
            s.l(6, hip + 23)
        }
        shape(pt(22, hip + 20), ink) { s in
            s.l(43, hip + 24)
            s.l(34, hip + 25)
            s.l(x - 7, y - 14)
            s.q(x - 12, y - 17, x - 18, y - 9)
        }
        curve(honey, 2.5, pt(x + 11, y - 29), pt(x + 21, y - 23), pt(x + 17, y - 17))
        for toe in 0..<3 {
            let claw = moved(x - 4 + CGFloat(toe) * 11, y + 2 - (toe == 1 ? 1 : 0))
            claw.shape(pt(-6, 1), honey, 2.2, ink) { v in
                v.q(-2, -12, 6, 0)
                v.q(2, -1, -6, 1)
            }
        }
    }

    private func chest() {
        shape(pt(84, 78), caramel, 4, ink) { s in
            s.q(111, 48, 163, 83)
            s.c(184, 96, 187, 127, 175, 150)
            s.c(159, 187, 116, 195, 87, 168)
            s.c(67, 149, 65, 102, 84, 78)
        }
        let gold = Color(0xEDBD6B)
        shape(pt(103, 87), gold, 3.5, ink) { s in
            s.q(131, 75, 162, 93)
            s.c(175, 110, 174, 148, 151, 166)
            s.c(132, 181, 108, 177, 96, 158)
            s.c(83, 137, 85, 105, 103, 87)
        }
        let seam = Color(0x955527)
        curve(seam, 2.5, pt(139, 91), pt(147, 140), pt(127, 172))
        curve(seam, 2.5, pt(95, 111), pt(133, 127), pt(166, 116))
        curve(seam, 2.5, pt(94, 138), pt(127, 158), pt(160, 142))
        curve(Color(0xFFDC83), 4, pt(105, 102), pt(102, 111))
    }

    private func nearArm() {
        shape(pt(96, 84), caramel, 4.2, ink) { s in
            s.c(87, 63, 61, 65, 44, 78)
            s.c(27, 91, 35, 113, 50, 123)
            s.q(57, 129, 64, 131)
            s.c(67, 138, 72, 143, 79, 140)
            s.q(85, 141, 88, 136)
            s.q(96, 133, 91, 123)
            s.q(91, 114, 80, 111)
            s.q(82, 96, 96, 93)
        }
        shape(pt(53, 88), ink) { s in
            s.q(72, 92, 77, 112)
            s.l(81, 103)
            s.l(78, 91)
            s.l(74, 98)
            s.q(68, 89, 53, 88)
        }
        curve(honey, 2.6, pt(62, 94), pt(71, 98), pt(75, 111))
        curve(ink, 2.6, pt(36, 100), pt(40, 104), pt(46, 104))
        curve(ink, 2.6, pt(40, 111), pt(44, 114), pt(50, 114))
        curve(ink, 2.5, pt(74, 132), pt(76, 136), pt(79, 138))
        curve(ink, 2.5, pt(81, 129), pt(83, 134), pt(87, 136))
        curve(ink, 2.6, pt(84, 120), pt(82, 127), pt(90, 127))
    }

    private func farArm() {
        shape(pt(161, 84), caramel, 4.2, ink) { s in
            s.c(176, 80, 196, 90, 206, 102)
            s.c(217, 115, 208, 139, 187, 145)
            s.q(179, 148, 175, 140)
            s.q(170, 136, 175, 128)
            s.q(173, 119, 185, 120)
            s.q(194, 106, 171, 104)
        }
        curve(ink, 3, pt(182, 109), pt(192, 106), pt(197, 113))
        curve(honey, 2.6, pt(194, 98), pt(207, 107), pt(206, 117))
        curve(ink, 2.4, pt(177, 137), pt(180, 134))
        curve(ink, 2.4, pt(182, 139), pt(184, 144))
        curve(ink, 2.4, pt(188, 137), pt(191, 141))
    }

    private func profile(mood: Mood, blink: Bool, bite: CGFloat) {
        shape(pt(88, 77), caramel, 4.4, ink) { s in
            s.c(104, 54, 125, 33, 149, 33)
            s.c(161, 33, 167, 38, 176, 41)
            s.c(191, 45, 198, 50, 197, 61)
            s.c(196, 71, 191, 78, 183, 75)
            s.q(179, 82, 174, 86)
            s.c(164, 96 + bite * 3, 144, 97 + bite * 3, 133, 86)
            s.q(124, 89, 111, 85)
            s.q(96, 78, 88, 86)
        }
        shape(pt(141, 61), ink) { s in
            s.q(153, 72, 184, 74)
            s.q(180, 82, 173, 86)
            s.c(160, 92 + bite * 5, 145, 84, 141, 61)
        }
        if mood == .happy || bite > 0 {
            shape(pt(148, 73), scarlet) { s in
                s.q(157, 70, 164, 81)
                s.l(174, 82)
                s.q(157, 90 + bite * 3, 148, 73)
            }
        } else {
            curve(scarlet, 3, pt(151, 76), pt(157, 82), pt(166, 83))
        }
        curve(ink, 2.4, pt(137, 63), pt(141, 60), pt(147, 62))
        if blink || mood == .sleepy {
            curve(ink, 3, pt(143, 51), pt(151, 59), pt(159, 54))
        } else {
            shape(pt(142, 48), .white, 2, ink) { s in
                s.q(151, 49, 161, 53)
                s.c(158, 63, 143, 62, 142, 48)
            }
            oval(152, 54.5, 4.1, 4.1, ink)
            oval(153, 53, 1.3, 1.3, .white)
            curve(ink, 2.7, pt(138, 49), pt(143, 46), pt(160, 53))
            curve(honey, 2, pt(149, 47), pt(158, 52), pt(164, 49))
        }
        oval(180, 56, 1.2, 1.6, ink)
        oval(186, 57, 1.1, 1.5, ink)
        curve(honey, 2.5, pt(102, 73), pt(109, 62), pt(120, 62))
        shape(pt(120, 82), ink) { s in
            s.l(119, 74)
            s.l(128, 85)
            s.l(129, 78)
            s.l(136, 88)
            s.q(124, 94, 111, 85)
        }
    }

    func cap() {
        shape(pt(-43, 0), Color(0xF23B36), 4.5) { s in
            s.c(-44, -48, 39, -49, 43, 0)
            s.q(0, 10, -43, 0)
        }
        curve(Color(0xB93636), 2.5, pt(0, -34), pt(-22, -26), pt(-19, -1))
        oval(-1, -35, 6, 3, honey, 3)
        moved(-24, 1, angle: -5).oval(0, 0, 45, 8, Color(0xD6453B), 4)
        shine(13, -15, 9, honey)
    }

    func scarf() {
        moved(33, 8, angle: -23).box(-9, -7, 21, 44, 5, Color(0xE04834), 4)
        shape(pt(-48, -7), Color(0xFF6447), 4) { s in
            s.q(0, 5, 49, -10)
            s.q(56, 5, 46, 10)
            s.q(0, 26, -46, 9)
            s.q(-55, 1, -48, -7)
        }
        curve(honey, 4, pt(-43, 2), pt(-4, 14), pt(43, 3))
    }

    func bag() {
        box(-13, -43, 26, 23, 9, honey, 4)
        box(-30, -34, 60, 71, 14, Color(0xE78B3B), 5)
        box(-29, -32, 57, 30, 10, honey, 4)
        box(-19, 7, 38, 21, 6, Color(0xFFD379), 3)
        box(-5, -11, 10, 15, 3, Color(0xA65539), 3)
    }

    func luckyShine(_ amount: CGFloat, turn: Double) {
        oval(0, 0, 15 * amount, 13 * amount, honey.opacity(0.45))
        oval(-1, -2, 7 * amount, 5 * amount, .white.opacity(0.8))
        let stars: [(CGFloat, CGFloat, CGFloat)] = [(30, -20, 13), (33, 13, 9), (4, -34, 10), (-22, -27, 7)]
        for (x, y, radius) in stars {
            moved(x * (0.6 + 0.4 * amount), y * (0.6 + 0.4 * amount), angle: turn).shine(0, 0, radius * amount, honey)
        }
    }

    // Every fruit fills about the same 64-unit square, so they swap without moving.
    func fruit(_ kind: Fruit) {
        switch kind {
        case .blueberry: blueberry()
        case .peach: peach()
        case .strawberry: strawberry()
        case .watermelon: watermelon()
        }
    }

    private func blueberry() {
        moved(20, -24, angle: 58).oval(0, 0, 7, 14, Color(0x6CC472), 3)
        oval(0, 3, 30, 29, Color(0x5B7BD5), 4)
        curve(Color(0xA9BFF5), 5, pt(-19, 7), pt(-19, 17), pt(-10, 22))
        let crown = moved(0, -8)
        crown.shape(pt(0, -13), Color(0x34498F), 3) { s in
            for i in 1..<10 {
                let angle = Double(i) * .pi / 5
                let radius: CGFloat = i % 2 == 0 ? 13 : 7
                s.l(sin(angle) * radius, -cos(angle) * radius)
            }
        }
    }

    private func peach() {
        shape(pt(0, -18), Color(0xFFA978), 4) { s in
            s.c(-14, -31, -33, -19, -31, 4)
            s.c(-30, 22, -13, 31, 0, 33)
            s.c(13, 31, 30, 22, 31, 4)
            s.c(33, -19, 14, -31, 0, -18)
        }
        oval(16, 7, 9, 12, Color(0xFF7F6B).opacity(0.6))
        curve(Color(0xC95F4B), 3, pt(0, -17), pt(-11, 0), pt(-3, 17))
        curve(Color(0xFFD9B8), 4.5, pt(-22, 2), pt(-22, -10), pt(-14, -14))
        curve(.pine, 4, pt(0, -18), pt(0, -26), pt(3, -31))
        moved(14, -26, angle: 68).oval(0, 0, 6, 13, Color(0x6CC472), 3)
    }

    private func watermelon() {
        let slice = moved(0, -3, angle: -10)
        slice.shape(pt(-33, -13), Color(0x55B36A), 4) { s in
            s.c(-31, 38, 31, 38, 33, -13)
        }
        slice.shape(pt(-26, -11), Color(0xE9F7C8)) { s in
            s.c(-24, 29, 24, 29, 26, -11)
        }
        slice.shape(pt(-22, -11), Color(0xFF665E)) { s in
            s.c(-20, 22, 20, 22, 22, -11)
        }
        for (x, y) in [(-11, -3), (0, 6), (11, -3)] as [(CGFloat, CGFloat)] {
            slice.oval(x, y, 2.4, 3.6, .pine)
        }
    }

    private func strawberry() {
        shape(pt(-29, -9), Color(0xFF665E), 4) { s in
            s.c(-32, -33, 30, -34, 30, -9)
            s.c(27, 12, 10, 33, 0, 33)
            s.c(-13, 32, -28, 9, -29, -9)
        }
        for i in -1...1 {
            moved(0, -21, angle: Double(i * 68)).oval(0, -7, 6, 12, Color(0x6CC472), 3)
        }
        for i in -1...1 { oval(CGFloat(i * 14), -4, 2.4, 3.5, honey) }
        oval(-7, 11, 2.4, 3.5, honey)
        oval(7, 11, 2.4, 3.5, honey)
    }
}
