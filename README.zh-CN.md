# [![AI 产品雷达 · AI Product Radar](docs/assets/banner-zh.png)](https://yxl-lab.github.io/ai-product-radar/?lang=zh-CN)

<p align="center">
  <a href="https://yxl-lab.github.io/ai-product-radar/?lang=zh-CN"><strong>中文官网</strong></a> ·
  <a href="https://yxl-lab.github.io/ai-product-radar/?lang=en"><strong>English website</strong></a>
  <br>
  <a href="https://github.com/yxl-lab/ai-product-radar/releases/latest/download/AI-Product-Radar-macOS-arm64.dmg"><strong>下载 Mac 版</strong></a> ·
  <a href="releases/v0.3.0.md">v0.3.0 更新记录</a> ·
  <a href="README.md">English README</a>
</p>

**AI 产品雷达（AI Product Radar）** 在 Mac 上跟踪全球 15 款 AI 编程与办公产品及平台。把官方更新日志、X 帖文和公众号文章放在一起，核对新功能何时上线、向谁开放，再选出值得试用的变化，整理成附有原文链接的周报。

![AI 产品雷达的收件箱，左侧选择产品，中间浏览动态，右侧核对原文](docs/assets/app-zh.png)

## 在 Mac 上开始使用

需要 **Apple 芯片和 macOS 14 或更高版本**。使用内置信源和公开社交预设无需注册或配置 API 密钥。

