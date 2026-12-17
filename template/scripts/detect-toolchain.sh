#!/bin/sh
# detect-toolchain.sh — 探测本机可用的开发工具并列出路径。
#
# 用法: ./scripts/detect-toolchain.sh <命令名> [命令名 ...]
# 命令名由调用方按项目技术栈给出；脚本只做 command -v，不安装、不写文件。
# 输出: 每行「命令名 路径」；未找到时路径为 -。无参数时退出码 2。
set -eu

if [ "$#" -eq 0 ]; then
  printf '用法: %s <命令名> [命令名 ...]\n' "$0" >&2
  exit 2
fi

for cmd in "$@"; do
  if path=$(command -v "$cmd" 2>/dev/null) && [ -n "$path" ]; then
    printf '%s\t%s\n' "$cmd" "$path"
  else
    printf '%s\t-\n' "$cmd"
  fi
done
