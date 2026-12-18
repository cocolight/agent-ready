#!/bin/sh
# neutral-scenarios.sh — template/ 技术栈中性断言的注入回归（2026-12-15 注入实测的固化）
#
# 被测对象：scripts/check-fast.sh 第 8b 段（扫描 template/ 全树，词表见该段注释）。
# 方法：拷贝仓库工作区，向 template/ 或工具层注入技术栈词后跑 check-fast。
#       向工具层注入是为了钉住扫描范围：8b 只管 template/，仓库根属正当。
set -eu
SUITE='技术栈中性注入'
# shellcheck source=lib.sh disable=SC1091  # 共用库跨文件变量由 source 指令声明，不要求 -x 跟随
. "$(dirname "$0")/lib.sh"
printf '%s\n' "—— $SUITE ——"

run_check() {
  ( cd "$COPY" && ./scripts/check-fast.sh )
}

# 1 基线绿
COPY=$(new_repo_copy)
expect_ok '1 基线绿（template/ 无技术栈硬编码）' run_check

# 2 文档注入红
COPY=$(new_repo_copy)
printf '%s\n' '' '样例行：pytest' >> "$COPY/template/README.md"
expect_fail '2 template/ 文档注入技术栈词 → 红' run_check

# 3 脚本注入红：扫描范围含脚本
COPY=$(new_repo_copy)
printf '%s\n' '' '# 场景注入：cargo' >> "$COPY/template/scripts/check-all.sh"
expect_fail '3 template/ 脚本注入技术栈词 → 红' run_check

# 4 工具层注入绿：8b 只扫 template/，仓库根不受此约束
COPY=$(new_repo_copy)
printf '%s\n' '' '# 场景注入（工具层不受技术栈中性约束）：pytest' >> "$COPY/scripts/check-example.sh"
expect_ok '4 工具层注入不在扫描范围 → 绿' run_check

finish
