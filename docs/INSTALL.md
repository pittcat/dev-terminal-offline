# 安装与生命周期

## 环境要求

仅支持 Ubuntu 22.04 / 24.04 x86_64，最低 glibc 2.35。需要普通用户可写的 `$HOME`，以及系统自带的 bash、tar、sha256sum、terminfo、libtinfo6 和 libcap2。不需要 sudo、apt、Python、Git、编译器或网络。只有 Powerlevel10k 与 Gitsigns 的 Git 状态集成功能需要目标机已有 Git，缺少 Git 不影响其他功能。

## 安装

验证压缩包后解压，进入目录执行：

```bash
sha256sum -c SHA256SUMS
tar -xzf dev-terminal-offline-v1.1.0-linux-x86_64.tar.gz
cd dev-terminal-offline
./install.sh
```

安装器和 `dev-terminal-check` 会逐文件验证包内 `SHA256SUMS`，任何已登记文件损坏都会拒绝继续。安装器先在临时版本目录验证全部内容，再原子切换 `~/.local/opt/dev-terminal/current`。配置部署到 `~/.config/dev-terminal`，不会读取或覆盖 `~/.zshrc`、`~/.bashrc`、`~/.config/nvim`，也不会修改默认登录 Shell。

将 `~/.local/bin` 加入用户自己的 PATH 后即可使用四个入口。安装记录位于 `~/.local/state/dev-terminal/install-manifest.json`，日志位于其 `logs/` 子目录。

## 重复安装与升级

相同版本重复安装只做完整性检查，不重复部署。新版本包中执行：

```bash
./upgrade.sh
```

新版本通过暂存验证后才切换 `current`。失败会保留旧版本、配置和入口，并保留日志。旧项目配置备份在 `~/.local/state/dev-terminal/backups/`。

## 检查与卸载

```bash
dev-terminal-check
./uninstall.sh
```

卸载只删除带本项目所有权标记的版本目录和本项目入口。现有项目配置与安装清单会移动到备份目录，Zsh 历史、日志、用户原有配置及其他软件均保留。
