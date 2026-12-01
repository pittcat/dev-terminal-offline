# DevTerminal Offline

为 Ubuntu 22.04 / 24.04 x86_64 构建可重复部署的离线 Zsh、fzf 与 Neovim 环境。所有下载只发生在外网构建阶段；安装和首次运行使用本地 Runtime、配置、插件与 parser，不修改默认登录 Shell，也不覆盖用户现有配置。

详细设计与验收标准见 `docs/plan/DevTerminal-Offline-Development-Plan.md`，支持边界见 `docs/COMPATIBILITY.md`。

## 外网构建 Runtime

构建机需要 Bash、Python 3、curl、tar、dpkg-deb、binutils 与 file。所有版本和 SHA256 固定在 `manifest/components.yaml`；插件提交固定在 `manifest/plugins.yaml`。

```bash
make download       # 下载、断点续传、缓存并校验
make runtime        # 解包并审计 build/runtime
make test-runtime   # 重新构建并运行 7 个组件的隔离冒烟测试
```

下载缓存默认位于 `.cache/downloads`，可用 `DEV_TERMINAL_DOWNLOAD_DIR` 修改。`prepare-runtime.sh` 不会隐式联网，缺少或损坏缓存时会停止。`collect-deps.sh` 将系统依赖与随包依赖分类，遇到未识别依赖或高于 GLIBC 2.35 的要求会失败。
