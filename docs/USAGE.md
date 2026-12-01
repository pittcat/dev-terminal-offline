# 使用说明

| 命令 | 用途 |
| --- | --- |
| `devzsh` | 使用独立 ZDOTDIR 启动离线 Zsh、Powerlevel10k、补全和 fzf 绑定。 |
| `devnvim` | 使用独立配置和本地 lazy 插件缓存启动 Neovim。 |
| `devfzf` | 直接运行随包 fzf。 |
| `dev-terminal-check` | 检查平台、动态依赖、配置、插件、parser 和入口。 |

Zsh 中 `Ctrl+R` 搜索历史，`Ctrl+T` 搜索文件，`Alt+C` 跳转目录，`Ctrl+G` 搜索 Git 文件。历史保存在 `~/.local/state/dev-terminal/zsh/history`。

Git 状态与 Gitsigns 使用目标机已有 Git；没有 Git 时其他 Shell 和 Neovim 功能仍可使用。

Neovim 以空格为 Leader：`Space ff` 查找文件，`Space fg` 全文搜索，`Space fb` 查找 buffer，`Space fh` 搜索帮助，`Space e` 或 `-` 打开 Oil。`:checkhealth devterminal` 检查本地插件和 parser。

C、C++、Rust、Python、Bash、Lua、JSON、YAML、Markdown 与 Markdown inline parser 已预编译。插件更新、缺失自动安装和 Treesitter 自动安装均关闭。

第一版不内置 LSP 服务器。目标机已安装 clangd、rust-analyzer、basedpyright/pyright、lua-language-server、bash-language-server 或 cmake-language-server 时会自动启用；没有服务器时仍可使用 buffer/path 补全，不会联网下载。

Nerd Font 是可选的本地终端客户端配置，服务器端安装字体不能改变 SSH 客户端显示。
