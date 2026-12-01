# 软件来源与版本清单

所有组件固定版本与 SHA256，不使用 `latest`。以下来源均为上游项目或 Ubuntu 官方发布渠道；哈希同时用于下载缓存与最终 Runtime 审计。

## Runtime 组件

| 组件 | 版本 | 架构 / 链接方式 | 许可证 | 官方发行文件 | SHA256 |
| --- | --- | --- | --- | --- | --- |
| Zsh | 5.8.1-1 (Ubuntu Jammy) | amd64，动态 | Zsh license（MIT 风格） | `zsh_5.8.1-1_amd64.deb` | `ca356353c30191c15d56afcb9519fc3d61534df876e29044b96bc102ed3e18ce` |
| Zsh common | 5.8.1-1 (Ubuntu Jammy) | all，运行数据 | Zsh license | `zsh-common_5.8.1-1_all.deb` | `cd5cc978a29090be42edcc116029cf9f56e8f72c43ae2038221fdd58c0d9123a` |
| gitstatusd | 1.5.4 | x86_64 musl，static-pie | GPL-3.0-or-later | `gitstatusd-linux-x86_64.tar.gz` | `9633816e7832109e530c9e2532b11a1edae08136d63aa7e40246c0339b7db304` |
| Neovim | 0.11.5 | x86_64，动态 | Apache-2.0（含 Vim 许可代码） | `nvim-linux-x86_64.tar.gz` | `b2f91117be5b5ea39edd7297156dc2a4a8df4add6c95a90809a8df19e7ab6f52` |
| fzf | 0.65.2 | linux_amd64，静态 | MIT | `fzf-0.65.2-linux_amd64.tar.gz` | `5eb8efc0e94aa559f84ea83eeba99bea7dce818e63f92b4b62e60663220f1c14` |
| ripgrep | 14.1.1 | x86_64 musl，static-pie | MIT 或 Unlicense | `ripgrep-14.1.1-x86_64-unknown-linux-musl.tar.gz` | `4cf9f2741e6c465ffdb7c26f38056a59e2a2544b51f7cc128ef28337eeae4d8e` |
| fd | 10.2.0 | x86_64 musl，static-pie | MIT 或 Apache-2.0 | `fd-v10.2.0-x86_64-unknown-linux-musl.tar.gz` | `d9bfa25ec28624545c222992e1b00673b7c9ca5eb15393c40369f10b28f9c932` |
| bat | 0.25.0 | x86_64 musl，static-pie | MIT 或 Apache-2.0 | `bat-v0.25.0-x86_64-unknown-linux-musl.tar.gz` | `93f47d76abe328c402ef712e9ac92aa6d5bc84d5adcbcaf0bbc5665e5275a941` |
| zoxide | 0.9.8 | x86_64 musl，static-pie | MIT | `zoxide-0.9.8-x86_64-unknown-linux-musl.tar.gz` | `4092ee38aa1efde42e4efb2f9c872df5388198aacae7f1a74e5eb5c3cc7f531c` |

## 官方下载地址

- Zsh：`https://archive.ubuntu.com/ubuntu/pool/main/z/zsh/zsh_5.8.1-1_amd64.deb`
- Zsh common：`https://archive.ubuntu.com/ubuntu/pool/main/z/zsh/zsh-common_5.8.1-1_all.deb`
- gitstatusd：`https://github.com/romkatv/gitstatus/releases/download/v1.5.4/gitstatusd-linux-x86_64.tar.gz`
- Neovim：`https://github.com/neovim/neovim/releases/download/v0.11.5/nvim-linux-x86_64.tar.gz`
- fzf：`https://github.com/junegunn/fzf/releases/download/v0.65.2/fzf-0.65.2-linux_amd64.tar.gz`
- ripgrep：`https://github.com/BurntSushi/ripgrep/releases/download/14.1.1/ripgrep-14.1.1-x86_64-unknown-linux-musl.tar.gz`
- fd：`https://github.com/sharkdp/fd/releases/download/v10.2.0/fd-v10.2.0-x86_64-unknown-linux-musl.tar.gz`
- bat：`https://github.com/sharkdp/bat/releases/download/v0.25.0/bat-v0.25.0-x86_64-unknown-linux-musl.tar.gz`
- zoxide：`https://github.com/ajeetdsouza/zoxide/releases/download/v0.9.8/zoxide-0.9.8-x86_64-unknown-linux-musl.tar.gz`

## Neovim 插件与 Treesitter

