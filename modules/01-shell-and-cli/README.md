# 模块 01：Shell 与命令行进阶

## 学习目标

学完本模块，你应该能回答：

- 你敲下一行命令后，shell 按什么顺序处理它？为什么 `rm my file` 删的不是 `my file`？
- 什么是**文件描述符**？`>`、`2>`、`2>&1`、`|` 在内核层面到底做了什么？
- **shell 变量**和**环境变量**有什么区别？为什么脚本里读不到你刚设置的变量？
- 命令的**退出码**是什么？`&&` 和 `||` 怎么用？
- 怎么用 `grep` / `awk` / `sort` / `uniq` 在几万行日志里快速定位问题？

---

## 核心原理

### 1. shell 只是一个普通程序

bash 没有任何特权，它就是一个循环：

```
 ┌─► 读一行输入
 │      │
 │   ① 拆分成单词（按空格，但引号内的不拆）
 │   ② 展开：$变量  $(命令)  *通配符  ~
 │   ③ 处理重定向：>  2>  <  |
 │   ④ 执行：内建命令直接执行；外部命令 fork + exec
 │   ⑤ 等待它结束，把退出码存进 $?
 └──────┘
```

**最重要的一点**：展开发生在执行之前。`ls *.txt` 中，`ls` 根本看不到 `*`，它收到的是 shell 已经展开好的文件名列表。

### 2. 文件描述符（file descriptor, fd）

每个进程都有一张"打开文件表"，用小整数编号。程序读写数据时只认编号，不关心它后面是终端、文件还是管道：

```
 进程的 fd 表               指向
 ┌────┬──────────────┐
 │ 0  │ 标准输入 stdin  │ ──► 终端（键盘）
 │ 1  │ 标准输出 stdout │ ──► 终端（屏幕）
 │ 2  │ 标准错误 stderr │ ──► 终端（屏幕）
 │ 3  │ ...           │ ──► 程序自己打开的文件
 └────┴──────────────┘
```

- **重定向**：shell 在 exec 命令**之前**，把 fd 1 或 fd 2 改成指向别的文件。程序本身毫不知情，它照样往 fd 1 写。
- **管道 `a | b`**：内核创建一块缓冲区（管道），把 `a` 的 fd 1 接到写端、`b` 的 fd 0 接到读端，两个进程**同时运行**。
- 正常输出走 fd 1，错误信息走 fd 2。分开的好处：`cmd > result.txt` 时错误仍然显示在屏幕上，不会混进结果里。

### 3. 变量与子进程

```
 父 shell                       子进程（./script.sh）
 ┌─────────────────────┐        ┌─────────────────────┐
 │ shell 变量: NAME=a   │  fork  │                     │
 │ 环境变量: PATH, HOME │ ─────► │ 环境变量: PATH, HOME │  ← 只有环境变量被复制过来
 │          (export 的) │  复制   │ （一份副本）          │
 └─────────────────────┘        └─────────────────────┘
```

- 普通的 `NAME=a` 只是当前 shell 的变量；`export NAME` 之后才会传给子进程
- 子进程拿到的是**副本**，它改了不影响父进程（这也是 `cd` 必须是内建命令的原因）

### 4. 退出码

每个命令结束时返回一个 0-255 的数字：**0 表示成功，非 0 表示失败**。`$?` 保存上一个命令的退出码。

---

## 动手实验

> 先登录实验机并同步模块：本地 `make sync && make ssh`。所有实验在 `~/lab01` 下进行：`mkdir -p ~/lab01 && cd ~/lab01`

### 实验 1：引号与展开

```bash
$ echo $HOME
$ echo "$HOME"           # 双引号：变量会展开
$ echo '$HOME'           # 单引号：原样输出，什么都不展开
$ echo "今天是 $(date +%F)"     # $(...)：命令替换，把命令的输出放到这里

$ touch a.txt b.txt c.log
$ echo *.txt             # 是 echo 展开了 *，还是 shell？
$ echo "*.txt"           # 加了引号呢？
```

一个真实的坑：

```bash
$ touch "my file"
$ ls
$ rm my file             # 报了什么错？rm 收到了几个参数？
$ rm "my file"           # 正确写法
```

**结论**：处理变量和文件名时，**习惯性地加双引号**：`rm "$file"`，而不是 `rm $file`。

### 实验 2：文件描述符与重定向

```bash
$ ls -l /proc/$$/fd      # 当前 shell 的 0、1、2 指向哪里？（/dev/pts/0 就是你的终端）

$ ls /etc/hostname /nonexistent                   # 一行正常输出，一行错误
$ ls /etc/hostname /nonexistent > out.txt         # 错误仍然显示在屏幕上，为什么？
$ cat out.txt
$ ls /etc/hostname /nonexistent 2> err.txt        # 只把错误存起来
$ cat err.txt
$ ls /etc/hostname /nonexistent > all.txt 2>&1    # 两个都存进文件
$ cat all.txt
$ ls /etc/hostname /nonexistent 2> /dev/null      # 丢弃错误（很常用）
```

