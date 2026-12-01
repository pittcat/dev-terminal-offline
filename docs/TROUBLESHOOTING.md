# 故障处理

## 安装失败

先查看屏幕标注的日志：`~/.local/state/dev-terminal/logs/`。平台、架构、glibc、动态库、路径权限和入口冲突都会在切换前检查；暂存验证或部署失败会清理不完整版本并恢复旧现场。

若提示入口冲突，安装器不会覆盖同名普通文件或无关软链接。请自行移动该文件后重试，不要删除未知文件。

若提示 `SHA256 verification failed`，说明发布文件或已安装文件与清单不一致。不要删除校验文件绕过检查，应重新获取完整发布包；外层校验使用发布目录的 `SHA256SUMS`，包内校验由安装器和 `dev-terminal-check` 自动执行。

## 启动或插件异常

执行 `dev-terminal-check` 和 `devnvim --headless '+checkhealth devterminal' '+qa!'`。插件和 parser 必须位于 `current/cache`；缺失时 lazy 只报告，不会下载。不要运行 `Lazy sync`、`Lazy update` 或 `TSInstall` 来尝试修复离线环境，应重新使用完整发布包升级。

## 动态库或 terminfo 缺失

本项目不替换 glibc、ld-linux、libstdc++ 等系统 ABI。若 `ldd` 报告 `not found`，需由系统管理员补齐 Ubuntu 官方基础库。终端显示异常时确认客户端 `TERM` 对应的系统 terminfo 存在。

## 升级与卸载恢复

升级失败时继续使用原来的 `current` 入口，并根据日志定位原因。成功升级前的项目配置和卸载时的项目配置均保存在 `~/.local/state/dev-terminal/backups/`；用户历史不会被升级或卸载删除。
