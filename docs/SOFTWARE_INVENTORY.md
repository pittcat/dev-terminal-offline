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

## 动态依赖审计

| 组件 | ELF / 依赖结论 | 处理归属 |
| --- | --- | --- |
| Neovim | `NEEDED`: libm.so.6、libgcc_s.so.1、libc.so.6、ld-linux-x86-64.so.2；最高 GLIBC 2.34 | Ubuntu 22.04 / 24.04 系统基础 ABI；不随包替换 glibc。官方包中的 LuaJIT 与运行数据位于发行目录，不依赖系统 LuaJIT。 |
| fzf | 静态 Go ELF | 无动态依赖。 |
| gitstatusd | static-pie musl ELF | 无动态依赖，由 Powerlevel10k 通过本地绝对路径加载。 |
| ripgrep | static-pie musl ELF | 无动态依赖。 |
| fd | static-pie musl ELF | 无动态依赖。 |
| bat | static-pie musl ELF | 无动态依赖。 |
| zoxide | static-pie musl ELF | 无动态依赖。 |
| Zsh | Jammy 包元数据：libc6 >= 2.34、libcap2 >= 1:2.10、libtinfo6 >= 6 | 系统基础依赖；安装器检测。最终构建再次以 `ldd` / `readelf` 审计实际 ELF。 |

未发现需要复制构建机 OpenSSL、ncurses、LuaJIT 或其他第三方动态库的组件。terminfo 数据库属于目标系统基础数据；Zsh 和 Neovim 启动入口会保留系统 `TERM` 并检测常用 terminfo。
