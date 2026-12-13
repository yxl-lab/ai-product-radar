# [![AI Product Radar for macOS](docs/assets/banner-en.png)](https://yxl-lab.github.io/ai-product-radar/?lang=en)

<p align="center">
  <a href="https://yxl-lab.github.io/ai-product-radar/?lang=en"><strong>English website</strong></a> ·
  <a href="https://yxl-lab.github.io/ai-product-radar/?lang=zh-CN"><strong>中文官网</strong></a>
  <br>
  <a href="https://github.com/yxl-lab/ai-product-radar/releases/latest/download/AI-Product-Radar-macOS-arm64.dmg"><strong>Download for Mac</strong></a> ·
  <a href="releases/v0.3.0.md">What’s new in v0.3.0</a> ·
  <a href="README.zh-CN.md">中文说明</a>
</p>

**AI Product Radar** brings updates from 15 AI coding and productivity tools into one macOS inbox. Compare release notes with posts from product teams on X and WeChat. Pick the changes worth testing and share a weekly brief with links to the originals.

![AI Product Radar inbox showing a watchlist, recent updates and the selected source](docs/assets/app-en.png)

## Start on your Mac

**Apple silicon · macOS 14 or later** · No account or API key needed for built-in feeds and public presets.

1. Download the [disk image](https://github.com/yxl-lab/ai-product-radar/releases/latest/download/AI-Product-Radar-macOS-arm64.dmg) and [SHA-256 checksum](https://github.com/yxl-lab/ai-product-radar/releases/latest/download/AI-Product-Radar-macOS-arm64.dmg.sha256) to the same folder. In that folder, run `shasum -a 256 -c AI-Product-Radar-macOS-arm64.dmg.sha256`.
2. When it reports `OK`, drag **AI Product Radar** from the DMG to Applications. This build has an ad hoc signature, without Developer ID or Apple notarization. If macOS blocks it, see [Apple’s guidance](https://support.apple.com/en-us/102445) or [build locally](#build-and-test).
3. Choose **Sources & teams → Products** to adjust your watchlist. Refresh with <kbd>⌘R</kbd> or change the two-hour interval in Preferences. Checks continue in the menu bar while your Mac is awake and online.

> **Upgrading from Relaywatch 0.1 or 0.2?** Quit the old app with <kbd>⌘Q</kbd> first. The new app reuses your library and Keychain entries, including saved items, notes and subscriptions.

## Run a weekly product review

| Task | In the app |
| --- | --- |
| Find a change | Press <kbd>⌘K</kbd> to search by product, feature or author. Filter by date and type of update. |
| Check the evidence | Open the publisher’s link to confirm availability. Follow a byline to prioritize future posts. Add a one-off public link with <kbd>⌘N</kbd>. |
| Prepare the brief | Choose **Add to brief** on a story. **Add weekly picks** suggests one update per product for up to five products from the past week. Bookmarks stay separate. |
| Share with your team | Export Markdown in English, Chinese or both. Original links travel with the brief. Private notes stay on your Mac. |

Choose interface, reading and export languages independently. Titles and excerpts stay in their original language until translated on demand with macOS 15+ and system language packs.

<details>
<summary><strong>Coverage</strong> · 15 products and platforms across 23 built-in subscriptions</summary>

| Area | Products |
| --- | --- |
| Coding | Codex, Claude Code, Grok Build, Bolt.new, Qoder, Qwen Code, TRAE, GitHub Copilot |
| Productivity | Claude Cowork, Grok Bot, QwenWork, DingTalk Wukong, Doubao Work, Gemini for Workspace |
| Developer platform | Claude Platform |

The [23 subscriptions](Sources/RadarCore/Collector.swift) share 21 public URLs, including Wukong’s changelog and ByteDance’s newsroom for Doubao Work. Local rules classify entries and suggest what to test. Repeat deliveries merge within each product.

</details>

## Follow teams on X and WeChat

Press <kbd>⌘J</kbd> for **Sources & teams → Social feeds**. Pick **@OpenAIDevs** for Codex or **字节跳动技术团队** for Doubao Work. Choose **Add and check**, then click the item count to read posts.

![Social feeds in AI Product Radar with product filters and last successful checks](docs/assets/social-en.png)

- **12 public presets.** Choose from seven [XGo feeds listed by BestBlogs](https://github.com/ginobefun/BestBlogs/blob/main/BestBlogs_RSS_Twitters.opml) and five [Wechat2RSS feeds](https://wechat2rss.xlab.app/list/). Third-party feeds can lag or miss posts. Verify media reports against the original announcement.
- **Custom RSS or Atom.** Choose **Add subscription**, select the channel and enter a feed URL you have permission to use. Items must link to posts on `x.com` or `twitter.com`, or articles on `mp.weixin.qq.com`.
- **Official X API.** Check your [X API costs](https://docs.x.com/x-api/getting-started/pricing) and spending limit first. Choose **X API → Set up token** and supply your Bearer Token and a public username. **Adding an account starts a potentially billable check immediately.** Local filtering happens after API reads.

<details>
<summary><strong>Feed filters, limits and troubleshooting</strong></summary>

- **Zero matches** can mean an account has no new posts or a filter found no product mentions. Presets check titles and excerpts by default. Clear **Match product mentions only** before adding to include posts that omit the product name.
- **Custom URLs** must use HTTPS. HTTP is accepted for `localhost`, `127.0.0.1` and `[::1]` only. Use the final feed URL because subscription requests reject redirects.
- **Per check**, RSS and Atom return up to 20 matching items. The [X API client](Sources/RadarCore/XClient.swift) excludes replies and reposts. It reads up to 10 posts initially, then up to 20 per check, continuing longer batches on later checks.
- **Failed checks** preserve previous results. Check the URL, Keychain permissions and X credits. After a rate limit, wait for the reset. Pause to stop polling a feed. Removing it leaves collected items subject to normal retention.

</details>

## Privacy and storage

Your Mac contacts publishers and selected providers directly. The app collects no telemetry. macOS Keychain stores custom feed URLs and the X token.

New installations use `~/Library/Application Support/AI Product Radar/`. Upgrades from 0.1 or 0.2 keep `~/Library/Application Support/Relaywatch/` and its existing data. Quit the app before backing up the active folder.

- `social.json` holds subscription settings.
- `library.json` holds posts, sync progress, preferences, notes and translations. It retains the latest 1,000 entries plus saved, annotated, manually added and weekly brief items.

## Build and test

Use Swift 6.1+ and the macOS 15 SDK or newer. Only the JavaScript tests need Node.js 20+.

```sh
git clone https://github.com/yxl-lab/ai-product-radar.git
cd ai-product-radar
swift run RadarCoreTests
node --test Tests/library.test.mjs
scripts/build-app.sh
open "dist/AI Product Radar.app"
```

Offline tests simulate X responses. The optional live checks below use public feeds without a personal token. Run the screenshot test in a macOS graphical session. It writes to `.build/screens/` without accessing your library.

```sh
swift run RadarCoreTests --live
swift run RadarCoreTests --live-social
"dist/AI Product Radar.app/Contents/MacOS/AIProductRadar" --smoke-test
scripts/package.sh
```

The packaging script creates the DMG and checksum in `dist/`.

## Contribute

[Report a broken feed](https://github.com/yxl-lab/ai-product-radar/issues) with the product, public source and date of the last successful check. Keep tokens, private URLs and library files out of issues. For parser changes, include a small offline example in [RadarCoreTests](Tests/RadarCoreTests).

[Mac app](Sources/AIProductRadar) · [Feed parsers](Sources/RadarCore) · [Reader](Web) · [Website](docs) · [Brand assets](BRAND.md) · [MIT license](LICENSE)

Thanks to Lucide and Lobe Icons. See [app notices](Web/THIRD_PARTY_NOTICES.txt) and [website notices](docs/assets/NOTICES.txt). Product names and marks belong to their owners.