`>` 是覆盖，`>>` 是追加：

```bash
$ echo first > log.txt
$ echo second >> log.txt
$ cat log.txt
```

亲眼看看重定向改了什么——让一个进程在后台待着，看它的 fd：

```bash
$ sleep 300 > /tmp/sleep-out.txt &
$ ps -ef | grep sleep          # 记下 sleep 的 PID
$ ls -l /proc/<PID>/fd         # 把 <PID> 换成上面的数字：fd 1 指向了谁？
$ kill <PID>
```

### 实验 3：管道

```bash
$ ls /usr/bin | wc -l          # /usr/bin 下有多少个命令
$ ps -ef | grep sshd           # 最常见的管道用法
$ cat /etc/passwd | head -3
```

管道两端是**同时运行**的两个进程，中间是内核里的一块缓冲区：

```bash
$ sleep 300 | sleep 300 &
$ ps -ef | grep sleep          # 两个 sleep 的 PID
$ ls -l /proc/<第一个PID>/fd    # fd 1 → pipe:[一串数字]
$ ls -l /proc/<第二个PID>/fd    # fd 0 → pipe:[同一串数字]  ← 同一个管道！
$ kill %1
```

### 实验 4：变量、环境变量与子进程

```bash
$ NAME=jerry
$ echo $NAME
$ bash                  # 启动一个子 shell
$ echo $NAME            # 空的！
$ exit                  # 回到父 shell

$ export NAME
$ bash
$ echo $NAME            # 现在有了
$ NAME=tom              # 在子 shell 里改掉它
$ exit
$ echo $NAME            # 父 shell 里还是 jerry
```

只对一条命令临时设置环境变量（非常常用）：

```bash
$ date
$ TZ=Asia/Shanghai date
$ TZ=America/New_York date
$ echo $TZ              # 空的：只影响了那一条命令
```

查看环境变量：

```bash
$ env                   # 当前所有环境变量
$ env | grep PATH
$ echo $PATH
```

### 实验 5：退出码与 `&&` / `||`

```bash
$ ls /etc/hostname
$ echo $?               # 0
$ ls /nonexistent
$ echo $?               # 非 0
$ grep root /etc/passwd
$ echo $?
$ grep nobody-here /etc/passwd
$ echo $?               # grep 没找到时返回 1
```

```bash
$ mkdir -p /tmp/demo && cd /tmp/demo        # 前一个成功，才执行后一个
$ ls /nonexistent || echo "目录不存在"        # 前一个失败，才执行后一个
$ cd ~/lab01
```

> 写脚本时 `cd /some/dir && rm -rf *` 比 `cd /some/dir; rm -rf *` 安全得多。想想如果 `cd` 失败了，后者会在哪个目录执行 `rm`？

### 实验 6：日志分析实战

这是工程师每天都在做的事。先生成一份模拟的 nginx 访问日志（约 8000 行，一小时的流量）：

```bash
$ bash ~/linux-deep-dive/01-shell-and-cli/labs/gen-access-log.sh
$ cd ~/lab01
$ head -3 access.log
$ wc -l access.log
```

每行的格式，按空格分隔后的字段编号：

```
192.0.2.10 - - [16/Dec/2026:10:00:01 +0000] "GET /api/users HTTP/1.1" 200 3029 "-" "Mozilla/5.0" 0.203
    $1             $4                         $6     $7               $9   $10        $12        $13
    IP            时间                        方法   路径             状态码 字节数       客户端      耗时(秒)
```

**你只需要这几块积木：**

| 命令 | 作用 | 例子 |
|---|---|---|
| `grep 关键词 文件` | 找出包含关键词的行 | `grep POST access.log` |
| `grep -c` / `grep -v` | 计数 / 反选 | `grep -c POST access.log` |
| `awk '{print $1}'` | 取出第 1 列 | `awk '{print $7}' access.log` |
| `awk '$9 == 404'` | 只保留第 9 列等于 404 的行 | `awk '$9 >= 500' access.log` |
| `sort` | 排序（`-n` 按数字，`-r` 倒序） | `sort -rn` |
| `uniq -c` | 合并相邻的重复行并计数（**必须先 sort**） | `sort \| uniq -c` |
| `head` / `tail` | 前 / 后 N 行 | `head -10` |
| `wc -l` | 数行数 | |

最经典的组合，记住它，会用一辈子：

