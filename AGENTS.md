# Agent Instructions

## 分支规则

- 未经用户明确允许，或用户主动要求，绝对不能新建分支。
- 默认在当前分支上直接工作。
- 如果判断确有必要新建分支，必须先向用户说明原因，并获得明确同意后才能执行。

# DevTerminal Offline Architecture

## 1. Project Overview

DevTerminal Offline builds a fixed-version, relocatable terminal environment for Ubuntu 22.04/24.04 x86_64. It packages Zsh, fzf, Neovim, command-line search tools, plugins, and Treesitter parsers for installation on a machine without network access. Installation requires a normal user, does not use `sudo`, does not change the login shell, and does not replace existing Zsh, Bash, or Neovim user configuration.

The implementation is primarily Bash, standard-library Python, and Lua. The architectural boundary is deliberate: networked acquisition happens only on the build machine; runtime assembly, installation, and first startup consume local payloads.

Authoritative requirements and support boundaries are in `DevTerminal-Offline-Development-Plan.md` and `docs/COMPATIBILITY.md`. Clean, disconnected Ubuntu 22.04/24.04 VM acceptance is still listed as pending; a successful build on Ubuntu 24.04 is not proof of the full support matrix.

## 2. Architecture and Change Boundaries

### Source of truth

- `versions.env` defines the release version, platform, minimum glibc, and supported Ubuntu releases.
- `manifest/components.yaml` pins binary component URLs, versions, archive types, licenses, and SHA256 digests.
- `manifest/plugins.yaml` and `manifest/parsers.yaml` pin source dependencies to full Git commits.
- `scripts/lib/manifest.py` parses the repository's restricted flat YAML subset and validates required fields, unique identities, HTTPS component URLs, digests, and commits. It is not a general YAML parser.
- `configs/nvim/lazy-lock.json` must exactly match the Neovim entries in `manifest/plugins.yaml`; `scripts/build-config.sh` enforces this.

### Build pipeline

`Makefile` connects these stages:

1. **Acquire:** `scripts/download.sh` downloads components over HTTPS with resumable `.part` files and SHA256 verification. `download-plugins.sh` and `download-parsers.sh` fetch exact commits and reject dirty or pin-mismatched cached checkouts.
2. **Assemble runtime:** `prepare-runtime.sh` re-verifies cached archives, extracts into `build/extracted`, stages `runtime.work`, and atomically replaces `build/runtime`. It never downloads implicitly.
3. **Audit dependencies:** `collect-deps.sh` inspects every ELF under `runtime/bin` and `runtime/lib`, writes `dependencies.json`, rejects unresolved or unclassified libraries, forbids bundled system ABI libraries, and enforces the glibc 2.35 ceiling.
4. **Build parsers:** `build-parsers.sh` exports pinned parser sources and directly compiles `parser.c` plus any scanner with `cc`; it does not use npm or the Tree-sitter CLI.
5. **Assemble config/cache:** `build-config.sh` copies tracked configuration, fzf integration, pinned plugin archives, and compiled parsers into `build/config` and `build/cache`. Exported plugin/cache content excludes Git metadata.
6. **Package:** `build-package.sh` combines runtime, config, cache, installer, docs, and licenses; generates package metadata and per-file `SHA256SUMS`; normalizes permissions and archive ownership/order; then writes the release archive and outer release checksums.
7. **Verify release:** `verify-package.sh` independently checks archive integrity, safe paths and symlinks, required payloads, permissions, complete internal checksum coverage, metadata/manifest equality, licenses, and an extracted-package health check.

### Installation and lifecycle

Top-level `install.sh`, `upgrade.sh`, `uninstall.sh`, and `check.sh` are thin wrappers around `installer/`.

The installer detects platform and payload, refuses unrelated launcher conflicts, copies into a staging version directory, generates launchers, and verifies before deployment. It backs up project-owned state, atomically switches `~/.local/opt/dev-terminal/current`, deploys project configuration, creates launcher links, writes the install manifest, and performs final health checks. Failed transactions invoke rollback; successful upgrades retain old version directories.

Uninstall removes only ownership-marked version directories and project-owned launchers. It preserves unrelated files, history, logs, and backups, and moves project configuration and the install manifest into a backup directory.

### Runtime layout

Generated launchers resolve their own location through `current` and export runtime/config/cache paths:

- `devzsh` sets an isolated `ZDOTDIR`.
- `devnvim` starts Neovim with the project's `init.lua` via `-u`.
- `devfzf` invokes the packaged fzf binary.
- `dev-terminal-check` invokes the active version's checker.

Neovim prepends isolated config and cache paths to `runtimepath` and gives every lazy plugin an explicit local `dir`. Lazy installation, update checks, change detection, rocks, and Treesitter automatic installation are disabled. LSP servers are not bundled; configuration enables only servers already executable on the target.

### Generated versus tracked content

