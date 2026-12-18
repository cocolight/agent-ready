#!/bin/sh
# check-all.sh — 工具层的全量验证，与 CI 跑的是同一份脚本。
#
# 依次跑：工具层结构门禁 → 产物结构断言 → 共存示例 → 门禁回归场景 → Shell 静态检查。
# 断言都在被调用的脚本里，本文件只做编排 —— CI 只调用这一条命令，不内联任何逻辑。
# 退出码 0 表示全过。不需要 AI、不需要网络。
#
# 用法: ./scripts/check-all.sh
set -u

root=$(cd "$(dirname "$0")/.." && pwd -P)
cd "$root" || exit 1

fail=0
step=0
banner() {
  step=$((step + 1))
  printf '\n[%s] %s\n' "$step" "$1"
}

banner "工具层结构门禁"
if ./scripts/check-fast.sh; then :; else fail=1; fi

banner "产物结构（生成 + 白名单 + 死链）"
if ./scripts/check-product.sh; then :; else fail=1; fi

banner "共存示例（生成 → 叠加 → 门禁 → 测试 → 辅助脚本）"
if ./scripts/check-example.sh; then :; else fail=1; fi

banner "门禁回归场景（scripts/tests/）"
if sh scripts/tests/run-all.sh; then :; else fail=1; fi

banner "Shell 静态检查"
if command -v shellcheck >/dev/null 2>&1; then
  # 用 glob 而不是手写清单：新增脚本不会被漏掉
  # shellcheck disable=SC2086
  if shellcheck -S warning scripts/*.sh scripts/tests/*.sh template/scripts/*.sh .githooks/* template/.githooks/*; then
    printf '  ✓ shellcheck 通过\n'
  else
    fail=1
  fi
else
  printf '  · 未安装 shellcheck，跳过（CI 会跑这一项）\n'
  printf '    安装：apt install shellcheck / brew install shellcheck\n'
  printf '    跳过不算通过 —— 本机结论请标注「静态检查未验证」。\n'
fi

printf '\n'
if [ "$fail" -ne 0 ]; then
  printf 'check-all 未通过：处理上面标 ✗ 的项后重跑。\n' >&2
  exit 1
fi
printf 'check-all 全部通过（本仓库可脱离 AI 手动验证）。\n'
