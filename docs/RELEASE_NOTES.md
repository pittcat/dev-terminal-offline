# DevTerminal Offline v1.0.0

面向 Ubuntu 22.04 / 24.04 x86_64 的固定版本离线终端环境。安装与首次启动均不需要网络、sudo、apt、Git 或编译器。

## 包含内容

- Zsh 5.8.1、Powerlevel10k、自动建议、语法高亮、补全和 fzf 快捷键。
- Neovim 0.11.5、13 个预装运行插件，以及 C、C++、Rust、Python、Bash、Lua、JSON、YAML、Markdown 和 Markdown inline parser。
- fzf、ripgrep、fd、bat、zoxide 和 gitstatusd。
- 独立配置、安装、重复安装、升级、失败回滚、健康检查和卸载工具。
- 完整软件版本清单、上游许可证与包内逐文件 SHA256 校验值。

## 安装

在发布文件所在目录验证并解压：

```bash
sha256sum -c SHA256SUMS
tar -xzf dev-terminal-offline-v1.0.0-linux-x86_64.tar.gz
cd dev-terminal-offline
./install.sh
```

详细步骤见包内 `docs/INSTALL.md`，命令与快捷键见 `docs/USAGE.md`。

## 支持边界

最低 glibc 为 2.35，不替换目标机 glibc、ld-linux 或其他系统 ABI 库。用户原有 `~/.zshrc`、`~/.bashrc` 和 `~/.config/nvim` 不会被覆盖。

第一版不内置 LSP 服务器；仅使用目标机已经安装的语言服务器，缺失时不会尝试下载。Git 状态与 Gitsigns 使用目标机已有 Git，其他功能不依赖 Git。Nerd Font 属于可选的本地终端客户端配置。
