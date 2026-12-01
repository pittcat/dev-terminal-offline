# DevTerminal Offline v1.1.0 验收报告

- 验收日期：2026-12-01
- 验收对象：`dev-terminal-offline-v1.1.0-linux-x86_64.tar.gz`
- 目标平台：Ubuntu 22.04 / 24.04 x86_64，最低 glibc 2.35
- 结论：发布文件、宿主机回归、两个 Ubuntu rootfs、真实 v1.0.0 到 v1.1.0 升级，以及两个无网卡 QEMU 访客的完整验收均通过。

## 验收环境

- 宿主机：Ubuntu 24.04 x86_64，glibc 2.39。
- Ubuntu Base：22.04.5（glibc 2.35）与 24.04.5（glibc 2.39）。
- QEMU：8.2.2；两个访客共同使用宿主机提供的 7.0.0-43-generic 内核，通过 `-nic none` 启动，访客接口清单只有 `lo`。
- 安装与测试身份：UID 1000 普通用户，无 sudo，不修改系统目录或默认登录 Shell。
- 联网只用于构建期下载和准备 `prepare-ubuntu` / `prepare-qemu` 测试资产；发布包安装、首次启动、功能与生命周期验收不下载内容。
- v1.0.0 升级输入为保留的 `dev-terminal-offline-v1.0.0-linux-x86_64.tar.gz`，SHA256 为 `b91cc3fd5e537b9b952629455be1feee7c4d1bdac44c146b58706ae4e6bfce7e`。

## 命令与结果

| 命令 | 验证范围 | 实际结果 | 状态 |
| --- | --- | --- | --- |
| `make test-runtime` | 固定版本 Runtime 与动态依赖 | 7/7 组件通过，45 个 ELF、84 条动态链接分类检查通过 | 通过 |
| `make test-shell` | Zsh 插件、提示符、fzf 绑定、模块、历史与 zoxide | 全部断言通过，`z` / `zi` 函数存在，`zoxide add` / `query` 探针通过 | 通过 |
| `make test-nvim` | 首次/再次启动、16 个插件、10 个 parser、搜索、Git、迁移与无网络启动 | 全部断言通过；vim-better-default、vim-surround、which-key.nvim 加载与行为探针通过，未发现 IP 网络系统调用 | 通过 |
| `make test-installer` | 安装、幂等、入口、升级、失败回滚、卸载、冲突与无网络 | 全部断言通过 | 通过 |
| `./scripts/verify-package.sh` | 外层摘要、压缩包安全、权限、许可证、manifest、包内逐文件摘要 | 全部检查通过 | 通过 |
| `./tests/test_ubuntu.sh 22.04` | Ubuntu 22.04 rootfs 完整发布验收 | 不可达代理约束下全部断言及成功标记通过 | 通过 |
| `./tests/test_ubuntu.sh 24.04` | Ubuntu 24.04 rootfs 完整发布验收 | 不可达代理约束下全部断言及成功标记通过 | 通过 |
| `./tests/test_qemu.sh 22.04` | 无网卡 Ubuntu 22.04 虚拟机完整发布验收 | 仅 `lo`，全部断言、成功标记及正常断电通过 | 通过 |
| `./tests/test_qemu.sh 24.04` | 无网卡 Ubuntu 24.04 虚拟机完整发布验收 | 仅 `lo`，全部断言、成功标记及正常断电通过 | 通过 |
| Ubuntu 22.04 rootfs：安装 v1.0.0 后执行 v1.1.0 `upgrade.sh` | 真实旧版到新版升级 | 当前版本切换为 v1.1.0，v1.0.0 目录保留，健康检查、Zsh 与 Neovim 集成探针通过，用户配置和历史保留 | 通过 |
| Ubuntu 24.04 rootfs：安装 v1.0.0 后执行 v1.1.0 `upgrade.sh` | 真实旧版到新版升级 | 当前版本切换为 v1.1.0，v1.0.0 目录保留，健康检查、Zsh 与 Neovim 集成探针通过，用户配置和历史保留 | 通过 |

