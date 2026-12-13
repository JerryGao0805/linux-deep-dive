# 挑战 00-01 提示：消失的文件

> 每次只展开一级，自己试一会儿再看下一级。

<details>
<summary>提示 1：先确认问题出在"文件"还是"工具"</summary>

`cat` 能读到，说明文件确实存在。换一个不经过 `ls` 的方式列目录试试：`echo ~/lab00/*`（通配符由 shell 自己展开，不调用任何外部程序），或者 `stat ~/lab00/secret.txt`。

</details>

<details>
<summary>提示 2：你敲的 ls，到底是哪个 ls？</summary>

shell 找命令的顺序是：alias → 函数 → 内建命令 → 按 `$PATH` 从左到右搜索可执行文件。试试：

```bash
type -a ls
echo $PATH
```

</details>

<details>
<summary>提示 3：看看这个"ls"是什么东西</summary>

```bash
file /usr/local/bin/ls
cat /usr/local/bin/ls
ls -l /usr/local/bin/ls      # 想想：这里的 ls 又是哪个？
```

</details>

<details>
<summary>提示 4：修复与收尾</summary>

删除冒牌货：`sudo rm /usr/local/bin/ls`。

如果当前 shell 之后报 `bash: /usr/local/bin/ls: No such file or directory`：bash 会把找到过的命令路径缓存起来（`hash` 命令可查看），缓存指向的文件已不存在。运行 `hash -r` 清空缓存，或重新登录。

</details>

## 复盘（修复后再读）

- 这个"冒牌 ls"是一种最朴素的 **rootkit** 思路：替换或劫持系统命令来隐藏东西。真实的入侵排查中，不能完全相信被入侵机器上的命令输出。
- `/usr/local/bin` 在 PATH 中排在 `/usr/bin` 之前，本意是让管理员自己安装的软件可以覆盖系统自带版本——同一个机制既是特性也是风险。
- 写进 `notes/` 的问题：`echo ~/lab00/*` 为什么能绕过它？`sudo ls` 会不会也被骗？（提示：`sudo` 有自己的 `secure_path`，看 `sudo -l` 或 `/etc/sudoers`）
