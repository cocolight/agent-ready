#!/bin/sh
# check-fast.sh — 技术栈无关的快速门禁
#
# 由 .githooks/pre-commit 与 CI 共同调用：同一份断言，不各写一遍。
# 只拒绝，不修改任何文件；全量检查，不做增量。
# 项目根默认按本脚本位置推导（scripts/ 的上级），因此在任何 cwd 调用都作用于同一个项目。
# 检查别的目录时用 --root 指定，断言完全相同。
#
# 用法: check-fast.sh [--no-hints] [--root <目录>]
#   --no-hints     跳过提示级检查（不跳过阻断级断言）
#   --root <目录>  指定被检查的项目根，默认本脚本所在项目的根
set -eu

ROOT_OPT=""
HINTS=1
while [ "$#" -gt 0 ]; do
  case "$1" in
    --no-hints) HINTS=0; shift ;;
    --root)
      [ "$#" -ge 2 ] || { printf '错误：--root 需要一个目录\n' >&2; exit 2; }
      ROOT_OPT=$2; shift 2 ;;
    --root=*) ROOT_OPT=${1#--root=}; shift ;;
    -h|--help)
      printf '用法: check-fast.sh [--no-hints] [--root <目录>]\n\n'
      printf '  --no-hints     跳过提示级检查（不跳过阻断级断言）\n'
      printf '  --root <目录>  指定被检查的项目根，默认本脚本所在项目的根\n'
      exit 0 ;;
    *) printf '错误：未知参数 %s\n' "$1" >&2; exit 2 ;;
  esac
done

if [ -n "$ROOT_OPT" ]; then
  [ -d "$ROOT_OPT" ] || { printf '错误：--root 指向的目录不存在：%s\n' "$ROOT_OPT" >&2; exit 2; }
  ROOT=$(cd "$ROOT_OPT" && pwd -P)
else
  ROOT=$(cd "$(dirname "$0")/.." && pwd -P)
fi
cd "$ROOT"

# 提示级检查有误报可能（纯改名、只改注释）。做成阻断会训练人绕过门禁，
# 所以只提示并给开关；阻断级断言没有开关。

fail=0
bad() { printf '  ✗ %s\n' "$1"; fail=1; }
ok() { printf '  ✓ %s\n' "$1"; }

# 规格头部的模块状态（读取第一处 `- 模块状态：draft|baseline` 并去空白）
spec_status() {
  grep -m1 '^- 模块状态：' "$1" 2>/dev/null | sed 's/^- 模块状态： *//' | tr -d ' ' || true
}

# 1. 常驻上下文体积：AGENTS.md 每次会话必读，体积即上下文预算
if [ -f AGENTS.md ]; then
  n=$(wc -l < AGENTS.md | tr -d ' ')
  if [ "$n" -le 200 ]; then
    ok "AGENTS.md $n 行（上限 200）"
  else
    bad "AGENTS.md $n 行，超过 200：拆分到 .agents/，本文件只留入口与红线"
  fi
fi

# 按字符计数：同一条中文在 UTF-8 下 1 字符 3 字节，必须用按字符的 wc -m。
# 逐个探测可用的 UTF-8 locale（C.UTF-8 在 macOS 上不存在），避免硬编码后按字节误报；
# 都不可用时退回当前环境计数，C locale 下按字节只严不松，不会放过超长条目。
utf8_wc_m() {
  for loc in C.UTF-8 C.utf8 en_US.UTF-8; do
    if [ "$(printf '\344\270\255' | LC_ALL="$loc" wc -m 2>/dev/null | tr -d ' ')" = "1" ]; then
      LC_ALL="$loc" wc -m
      return 0
    fi
  done
  wc -m
}

# 2. CHANGELOG 条目体积：条目即发布说明
if [ -f CHANGELOG.md ]; then
  long=$(grep '^[[:space:]]*- ' CHANGELOG.md 2>/dev/null | while IFS= read -r line; do
           n=$(printf '%s' "$line" | utf8_wc_m | tr -d ' ')
           [ "$n" -le 150 ] || printf '%s 字符：%s\n' "$n" "$line"
         done) || true
  if [ -z "$long" ]; then
    ok "CHANGELOG 条目均 ≤150 字符"
  else
    bad "CHANGELOG 条目超 150 字符：
