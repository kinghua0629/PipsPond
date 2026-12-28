<div align="center">

<img src="PipsPond/Assets.xcassets/AppIcon.appiconset/icon_512x512@2x.png" width="128" alt="Pip’s Pond app icon">

# Pip’s Pond

**An offline macOS study companion.** Pip the terrapin strolls around your desktop, sits with you while you focus and reminds you to take breaks.

![macOS 14+](https://img.shields.io/badge/macOS-14%2B-22755A)
![SwiftUI + AppKit](https://img.shields.io/badge/SwiftUI%20%2B%20AppKit-F05138?logo=swift&logoColor=white)
![Works offline](https://img.shields.io/badge/network-none-43B59A)

<img src="docs/images/pip-walk.gif" width="440" alt="Pip the terrapin walking right, turning around and walking back">

</div>

## Screenshots

<p align="center">
<img src="docs/images/pond-open.gif" width="360" alt="The pond panel sliding out beside Pip, then sliding back"><br>
Click Pip to open the pond
</p>

<p align="center">
<img src="docs/images/nose-rub.gif" width="300" alt="A pointer rubbing Pip’s nose until it shines gold, with sparkles and a good luck message"><br>
Rub Pip’s nose for good luck
</p>

| Pond | Wardrobe | Rest |
| :---: | :---: | :---: |
| <img src="docs/images/pond.png" width="250" alt="The pond panel with Pip, four daily habits, and Feed and Dress up buttons"> | <img src="docs/images/wardrobe.png" width="250" alt="Pip’s wardrobe with a cap, scarf and backpack"> | <img src="docs/images/rest.png" width="250" alt="Pip asleep in the shell by the pond at night"> |
| Track four small habits | Dress Pip up with what you unlock | Tuck Pip in for the night |

| Welcome | Focus session |
| :---: | :---: |
| <img src="docs/images/welcome.png" width="250" alt="Welcome window with buttons to bring Pip to the desktop or try a one-minute day"> | <img src="docs/images/focus.png" width="364" alt="Pip sitting beneath a focus countdown, with the quick controls below"> |
| Start for real or try a demo day | Pip sits with you until the timer ends |

## Features

- **A desktop pet that stays out of the way.** Pip walks when idle, stops near the pointer and can be dragged anywhere.
- **Focus sessions.** 25 minutes of focus, 5-minute breaks and a 15-minute break every fourth round, with the countdown in the menu bar.
- **Small habits, small rewards.** Each focus session earns Pip a fruit: a blueberry, a peach, a strawberry, then a watermelon to go with the long break. Record walks to unlock a cap, scarf and backpack.
- **A nose to rub for luck.** Rub the pointer back and forth over Pip’s nose before an exam, or choose **Rub Pip’s Nose** in the menu bar. It’s a nod to the University of Maryland tradition of rubbing Testudo’s nose for good luck.
- **No guilt.** There is no penalty for days away.
- **Private.** No sign-in, network service or activity monitoring. Progress stays on your Mac.
- **Demo mode.** See a whole day in one minute without touching your regular progress.

## Download

Get the DMG from the [latest release](https://github.com/kinghua0629/PipsPond/releases/latest), open it and drag the app to Applications. You need a Mac with Apple silicon and macOS 14 or later. The app isn’t notarized, so if macOS blocks it, open **System Settings > Privacy & Security** and choose **Open Anyway**.

## Build from source

You need a Mac with Apple silicon, macOS 14 or later, and Xcode 27 or later. The native Liquid Glass treatment and optional Foundation Models prompts require macOS 26 or later.

1. Clone the repository and open the project.

   ```sh
   git clone https://github.com/kinghua0629/PipsPond.git
   cd PipsPond
   open PipsPond.xcodeproj
   ```

2. Select the **PipsPond** scheme and **My Mac**, then run.

### Nightly builds

Every push to `main` updates the [nightly prerelease](https://github.com/kinghua0629/PipsPond/releases/tag/nightly). Download `Pips-Pond-nightly.dmg`, open it and drag the app to Applications. A ZIP is there too. Both need a Mac with Apple silicon. Nightlies aren't notarized, so if macOS blocks the app, open **System Settings > Privacy & Security** and choose **Open Anyway**.

## First minute

Choose **Try a one-minute day** in Welcome. In the pond, start Focus, log a drink of water and record a walk. Each recorded walk unlocks one accessory until all three are available. After 10 seconds, a blueberry arrives and a break starts. Try Feed, Dress up and Rest. Wake Pip or click outside the panel to go back to your desktop. The menu bar turtle reopens Welcome.

Drag Pip to choose a study seat. Pip walks around the current display when idle, stops near the pointer, and sits at the saved seat during focus once the pond closes. Turn off **Desktop walks** in the menu bar to keep Pip in place. The app also respects Reduce Motion. Hover for water, focus and pond shortcuts. Without pressing, rub the pointer over Pip’s nose for good luck. Click Pip to open the pond. Use the menu bar to hide or quit. There is no sign-in, network service or login item.

## Time and data

- Focus lasts 25 minutes. Short breaks last 5 minutes and every fourth break lasts 15 minutes. Breaks begin automatically. The next focus session starts manually. Click an active session to stop with confirmation, or click a break to skip it.
- The demo day lasts 60 seconds. Focus, short breaks and long breaks take 10, 3 and 6 seconds. Turning off Demo mode restores your regular save. A regular timer continues against its original deadline while you explore the demo.
- Local UserDefaults store your regular progress, position and onboarding flag. At the next calendar day only the daily checklist and explicit sleep reset. No penalty for days away. No monitoring of activity outside the app.
- Optional language generation uses the system on-device model with a fixed prompt and no personal data. If unavailable, late, too long or unsuccessful, a local sentence is used. No network entitlement is requested.

## Source map

- Desktop.swift owns AppKit panels and menu bar, dragging, screen bounds and visibility. Stroll.swift interpolates a path within the visible screen. Distance drives the arm swing and footfalls in Pip.swift. Rub.swift recognizes the pointer rubbing Pip’s nose. Automatic walks never count as user check-ins.
- Pond.swift contains daily state, persistence, rewards and Pomodoro cycles. Companion.swift handles deadlines, temporary messages, animation and model availability.
- Views.swift and Glass.swift define the welcome screen, pond and floating controls. Ink.swift, Campus.swift and Pip.swift draw the illustrations using SwiftUI Canvas.
- To run the model checks from this folder, use the following commands.

```sh
mkdir -p .build
xcrun swiftc PipsPond/Pond.swift PipsPond/Stroll.swift PipsPond/Rub.swift Checks/PondChecks.swift -o .build/checks
.build/checks
```

Checks/RenderIcon.swift is a standalone development tool. It renders the same vector turtle into the app icon assets. It does not run inside the app.

## Authorship and challenge preparation

This is a learning prototype. The student supplied the concept, interaction requirements, examples, color reference and design feedback. OpenAI Codex assisted with prototyping, including the Swift implementation, project setup, illustration code, UX copy, tests and build verification. Claude Code later implemented the pond’s opening and closing animation, the nose rub and the extra fruit from the student’s ideas, including their Swift code, artwork, copy and checks. It also wrote the nightly build workflow, the DMG script and much of the documentation, and produced the README images. An AI-generated turtle sketch was explored for visual development. The current character and icon are a close redraw of the student-supplied Maryland terrapin mascot reference using Swift paths, omitting the letter mark. This adaptation needs a rights review before submission. The source logo file is not bundled. System frameworks and SF Symbols supply native controls and symbols.

Before entering the Swift Student Challenge, develop and understand your own substantial contribution, verify rights for all included material, disclose all AI assistance accurately and write your own application responses. Review the current rules at https://developer.apple.com/swift-student-challenge/policy/.

## License

The code is available under the [MIT License](LICENSE). The license does not cover Pip’s character design, including the drawings of Pip in `Pip.swift`, the app icon and the images in `docs/images`. The design is adapted from a Maryland terrapin mascot reference and its rights haven’t been reviewed, so please don’t reuse it.
