# DevTerminal Offline --- 离线便携式终端开发环境

> 项目类型：Linux 开发环境离线部署工具\
> 项目版本：v1.1.0\
> 目标平台：Ubuntu 22.04 / 24.04 x86_64\
> 部署方式：预构建 Runtime + 配置 + 插件 + 安装器，统一打包为 tar.gz\
> 核心组件：Zsh + fzf + Neovim（Kickstart.nvim）\
> 项目目标：在外网完成构建和打包，将完整软件包传入内网
> Ubuntu，解压后执行安装脚本即可使用，安装和首次运行均不依赖互联网。

------------------------------------------------------------------------

## 1. 项目背景

内网 Ubuntu 环境目前主要使用 Bash，缺少统一的现代化终端开发环境。

如果在每台内网机器上分别安装
Zsh、fzf、Neovim、插件和配置，会产生以下问题：

-   内网无法访问 GitHub 和软件包仓库。
-   软件安装和配置过程繁琐。
-   不同机器上的软件版本不一致。
-   Neovim 插件首次启动可能需要联网。
-   更换机器后需要重新配置开发环境。
-   无法保证所有机器使用相同的终端体验。

因此，本项目希望建立一套完整的离线终端环境分发机制。

在外网 Ubuntu
上完成软件获取、依赖处理、插件预下载、配置准备、打包和验证，最终生成一个可以重复部署的独立安装包。

### 1.1 核心目标

1.  一次构建，多台机器部署。
2.  完全离线安装，不依赖 apt、pip、npm、GitHub。
3.  安装后立即可用，不需要手动配置。
4.  Neovim 插件全部预置，首次启动不下载。
5.  不覆盖用户原有 Bash 和 Neovim 配置。
6.  支持安装、检测、升级、卸载和故障恢复。
7.  软件版本固定，保证部署结果一致。
8.  所有软件和插件具有明确的来源、版本和校验信息。

### 1.2 非目标

第一版不做：

-   通用 Linux 发行版兼容。
-   ARM64 架构支持。
-   完整 Linux 系统替换。
-   系统级包管理器。
-   在线插件管理和自动更新。
-   完整 IDE 或大型开发工具链。
-   强制修改用户默认登录 Shell。

第一版专注于 Ubuntu x86_64 的稳定离线部署。

------------------------------------------------------------------------

## 2. 产品目标与最终使用方式

### 2.1 最终软件组成

  组件         技术方案                  主要作用
  ------------ ------------------------- ----------------------
  Shell        Zsh                       现代化交互式终端
  Prompt       Powerlevel10k             Git 状态、命令提示符
  Shell 插件   zsh-autosuggestions       命令自动建议
  Shell 插件   zsh-syntax-highlighting   命令语法高亮
  Shell 插件   zsh-completions           增强命令补全
  搜索         fzf                       模糊搜索
  文件搜索     fd                        快速查找文件
  文本搜索     ripgrep                   高速内容搜索
  文件查看     bat                       文件预览和语法高亮
  目录跳转     zoxide                    智能目录跳转
  编辑器       Neovim                    终端文本编辑器
  编辑器配置   Kickstart.nvim            Neovim 基础配置
  插件管理     lazy.nvim                 插件加载管理
  终端复用     tmux                      多窗口终端（可选）

### 2.2 最终用户操作

内网用户只需要：

``` bash
tar -xzf dev-terminal-offline-v1.1.0-linux-x86_64.tar.gz

cd dev-terminal-offline

./install.sh
```

安装完成后：

``` bash
devzsh
```

进入 Zsh 环境。

常用命令：

``` bash
devnvim
devfzf
dev-terminal-check
```

快捷键：

  快捷键     功能
  ---------- --------------------
  Ctrl + R   模糊搜索历史命令
  Ctrl + T   模糊搜索文件
  Alt + C    模糊搜索目录并跳转
  Ctrl + G   可选 Git 文件搜索