$long"
  fi
fi

# 3. .agents/ 下每篇文档都必须在 AGENTS.md §1 路由表出现，否则等于死文档。
#    adr/、specs/、lessons/ 是集合目录，入口在路由表，条目由各自 README 索引；
#    roadmap/ 的 README 与归档索引本身必须进路由表，活跃 / 归档方案由 3b 的索引断言兜住；
#    skills/ 不豁免：一份 skill 就是一篇要能被路由到的文档。
if [ -d .agents ] && [ -f AGENTS.md ]; then
  missing=$(find .agents -path .agents/worktrees -prune -o -name '*.md' -print | sed 's|^\.agents/||' | sort | while IFS= read -r f; do
              case "$f" in
                adr/*|specs/*|lessons/*) continue ;;
                roadmap/*)
                  case "$f" in
                    roadmap/README.md|roadmap/archive/roadmap.md) ;;
                    *) continue ;;
                  esac ;;
              esac
              grep -qF ".agents/$f" AGENTS.md || printf '.agents/%s\n' "$f"
            done)
  if [ -z "$missing" ]; then
    ok ".agents/ 下文档均在 AGENTS.md §1 路由表内"
  else
    bad "这些文件未进 AGENTS.md §1 路由表：
$missing"
  fi
fi

# 3b. roadmap/ 的单项方案由索引登记，不逐篇写进 AGENTS.md。
#     活跃方案必须被根 ROADMAP.md 链接；归档方案必须被 archive/roadmap.md 链接；
#     两份索引里指向 roadmap 目录的本地链接必须存在。
plan_bad=""
if [ -f ROADMAP.md ]; then
  for f in .agents/roadmap/*.md; do
    [ -f "$f" ] || continue
    if [ "$f" = ".agents/roadmap/README.md" ]; then continue; fi
    grep -qF "]($f)" ROADMAP.md || plan_bad="$plan_bad
$f 未在 ROADMAP.md 的「方案」列登记"
  done
  while IFS= read -r link; do
    [ -n "$link" ] || continue
    if [ ! -f "$link" ]; then
      plan_bad="$plan_bad
ROADMAP.md 的方案链接指向不存在的文件：$link"
    fi
  done <<EOF
$(grep -oE '\]\(\.agents/roadmap/[A-Za-z0-9._/-]+\.md(#[^)]*)?\)' ROADMAP.md | sed -E 's/^\]\(//; s/\)$//; s/#.*$//' || true)
EOF
fi
if [ -f .agents/roadmap/archive/roadmap.md ]; then
  for f in .agents/roadmap/archive/*.md; do
    [ -f "$f" ] || continue
    if [ "$f" = ".agents/roadmap/archive/roadmap.md" ]; then continue; fi
    base=${f##*/}
    grep -qF "]($base)" .agents/roadmap/archive/roadmap.md || plan_bad="$plan_bad
$f 未在 archive/roadmap.md 登记"
  done
  while IFS= read -r base; do
    [ -n "$base" ] || continue
    if [ ! -f ".agents/roadmap/archive/$base" ]; then
      plan_bad="$plan_bad
archive/roadmap.md 的方案链接指向不存在的文件：$base"
    fi
  done <<EOF
$(grep -oE '\]\([^)]+\.md(#[^)]*)?\)' .agents/roadmap/archive/roadmap.md | sed -E 's/^\]\(//; s/\)$//; s/#.*$//' | grep -Ev '^\.\./|^/|^[A-Za-z][A-Za-z0-9+.-]*:' || true)
EOF
fi
if [ -z "$plan_bad" ]; then
  ok "路线图单项方案均由路线图或归档索引登记"
else
  bad "路线图单项方案索引有误：$plan_bad"
fi

