# 模块 00：环境搭建与 Linux 全景

## 学习目标

学完本模块，你应该能回答：

- "Linux"到底指什么？内核、发行版、GNU 工具分别是什么关系？
- 什么是**用户空间**和**内核空间**？为什么要分开？
- 什么是**系统调用**？一个 `ls` 命令背后，内核替它做了哪些事？
- `/proc` 和 `/sys` 里的"文件"是从哪来的？
- 你在终端敲下一个命令，shell 是怎么找到并运行它的？

---

## 第一步：启动实验机

在**本地 Mac** 的仓库根目录：

```bash
make up      # 创建 VPC、安全组、EC2（约 1 分钟）
make wait    # 等待 cloud-init 装完工具（约 3-5 分钟）
make sync    # 把 modules/ 同步到实验机的 ~/linux-deep-dive/
make ssh     # 登录
```

登录后先跑一下环境检查：

```bash
bash ~/linux-deep-dive/00-setup-and-overview/labs/check-env.sh
```

> 💰 **学完一定要 `make down`**。忘了也没关系，`make status` 可以随时检查有没有实例在计费。

### 刚才发生了什么？SSH 公钥认证简述

`make ssh` 本质上是 `ssh -i ~/.ssh/id_ed25519 ubuntu@<IP>`：

1. Terraform 把你的**公钥**（`id_ed25519.pub`）注册到 AWS；实例首次启动时，cloud-init 把它写进 `/home/ubuntu/.ssh/authorized_keys`
2. 连接时，服务器用公钥出一道"题"，只有持有**私钥**的你能解出——私钥从不离开你的 Mac
3. 首次连接会记录服务器的 host key（防中间人攻击）。因为实验机每次重建 host key 都会变，Makefile 把它记在仓库内的 `.ssh_known_hosts`，并在 `make up/down` 时清掉，而不是污染你的 `~/.ssh/known_hosts`

登录后可以验证：`cat ~/.ssh/authorized_keys`，和本地 `cat ~/.ssh/id_ed25519.pub` 对比。

---

## 核心原理：Linux 全景图

```
 ┌──────────────────────────────────────────────────────────────┐
 │  用户空间 (User Space)        —— CPU 运行在低权限模式 (ring 3) │
 │                                                              │
 │   bash   ls   nginx   python   systemd   你的程序 ...          │
 │      │         │                                             │
 │      ▼         ▼                                             │
 │   C 标准库 glibc（printf、fopen、malloc ...）                  │
 │      │  把请求翻译成系统调用                                    │
 ├──────┼───────────────────────────────────────────────────────┤
 │      ▼  系统调用接口（约 450 个：read/write/openat/fork/...）   │
 │                                                              │
 │  内核空间 (Kernel Space)      —— CPU 运行在高权限模式 (ring 0) │
 │                                                              │
 │   进程调度  内存管理  VFS/文件系统  网络协议栈  设备驱动          │
 ├──────────────────────────────────────────────────────────────┤
 │  硬件：CPU  内存  磁盘(EBS/NVMe)  网卡(ENA)                     │
 │  （在 EC2 上，这一层本身又是 Nitro 虚拟化出来的）                  │
 └──────────────────────────────────────────────────────────────┘
```

**几个关键概念：**

- **内核（kernel）**：严格意义上的 "Linux" 只是这个内核。它独占硬件，负责在多个程序之间分配 CPU、内存、磁盘、网络。
- **用户空间 vs 内核空间**：普通程序不能直接碰硬件或别的程序的内存。CPU 硬件层面就有权限级别，程序一越界就被内核终止（你见过的 `Segmentation fault` 就是这个）。这是 Linux 稳定和安全的基础。
- **系统调用（syscall）**：用户程序想读文件、发网络包、创建进程，只能"请求"内核代办。这个请求就是系统调用——CPU 从用户态切换到内核态，内核干完活再切回来。**理解系统调用是理解 Linux 的钥匙**，后面每个模块都会用 `strace` 看它。
- **发行版（distribution）**：内核 + GNU 工具（bash、coreutils 里的 ls/cp/cat…）+ glibc + 包管理器（apt）+ init 系统（systemd）+ 默认配置。Ubuntu、Debian、RHEL、Amazon Linux 的内核都是 Linux，差别主要在这些"外围"。
- **一切皆文件**：普通文件、目录、设备（`/dev/nvme0n1`）、进程信息（`/proc/1234`）、内核参数（`/proc/sys`）都以文件形式暴露，用同一套 `open/read/write` 操作。模块 03 会深入。

