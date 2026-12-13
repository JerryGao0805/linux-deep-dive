#!/bin/bash
# 检查实验环境是否就绪：工具是否安装、额外数据盘是否存在。
# 用法：bash ~/linux-deep-dive/00-setup-and-overview/labs/check-env.sh
set -uo pipefail

pass=0; fail=0
ok()  { echo "  ✅ $*"; pass=$((pass + 1)); }
bad() { echo "  ❌ $*"; fail=$((fail + 1)); }

echo "== cloud-init =="
if [ -f /var/lib/linux-deep-dive-ready ]; then
  ok "初始化脚本已完成"
else
  bad "初始化未完成：运行 'cloud-init status --wait' 或查看 /var/log/cloud-init-output.log"
fi

echo "== 工具 =="
for cmd in gcc gdb strace ltrace perf bpftrace lsof tcpdump nft ss ip dig \
           pvcreate mdadm mkfs.xfs mkfs.btrfs debugfs parted fio stress-ng sar iostat \
           setfacl getcap man; do
  if command -v "$cmd" >/dev/null 2>&1; then ok "$cmd"; else bad "$cmd 未安装"; fi
done

# perf 是内核版本相关的，命令存在不代表可用
if perf --version >/dev/null 2>&1; then ok "perf 可运行"; else bad "perf 与当前内核不匹配"; fi

echo "== 额外数据盘 =="
# 根盘之外、没有分区也没有挂载的 NVMe 磁盘
root_disk=$(lsblk -no PKNAME "$(findmnt -no SOURCE /)")
extra=$(lsblk -dno NAME,TYPE | awk -v r="$root_disk" '$2=="disk" && $1!=r && $1 ~ /^nvme/ {print $1}')
count=$(echo "$extra" | grep -c . || true)
if [ "$count" -ge 1 ]; then
  ok "发现 $count 块额外数据盘：$(echo $extra)"
else
  bad "没有发现额外数据盘"
fi

echo
echo "结果：$pass 通过，$fail 失败"
[ "$fail" -eq 0 ]