# 4. skill frontmatter：没有 name / description 的 skill 无法被 AI 匹配到
if [ -d .agents/skills ]; then
  errs=""
  total=0
  for f in .agents/skills/*/SKILL.md; do
    [ -f "$f" ] || continue
    total=$((total + 1))
    if ! head -n 20 "$f" | grep -q '^name:'; then errs="$errs
$f 缺 frontmatter 字段 name"; fi
    if ! head -n 20 "$f" | grep -q '^description:'; then errs="$errs
$f 缺 frontmatter 字段 description"; fi
  done
  if [ -z "$errs" ]; then
    ok "skill frontmatter（$total 个，字段齐全）"
  else
    bad "skill frontmatter 不合契约：$errs"
  fi
fi

# 5. 命令引用：AGENTS.md §2 表里的脚本路径必须存在。
#    写了命令却指向不存在的脚本，AI 只会照抄失败，或者谎称「已跑过」。
#    只认反引号里以 ./ 或 scripts/ 开头的 token（由任务运行器解析路径的命令不在此列）。
#    含通配符的 token 是示例，跳过。
if [ -f AGENTS.md ]; then
  # 反引号写成八进制转义：单引号里直接写会被 shellcheck 判为命令替换（SC2016）
  BT=$(printf '\140')
  cmd_missing=$(awk '/^## 2[. ]/ { inn = 1; next } /^## / { inn = 0 } inn' AGENTS.md \
    | grep -o "[$BT][^$BT]*[$BT]" | tr -d "$BT" \
    | while IFS= read -r token; do
        # 按空格切开，取命令与它的第一个参数（shellcheck 会报有意为之的分词）
        # shellcheck disable=SC2086
        set -- $token
        p=${1:-}
        case "$p" in
          *'*'*|*'{'*|*'<'*|*'$'*|*'~'*|'') continue ;;
        esac
        case "$p" in
          ./*|scripts/*) [ -e "$p" ] || printf '%s\n' "$p" ;;
        esac
      done) || true
  if [ -z "$cmd_missing" ]; then
    ok "AGENTS.md §2 命令引用的脚本都存在"
  else
    bad "AGENTS.md §2 引用了不存在的脚本：
$cmd_missing"
  fi
fi

# 6. 规格完整性：每份规格必须含四个关键小节，模块状态只能是 draft / baseline。
#    缺「非目标」是最常见的问题：只写正向功能、不排除边界，AI 就会自行脑补。
if [ -d .agents/specs ]; then
  spec_err=""
  spec_n=0
  for f in .agents/specs/*.md; do
    [ -f "$f" ] || continue
    case "$f" in
      */specs/README.md|*/specs/template.md) continue ;;
    esac
    spec_n=$((spec_n + 1))
    for sec in 目标 非目标 验收用例 变更记录; do
      grep -q "^## $sec" "$f" || spec_err="$spec_err
$f 缺小节：## $sec"
    done
    st=$(spec_status "$f")
    case "$st" in
      draft|baseline) ;;
      *) spec_err="$spec_err
