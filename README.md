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

## 已知遗留

原站 49 处图片指向已失效的 `d2xsxph8kpxj0f.cloudfront.net`（Manus 图床，双端 403、Wayback 无快照）。
这些引用已改为本地 `/media/<原名>`，当前用暗金排版占位图顶替，包含：

- 6 个 IP 授权人像：梦露、李小龙、阿里、赫本、梵高、格瓦拉
- 7 个带货达人人像：薇娅、李佳琦、辛巴、小杨哥、蛋蛋、Charli、Khaby
- 案例实拍、团队照、微信二维码、万年钟视频帧

补图方式：把真实素材以**同名文件**放入 `media/`，提交后自动部署，无需改代码。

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