```bash
$ awk '{print $1}' access.log | sort | uniq -c | sort -rn | head
# 取出 IP → 排序 → 计数 → 按次数倒序 → 前 10 名
```

**现在自己动手，回答下面的问题**（先自己写，写不出来再展开答案）：

1. 状态码分布：每种状态码各有多少个？
2. 有一个 IP 看起来在攻击网站。它是谁？它在请求什么？什么时间段？
3. 有一段时间网站出了故障。是哪个接口？什么状态码？从几点几分到几点几分？
4. 最慢的 5 个请求是哪些？
5. 用 `sed` 把日志里所有 IP 替换成 `x.x.x.x`（把日志发给别人前脱敏），输出到 `masked.log`

<details>
<summary>参考答案 1：状态码分布</summary>

```bash
$ awk '{print $9}' access.log | sort | uniq -c | sort -rn
```

</details>

<details>
<summary>参考答案 2：攻击者</summary>

```bash
$ awk '$9 == 404' access.log | awk '{print $1}' | sort | uniq -c | sort -rn | head -3
$ grep 203.0.113.66 access.log | head
$ grep 203.0.113.66 access.log | awk '{print $7}' | sort | uniq -c
$ grep 203.0.113.66 access.log | head -1
$ grep 203.0.113.66 access.log | tail -1
```

`/wp-login.php` 是 WordPress 的登录页，我们的网站根本不是 WordPress——典型的自动化扫描/暴力破解。真实环境里下一步是用防火墙封掉这个 IP（模块 08）。

</details>

<details>
<summary>参考答案 3：故障时间段</summary>

```bash
$ awk '$9 >= 500' access.log | awk '{print $7}' | sort | uniq -c       # 哪个接口出错最多
$ awk '$9 == 502' access.log | head -3
$ awk '$9 == 502' access.log | tail -3                                    # 第一条和最后一条的时间
$ awk '$9 == 502' access.log | awk '{print $4}' | cut -c 14-18 | sort | uniq -c   # 按分钟统计
```

`cut -c 14-18` 是按字符位置截取，从 `[16/Dec/2026:10:42:07` 中取出 `10:42`。

注意 502 请求的耗时都接近 5 秒：nginx 等上游服务等了 5 秒超时，于是返回 502 Bad Gateway。这是"上游服务挂了/卡住了"的典型特征。

</details>

<details>
<summary>参考答案 4：最慢的请求</summary>

```bash
$ sort -k13 -rn access.log | head -5            # -k13：按第 13 列排序
$ awk '{print $13, $7}' access.log | sort -rn | head -5   # 或者先取出需要的列
```

</details>

<details>
<summary>参考答案 5：脱敏</summary>

```bash
$ sed 's/^[0-9.]*/x.x.x.x/' access.log > masked.log
$ head -3 masked.log
```

`s/旧/新/` 是 sed 最常用的功能：`^` 表示行首，`[0-9.]*` 表示"任意多个数字或点"。

`sed -i 's/旧/新/' 文件` 会**直接修改原文件**，改配置文件时常用，但用之前先不带 `-i` 跑一次看看效果。

</details>

---

## 排障挑战

```bash
$ cd ~/linux-deep-dive/01-shell-and-cli/challenges

$ bash break-01-missing-env.sh      # 挑战 1：明明设置了，脚本却说没设置
$ bash verify-01-missing-env.sh

$ bash break-02-lost-errors.sh      # 挑战 2：日志里没有错误
$ bash verify-02-lost-errors.sh
```

两个都是线上真实高频问题。卡住了看 `HINTS.md`。

做完后清理：把 `~/.bashrc` 末尾 `lab01-challenge` 那两行删掉（`nano ~/.bashrc` 或 `vim ~/.bashrc`）。

---

## 思考题

1. `ls > ls.txt` 之后 `cat ls.txt`，里面会出现 `ls.txt` 自己吗？为什么？（提示：重定向和 ls 执行，谁先发生？）
2. `cat bigfile.txt > bigfile.txt` 之后文件变成什么样了？为什么？
3. `ps -ef | grep sshd` 的结果里，经常多出一行 `grep sshd` 自己。为什么 grep 能看到自己？
4. `sudo echo hello > /root/test.txt` 会报 Permission denied，为什么 sudo 没起作用？（提示：重定向是谁做的？）

## 延伸阅读

- `man bash` 中的 EXPANSION、REDIRECTION 两节（很长，挑着看）
- `help export`、`help cd`：内建命令用 `help` 看帮助
- 书：《The Linux Command Line》(William Shotts) 第 6-7 章、第 19-20 章，免费在线：<https://linuxcommand.org/tlcl.php>

## 下一步

模块 02 —— 用户、权限与认证：为什么 `sudo echo > file` 不行，`/etc/passwd` 和 `/etc/shadow` 各存了什么。
