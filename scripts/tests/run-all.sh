#!/bin/sh
# run-all.sh — 依次跑 scripts/tests/ 下的全部场景套件。check-all 与手动验证共用这个入口。
#
# 各套件独立：一套失败不影响其余套件跑完（一次看全所有红项），但整体退出码非 0。
# 手动单跑某一套：sh scripts/tests/<套件>.sh
set -u

here=$(cd "$(dirname "$0")" && pwd -P)
fail=0

for suite in adr-scenarios.sh dead-link-scenarios.sh neutral-scenarios.sh cmdref-scenarios.sh lessons-scenarios.sh roadmap-scenarios.sh; do
  printf '\n===== %s =====\n' "$suite"
  if sh "$here/$suite"; then :; else
    printf '✗ %s 未通过\n' "$suite"
    fail=1
  fi
done

printf '\n'
if [ "$fail" -ne 0 ]; then
  printf '门禁回归场景未通过。\n' >&2
  exit 1
fi
printf '门禁回归场景全部通过。\n'
