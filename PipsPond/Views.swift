import SwiftUI

struct Welcome: View {
    let start: (Bool) -> Void

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                Campus(light: .day)
                Pip(worn: [.scarf]).frame(width: 198, height: 198).offset(y: 33)
            }.frame(width: 420, height: 294)
            VStack(spacing: 12) {
                Text("Welcome to Pip’s Pond").font(.system(size: 28, weight: .heavy, design: .rounded))
                Text("Meet Pip, your desktop terrapin. Small breaks for you bring the pond to life.")
                    .font(.system(size: 15, weight: .medium, design: .rounded))
                    .foregroundStyle(Color.muted).lineSpacing(3).multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 18) {
                    Label("Drag to move", systemImage: "hand.draw.fill")
                    Label("Click to open", systemImage: "cursorarrow.click.2")
                }.font(.system(size: 13, weight: .semibold, design: .rounded)).padding(.vertical, 3)
                VStack(spacing: 10) {
                    Button {
                        start(false)
                    } label: {
                        HStack {
                            Text("Bring Pip to my desktop")
                            Image(systemName: "arrow.right")
                        }.font(.system(size: 16, weight: .bold, design: .rounded))
                            .frame(maxWidth: .infinity, minHeight: 32)
                    }.glassButton(primary: true)
                    Button {
                        start(true)
                    } label: {
                        Label("Try a one-minute day", systemImage: "play.fill")
                            .font(.system(size: 14, weight: .semibold, design: .rounded))
                            .frame(maxWidth: .infinity, minHeight: 30)
                    }.glassButton()
                }.controlSize(.large).glassGroup()
                Text("Use the turtle in your menu bar to hide or quit Pip.")
                    .font(.system(size: 12, weight: .medium, design: .rounded)).foregroundStyle(Color.pine)
            }.padding(.horizontal, 28).padding(.vertical, 20).background(WaterLight())
        }
        .frame(width: 420)
        .foregroundStyle(Color.pine).background(Color.paper)
        .preferredColorScheme(.light)
    }
}

@MainActor @Observable
final class DesktopGait {
    var phase: CGFloat?
    var facesLeft = false
    // A hidden window keeps its views, and they would go on animating.
    var petVisible = true
    var pondVisible = true
}

struct PetView: View {
    let model: Companion
    var gait: DesktopGait?
    var visible = true
    @Environment(\.accessibilityReduceMotion) var reduce

    var body: some View {
        let focus = model.pond.focusEnd != nil
        let swimming = model.trick == .swim
        let phase = reduce ? 0 : model.progress * .pi * 2
        Pip(
            mood: model.trick != nil ? .happy : model.pond.mood, asleep: model.pond.sleeping,
            worn: model.pond.worn, trick: model.trick, snack: model.snack, progress: model.progress,
            seated: focus, restingFrame: focus || gait?.pondVisible == true, stridePhase: gait?.phase,
            visible: visible && gait?.petVisible != false
        )
        .scaleEffect(x: gait?.facesLeft == true ? -1 : 1, y: 1)
        .offset(x: swimming ? sin(phase) * 9 : 0, y: swimming ? sin(phase * 2) * 4 : 0)
        .shadow(color: .black.opacity(0.12), radius: 2, y: 2)
    }
}

struct PondPanel: View {
    let model: Companion
    var gait: DesktopGait?
    @State private var closet = false
    @State private var confirmStop = false
    @Environment(\.accessibilityReduceMotion) var reduce

