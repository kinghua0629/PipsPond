import Foundation
import FoundationModels
import Observation
import SwiftUI

enum BreakNote {
    static let lines = [
        "A little stretch before the next page?",
        "Let’s look away from the screen for a moment.",
        "Time for a sip of water and a slow breath.",
        "Let’s rest our eyes by the pond.",
    ]

    static var available: Bool {
        if #available(macOS 26, *) {
            return SystemLanguageModel.default.availability == .available
        }
        return false
    }

    static func generate() async -> String? {
        guard #available(macOS 26, *), available else { return nil }
        do {
            let session = LanguageModelSession(
                model: SystemLanguageModel.default,
                instructions:
                    "You are Pip, a gentle pet turtle. Write only one friendly English sentence, under 12 words. No emoji, quotes, or markdown."
            )
            let reply = try await session.respond(
                to:
                    "A student just finished studying. Invite them to pause for a relaxing break. Suggest one small action."
            )
            let line = reply.content.trimmingCharacters(in: .whitespacesAndNewlines)
            guard (8...68).contains(line.count), !line.contains("\n") else { return nil }
            return line
        } catch { return nil }
    }
}

@MainActor @Observable
final class Companion {
    private(set) var pond: Pond
    private(set) var demo: DemoClock?
    private(set) var now = Date.now
    private(set) var message: String?
    private(set) var trick: Trick?
    private(set) var snack = Fruit.strawberry
    private(set) var progress: CGFloat = 0
    private(set) var generated = false
    @ObservationIgnored private var animation: Task<Void, Never>?
    @ObservationIgnored private var dismissMessage: Task<Void, Never>?
    @ObservationIgnored private var generation: Task<Void, Never>?
    @ObservationIgnored private var preparedNote: String?
    @ObservationIgnored private var timer: Timer?
    @ObservationIgnored private var savedPond: Pond?
    @ObservationIgnored var didUpdate: (() -> Void)?

    init() {
        pond = .load()
        pond.save()
        if pond.focusEnd != nil { prepareNote() }
        reschedule()
    }

    var light: Light {
        Light(hour: demo?.hour(at: now) ?? Double(Calendar.current.component(.hour, from: now)))
    }

    var onBreak: Bool { pond.breakEnd != nil }
    var remaining: String? {
        guard let end = pond.focusEnd ?? pond.breakEnd else { return nil }
        let seconds = max(0, Int(ceil(end.timeIntervalSince(now))))
        return String(format: "%02d:%02d", seconds / 60, seconds % 60)
    }

    var greeting: String {
        if let message { return message }
        if pond.sleeping { return "A quiet moment together…" }
        if onBreak { return "Take a little time for yourself." }
        if remaining != nil { return "I’ll keep you company." }
        if pond.mood == .sleepy { return "Good to see you again." }
        if pond.today.count == Habit.allCases.count { return "Thanks for taking care of us!" }
        return "How’s your day going?"
    }

    private func reschedule() {
        timer?.invalidate()
        let timer = Timer(timeInterval: demo != nil || remaining != nil ? 1 : 30, repeats: true) {
            [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
        timer.tolerance = 0.1
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    func tick() {
        now = .now
        let before = pond
        if let demo {
            pond.advance(days: demo.day(at: now) - pond.day)
        } else {
            pond.refresh(at: now)
        }
        if pond.completeFocus(at: now, demo: demo != nil) {
            let note = preparedNote ?? BreakNote.lines.randomElement()!
            say(note, seconds: demo == nil ? 16 : 4, generated: preparedNote != nil)
            perform(.wave)
            generation?.cancel()
            reschedule()
        }
        if let end = pond.breakEnd, now >= end {
            pond.breakEnd = nil
            if before.focusEnd == nil && (demo == nil || message == nil) {
                say("Break’s over. Ready when you are!", seconds: 10)
            }
            reschedule()
        }
        if pond != before { commit() } else if remaining != nil { didUpdate?() }
    }

    private func commit() {
        if demo == nil { pond.save() }
        didUpdate?()
    }

    func setDemo(_ enabled: Bool) {
        guard enabled != (demo != nil) else { return }
        animation?.cancel()
        generation?.cancel()
        dismissMessage?.cancel()
        generated = false
        preparedNote = nil
        trick = nil
        progress = 0
        message = nil
        now = .now
        if enabled {
            savedPond = pond
            demo = DemoClock(start: now)
            pond = Pond(lastDate: now)
        } else {
            demo = nil
            pond = savedPond ?? .load()
            savedPond = nil
            tick()
            if pond.focusEnd != nil { prepareNote() }
        }
        reschedule()
        commit()
    }

    private func prepareNote() {
        generation?.cancel()
        preparedNote = nil
        generation = Task { [weak self] in
            let note = await BreakNote.generate()
            guard !Task.isCancelled else { return }
            self?.preparedNote = note
        }
    }

    func record(_ habit: Habit) {
        tick()
        if habit == .focus {
            guard remaining == nil else { return }
            pond.focusEnd = now.addingTimeInterval(demo == nil ? 1500 : 10)
            pond.sleeping = false
            prepareNote()
            say("Let’s focus together.", seconds: 2)
            perform(nil)
            reschedule()
        } else {
            say(pond.record(habit))
            perform(habit == .water ? .swim : habit == .rest ? nil : .wave)
        }
        commit()
    }

    func skipBreak() {
        pond.breakEnd = nil
        say("Ready when you are.")
        reschedule()
        commit()
    }

    func cancelFocus() {
        pond.focusEnd = nil
        generation?.cancel()
        say("We can try again anytime.")
        reschedule()
        commit()
    }

    func feed() {
        tick()
        if let fruit = pond.feed() {
            snack = fruit
            say(fruit.thanks)
            perform(.snack)
            commit()
        } else {
            say("Finish a focus session for a \(pond.nextReward.rawValue).")
        }
    }

    func dress(_ item: Accessory) {
        guard pond.wardrobe.contains(item) else { return }
        pond.toggle(item)
        pond.sleeping = false
        perform(.wave)
        commit()
    }

    static let luckyLines = [
        "Good luck today!",
        "A little luck for you.",
        "Good luck! I’m rooting for you.",
    ]

    /// Rubbing the nose is only for luck. It never counts as a habit.
    func rubNose() {
        guard trick != .luck else { return }
        if pond.sleeping {
            say("Zzz… find me after my nap.")
        } else {
            say(pond.focusEnd == nil ? Self.luckyLines.randomElement()! : "Good luck with this one!")
            perform(.luck)
        }
        didUpdate?()
    }

    func wake() {
        pond.sleeping = false
        say("Hello again!")
        perform(.wave)
        commit()
    }

    private func say(_ line: String, seconds: Int = 4, generated: Bool = false) {
        dismissMessage?.cancel()
        self.generated = generated
        message = line
        dismissMessage = Task {
            try? await Task.sleep(for: .seconds(seconds))
            guard !Task.isCancelled else { return }
            self.message = nil
            self.generated = false
            self.didUpdate?()
        }
    }

    private func perform(_ action: Trick?) {
        animation?.cancel()
        trick = action
        progress = 0
        guard let action else { return }
        animation = Task {
            let frames = action == .swim ? 66 : action == .luck ? 44 : 28
            for i in 1...frames {
                try? await Task.sleep(for: .milliseconds(40))
                guard !Task.isCancelled else { return }
                progress = CGFloat(i) / CGFloat(frames)
            }
            trick = nil
            progress = 0
        }
    }
}