用户仍然可以正常使用原来的 Bash：

``` bash
bash
```

安装过程不修改默认登录 Shell。

------------------------------------------------------------------------

## 3. 总体架构设计

采用四层架构。

### 3.1 Runtime 层

负责提供软件运行所需的二进制和依赖。

``` text
runtime/
├── bin/
│   ├── zsh
│   ├── nvim
│   ├── fzf
│   ├── rg
│   ├── fd
│   ├── bat
│   └── zoxide
├── lib/
│   └── 必要的运行时依赖
└── share/
    └── 软件运行数据
```

要求：

-   所有软件固定版本。
-   优先采用官方预编译发行包。
-   只有必要时才自行编译。
-   自动检查动态库依赖。
-   不随意打包或替换 glibc。
-   不依赖构建机上的隐式环境变量。
-   所有运行时路径相对于安装目录设计。

### 3.2 Configuration 层

负责所有软件配置。

``` text
config/
├── zsh/
│   ├── .zshrc
│   ├── aliases.zsh
│   ├── environment.zsh
│   ├── plugins/
│   └── themes/
├── nvim/
│   ├── init.lua
│   ├── lua/
│   └── lazy-lock.json
├── fzf/
└── tmux/
```

要求：

-   配置与软件本体分离。
-   配置可独立更新。
-   不覆盖用户已有配置。
-   不允许配置依赖开发机绝对路径。

### 3.3 Plugin Cache 层

存储所有需要预下载的插件和扩展资源。

``` text
cache/
├── zsh/
│   └── plugins/
├── nvim/
│   ├── lazy/
│   ├── parsers/
│   └── other-assets/
└── fonts/
```

要求：

-   插件提前下载。
-   插件版本固定。
-   插件源码随包交付。
-   Treesitter parser 随包交付。
-   禁止首次启动时自动下载插件。
-   插件加载路径使用本地目录。

### 3.4 Installer 层

负责部署和生命周期管理。

``` text
installer/
├── install.sh
├── uninstall.sh
├── upgrade.sh
├── check.sh
└── lib/
    ├── common.sh
    ├── detect.sh
    ├── backup.sh
    ├── runtime.sh
    ├── config.sh
    └── rollback.sh
```

要求：

-   普通用户权限即可安装。
-   支持重复安装。
-   支持失败回滚。
-   支持版本管理。
-   不修改系统级配置。
-   不依赖外部软件包管理器。

------------------------------------------------------------------------

## 4. Package 最终目录结构

开发仓库和最终交付包分离。

最终 Package：

``` text
dev-terminal-offline/
├── install.sh
├── uninstall.sh
├── upgrade.sh
├── check.sh
├── manifest.json
├── SHA256SUMS
├── README.md
├── runtime/
│   ├── bin/
│   ├── lib/
│   └── share/
├── config/
│   ├── zsh/
│   ├── nvim/
│   ├── fzf/
│   └── tmux/
├── cache/
│   ├── zsh/
│   └── nvim/
├── fonts/
├── licenses/
└── docs/
    ├── INSTALL.md
    ├── USAGE.md
    ├── COMPATIBILITY.md
    └── TROUBLESHOOTING.md
```

最终安装位置：

``` text
~/.local/
├── opt/
│   └── dev-terminal/
│       ├── v1.0.0/
│       ├── v1.1.0/
│       └── current -> v1.0.0
└── bin/
    ├── devzsh
    ├── devnvim
    ├── devfzf
    └── dev-terminal-check

~/.config/
└── dev-terminal/
    ├── zsh/
    └── nvim/

~/.local/state/
└── dev-terminal/
    └── install-manifest.json
```

注意：

-   运行时必须能够通过 `current`
    软链接定位自身安装路径，不能在构建时写死某个用户的 Home 目录。
-   配置应保存在项目独立目录，避免覆盖 `~/.zshrc`、`~/.config/nvim`
    等用户原有配置。
