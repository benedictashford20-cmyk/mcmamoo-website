#!/usr/bin/env bash
# 七端同步器：真合并 + 内容指纹门禁 + 禁止父树替换 + 非 force 推送 + 逐端回读
#
# 用法:
#   bash scripts/sync-seven-ends.sh check    # 只体检，不改动、不推送
#   bash scripts/sync-seven-ends.sh sync     # 真合并 → 门禁 → 推送七端 → 回读
#
# 规则（与 agent/git.md 一致）：
#   1. 领先原则：任何一端有我们没有的提交，必须真合并（git merge --no-ff），
#      禁止 --ours / --strategy=ours / union 拼树 / 手工 checkout 覆盖。
#   2. 禁止父树替换：合并结果的 tree 不得等于任一父提交的 tree（除非两父 tree 本来就相同）。
#   3. 内容指纹门禁：七端 main 的 tree SHA 必须一致；不一致即失败退出，不推送。
#   4. 提交门禁：git diff --cached --check 必须干净，且全库不得残留冲突标记。
#   5. 推送一律非 force；每端推送后 ls-remote 回读比对。

set -euo pipefail

REPO_ROOT="$(git rev-parse --show-toplevel)"
cd "$REPO_ROOT"

BRANCH="${BRANCH:-main}"
REMOTES=(origin github-seanlab github-daiyan007 gitee-daiomega gitee-seanlab gitlab mirror)
MODE="${1:-check}"
MARKERS='^(<<<<<<<|=======|>>>>>>>|\|\|\|\|\|\|\|)( |$|$)'

red()  { printf '\033[31m%s\033[0m\n' "$*"; }
grn()  { printf '\033[32m%s\033[0m\n' "$*"; }
ylw()  { printf '\033[33m%s\033[0m\n' "$*"; }
die()  { red "✗ $*"; exit 1; }

tree_of() { git rev-parse "$1^{tree}"; }
short()   { git rev-parse --short "$1"; }

# ---------- 0. 前置：工作区必须干净（脏树一律拒绝，避免把别人的改动卷进合并） ----------
if [ -n "$(git status --porcelain)" ]; then
  git status --short | sed 's/^/  /'
  die "工作区不干净，先提交或 stash 再同步（本脚本不接管未提交改动）"
fi

# ---------- 1. 拉取全部远端 ----------
echo "→ fetch 七端"
for r in "${REMOTES[@]}"; do
  git fetch -q --prune "$r" "+refs/heads/$BRANCH:refs/remotes/$r/$BRANCH" || die "fetch $r 失败"
done

# ---------- 2. 领先原则：落后端必须真合并 ----------
echo "→ 领先性检查"
for r in "${REMOTES[@]}"; do
  ref="refs/remotes/$r/$BRANCH"
  git rev-parse --verify -q "$ref" >/dev/null || { ylw "· $r 无 $BRANCH（跳过合并，仅推送）"; continue; }
  if git merge-base --is-ancestor "$ref" HEAD; then
    grn "· $r 已被本地包含（领先或相等）"
  else
    ylw "· $r 含本地没有的提交 → 真合并"
    [ "$MODE" = sync ] || die "$r 需要合并；check 模式不执行（去掉 check 重跑）"
    git merge --no-ff --no-edit "$ref" || {
      red "合并冲突，已停在冲突状态。请人工解决后执行："
      echo "  git add <文件>  &&  bash scripts/sync-seven-ends.sh check"
      exit 2
    }
    # 禁止父树替换：合并结果的 tree 不能等于任一父的 tree（父之间本就同 tree 除外）
    p1="$(git rev-parse HEAD^1)"; p2="$(git rev-parse HEAD^2)"; m="$(git rev-parse HEAD)"
    t1="$(tree_of "$p1")"; t2="$(tree_of "$p2")"; tm="$(tree_of "$m")"
    if [ "$t1" != "$t2" ] && { [ "$tm" = "$t1" ] || [ "$tm" = "$t2" ]; }; then
      die "检测到父树替换：合并结果 tree=$tm 等同某一父，说明一侧内容被整体丢弃"
    fi
    grn "  ↳ 合并提交 $(short "$m")，tree=$(short "$tm")"
  fi
