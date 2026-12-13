#!/bin/bash
# 验证挑战 00-01 是否已修复
set -uo pipefail

fail=0

if [ -e /usr/local/bin/ls ]; then
  echo "❌ FAIL: PATH 中仍有一个排在 /usr/bin/ls 前面的 ls"
  fail=1
fi

# 用一个全新的、非交互的 bash（没有 alias、没有命令缓存）来检查
resolved=$(bash --norc --noprofile -c 'command -v ls')
if [ "$resolved" != "/usr/bin/ls" ]; then
  echo "❌ FAIL: 新 shell 中 ls 解析到 $resolved，而不是 /usr/bin/ls"
  fail=1
fi

if ! bash --norc --noprofile -c 'ls "$HOME/lab00"' 2>/dev/null | grep -q secret.txt; then
  echo "❌ FAIL: ls ~/lab00 仍然看不到 secret.txt"
  fail=1
fi

if [ "$fail" -eq 0 ]; then
  echo "✅ PASS: ls 已恢复正常。"
  echo "   附加题：你当前的 shell 里 ls 还正常吗？如果报 'No such file or directory'，想想为什么。"
fi
exit "$fail"
