# Relaywatch · 观澜

Follow AI coding and productivity tools in one macOS inbox. Compare release notes with posts from product and engineering teams, then turn selected updates into a weekly brief in English, Chinese or both.

[Website](https://yxl-lab.github.io/Relaywatch/?lang=en) · [Download for Mac](https://github.com/yxl-lab/Relaywatch/releases/latest/download/Relaywatch-macOS-arm64.dmg) · [中文说明](README.zh-CN.md) · [Release notes](releases/v0.2.0.md)

**New in 0.2.0** — Subscribe to public X accounts and WeChat official accounts. Choose from 7 X RSS and 5 WeChat presets alongside the original 23 subscriptions. Social feeds are optional and start checking only after you add them.

![Social feeds in Relaywatch for Mac](docs/assets/social-en.png)

## Install or upgrade

The download requires **Apple silicon and macOS 14 or later**. If upgrading, quit the previous version with ⌘Q before replacing it. Closing its window leaves it running in the menu bar.

1. Download the DMG and matching `.sha256` file from [Releases](https://github.com/yxl-lab/Relaywatch/releases/latest).
2. In the download folder run `shasum -a 256 -c Relaywatch-macOS-arm64.dmg.sha256`. After it reports `OK`, open the image and drag Relaywatch into Applications.
3. The app is ad-hoc signed, without a Developer ID signature or Apple notarization. macOS may block first launch. Review [Apple’s guidance](https://support.apple.com/en-us/102445) if you trust the source, or build from source below.

## Add your first social feed

Press **⌘J** or open **Sources & teams → Social feeds**, then click **Add subscription**. For a quick start, choose **X RSS**, select **@OpenAIDevs**, check that the product is **Codex** and click **Add and check**. Select the item count beside a subscription to read its posts.

| Option | What you need |
| --- | --- |
| WeChat or X RSS presets | Pick a public feed from [Wechat2RSS](https://wechat2rss.xlab.app/list/) or [XGo via BestBlogs](https://github.com/ginobefun/BestBlogs/blob/main/BestBlogs_RSS_Twitters.opml). No API key is needed. These third-party services can lag or miss posts. Some publishers are independent media. Verify reports against the original announcement. |
| Custom WeChat or X RSS | Give the subscription a label and paste an RSS or Atom feed URL you have permission to use. Use HTTPS or local HTTP on `localhost`, `127.0.0.1` or `[::1]`. Use the final URL because redirects are blocked. Items must link directly to articles on `mp.weixin.qq.com` or posts on `x.com` or `twitter.com`. Use ⌘N for a single link. |
| Official X API | Choose **X API → Set up token** and supply your own X API bearer token. Enter a public @username. [X charges for reads](https://docs.x.com/x-api/getting-started/pricing). Check your credits and spending limit before adding the account. |

Presets enable **Match product mentions only**. Clear it before adding to include posts that omit the product name. Filtering checks titles and excerpts locally, after any API reads.

Relaywatch checks every two hours while running. Change the interval in preferences or refresh one subscription on demand. RSS and Atom feeds return up to 20 matches per check. The [X API client](Sources/RelayCore/XClient.swift) excludes replies and reposts and reads up to 10 posts initially, then up to 20 per check. It resumes longer batches on later checks.

- **Zero matches** can mean the filter found no mentions or the X account has no new posts.
- **Failed check** keeps earlier entries available. Check the feed URL, Keychain access or X credits. After an X rate limit, wait for the reset before trying again.
- **Pause** stops checks. Removing a subscription retains collected posts and notes under the usual history limits.

## Read and share

![Relaywatch inbox on macOS](docs/assets/app-en.png)

- Search with ⌘K, refresh with ⌘R, or filter by product, date and type of update. Follow bylines to prioritize their posts. Open original links to verify details. Classification and suggested checks use local rules.
- Save items or add them to a weekly draft. Weekly picks suggest up to five products from the last seven days. Export Markdown without private notes. Set interface, reading and export languages separately. On-demand title and excerpt translation requires macOS 15+ and system language packs.

The [built-in sources](Sources/RelayCore/Collector.swift) cover 15 products and platforms via 21 public URLs. They include Codex, Claude Code, Claude Cowork, Claude Platform, Grok Bot, Grok Build, Bolt.new, QwenWork, Qoder, Qwen Code, DingTalk Wukong, Doubao Work, TRAE, GitHub Copilot and Gemini for Workspace. Wukong tracks changelog revisions. Doubao Work uses the company newsroom.

## Data on your Mac

Relaywatch contacts publishers, selected feed providers and the X API directly as configured. No Relaywatch account or telemetry is involved. Stable IDs merge repeated deliveries within each product.

- macOS Keychain stores custom feed URLs and the X bearer token.
- In `~/Library/Application Support/Relaywatch/`, `social.json` holds subscription settings and `library.json` holds posts, sync cursors, notes, translations and preferences. The library keeps the latest 1,000 entries plus saved, annotated, weekly and manually added items.

Quit before backing up. Keep private feeds, tokens and local files out of public issues.

## Build and test

Use a Mac with Swift 6.1 and the macOS 15 SDK or newer. Node.js 20+ is needed only for JavaScript tests.

```sh
git clone https://github.com/yxl-lab/Relaywatch.git
cd Relaywatch
swift run RelayCoreTests
node --test Tests/library.test.mjs
scripts/build-app.sh
open dist/Relaywatch.app
```

The offline tests use simulated X responses. Run `swift run RelayCoreTests --live` to check the 23 built-in feeds and `swift run RelayCoreTests --live-social` to check public social presets. Neither command uses your X token. In a graphical session, `dist/Relaywatch.app/Contents/MacOS/Relaywatch --smoke-test` renders both languages under `.build/screens` without using your library. Run `scripts/package.sh` to create the DMG and checksum.

[Feed parsers](Sources/RelayCore) · [Reader](Web) · [Website](docs) · [Tests](Tests) · [Issues](https://github.com/yxl-lab/Relaywatch/issues)

[MIT](LICENSE) · [App icon library notices](Web/THIRD_PARTY_NOTICES.txt) · [Website notices](docs/assets/NOTICES.txt). Product names and marks belong to their owners.
