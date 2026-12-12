# Relaywatch · 观澜

在 Mac 上关注全球 AI 编程与办公产品。每天从公开来源里找出值得试用的变化，每周把选中的动态整理成一份可核对的简报。

[中文官网](https://yxl-lab.github.io/Relaywatch/?lang=zh-CN) · [下载 Mac 版](https://github.com/yxl-lab/Relaywatch/releases/latest/download/Relaywatch-macOS-arm64.dmg) · [English](README.md) · [更新记录](releases/v0.1.0.md)

![观澜中文收件箱](docs/assets/app-zh.png)

## 安装

适用于 **Apple 芯片、macOS 14 及以上版本**。在[发布页](https://github.com/yxl-lab/Relaywatch/releases/latest)下载 DMG 和同名 .sha256 文件。在下载目录运行以下命令，确认校验通过后再打开镜像，将应用拖入“应用程序”。

```sh
shasum -a 256 -c Relaywatch-macOS-arm64.dmg.sha256
```

当前版本采用本地临时签名，没有 Developer ID 签名或 Apple 公证，系统可能拦截首次启动。请确认来源可信后查看 [Apple 的说明](https://support.apple.com/zh-cn/102445)，也可以从源码自行构建。

## 使用

- **信源与团队**　从 15 款产品及平台中选择关注对象，可单独暂停来源。每次显示匹配数、上次检查时间与失败原因。默认每两小时检查，关闭主窗口后保留菜单栏，退出应用后停止。
- **情报收件箱**　按产品、日期、领域或产品、技术、运营三个角度筛选。⌘K 搜索，⌘R 刷新，⌘N 录入公开链接。点击原文署名查看同一产品下的相关发布，关注署名可提高排序优先级。
- **查看出处**　打开原文核实日期、版本、套餐与开放范围。分类、排序和建议验证由本地规则生成。双语案例为单独整理的历史分析，和新抓取的内容分开。
- **每周简报**　收藏与周报选取独立。可手动选取，也可一键补充近七天内最多五款产品的精选动态，审阅后导出 Markdown。私人备注不会进入周报。
- **中英文切换**　界面、阅读与周报语言分别设置。macOS 15 以上有可用系统语言包时，可以按需翻译单条标题与摘要。尚未翻译的内容保留原文。

## 范围与数据

[信源清单](Sources/RelayCore/Collector.swift)包含 23 个订阅项，来自 21 个不同的公开地址。覆盖 Codex、Claude Code、Claude Cowork、Claude Platform、Grok Bot、Grok Build、Bolt.new、千问办公、Qoder、Qwen Code、钉钉悟空、豆包工作、TRAE、GitHub Copilot 和 Gemini 办公。

每个来源每次最多取 20 条匹配记录。按稳定标识去重，失败时保留已收录的记录。悟空跟踪日志页面修订，豆包工作使用字节新闻中心。X 和微信公众号支持手动录入公开链接，未接入自动采集。

应用直接访问发布方的公开网站。无需注册或配置 API 密钥，不含遥测。偏好、翻译、私人备注与历史记录存放在本机 `~/Library/Application Support/Relaywatch/library.json`。保留最近 1,000 条，以及已收藏、已加入周报、写过备注或手动添加的记录。请在退出应用后备份，避免在公开反馈中提交个人资料库。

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

运行 `swift run RelayCoreTests --live` 检查实际来源。运行 `scripts/package.sh` 创建 DMG 和校验文件。欢迎通过 [Issues](https://github.com/yxl-lab/Relaywatch/issues) 提交公开的产品更新地址。

[MIT 许可证](LICENSE) · [应用图标库声明](Web/THIRD_PARTY_NOTICES.txt) · [官网声明](docs/assets/NOTICES.txt)
