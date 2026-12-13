#!/bin/bash
# cloud-init 在首次启动时以 root 身份执行本脚本。
# 日志：/var/log/cloud-init-output.log
# 等待完成：cloud-init status --wait
set -euxo pipefail

export DEBIAN_FRONTEND=noninteractive

hostnamectl set-hostname linux-lab

apt-get update -y
apt-get install -y \
  build-essential gdb strace ltrace \
  sysstat htop iotop lsof psmisc procps tree jq bc \
  tcpdump nftables iproute2 dnsutils net-tools iputils-ping traceroute netcat-openbsd \
  lvm2 mdadm xfsprogs btrfs-progs e2fsprogs parted gdisk \
  fio stress-ng \
  bpftrace bpfcc-tools linux-tools-common linux-tools-aws "linux-tools-$(uname -r)" \
  man-db manpages manpages-dev manpages-posix \
  acl attr libcap2-bin

# Ubuntu cloud 镜像默认精简了 man 手册，恢复它（学习 Linux 离不开 man）
if command -v unminimize >/dev/null 2>&1; then
  yes | unminimize || true
fi

# 开启 sysstat 历史采集（sar 用）
sed -i 's/^ENABLED="false"/ENABLED="true"/' /etc/default/sysstat || true
systemctl enable --now sysstat || true

# 登录提示
cat >/etc/motd <<'EOF'

  ============================================================
   linux-deep-dive 学习机
   - 这是一次性实验环境：随时可以 make down && make up 重建
   - 放心做破坏性实验，但重要笔记请写回本地仓库的 notes/
   - 额外数据盘：lsblk 查看（nvme1n1 / nvme2n1 / nvme3n1）
  ============================================================

EOF

touch /var/lib/linux-deep-dive-ready