-   Nerd Font 需要提供本地终端客户端安装说明；SSH
    服务器端安装字体不能替代客户端安装。

------------------------------------------------------------------------

## 5. 详细开发阶段

## Phase 0：技术调研与兼容性验证

**目标：建立可靠的构建和运行基线。**

### 任务 0.1：目标环境确认

确定：

-   Ubuntu 22.04。
-   Ubuntu 24.04。
-   x86_64。
-   Bash 已存在。
-   普通用户可以写入 Home 目录。

### 任务 0.2：软件来源调查

收集：

-   Zsh 官方发行包。
-   Neovim 官方发行包。
-   fzf 官方发行包。
-   ripgrep 官方发行包。
-   fd 官方发行包。
-   bat 官方发行包。
-   zoxide 官方发行包。

记录：

-   官方下载地址。
-   版本号。
-   架构。
-   SHA256。
-   许可证。
-   动态库依赖。

### 任务 0.3：动态库兼容性验证

检查：

``` bash
ldd ./nvim
ldd ./zsh

readelf -d ./nvim
readelf --version-info ./nvim

file ./nvim
```

重点关注：

-   GLIBC。
-   libncurses。
-   libtinfo。
-   LuaJIT。
-   OpenSSL（如有）。
-   其他动态链接库。

采用最低目标 Ubuntu
环境构建和验证，避免新版本系统构建的二进制无法在旧系统运行。

### 交付物

``` text
docs/COMPATIBILITY.md
docs/SOFTWARE_INVENTORY.md
```

**验收：**

-   明确支持 Ubuntu 22.04 和 24.04。
-   明确每个软件的版本。
-   所有动态依赖有处理方案。
-   不存在未识别的运行时依赖。

## Phase 1：Runtime 离线构建系统

**目标：在外网 Ubuntu 自动获取和准备全部软件。**

### 任务 1.1：版本清单

建立：

``` text
manifest/
├── components.yaml
└── plugins.yaml
```

集中维护软件和插件版本。

### 任务 1.2：下载模块

实现：

``` text
scripts/download.sh
```

功能：

-   下载指定软件。
-   支持断点续传。
-   下载完成后校验。
-   缓存已经下载的软件。
-   失败时明确报告原因。
-   不允许无版本约束地下载 latest。

### 任务 1.3：Runtime 准备

实现：

``` text
scripts/prepare-runtime.sh
```

负责：

-   解压发行包。
-   统一二进制路径。
-   收集必要依赖。
-   生成 Runtime 目录。
-   检查文件权限。
-   检查动态链接情况。

### 任务 1.4：依赖审计

实现：

``` text
scripts/collect-deps.sh
```

必须区分：

1.  系统基础依赖。
2.  随包提供的依赖。
3.  可选依赖。
4.  不能随包提供的依赖。

不允许简单地复制整个构建机 `/usr/lib`。

### 交付物

``` text
runtime/
scripts/download.sh
scripts/prepare-runtime.sh
scripts/collect-deps.sh
```

**验收：**

-   可以重复执行构建。
-   相同版本产生一致的软件清单。
-   所有二进制可识别。
-   所有依赖有明确归属。
-   不依赖构建机用户配置。

## Phase 2：Zsh + fzf 环境

**目标：建立开箱即用的 Shell 环境。**

### 任务 2.1：Zsh 配置

实现：

-   命令历史持久化。
-   命令补全。
-   自动建议。
-   语法高亮。
-   Git 状态显示。
-   常用别名。
-   环境变量配置。
-   统一 Prompt。

### 任务 2.2：插件管理

固定以下插件：

-   zsh-autosuggestions。
-   zsh-syntax-highlighting。
-   zsh-completions。
-   Powerlevel10k。

插件源码提前下载，禁止运行时联网。

### 任务 2.3：fzf 集成

配置：

-   Ctrl + R。
-   Ctrl + T。
-   Alt + C。
-   文件预览。
-   历史搜索。
-   Git 文件搜索。

