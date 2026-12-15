#!/bin/sh
# template-init.sh — 从本模板生成一个干净的新项目
#
# 用法: ./scripts/template-init.sh [--dry-run] [--force] [--branch <名称>] [--ask-license] <新项目路径>
# 例:   ./scripts/template-init.sh ../my-new-app
#       ./scripts/template-init.sh --branch master ../my-new-app
#       ./scripts/template-init.sh --ask-license ../my-new-app
#
# 行为:
#   - 复制 template/ 目录下的全部内容（白名单：只有 template/ 里的东西会进新项目）
#   - 复制阶段即跳过 .gitkeep 占位文件（模板仓库自身保留它们）；
#     只含占位文件的空目录（src / tests / scripts）仍会保留，只是里面没有占位文件
#   - 把 {{PROJECT_NAME}} 与 {{YEAR}} 占位符替换为实际值
#   - LICENSE 默认预置 MIT 正文；加 --ask-license 时改写为「许可证待选定」通知，
#     由 AI 助手在首次会话询问使用者选定后整份替换
#   - 在新目录初始化独立 git 仓库（默认分支 main，可用 --branch 指定 master）并做首次提交
set -eu

usage() {
  cat <<'EOF'
用法: template-init.sh [--dry-run] [--force] [--branch <名称>] [--ask-license] <新项目路径>

  --dry-run         只显示将做什么，不写入任何文件
  --force           允许写入已存在且非空的目标目录
  --branch <名称>   新仓库的默认分支名，默认 main；沿用 master 的仓库传 master
  --ask-license     不预置 MIT 正文，LICENSE 写为「许可证待选定」通知，
                    由 AI 助手在首次会话询问使用者后整份替换
  -h, --help        显示本帮助
EOF
}

DRY_RUN=0
FORCE=0
ASK_LICENSE=0
BRANCH=main
while [ "$#" -gt 0 ]; do
  case "$1" in
    --dry-run) DRY_RUN=1; shift ;;
    --force)   FORCE=1; shift ;;
    --ask-license) ASK_LICENSE=1; shift ;;
    --branch)
      [ "$#" -ge 2 ] || { echo "错误：--branch 需要一个分支名" >&2; exit 2; }
      BRANCH=$2; shift 2 ;;
    --branch=*)
      BRANCH=${1#--branch=}; shift ;;
    -h|--help) usage; exit 0 ;;
    --)        shift; break ;;
    -*)        echo "错误：未知参数 '$1'" >&2; usage >&2; exit 2 ;;
    *)         break ;;
  esac
done

[ "$#" -eq 1 ] || { echo "用法: $0 [--dry-run] [--force] [--branch <名称>] [--ask-license] <新项目路径>" >&2; exit 2; }

# 分支名交给 git 判定：main / master 都只是名字，不在这里维护白名单。
# git check-ref-format --branch 同时挡掉空串、'bad..name'、'refs/x' 这类非法输入。
git check-ref-format --branch "$BRANCH" >/dev/null 2>&1 \
  || { echo "错误：'$BRANCH' 不是合法分支名" >&2; exit 2; }

# ---- 路径基准：两个变量职责不同，不可混用 ----
# REPO_ROOT 安全检查的基准（整个模板仓库），用于拒绝「把新项目写进本仓库内」
# TPL_DIR   复制源（本仓库的 template/ 子目录）
# 混为一谈会导致 ./scripts/template-init.sh ./my-app 这类误操作被放过：
# 目标 REPO_ROOT/my-app 既不在 TPL_DIR 内，TPL_DIR 也不在其中，两道检查都会通过，
# 于是在模板仓库内部生成了一个嵌套 git 仓库，后续 git add -A 可能把它误提交进来。
REPO_ROOT=$(cd "$(dirname "$0")/.." && pwd -P)
TPL_DIR="$REPO_ROOT/template"
DST_ARG=$1

# ---- 模板源必须存在：缺失即报错，不回退到「复制仓库根目录」 ----
# 不回退的理由：回退等于恢复黑名单语义，产物里会重新出现 TEMPLATE.md / example /
# ci.yml 等工具层文件；而且回退分支会让 CI 察觉不到仓库布局已损坏。
# 这条检查放在 DRY_RUN 判断之前，--dry-run 也必须能报出布局损坏。
# 它同时是「cd 进可能不存在的目录」的唯一防线 —— 管道左侧的 cd 失败不会被
# set -e 捕获（实测退出码仍为 0），若此处不拦，脚本会静默产出空项目。
if [ ! -d "$TPL_DIR" ]; then
  echo "错误：找不到模板目录：$TPL_DIR" >&2
  echo "      仓库结构已损坏（重新克隆，或检查是否处于稀疏检出 / 迁移未完成状态）" >&2
  exit 5
fi

# Windows 绝对路径（如 C:\foo\bar）先转成 POSIX 路径，兼容 Git Bash / Cygwin
case "$DST_ARG" in
  [A-Za-z]:[\\/]*)
    if command -v cygpath >/dev/null 2>&1; then
      DST_ARG=$(cygpath -u "$DST_ARG")
    fi
    ;;