$f 模块状态非法：'$st'（只能是 draft 或 baseline）" ;;
    esac
  done
  if [ -z "$spec_err" ]; then
    ok "specs/ 规格完整性（$spec_n 份）"
  else
    bad "规格不合契约：$spec_err"
  fi

  # 7. baseline 规格的验收用例必须写明对应测试：规格里有、测试里没有，等于契约无法验证。
  #    draft 阶段允许留空。
  test_err=""
  for f in .agents/specs/*.md; do
    [ -f "$f" ] || continue
    case "$f" in
      */specs/README.md|*/specs/template.md) continue ;;
    esac
    st=$(spec_status "$f")
    [ "$st" = "baseline" ] || continue
    empt=$(awk '
      /^## 验收用例/ { insec = 1; next }
      /^## / { insec = 0 }
      insec && /^\| *AC-/ {
        line = $0
        sub(/\| *$/, "", line)
        n = split(line, a, "|")
        v = a[n]
        gsub(/^ +| +$/, "", v)
        if (v == "") print $0
      }' "$f")
    [ -z "$empt" ] || test_err="$test_err
$f 有验收用例未填「对应测试」：
$empt"
  done
  if [ -z "$test_err" ]; then
    ok "baseline 规格的验收用例均有对应测试"
  else
    bad "baseline 规格不完整：$test_err"
  fi

  # 7b. 「对应测试」不能只是文本：文件要存在、测试名要在该文件里出现。
  #     只判 baseline。draft 允许先把用例写出来、测试随后补。
  #     只验「名字在该文件出现过」，不验它真是测试、也没被执行 ——
  #     那属于测试强度问题，机械判定不了，留给 review。
  BT=$(printf '\140')
  ref_err=""
  for f in .agents/specs/*.md; do
    [ -f "$f" ] || continue
    case "$f" in
      */specs/README.md|*/specs/template.md) continue ;;
    esac
    st=$(spec_status "$f")
    [ "$st" = "baseline" ] || continue
    refs=$(awk '
      /^## 验收用例/ { insec = 1; next }
      /^## / { insec = 0 }
      insec && /^\| *AC-/ {
        line = $0
        sub(/\| *$/, "", line)
        n = split(line, a, "|")
        print a[n]
      }' "$f" | sed "s/${BT}//g" | sed 's/[、，;；]/ /g' | tr -s ' ' '\n' | grep '::' || true)
    while IFS= read -r r; do
      [ -n "$r" ] || continue
      file=${r%%::*}
      name=${r##*::}
      if [ ! -f "$file" ]; then
        ref_err="$ref_err
$f 引用 $r：文件 $file 不存在"
      # -wF 按整词字面匹配：测试名含正则元字符（[ . 等）也不会被误解释
      elif ! grep -qwF -- "$name" "$file"; then
        ref_err="$ref_err
$f 引用 $r：$file 里找不到 $name"
      fi
    done <<EOF
$refs
EOF
  done
  if [ -z "$ref_err" ]; then
    ok "baseline 规格指向的测试都真实存在"
  else
    bad "baseline 规格指向的测试不存在：$ref_err"
  fi
fi

# 8. 探索日志：三个小节缺一不可。没有结论的日志等于没记。
if [ -d logs ]; then
  log_err=""
  log_n=0
  for f in logs/*.md; do
    [ -f "$f" ] || continue
    case "$f" in
      logs/README.md) continue ;;
    esac
    log_n=$((log_n + 1))
    for sec in 目标 改动 结论; do
      grep -q "^## $sec" "$f" || log_err="$log_err
$f 缺小节：## $sec"
    done
  done
  if [ -z "$log_err" ]; then
    ok "探索日志格式（$log_n 份）"
  else
    bad "探索日志不合格式：$log_err"
  fi
fi

# 9. 探测配置：spec-draft.sh 依赖它找代码位置、抽符号、认测试。
#    只要求四个键名存在：初始是空模板，值由项目按技术栈填。删键按阻断处理；
#    值为空时 spec-draft.sh 会报错退出，不会悄悄生成空草稿。
CONF=.agents/spec-draft.conf
if [ -f "$CONF" ]; then
  conf_bad=""
  for k in path_candidates symbol_re test_re test_block_prefix; do
    grep -q "^$k=" "$CONF" || conf_bad="$conf_bad
$CONF 缺键：$k"
  done
  if [ -z "$conf_bad" ]; then
    ok "spec-draft.conf 键齐全"
  else
    bad "探测配置不完整：$conf_bad"
  fi
fi

# 10. 模块清单与规格文件双向一致：清单是状态的第二个书写点，写错会让 AI 按错状态干活
#     （该先改规格的 baseline 模块，被当 vibe 直接改）。
#     双向都要判：有文件没登记、登记了没文件、状态对不上。
if [ -d .agents/specs ] && [ -f .agents/specs/README.md ]; then
  list_bad=""
  for f in .agents/specs/*.md; do
    [ -f "$f" ] || continue
    case "$f" in
      */README.md|*/template.md) continue ;;
    esac
    mod=$(basename "$f" .md)
    st=$(spec_status "$f")
    # 用 awk 按表格列取值，避免在 shell 里转义竖线与反引号
    rowst=$(awk -F'|' -v mod="$mod" '
      /^\|/ {
        m = $2; gsub(/[` ]/, "", m)
        if (m == mod) { s = $3; gsub(/ /, "", s); print s; exit }
      }' .agents/specs/README.md)
    if [ -z "$rowst" ]; then
      list_bad="$list_bad
.agents/specs/README.md 模块清单缺 $mod（规格文件已存在）"
      continue
    fi
    case "$st" in
      draft|baseline)
        [ "$rowst" = "$st" ] || list_bad="$list_bad
.agents/specs/README.md 里 $mod 的状态是 '$rowst'，规格头部是 '$st'" ;;
    esac
  done
  rev=$(awk -F'|' '
    /^\| *模块 *\|/ { intbl = 1; next }
    intbl && /^\|/ {
      mod = $2; st = $3
      gsub(/[` ]/, "", mod); gsub(/ /, "", st)
      if (mod == "" || mod == "---" || mod ~ /（/) next
      if (st == "draft" || st == "baseline") print mod " " st
    }' .agents/specs/README.md | while read -r m _; do
        [ -f ".agents/specs/$m.md" ] || printf '.agents/specs/README.md 登记了 %s，但没有 .agents/specs/%s.md\n' "$m" "$m"
      done)
  [ -z "$rev" ] || list_bad="$list_bad
$rev"
  if [ -z "$list_bad" ]; then
    ok "模块清单与规格文件一致"
  else
    bad "模块清单与规格文件不一致：$list_bad"
  fi
fi

# 11. skill 正文：只做编排，不做第二份文档。
#     判两件事：正文不超过 80 行；正文引用的路径真实存在。
#     没有这两条的 skill 会慢慢长成第二份规则文档，然后与 .agents/ 打架。
if [ -d .agents/skills ]; then
  BT=$(printf '\140')
  sk_bad=""
  sk_n=0
  for f in .agents/skills/*/SKILL.md; do
    [ -f "$f" ] || continue
    sk_n=$((sk_n + 1))
    n=$(wc -l < "$f" | tr -d ' ')
    [ "$n" -le 80 ] || sk_bad="$sk_bad
$f 有 $n 行（上限 80）：skill 只写步骤与调用点，规则留在 .agents/ 的文档里"
    refs=$(grep -o "${BT}[A-Za-z0-9_.-]*/[A-Za-z0-9_./-]*${BT}" "$f" 2>/dev/null | tr -d "$BT" | sort -u)
    for r in $refs; do
      case "$r" in
        *'*'*|*'<'*|*'>'*|*'$'*|*/) continue ;;
      esac
      [ -e "$r" ] || sk_bad="$sk_bad
