import SwiftUI

extension View {
    @ViewBuilder
    func pondGlass<S: Shape>(_ shape: S, tint: Color? = nil, interactive: Bool = false) -> some View {
        if #available(macOS 26, *) {
            self.glassEffect(.regular.tint(tint).interactive(interactive), in: shape)
        } else {
            self.background(.regularMaterial, in: shape)
                .background((tint ?? .clear).opacity(0.5), in: shape)
                .overlay(shape.stroke(.white.opacity(0.28), lineWidth: 0.8))
        }
    }

    @ViewBuilder func glassGroup() -> some View {
        if #available(macOS 26, *) {
            GlassEffectContainer(spacing: 6) { self }
        } else {
            self
        }
    }
}

struct QuickBar: View {
    let model: Companion
    let open: () -> Void
    let hover: (Bool) -> Void

    var body: some View {
        HStack(spacing: 0) {
            icon("drop", "Log water") { model.record(.water) }
            line
            icon(
                model.remaining == nil ? "timer" : "timer.circle.fill",
                model.remaining == nil ? "Start focus" : "View timer"
            ) {
                if model.remaining == nil { model.record(.focus) } else { open() }
            }
            line
            icon("chevron.up", "Open pond", open)
        }
        .padding(.horizontal, 5).frame(height: 36)
        .pondGlass(Capsule(), tint: Color.black.opacity(0.22))
        .environment(\.colorScheme, .dark)
        .padding(5)
        .onHover(perform: hover)
    }

    private var line: some View { Color.white.opacity(0.22).frame(width: 1, height: 18) }
    private func icon(_ symbol: String, _ hint: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: 15, weight: .medium))
                .foregroundStyle(.white).frame(width: 36, height: 32).contentShape(Rectangle())
        }.buttonStyle(Press()).help(hint).accessibilityLabel(hint)
    }
}

struct Speech: View {
    let model: Companion

    var title: String {
        if model.onBreak { return model.pond.rounds == 4 ? "Long break" : "Short break" }
        if model.remaining != nil { return "Focus session" }
        return model.pond.sleeping ? "Pip is resting" : "Pip’s Pond"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 5) {
                Text(title)
                if let remaining = model.remaining {
                    Text("·  " + remaining).monospacedDigit()
                }
                if model.generated { Image(systemName: "sparkles").font(.caption) }
            }.font(.system(size: 13, weight: .bold))
            Text(model.greeting)
                .font(.system(size: 13)).foregroundStyle(.white.opacity(0.78))
                .lineLimit(2).fixedSize(horizontal: false, vertical: true)
        }
        .foregroundStyle(.white)
        .frame(width: 230, alignment: .leading)
        .padding(.horizontal, 21).padding(.vertical, 10)
        .pondGlass(Capsule(), tint: Color.black.opacity(0.28))
        .environment(\.colorScheme, .dark)
        .frame(width: 284, height: 82)
    }
}

// An explicit foreground keeps the label legible when the accessory app is inactive.
extension View {
    func glassButton(primary: Bool = false) -> some View {
        buttonStyle(PondButton(primary: primary))
    }
}

private struct PondButton: ButtonStyle {
    let primary: Bool
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(Color.pine)
            .padding(.vertical, 6).padding(.horizontal, 12)
            .contentShape(Capsule())
            .pondGlass(
                Capsule(), tint: primary ? Color(0x43B59A).opacity(0.44) : Color.white.opacity(0.26),
                interactive: true
            )
            .opacity(configuration.isPressed ? 0.72 : 1)
    }
}

struct WaterLight: View {
    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(0xF5FCEF), Color(0xCDEDE6), Color(0x9DDACA)],
                startPoint: .topLeading, endPoint: .bottomTrailing)
            RadialGradient(
                colors: [Color(0xFFF2C6).opacity(0.96), .clear],
                center: UnitPoint(x: 0.07, y: 0.85), startRadius: 8, endRadius: 195)
            RadialGradient(
                colors: [Color(0x85D9E6).opacity(0.72), .clear],
                center: UnitPoint(x: 0.96, y: 0.36), startRadius: 7, endRadius: 180)
            Canvas { context, size in
                let p = Pen(g: context)
                for i in 0..<5 {
                    let x = i % 2 == 0 ? 0.0 : size.width
                    let y = size.height * (0.22 + 0.15 * Double(i))
                    p.oval(x, y, 68, 11, .clear, 1.5, .white.opacity(0.42))
                    p.oval(x, y, 43, 6, .clear, 1.0, .white.opacity(0.36))
                }
            }
        }.allowsHitTesting(false).accessibilityHidden(true)
    }
}
