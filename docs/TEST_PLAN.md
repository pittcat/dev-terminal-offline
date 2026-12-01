# 发布验收测试

## 环境

`make prepare-ubuntu` 只在联网准备阶段执行：下载并校验 Ubuntu Base 22.04.5 / 24.04.5 rootfs，构建固定提交的 proot 5.5 测试工具，由宿主机 APT 下载并验证 Git 与 util-linux 软件包，再在 rootfs 中离线执行 dpkg。它不修改宿主机软件，也不需要 sudo。

`make test-ubuntu` 与 `make test-release` 不执行准备步骤，不下载任何内容。两个 rootfs 分别提供 Ubuntu 22.04 glibc 2.35 和 Ubuntu 24.04 glibc 2.39 的真实用户态；测试使用宿主机内核，不将其声明为 QEMU 或内核级兼容性验证。

当前宿主机禁止无特权网络命名空间，且 proot 与 strace 都依赖 ptrace、不能嵌套。宿主机原生安装、Zsh 和 Neovim 测试使用 `strace -f -e trace=network`，任何 `AF_INET` / `AF_INET6` 调用都会失败；两个 rootfs 的完整验收则把 HTTP/HTTPS 代理指向不可用的本地端口，且不设置 `NO_PROXY` / `no_proxy` 绕过规则，证明所有操作在该离线约束下成功。两种证据范围分别记录，不把代理测试表述为系统调用级审计或内核级网络隔离。

proot 在访客进程留下日志进程替换时可能丢失其非零退出码，因此验收同时要求 proot 成功退出和访客在全部断言后写入 `.release-tests-passed` 标记；只有输出文字或退出码不算通过。

`make prepare-qemu` 只在联网准备阶段通过宿主机 APT 下载并校验用户态 QEMU 与匹配内核，再解压到测试缓存，不修改宿主机软件。`make test-qemu` 使用 `-nic none` 分别启动 Ubuntu 22.04 / 24.04 虚拟机，访客只有 loopback 接口，不配置任何网卡或外部路由；完整发布包验收必须在该硬件级网络隔离环境中通过。测试同时检查访客接口清单与全部断言完成后的成功标记，不把 QEMU 进程退出或部分输出视为通过。

## 测试矩阵

| 范围 | 验证内容 |
| --- | --- |
| 发布文件 | 外层 SHA256、压缩包、目录、权限、许可证、manifest、包内逐文件 SHA256。 |
| 安装 | 全新普通用户、已有 Bash/Zsh/Neovim 配置、无 sudo、重复安装。 |
| 离线 | 宿主机安装、Zsh、Neovim 首次与再次启动、插件、Treesitter 无 IP 网络系统调用；两个 rootfs 全流程在不可达代理约束下通过；两个无网卡 QEMU 访客在完全断网环境下通过完整验收。 |
| Shell | `devzsh` 环境、Powerlevel10k、Git 状态、自动建议、语法高亮、zoxide `z`/`zi` 与数据库查询、历史持久化。 |
| fzf | Ctrl+R、Ctrl+T、Alt+C、Ctrl+G 绑定及 `devfzf` 版本。 |
| 工具 | rg、fd、bat、zoxide、fzf 均可执行。 |
| Neovim | 16 个运行插件、10 个 parser、语法解析与高亮查询、Telescope、Gitsigns、Oil、补全、状态栏、vim-better-default、vim-surround 和 which-key.nvim。 |
| 完整性 | 包文件损坏和已安装文件损坏均被 SHA256 检查拒绝。 |
| 异常 | 无权限路径、缺少系统命令、已有安装目录、安装中断、升级中断、损坏升级。 |
| 生命周期 | 失败回滚、正常升级、卸载后重装、历史和用户原配置保留。 |

## 命令

```bash
make package
make test-runtime test-shell test-nvim test-installer
make prepare-ubuntu
make test-ubuntu
make prepare-qemu
make test-qemu
```

完整执行已准备的验收环境：

```bash
make test-release
```

单独验收一个系统：

```bash
./tests/test_ubuntu.sh 22.04
./tests/test_ubuntu.sh 24.04
./tests/test_qemu.sh 22.04
./tests/test_qemu.sh 24.04
```

rootfs 与 QEMU 日志位于 `build/test-results/`，宿主原生网络跟踪由各测试临时目录在失败时输出。实际结果记录在 `docs/TEST_REPORT.md`，最终发布目录包含对应 `TEST_REPORT.md`。