### 任务 2.4：辅助工具

加入：

-   ripgrep。
-   fd。
-   bat。
-   zoxide。

可选加入 eza。

所有可选工具必须有缺失保护，不得导致 Zsh 无法启动。

### 交付物

``` text
config/zsh/
config/fzf/
cache/zsh/
```

**验收：**

-   Zsh 正常启动。
-   插件全部从本地加载。
-   fzf 快捷键正常。
-   历史命令持久化。
-   Git 状态显示正常。
-   断网环境可以重复启动。

## Phase 3：Neovim + Kickstart 离线化

**目标：形成一套完整的终端开发编辑环境。**

### 任务 3.1：Kickstart 基础配置

以 Kickstart.nvim 为基础：

-   固定上游版本。
-   保留原生配置结构。
-   拆分插件配置。
-   统一快捷键。
-   建立自己的配置维护目录。

### 任务 3.2：插件预下载

使用 lazy.nvim。

需要完成：

-   插件版本固定。
-   lockfile 固定。
-   插件源码预下载。
-   插件路径本地化。
-   关闭自动更新。
-   禁止缺失插件时自动联网安装。

### 任务 3.3：插件清单

第一版建议：

  插件              功能
  ----------------- --------------
  lazy.nvim         插件管理
  nvim-lspconfig    LSP 配置
  nvim-cmp          自动补全
  nvim-treesitter   语法高亮
  telescope.nvim    模糊搜索
  plenary.nvim      插件依赖
  gitsigns.nvim     Git 修改提示
  lualine.nvim      状态栏
  nvim-autopairs    自动括号
  oil.nvim          文件浏览
  vim-better-default 通用默认设置与基础键位
  vim-surround      周围符号编辑
  which-key.nvim    键位提示

插件之间的依赖必须完整记录，不能只打包顶层插件。

### 任务 3.4：Treesitter 离线化

重点支持：

-   C。
-   C++。
-   Rust。
-   Python。
-   Bash。
-   Lua。
-   JSON。
-   YAML。
-   Markdown。

预先准备 parser，并在目标环境验证加载。

需要根据锁定的 nvim-treesitter 版本确定 parser 的实际安装和加载机制。

### 任务 3.5：LSP 支持

重点语言：

  语言     服务
  -------- -------------------------
  C/C++    clangd
  Rust     rust-analyzer
  Python   basedpyright 或 pyright
  Lua      lua-language-server
  Bash     bash-language-server
  CMake    cmake-language-server

LSP 分为两种：

-   **配置支持：** 使用目标机器已经安装的语言服务器。
-   **内置支持：** 将经过验证的语言服务器及运行依赖一起打包。

第一版优先保证 Neovim 本体、插件、Treesitter
离线可用。语言服务器是否内置必须在清单中明确，不得把未安装的语言服务器标记为完整支持。

### 任务 3.6：离线验证

验证：

-   首次启动。
-   插件加载。
-   插件缺失处理。
-   Treesitter。
-   文件搜索。
-   Git 集成。
-   配置迁移。
-   无网络启动。

不能只执行 Lazy
同步命令作为离线验证，应当通过隔离网络环境检查实际网络访问。

### 交付物

``` text
config/nvim/
cache/nvim/
manifest/plugins.yaml
```

**验收：**

-   Neovim 正常启动。
-   插件全部从本地加载。
-   Treesitter parser 正常。
-   不触发自动下载。
-   重启后配置仍然正常。

## Phase 4：安装器与生命周期管理

**目标：实现真正可以交付给内网用户的安装系统。**

### 任务 4.1：环境检测

检查：

-   Ubuntu 版本。
-   CPU 架构。
-   glibc。
-   必要系统依赖。
-   用户权限。
-   安装路径。
-   现有配置冲突。

### 任务 4.2：安装脚本

实现：

``` bash
./install.sh
```

要求：

