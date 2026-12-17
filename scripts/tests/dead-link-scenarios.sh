#!/bin/sh
# dead-link-scenarios.sh — 产物内文档死链判定的注入回归（2026-12-10 注入实测的固化）
#
# 被测对象：scripts/check-product.sh 的「产物内文档引用」段。
# 判定规则（被测行为）：Markdown 链接 ](path) = 断言目标存在；反引号 `path` = 举例，
# 带 src/ tests/ logs/ 前缀、以 / 结尾、./scripts/x.sh、通配符等豁免。
# 方法：把仓库工作区拷进临时目录，向 template/AGENTS.md 末尾注入一行引用，
#       跑拷贝里的 check-product.sh。注入行会随生成进入产物，被死链扫描读到。
set -eu
SUITE='产物死链注入'
# shellcheck source=lib.sh disable=SC1091  # 共用库跨文件变量由 source 指令声明，不要求 -x 跟随
. "$(dirname "$0")/lib.sh"
printf '%s\n' "—— $SUITE ——"

BT=$(printf '\140')

# 每个场景一份全新副本，注入行只落在 template/AGENTS.md，不碰断言本身
run_check() {
  ( cd "$COPY" && ./scripts/check-product.sh )
}

# 1 基线绿：当前工作区无注入，产物死链扫描应当通过（同时验证副本方法本身）
COPY=$(new_repo_copy)
expect_ok '1 基线绿（无注入，产物文档引用全部可达）' run_check

# 2 Markdown 死链红：链接指向不存在的文件
COPY=$(new_repo_copy)
printf '%s\n' '运维手册见 [占位](no-such-file.md)。' >> "$COPY/template/AGENTS.md"
expect_fail '2 Markdown 链接指向不存在文件 → 红' run_check

# 3 反引号死链红：非豁免的仓库内路径，目标不存在
COPY=$(new_repo_copy)
printf '%s\n' "运行期参考 ${BT}config/nope/x.md${BT}。" >> "$COPY/template/AGENTS.md"
expect_fail '3 反引号路径不存在且不在豁免清单 → 红' run_check

# 4 反引号豁免绿：前缀豁免 / 目录豁免 / 通用示例名豁免
COPY=$(new_repo_copy)
printf '%s\n' "豁免举例：${BT}tests/probe/a.md${BT}、${BT}src/probe/b.md${BT}、${BT}./scripts/x.sh${BT}、${BT}logs/run/${BT}。" \
  >> "$COPY/template/AGENTS.md"
expect_ok '4 反引号路径命中豁免清单 → 绿' run_check

# 5 Markdown 真链绿：链接指向产物里真实存在的文件
COPY=$(new_repo_copy)
printf '%s\n' '入口见 [README](README.md)。' >> "$COPY/template/AGENTS.md"
expect_ok '5 Markdown 链接指向真实文件 → 绿' run_check

finish