1. 将 [DMG 安装包](https://github.com/yxl-lab/ai-product-radar/releases/latest/download/AI-Product-Radar-macOS-arm64.dmg) 和 [SHA-256 校验文件](https://github.com/yxl-lab/ai-product-radar/releases/latest/download/AI-Product-Radar-macOS-arm64.dmg.sha256) 下载到同一目录，在该目录运行 `shasum -a 256 -c AI-Product-Radar-macOS-arm64.dmg.sha256`。
2. 看到 `OK` 后打开镜像，把 **AI Product Radar** 拖入「应用程序」。当前版本采用本地临时签名，未经 Developer ID 签名和 Apple 公证。若系统拦截首次启动，请参阅 [Apple 说明](https://support.apple.com/zh-cn/102445)，也可以按下文从源码构建。
3. 进入 **信源与团队 → 关注产品** 选择关注对象，按 <kbd>⌘R</kbd> 刷新。Mac 唤醒且联网时，应用默认每两小时检查一次，可在偏好设置中调整。关闭窗口后，应用仍在菜单栏运行。

> **从旧版升级**　请先按 <kbd>⌘Q</kbd> 退出 Relaywatch 观澜 0.1 或 0.2，再打开新版。新旧版本共用资料库和钥匙串条目，订阅、笔记和收藏会保留。

## 从每日动态到每周简报

| 要做的事 | 在应用里的操作 |
| --- | --- |
| 找到变化 | 按 <kbd>⌘K</kbd> 搜索产品、功能或发布人。选择日期范围，按产品、技术、运营筛选动态。 |
| 核对出处 | 打开原文确认开放范围。关注署名，让这位发布人的后续动态优先展示。按 <kbd>⌘N</kbd> 补录单篇公开链接。 |
| 选取周报内容 | 逐条点击 **加入周报**，或点 **补充近 7 天精选**，从最多五款产品中各选一条。收藏与周报选取相互独立。 |
| 分享给团队 | 导出中文、英文或双语 Markdown。周报保留原文链接，不包含私人备注。 |

界面、阅读和导出语言可分别设置。在 macOS 15 或更高版本安装相应系统语言包后，可按需翻译单条标题和摘要，尚未翻译的内容保留原文。

<details>
<summary><strong>监测范围</strong> · 15 款产品及平台，23 个内置订阅项</summary>

| 领域 | 产品 |
| --- | --- |
| AI 编程 | Codex、Claude Code、Grok Build、Bolt.new、Qoder、Qwen Code、TRAE、GitHub Copilot |
| AI 办公 | Claude Cowork、Grok Bot、千问办公、钉钉悟空、豆包工作、Gemini 办公 |
| 开发者平台 | Claude Platform |

[内置信源](Sources/RadarCore/Collector.swift)使用 21 个不同的公开地址。钉钉悟空跟踪更新日志页面修订，豆包工作使用字节新闻中心。应用按本地规则分类并给出验证建议，同一产品下重复收到的动态会合并。

</details>

## 自动订阅 X 和微信公众号

按 <kbd>⌘J</kbd> 打开 **信源与团队 → 社交订阅**。想追踪 Codex，可在 X 预设中选择 **@OpenAIDevs**。想看豆包工作的动态，可选择公众号 **字节跳动技术团队**。确认关联产品后点击 **添加并检查**，再点订阅旁的条目数即可阅读。

![AI 产品雷达的社交订阅界面，可查看关联产品、匹配条数和上次成功时间](docs/assets/social-zh.png)

- **12 个公开预设**　可选 7 个 [BestBlogs 收录的 XGo 订阅](https://github.com/ginobefun/BestBlogs/blob/main/BestBlogs_RSS_Twitters.opml)和 5 个 [Wechat2RSS 公众号](https://wechat2rss.xlab.app/list/)。第三方服务可能延迟或漏报，部分来源为独立媒体，重要消息请核对官方原文。
- **自定义 RSS 或 Atom**　点击 **添加订阅**，选择渠道并粘贴你有权使用的订阅地址。条目应直接指向 `x.com`、`twitter.com` 的帖文或 `mp.weixin.qq.com` 的文章。
- **X 官方 API**　选择 **X API → 设置令牌**，填入自己的 Bearer Token 和公开账号的用户名。**添加后会立即检查，[调用 X API 可能产生费用](https://docs.x.com/x-api/getting-started/pricing)。** 请先检查额度和消费上限。本地筛选在读取后进行，无法减少已发生的费用。

<details>
<summary><strong>产品过滤、读取上限和常见问题</strong></summary>

- **匹配 0 条**　可能是账号暂无新帖，或标题和摘要中没有产品名。想看更多内容，可在添加前取消勾选 **只收录提到此产品的动态**。
- **订阅地址**　请使用最终 HTTPS 地址，应用不会跟随订阅跳转。仅本机的 `localhost`、`127.0.0.1` 和 `[::1]` 支持 HTTP。
- **每次检查**　RSS 和 Atom 订阅各收录最多 20 条匹配内容。[X 官方接口](Sources/RadarCore/XClient.swift)会排除回复和转发，首次读取最多 10 条，此后每次增量读取最多 20 条，剩余内容留待后续检查。
- **检查失败**　旧记录仍可查看。请检查订阅地址、钥匙串权限或 X 额度。遇到限流时请等待限制解除。暂停可停止检查，移除后已收录动态仍按下方规则保留。

</details>

## 隐私与本机数据

Mac 直接连接发布方及你启用的订阅服务。应用不收集遥测数据。自定义订阅地址和 X 令牌保存在 macOS 钥匙串中。

首次安装时，数据保存在 `~/Library/Application Support/AI Product Radar/`。从 0.1 或 0.2 升级时，应用继续读取和写入原目录 `~/Library/Application Support/Relaywatch/`。备份所用目录前请先退出应用。

- `social.json` 保存订阅设置。
- `library.json` 保存动态、同步进度、偏好、笔记和翻译。资料库保留最近 1,000 条动态，以及已收藏、写过笔记、手动录入或加入周报的条目。

## 构建与测试

需要 Swift 6.1 或更高版本，以及 macOS 15 或更新的 SDK。Node.js 20 及以上版本仅用于 JavaScript 测试。

```sh
git clone https://github.com/yxl-lab/ai-product-radar.git
cd ai-product-radar
swift run RadarCoreTests
node --test Tests/library.test.mjs
scripts/build-app.sh
open "dist/AI Product Radar.app"
```

离线测试使用模拟的 X 响应。以下两项联网检查读取公开信源，不使用个人令牌。截图测试需在 macOS 图形界面运行，输出至 `.build/screens/`，不会访问个人资料库。

```sh
swift run RadarCoreTests --live
swift run RadarCoreTests --live-social
"dist/AI Product Radar.app/Contents/MacOS/AIProductRadar" --smoke-test
scripts/package.sh
```

打包脚本会在 `dist/` 下生成 DMG 和校验文件。

## 参与改进

[反馈信源故障](https://github.com/yxl-lab/ai-product-radar/issues)时，请附上产品名、公开来源和上次成功检查的时间。请勿公开令牌、私人订阅地址或资料库文件。修改解析器时，请在 [RadarCoreTests](Tests/RadarCoreTests) 里补充一份最小离线样例。

[Mac 客户端](Sources/AIProductRadar) · [信源解析](Sources/RadarCore) · [阅读界面](Web) · [官网源码](docs) · [品牌素材](BRAND.md) · [MIT 许可证](LICENSE)

感谢 Lucide 与 Lobe Icons 提供图标。详见[应用声明](Web/THIRD_PARTY_NOTICES.txt)和[官网声明](docs/assets/NOTICES.txt)。产品名称和商标归各自所有者所有。