    var body: some View {
        VStack(spacing: 0) {
            landscape
            VStack(spacing: 14) {
                Text(model.greeting)
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .multilineTextAlignment(.center)
                    .frame(height: 40)
                    .accessibilityAddTraits(.isHeader)
                    .help(model.generated ? "Generated on this Mac with Apple Intelligence" : "")
                if closet { wardrobe } else { habits }
                HStack(spacing: 10) {
                    let fruit = model.pond.nextSnack ?? model.pond.nextReward
                    Button {
                        model.feed()
                    } label: {
                        HStack(spacing: 7) {
                            Canvas { context, _ in Pen(g: context).moved(12, 12, scale: 0.32).fruit(fruit) }
                                .frame(width: 24, height: 24)
                            Text("Feed")
                            Text("\(model.pond.berries)").monospacedDigit().font(
                                .system(size: 13, weight: .bold)
                            )
                            .padding(.horizontal, 7).padding(.vertical, 2).background(
                                .white.opacity(0.25), in: Capsule())
                        }.frame(maxWidth: .infinity, minHeight: 30)
                    }.glassButton(primary: true).help(
                        "Give Pip a \(fruit.rawValue). Finish a focus session to earn more fruit.")
                    Button {
                        closet.toggle()
                    } label: {
                        Label(
                            closet ? "Back to pond" : "Dress up",
                            systemImage: closet ? "arrow.left" : "tshirt.fill"
                        )
                        .lineLimit(1).minimumScaleFactor(0.85)
                        .frame(maxWidth: .infinity, minHeight: 30)
                    }.glassButton()
                }.controlSize(.large).glassGroup().font(.system(size: 15, weight: .bold, design: .rounded))
            }.padding(.horizontal, 18).padding(.top, 6).padding(.bottom, 16)
            Divider()
            HStack {
                Toggle(
                    "Demo mode",
                    isOn: Binding(
                        get: { model.demo != nil },
                        set: {
                            model.setDemo($0)
                            closet = false
                        })
                )
                .toggleStyle(.switch).controlSize(.small).tint(Color(0x22755A))
                .help("One minute per day, ten seconds per focus. Your regular progress is kept separate.")
                Spacer()
                if let demo = model.demo {
                    Text("New day in \(demo.secondsLeft(at:model.now))s").monospacedDigit()
                } else {
                    Label("Saved on Mac", systemImage: "checkmark.circle")
                }
            }.font(.system(size: 13, weight: .semibold, design: .rounded)).foregroundStyle(Color.muted)
                .padding(.horizontal, 20).frame(height: 48)
        }
        .frame(width: 380).background(WaterLight()).foregroundStyle(Color.pine)
        .preferredColorScheme(.light)
    }

    private var landscape: some View {
        let swim = model.trick == .swim && !reduce
        let phase = model.progress * .pi * 2
        return ZStack(alignment: .top) {
            Campus(light: model.light)
            PetView(model: model, visible: gait?.pondVisible ?? true).frame(width: 174, height: 174)
                .offset(x: swim ? sin(phase) * 87 : 0, y: 79 + (swim ? (1 - cos(phase)) * 5 : 0))
                .accessibilityHidden(true)
            HStack {
                Label(
                    "Day \(model.pond.day)",
                    systemImage: model.light == .night ? "moon.stars.fill" : "sun.max.fill"
                )
                .padding(.vertical, 7).padding(.horizontal, 12).pondGlass(
                    Capsule(), tint: Color.white.opacity(0.50))
                Spacer()
                if model.pond.sleeping {
                    Button("Wake Pip") { model.wake() }.glassButton().controlSize(.large)
                } else if model.demo != nil {
                    Text("Demo").padding(.vertical, 7).padding(.horizontal, 12).pondGlass(
                        Capsule(), tint: Color.white.opacity(0.5))
                }
            }.font(.system(size: 14, weight: .bold, design: .rounded)).padding(14)
        }.frame(width: 380, height: 255).clipped()
    }

