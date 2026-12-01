# 兼容性基线

## 支持边界

- 目标系统：Ubuntu 22.04 LTS（Jammy）与 Ubuntu 24.04 LTS（Noble）。
- 目标架构：`x86_64` / `amd64`。
- 安装用户：可写 `$HOME` 的普通用户，不需要 `sudo`。
- 必需系统组件：bash、tar、glibc、动态加载器、terminfo、libtinfo6、libcap2。
- 第一版不支持 ARM64、其他发行版，也不替换目标机的 glibc。

## 构建基线与二进制选择

Zsh 使用 Ubuntu Jammy 官方 `5.8.1-1` 二进制包，使最低目标系统成为其原生运行环境。Neovim 使用官方 Linux x86_64 发行包。fzf、ripgrep、fd、bat 和 zoxide 使用官方静态或 musl 预编译包，避免引入构建机的动态库。

构建机本身为 Ubuntu 24.04 x86_64；它不是最低兼容性证明。最终发布仍需在干净 Ubuntu 22.04 和 24.04 断网环境分别验收。

## 动态依赖策略

| 分类 | 处理方案 |
| --- | --- |
| 系统基础依赖 | glibc、动态加载器、libtinfo6、libcap2 使用目标系统版本，由安装器检测版本与可用性。 |
| 随包依赖 | Neovim 官方包附带的运行时数据随包提供；审计发现的其他非系统 ABI 库按白名单收集。 |
| 可选依赖 | Git、Nerd Font、语言服务器不是基础启动条件；缺失时降级并明确提示。 |
| 禁止随包提供 | glibc、ld-linux、libgcc_s、libstdc++ 等系统 ABI 库不从构建机复制。 |

## 已验证项目

- Jammy 官方包元数据声明 Zsh 依赖：`libc6 >= 2.34`、`libcap2 >= 1:2.10`、`libtinfo6 >= 6`。
- Zsh 的可选增强依赖为 libgdbm6、libncursesw6、libpcre3；不作为离线基础启动的强制条件。
- 静态/musl 工具不需要收集构建机共享库；仍需检查 `file` 和 `ldd` 结果。
- 安装、升级、卸载不得写入 `/etc`、`/usr`，不得修改默认登录 Shell。

## 待实测项目

- 对最终解包后的每个 ELF 执行 `file`、`ldd`、`readelf -d` 和 `readelf --version-info`，保存审计结果。
- 在 Ubuntu 22.04 与 24.04 的干净普通用户环境运行全部 Runtime。
- 在强制网络隔离下验证 Zsh、Neovim、插件和 Treesitter 首次启动。
- Nerd Font 只能安装在本地终端客户端；服务器端字体安装不能替代客户端配置。
