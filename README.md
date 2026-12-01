# DevTerminal Offline

为 Ubuntu 22.04 / 24.04 x86_64 构建可重复部署的离线 Zsh、fzf 与 Neovim 环境。所有下载只发生在外网构建阶段；安装和首次运行使用本地 Runtime、配置、插件与 parser，不修改默认登录 Shell，也不覆盖用户现有配置。

详细设计与验收标准见 `DevTerminal-Offline-Development-Plan.md`，支持边界见 `docs/COMPATIBILITY.md`。
