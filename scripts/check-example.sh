#!/bin/sh
# check-example.sh — 用「共存示例」验证脚手架本身
#
# 流程：按模板生成一个临时产物 → 叠加 example/coexist/overlay 的增量文件
#       → 真跑产物门禁与测试 → 验规格草稿、日志归档、提示级检查、上下文预算。
#
# 为什么叠加而不是维护完整副本：完整副本会随 template/ 演进而漂移，
# 且把骨架重复一遍就等于有两份真相。这里只存「这个示例相对产物多出来的东西」。
set -eu

ROOT=$(cd "$(dirname "$0")/.." && pwd -P)
cd "$ROOT"

OVL="example/coexist/overlay"
[ -d "$OVL" ] || { echo "错误：找不到示例目录 $OVL" >&2; exit 5; }

T=$(mktemp -d)
trap 'rm -rf "$T" >/dev/null 2>&1 || true' 0

fail=0
bad() { printf '  ✗ %s\n' "$1"; fail=1; }
ok() { printf '  ✓ %s\n' "$1"; }

printf '共存示例（example/coexist）\n'

./scripts/template-init.sh "$T/coexist" >/dev/null
cp -a "$OVL"/. "$T/coexist/"
cd "$T/coexist"

# 叠加进来的文件不在产物首次提交里，先落一个基线提交，
# 后面的提示级检查才有 diff 可比（git diff 看不到未跟踪文件）。
git add -A >/dev/null 2>&1 || true
git -c user.email=t@example.com -c user.name=t commit -q -m "example: baseline" >/dev/null 2>&1 || true

# coexist 是独立 git 仓，工具层 CI 传进来的 merge-base 在这里不存在，泄进来只会
# 误报「基准不可解析」；显式钉 HEAD。第 12 节的示例循环再恢复环境值 —— 示例
# 就在本仓库内，merge-base 对它们有效，还能顺带覆盖示例 ADR 的 PR 级只增不改。
SAVED_BASE=${CHECK_FAST_DIFF_BASE:-}
export CHECK_FAST_DIFF_BASE=HEAD

# 1. 结构门禁在示例上必须也过（否则示例就是错的示范）
if ./scripts/check-fast.sh >/dev/null 2>&1; then
  ok "产物结构门禁通过"
else
  ./scripts/check-fast.sh >&2 || true
  bad "产物结构门禁未通过（输出见上）"
fi

# 2. baseline 模块的测试必须真跑通，不能只写不跑
if command -v python3 >/dev/null 2>&1; then
  if python3 -m unittest discover -s tests >/dev/null 2>&1; then
    n=$(python3 -m unittest discover -s tests -v 2>&1 | grep -c 'test_' || true)
    ok "baseline 模块测试通过（$n 个测试方法）"
  else
    python3 -m unittest discover -s tests >&2 || true
    bad "baseline 模块测试未通过"
  fi
else
  bad "缺少 python3，无法验证 baseline 模块测试"
fi

# 3. 两个模块状态共存：一个有规格且标 baseline，一个无规格只有日志
if grep -q '^- 模块状态：baseline' .agents/specs/summary.md 2>/dev/null; then
  ok "summary 处于 baseline（有规格）"
else
  bad "summary 未标 baseline"
fi
if [ ! -e .agents/specs/parser.md ]; then
  ok "parser 无规格文件（处于 vibe）"
else
  bad "parser 不应有规格文件（它就是 vibe 状态的示范）"
fi
if [ -f logs/2026-12-10-parser-01.md ]; then
  ok "parser 有探索日志"
else
  bad "parser 缺探索日志（vibe 阶段的唯一痕迹）"
fi

# 4. 草稿脚本：对 vibe 模块生成草稿，草稿必须结构合规、状态必须是 draft
if ./scripts/spec-draft.sh parser >/dev/null 2>&1; then
  ok "spec-draft 为 parser 生成草稿（按 conf 的 path_candidates 找到 src/parser.py）"
else
  bad "spec-draft 生成失败"
