#!/bin/bash
# 验证挑战 01-01
set -uo pipefail

script="$HOME/lab01/deploy.sh"

if ! grep -q 'APP_ENV 未设置' "$script" 2>/dev/null; then
  echo "❌ FAIL: deploy.sh 被修改或不存在了（题目要求不改它）。重新运行 break 脚本恢复"
  exit 1
fi

# 模拟"新登录一个终端，然后运行脚本"
out=$(bash -lic "$script" 2>/dev/null)
if echo "$out" | grep -q '完成'; then
  echo "✅ PASS: $out"
  echo "   附加题：在不改 .bashrc 的情况下，怎么只给这一次运行临时指定 APP_ENV=staging？"
  exit 0
else
  echo "❌ FAIL: 新开的 shell 里运行 deploy.sh 仍然失败"
  exit 1
fi