Edit tracked inputs under `manifest/`, `configs/`, `scripts/`, `installer/`, `tests/`, and top-level lifecycle wrappers. Regenerate outputs rather than patching them:

- `.cache/downloads`, `.cache/plugins`, `.cache/parsers`: online source caches.
- `build/runtime`: assembled binaries and runtime data.
- `build/config`: generated configuration payload.
- `build/cache`: exported plugin sources and compiled parsers.
- `release/`: generated archives, release notes, and outer checksums.

These generated/cache paths are ignored by Git. `make clean` removes `build/` but preserves source caches and release outputs.

### Component maintenance

Use the `maintain-offline-terminal` skill when asked to inventory bundled components, check upstream updates, add, upgrade, or remove Runtime tools, plugins, parsers, or produce and validate an offline release. A version check ends with a report. Change pins, installer behavior, or release contents only when the user requests that lifecycle change.

## 3. Build & Commands

Run repository commands from the repository root.

Build prerequisites documented in `README.md` are Bash, Python 3, curl, tar, `dpkg-deb`, binutils, and `file`. Source acquisition additionally requires Git, and parser compilation requires `cc`. These build-only tools are not target-machine installation requirements.

```bash
make download       # Download or revalidate binary component cache
make plugins        # Fetch pinned Zsh, fzf, and Neovim plugin sources
make parsers        # Fetch parser sources and compile parser shared libraries
make runtime        # Assemble and dependency-audit build/runtime; no implicit download
make config         # Build parsers if needed, then assemble config and plugin cache
make build          # download + plugins + runtime + config
make clean          # Remove build/
```

Release commands:

```bash
make package        # Build as needed, create the release, then verify it
make verify-package # Verify the default archive for versions.env
```

To verify a non-default archive, pass its path directly. Its directory must contain the expected outer `SHA256SUMS`:

```bash
./scripts/verify-package.sh /absolute/path/to/dev-terminal-offline-v1.0.0-linux-x86_64.tar.gz
```

`make package` does not depend on the four test targets; run those separately before treating a release as validated.

End-user installation from the release artifact directory:

```bash
sha256sum -c SHA256SUMS
tar -xzf dev-terminal-offline-v1.0.0-linux-x86_64.tar.gz
cd dev-terminal-offline
./install.sh
```

With `~/.local/bin` on `PATH`, the installed entry points are `devzsh`, `devnvim`, `devfzf`, and `dev-terminal-check`. From a newer extracted package, use `./upgrade.sh`; use `./uninstall.sh` from an extracted package to remove project-owned installation content.

Health-check options for package and installer debugging:

```bash
./check.sh [--root DIR] [--config DIR] [--skip-launchers]
```

## 4. Code Style and Conventions

- Bash scripts use `#!/usr/bin/env bash`, strict mode (`set -euo pipefail`, or `-Eeuo pipefail` for transactional installation), `BASH_SOURCE`-derived roots, quoted paths, `printf` diagnostics, uppercase globals/path variables, and lowercase locals.
- Multi-stage shell operations use temporary/work directories and trap-based cleanup. Installer behavior shared by lifecycle commands belongs in `installer/lib/` rather than duplicated across wrappers.
- Python utilities use only the standard library, `pathlib`, `argparse`, JSON, and small CLI entry points. Preserve the manifest parser's flat-format validation when changing manifests; adding general YAML syntax requires deliberately extending the parser rather than assuming PyYAML semantics.
- Lua uses two-space indentation, single-quoted strings, small `devterminal` modules, and local plugin paths. Do not introduce build-host paths into generated configuration or launchers.
- Mutable history and caches belong under XDG state/cache locations, not packaged runtime or immutable config payloads.
- User-facing documentation and project descriptions are predominantly Chinese.
- No repository formatter/linter configuration or Make targets for ShellCheck, shfmt, StyLua, LuaCheck, or Python linting are currently defined. ShellCheck source annotations exist, but no enforced lint command is documented.

## 5. Testing and Debugging

There is no aggregate `make test` target and no Bats/pytest suite. Run all four standalone Bash suites explicitly:

```bash
make test-runtime
make test-shell
make test-nvim
make test-installer
```

The Make targets rebuild the required runtime/config inputs before running their scripts. Test conventions:

- Fixtures are generated inline with `mktemp`, sentinel content, temporary Git repositories, and Lua probe strings; there is no checked-in fixture hierarchy.
- Tests isolate `HOME` and XDG directories, clean up through traps, and dump captured output on failure.
- `test_runtime.sh` checks exact component versions, runtime modules/data, and seven-component smoke behavior.
- `test_zsh.sh` uses a pseudo-TTY via `script` to probe plugins, prompt, fzf bindings, modules, Git status, and history. Its `strace` network check runs when `strace` is available.
- `test_nvim.sh` relocates config/cache, checks 13 plugins and ten parsers, exercises search/Git integration and restart behavior, diagnoses a missing plugin, and verifies that no replacement is downloaded. Its `strace` network check is also conditional.
- `test_installer.sh` stages synthetic packages and covers install, idempotency, launchers, upgrade, damaged-upgrade rollback, uninstall, launcher conflicts, unwritable-config rollback, and network tracing. It directly requires `strace`.

