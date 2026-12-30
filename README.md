# OmniBox — All-in-One iOS Suite

A privacy-first, offline-capable, native **SwiftUI (iOS 17.0+)** all-in-one utility app packing **50 built-in tools across 7 hubs** plus **7 offline mini-games** — zero third-party dependencies, zero ads, zero tracking, zero paid Apple Developer entitlements required.

## Hubs & Tools (50 Total)
1. **Productivity (8):** Markdown Notes, Tasks (priorities/subtasks/recurring), Habits (heatmap/streaks), Pomodoro Focus Timer, Daily Journal & Mood Chart, Countdowns, Voice Memos & Speech-to-Text, Clipboard & Snippets
2. **Calculators & Converters (8):** Scientific Calculator (DEG/RAD/history/memory), Programmer Calculator (HEX/DEC/OCT/BIN/bitwise), Graphing & Polynomial Equation Solver, Tip & Bill Splitter, 13-Category Unit Converter, Currency Converter (Frankfurter no-key API + offline fallback), Date/Business Days/Epoch/Timezone Overlap, Percent/Ratio/Aspect Ratio
3. **Finance (5):** Expense & Income Tracker (Swift Charts + CSV), Subscription Tracker, Loan & Mortgage Amortization, Compound Interest & Inflation Curve, Shopping List & Unit-Price Comparator
4. **Security & Privacy (5):** CSPRNG Password & Passphrase Generator, AES-GCM Encrypted Vault, RFC 6238 2FA TOTP Authenticator, Hash & Encoding Studio + Offline JWT Decoder, Tracking-Link Sanitizer
5. **Media & Files (7):** QR/Barcode Scanner & Custom Generator, On-Device Vision OCR Scanner, PDF Toolkit (Image-to-PDF/View/Merge), Image Utilities (Resize/Compress/Rotate/Filter/EXIF strip), PencilKit Sketch & Signature Pad, Text-to-Speech Reader, Color Studio & WCAG Contrast Checker
6. **Sensors, Clocks, Weather & Dev (11):** Clocks Suite (World/Alarms/Timer/Stopwatch/Desk), Flashlight & Softbox Light, Compass/GPS/Speedometer/Map, CoreMotion Bubble Level & Clinometer, Calibrated Ruler & Protractor, Live Mic Decibel Sound Meter, Tone Generator/Pitch Tuner/Metronome, Real-Time Ambient Noise Mixer, Live Weather (Open-Meteo no-key API), Device Info & Sensor Inspector, Dev Utilities (Local/Public IP, HTTP Latency, JSON, Regex, LCS Diff, UUID/ULID, Lorem Ipsum, Cron, ASCII)
7. **Health, Reference & Fun (6):** Water Intake Tracker, Health Calculators (BMI/BMR/TDEE/Macros/1RM/Pace/Sleep Cycles/Breathing Pacer), HIIT/Tabata Interval Timer, Reference Hub (118-element Periodic Table, Morse, NATO, Roman, Shoe/Clothing Sizes), Randomizers (Coin/Dice/Number/List/Teams), **7 Offline Mini-Games** (2048, Snake, Tic-Tac-Toe AI, Minesweeper, Memory Match, Reaction & Tap Test, Word Scramble)

## Core Shell & Personalization
- Customizable Home Dashboard with pinned favorites, recents, and quick stats
- Global Search across tools, notes, tasks, and encrypted vault titles
- Theme Engine (System / Light / Dark / OLED True Black, 8 accent palettes, compact grid, haptics)
- App Lock (Face ID / Touch ID + salted Keychain PIN + background privacy blur)
- Permissions Center (on-demand permission checks)
- Unified JSON Backup Export & Restore

## Automated Testing & IPA Releases
Every push runs GitHub Actions on `macos-15` (Xcode + iOS Simulator):
1. Generates `OmniBox.xcodeproj` with XcodeGen
2. Compiles and runs all **XCTest** unit tests (`OmniBoxTests`) and **XCUITest** UI smoke tests (`OmniBoxUITests`)
3. Only after every test passes, builds, packages, and verifies the unsigned ARM64 Release `.ipa` (ZIP integrity, `Mach-O` binary, `Info.plist`, compiled `Assets.car`)
4. Tagged releases (`v*`) publish the verified `.ipa` and SHA-256 checksum to **GitHub Releases**

## Sideloading Installation (Unsigned IPA)
Download `OmniBox-v1.0.0.ipa` from Releases and install with **TrollStore**, **AltStore**, **SideStore**, **Sideloadly**, **ESign**, **Feather**, or **LiveContainer**.
