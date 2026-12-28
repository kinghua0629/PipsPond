import Foundation

enum Habit: String, CaseIterable, Codable {
    case water = "Drink water"
    case focus = "Study session"
    case walk = "Take a walk"
    case rest = "Rest"

    var hint: String {
        switch self {
        case .water: "Send Pip for a swim"
        case .focus: "Earn some fruit"
        case .walk: "Unlock an accessory"
        case .rest: "Tuck Pip in"
        }
    }
}

enum Accessory: String, CaseIterable, Codable {
    case cap = "Cap"
    case scarf = "Scarf"
    case backpack = "Backpack"
}

/// In the order a focus cycle earns them, so the watermelon comes with the long break.
enum Fruit: String, CaseIterable, Codable {
    case blueberry, peach, strawberry, watermelon

    var thanks: String {
        switch self {
        case .blueberry: "Tiny, but so sweet!"
        case .peach: "Soft and juicy. Thank you!"
        case .strawberry: "Mmm, my favorite!"
        case .watermelon: "So fresh and crunchy!"
        }
    }
}

enum Mood { case calm, happy, sleepy }

struct Pond: Codable, Equatable {
    var day = 1
    var lastDate: Date
    var today: Set<Habit> = []
    /// How much fruit is left, of any kind.
    var berries = 1
    /// Earned fruit, newest last. Any fruit counted in `berries` but not listed here is a
    /// strawberry, which covers the first one and saves from before there were other kinds.
    var basket: [Fruit]?
    var wardrobe: Set<Accessory> = []
    var worn: Set<Accessory> = []
    var sleeping = false
    var focusEnd: Date?

    var breakEnd: Date?
    var rounds = 0

    // A cycle ends with a longer break. A late wake-up must never grant extra fruit.
    mutating func completeFocus(at now: Date, demo: Bool = false) -> Bool {
        guard let end = focusEnd, now >= end else { return false }
        focusEnd = nil
        record(.focus)
        rounds = rounds % 4 + 1
        let duration: TimeInterval = demo ? (rounds == 4 ? 6 : 3) : (rounds == 4 ? 900 : 300)
        breakEnd = end.addingTimeInterval(duration)
        return true
    }

    var mood: Mood {
        if sleeping || (day > 1 && today.isEmpty) { return .sleepy }
        return today.isEmpty ? .calm : .happy
    }

    var nextItem: Accessory? {
        Accessory.allCases.first { !wardrobe.contains($0) }
    }

    /// What the next completed focus session earns.
    var nextReward: Fruit { Fruit.allCases[rounds % Fruit.allCases.count] }

    /// What Pip eats next. The newest fruit goes first.
    var nextSnack: Fruit? { berries > 0 ? basket?.last ?? .strawberry : nil }

    mutating func advance(days: Int) {
        guard days > 0 else { return }
        day += days
        today.removeAll()
        sleeping = false
    }

    // Compare calendar days, so daylight saving changes don't alter the daily reset.
    mutating func refresh(at now: Date, calendar: Calendar = .current) {
        let elapsed =
            calendar.dateComponents(
                [.day], from: calendar.startOfDay(for: lastDate),
                to: calendar.startOfDay(for: now)
            ).day ?? 0
        guard elapsed > 0 else { return }
        advance(days: elapsed)
        lastDate = now
    }

    @discardableResult
    mutating func record(_ habit: Habit) -> String {
        today.insert(habit)
        sleeping = habit == .rest
        switch habit {
        case .water:
            return "A splash for every sip!"
        case .focus:
            let fruit = nextReward
            berries += 1
            basket = (basket ?? []) + [fruit]
            return "You earned a \(fruit.rawValue)!"
        case .walk:
            if let item = nextItem {
                wardrobe.insert(item)
                if item == .cap { return "A cap is ready in the wardrobe." }
                worn.insert(item)
                return "New \(item.rawValue.lowercased())! How do I look?"
            }
            return "I love a little fresh air."
        case .rest:
            return "Let’s rest for a bit…"
        }
    }

    @discardableResult
    mutating func feed() -> Fruit? {
        guard let fruit = nextSnack else { return nil }
        berries -= 1
        _ = basket?.popLast()
        sleeping = false
        return fruit
    }

    mutating func toggle(_ item: Accessory) {
        guard wardrobe.contains(item) else { return }
        if !worn.insert(item).inserted { worn.remove(item) }
    }

    static let saveKey = "pond.v1"

    static func load(from defaults: UserDefaults = .standard, now: Date = .now) -> Pond {
        guard let data = defaults.data(forKey: saveKey),
            var pond = try? JSONDecoder().decode(Self.self, from: data)
        else { return Pond(lastDate: now) }
        pond.refresh(at: now)
        return pond
    }

    func save(to defaults: UserDefaults = .standard) {
        if let data = try? JSONEncoder().encode(self) { defaults.set(data, forKey: Self.saveKey) }
    }
}

struct DemoClock {
    let start: Date
    func elapsed(at now: Date) -> TimeInterval { max(0, now.timeIntervalSince(start)) }
    func day(at now: Date) -> Int { 1 + Int(elapsed(at: now) / 60) }
    func secondsLeft(at now: Date) -> Int { 60 - Int(elapsed(at: now)) % 60 }
    func hour(at now: Date) -> Double {
        (7 + elapsed(at: now) * 24 / 60).truncatingRemainder(dividingBy: 24)
    }
}
