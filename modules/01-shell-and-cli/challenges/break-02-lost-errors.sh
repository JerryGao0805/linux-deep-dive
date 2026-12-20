#!/bin/bash
# 挑战 01-02：日志里没有错误
# 用法：bash break-02-lost-errors.sh（不需要 sudo）
set -euo pipefail

dir="$HOME/lab01"
mkdir -p "$dir"

cat > "$dir/job.sh" <<'EOF'
#!/bin/bash
# 备份任务（请不要修改本文件）
echo "$(date '+%F %T') 开始备份 /etc/myapp"
tar -czf /tmp/myapp-backup.tar.gz /etc/myapp
echo "$(date '+%F %T') 备份结束"
EOF

cat > "$dir/run-job.sh" <<'EOF'
#!/bin/bash
# 定时任务入口：每晚由 cron 调用，所有输出都应该记录到 job.log
cd "$(dirname "$0")"
./job.sh 2>&1 >> job.log
EOF

chmod +x "$dir/job.sh" "$dir/run-job.sh"
rm -f "$dir/job.log"

cat <<EOF

💥 故障已注入。

背景：~/lab01/run-job.sh 每晚由 cron 运行备份任务，输出记录在 ~/lab01/job.log。
今天发现备份文件根本没生成，可是 job.log 里只有"开始"和"结束"，看不到任何报错。

先自己运行一次感受一下：
  cd ~/lab01 && ./run-job.sh
  cat job.log

任务：
  1. 为什么错误信息没进 job.log？它跑到哪里去了？
  2. 修改 run-job.sh，让错误也记录进 job.log（不要改 job.sh）
  3. 运行 bash verify-02-lost-errors.sh 验证
EOF
