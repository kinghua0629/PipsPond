# Pip’s Pond

An offline macOS study companion. Open PipsPond.xcodeproj in Xcode 27 or later, select the PipsPond scheme and My Mac, then run. This prototype targets macOS 14 and later. The native Liquid Glass treatment and optional Foundation Models prompts require macOS 26 or later.

## First minute

Choose **Try a one-minute day** in Welcome. In the pond, start Focus, log a drink of water and record a walk. Each recorded walk unlocks one accessory until all three are available. After 10 seconds, a strawberry arrives and a break starts. Try Feed, Dress up and Rest. Wake Pip or click outside the panel to go back to your desktop. The menu bar turtle reopens Welcome.

Drag Pip to choose a study seat. Pip walks around the current display when idle, stops near the pointer, and sits at the saved seat during focus once the pond closes. Turn off **Desktop walks** in the menu bar to keep Pip in place. The app also respects Reduce Motion. Hover for water, focus and pond shortcuts. Click Pip to open the pond. Use the menu bar to hide or quit. There is no sign-in, network service or login item.

## Time and data

- Focus lasts 25 minutes. Short breaks last 5 minutes and every fourth break lasts 15 minutes. Breaks begin automatically. The next focus session starts manually. Click an active session to stop with confirmation, or click a break to skip it.
- The demo day lasts 60 seconds. Focus, short breaks and long breaks take 10, 3 and 6 seconds. Turning off Demo mode restores your regular save. A regular timer continues against its original deadline while you explore the demo.
- Local UserDefaults store your regular progress, position and onboarding flag. At the next calendar day only the daily checklist and explicit sleep reset. No penalty for days away. No monitoring of activity outside the app.
- Optional language generation uses the system on-device model with a fixed prompt and no personal data. If unavailable, late, too long or unsuccessful, a local sentence is used. No network entitlement is requested.

## Source map

- Desktop.swift owns AppKit panels and menu bar, dragging, screen bounds and visibility. Stroll.swift interpolates a path within the visible screen. Distance drives the arm swing and footfalls in Pip.swift. Automatic walks never count as user check-ins.
- Pond.swift contains daily state, persistence, rewards and Pomodoro cycles. Companion.swift handles deadlines, temporary messages, animation and model availability.
- Views.swift and Glass.swift define the welcome screen, pond and floating controls. Ink.swift, Campus.swift and Pip.swift draw the illustrations using SwiftUI Canvas.
- To run the model checks from this folder, use the following commands.

```sh
mkdir -p .build
xcrun swiftc PipsPond/Pond.swift PipsPond/Stroll.swift Checks/PondChecks.swift -o .build/checks
.build/checks
```

Checks/RenderIcon.swift is a standalone development tool. It renders the same vector turtle into the app icon assets. It does not run inside the app.

## Authorship and challenge preparation

This is a learning prototype. The student supplied the concept, interaction requirements, examples, color reference and design feedback. OpenAI Codex assisted with prototyping, including the Swift implementation, project setup, illustration code, UX copy, tests and build verification. An AI-generated turtle sketch was explored for visual development. The current character and icon are a close redraw of the student-supplied Maryland terrapin mascot reference using Swift paths, omitting the letter mark. This adaptation needs a rights review before submission. The source logo file is not bundled. System frameworks and SF Symbols supply native controls and symbols.

Before entering the Swift Student Challenge, develop and understand your own substantial contribution, verify rights for all included material, disclose all AI assistance accurately and write your own application responses. Review the current rules at https://developer.apple.com/swift-student-challenge/policy/.