    private var habits: some View {
        VStack(spacing: 9) {
            HStack {
                Text("Today").font(.system(size: 17, weight: .heavy, design: .rounded))
                Spacer()
                if model.pond.rounds > 0 {
                    Text("Focus  \(model.pond.rounds)/4").font(
                        .system(size: 12, weight: .bold, design: .rounded)
                    ).foregroundStyle(Color.muted)
                    Divider().frame(height: 12)
                }
                Text("\(model.pond.today.count) of 4").font(
                    .system(size: 13, weight: .semibold, design: .rounded)
                )
                .foregroundStyle(Color.muted)
            }
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible())], spacing: 10) {
                ForEach(Habit.allCases, id: \.self) { habit in
                    Button {
                        if habit == .focus && model.onBreak {
                            model.skipBreak()
                        } else if habit == .focus && model.remaining != nil {
                            confirmStop = true
                        } else {
                            model.record(habit)
                        }
                    } label: {
                        HabitLabel(habit: habit, model: model)
                    }.buttonStyle(Press())
                        .help(
                            habit == .focus
                                ? "Focus for 25 minutes to earn a \(model.pond.nextReward.rawValue), then rest for 5. Every fourth break lasts 15 minutes. Demo uses seconds."
                                : habit.hint)
                }
            }.glassGroup()
        }.frame(height: 164)
            .onChange(of: model.pond.focusEnd) { _, end in
                if end == nil { confirmStop = false }
            }
            .alert("End this focus session?", isPresented: $confirmStop) {
                Button("Keep going", role: .cancel) {}
                Button("End session", role: .destructive) { model.cancelFocus() }
            } message: {
                Text("Only completed sessions earn fruit.")
            }
    }

    private var wardrobe: some View {
        VStack(spacing: 12) {
            Text("Pip’s wardrobe").font(.system(size: 17, weight: .heavy, design: .rounded))
            HStack {
                ForEach(Accessory.allCases, id: \.self) { item in
                    let locked = !model.pond.wardrobe.contains(item)
                    let on = model.pond.worn.contains(item)
                    Button {
                        model.dress(item)
                    } label: {
                        VStack(spacing: 3) {
                            Canvas { context, _ in
                                let pen = Pen(g: context).moved(33, 23, scale: 0.49)
                                switch item {
                                case .cap: pen.moved(5, 7).cap()
                                case .scarf: pen.moved(0, -8).scarf()
                                case .backpack: pen.bag()
                                }
                            }.frame(width: 66, height: 46).opacity(locked ? 0.56 : 1)
                            Label(
                                item.rawValue,
                                systemImage: locked ? "lock.fill" : on ? "checkmark.circle.fill" : "circle"
                            )
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                        }.frame(maxWidth: .infinity).frame(height: 86)
                            .pondGlass(
                                RoundedRectangle(cornerRadius: 23),
                                tint: on ? Color.green.opacity(0.28) : Color.white.opacity(0.25),
                                interactive: !locked)
                    }.disabled(locked).buttonStyle(Press())
                }
            }.glassGroup()
            Text(
                model.pond.nextItem == nil
                    ? "Mix and match your favorites." : "Each walk unlocks another accessory."
            )
            .font(.system(size: 13, weight: .medium, design: .rounded)).foregroundStyle(Color.muted)
        }.frame(height: 164)
    }
}

struct HabitLabel: View {
    let habit: Habit
    let model: Companion

    var style: (String, Int) {
        switch habit {
        case .water: ("drop.fill", 0x237DA9)
        case .focus: ("book.fill", 0xAD6136)
        case .walk: ("figure.walk", 0x418555)
        case .rest: ("moon.stars.fill", 0x7164A6)
        }
    }

    var body: some View {
        let running = habit == .focus && model.remaining != nil
        let done = model.pond.today.contains(habit)
        HStack(spacing: 9) {
            Image(systemName: style.0).font(.system(size: 22, weight: .medium)).frame(width: 26)
                .foregroundStyle(Color(style.1))
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 3) {
                    Text(
                        habit == .focus
                            ? (model.onBreak ? (model.pond.rounds == 4 ? "Long rest" : "Short rest") : "Focus")
                            : habit.rawValue
                    )
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    if done {
                        Image(systemName: "checkmark.circle.fill").font(.system(size: 12)).foregroundStyle(
                            Color(0x23795C))
                    }
                }
                Text(subtitle).font(.system(size: 12, weight: .medium, design: .rounded))
                    .monospacedDigit().opacity(0.85)
            }.lineLimit(1).minimumScaleFactor(0.82)
            Spacer(minLength: 0)
        }.padding(.horizontal, 10).frame(maxWidth: .infinity).frame(height: 62)
            .pondGlass(
                RoundedRectangle(cornerRadius: 23), tint: Color.white.opacity(0.28), interactive: true
            )
            .accessibilityElement(children: .combine)
            .accessibilityValue(running ? "In progress" : done ? "Recorded today" : "")
    }

    private var subtitle: String {
        if habit == .focus {
            if let remaining = model.remaining { return "\(remaining) · " + (model.onBreak ? "Skip" : "Stop") }
            return (model.demo != nil ? "10 sec" : "25 min") + " · " + model.pond.nextReward.rawValue.capitalized
        }
        if habit == .walk {
            return model.pond.nextItem.map { "Unlock \($0.rawValue.lowercased())" } ?? "Enjoy fresh air"
        }
        return habit.hint
    }
}

struct Press: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.contentShape(Rectangle()).opacity(configuration.isPressed ? 0.72 : 1)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
    }
}
