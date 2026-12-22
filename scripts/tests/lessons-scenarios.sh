#!/bin/sh
# lessons-scenarios.sh —「lessons 修复经验库」结构断言的场景回归
#
# 被测对象：template/scripts/check-fast.sh 第 12b 段（随模板进每个新项目）。
# 方法：每个场景用 template-init 生成全新产物（独立 git 仓、初始提交已就位），
#       注入一条经验改动后跑产物门禁，按断言语义断言红 / 绿。
#
# 场景：
#   1 基线绿：新产物只有索引与模板，没有经验条目
#   2 合法条目绿：六节填实、文件名合规、索引有链接
#   3 条目不进索引红
#   4 缺少必填小节红
#   5 残留 [待填] 红
#   6 索引指向不存在的文件红
#   7 文件名不是小写 kebab-case 红
#   8 缺少条目模板红
set -eu
SUITE='lessons 经验库校验场景'
# shellcheck source=lib.sh disable=SC1091
. "$(dirname "$0")/lib.sh"
printf '%s\n' "—— $SUITE ——"

LESSON='.agents/lessons/stale-port.md'

product_run() {
  ( cd "$1" && CHECK_FAST_DIFF_BASE=HEAD ./scripts/check-fast.sh --no-hints )
}

write_valid() {
  cat > "$1/$LESSON" <<'EOF'
# 改配置后仍连旧端口

## 适用症状

- 修改端口配置后，健康检查仍指向旧端口。

## 适用条件

- 服务使用连接池缓存配置，版本为 1.x。

## 根因

- 连接池初始化时缓存了旧配置，后续只重读文件没有刷新连接池。

## 已验证做法

1. 运行 `demo reload-pool` 刷新连接池。

## 验证方式

- 运行 `demo healthcheck`，输出中的端口与配置一致。

## 失效条件

- 未改动连接配置时不要刷新；刷新后仍报旧端口则本条目未命中。
EOF
}

add_index() {
  printf '| 连旧端口 | 连接池缓存配置 | [stale-port](stale-port.md) |\n' >> "$1/.agents/lessons/README.md"
}

# 1 新产物必须通过：模板文件本身不应被当成未填实的经验
p=$(new_product)
expect_ok '1 基线绿（无经验条目）' product_run "$p"

# 2 合法条目
p=$(new_product)
write_valid "$p"
add_index "$p"
expect_ok '2 合法条目绿（六节填实、索引已登记）' product_run "$p"

# 3 未登记索引
p=$(new_product)
write_valid "$p"
expect_fail '3 条目不进索引红' product_run "$p"

# 4 缺必填小节
p=$(new_product)
write_valid "$p"
add_index "$p"
sed -i '/^## 失效条件$/d' "$p/$LESSON"
expect_fail '4 缺少必填小节红' product_run "$p"

# 5 复制模板后没有填实
p=$(new_product)
printf '%s\n' '- [待填] 漏填的一行' >> "$p/$LESSON"
add_index "$p"
expect_fail '5 残留 [待填] 红' product_run "$p"

# 6 索引断链
p=$(new_product)
printf '| 幽灵条目 | 任意 | [ghost](ghost.md) |\n' >> "$p/.agents/lessons/README.md"
expect_fail '6 索引指向不存在的文件红' product_run "$p"

# 7 非法文件名
p=$(new_product)
write_valid "$p"
mv "$p/$LESSON" "$p/.agents/lessons/Bad_Name.md"
printf '| 连旧端口 | 连接池缓存配置 | [stale-port](Bad_Name.md) |\n' >> "$p/.agents/lessons/README.md"
expect_fail '7 文件名不是小写 kebab-case 红' product_run "$p"

# 8 条目模板是必填文件
p=$(new_product)
rm "$p/.agents/lessons/template.md"
expect_fail '8 缺少条目模板红' product_run "$p"

finish