---

## 动手实验

> 约定：`$` 开头是普通用户命令，`#` 开头需要 `sudo`。请**亲手敲**，不要复制粘贴一大段——边敲边想输出是什么意思。把有意思的发现记到本地仓库的 `notes/00.md`。

### 实验 1：认识你的机器

```bash
$ uname -a                 # 内核名、主机名、内核版本、架构
$ cat /etc/os-release      # 发行版信息（注意：和内核版本是两回事）
$ hostnamectl              # 包括虚拟化类型：amazon
$ lscpu | head -20         # CPU：几个核？什么型号？有 "Hypervisor vendor" 吗？
$ free -h                  # 内存（模块 07 会解释 buff/cache 和 available）
$ lsblk                    # 块设备：一块根盘 + 3 块空白数据盘
$ df -h                    # 已挂载文件系统的使用情况
$ uptime                   # 运行时间 和 load average
```

**想一想：**
- `uname -r` 的内核版本结尾为什么是 `-aws`？（Ubuntu 给 AWS 定制编译的内核）
- `lsblk` 里的数据盘叫 `nvme1n1`，但 Terraform 里写的是 `/dev/sdf`。为什么？（提示：EC2 Nitro 把 EBS 以 NVMe 设备呈现；`ls -l /dev/disk/by-id/` 看看能否找到卷 ID）

### 实验 2：每个命令背后都是系统调用

```bash
$ strace ls /              # 每一行是一次系统调用：名字(参数) = 返回值
$ strace -c ls /           # -c：只看统计，用了哪些系统调用、各多少次
```

在 `strace ls /` 的输出里找这几行（输出很长，往上翻一下）：
- `openat(..., "/", O_RDONLY|O_DIRECTORY)` —— 打开目录
- `getdents64(...)` —— 读取目录项（这才是 "列目录" 的真正动作）
- `write(1, "bin\nboot\n...", ...)` —— 把结果写到 fd 1（标准输出）
- 开头一大堆 `openat` 打开 `.so` 文件——那是在加载动态链接库（模块 09）

再看库函数和系统调用的区别：

```bash
$ cd ~/linux-deep-dive/00-setup-and-overview/labs
$ gcc -o hello hello.c
$ ./hello
$ strace ./hello                   # 看最后几行：两次输出各对应一个 write()
$ ltrace ./hello                   # ltrace 跟踪的是库函数调用：能看到 printf
$ ./hello > out.txt && cat out.txt # 顺序变了吗？为什么？（hello.c 底部有提示）
```

### 实验 3：`/proc` 和 `/sys`——内核开的"窗口"

```bash
$ ls -l /proc/cpuinfo /proc/meminfo   # 大小显示为 0，但 cat 却有内容
$ head -5 /proc/meminfo
$ cat /proc/cmdline                   # 内核启动参数（GRUB 传进来的，模块 05）
$ cat /proc/version
$ echo $$                             # 当前 shell 的进程号 PID
$ ls /proc/$$                         # 这个进程的一切：内存映射、打开的文件、环境变量…
$ ls -l /proc/$$/fd                   # 当前 shell 打开的文件描述符：0 1 2 指向哪？
$ head /proc/$$/status
$ ls /sys/block/                      # 块设备
$ cat /sys/block/nvme1n1/size         # 扇区数（×512 = 字节数，算算是不是 5 GiB）
$ df -h /proc /sys                    # 它们是什么文件系统？
```

**关键理解**：`/proc` 和 `/sys` 不在磁盘上。它们是**虚拟文件系统**，你每次 `read` 时，内核**现场生成**内容。这就是为什么大小是 0、为什么内容每次都可能不同。很多监控工具（`top`、`free`、`ps`）其实就是在读 `/proc`：

```bash
$ strace -e openat free      # -e openat：只看"打开文件"这一种系统调用
```

在输出里找 `/proc/meminfo`——`free` 的数字就是从这里读出来的。

### 实验 4：shell 是怎么找到并运行命令的