done

# ---------- 3. 提交门禁：空白错误 + 冲突标记 ----------
echo "→ 提交门禁"
git diff --cached --check && grn "· diff --cached --check 干净" || die "暂存区有空白/冲突类错误，禁止提交"
# 未暂存但已跟踪的改动也一并扫
if git grep -nIE "$MARKERS" -- . ':(exclude)*.lock' ':(exclude)*.min.*' >/tmp/sync7-markers.txt 2>/dev/null; then
  cat /tmp/sync7-markers.txt | sed 's/^/  /' | head -20
  die "发现冲突标记残留，禁止提交"
else
  grn "· 无冲突标记残留"
fi
# 同时扫工作区未跟踪的文本文件（防止把 .orig/.rej 带进去）
if git status --porcelain | awk '$1=="??"{print $2}' | xargs -I{} sh -c 'test -f "{}" && grep -lIE "^<<<<<<< |^>>>>>>> " "{}" 2>/dev/null' | head -5 | grep -q .; then
  die "未跟踪文件含冲突标记"
fi

# ---------- 4. 推送前基线（仅供参考：此时各端本就落后于本地） ----------
echo "→ 推送前基线（落后属正常，不作为判定依据）"
local_tree="$(tree_of HEAD)"
printf "  %-16s %-10s %-10s\n" remote commit tree
for r in "${REMOTES[@]}"; do
  ref="refs/remotes/$r/$BRANCH"
  git rev-parse --verify -q "$ref" >/dev/null || { printf "  %-16s %-10s %-10s\n" "$r" "-" "-"; continue; }
  printf "  %-16s %-10s %-10s\n" "$r" "$(short "$ref")" "$(short "$(tree_of "$ref")")"
done
echo "  本地 main            $(short HEAD) $(short "$local_tree")"

# ---------- 5. 推送 + 回读 ----------
if [ "$MODE" != sync ]; then
  grn "check 完成：未推送。执行 'bash scripts/sync-seven-ends.sh sync' 落地。"
  exit 0
fi

echo "→ 推送七端（非 force）"
for r in "${REMOTES[@]}"; do
  git push -q "$r" "$BRANCH:$BRANCH" || die "推送 $r 失败（不重试、不 force，先人工排查）"
  grn "· $r 推送完成"
done

echo "→ 逐端 ls-remote 回读"
local_sha="$(git rev-parse HEAD)"; bad=0
for r in "${REMOTES[@]}"; do
  url="$(git remote get-url "$r")"
  got="$(git ls-remote "$url" "refs/heads/$BRANCH" | awk '{print $1}')"
  if [ "$got" = "$local_sha" ]; then
    printf "  ✓ %-16s %s\n" "$r" "$(git rev-parse --short "$got")"
  else
    printf "  ✗ %-16s %s (期望 %s)\n" "$r" "${got:-none}" "$(git rev-parse --short "$local_sha")"; bad=1
  fi
done
[ "$bad" = 0 ] && grn "七端回读 commit 一致：$(short "$local_sha")" || die "存在回读不一致的端"

# ---------- 6. 内容指纹硬门禁（推送后复验：七端 tree 必须等于本地树） ----------
echo "→ 内容指纹复验（推送后）"
for r in "${REMOTES[@]}"; do
  git fetch -q --prune "$r" "+refs/heads/$BRANCH:refs/remotes/$r/$BRANCH" || die "复验 fetch $r 失败"
done
fp_bad=0
for r in "${REMOTES[@]}"; do
  rt="$(tree_of "refs/remotes/$r/$BRANCH")"
  if [ "$rt" = "$local_tree" ]; then
    printf "  ✓ %-16s tree=%s\n" "$r" "$(short "$rt")"
  else
    printf "  ✗ %-16s tree=%s (期望 %s)\n" "$r" "$(short "$rt")" "$(short "$local_tree")"; fp_bad=1
  fi
done
[ "$fp_bad" = 0 ] || die "内容指纹门禁未通过：存在 tree 不一致的端（禁止收工）"
grn "内容指纹门禁通过：七端 tree=$(short "$local_tree")"