-   普通用户执行。
-   不需要 sudo。
-   不执行 apt。
-   不访问互联网。
-   自动建立目录。
-   安装 Runtime。
-   部署 Config。
-   部署 Plugin Cache。
-   生成启动入口。
-   保存安装清单。

### 任务 4.3：启动入口

提供：

``` bash
devzsh
devnvim
devfzf
dev-terminal-check
```

所有入口使用独立配置，不影响系统原有程序。

### 任务 4.4：升级机制

实现：

``` bash
./upgrade.sh
```

采用版本目录与软链接切换。

先安装新版本，验证通过后再切换 current。

升级失败自动保留旧版本。

### 任务 4.5：卸载机制

实现：

``` bash
./uninstall.sh
```

要求：

-   只删除本项目创建的内容。
-   保留用户数据。
-   保留原有 Bash 配置。
-   恢复被修改的配置。
-   删除本项目创建的启动入口。
-   不影响其他软件。

### 任务 4.6：回滚机制

安装过程中任何关键步骤失败：

-   恢复原有配置。
-   清理不完整安装。
-   保留错误日志。
-   输出明确的失败原因。

### 交付物

``` text
installer/
install.sh
uninstall.sh
upgrade.sh
check.sh
```

**验收：**

-   普通用户安装成功。
-   重复安装不产生污染。
-   安装失败能够恢复。
-   卸载不会破坏用户环境。
-   升级失败能够回滚。

## Phase 5：Package 构建与发布

**目标：生成最终可分发的离线安装包。**

### 任务 5.1：Package 组装

将以下内容组合：

-   Runtime。
-   Config。
-   Plugin Cache。
-   Installer。
-   Manifest。
-   Licenses。
-   Documentation。

### 任务 5.2：生成元数据

manifest.json 至少记录：

-   项目版本。
-   操作系统。
-   CPU 架构。
-   构建时间。
-   软件版本。
-   插件版本。
-   依赖信息。
-   支持的平台。

### 任务 5.3：完整性校验

生成：

``` text
SHA256SUMS
```

对关键二进制、配置、插件和最终 Package 进行校验。

### 任务 5.4：打包

输出：

``` text
release/
├── dev-terminal-offline-v1.0.0-linux-x86_64.tar.gz
├── SHA256SUMS
└── release-notes.md
```

### 任务 5.5：发布检查

检查：

-   压缩包完整性。
-   目录结构。
-   安装脚本执行权限。
-   文件权限。
-   软件许可证。
-   manifest 正确性。
-   文件校验值。

## Phase 6：真实离线环境测试

**目标：确保软件包在干净的 Ubuntu 环境中真正可用。**

### 任务 6.1：测试环境

至少准备：

-   Ubuntu 22.04 x86_64。
-   Ubuntu 24.04 x86_64。

建议使用全新 QEMU 虚拟机或干净虚拟机快照。

### 任务 6.2：安装测试

验证：

-   全新用户安装。
-   已有 Bash 配置用户安装。
-   已有 Zsh 配置用户安装。
-   已有 Neovim 配置用户安装。
-   无 sudo 安装。
-   重复安装。

### 任务 6.3：离线测试

测试环境断网。

验证：

-   安装过程中没有外网请求。
-   Zsh 启动没有外网请求。
-   Neovim 首次启动没有外网请求。
-   插件加载没有外网请求。
-   Treesitter 不下载 parser。
-   所有基础工具正常运行。

建议使用网络命名空间或防火墙隔离进行验证，而不是仅仅依赖人为断开网线。

### 任务 6.4：功能测试

  测试项       预期结果
  ------------ ------------------------------
  devzsh       正常进入 Zsh
  Ctrl + R     搜索历史命令
  Ctrl + T     搜索文件
  Alt + C      目录跳转
  rg           内容搜索
  fd           文件搜索
  bat          文件预览
  devnvim      正常启动
  Treesitter   语法高亮
  Telescope    模糊搜索
  Gitsigns     Git 修改提示
  LSP          对已提供的语言服务器正常连接
  重启终端     配置保持

