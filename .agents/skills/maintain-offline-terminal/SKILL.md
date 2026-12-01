---
name: maintain-offline-terminal
description: 维护 DevTerminal Offline 的组件、配置、安装器与发布包。用户要求查询当前组件、检查上游新版、新增、升级、移除或修复 Runtime 工具、Zsh/fzf/Neovim 插件、Treesitter parser，或制作、验证、交付内网离线终端环境时使用。
---

# 维护 DevTerminal Offline

本项目交付的是一个在外网 Ubuntu x86_64 构建、在内网 Ubuntu 22.04 / 24.04 x86_64 普通用户环境离线安装的终端环境。先分清三类事实：联网构建期准备、包内随附内容、目标机安装与首次运行。只有第一类允许访问网络；安装和首次运行不得调用 apt、pip、npm、git、curl、lazy.nvim 或 nvim-treesitter 下载任何东西。

## 先确定业务验收结果

把用户请求转成具体变更和可观察结果。例如“新增 eza”不是完成于下载成功，而是完成于 `devzsh` 中预期别名或命令可用、`dev-terminal-check` 通过、隔离 HOME 下首次启动无网络调用。记录目标平台、是否影响现有入口、是否需要新启动器、是否属于用户可直接使用的功能。

内容有变的交付包必须更新 `versions.env` 中的 `DEV_TERMINAL_VERSION`：安装器把同版本重复安装视为幂等刷新，旧版本号不会在内网产生有效升级。

## 不可破坏的边界

- 所有 Runtime 版本、资产名、URL 和 SHA256 固定在 `manifest/components.yaml`；插件固定在 `manifest/plugins.yaml` 的 commit；parser 固定在 `manifest/parsers.yaml` 的 commit。不使用 `latest` 或浮动分支。
- 三个 manifest 由 `scripts/lib/manifest.py` 按受限的扁平 YAML 子集解析，不是通用 YAML。新增字段或嵌套结构前必须先扩展解析器和测试，不能假设 PyYAML 语义。
- 只修改 tracked inputs（`manifest/`、`configs/`、`scripts/`、`installer/`、`tests/`、顶层生命周期入口和文档），再重新生成 `.cache/`、`build/`、`release/`；不要手工修补生成物并把它当作源码变更。
- `scripts/download.sh` 和插件 / parser 下载脚本只在外网构建机运行；`scripts/prepare-runtime.sh` 不得隐式联网，缺缓存必须失败。
- 不从构建机复制 glibc、ld-linux、libgcc_s、libstdc++ 等系统 ABI 库。动态依赖必须经过 `scripts/collect-deps.sh` 分类；新增系统库要确认它在 Ubuntu 22.04 / 24.04 基础环境存在，新增随包库必须有明确理由。
- SHA256 与逐文件清单提供完整性校验，不等于上游发布者签名或供应链认证；不要把“摘要匹配”表述成 publisher authentication。
- 不需要 sudo，不写 `/etc` 或 `/usr`，不修改默认登录 Shell，不读取或覆盖用户的 `~/.zshrc`、`~/.bashrc`、`~/.config/nvim`。
- Neovim 插件、Treesitter parser 和配置必须全部随包提供；保持 lazy 的自动安装、更新和 change detection 关闭。修复离线环境时不得建议用户运行 `Lazy sync`、`Lazy update` 或 `TSInstall`。
- 安装、升级必须保留暂存验证、备份、原子切换 `current` 和失败回滚语义；入口冲突只能拒绝并提示，不能覆盖未知文件。

## 新增或升级组件

### Runtime 命令行工具

优先选择上游官方的 x86_64 静态或 musl 产物；Ubuntu 官方 deb 也可接受。无法用稳定 release 时固定具体 commit 并说明原因。核验资产 SHA256 后更新 `manifest/components.yaml` 的 `name/version/asset/url/sha256/kind/prefix/binary/license`。

普通新增通常不需要改 `scripts/download.sh`，但必须检查 `scripts/prepare-runtime.sh`：它当前显式复制每个组件的二进制、库和 share 数据。新增工具要接入解包后的复制路径、权限和运行时布局；升级工具要同步所有写死的上游目录名。运行 `make runtime` 后检查 `build/runtime/manifest.json` 与 `dependencies.json`，必要时用 `file`、`ldd`、`readelf -d`、`readelf --version-info` 解释新增依赖分类。

