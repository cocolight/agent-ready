#!/bin/sh
# zz-debug.sh — 临时 CI 诊断（排查 ADR 场景在 CI 与本地行为差异），排查完删除。
set -eu
# shellcheck source=lib.sh disable=SC1091  # 共用库跨文件变量由 source 指令声明，不要求 -x 跟随
. "$(dirname "$0")/lib.sh"

p=$(new_product)
printf '%s\n' '—— 临时诊断 ——'
printf 'product=%s\n' "$p"
printf 'gitdir: '; git -C "$p" rev-parse --git-dir
printf 'head: '; git -C "$p" log --oneline | head -1
printf 'tracked .agents/adr: '; git -C "$p" ls-files .agents/adr/ | tr '\n' '|'; printf '\n'
printf 'status-line match count: '; grep -cE '^-[[:space:]]*状态[：:][[:space:]]*已接受[[:space:]]*$' \
  "$p/.agents/adr/0001-record-architecture-decisions.md" || printf '0'
printf '\nenv CHECK_FAST_DIFF_BASE: %s\n' "${CHECK_FAST_DIFF_BASE:-<unset>}"
printf 'rev-parse merge-base: '
if git -C "$p" rev-parse --verify --quiet a52721441ee47a3cd8e5e4b817bcafbca75897e5 >/dev/null 2>&1; then
  printf 'RESOLVED (!!)\n'
else
  printf 'fail (expected)\n'
fi
printf 'git env vars: '; env | grep -i '^GIT' | tr '\n' ' ' || printf '(none)'
printf '\n'
sed -i '1d' "$p/.agents/adr/0001-record-architecture-decisions.md"
printf 'diff vs merge-base (0001):\n'
git -C "$p" diff a52721441ee47a3cd8e5e4b817bcafbca75897e5 -- .agents/adr/0001-record-architecture-decisions.md 2>&1 | head -6 | sed 's/^/  /'
printf 'diff vs HEAD (0001):\n'
git -C "$p" diff HEAD -- .agents/adr/0001-record-architecture-decisions.md 2>&1 | head -6 | sed 's/^/  /'
printf 'git status --short:\n'
git -C "$p" status --short | head -5 | sed 's/^/  /'
exit 0