$f 引用了不存在的路径：$r"
    done
  done
  if [ -z "$sk_bad" ]; then
    ok "skill 正文（$sk_n 份，引用可达、行数在限）"
  else
    bad "skill 不合契约：$sk_bad"
  fi
fi

# 12. 已接受 ADR 只增不改：旧决策被静默改写，后来的人（与 AI）会照着错的记录干活。
#     判法与红线 6 对齐 —— 唯一豁免是状态行本身：「已接受」改成「被 ADR-XXXX 取代」
#     是约定的合法流转，只新增行（如标注取代关系）永远放行，删除任何既有正文都拦。
#     基准：CHECK_FAST_DIFF_BASE（CI 传 PR 的 merge-base / push 的上一提交），
#     默认 HEAD（本地 / pre-commit）。
#     边界：非 git 仓库或基准缺失时明示跳过，不当作通过。
if [ -d .agents/adr ]; then
  adr_n=0
  adr_bad=""
  if command -v git >/dev/null 2>&1 && git rev-parse --git-dir >/dev/null 2>&1; then
    base=${CHECK_FAST_DIFF_BASE:-HEAD}
    # ^{commit} 强制解引用：--verify 对完整 40 位哈希只验语法不验存在，
    # 外部仓库的基准泄入（CI 环境变量跨仓继承）会静默假绿。
    if ! git rev-parse --verify --quiet "$base^{commit}" >/dev/null 2>&1; then
      bad "已接受 ADR 只增不改：基准 $base 不可解析（CHECK_FAST_DIFF_BASE 有误）"
    else
      for f in .agents/adr/[0-9]*.md; do
        [ -f "$f" ] || continue
        grep -qE '^-[[:space:]]*状态[：:][[:space:]]*已接受[[:space:]]*$' "$f" || continue
        adr_n=$((adr_n + 1))
        del=$(git diff "$base" -- "$f" 2>/dev/null | awk '
          /^--- / { next }
          /^-/ {
            line = substr($0, 2)
            if (line ~ /^[ \t]*$/) next
            if (line ~ /^[ \t]*-?[ \t]*状态[：:]/) next
            print line
          }' || true)
        [ -z "$del" ] || adr_bad="$adr_bad
$f 删除了既有内容（已接受记录不得修改；变更请新增 ADR 并标注取代关系）：
$del"
      done
      # 整份删除 / 改名不进上面的循环（文件已不存在），单独判：
      # 基准版本状态是「已接受」的 ADR 消失了，算最彻底的一种改写。
      gone=$(git diff "$base" --name-only --no-renames --diff-filter=D -- .agents/adr/ 2>/dev/null | while IFS= read -r g; do
        [ -n "$g" ] || continue
        if git show "$base:$g" 2>/dev/null | grep -qE '^-[[:space:]]*状态[：:][[:space:]]*已接受[[:space:]]*$'; then
          printf '%s\n' "$g"
        fi
      done || true)
      [ -z "$gone" ] || adr_bad="$adr_bad
已接受的 ADR 被删除：$gone"
      if [ -n "$adr_bad" ]; then
        bad "已接受 ADR 被改写：$adr_bad"
      elif [ "$adr_n" -eq 0 ]; then
        printf '  · 已接受 ADR 只增不改：没有状态为「已接受」的 ADR，跳过（不算通过）\n'
      else
        ok "已接受 ADR 只增不改（$adr_n 条，基准 $base）"
      fi
    fi
  else
    printf '  · 已接受 ADR 只增不改：非 git 仓库，跳过（不算通过）\n'
  fi
fi

# 12b. lessons 修复经验库：条目必须已填实、命名可索引，索引与文件双向可达。
#      只判结构与登记；经验是否正确、下次任务是否采纳，门禁判不了。
if grep -qF '.agents/lessons/README.md' AGENTS.md 2>/dev/null || [ -d .agents/lessons ]; then
  lesson_bad=""
  lesson_n=0
  for f in .agents/lessons/README.md .agents/lessons/template.md; do
    [ -f "$f" ] || lesson_bad="$lesson_bad
缺少必填文件 $f"
  done
  if [ -f .agents/lessons/README.md ]; then
    for f in .agents/lessons/*.md; do
      [ -f "$f" ] || continue
      b=${f##*/}
      case "$b" in
        README.md|template.md) continue ;;
      esac
      lesson_n=$((lesson_n + 1))
      printf '%s\n' "$b" | grep -Eq '^[a-z0-9]+(-[a-z0-9]+)*\.md$' || lesson_bad="$lesson_bad
