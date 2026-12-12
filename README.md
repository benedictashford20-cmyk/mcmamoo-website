# 猫眼咨询 Mc&Mamoo 官网（独立站）

`mcmamoo.com` / `www.mcmamoo.com` 的独立站点，与 Dai Ω（`dai-yan.me`）完全解耦。

## 现状

- 部署目标：Cloudflare Pages 项目 `mcmamoo-consulting`（自定义域 `mcmamoo.com`、`www.mcmamoo.com`）
- 站点内容：2026-06-09 生产构建 `e1c5d6ff`（版本 1.0.3）的完整静态镜像。原 GitHub 仓库 `seanlab007/mcmamoo-website` 已不存在，源码备份被脱敏无法重建，故采用镜像方式恢复。
- 技术形态：纯静态 SPA（无构建步骤），`_redirects` 提供 `/* /index.html 200` 回退。

## 目录约定

```
index.html              入口（SPA 壳）
assets/                 入口 JS/CSS、KaTeX 字体、奖项图、brand 内页
media/                  本地化后的图片（原 Manus CloudFront 图床已 403，见下）
_redirects              SPA 回退与路由规则
manifest.json / pwa/    PWA 元数据
```

## 素材状态（2026-12-12）

原站 49 处图片指向已失效的 `d2xsxph8kpxj0f.cloudfront.net`（Manus 图床，双端 403、Wayback 无快照），原图无法找回。除「达人」区真人肖像外，原图位均由本地生成的暗金风格素材顶替（1600×1100 / 800×1000，实拍质感，不含真人面孔）：

- `kol-*.jpg` 14 张：达人 IP 矩阵 —— 头部带货主播、美妆、美食探店、健身、母婴、跨境出海、剧情短视频、知识科普、生活方式、国潮非遗、汽车测评、游戏电竞、时尚穿搭、宠物萌宠
- 案例 hero、区块背景、万年钟静帧与 og、案例实拍 9 张、直播现场视频帧
- `millennium-clock-hero_9cdad099.mp4`：由万年钟静帧生成的 8 秒缓推镜头（H.264 / 720p / 534KB）

「达人」区真人肖像已于 2026-12-12 补齐（公开报道/媒体图，统一裁切 800×1000）：

| 达人 | 文件 | 来源 |
| --- | --- | --- |
| 薇娅 | `weiya_baf88932.jpg` | 视觉中国（经时代财经） |
| 李佳琦 | `lijiaqi_dbabdd8a.jpg` | Getty Images（经 Business Insider） |
| 辛巴 | `xinba_ede0de7d.webp` | 头条号主播榜配图 |
| 小杨哥 | `xiaoyangg_994663bc.jpg` | 微博官方图（经 CTWANT / EBC） |
| 蛋蛋 | `xinba_live_b1916f8b.jpg` | 头条号现场图 |
| Charli D'Amelio | `charli_bc1435dc.jpg` | Glamour 专访 |
| Khaby Lame | `tiktok_stars_9b180303.jpg` | Forbes（Devin Yalkin 摄） |
| MrBeast | `mrbeast_7d3f2c.jpg` | Bangkok Post（Wikipedia 图） |

> 版权责任：以上为公开渠道检索所得，仅作版面占位与内部演示；对外正式商用前需自行取得肖像权与著作权授权，替换为同名文件即可，无需改代码。

仍待甲方提供：

- 微信/企业微信二维码 `mao_qr_code_81db722a.png`（当前 1×1 占位）

原「IP 授权」人像区（梦露、李小龙、阿里、赫本、梵高、格瓦拉）已于 2026-12-12 整体改为达人/网红矩阵，相关文案与多语言 badge 同步改写。

## 部署

推送到 `main` 即由 GitHub Actions（`.github/workflows/deploy-pages.yml`）用 wrangler 直传 Pages。
所需仓库 Secret：`CLOUDFLARE_API_TOKEN`、`CLOUDFLARE_ACCOUNT_ID`。

手动部署：

```bash
npx wrangler@3 pages deploy . --project-name=mcmamoo-consulting --branch=main --commit-dirty=true
```

## 历史沿革

- 2026-07-01 域名并入 Dai Ω，`mcmamoo.com` 由 `daiyan-website` 的 Pages Functions 301 到 `www.dai-yan.me`。
- 2026-12-10 拆分独立：新建 Pages 项目 `mcmamoo-consulting`、迁域名与 DNS、移除旧跳转映射；2026-12-11 独立建库（本仓库）。