### 任务 6.5：异常测试

-   安装中断。
-   文件损坏。
-   SHA256 不匹配。
-   目标路径无权限。
-   缺少必要系统依赖。
-   安装目录已存在。
-   升级过程中断。
-   卸载后重新安装。

### 最终验收

必须满足：

1.  Ubuntu 22.04 安装成功。
2.  Ubuntu 24.04 安装成功。
3.  完全离线安装成功。
4.  完全离线首次启动成功。
5.  Zsh、fzf、Neovim 基础功能正常。
6.  Neovim 插件全部预装。
7.  不覆盖用户原有配置。
8.  安装和卸载可重复执行。
9.  失败能够恢复。
10. 所有文件通过完整性检查。

------------------------------------------------------------------------

## 6. 开发仓库目录结构

建议开发仓库：

``` text
dev-terminal-offline/
├── README.md
├── Makefile
├── versions.env
├── manifest/
│   ├── components.yaml
│   └── plugins.yaml
├── scripts/
│   ├── download.sh
│   ├── prepare-runtime.sh
│   ├── collect-deps.sh
│   ├── build-config.sh
│   ├── verify.sh
│   └── package.sh
├── installer/
│   ├── install.sh
│   ├── uninstall.sh
│   ├── upgrade.sh
│   ├── check.sh
│   └── lib/
├── configs/
│   ├── zsh/
│   ├── nvim/
│   ├── fzf/
│   └── tmux/
├── tests/
│   ├── test_runtime.sh
│   ├── test_install.sh
│   ├── test_offline.sh
│   ├── test_upgrade.sh
│   ├── test_rollback.sh
│   └── test_uninstall.sh
├── docs/
│   ├── ARCHITECTURE.md
│   ├── COMPATIBILITY.md
│   ├── SOFTWARE_INVENTORY.md
│   ├── INSTALL.md
│   ├── TEST_PLAN.md
│   └── TROUBLESHOOTING.md
└── release/
```

------------------------------------------------------------------------

## 7. 构建命令设计

提供统一 Makefile。

``` makefile
.PHONY: download build runtime config verify package clean

download:
    ./scripts/download.sh

runtime:
    ./scripts/prepare-runtime.sh

config:
    ./scripts/build-config.sh

build: download runtime config

verify:
    ./scripts/verify.sh

package:
    ./scripts/package.sh

clean:
    rm -rf build/
```

建议实际执行顺序：

``` bash
make download
make runtime
make config
make verify
make package
```

下载、构建、打包应该具有明确的阶段边界，不能让某个脚本隐式依赖之前运行过的命令。

------------------------------------------------------------------------

## 8. 技术约束与工程规范

### 8.1 离线原则

禁止：

-   安装阶段 apt install。
-   安装阶段 git clone。
-   安装阶段 curl / wget 下载依赖。
-   Neovim 自动下载插件。
-   Treesitter 自动下载 parser。
-   自动联网更新。
-   首次启动自动安装缺失工具。

允许：

-   外网构建机联网下载。
-   外网构建机编译。
-   外网构建机执行依赖收集。
-   外网构建机下载并固定插件。
-   内网通过本地文件进行安装。

### 8.2 兼容性原则

-   第一版仅支持 Ubuntu 22.04 / 24.04 x86_64。
-   不允许随意替换系统 glibc。
-   必须验证实际动态链接依赖。
-   所有运行时路径必须可迁移。
-   不得使用构建机用户绝对路径。
-   Nerd Font 需要提供本地终端客户端安装说明。

### 8.3 安全原则

-   下载必须校验。
-   固定软件版本。
-   固定插件 commit。
-   记录第三方软件来源。
-   保存第三方许可证。
-   不执行未经审查的安装脚本。
-   安装器不得删除未知文件。
-   升级前保留旧版本。

### 8.4 配置原则

