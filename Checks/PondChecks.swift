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
        precondition(pet.mood == .calm && pet.feed() && !pet.feed())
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
        print("Pond and stroll checks passed")
    }
}
