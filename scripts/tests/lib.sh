#!/bin/sh
# lib.sh — scripts/tests/ 场景脚本共用的断言与脚手架。被各场景脚本 source，不单独执行。
#
# 断言只有两个：
#   expect_ok   <场景名> <命令...>   退出码为 0 记绿，否则记失败
#   expect_fail <场景名> <命令...>   退出码非 0 记绿（期望红），否则记失败
# 收尾调 finish：汇总计数并决定退出码。
#
# 脚手架：
#   new_product    生成全新产物（独立 git 仓，初始提交已就位），路径打到 stdout
#   new_repo_copy  git clone + 工作区覆盖，路径打到 stdout
# 每个场景一份全新产物 / 副本，不做场景间复用 —— 复用会让前一个场景的残留
# 污染后一个场景（2026-12-15 七场景实测踩过的假阴性）。

TESTS_ROOT=$(cd "$(dirname "$0")/.." && pwd -P)
REPO_ROOT=$(cd "$TESTS_ROOT/.." && pwd -P)

SC_WORK=$(mktemp -d)
trap 'rm -rf "$SC_WORK" >/dev/null 2>&1 || true' 0

passed=0
failed=0

expect_ok() {
  name=$1; shift
  if "$@" > "$SC_WORK/expect.out" 2>&1; then
    printf '  ✓ %s\n' "$name"
    passed=$((passed + 1))
  else
    printf '  ✗ %s：期望通过，实际失败，被测输出：\n' "$name" >&2
    sed 's/^/      /' "$SC_WORK/expect.out" >&2
    failed=$((failed + 1))
  fi
}

expect_fail() {
  name=$1; shift
  if "$@" > "$SC_WORK/expect.out" 2>&1; then
    printf '  ✗ %s：期望失败（红），实际通过，被测输出：\n' "$name" >&2
    sed 's/^/      /' "$SC_WORK/expect.out" >&2
    failed=$((failed + 1))
  else
    printf '  ✓ %s\n' "$name"
    passed=$((passed + 1))
  fi
}

finish() {
  printf '\n%s：符合预期 %d / 不符合 %d\n' "${SUITE:-场景套件}" "$passed" "$failed"
  [ "$failed" -eq 0 ]
}

new_product() {
  base=$(mktemp -d "$SC_WORK/proj.XXXXXX") || return 1
  d=$base/proj
  "$REPO_ROOT/scripts/template-init.sh" "$d" > /dev/null 2> "$SC_WORK/init-err.log" || {
    printf '  ✗ template-init 生成产物失败，场景无法继续：\n' >&2
    sed 's/^/    /' "$SC_WORK/init-err.log" >&2
    exit 1
  }
  printf '%s' "$d"
}

# 拷贝仓库到临时目录：git clone 拿到完整 .git（索引里保留 .sh 的可执行位记录），
# 再用工作区文件覆盖检出内容 —— 场景必须针对当前未提交的改动测试，不能只测 HEAD。
# 不拷 example/ 与 .workbuddy：前者不在被测路径上，后者是会话内部数据。
new_repo_copy() {
  d=$(mktemp -d "$SC_WORK/repo.XXXXXX") || return 1
  git clone --quiet --no-hardlinks "$REPO_ROOT" "$d" || {
    printf '  ✗ git clone 失败，场景无法继续\n' >&2
    exit 1
  }
  (
    cd "$REPO_ROOT" || exit 1
    for item in .gitattributes .github .githooks AGENTS.md CHANGELOG.md \
                CONTRIBUTING.md README.md ROADMAP.md TEMPLATE.md payload.txt \
                LICENSE scripts template; do
      cp -a "$item" "$d/"
    done
    # 工作区已删除的受跟踪文件在 clone 里仍存在；同步删除，场景才测到当前树。
    git ls-files --deleted | while IFS= read -r f; do
      [ -n "$f" ] || continue
      rm -f "$d/$f"
    done
  )
  printf '%s' "$d"
}
