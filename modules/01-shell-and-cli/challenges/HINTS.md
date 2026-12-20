# 模块 01 挑战提示

> 每次只展开一级，自己试一会儿再看下一级。

## 挑战 01-01：明明设置了，脚本却说没设置

<details>
<summary>提示 1：脚本是在哪里运行的？</summary>

`./deploy.sh` 不是在你当前的 shell 里运行的，而是一个**新的子进程**（第一行 `#!/bin/bash` 会启动一个新的 bash）。问题变成：父 shell 里的变量，子进程能看到吗？

</details>

<details>
<summary>提示 2：对比两种变量</summary>

```bash
$ set | grep APP_ENV     # set 列出当前 shell 的所有变量
$ env | grep APP_ENV     # env 只列出会传给子进程的"环境变量"
```

两条命令的结果一样吗？

</details>

<details>
<summary>提示 3：修复</summary>

把 `~/.bashrc` 里那一行改成 `export APP_ENV=production`，然后 `source ~/.bashrc` 或重新登录。

</details>

**复盘**：shell 变量只活在当前 shell 里；`export` 之后才会被复制进子进程的环境。子进程拿到的是一份**副本**，它改了也影响不到父进程。附加题答案：`APP_ENV=staging ~/lab01/deploy.sh`——这种写法只对这一条命令生效，非常常用。

---

## 挑战 01-02：日志里没有错误

<details>
<summary>提示 1：错误跑到哪去了？</summary>

你手动运行 `./run-job.sh` 时，报错是不是直接打在了终端上？在 cron 里运行时没有终端，这些报错就丢了（或被发成系统邮件，没人看）。

</details>

<details>
<summary>提示 2：重定向是按从左到右的顺序执行的</summary>

逐步想 `./job.sh 2>&1 >> job.log` 做了什么：

1. 一开始：fd 1 → 终端，fd 2 → 终端
2. `2>&1`：让 fd 2 指向 fd 1 **此刻**指向的地方 →  fd 2 → ?
3. `>> job.log`：让 fd 1 指向 job.log →  fd 1 → job.log

最后 fd 2 指向哪里？

</details>

<details>
<summary>提示 3：修复</summary>

交换顺序：`./job.sh >> job.log 2>&1`。先让 fd 1 指向文件，再让 fd 2 复制 fd 1。

</details>

**复盘**：`2>&1` 不是"把错误和输出合并"，而是"让 fd 2 **现在**指向 fd 1 当前指向的东西"，是一次赋值。这是线上最常见的日志丢失原因之一。附加题：`/etc/myapp` 不存在。