- Kickstart.nvim 固定为 `cd7adee3cebd9cc915bbe69db5472b7da479e001`（2026-05-05，最后一个 lazy.nvim 配置修订）。当前上游 main 已改用 `vim.pack`，本项目为保持明确的本地插件路径与禁用自动安装，使用锁定的 lazy 版作为配置基础。
- lazy.nvim 及 15 个运行插件的仓库、提交和许可证完整记录在 `manifest/plugins.yaml`；`configs/nvim/lazy-lock.json` 与清单一一对应。构建时通过 `git archive` 导出固定提交，插件目录不包含 `.git`，lazy 的 `install.missing`、`checker` 和 `change_detection` 均关闭。
- vim-better-default 固定为用户指定的 `pittcat/vim-better-default` 提交 `c4dd0e6f521b2f84784d09243e06f3c1dd36228f`。该提交在 Neovim 0.11 下会因已移除的 `termencoding` 选项报错，构建时应用 `scripts/patches/vim-better-default-neovim.patch` 中的最小兼容补丁；除此之外不从上游主线摘取其他改动。
- which-key.nvim 固定为 `3aab2147e74890957785941f0c1ad87d0a44c15a`（v3.17.0 之后 8 个上游提交，要求 Neovim 0.9.4 或更高），使用 Apache-2.0 许可证。项目配置禁用映射图标并改用纯文本按键标签，以适配无 Nerd Font 终端。
- vim-surround 固定为 `3d188ed2113431cf8dac77be61b842acb64433d9`（v2.2 之后 6 个上游提交）。上游 README 声明其按 Vim 许可证分发但仓库没有独立 LICENSE 文件，发布包使用 `licenses/upstream/vim-surround-LICENSE.txt` 中的声明与 Vim 许可证文本。
- `nvim-treesitter` 固定为兼容 Neovim 0.11 的 master 提交 `cf12346a3414fa1b06af75c79faebe7f76df080a`。其 main 分支要求 Neovim 0.12，不适用于本 Runtime。
- parser 固定修订直接取自上述 nvim-treesitter 的 `lockfile.json`，记录于 `manifest/parsers.yaml`。构建机只使用 C 编译器编译仓库内已生成的 `parser.c` 与扫描器，不需要 npm、tree-sitter CLI 或目标机编译器。

| 语言 | parser 仓库 | 固定提交 |
| --- | --- | --- |
| C | `tree-sitter/tree-sitter-c` | `2a265d69a4caf57108a73ad2ed1e6922dd2f998c` |
| C++ | `tree-sitter/tree-sitter-cpp` | `e5cea0ec884c5c3d2d1e41a741a66ce13da4d945` |
| Rust | `tree-sitter/tree-sitter-rust` | `e86119bdb4968b9799f6a014ca2401c178d54b5f` |
| Python | `tree-sitter/tree-sitter-python` | `710796b8b877a970297106e5bbc8e2afa47f86ec` |
| Bash | `tree-sitter/tree-sitter-bash` | `0c46d792d54c536be5ff7eb18eb95c70fccdb232` |
| Lua | `MunifTanjim/tree-sitter-lua` | `db16e76558122e834ee214c8dc755b4a3edc82a9` |
| JSON | `tree-sitter/tree-sitter-json` | `46aa487b3ade14b7b05ef92507fdaa3915a662a3` |
| YAML | `tree-sitter-grammars/tree-sitter-yaml` | `1805917414a9a8ba2473717fd69447277a175fae` |
| Markdown / inline | `MDeiml/tree-sitter-markdown` | `413285231ce8fa8b11e7074bbe265b48aa7277f9` |

以上 parser 均为 MIT 许可。编译产物只依赖 Neovim 加载器和系统 C ABI，不随包引入 `libstdc++` 或其他构建机第三方库。

## Git 集成边界

Git 不作为安装依赖捆绑。Powerlevel10k 的仓库状态和 Gitsigns 使用目标机已有 Git；缺少 Git 时其他 Zsh、搜索、Neovim 插件与 parser 功能不受影响，也不会触发下载。

## LSP 支持边界

本项目只提供 `nvim-lspconfig` 配置，不内置语言服务器。仅当目标机已经存在对应可执行文件时才启用 clangd、rust-analyzer、basedpyright/pyright、lua-language-server、bash-language-server 或 cmake-language-server；缺失时不会尝试下载，也不标记为完整 LSP 支持。补全在语言服务器缺失时仍可使用 buffer 与 path 源。

## 动态依赖审计

| 组件 | ELF / 依赖结论 | 处理归属 |
| --- | --- | --- |
| Neovim | `NEEDED`: libm.so.6、libgcc_s.so.1、libc.so.6、ld-linux-x86-64.so.2；最高 GLIBC 2.34 | Ubuntu 22.04 / 24.04 系统基础 ABI；不随包替换 glibc。官方包中的 LuaJIT 与运行数据位于发行目录，不依赖系统 LuaJIT。 |
| Treesitter parsers | 10 个 x86_64 共享对象；最高 GLIBC 2.14，无 libstdc++ 依赖 | 使用目标系统 C ABI；全部 parser 随包预构建，首次启动不调用编译器。 |
| fzf | 静态 Go ELF | 无动态依赖。 |
| gitstatusd | static-pie musl ELF | 无动态依赖，由 Powerlevel10k 通过本地绝对路径加载。 |
| ripgrep | static-pie musl ELF | 无动态依赖。 |
| fd | static-pie musl ELF | 无动态依赖。 |
| bat | static-pie musl ELF | 无动态依赖。 |
| zoxide | static-pie musl ELF | 无动态依赖。 |
| Zsh | Jammy 包元数据：libc6 >= 2.34、libcap2 >= 1:2.10、libtinfo6 >= 6 | 系统基础依赖；安装器检测。最终构建再次以 `ldd` / `readelf` 审计实际 ELF。 |

未发现需要复制构建机 OpenSSL、ncurses、LuaJIT 或其他第三方动态库的组件。terminfo 数据库属于目标系统基础数据；Zsh 和 Neovim 启动入口会保留系统 `TERM` 并检测常用 terminfo。
