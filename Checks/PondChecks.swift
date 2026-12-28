import CoreGraphics
import Foundation

@main struct PondChecks {
    static func main() {
        let t = Date(timeIntervalSince1970: 1_800_000_000)
        let demo = DemoClock(start: t)
        precondition(demo.day(at: t + 59) == 1 && demo.day(at: t + 60) == 2)
        precondition(demo.secondsLeft(at: t + 120) == 60)
        precondition(demo.hour(at: t + 60) == 7 && demo.hour(at: t + 30) == 19)

        var pet = Pond(lastDate: t)
        precondition(pet.mood == .calm && pet.feed() == .strawberry && pet.feed() == nil)
        pet.toggle(.cap)
        precondition(pet.worn.isEmpty)
        for item in Accessory.allCases {
            precondition(pet.nextItem == item)
            pet.record(.walk)
            if item == .cap {
                precondition(pet.wardrobe.contains(.cap) && !pet.worn.contains(.cap))
                pet.toggle(.cap)
            }
            precondition(pet.worn.contains(item))
        }
        pet.record(.walk)
        pet.toggle(.cap)
        precondition(pet.wardrobe.count == 3 && pet.worn.count == 2 && pet.today.count == 1)
        pet.record(.rest)
        precondition(pet.sleeping && pet.mood == .sleepy)
        pet.record(.water)
        precondition(!pet.sleeping && pet.mood == .happy)

        let suite = "PondTests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        for round in 1...5 {
            let end = t + Double(round * 2000)
            pet.focusEnd = end
            pet.save(to: defaults)
            pet = .load(from: defaults, now: t)
            precondition(!pet.completeFocus(at: end - 1))
            precondition(pet.completeFocus(at: end))
            precondition(!pet.completeFocus(at: end + 1))
            precondition(pet.berries == round)
            precondition(pet.breakEnd == end + (round == 4 ? 900 : 300))
            pet.breakEnd = nil
        }
        // One of each fruit per cycle, with the watermelon on the long break. The newest is eaten first.
        let earned: [Fruit] = [.blueberry, .peach, .strawberry, .watermelon, .blueberry]
        precondition(pet.basket == earned && pet.nextReward == .peach)
        var hungry = pet
        for fruit in earned.reversed() { precondition(hungry.feed() == fruit) }
        precondition(hungry.feed() == nil && hungry.berries == 0)
        // Saves from before there were other fruits keep their strawberries.
        var old = try! JSONSerialization.jsonObject(with: JSONEncoder().encode(pet)) as! [String: Any]
        old["basket"] = nil
        old["berries"] = 2
        defaults.set(try! JSONSerialization.data(withJSONObject: old), forKey: Pond.saveKey)
        var kept = Pond.load(from: defaults, now: t)
        precondition(kept.berries == 2 && kept.wardrobe.count == 3 && kept.nextSnack == .strawberry)
        kept.record(.focus)
        precondition(kept.feed() == .peach && kept.feed() == .strawberry && kept.feed() == .strawberry)
        precondition(kept.feed() == nil)
        precondition(pet.rounds == 1 && pet.today.count == 4)
        pet.advance(days: 3)
        precondition(pet.today.isEmpty && pet.berries == 5 && pet.mood == .sleepy)
        precondition(pet.wardrobe.count == 3)
        pet.focusEnd = t + 10
        precondition(pet.completeFocus(at: t + 100, demo: true) && pet.breakEnd == t + 13)
        pet.save(to: defaults)
        precondition(Pond.load(from: defaults, now: t) == pet)
        defaults.set(Data([1, 2]), forKey: Pond.saveKey)
        precondition(Pond.load(from: defaults, now: t) == Pond(lastDate: t))
        // Verify both edges and a second display with a negative origin.
        let display = CGRect(x: -1440, y: 42, width: 1440, height: 850)
        let seat = CGPoint(x: -1440, y: 42)
        for origin in [seat, CGPoint(x: -126, y: 766), CGPoint(x: -800, y: 438)] {
            let frame = CGRect(origin: origin, size: CGSize(width: 126, height: 126))
            for distance in [-235.0, 160.0] {
                let walk = Stroll(
                    frame: frame, visible: display, seat: origin, horizontal: distance, vertical: -34)!
                precondition(walk.sample(after: -1).origin == origin)
                precondition(walk.sample(after: walk.duration + 1).origin == walk.end)
                precondition(walk.facesLeft == (walk.end.x < origin.x))
                var phase: CGFloat = 0
                for i in 0...100 {
                    let point = walk.sample(after: walk.duration * Double(i) / 100)
                    precondition(display.contains(CGRect(origin: point.origin, size: frame.size)))
                    precondition(point.phase >= phase)
                    phase = point.phase
                }
            }
        }
        // Feed the pointer 1/60 second apart and count how often rubbing is recognized.
        func rubs(_ points: [CGPoint], gap: Double = 1.0 / 60) -> Int {
            var rub = Rub()
            return points.enumerated().filter {
                rub.move(to: $1, spot: .zero, radius: 18, at: 100 + Double($0) * gap)
            }.count
        }
        let across = stride(from: -60.0, through: 60, by: 4).map { CGPoint(x: $0, y: 2) }
        let back = Array(across.reversed())
        precondition(rubs(across) == 0 && rubs(across + back) == 0)
        precondition(rubs(across + back + across + back + across) == 1)
        let small = (0..<60).map { CGPoint(x: 8 * sin(Double($0) / 3), y: 0) }
        precondition(rubs(small) >= 1 && rubs(small, gap: 1) == 0)
        let circles = (0..<90).map { CGPoint(x: 10 * cos(Double($0) / 5), y: 10 * sin(Double($0) / 5)) }
        precondition(rubs(circles) >= 1)
        precondition(rubs(small.map { CGPoint(x: $0.x + 40, y: 0) }) == 0)
        let jitter = (0..<200).map { CGPoint(x: $0 % 2, y: 0) }
        precondition(rubs(jitter) == 0)
        print("Pond, stroll and rub checks passed")
    }
}
