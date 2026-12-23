#!/bin/sh
# roadmap-scenarios.sh —「路线图单项方案索引」断言的场景回归
#
# 被测对象：template/scripts/check-fast.sh 第 3 / 3b 段（随模板进每个新项目）。
# 方法：每个场景用 template-init 生成全新产物，注入方案文档和索引改动，
#       再跑产物自己的门禁，按断言语义断言红 / 绿。
#
# 场景：
#   1 基线绿：新产物只有方案目录约定与空归档索引
#   2 活跃方案未登记到 ROADMAP「方案」列 → 红
#   3 活跃方案被根路线图登记 → 绿
#   4 ROADMAP 的方案链接指向不存在的文件 → 红
#   5 方案移入归档但归档索引仍是旧链接 → 红
#   6 归档索引改为同目录相对链接 → 绿
set -eu
SUITE='路线图单项方案索引场景'
# shellcheck source=lib.sh disable=SC1091
. "$(dirname "$0")/lib.sh"
printf '%s\n' "—— $SUITE ——"

PLAN='.agents/roadmap/1-example.md'

product_run() {
  ( cd "$1" && CHECK_FAST_DIFF_BASE=HEAD ./scripts/check-fast.sh --no-hints )
}

write_plan() {
  mkdir -p "$(dirname "$1")"
  cat > "$1" <<'EOF'
# 1 示例方案

## 问题与目标

验证单项方案被路线图索引登记。

## 方案与取舍

方案文档只写做法与取舍，不写状态。

## 落地范围

模板回归场景。

## 验收

产物门禁按预期通过。
EOF
}

add_root_link() {
  p=$1; target=$2
  awk -v r="$target" '/^\| 1 \|/ && !done { sub(/\| - \|$/, "| [" r "](" r ") |"); done=1 } { print }' "$p/ROADMAP.md" > "$p/ROADMAP.md.tmp"
  mv "$p/ROADMAP.md.tmp" "$p/ROADMAP.md"
}

move_first_to_archive() {
  p=$1
  row=$(awk '/^\| 1 \|/ { print; exit }' "$p/ROADMAP.md")
  awk '!/^\| 1 \|/' "$p/ROADMAP.md" > "$p/ROADMAP.md.tmp"
  mv "$p/ROADMAP.md.tmp" "$p/ROADMAP.md"
  printf '%s\n' "$row" >> "$p/.agents/roadmap/archive/roadmap.md"
  mv "$p/$PLAN" "$p/.agents/roadmap/archive/1-example.md"
}

# 1 新产物必须通过：约定与空归档索引本身不应触发索引错误
p=$(new_product)
expect_ok '1 基线绿（无方案文档）' product_run "$p"

# 2 活跃方案未登记
p=$(new_product)
write_plan "$p/$PLAN"
expect_fail '2 活跃方案未在 ROADMAP 的「方案」列登记 → 红' product_run "$p"

# 3 活跃方案被根路线图登记
p=$(new_product)
write_plan "$p/$PLAN"
add_root_link "$p" "$PLAN"
expect_ok '3 活跃方案被 ROADMAP 登记 → 绿' product_run "$p"

# 4 ROADMAP 链接指空
p=$(new_product)
add_root_link "$p" '.agents/roadmap/1-missing.md'
expect_fail '4 ROADMAP 的方案链接指向不存在的文件 → 红' product_run "$p"

# 5 方案移入归档，但归档行仍保留根表路径，归档索引未改
p=$(new_product)
write_plan "$p/$PLAN"
add_root_link "$p" "$PLAN"
move_first_to_archive "$p"
expect_fail '5 归档方案仍指向旧路径 → 红' product_run "$p"

# 6 归档行改为同目录相对链接
sed 's#\[\.agents/roadmap/1-example\.md\](\.agents/roadmap/1-example\.md)#[1-example.md](1-example.md)#' "$p/.agents/roadmap/archive/roadmap.md" > "$p/.agents/roadmap/archive/roadmap.md.tmp"
mv "$p/.agents/roadmap/archive/roadmap.md.tmp" "$p/.agents/roadmap/archive/roadmap.md"
expect_ok '6 归档方案由归档索引登记 → 绿' product_run "$p"

finish
