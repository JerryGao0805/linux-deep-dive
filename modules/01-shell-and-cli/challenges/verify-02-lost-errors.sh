#!/bin/bash
# 验证挑战 01-02
set -uo pipefail

dir="$HOME/lab01"

if ! grep -q 'tar -czf /tmp/myapp-backup.tar.gz /etc/myapp' "$dir/job.sh" 2>/dev/null; then
  echo "❌ FAIL: job.sh 被修改或不存在了（题目要求不改它）。重新运行 break 脚本恢复"
  exit 1
fi

rm -f "$dir/job.log"
# 像 cron 一样运行：终端上的输出没人看得到
"$dir/run-job.sh" >/dev/null 2>&1

if grep -q '^tar:' "$dir/job.log" 2>/dev/null; then
  echo "✅ PASS: 错误已记录到 job.log："
  grep '^tar:' "$dir/job.log" | sed 's/^/     /'
  echo "   附加题：现在日志里能看到真正的问题了——备份为什么失败？"
  exit 0
else
  echo "❌ FAIL: job.log 里仍然没有 tar 的报错"
  exit 1
fi