fi
if grep -q '^- 模块状态：draft' .agents/specs/parser.md 2>/dev/null; then
  ok "草稿状态为 draft（脚本不得生成 baseline）"
else
  bad "草稿状态不是 draft"
fi
if [ -z "$(find .agents/specs -name '*.tmp.*' -print -quit)" ]; then
  ok "spec-draft 落盘后不留临时文件"
else
  bad "spec-draft 留下了临时文件（原子写入未清理）"
fi
# 脚本不代改清单（契约里写明是人工下一步）：这里照做，否则模块清单会与规格文件不一致
BT=$(printf '\140')
row=$(printf '| parser | draft | %ssrc/parser.py%s | %sparser.md%s | — |' "$BT" "$BT" "$BT" "$BT")
awk -v r="$row" '{ print } /^\| summary \|/ { print r }' .agents/specs/README.md > "$T/specs-readme.tmp"
mv "$T/specs-readme.tmp" .agents/specs/README.md
if ./scripts/check-fast.sh >/dev/null 2>&1; then
  ok "草稿结构合规（门禁在草稿存在时仍通过）"
else
  ./scripts/check-fast.sh >&2 || true
  bad "草稿未通过结构门禁"
fi

# 5. 已有规格不得被脚本覆盖（保护已被人工确认的 baseline）
if ./scripts/spec-draft.sh summary >/dev/null 2>&1; then
  bad "脚本覆盖了已有规格：baseline 必须受保护"
else
  ok "拒绝覆盖已有规格（baseline 受保护）"
fi

# 6. 探测规则来自配置：改 symbol_re 会影响抽取结果，而不是写死在脚本里
cp .agents/spec-draft.conf "$T/conf.bak"
sed 's/^symbol_re=.*/symbol_re=^ZZZ_NEVER_MATCH/' "$T/conf.bak" > .agents/spec-draft.conf
rm -f .agents/specs/parser.md
./scripts/spec-draft.sh parser >/dev/null 2>&1 || true
if grep -q '未抽取到函数 / 类定义' .agents/specs/parser.md 2>/dev/null; then
  ok "spec-draft.conf 的 symbol_re 生效（改配置即改抽取，无需改脚本）"
else
  bad "spec-draft.conf 未生效：改 symbol_re 后抽取结果没变"
fi
cp "$T/conf.bak" .agents/spec-draft.conf
rm -f .agents/specs/parser.md
./scripts/spec-draft.sh parser >/dev/null 2>&1 || true

# 7. 提示级检查必须真的响 —— 永远沉默的检查等于没有检查。同时确认它不阻断。
printf '\n# 只改实现，不动规格\n' >> src/summary.py
rc=0
out=$(./scripts/check-fast.sh 2>&1) || rc=$?
if [ "$rc" -eq 0 ] && printf '%s' "$out" | grep -q '未同期改动'; then
  ok "提示级：改实现未改规格会提醒，且退出码 0"
else
  bad "提示级检查未按预期工作（退出码 $rc）"
fi

printf '\n- 一句话职责：（待人工确认）\n' >> .agents/specs/summary.md
rc=0
out=$(./scripts/check-fast.sh 2>&1) || rc=$?
if [ "$rc" -eq 0 ] && printf '%s' "$out" | grep -q '仍残留'; then
  ok "提示级：baseline 残留「待人工确认」会提醒"
else
  bad "baseline 残留检查未生效"
fi

out=$(./scripts/check-fast.sh --no-hints 2>&1 || true)
if printf '%s' "$out" | grep -q '⚠'; then
  bad "--no-hints 未关闭提示级检查"
else
  ok "--no-hints 可关闭提示级"
fi

# 7b. 提示级检查按整行路径匹配：文件名含空格不得被拆词成别的模块。
#     拆词后 src/parser extra.py 会变成 src/parser，误报 parser 未同步规格。
printf '\n# 含空格路径\n' > "src/parser extra.py"
git add -- "src/parser extra.py"
out=$(./scripts/check-fast.sh 2>&1 || true)
if printf '%s' "$out" | grep -q 'src/parser 已改动'; then
  bad "含空格路径被拆词，误报 src/parser 未同步规格"