Integration tests also use tools such as Git, Python 3, `script`, and `timeout`; these are test-host requirements, not offline target requirements.

Proxy variables are pointed at loopback and tests inspect `strace` IP socket activity. This is not a network namespace or firewall; clean-VM forced-offline validation remains a separate acceptance step.

For installed-system diagnosis:

```bash
dev-terminal-check
devnvim --headless '+checkhealth devterminal' '+qa!'
```

Installer and lifecycle logs are under `~/.local/state/dev-terminal/logs/` by default. Do not use `Lazy sync`, `Lazy update`, or `TSInstall` to repair missing offline content; rebuild or reinstall from a complete verified package instead.

## 6. Security and Data Protection

- Keep the online/offline boundary intact. Downloads belong in the explicit acquisition scripts; runtime preparation, installation, health checks, and first startup must not gain implicit network dependency.
- Preserve SHA256-pinned HTTPS components, full plugin/parser commits, clean-cache checks, and the lazy-lock consistency check. The custom manifest loader rejects non-HTTPS component URLs, `latest` URLs, malformed digests, and malformed commits.
- Do not bundle glibc, `ld-linux`, `libgcc_s`, or `libstdc++` from the build machine. Preserve dependency classification and the glibc ceiling when adding binaries.
- Always verify the outer release checksum before extraction. `verify-package.sh` checks both outer and internal checksums plus archive safety; the installer also verifies package-internal `SHA256SUMS` when that file is present, but that does not authenticate the downloaded archive.
- SHA256 manifests provide integrity, not publisher authentication. No release-signing workflow is present.
- Installation and uninstallation are normal-user operations and explicitly reject root. Preserve ownership markers, unrelated-launcher refusal, staging, atomic `current` switching, and rollback behavior.
- Existing `~/.zshrc`, `~/.bashrc`, `~/.config/nvim`, user history, logs, and unrelated software are outside project ownership. Do not broaden install/uninstall deletion beyond marked versions and owned links.
- Keep lazy/Treesitter network installation disabled. Missing plugins or parsers should produce health-check failures rather than trigger downloads.

## 7. Configuration and Environment

### Build-time

- `DEV_TERMINAL_DOWNLOAD_DIR`: component download cache; default `.cache/downloads`.
- `DEV_TERMINAL_PLUGIN_SOURCE_DIR`: plugin source cache; default `.cache/plugins`.
- `DEV_TERMINAL_PARSER_SOURCE_DIR`: parser source cache; default `.cache/parsers`.
- `DEV_TERMINAL_RELEASE_DIR`: release output/lookup directory; default `release/`.
- `DEV_TERMINAL_BUILD_DIR`: package input root used by `build-package.sh`; default `build/`. Other assembly scripts still use the repository's fixed `build/`, so this is not a global build-directory override.
- `SOURCE_DATE_EPOCH`: controls `build_time_utc` in generated package metadata. Tar entries are sorted and owner-normalized, but byte-for-byte reproducible-build acceptance is not documented or tested.
- `versions.env`: canonical version/platform/support values, sourced by packaging and installer scripts rather than treated as arbitrary environment overrides.

### Install-time

`installer/lib/common.sh` requires non-empty `HOME` not equal to `/` and supports:

- `XDG_CONFIG_HOME`, `XDG_STATE_HOME`
- `DEV_TERMINAL_OPT_DIR`, `DEV_TERMINAL_BIN_DIR`
- `DEV_TERMINAL_CONFIG_DIR`, `DEV_TERMINAL_STATE_DIR`
- `DEV_TERMINAL_OS_RELEASE`: alternate os-release file for detection/testing

Default layout:

- Versions and `current`: `~/.local/opt/dev-terminal/`
- Command links: `~/.local/bin/`
- Project configuration: `~/.config/dev-terminal/`
- Manifest, logs, backups, and history: `~/.local/state/dev-terminal/`

### Runtime

Generated `devterminal-env` exports `DEV_TERMINAL_RUNTIME`, `DEV_TERMINAL_CACHE`, and `DEV_TERMINAL_NVIM_CACHE`, prepends the packaged runtime to `PATH`, and honors `DEV_TERMINAL_CONFIG` as the configuration override.

Zsh derives mutable paths from `XDG_CACHE_HOME` and `XDG_STATE_HOME`, including `HISTFILE`, `GITSTATUS_DAEMON`, and `GITSTATUS_CACHE_DIR`. fzf command and option variables are centralized in `configs/fzf/fzf.zsh`.
