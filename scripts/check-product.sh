#!/bin/sh
# check-product.sh — 生成产物并断言它的结构
#
# 为什么单独一个脚本：这些断言的执行对象是「生成出来的目录」，不是本仓库自身。
# 断言写在 ci.yml 里就只能靠 CI 复现，本地改模板的人无从验证。
#
# 覆盖：生成 → 目录与占位符 → 白名单反向断言 → payload 正向断言 →
#       可执行位 → 产物自身门禁 → 行尾属性 → 产物内文档死链
set -eu

ROOT=$(cd "$(dirname "$0")/.." && pwd -P)
cd "$ROOT"

fail=0
bad() { printf '  ✗ %s\n' "$1"; fail=1; }
ok() { printf '  ✓ %s\n' "$1"; }

T=$(mktemp -d)
trap 'rm -rf "$T" >/dev/null 2>&1 || true' 0

DST="$T/newproj"

printf '产物结构（scripts/check-product.sh）\n'

# ---- 生成 ----
# --dry-run 的契约是「不写入任何文件」：父目录不存在时连父目录也不能创建
DRY_TARGET="$T/dryrun-parent/newproj"
if ./scripts/template-init.sh --dry-run "$DRY_TARGET" >/dev/null 2>&1 \
   && [ ! -e "$T/dryrun-parent" ] && [ ! -e "$DRY_TARGET" ]; then
  ok "--dry-run 成功且不创建任何目录 / 文件"
else
  bad "template-init.sh --dry-run 失败，或创建了目录 / 文件（违反不写文件的契约）"
fi
if ./scripts/template-init.sh "$DST" >/dev/null 2>&1; then
  ok "template-init.sh 生成产物"
else
  bad "template-init.sh 执行失败"
  printf '\n产物结构未通过，后续断言跳过。\n' >&2
  exit 1
fi

# ---- 占位文件和空目录 ----
n=$(find "$DST" -name '.gitkeep' -not -path '*/.git/*' | wc -l | tr -d ' ')
if [ "$n" -eq 0 ]; then ok "产物不含 .gitkeep"; else bad "产物里有 $n 个 .gitkeep"; fi
for d in src tests scripts; do
  if [ -d "$DST/$d" ]; then ok "产物有 $d/"; else bad "产物缺少目录：$d"; fi
done

# ---- 占位符 ----
if grep -rqE '\{\{(PROJECT_NAME|YEAR)\}\}' "$DST" --exclude-dir=.git 2>/dev/null; then
  bad "产物仍有未替换的 {{PROJECT_NAME}} / {{YEAR}}"
else
  ok "占位符已全部替换"
fi
# 第三套占位符会原样留在每个新项目里，这里显式断言没有漏网
if grep -rqE '\{\{[A-Z_]+\}\}' "$DST" --exclude-dir=.git 2>/dev/null; then
  bad "产物里出现非约定的 {{…}} 占位符（生成器只替换 PROJECT_NAME / YEAR）"
else
  ok "产物无其它 {{…}} 占位符"
fi

# ---- 默认分支 ----
b=$(git -C "$DST" branch --show-current)
if [ "$b" = "main" ]; then ok "默认分支为 main"; else bad "默认分支是 $b，不是 main"; fi
./scripts/template-init.sh --branch master "$T/newproj-master" >/dev/null 2>&1
b=$(git -C "$T/newproj-master" branch --show-current 2>/dev/null || printf '')
if [ "$b" = "master" ]; then ok "--branch master 生效"; else bad "--branch master 未生效（当前 $b）"; fi
if ./scripts/template-init.sh --branch 'bad..name' "$T/newproj-bad" >/dev/null 2>&1; then
  bad "非法分支名未被拒绝"
else
  ok "非法分支名被拒绝"
fi

