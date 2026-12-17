#!/bin/sh
# cmdref-scenarios.sh — AGENTS.md §2 命令引用存在性断言的注入回归（2026-12-01 负向实测的固化）
#
# 被测对象：template/scripts/check-fast.sh 第 5 段。
# 判定规则（被测行为）：只认 AGENTS.md §2 反引号里以 ./ 或 scripts/ 开头的 token，
# 目标必须存在；含通配符 / $ { < ~ 的 token 视为示例跳过；§2 之外不在本断言范围。
# 方法：template-init 生成产物，向产物 AGENTS.md 注入反引号引用后跑产物门禁。
set -eu
SUITE='命令引用注入'
# shellcheck source=lib.sh disable=SC1091  # 共用库跨文件变量由 source 指令声明，不要求 -x 跟随
. "$(dirname "$0")/lib.sh"
printf '%s\n' "—— $SUITE ——"

# insert_after <产物目录> <匹配行的 grep 基本串> <插入的整行>
# 用不含反斜杠的短串做匹配，避开 awk -v 吃转义的坑（2026-12-10 记录）
insert_after() {
  awk -v pat="$2" -v line="$3" '
    { print }
    index($0, pat) { print line }
  ' "$1/AGENTS.md" > "$1/AGENTS.md.new" && mv "$1/AGENTS.md.new" "$1/AGENTS.md"
}

product_run() {
  ( cd "$1" && CHECK_FAST_DIFF_BASE=HEAD ./scripts/check-fast.sh )
}

# 1 基线绿：§2 既有命令引用全部可达
p=$(new_product)
expect_ok '1 基线绿（§2 既有引用全部存在）' product_run "$p"

# 2 §2 注入死引用红
p=$(new_product)
BT=$(printf '\140')
insert_after "$p" '## 2' "注入引用：${BT}./scripts/nope.sh${BT}"
expect_fail '2 §2 注入不存在的脚本 → 红' product_run "$p"

# 3 通配符 token 绿：视为示例，跳过
p=$(new_product)
insert_after "$p" '## 2' "示例通配：${BT}./scripts/*.sh${BT}"
expect_ok '3 §2 通配符 token 视为示例 → 绿' product_run "$p"

# 4 §2 之外不判绿：断言只扫 §2，其他章节的引用不归它管
p=$(new_product)
insert_after "$p" '## 4' "他节引用：${BT}./scripts/nope2.sh${BT}"
expect_ok '4 §2 之外的引用不在断言范围 → 绿' product_run "$p"

finish