esac

# 从目标路径解析项目名（必须是叶目录名）
NAME=$(basename "$DST_ARG")
if [ -z "$NAME" ] || [ "$NAME" = "." ] || [ "$NAME" = "/" ] || [ "$NAME" = ".." ]; then
  echo "错误：无法从 '$DST_ARG' 解析出合法项目名" >&2
  exit 2
fi

# ---- 第一步：词法安全检查（此时尚未创建任何目录）----
case "$DST_ARG" in
  /*) DST_ABS="$DST_ARG" ;;
  *)  DST_ABS="$PWD/$DST_ARG" ;;
esac
# 去掉结尾多余的 "/"
while [ "${DST_ABS%/}" != "$DST_ABS" ]; do DST_ABS=${DST_ABS%/}; done
[ -n "$DST_ABS" ] || { echo "错误：无法解析目标路径：'$DST_ARG'" >&2; exit 2; }

# 目标路径不得是仓库自身或把仓库包进去（词法 + 解析后两处调用同一判定）
check_target_path() {
  case "$1" in
    "$REPO_ROOT"|"$REPO_ROOT"/*) echo "错误：目标不能是模板仓库自身或其子目录：$1" >&2; exit 3 ;;
  esac
  case "$REPO_ROOT" in
    "$1"/*) echo "错误：模板仓库位于目标目录之内，无法安全复制：$REPO_ROOT" >&2; exit 3 ;;
  esac
}
check_target_path "$DST_ABS"

# ---- 第二步：解析父目录并校验一次（覆盖符号链接等）----
# --dry-run 承诺不写任何文件，所以父目录不存在时只按词法路径校验与展示，不做 mkdir。
# 真正创建父目录放到 dry-run 分支之后，创建后再规范化并复检一次。
DST_PARENT=$(dirname "$DST_ABS")
if [ -d "$DST_PARENT" ]; then
  DST_PARENT=$(cd "$DST_PARENT" && pwd -P)
  DST="$DST_PARENT/$NAME"
  check_target_path "$DST"
else
  DST="$DST_ABS"
fi

if [ -e "$DST" ] && [ "$FORCE" -ne 1 ] \
   && [ -n "$(find "$DST" -mindepth 1 -maxdepth 1 -print -quit 2>/dev/null)" ]; then
  echo "错误：目标已存在且非空：$DST（如需写入请加 --force）" >&2
  exit 4
fi

YEAR=$(date +%Y)
echo "仓库:   $REPO_ROOT"
echo "模板:   $TPL_DIR"
echo "目标:   $DST"
echo "项目名: $NAME"
echo "年份:   $YEAR"
echo "分支:   $BRANCH"
if [ "$ASK_LICENSE" -eq 1 ]; then
  echo "许可证: 待选定（生成后由 AI 询问）"
else
  echo "许可证: MIT"
fi

if [ "$DRY_RUN" -eq 1 ]; then
  echo "(dry-run：不写入任何文件)"
  exit 0
fi

# ---- 非 dry-run：此时才创建父目录，再规范化复检一次（覆盖符号链接等）----
PARENT_CREATED=0
if [ ! -d "$DST_PARENT" ]; then PARENT_CREATED=1; fi
mkdir -p "$DST_PARENT"
DST_PARENT=$(cd "$DST_PARENT" && pwd -P)
DST="$DST_PARENT/$NAME"
check_target_path "$DST"

# 失败回滚：新建目标在复制或初始化 git 阶段失败时清理，避免留下半成品目录，
# 让重跑被「目标已存在且非空」挡住。已存在的目录（含 --force 复用）不属于本次创建，不删。
CREATED_DST=0
rollback_on_fail() {
  rc=$?
  if [ "$rc" -ne 0 ] && [ "$CREATED_DST" -eq 1 ]; then
    rm -rf "$DST" >/dev/null 2>&1 || true
    printf '错误：生成中断，已清理本次新建的半成品目录：%s\n' "$DST" >&2
  fi
  if [ "$rc" -ne 0 ] && [ "$PARENT_CREATED" -eq 1 ]; then
    rmdir "$DST_PARENT" >/dev/null 2>&1 || true
  fi
  exit "$rc"
}
trap rollback_on_fail 0
trap 'exit 129' 1
trap 'exit 130' 2
trap 'exit 143' 15

# ---- 复制目录树 ----
# 复制源是白名单：只有 template/ 下的内容会进新项目。
# 工具层文件（TEMPLATE.md / example/ / 本脚本 / ci.yml / 根 README 等）物理上
# 不在 template/ 里，因此「新增一个工具层文件」不需要改脚本，「新增一个 payload
# 文件」也不需要改脚本 —— 这是本脚本最重要的性质。
# 剪枝列表只剩 3 项：
#   .gitkeep   占位文件只服务于模板仓库自身（让 Git 能跟踪空目录）；
#              这里在复制阶段就跳过，所以模板仓库里保留、产物里没有
#   .git / .workbuddy   纵深防御，不是主要机制（正常情况下它们不在 template/ 里）。
#              保留是为了万一有人误放进 template/，代价不至于变成复制整个版本库。
#              不要因为「排除了它们」就以为这还是黑名单。
# 实现说明：按目录树逐项复制（find 先输出目录、后输出其中的文件），
# 因此"只含占位文件的空目录"（src/、tests/、scripts/）依然会被 mkdir 出来 ——
# 目录约定留在产物里，占位文件不留。
if [ -e "$DST" ]; then DST_EXISTED=1; else DST_EXISTED=0; fi
mkdir -p "$DST"
if [ "$DST_EXISTED" -eq 0 ]; then CREATED_DST=1; fi
(
  cd "$TPL_DIR" && find . \
    \( -name .git -o -name .workbuddy -o -name .gitkeep \) -prune -o -print
) | while IFS= read -r rel; do
  if [ -d "$TPL_DIR/$rel" ]; then
    mkdir -p "$DST/$rel"
  else
    cp -a "$TPL_DIR/$rel" "$DST/$rel"
  fi
done

# ---- 替换占位符（awk 字面替换：免转义、跨平台、无需 perl）----
export NAME YEAR
replace_placeholders() {
  awk '
    function lit(s, pat, rep,   out, rest, i, n) {
      n = length(pat); out = ""; rest = s
      while ((i = index(rest, pat)) > 0) {
        out = out substr(rest, 1, i - 1) rep
        rest = substr(rest, i + n)
      }
      return out rest
    }
    BEGIN { name = ENVIRON["NAME"]; year = ENVIRON["YEAR"] }
    {
      line = lit($0, "{{PROJECT_NAME}}", name)
      line = lit(line, "{{YEAR}}", year)
      print line
    }' "$1"
}

# 只改文本文件，并跳过 .git：
#   - grep -I 把含 NUL 的二进制视作不匹配，避免 awk 重写损坏图片 / 字体 / 压缩对象
#   - --force 复用时目标里已有 .git/，占位符替换不得碰版本库内部
find "$DST" \( -name .git -prune \) -o -type f ! -name '*.template-init.tmp' -print | while IFS= read -r f; do
  if grep -I -F -q '{{' "$f" 2>/dev/null; then
    tmp="$f.template-init.tmp"
    replace_placeholders "$f" > "$tmp" && mv "$tmp" "$f"
  fi
done

# ---- --ask-license：LICENSE 改为待选定通知 ----
# 默认保留复制来的 MIT 正文；开启后整份改写，由 AI 在项目首次会话询问使用者。
# 写在 git add 之前，首次提交里就是待选定状态。
if [ "$ASK_LICENSE" -eq 1 ]; then
  cat > "$DST/LICENSE" <<EOF
许可证待选定

本项目尚未选定许可证。由 AI 助手先询问使用者要采用哪一个，再把本文件整份替换为该许可证的官方正文。

常用选项：
- MIT（默认）：宽松；保留版权与许可声明即可商用、修改、闭源分发
- Apache-2.0：宽松；另含专利授权与修改声明要求
- BSD-3-Clause：宽松；不得用作者名义为衍生品背书
- GPL-3.0：强著佐权；分发衍生作品须同样以 GPL-3.0 开放源码
- 专有（All rights reserved）：保留全部权利，不授予他人复用许可

选定后同一回合同步：
1. 本文件：整份替换为所选许可证的官方正文（从官方站点取得全文，不手写节选）；版权行写 Copyright (c) $YEAR $NAME contributors
2. README.md 与 CONTRIBUTING.md：把「本项目采用 MIT 许可证，详见 [LICENSE](LICENSE)。」改为所选许可证（这两处目前只是模板默认文案）；选 MIT 则不用改
3. THIRD-PARTY.md：把「（默认 MIT）」改为所选许可证；选 MIT 则不用改
EOF
fi

# ---- 初始化独立 git 仓库（默认分支 $BRANCH）----
cd "$DST"
if ! git init -q -b "$BRANCH" 2>/dev/null; then
  git init -q
  git symbolic-ref HEAD "refs/heads/$BRANCH"
fi

if ! git config user.email >/dev/null 2>&1; then
  git config user.email "you@example.com"
  git config user.name "your-name"
fi

git add -A
# --force 复用已有项目时若内容无变化，git commit 会以「无内容可提交」返回 1；
# 没有暂存差异时跳过提交，不让已完成的复制以失败收场。
if ! git diff --cached --quiet; then
  git commit -q -m "chore: initialize project from template"
fi

if [ "$ASK_LICENSE" -eq 1 ]; then
  echo "✓ 已创建 $DST（独立 git 仓库，默认分支 $BRANCH，占位符已替换；LICENSE 为待选定通知，生成后由 AI 询问）"
else
  echo "✓ 已创建 $DST（独立 git 仓库，默认分支 $BRANCH，占位符已替换）"
fi