如果工具要成为用户入口，不能只把二进制放进 `runtime/bin`：同步 `installer/lib/common.sh` 的 `LAUNCHERS`、`installer/lib/runtime.sh` 的启动器生成逻辑、`installer/check.sh` 的验收，以及 `tests/test_installer.sh` 的入口数量和升级 / 卸载断言。运行期 smoke 版本断言在 `tests/test_runtime.sh`。

### Zsh、fzf、Neovim 插件

在 `manifest/plugins.yaml` 固定仓库、版本说明和 commit。`scripts/build-config.sh` 会按 kind 把 `zsh`、`nvim` 插件导出到本地 cache，但插件如何被加载仍是配置责任：Zsh 更新 `configs/zsh/`，fzf 更新 `configs/fzf/`，Neovim 更新 `configs/nvim/`。路径只能指向构建后的项目 cache 或环境变量，不能写死构建机 HOME。

Neovim 插件还必须让 `configs/nvim/lazy-lock.json` 与 `manifest/plugins.yaml` 中 `kind: nvim` 的插件精确一致；`scripts/build-config.sh` 会校验。新增用户可见插件时同步 `installer/check.sh` 和 `tests/test_nvim.sh` 的硬编码清单。Powerlevel10k 的 gitstatus、fzf 的 shell integration 这类跨组件关系要同时验证 Zsh 侧功能，不只看目录存在。

### Treesitter parser

parser 的 commit 必须来自当前固定的 `nvim-treesitter` 对应 lockfile，并兼容 Neovim 0.11；不要把 main 分支要求 Neovim 0.12 的假设带入本项目。更新 `manifest/parsers.yaml` 后用 `scripts/download-parsers.sh` 和 `scripts/build-parsers.sh` 构建。目标机不需要也不允许使用编译器、npm 或 tree-sitter CLI。

新增或删除语言时同步 `installer/check.sh`、`tests/test_nvim.sh`、`docs/USAGE.md`、`docs/SOFTWARE_INVENTORY.md` 和发布说明中的语言清单。检查 `.so` 的 ELF 架构、动态依赖和最高 GLIBC 要求。

### 许可证、manifest 与文档

Runtime 组件许可证在 `scripts/build-package.sh` 中是显式 `copy_license`，新增、改名或移除时同步这里的来源路径和 `scripts/verify-package.sh` 的必需许可证集合。插件与 parser 许可证按 manifest 自动复制，但源仓库缺少常见 LICENSE/COPYING 文件时构建会失败，必须先解决来源或固定到包含许可证的修订。

每次组件或行为变化，核对并更新：`README.md`、`docs/SOFTWARE_INVENTORY.md`、`docs/COMPATIBILITY.md`、`docs/INSTALL.md`、`docs/USAGE.md`、`docs/TROUBLESHOOTING.md`、`docs/RELEASE_NOTES.md`。改变项目范围或验收标准时同步 `docs/plan/DevTerminal-Offline-Development-Plan.md`。

## 查询组件与检查上游更新

版本检查本身只交付报告。只有用户明确要求新增、升级、移除或重新打包时，才修改 pin、构建脚本、安装器或 `versions.env`。

用户问“当前包含哪些组件”时，以 `manifest/components.yaml`、`manifest/plugins.yaml`、`manifest/parsers.yaml` 为事实源，并同 `docs/SOFTWARE_INVENTORY.md`、`versions.env`、已生成包的 `manifest.json` 交叉核对。文档与 manifest 漂移时不得凭文档断言；说明实际事实源和需要同步的文档。只查询时不修改版本锁定。

用户问“哪些有新版”或要求“升级到最新版”时，按组件官方 release 或仓库核查稳定版本。Runtime 工具重点看 x86_64 资产、静态 / musl 链接方式、最低 glibc、SHA256 与许可证；Neovim 插件重点看是否仍兼容 Neovim 0.11 和 lazy.nvim 本地路径模式；`nvim-treesitter` 与 parser 必须作为一组核对 lockfile，不能把 main 分支对 Neovim 0.12 的要求误引入。Zsh 插件还要兼容 Zsh 5.8.1。逐组件列出当前版本、候选版本、上游差异或 release 链接、建议采用或暂缓的原因；只查询版本时交付报告，不改 pin。