-   Zsh 使用独立配置。
-   Neovim 使用独立配置目录。
-   不覆盖用户原有配置。
-   配置和 Runtime 分离。
-   插件配置尽可能保持 Kickstart 原生结构。
-   不引入不必要的复杂插件。

------------------------------------------------------------------------

## 9. 项目开发优先级

  优先级   工作内容             目标
  -------- -------------------- ----------------
  P0       Ubuntu 兼容性验证    明确运行边界
  P0       Runtime 离线构建     软件本体可运行
  P0       Zsh + fzf            Shell 环境可用
  P0       Neovim + Kickstart   编辑器可用
  P0       插件离线预置         首次启动零联网
  P0       安装器               一键部署
  P1       Treesitter / LSP     编辑体验完善
  P1       安装回滚             部署可靠
  P1       Package 校验         分发可靠
  P1       升级和卸载           生命周期完整
  P2       Tmux                 多窗口支持
  P2       Nerd Font            终端体验完善
  P2       eza 等辅助工具       体验增强
  P3       ARM64                多架构支持

------------------------------------------------------------------------

## 10. 开发里程碑

预计单人开发 5～9 个工作日，具体取决于 Neovim 插件和运行时依赖的复杂度。

  里程碑   完成标志
  -------- ------------------------------
  M0       Ubuntu 兼容性报告完成
  M1       Runtime 离线构建成功
  M2       Zsh + fzf 完整可用
  M3       Neovim 离线启动成功
  M4       安装器、升级、卸载完成
  M5       Package 构建成功
  M6       两个 Ubuntu 版本断网验收通过
  M7       v1.0.0 正式发布

------------------------------------------------------------------------

## 11. 最终交付物

  交付物       内容
  ------------ ------------------------
  源码仓库     完整构建和安装代码
  离线安装包   tar.gz
  版本清单     manifest.json
  完整性文件   SHA256SUMS
  软件清单     版本、来源、许可证
  兼容性报告   Ubuntu 22.04 / 24.04
  安装文档     安装与使用
  测试报告     安装、功能、离线、卸载
  发布说明     v1.0.0

最终文件：

``` text
release/
├── dev-terminal-offline-v1.0.0-linux-x86_64.tar.gz
├── SHA256SUMS
├── release-notes.md
└── TEST_REPORT.md
```

------------------------------------------------------------------------

## 12. 最终项目验收标准

项目不是以"脚本能够执行"为完成标准，而是以真实内网环境能否直接使用为标准。

最终场景：

1.  外网 Ubuntu 完成软件构建。
2.  生成完整离线 Package。
3.  通过文件传输将 Package 放入内网。
4.  内网 Ubuntu 不具备互联网访问能力。
5.  用户解压 Package。
6.  用户执行 install.sh。
7.  安装成功。
8.  执行 devzsh。
9.  fzf、Zsh 插件正常。
10. 执行 devnvim。
11. Neovim 插件和 Treesitter 正常。
12. 重启终端后仍然可用。
13. 卸载后原有 Bash 和用户配置保持正常。

**最终目标：一份压缩包，完成一台 Ubuntu 的完整终端开发环境部署。**

项目 v1.0.0 只有通过上述离线验收，才算正式完成。

------------------------------------------------------------------------

## 13. 建议的实际开发顺序

第一轮先完成 Phase 0 和 Phase 1，不要直接并行开发全部模块。

推荐顺序：

1.  确认 Ubuntu 22.04 / 24.04 的兼容性边界。
2.  完成 Runtime 下载、依赖收集和校验。
3.  在干净 Ubuntu 环境验证 Runtime 可运行。
4.  开发 Zsh + fzf 配置。
5.  完成 Kickstart.nvim 插件离线化。
6.  开发安装器和生命周期管理。
7.  生成 Package。
8.  在断网虚拟机执行完整验收。

**开发原则：先证明软件本体能够在目标系统离线运行，再完善配置和安装体验。不要等到最后才验证动态库、插件或
parser 的兼容性。**