# ---- --force 复用已有项目 ----
# 占位符替换只改文本文件、不碰 .git：含 NUL 的二进制与版本库内部必须原样保留。
BIN="$DST/blob.bin"
printf 'abc\000{{PROJECT_NAME}}\000\377\376' > "$BIN"
BIN_SUM=$(cksum < "$BIN")
printf '{{PROJECT_NAME}}\n' > "$DST/.git/placeholder-probe"
if ./scripts/template-init.sh --force "$DST" >/dev/null 2>&1 \
   && [ "$(cksum < "$BIN")" = "$BIN_SUM" ] \
   && grep -qF '{{PROJECT_NAME}}' "$DST/.git/placeholder-probe"; then
  ok "--force 复用：二进制与 .git 内部不被占位符替换改写"
else
  bad "--force 复用改写了二进制文件或 .git 内部，或命令失败"
fi
rm -f "$DST/.git/placeholder-probe" "$BIN"

# ---- 失败回滚：新建目标在初始化 git 阶段失败时不得留下半成品目录 ----
# 用临时全局配置让 commit 触发不存在的签名程序；目标若未清理，下次重跑会被非空目录挡住。
FAIL_DST="$T/failproj"
printf '[commit]\n\tgpgsign = true\n[gpg]\n\tprogram = false\n' > "$T/gitconfig-fail"
if GIT_CONFIG_GLOBAL="$T/gitconfig-fail" GIT_CONFIG_NOSYSTEM=1 \
   ./scripts/template-init.sh "$FAIL_DST" >/dev/null 2>&1; then
  bad "模拟 git commit 失败时 template-init 仍成功（测试前提失效）"
elif [ ! -e "$FAIL_DST" ]; then
  ok "template-init 生成失败时回滚新建目标，不留半成品"
else
  bad "template-init 失败后留下半成品目录：$FAIL_DST"
fi

# ---- 许可证：默认 MIT；--ask-license 留待 AI 询问 ----
if grep -q '^MIT License' "$DST/LICENSE" && ! grep -q '许可证待选定' "$DST/LICENSE"; then
  ok "默认产物 LICENSE 为 MIT 正文"
else
  bad "默认产物 LICENSE 不是 MIT 正文，或混入待选定通知"
fi
ASK_DST="$T/newproj-ask"
if ./scripts/template-init.sh --ask-license "$ASK_DST" >/dev/null 2>&1; then
  ok "--ask-license 生成产物"
else
  bad "--ask-license 生成失败"
fi
if grep -q '许可证待选定' "$ASK_DST/LICENSE" 2>/dev/null && ! grep -q '^MIT License' "$ASK_DST/LICENSE" 2>/dev/null; then
  ok "--ask-license 产物的 LICENSE 是待选定通知"
else
  bad "--ask-license 产物的 LICENSE 不是待选定通知"
fi
if grep -rqE '\{\{[A-Z_]+\}\}' "$ASK_DST" --exclude-dir=.git 2>/dev/null; then
  bad "--ask-license 产物出现未替换 / 非约定占位符"
else
  ok "--ask-license 产物无占位符残留"
fi
if ( cd "$ASK_DST" && ./scripts/check-ready.sh ) >"$T/ask-ready.out" 2>&1; then
  bad "--ask-license 产物通过了就绪检查（许可证待选定应判未就绪）"
elif grep -q '许可证待选定' "$T/ask-ready.out"; then
  ok "--ask-license 产物未就绪，check-ready 指出许可证待选定"
else
  bad "--ask-license 产物的 check-ready 未指出许可证待选定"
fi
# 换掉许可证却没同步文档表述：check-ready 必须指出残留的 MIT 文案
printf 'Apache License 2.0\n' > "$ASK_DST/LICENSE"
if ( cd "$ASK_DST" && ./scripts/check-ready.sh ) >"$T/ask-ready-stale.out" 2>&1; then
  bad "LICENSE 换成非 MIT 后，残留 MIT 文案的产物仍通过就绪检查"
elif grep -q '仍写着 MIT' "$T/ask-ready-stale.out"; then
  ok "许可证改为非 MIT 但文档未同步时，check-ready 指出残留 MIT 文案"
