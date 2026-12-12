# AI Product Radar · AI 产品雷达

<img src="docs/assets/icon-small.png" width="80" height="80" alt="AI Product Radar">

The English name is **AI Product Radar**. Use **AI 产品雷达** in Simplified Chinese. The mark consists of an ivory orbit and pointer on an apricot-to-coral tile. At very small sizes or in the macOS menu bar, keep the silhouette. The animated radar on the website is an illustration.

英文名称为 **AI Product Radar**，简体中文名称为 **AI 产品雷达**。图标采用杏橙至珊瑚橘的渐变底色，搭配一道象牙白圆弧和一根指针。菜单栏沿用同一轮廓，自动适配系统颜色。网站插图中的刻度和信号点只用于大尺寸展示。

| Asset · 素材 | Files · 文件 |
| --- | --- |
| Logo · 标志 | [Vector SVG](docs/assets/ai-product-radar.svg) · [1024 px PNG](docs/assets/icon.png) · [128 px PNG](docs/assets/icon-small.png) |
| App · 应用 | [Dock](scripts/icon.swift) · [Menu bar](Sources/AIProductRadar/RadarBrand.swift) · [Sidebar](Web/brand.png) |
| README | [English](docs/assets/banner-en.png) · [简体中文](docs/assets/banner-zh.png) |
| Link preview · 链接预览 | [1200 × 630](docs/assets/og.png) |

| Role · 用途 | Color · 颜色 |
| --- | --- |
| Graphite · 石墨 | `#252322` |
| Coral · 珊瑚橘 | `#F26135` |
| Apricot · 杏橙 | `#FFB34E` |
| Pearl · 珍珠白 | `#FBF9F6` |

On macOS, run `scripts/brand.sh` to render the PNGs and `scripts/build-app.sh` to generate the app’s icon set. The menu bar image is drawn at the display’s backing scale. The SVG is a standalone vector asset.

在 macOS 上运行 `scripts/brand.sh` 生成 PNG 素材，运行 `scripts/build-app.sh` 构建应用及其图标集。菜单栏图标会按屏幕像素密度绘制。SVG 可独立使用。
