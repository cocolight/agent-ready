#!/bin/sh
# adr-scenarios.sh —「已接受 ADR 只增不改」断言的场景回归（2026-12-15 七场景实测的固化）
#
# 被测对象：template/scripts/check-fast.sh 第 12 段（随模板进每个新项目）。
# 方法：每个场景用 template-init 生成全新产物（独立 git 仓、初始提交已就位），
#       注入一种 ADR 改动后跑产物门禁，按断言语义断言红 / 绿。
#
# 场景（1 绿 / 2-4 红 / 5-6 绿 / 7-8 红）：
#   1 基线绿：无改动
#   2 删正文红：删除已接受 ADR 的标题行
#   3 整删红：删除整份已接受 ADR
#   4 改名红：改名 = 删除 + 新增（--no-renames 判定），删除侧被抓
#   5 仅新增绿：追加说明行永远放行
#   6 状态改「被取代」绿：状态行本身是唯一豁免的删除
#   7 基准缺失红：CHECK_FAST_DIFF_BASE 指向不存在的引用
#   8 外部基准红：基准是另一个仓库的提交（完整哈希，产品仓里不存在）
# 场景 1-6 显式以 HEAD 为基准：套件测的是断言语义，不能继承外部环境
# 指向其他仓库的基准（CI 的 CHECK_FAST_DIFF_BASE 是工具层仓库的 merge-base）。
set -eu
SUITE='ADR 只增不改七场景'
# shellcheck source=lib.sh disable=SC1091  # 共用库跨文件变量由 source 指令声明，不要求 -x 跟随
. "$(dirname "$0")/lib.sh"
printf '%s\n' "—— $SUITE ——"

# 前提守卫：模板里的 0001 必须是「已接受」，否则下面的红场景全是空转断言
ADR='.agents/adr/0001-record-architecture-decisions.md'
if ! grep -qE '^-[[:space:]]*状态[：:][[:space:]]*已接受[[:space:]]*$' \
     "$REPO_ROOT/template/$ADR"; then
  printf '  ✗ 前提失效：template/%s 不再是「已接受」，场景会空转，先修模板或本套件\n' "$ADR" >&2
  exit 1
fi

product_run() {
  d=$1
  if [ "$#" -ge 2 ]; then
    ( cd "$d" && CHECK_FAST_DIFF_BASE=$2 ./scripts/check-fast.sh )
  else
    ( cd "$d" && CHECK_FAST_DIFF_BASE=HEAD ./scripts/check-fast.sh )
  fi
}

# 1 基线绿
p=$(new_product)
expect_ok '1 基线绿（无改动，基准 HEAD）' product_run "$p"

# 2 删正文红
p=$(new_product)
sed -i '1d' "$p/$ADR"
expect_fail '2 删正文红（标题行被删）' product_run "$p"

# 3 整删红
p=$(new_product)
rm "$p/$ADR"
expect_fail '3 整删红（已接受 ADR 被删除）' product_run "$p"

# 4 改名红
p=$(new_product)
mv "$p/$ADR" "$p/.agents/adr/9001-renamed.md"
expect_fail '4 改名红（原文件消失，--no-renames 判删除）' product_run "$p"

# 5 仅新增绿
p=$(new_product)
printf '\n附注：补充一条说明行，只增不改应放行。\n' >> "$p/$ADR"
expect_ok '5 仅新增绿（追加说明行）' product_run "$p"

# 6 状态改「被取代」绿
p=$(new_product)
sed -i 's/^- 状态：已接受[[:space:]]*$/- 状态：被 ADR-9001 取代/' "$p/$ADR"
expect_ok '6 状态改「被取代」绿（状态行是唯一豁免）' product_run "$p"

# 7 基准缺失红
p=$(new_product)
expect_fail '7 基准缺失红（CHECK_FAST_DIFF_BASE 不可解析）' product_run "$p" 'no-such-base-ref'

# 8 外部基准红：完整哈希语法合法但对象不在产品仓里（2026-12-17 CI 实测的假绿洞）
p=$(new_product)
expect_fail '8 外部仓库基准泄入 → 基准不可解析红' product_run "$p" \
  'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa'

finish