else
  bad "许可证改为非 MIT 后，check-ready 未指出残留 MIT 文案"
fi

# ---- 白名单反向断言：工具层文件不得进入产物 ----
# 复制源是 template/，这些文件物理上就不在复制源里。
# 不要把 .github/pull_request_template.md 加进本清单 —— 产物里有 payload 自带的同名文件。
leak=""
for f in template TEMPLATE.md payload.txt example scripts/template-init.sh \
         .github/workflows/ci.yml .workbuddy; do
  [ ! -e "$DST/$f" ] || leak="$leak
$f"
done
if [ -z "$leak" ]; then ok "产物不含工具层文件"; else bad "产物泄露了工具层文件：$leak"; fi
# 工程文档在 .agents/，docs/ 全归使用者，模板不预置
if [ ! -e "$DST/docs" ]; then ok "产物不预置 docs/"; else bad "产物不应预置 docs/"; fi

# ---- 正向断言：payload 必须真的复制到位 ----
# 只有反向断言时，复制阶段整体失效会全绿通过，所以逐个确认关键文件存在。
miss=""
for f in README.md AGENTS.md ROADMAP.md CONTRIBUTING.md CHANGELOG.md LICENSE \
         THIRD-PARTY.md .gitignore .gitattributes \
         .github/workflows/build.yml .github/pull_request_template.md \
         .githooks/pre-commit .githooks/pre-push \
         scripts/check-all.sh scripts/check-fast.sh scripts/check-ready.sh \
         scripts/detect-toolchain.sh scripts/spec-draft.sh scripts/log-archive.sh \
         scripts/context-budget.sh \
         logs/README.md \
         tools/README.md \
         .agents/workflow.md .agents/roadmap/README.md .agents/roadmap/archive/roadmap.md .agents/spec-template.md .agents/spec-draft.conf \
         .agents/specs/README.md .agents/test-cmd .agents/lint-cmd \
         .agents/architecture.md .agents/configuration.md .agents/definition-of-done.md \
         .agents/releasing.md .agents/extension-points.md .agents/skills/README.md \
         .agents/local-tooling.md \
         .agents/skills/project-onboarding/SKILL.md \
         .agents/adr/README.md .agents/adr/0001-record-architecture-decisions.md \
         .agents/adr/0002-spec-draft-script.md; do
  [ -f "$DST/$f" ] || miss="$miss
$f"
done
if [ -z "$miss" ]; then ok "payload 文件全部到位"; else bad "产物缺少文件：$miss"; fi

[ -d "$DST/.github/workflows" ] || bad "产物缺少 .github/workflows"
n=$(find "$DST/.github/workflows" -mindepth 1 -maxdepth 1 2>/dev/null | wc -l | tr -d ' ')
if [ "$n" -eq 1 ]; then ok "产物只有 build.yml 一个 workflow"; else bad "产物里 workflow 数为 $n，应为 1"; fi

# ---- 可执行位（Windows 上本地测不出，这里连权限一起验证）----
for f in scripts/check-all.sh scripts/check-fast.sh scripts/check-ready.sh \
         scripts/detect-toolchain.sh scripts/spec-draft.sh scripts/log-archive.sh \
         scripts/context-budget.sh \
         .githooks/pre-commit .githooks/pre-push; do
  if [ -x "$DST/$f" ]; then ok "可执行位 $f"; else bad "产物里 $f 没有可执行位"; fi
done

# ---- 产物自身的门禁必须能跑 ----
# CHECK_FAST_DIFF_BASE 显式钉 HEAD：CI 传进来的 merge-base 属于工具层仓库，
# 在产物的独立 git 仓里不存在，泄进来只会误报「基准不可解析」。
if ( cd "$DST" && CHECK_FAST_DIFF_BASE=HEAD ./scripts/check-all.sh >/dev/null 2>&1 ); then
  ok "产物初始状态通过自己的 check-all"
else
  bad "产物初始状态过不了自己的 check-all"
  ( cd "$DST" && CHECK_FAST_DIFF_BASE=HEAD ./scripts/check-all.sh ) >&2 || true
