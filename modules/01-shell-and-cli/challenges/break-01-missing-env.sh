#!/bin/bash
# 挑战 01-01：明明设置了，脚本却说没设置
# 用法：bash break-01-missing-env.sh（不需要 sudo）
set -euo pipefail

dir="$HOME/lab01"
mkdir -p "$dir"

cat > "$dir/deploy.sh" <<'EOF'
#!/bin/bash
# 部署脚本：根据 APP_ENV 决定部署到哪个环境（请不要修改本文件）
if [ -z "${APP_ENV:-}" ]; then
  echo "错误：APP_ENV 未设置，不知道要部署到哪个环境" >&2
  exit 1
fi
echo "开始部署到 $APP_ENV 环境... 完成"
EOF
chmod +x "$dir/deploy.sh"

if ! grep -q '# lab01-challenge' "$HOME/.bashrc"; then
  cat >> "$HOME/.bashrc" <<'EOF'

# lab01-challenge：部署环境配置
APP_ENV=production
EOF
fi

cat <<EOF

💥 故障已注入。

背景：同事在 ~/.bashrc 里配置了部署环境，然后交给你一个部署脚本。

症状：
  - 重新登录（或 source ~/.bashrc）后，echo \$APP_ENV 能看到 production
  - 但运行 ~/lab01/deploy.sh 却报"APP_ENV 未设置"

任务：
  1. 找出原因
  2. 修复（不要修改 deploy.sh）
  3. 运行 bash verify-01-missing-env.sh 验证
EOF
