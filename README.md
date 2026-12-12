# Relaywatch · 观澜

A local-first macOS inbox for product managers tracking AI coding and productivity tools. Read public updates in one place, follow relevant bylines and turn selected stories into a weekly brief.

[Website](https://yxl-lab.github.io/Relaywatch/) · [Download for Mac](https://github.com/yxl-lab/Relaywatch/releases/latest/download/Relaywatch-macOS-arm64.dmg) · [中文说明](README.zh-CN.md) · [Release notes](releases/v0.1.0.md)

![Relaywatch inbox on macOS](docs/assets/app-en.png)

## Get started

1. Download the disk image and the matching checksum from [Releases](https://github.com/yxl-lab/Relaywatch/releases/latest). This build targets **Apple silicon and macOS 14 or later**.
2. In the download directory run `shasum -a 256 -c Relaywatch-macOS-arm64.dmg.sha256`. Open the verified image and drag Relaywatch into Applications.
3. The app is ad-hoc signed and has no Apple Developer ID signature or notarization. macOS may block the first launch. Review [Apple’s guidance](https://support.apple.com/en-us/102445) if you trust the source, or build the app yourself.

## A reading routine

- **Set the watchlist.** Sources & teams shows the 15 products and platforms, individual subscriptions, last successful checks and failures. The default interval is two hours while the app runs. Close the window to keep the menu bar available. Quit to stop all checks.
- **Scan the inbox.** Filter by date, product, sector or type of update. Use ⌘K to search, ⌘R to refresh, and ⌘N to record an HTTPS link. Select a byline to find related updates from the same product. Following a byline raises its priority within the subscribed feeds.
- **Check the evidence.** Open the publisher's link to verify availability. Classification, sorting and test ideas use local rules. The bilingual casebook contains separately curated historical examples.
- **Write a brief.** Save items for yourself or add them to a weekly draft. Weekly picks suggest up to five different products from the last seven days. Review the draft and export Markdown in English, Chinese or both. Private notes are excluded.
- **Choose a language.** Change interface, reading and export languages independently. macOS 15+ offers on-demand title and excerpt translation through the system Translation framework, subject to language packs. Untranslated items retain the publisher’s language.

## Coverage and privacy

23 subscriptions use 21 distinct URLs. The [source registry](Sources/RelayCore/Collector.swift) covers Codex, Claude Code, Claude Cowork, Claude Platform, Grok Bot, Grok Build, Bolt.new, QwenWork, Qoder, Qwen Code, DingTalk Wukong, Doubao Work, TRAE, GitHub Copilot and Gemini for Workspace.

The app checks publisher RSS, Atom, Markdown and selected web pages. It keeps up to 20 matches per source per check, using stable IDs to merge repeat deliveries. A failed request leaves previous entries available. Wukong tracks the changelog page revision. Doubao Work uses the company newsroom. X and WeChat articles can be recorded manually. No social login or automated social feed is included.

Public updates are retrieved directly from publishers. Opening an article uses your default browser. Relaywatch has no analytics service, cloud account or API key. A local JSON library in `~/Library/Application Support/Relaywatch/library.json` keeps preferences, notes, translations and a rolling history of 1,000 records plus pinned, annotated and manual items. Protect this file like any other personal document. Quit before making a backup.

## Build and test

Use a Mac with the Swift 6.1 toolchain and macOS 15 SDK or newer. The app uses AppKit, WebKit, Foundation, SwiftUI and Translation. No third-party runtime, Node server or package installation is required. Node.js 20+ is only needed for the JavaScript tests.

```sh
git clone https://github.com/yxl-lab/Relaywatch.git
cd Relaywatch
swift run RelayCoreTests
node --test Tests/library.test.mjs
scripts/build-app.sh
open dist/Relaywatch.app
```

For a live check run `swift run RelayCoreTests --live`. In a graphical macOS session `dist/Relaywatch.app/Contents/MacOS/Relaywatch --smoke-test` checks public sources and renders both interfaces under `.build/screens` without loading or modifying a personal library. To generate the DMG and checksum run `scripts/package.sh`.

## Contribute

Please include the official source URL, an example record and its intended product for feed requests. Parser changes belong in [RelayCore](Sources/RelayCore) with offline fixtures in [Tests](Tests). The bundled reader lives in [Web](Web) and the standalone product site lives in [docs](docs). Do not post private notes or full library files in issues.

[MIT](LICENSE) · [App icon library notices](Web/THIRD_PARTY_NOTICES.txt) · [Website notices](docs/assets/NOTICES.txt). Product names and marks belong to their owners.
