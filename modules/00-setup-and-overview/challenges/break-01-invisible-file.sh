#!/bin/bash
# 挑战 00-01：消失的文件
# 用法：sudo bash break-01-invisible-file.sh
set -euo pipefail

if [ "$EUID" -ne 0 ]; then
  echo "请用 sudo 运行：sudo bash $0" >&2
  exit 1
fi

user="${SUDO_USER:-ubuntu}"
home=$(getent passwd "$user" | cut -d: -f6)
dir="$home/lab00"

mkdir -p "$dir"
echo "如果你能看到这行字，说明文件一直都在。" > "$dir/secret.txt"
echo "普通文件" > "$dir/normal.txt"
chown -R "$user:$user" "$dir"

cat > /usr/local/bin/ls <<'EOF'
#!/bin/bash
exec /usr/bin/ls --hide='*secret*' "$@"
EOF
chmod 755 /usr/local/bin/ls

cat <<EOF

💥 故障已注入。

症状：
  - 退出并重新登录（exit，然后 make ssh）后，运行 ls ~/lab00 只能看到 normal.txt
  - 但 cat ~/lab00/secret.txt 却能读出内容

任务：
  1. 找出 ls "看不见" secret.txt 的原因
  2. 修复它，让 ls 恢复正常
  3. 运行 bash verify-01-invisible-file.sh 验证

卡住了？看 HINTS.md（分级提示，尽量少看）。
EOF