else
  ok "提示级按整行路径匹配（含空格文件名不拆词）"
fi
git rm -q --cached -- "src/parser extra.py" >/dev/null 2>&1 || true
rm -f "src/parser extra.py"

# 7c. 「已同步改规格」按精确路径判定：同前缀的 .md.bak 不算规格已改。
printf '\n# 同前缀备份\n' > .agents/specs/parser.md.bak
git add -- .agents/specs/parser.md.bak
printf '\n# 只改实现，不动规格\n' >> src/parser.py
out=$(./scripts/check-fast.sh 2>&1 || true)
if printf '%s' "$out" | grep -q 'src/parser.py 已改动，但 .agents/specs/parser.md 未同期改动'; then
  ok "规格同步提示按精确路径判定（.md.bak 不当作规格已改）"
else
  bad "同前缀的 .md.bak 被误判为规格已改，提示漏报"
fi
git checkout -- src/parser.py
git rm -q --cached -- .agents/specs/parser.md.bak >/dev/null 2>&1 || true
rm -f .agents/specs/parser.md.bak

# 8. 日志归档：baseline 可归档、未建档拒绝、归档后不再提示
printf '## 目标\n\n试一下\n\n## 改动\n\n取巧：列序写死\n\n## 结论\n\n成立\n' > logs/2026-12-10-summary-01.md
SPACE_LOG="logs/2026-12-10-summary-01 extra.md"
cp logs/2026-12-10-summary-01.md "$SPACE_LOG"
out=$(./scripts/check-fast.sh 2>&1 || true)
if printf '%s' "$out" | grep -q '未归档日志'; then
  ok "提示级：baseline 有未归档日志会提醒"
else
  bad "未归档提醒未触发"
fi

if ./scripts/log-archive.sh summary >/dev/null 2>&1; then
  bad "log-archive 归档了未提交的日志（删除后原文无法从 git 历史找回）"
elif [ -f logs/2026-12-10-summary-01.md ] && [ -f "$SPACE_LOG" ] && [ ! -e logs/archive/summary.md ]; then
  ok "log-archive 拒绝未提交的日志，原文件与归档输出都不落地"
else
  bad "log-archive 拒绝后原日志被删或留下了归档文件"
fi

# 正常路径：日志提交后再归档，原文可从历史找回
git add logs/2026-12-10-summary-01.md "$SPACE_LOG"
git -c user.email=t@example.com -c user.name=t commit -q -m "test: archive fixture"

if ./scripts/log-archive.sh summary >/dev/null 2>&1; then
  ok "log-archive 归档 baseline 模块"
else
  bad "log-archive 归档失败"
fi
if [ -f logs/archive/summary.md ] && [ ! -f logs/2026-12-10-summary-01.md ] \
   && [ ! -f "$SPACE_LOG" ] \
   && [ "$(grep -c '^### ' logs/archive/summary.md 2>/dev/null)" = "2" ] \
   && [ -z "$(find logs/archive -name '*.tmp.*' -print -quit 2>/dev/null)" ]; then
  ok "归档文件已生成、原始分文件（含含空格文件名）已删除"
else
  bad "归档结果不符（归档文件或原文件状态不对）"
fi
if ./scripts/log-archive.sh parser >/dev/null 2>&1; then
  bad "log-archive 不应归档未建档 / 非 baseline 模块"
else
  ok "log-archive 拒绝未建档 / 非 baseline 模块"
fi

# 9. 上下文预算：能算出最小读取集，超预算时给出提示
if ./scripts/context-budget.sh summary 2>/dev/null | grep -q '必读合计'; then
  ok "context-budget 能算出最小读取集"
else
  bad "context-budget 输出异常"
fi
if ./scripts/context-budget.sh summary 1 >/dev/null 2>&1; then
  bad "context-budget 超预算时仍返回 0（提示失效）"
else
  ok "context-budget 超预算时以非零退出码提示"