$f 文件名须为小写 kebab-case：<症状关键词>.md"
      grep -qF "]($b)" .agents/lessons/README.md || lesson_bad="$lesson_bad
$f 未登记到 .agents/lessons/README.md 索引"
      if grep -qF '[待填]' "$f"; then
        lesson_bad="$lesson_bad
$f 仍有 [待填]，先填实再提交"
      fi
      miss=""
      for sec in 适用症状 适用条件 根因 已验证做法 验证方式 失效条件; do
        ln=$(grep -n -m1 -xF -- "## $sec" "$f" 2>/dev/null | cut -d: -f1 || true)
        if [ -z "$ln" ]; then
          miss="$miss $sec"
          continue
        fi
        # 只用 ASCII 源码：Windows 版 awk 的源码字符集可能不是 UTF-8。
        # 标题已由 grep 精确定位，这里只判它到下一个二级标题之间有没有正文。
        filled=$(awk -v start="$ln" '
          NR > start {
            if ($0 ~ /^## /) exit
            if ($0 ~ /[^ \t\r]/) { print "yes"; exit }
          }' "$f")
        [ "$filled" = "yes" ] || miss="$miss $sec"
      done
      [ -z "$miss" ] || lesson_bad="$lesson_bad
$f 缺少或未填实：$miss"
    done
    links=$(grep -oE '\]\([A-Za-z0-9._/-]+\.md(#[^)]*)?\)' .agents/lessons/README.md 2>/dev/null \
      | sed -e 's/^](//' -e 's/)$//' -e 's/#.*$//' | sort -u || true)
    for l in $links; do
      [ -f ".agents/lessons/$l" ] || lesson_bad="$lesson_bad
.agents/lessons/README.md 的索引指向不存在的文件：$l"
    done
  fi
  if [ -n "$lesson_bad" ]; then
    bad "lessons 经验库不合契约：$lesson_bad"
  else
    ok "lessons 经验库（$lesson_n 条，结构与索引通过）"
  fi
else
  printf '  · lessons 经验库：未启用，跳过（不算通过）\n'
fi

# 13. 提示级检查：不阻断提交，只提醒。
#     判的是「动作有没有发生」，不是「做得对不对」—— 后者只能靠人，见 .agents/workflow.md。
if [ "$HINTS" -eq 1 ]; then
  hint_n=0
  hint() { printf '  ⚠ %s\n' "$1"; hint_n=$((hint_n + 1)); }

  # 13a. baseline 规格残留「待人工确认」：填了但没填实，最典型的假完成
  # 13b. 已 baseline 但日志未归档：logs/ 是全仓库唯一会无限增长的目录
  for f in .agents/specs/*.md; do
    [ -f "$f" ] || continue
    case "$f" in
      */specs/README.md|*/specs/template.md) continue ;;
    esac
    st=$(spec_status "$f")
    [ "$st" = "baseline" ] || continue
    mod=$(basename "$f" .md)

    first=$(grep -n '（待人工确认' "$f" 2>/dev/null | head -1 || true)
    [ -z "$first" ] || hint "$f 标为 baseline，但仍残留「（待人工确认）」：$first"

    pending=0
    for l in logs/*-"$mod"-*.md; do
      [ -f "$l" ] || continue
      pending=$((pending + 1))
    done
    [ "$pending" -eq 0 ] || hint "$mod 已 baseline，但 logs/ 下仍有 $pending 条未归档日志：./scripts/log-archive.sh $mod"
  done

  # 13c. 改了模块实现却没同期改规格。只对已建档模块检查：vibe 模块本来就没有规格。
  if [ -d .git ] && command -v git >/dev/null 2>&1 && git rev-parse --git-dir >/dev/null 2>&1; then
    changed=$( { git diff --name-only HEAD 2>/dev/null || true
                 git diff --cached --name-only 2>/dev/null || true
               } | sort -u )
    # 按整行读路径：for 迭代会按空格拆词，把含空格路径误当成别的模块；
    # 规格是否同期改也按精确路径判，.agents/specs/x.md.bak 不算 x 的规格。
    while IFS= read -r p; do
      [ -n "$p" ] || continue
      case "$p" in
        src/*) ;;
        *) continue ;;
      esac
      rest=${p#src/}
      mod=${rest%%/*}
      case "$mod" in *.*) mod=${mod%%.*} ;; esac
      [ -n "$mod" ] || continue
      [ -f ".agents/specs/$mod.md" ] || continue
      if printf '%s\n' "$changed" | grep -qxF -- ".agents/specs/$mod.md"; then
        continue
      fi
      hint "$p 已改动，但 .agents/specs/$mod.md 未同期改动"
    done <<EOF
$changed
EOF
  fi

  # 13d. 单篇文档超预算：文档变胖会稀释注意力，规格尤其
  for f in .agents/*.md .agents/specs/*.md .agents/roadmap/*.md; do
    [ -f "$f" ] || continue
    n=$(wc -l < "$f" | tr -d ' ')
    case "$f" in
      */specs/*) lim=120 ;;
      *) lim=250 ;;
    esac
    [ "$n" -le "$lim" ] || hint "$f 有 $n 行（上限 $lim）：过程留给 logs/，决策留给 ADR，这里只留结论"
  done

  # 13e. src 下模块未登记参考实现：相似组件各写一套的起点
  if [ -f .agents/architecture.md ]; then
    for p in src/*; do
      [ -e "$p" ] || continue
      b=$(basename "$p")
      case "$b" in ""|.gitkeep) continue ;; esac
      b=${b%%.*}
      [ -n "$b" ] || continue
      grep -q "src/$b/" .agents/architecture.md && continue
      hint "$p 未在 .agents/architecture.md「参考实现索引」登记：同能力域照着已有实现写，没有同类再补一行"
    done
  fi

  if [ "$hint_n" -gt 0 ]; then
    printf '  （%s 条提示，不阻断。确属无关改动可加 --no-hints，或在提交说明里写明理由）\n' "$hint_n"
  fi
fi

if [ "$fail" -ne 0 ]; then
  printf '\n门禁未通过：修正后再提交。不要用 --no-verify 绕过。\n' >&2
  exit 1
fi
printf '\ncheck-fast 全部通过。\n'