fi

# 负向断言：骨架未填实前，就绪检查必须红。永远绿的检查等于没有检查。
if ( cd "$DST" && ./scripts/check-ready.sh >/dev/null 2>&1 ); then
  bad "新产物竟然通过了就绪检查（检查退化为永远通过）"
else
  ok "新产物未就绪，就绪检查按预期失败"
fi

# ---- 行尾属性 ----
if diff -q .gitattributes template/.gitattributes >/dev/null 2>&1; then
  ok "两份 .gitattributes 一致"
else
  bad "根 .gitattributes 与 template/.gitattributes 不一致"
fi
if git check-attr eol -- scripts/template-init.sh | grep -q 'eol: lf'; then
  ok "scripts/template-init.sh 被 eol=lf 覆盖"
else
  bad "scripts/template-init.sh 未被 eol=lf 覆盖"
fi
if git -C "$DST" check-attr eol -- scripts/check-all.sh | grep -q 'eol: lf'; then
  ok "产物内脚本为 eol=lf"
else
  bad "产物内脚本未被 eol=lf 覆盖"
fi

# ---- 产物内文档引用 ----
# 生成本身不校验引用：payload 里的文件被复制进新项目后，任何指向「不随模板复制」
# 的文件的引用都会变成死链（历史上 TEMPLATE.md 就因此在每个新项目里都是死链）。
#
# 两种写法判定不同，这是刻意的：
#   1) Markdown 链接 ](path)：断言「这个文件存在」，不存在即死链；
#   2) 反引号 `path`：举例或命令，允许指向运行期才有的东西。
#
# 反引号路径的豁免（都不判）：
#   src/ tests/ logs/ 开头   新产物本来就没有代码与日志，文档里写的都是例子
#   以 / 结尾                目录可能在运行期由脚本创建（如 .agents/specs/archive/）
#   ./scripts/x.sh           通用示例名，不是真脚本
#   .claude/ .cursor/        其他 AI 工具的目录约定，仓库不预置
#   NNNN-* / *.example       占位文件名
#   含 * { < $ ~ 的 token    通配符与模板变量，不是路径
#
# 已知代价：真实文件引用若写成反引号，断掉也判不出来。要判就写成链接。
BT=$(printf '\140')
dead=$( cd "$DST" && find . -name '*.md' -not -path './.git/*' | while IFS= read -r f; do
          d=$(dirname "$f")
          {
            grep -o '](\([^)]*\))' "$f" 2>/dev/null | sed 's/^](//; s/)$//' | sed 's/^/L /'
            grep -o "${BT}[A-Za-z0-9_.-]*/[A-Za-z0-9_./-]*${BT}" "$f" 2>/dev/null | tr -d "$BT" | sed 's/^/C /'
          } | sort -u | while IFS= read -r item; do
            kind=${item%% *}
            l=${item#* }
            base="${l%%#*}"
            case "$base" in
              http*|mailto:*|"") continue ;;
              NNNN-*|*.example) continue ;;
            esac
            if [ "$kind" = "C" ]; then
              case "$base" in
                *'*'*|*'{'*|*'<'*|*'$'*|*'~'*) continue ;;
                src/*|tests/*|logs/*) continue ;;
                */) continue ;;
                ./scripts/x.sh|scripts/x.sh) continue ;;
                .claude/*|.cursor/*) continue ;;
              esac
            fi
            [ -e "$d/$base" ] || [ -e "$base" ] || printf '%s → %s\n' "${f#./}" "$l"
          done
        done )
[ -z "$dead" ] || dead=$(printf '%s\n' "$dead" | sort -u)
if [ -z "$dead" ]; then
  ok "产物内文档引用全部可达"
else
  bad "产物内存在死链：
$dead"
fi

printf '\n'
if [ "$fail" -ne 0 ]; then
  printf '产物结构未通过。\n' >&2
  exit 1
fi
printf '产物结构全部通过。\n'