## 执行升级

1. 使用用户指定版本，或按上节选出适配目标平台的稳定版本。记录旧版本并保留旧发行包，供升级和回滚验收。
2. 更新对应 manifest 的版本、URL、SHA256 或 commit；同步 `configs/nvim/lazy-lock.json`、写死的上游目录名、许可证来源、健康检查、测试断言和文档。内容有变时更新 `versions.env`。
3. 在干净构建目录中重新执行 `make package`（必要时先 `make clean`，它只删除 `build/`），并用 `./scripts/verify-package.sh` 核对包内 manifest、许可证和逐文件摘要。摘要通过不等于功能通过。
4. 在隔离 HOME 中先安装旧版，再用新版 `upgrade.sh` 升级，验证组件版本、`dev-terminal-check` 和代表性用户操作；制造一次损坏升级确认旧 `current` 与配置保留。能安全回滚时回滚到旧版并复验旧入口。
5. 交付中写明升级前后版本、测试矩阵、回滚结果和仍未验证的平台或断网证据。

## 移除组件

移除通过“不包含该组件的新版本包 + 内网升级”生效，不存在单独推送的卸载补丁。移除完成必须同时覆盖四面：构建包不再包含、目标机项目所有入口被安全回收、文档 / 健康检查 / 测试不再引用、旧版升级到新版的验收通过。先确认移除对象、是否只是临时下线、用户数据和历史是否保留。构建侧删除 manifest pin、下载 / 解包 / 复制逻辑、许可证复制、verify 要求、健康检查、测试断言和文档描述；共享依赖只有在其余组件都不再使用时才移除。

当前安装器没有声明式的组件级垃圾回收。因为版本目录按版本保留，旧版本作为回滚现场存在是预期行为；但不要把“新包里没有”误当成目标机入口已经消失。若移除的是启动器或用户命令，必须在升级路径中用项目所有权标记谨慎回收旧入口，并在测试中验证无关同名文件不会被删除；若尚未实现该机制，就在交付中明确这是未完成项而不是声称移除完成。若只移除插件或 parser，新版本 cache 不再包含即可，旧版本目录仍为回滚保留。

回滚语义要写进交付说明：回滚到仍包含该组件的旧版本会恢复它；升级失败自动回滚也会恢复旧组件。只有旧版本目录被清理后，移除才不可逆。

## 验证路径

仓库没有聚合的 `make test`，`make package` 也不会自动运行四个行为测试。先跑与变更面匹配的窄测试，再在交付前显式运行完整验证：

```bash
make download       # Runtime 资产变化时
make plugins        # 插件 pin 变化时
make parsers        # parser pin 变化时；需要构建机 C 编译器
make runtime
make test-runtime   # Runtime 变化时
make config
make test-shell     # Zsh/fzf 变化时
make test-nvim      # Neovim 插件/parser 变化时
make test-installer # 安装器、入口或版本生命周期变化时
make package
./scripts/verify-package.sh
```

最终验收要使用 `release/` 中真实压缩包，不只用 `build/`：

1. 在仓库运行 `./scripts/verify-package.sh`（它会核对 release 摘要、压缩包安全和包内 `SHA256SUMS`），再独立解压到空目录抽查关键入口；不要只检查 `build/` 目录。
2. 用临时 HOME、XDG_CONFIG_HOME、XDG_STATE_HOME 和受限 PATH 安装；尽可能用无外网路由的容器、虚拟机或网络命名空间。只用失效代理或 strace 时，把“完全断网”标为未验证并说明证据边界。
3. 验证 `dev-terminal-check`、`devzsh`、`devnvim --headless`、必要的 fzf/parser/plugin 探针。重复安装应保持幂等；旧版升级到新版本后入口和配置正确；损坏包升级失败必须保留旧 `current`；卸载只移除项目所有的版本目录和入口，保留历史与备份。
4. 记录每条的命令、输入、预期、实际结果，标为通过、失败或未验证。Ubuntu 22.04 与 24.04 若只测了一个，不能宣称另一个已验证。

交付时给出包路径、SHA256、版本、支持平台、组件变更、安装 / 升级命令、复验示例、回滚与移除语义。任何未完成的断网、双平台或移除回收验收都要明确列出，不用“应该可以”替代证据。
