# 七端同步与合并纪律（mcmamoo-website）

适用范围：本仓库 `main` 向七端同步（GitHub×3 / Gitee×2 / GitLab / 本地裸镜像）。
唯一入口：`bash scripts/sync-seven-ends.sh check|sync`。禁止手写 `git push` 循环、禁止脚踩野路子。

## 定稿规则

| # | 规则 | 落地方式 |
|---|---|---|
| 1 | **真合并**，不再用 `union align` / 拼树 / `-X ours` | 任一端有本地没有的提交 → `git merge --no-ff <remote>/main`，冲突就停下人工解 |
| 2 | **领先原则** | 只允许"包含或不落后"的端被推送；要求非 force 快进（`git push` 天然拒绝非快进） |
| 3 | **禁止父树替换** | 合并提交的 tree 若等于任一父的 tree（而两父 tree 不同）→ 判定为一侧内容被整体丢弃，脚本直接失败 |
| 4 | **内容指纹门禁** | 七端 `main` 的 tree SHA 必须一致；不一致即失败，不推送 |
| 5 | **提交门禁** | `git diff --cached --check` 必须干净 + 全库冲突标记扫描（`<<<<<<<` `=======` `>>>>>>>` `|||||||`）零命中，才允许提交 |
| 6 | 非 force / 逐端回读 | 推送后对每端 `ls-remote` 回读 commit，全部相等才算完成 |

## `git add -A` 的处理

`git add -A` 会把工作区里任何来源的改动（包括其他会话的暂存残留）无差别卷进提交，是过去"union align"事故的入口。
因此：

- 本仓库启用提交门禁钩子：`git config core.hooksPath .githooks`（已在本机设置），钩子对**暂存内容**执行第 5 条门禁，不干净就拒绝提交。
- 合并后允许用 `git add -A` 收集合并结果，但**收集完必须过门禁**：`git diff --cached --check` + 标记扫描；任一项不通过不允许 `commit`。
- 日常改动仍建议显式 `git add <路径>`，不要整树兜底。

## 七端清单

| 端 | remote | 仓库 | 认证 |
|---|---|---|---|
| 权威 | `origin` | github.com/benedictashford20-cmyk/mcmamoo-website | HTTPS + benedict token |
| GitHub 主号 | `github-seanlab` | github.com/seanlab007/mcmamoo-site | SSH（id_ed25519_seanlab007_mbp） |
| GitHub 副号 | `github-daiyan007` | github.com/daiyan007/mcmamoo-website | SSH 别名 github-daiyan007 |
| Gitee | `gitee-daiomega` | gitee.com/daiomega/mcmamoo-website | SSH 别名 gitee-daiomega |
| Gitee | `gitee-seanlab` | gitee.com/seanlab007/mcmamoo-site | SSH 别名 gitee |
| GitLab | `gitlab` | gitlab.com/seanlab007/mcmamoo-website | HTTPS oauth2 token |
| 本地镜像 | `mirror` | ~/Desktop/git-mirrors/mcmamoo-website.git | 本地裸库 |

注意：GitHub 侧面 `seanlab007` 的仓库匿名访问 404（账号级可见性设置），带凭据访问正常，不代表仓库不存在。

## 最近一次同步

- 2026-12-12：七端基线由 `3f551f2` 推进到 `c89856b`（tree `5592d2b`），接入门禁脚本、pre-commit 钩子与本节规范。
  指纹门禁改为**推送后复验**并作为硬失败条件；推送前仅打印基线，不作为判定依据。

## 部署

Pages 项目 `mcmamoo-consulting`，只由权威端（`origin`）的 Actions 触发；镜像端 workflow 有 `if: github.repository == 'benedictashford20-cmyk/mcmamoo-website'` 守卫生效。发布动作不包含在本脚本里。