```bash
$ type ls cd echo pwd       # alias？内建命令？外部程序？
$ type -a echo              # 同名的可能不止一个
$ echo $PATH                # 外部命令按这个顺序在目录里找
$ file /usr/bin/ls          # ELF 可执行文件
$ ldd /usr/bin/ls           # 它依赖哪些动态库
```

再看看"运行一个命令"时进程之间的关系：

```bash
$ echo $$                   # 当前 shell 的 PID
$ sleep 300 &               # 后台运行一个命令
$ ps -f                     # 看 sleep 那一行的 PPID（父进程 ID）——就是你的 shell
$ kill %1                   # 结束它
```

在 Linux 上"运行一个程序" = shell 先 `fork`（复制出一个子进程），子进程再 `execve`（把自己替换成 `sleep` 程序）。所以每个命令都是 shell 的子进程。模块 06 会深入。

**为什么 `cd` 必须是内建命令？** 想一想：如果 `cd` 是一个独立程序，它在子进程里改了"当前目录"，对父进程 shell 有影响吗？

### 实验 5：EC2 实例元数据（IMDSv2）

实例怎么知道自己的 ID、IP、所在可用区？通过一个只有实例内部能访问的特殊地址：

```bash
$ curl -i http://169.254.169.254/latest/meta-data/      # -i 显示响应头：第一行是 401 Unauthorized
```

我们强制了 IMDSv2：必须先用 PUT 请求拿一个 token，之后每次请求带上它（这是 AWS 文档里的标准写法）：

```bash
$ TOKEN=$(curl -s -X PUT http://169.254.169.254/latest/api/token -H "X-aws-ec2-metadata-token-ttl-seconds: 300")
$ echo $TOKEN
$ curl -H "X-aws-ec2-metadata-token: $TOKEN" http://169.254.169.254/latest/meta-data/
$ curl -H "X-aws-ec2-metadata-token: $TOKEN" http://169.254.169.254/latest/meta-data/instance-id
$ curl -H "X-aws-ec2-metadata-token: $TOKEN" http://169.254.169.254/latest/user-data
```

（输出末尾没有换行，所以提示符会紧跟在后面，不是出错。）

最后一条：这就是 `infra/user_data.sh`——cloud-init 正是从这里取到脚本并执行的。日志在 `/var/log/cloud-init-output.log`。

> 为什么要强制 IMDSv2（先 PUT 拿 token）？因为 v1 只要一个 GET 请求就能拿到实例的临时 AWS 凭证，网站有 SSRF 漏洞时攻击者可以借服务器之手偷凭证（2019 年 Capital One 事件）。

---

## 排障挑战

```bash
$ cd ~/linux-deep-dive/00-setup-and-overview/challenges
$ sudo bash break-01-invisible-file.sh
# 按提示重新登录，然后开始排查
$ bash verify-01-invisible-file.sh
```

卡住了再看 `HINTS.md`。修复后读一下 HINTS.md 最后的"复盘"。

### 场景题（在本地 Mac 上）

你换了个咖啡馆，`make ssh` 一直卡住最后超时。
1. 为什么？（提示：安全组规则只放通了哪个 IP？）
2. `ssh -v` 的输出会停在哪一步？和"密钥不对"的报错有什么不同？
3. 怎么修？（`make myip`）

---

## 思考题

1. `ls` 程序本身能直接读磁盘上的目录数据吗？为什么一定要通过内核？
2. 如果内核里有个 bug 导致崩溃，会怎样？如果 `ls` 崩溃了又会怎样？这说明了分离用户空间/内核空间的什么好处？
3. `/proc/meminfo` 的大小是 0，`cat` 是怎么知道什么时候读完的？
4. Ubuntu 和 Amazon Linux 用的都是 Linux 内核，为什么一个用 `apt` 一个用 `dnf`？

## 延伸阅读

- `man 2 intro`、`man 2 syscalls`：系统调用总览
- `man 5 proc`：`/proc` 每个文件的含义（很长，当字典查）
- `man 7 hier`：Linux 目录结构
- 书：《How Linux Works》(Brian Ward) 第 1 章；《The Linux Programming Interface》(Michael Kerrisk) 第 2-3 章
- 内核文档：<https://docs.kernel.org/>

## 下一步

模块 01 —— Shell 与命令行进阶：文件描述符、重定向和管道在内核里到底是什么。
