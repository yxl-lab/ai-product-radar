# Relaywatch · 观澜

在 Mac 上跟踪全球 AI 编程与办公产品。把官方更新日志与产品、技术团队的公开发文放在一起核对，再将选中的动态整理成中文、英文或双语周报。

[中文官网](https://yxl-lab.github.io/Relaywatch/?lang=zh-CN) · [下载 Mac 版](https://github.com/yxl-lab/Relaywatch/releases/latest/download/Relaywatch-macOS-arm64.dmg) · [English](README.md) · [更新记录](releases/v0.2.0.md)

**0.2.0 新增 X 与微信公众号自动订阅**。保留原有 23 个内置信源，新增 7 个 X RSS 和 5 个公众号预设。社交订阅由你选择，添加后才开始检查。

![观澜的社交订阅管理界面](docs/assets/social-zh.png)

## 安装或升级

适用于 **Apple 芯片、macOS 14 及以上版本**。升级前请按 ⌘Q 退出旧版，再替换应用。仅关闭窗口时，旧版仍会在菜单栏运行。

1. 在[发布页](https://github.com/yxl-lab/Relaywatch/releases/latest)下载 DMG 和同名 `.sha256` 文件。
2. 在下载目录运行 `shasum -a 256 -c Relaywatch-macOS-arm64.dmg.sha256`。看到 `OK` 后打开镜像，将应用拖入“应用程序”。
3. 当前版本采用本地临时签名，没有 Developer ID 签名或 Apple 公证。系统可能拦截首次启动。确认来源可信后请参考 [Apple 的说明](https://support.apple.com/zh-cn/102445)，也可以按下文从源码构建。

## 添加第一个社交订阅

按 **⌘J** 或进入 **信源与团队 → 社交订阅**，点击 **添加订阅**。例如，选择 **X RSS**，点选 **@OpenAIDevs**，确认关联产品为 **Codex**，再点 **添加并检查**。点击订阅旁的条目数即可查看该来源的动态。

| 方式 | 如何接入 |
| --- | --- |
| 微信公众号或 X RSS 预设 | 选择 [Wechat2RSS](https://wechat2rss.xlab.app/list/) 或 [BestBlogs 收录的 XGo 订阅](https://github.com/ginobefun/BestBlogs/blob/main/BestBlogs_RSS_Twitters.opml)，无需 API 密钥。第三方服务可能延迟或漏报，部分来源为独立媒体，重要消息请核对官方原文。 |
| 自定义公众号或 X RSS | 填入显示名称和你有权使用的 RSS 或 Atom 订阅地址。支持 HTTPS，本机的 `localhost`、`127.0.0.1`、`[::1]` 也支持 HTTP。订阅请求拒绝重定向，请填写最终地址。条目应直接指向 `mp.weixin.qq.com` 文章，或 `x.com`、`twitter.com` 帖文。单篇链接可用 ⌘N 录入。 |
| X 官方 API | 选择 **X API → 设置令牌**，填入自己的 X API Bearer Token 和公开账号的 @用户名。[X 按读取量收费](https://docs.x.com/x-api/getting-started/pricing)，添加前请先检查可用额度和消费上限。 |

预设默认勾选 **只收录提到此产品的动态**，按标题和摘要中的产品关键词筛选。如需收录未提及产品名的内容，请在添加前取消勾选。筛选在本机执行，无法减少已经发生的 API 读取费用。

应用运行时默认每两小时自动检查一次，可在偏好设置中调整，也可单独刷新某个订阅。每个 RSS 或 Atom 订阅每次最多收录 20 条匹配内容。通过 [X 官方接口](Sources/RelayCore/XClient.swift)订阅时，应用会排除回复和转发，首次最多读取 10 条，之后每次增量读取最多 20 条，剩余内容在后续检查时继续读取。

- **匹配 0 条**　可能是标题和摘要未提及所选产品，或 X 账号没有新帖。
- **检查失败**　旧记录仍可查看。请检查订阅地址、钥匙串访问权限或 X 额度。若遇 X 限流，请等限制解除后再试。
- **暂停或移除**　暂停后停止检查。移除订阅后，已收录动态和备注仍按原有规则保留。

## 阅读与周报

![观澜中文收件箱](docs/assets/app-zh.png)

- 用 ⌘K 搜索、⌘R 刷新，按日期、产品或动态类型筛选。关注署名后，相关动态会优先展示。分类和验证建议使用本地规则生成，点击原文可核实细节。
- 收藏与周报选取相互独立。周报可从近七天动态中推荐最多五款产品，导出 Markdown 时不含私人备注。界面、阅读与导出语言可分别设置。按需翻译标题和摘要需要 macOS 15 及以上版本与系统语言包。

[内置信源](Sources/RelayCore/Collector.swift)通过 21 个公开地址覆盖 15 款产品及平台，包括 Codex、Claude Code、Claude Cowork、Claude Platform、Grok Bot、Grok Build、Bolt.new、千问办公、Qoder、Qwen Code、钉钉悟空、豆包工作、TRAE、GitHub Copilot 和 Gemini 办公。悟空跟踪更新日志页面修订，豆包工作使用字节新闻中心。

## 本机数据

观澜按配置直接访问发布方、所选订阅服务和 X API。无需注册观澜账号，不含遥测。同一产品下重复获取的动态按稳定标识合并。

- macOS 钥匙串保存自定义订阅地址和 X 令牌。
- 在 `~/Library/Application Support/Relaywatch/` 目录中，`social.json` 保存订阅配置，`library.json` 保存动态、同步进度、私人备注、翻译和偏好设置。资料库保留最近 1,000 条动态，以及已收藏、加入周报、写过备注或手动添加的记录。

备份前请退出应用。请勿在公开反馈中附上私有订阅地址、令牌或资料库文件。

## 构建与检查

需要 Swift 6.1 工具链和 macOS 15 或更新的 SDK。Node.js 20 以上版本仅用于 JavaScript 测试。

```sh
git clone https://github.com/yxl-lab/Relaywatch.git
cd Relaywatch
swift run RelayCoreTests
node --test Tests/library.test.mjs
scripts/build-app.sh
open dist/Relaywatch.app
```

离线测试使用模拟 X 响应。运行 `swift run RelayCoreTests --live` 检查 23 个内置信源，`swift run RelayCoreTests --live-social` 检查公开社交预设，两者均不使用个人 X 令牌。在 macOS 图形界面下运行 `dist/Relaywatch.app/Contents/MacOS/Relaywatch --smoke-test`，可在 `.build/screens` 中生成中英文截图，测试不会使用个人资料库。运行 `scripts/package.sh` 创建 DMG 和校验文件。

[解析器](Sources/RelayCore) · [阅读界面](Web) · [官网](docs) · [测试](Tests) · [反馈问题](https://github.com/yxl-lab/Relaywatch/issues)

[MIT 许可证](LICENSE) · [应用图标库声明](Web/THIRD_PARTY_NOTICES.txt) · [官网声明](docs/assets/NOTICES.txt)
