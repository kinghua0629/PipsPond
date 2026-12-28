import AppKit
import SwiftUI

@main @MainActor
struct Icon {
    static func main() throws {
        let art = ZStack {
            LinearGradient(
                colors: [Color(0xF9E6B4), Color(0xFFC554)], startPoint: .topLeading, endPoint: .bottomTrailing)
            Canvas { g, _ in
                Pen(g: g).moved(261, 263, scale: 2.30).turtle(
                    worn: [], mood: .calm, breath: 0, blinking: false, wave: 0, wiggle: 0, bite: 0)
            }
        }.frame(width: 512, height: 512).clipShape(RoundedRectangle(cornerRadius: 112, style: .continuous))
        for n in [16, 32, 128, 256, 512] {
            for scale in [1, 2] {
                let renderer = ImageRenderer(content: art)
                renderer.scale = Double(n * scale) / 512
                let data = NSBitmapImageRep(cgImage: renderer.cgImage!).representation(
                    using: .png, properties: [:])!
                let path =
                    "PipsPond/Assets.xcassets/AppIcon.appiconset/icon_\(n)x\(n)" + (scale == 2 ? "@2x" : "")
                    + ".png"
                try data.write(to: URL(fileURLWithPath: path))
            }
        }
    }
}