fi
rc=0
./scripts/context-budget.sh summary 0 >/dev/null 2>&1 || rc=$?
if [ "$rc" -eq 2 ]; then
  ok "context-budget 拒绝 0 预算（正整数约束）"
else
  bad "context-budget 预算 0 退出码 $rc，应为 2（只拦负数会漏 0）"
fi

# 10. 单篇文档超预算会提示（文档变胖稀释注意力）
{
  printf '# 规格：big\n\n- 模块状态：draft\n\n## 目标\n\nx\n\n## 非目标\n\nx\n\n'
  printf '## 验收用例\n\n| 编号 | 条件 | 期望 | 对应测试 |\n|---|---|---|---|\n| AC-1 | x | y | |\n\n'
  printf '## 变更记录\n\n| 日期 | 变更 | 原因 |\n|---|---|---|\n| 2026-12-10 | x | y |\n\n'
  i=0
  while [ "$i" -lt 120 ]; do printf -- '- 填充行 %s\n' "$i"; i=$((i + 1)); done
} > .agents/specs/big.md
out=$(./scripts/check-fast.sh 2>&1 || true)
if printf '%s' "$out" | grep -q '上限 120'; then
  ok "提示级：规格超长会提醒"
else
  bad "超长文档提示未触发"
fi
rm -f .agents/specs/big.md

# 11. 「对应测试」必须真实存在：把被引用的测试改名，门禁必须红。
#     只判「列非空」会退化成「声明了 baseline」—— 删掉碍事的测试仍然全绿。
sed 's/def test_groups_by_date_and_sums_amount/def disabled_groups_by_date/' \
  tests/test_summary.py > "$T/test_summary.tmp"
mv "$T/test_summary.tmp" tests/test_summary.py
rc=0
out=$(./scripts/check-fast.sh 2>&1) || rc=$?
if [ "$rc" -ne 0 ] && printf '%s' "$out" | grep -q '找不到'; then
  ok "删掉被验收用例引用的测试后，门禁按预期变红"
else
  bad "引用的测试被删掉，门禁仍绿（baseline 只是声明）"
fi
git checkout -- tests/test_summary.py

# 11b. 测试名按字面整词匹配：正则通配形态的引用不得被当成「测试存在」而放过。
cp .agents/specs/summary.md "$T/summary.spec.bak"
sed 's/test_groups_by_date_and_sums_amount/test_.*/' .agents/specs/summary.md > "$T/summary.spec.tmp"
mv "$T/summary.spec.tmp" .agents/specs/summary.md
rc=0
out=$(./scripts/check-fast.sh 2>&1) || rc=$?
if [ "$rc" -ne 0 ] && printf '%s' "$out" | grep -q '找不到'; then
  ok "测试名按字面整词匹配：通配符形态的引用不会被判为存在"
else
  bad "测试名被当正则解释：通配符引用让门禁误判测试存在"
fi
cp "$T/summary.spec.bak" .agents/specs/summary.md

# 12. 示例仓库自身也要过结构门禁：示例是给人照抄的，抄错一步就是错的示范。
#     这些断言此前完全没人跑 —— 示例的规格与日志可以任意漂移。
if [ -n "$SAVED_BASE" ]; then export CHECK_FAST_DIFF_BASE="$SAVED_BASE"; else unset CHECK_FAST_DIFF_BASE || true; fi
for ex in example/python example/rust-slint; do
  if sh "$ROOT/template/scripts/check-fast.sh" --root "$ROOT/$ex" >/dev/null 2>&1; then
    ok "示例 $ex 通过结构门禁"
  else
    bad "示例 $ex 过不了结构门禁（规格 / 日志 / 清单不一致）"
    sh "$ROOT/template/scripts/check-fast.sh" --root "$ROOT/$ex" >&2 || true
  fi
done

printf '\n'
if [ "$fail" -ne 0 ]; then
  printf '共存示例验证未通过。\n' >&2
  exit 1
fi
printf '共存示例验证通过：vibe 与 baseline 共存、验收用例指向的测试受校验、三个辅助脚本真跑、两个示例各自通过结构门禁。\n'