QEMU 日志保存在 `build/test-results/qemu-ubuntu-22.04.log` 与 `build/test-results/qemu-ubuntu-24.04.log`；rootfs 日志保存在同目录的 `ubuntu-22.04.log` 与 `ubuntu-24.04.log`。真实 v1.0.0 到 v1.1.0 升级日志保存在同目录的 `real-upgrade-ubuntu-22.04.log` 与 `real-upgrade-ubuntu-24.04.log`。

## 最终验收项

| 验收项 | 证据 | 状态 |
| --- | --- | --- |
| Ubuntu 22.04 安装成功 | 无网卡 QEMU 全新安装、健康检查与重装通过 | 通过 |
| Ubuntu 24.04 安装成功 | 无网卡 QEMU 全新安装、健康检查与重装通过 | 通过 |
| 完全离线安装成功 | 两个 QEMU 访客均无网卡、无外部路由，发布包安装成功 | 通过 |
| 完全离线首次启动成功 | 两个 QEMU 访客的 Zsh 与 Neovim 首次/再次启动探针通过 | 通过 |
| zoxide 替代 autojump | `z` / `zi` 由随包 zoxide 初始化；`zoxide add` / `query` 探针通过；未提供 autojump 的 `j` 命令 | 通过 |
| vim-better-default 可用 | 固定提交经最小 Neovim 兼容补丁构建；加载、`H` 映射和项目覆盖项探针通过 | 通过 |
| vim-surround 可用 | 插件本地加载，`cs"'` 将 `"Hello world!"` 改为 `'Hello world!'` | 通过 |
| which-key.nvim 可用 | 插件本地加载，`:WhichKey` 存在，无 Nerd Font 的文本按键配置断言通过 | 通过 |
| Neovim 插件全部预装 | 16 个运行插件和 10 个 parser 在两个访客中通过 | 通过 |
| 不覆盖用户原有配置 | Bash、Zsh、Neovim sentinel 在安装、升级、卸载和重装前后摘要一致 | 通过 |
| v1.0.0 可升级到 v1.1.0 | 两个 Ubuntu rootfs 中真实旧包安装、新包升级、健康检查和代表性用户操作通过 | 通过 |
| 安装和卸载可重复执行 | 重复安装、卸载后重装及历史保留断言通过 | 通过 |
| 失败能够恢复 | 安装中断、升级中断、损坏升级均保留或恢复旧 `current` 与配置 | 通过 |
| 文件完整性检查 | 外层与包内 SHA256 通过；损坏包和已安装文件损坏均被拒绝 | 通过 |

## 回滚与升级语义

- 成功升级到 v1.1.0 后，v1.0.0 版本目录按设计保留，作为故障恢复现场；`current` 指向 v1.1.0。
- 安装或升级事务失败时会自动恢复旧 `current`、配置和入口；该路径已在安装中断、升级中断和损坏升级测试中验证。
- 当前没有面向用户的手动 downgrade/rollback 命令；不能通过再次运行旧版 `install.sh` 自动把 `current` 切回 v1.0.0。若需要真正的用户级降级能力，应作为单独的安装器变更设计、实现并验收；当前只能保证失败事务自动回滚，不能把“旧目录仍存在”表述为已有手动降级能力。

## 证据边界

- QEMU 验证的是两个 Ubuntu 用户态在完全断网虚拟机中的兼容性；两个访客使用同一测试内核，不声称验证各自发行版默认内核或物理硬件。
- proot rootfs 的不可达代理测试不作为系统调用级网络审计；完全断网结论来自无网卡 QEMU 验收。宿主机原生 Zsh、Neovim 和安装器测试另以 `strace` 检查无 IP 网络调用。
- 本项目不内置 LSP 服务器，本报告不将 LSP 连接标记为已验证。Git 状态与 Gitsigns 使用测试环境已有 Git，其他功能不依赖 Git。
- SHA256 与逐文件清单提供完整性校验，不等同于上游发布者签名或供应链认证。
- 当前版本仍只支持 Ubuntu 22.04 / 24.04 x86_64；ARM64、其他发行版和其他 glibc 基线未验证。
