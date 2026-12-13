# linux-deep-dive

在 AWS EC2 上动手学 Linux：从内核原理到运维实战。

每个模块 = **原理讲解** + **亲手实验** + **排障挑战**（先把系统搞坏，再自己修好）。实验机用 Terraform 管理，**用完即销毁**，所以可以放心做破坏性实验。

## 前置条件（本地 Mac）

- AWS CLI 已配置凭证：`aws sts get-caller-identity` 能返回身份
- Terraform ≥ 1.6
- SSH 密钥 `~/.ssh/id_ed25519`（没有就 `ssh-keygen -t ed25519`；用别的密钥：`make up SSH_KEY=~/.ssh/xxx`）

## 快速开始

```bash
make up       # 创建实验机（VPC + 安全组 + t3.medium Ubuntu 24.04 + 3 块 5GiB 数据盘）
make wait     # 等待工具安装完成
make sync     # 把 modules/ 同步到实验机 ~/linux-deep-dive/
make ssh      # 登录

make down     # 学完销毁，停止计费 ←←← 别忘了
make status   # 检查是否还有实例在跑
make help     # 全部命令
```

## 成本

| 资源 | 价格（us-east-1，约） |
|---|---|
| t3.medium | $0.042 / 小时 |
| EBS gp3 20 + 3×5 GiB | 按小时折算，约 $0.004 / 小时 |
| 公网 IPv4 | $0.005 / 小时 |
| VPC / 安全组 / 密钥对 | 免费 |

每次学 2 小时、每周 3 次，一个月约 **$1-2**。不 `make down` 一直开着则约 $37/月。

> 可选：在 AWS 控制台 → Billing → Budgets 建一个 $10/月的预算告警，防止忘记销毁。

## 学习路线

- [ ] **00 环境与 Linux 全景** —— 内核 vs 用户空间、系统调用、`/proc` `/sys`、命令是如何被执行的
- [ ] **01 Shell 与命令行进阶** —— bash 解析顺序、文件描述符/重定向/管道、环境变量与子进程、grep/sed/awk
- [ ] **02 用户、权限与认证** —— uid/gid、rwx、SUID/SGID/sticky、umask、ACL、capabilities、sudo、PAM
- [ ] **03 文件系统 I：VFS 与 inode** —— 一切皆文件、inode/dentry、硬链接/软链接、FHS、虚拟文件系统
- [ ] **04 文件系统 II：磁盘与存储** —— NVMe/EBS、GPT 分区、ext4/xfs/btrfs、fstab、LVM、RAID、ext4 内部结构
- [ ] **05 启动流程与 systemd** —— UEFI→GRUB→kernel→initramfs→systemd、unit、journald、timer
- [ ] **06 进程与调度** —— fork/exec/wait、进程状态、信号、僵尸/孤儿、调度器与 nice
- [ ] **07 内存管理** —— 虚拟内存、页表、page cache、swap、OOM killer、mmap
- [ ] **08 网络** —— 协议栈、ip/ss、路由、DNS、TCP 状态机、nftables、tcpdump、netns 手搭网络
- [ ] **09 软件包与程序构建** —— apt/dpkg、ELF、动态链接、从源码编译
- [ ] **10 容器原理** —— namespaces、cgroups v2、overlayfs，不用 Docker 手搓容器
- [ ] **11 可观测性与性能分析** —— USE 方法、sar/iostat/pidstat、perf、bpftrace、火焰图
- [ ] **12 运维实战与综合排障** —— cron、logrotate、备份、SSH 加固、防火墙、sysctl、综合故障
- [ ] **13 内核（进阶可选）** —— 编译内核、写内核模块

模块按学习进度逐个编写，已完成的在 `modules/` 下。

## 目录结构

```
infra/      Terraform：VPC、安全组、EC2、数据盘；user_data.sh 负责装工具
modules/    每个模块：README.md（原理+实验）、labs/（实验脚本）、challenges/（break/verify/HINTS）
notes/      你自己的学习笔记（实验机会被销毁，笔记留在这里并提交到 git）
```

## 排障挑战怎么玩

```bash
sudo bash break-XX-*.sh    # 注入故障，只告诉你症状
# ……自己排查、修复……
bash verify-XX-*.sh        # 检查是否修好
```

卡住时看 `HINTS.md`，提示是分级折叠的，一次只看一级。如果把机器彻底搞坏了（连不上、起不来）：`make down && make up`。
