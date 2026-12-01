#!/usr/bin/env bash
set -Eeuo pipefail

EXPECTED_VERSION=${1:?expected Ubuntu version is required}
source /etc/os-release
[[ $ID == ubuntu && $VERSION_ID == "$EXPECTED_VERSION" ]]
((EUID != 0))
HOME=/home/test
PACKAGE="$HOME/dev-terminal-offline"
OPT="$HOME/.local/opt/dev-terminal"
BIN="$HOME/.local/bin"
CONFIG="$HOME/.config/dev-terminal"
STATE="$HOME/.local/state/dev-terminal"
fail() { printf 'release guest test error: %s\n' "$*" >&2; exit 1; }
expect_fail() {
  local name=$1
  shift
  if "$@" >"$HOME/$name.out" 2>&1; then fail "$name unexpectedly succeeded"; fi
}

cd /release
if [[ -n ${DEV_TERMINAL_EXPECTED_PACKAGE_VERSION:-} ]]; then
  ARCHIVE=$(printf '%s\n' "dev-terminal-offline-v${DEV_TERMINAL_EXPECTED_PACKAGE_VERSION}-"*.tar.gz)
else
  ARCHIVE=$(printf '%s\n' dev-terminal-offline-v*-linux-x86_64.tar.gz)
fi
[[ -f $ARCHIVE && $ARCHIVE != *' '* && $ARCHIVE != *$'\n'* ]] || fail "cannot identify a single release archive: $ARCHIVE"
sha256sum --quiet -c SHA256SUMS
tar -xzf "$ARCHIVE" -C "$HOME"
# shellcheck source=/dev/null
source "$PACKAGE/versions.env"
PACKAGE_VERSION="v$DEV_TERMINAL_VERSION"
mkdir -p "$HOME/.config/nvim" "$BIN"
printf '# user zsh sentinel\n' > "$HOME/.zshrc"
printf '# user bash sentinel\n' > "$HOME/.bashrc"
printf '%s\n' '-- user nvim sentinel' > "$HOME/.config/nvim/init.lua"
user_hashes=$(sha256sum "$HOME/.zshrc" "$HOME/.bashrc" "$HOME/.config/nvim/init.lua")

cd "$PACKAGE"
./install.sh
[[ $(readlink "$OPT/current") == "$PACKAGE_VERSION" ]]
"$BIN/dev-terminal-check"
./install.sh
[[ $(readlink "$OPT/current") == "$PACKAGE_VERSION" ]]
[[ $("$BIN/devfzf" --version) == 0.65.2* ]]
"$OPT/current/runtime/bin/rg" --version >/dev/null
"$OPT/current/runtime/bin/fd" --version >/dev/null
"$OPT/current/runtime/bin/bat" --version >/dev/null
"$OPT/current/runtime/bin/zoxide" --version >/dev/null
"$BIN/devnvim" --headless '+lua assert(vim.treesitter.language.add("c")); assert(vim.fn.exists(":Telescope") == 2)' '+qa!'
/src/tests/test_zsh.sh "$OPT/current/runtime" "$CONFIG" "$OPT/current/cache"
/src/tests/test_nvim.sh "$OPT/current/runtime" "$CONFIG" "$OPT/current/cache"

cp -a "$PACKAGE" "$HOME/damaged"
printf 'corruption\n' >> "$HOME/damaged/docs/USAGE.md"
expect_fail damaged-package "$HOME/damaged/install.sh"
[[ $(<"$HOME/damaged-package.out") == *'SHA256 verification failed'* ]]
"$BIN/dev-terminal-check"
cp "$OPT/current/docs/USAGE.md" "$HOME/usage.backup"
printf 'installed corruption\n' >> "$OPT/current/docs/USAGE.md"
expect_fail damaged-installation "$BIN/dev-terminal-check"
cp "$HOME/usage.backup" "$OPT/current/docs/USAGE.md"
"$BIN/dev-terminal-check"

NO_PERMISSION_HOME="$HOME/no-permission-home"
mkdir -p "$NO_PERMISSION_HOME/.local/bin" "$HOME/readonly-config"
chmod 555 "$HOME/readonly-config"
expect_fail unwritable-config env HOME="$NO_PERMISSION_HOME" XDG_CONFIG_HOME="$HOME/readonly-config" \
  XDG_STATE_HOME="$NO_PERMISSION_HOME/.local/state" "$PACKAGE/install.sh"
chmod 755 "$HOME/readonly-config"
[[ ! -e $NO_PERMISSION_HOME/.local/opt/dev-terminal/current ]]

MISSING_BIN="$HOME/missing-dependency-bin"
mkdir -p "$MISSING_BIN" "$HOME/missing-dependency-home/.local/bin"
for tool in bash tar cp mv ln readlink mkdir chmod rm date tee getconf uname dirname sha256sum; do
  ln -s "$(command -v "$tool")" "$MISSING_BIN/$tool"
done
expect_fail missing-dependency env HOME="$HOME/missing-dependency-home" PATH="$MISSING_BIN" \
  /bin/bash "$PACKAGE/install.sh"
[[ $(<"$HOME/missing-dependency.out") == *'required system command is missing: ldd'* ]]

EXISTING_HOME="$HOME/existing-home"
mkdir -p "$EXISTING_HOME/.local/opt/dev-terminal/$PACKAGE_VERSION" "$EXISTING_HOME/.local/bin"
printf 'preserve\n' > "$EXISTING_HOME/.local/opt/dev-terminal/$PACKAGE_VERSION/sentinel"
expect_fail existing-directory env HOME="$EXISTING_HOME" "$PACKAGE/install.sh"
[[ $(<"$EXISTING_HOME/.local/opt/dev-terminal/$PACKAGE_VERSION/sentinel") == preserve ]]
[[ ! -e $EXISTING_HOME/.local/opt/dev-terminal/current ]]

MV_WRAPPER="$HOME/mv-wrapper"
mkdir -p "$MV_WRAPPER"
cat > "$MV_WRAPPER/mv" <<'SH'
#!/usr/bin/env bash
for argument in "$@"; do
  if [[ $argument == *'.current.install.'* ]]; then
    kill -TERM "$PPID"
    exit 143
  fi
done
exec /bin/mv "$@"
SH
chmod +x "$MV_WRAPPER/mv"
INTERRUPTED_HOME="$HOME/interrupted-home"
mkdir -p "$INTERRUPTED_HOME/.local/bin"
expect_fail interrupted-install env HOME="$INTERRUPTED_HOME" PATH="$MV_WRAPPER:/usr/bin:/bin" "$PACKAGE/install.sh"
[[ ! -e $INTERRUPTED_HOME/.local/opt/dev-terminal/current ]]
[[ ! -e $INTERRUPTED_HOME/.local/opt/dev-terminal/$PACKAGE_VERSION ]]
[[ ! -e $INTERRUPTED_HOME/.local/bin/devzsh && ! -L $INTERRUPTED_HOME/.local/bin/devzsh ]]

cp -a "$PACKAGE" "$HOME/upgrade"
sed -i 's/^DEV_TERMINAL_VERSION=.*/DEV_TERMINAL_VERSION=999.0.0/' "$HOME/upgrade/versions.env"
rm "$HOME/upgrade/SHA256SUMS"
config_hash=$(sha256sum "$CONFIG/nvim/init.lua")
expect_fail interrupted-upgrade env PATH="$MV_WRAPPER:/usr/bin:/bin" "$HOME/upgrade/upgrade.sh"
[[ $(readlink "$OPT/current") == "$PACKAGE_VERSION" ]]
[[ ! -e $OPT/v999.0.0 ]]
[[ $config_hash == "$(sha256sum "$CONFIG/nvim/init.lua")" ]]
mv "$HOME/upgrade/runtime/bin/nvim" "$HOME/upgrade/runtime/bin/nvim.saved"
expect_fail damaged-upgrade "$HOME/upgrade/upgrade.sh"
[[ $(readlink "$OPT/current") == "$PACKAGE_VERSION" ]]
mv "$HOME/upgrade/runtime/bin/nvim.saved" "$HOME/upgrade/runtime/bin/nvim"
"$HOME/upgrade/upgrade.sh"
[[ $(readlink "$OPT/current") == v999.0.0 ]]
"$BIN/dev-terminal-check"

mkdir -p "$STATE/zsh"
printf 'persistent-history-sentinel\n' > "$STATE/zsh/history"
"$HOME/upgrade/uninstall.sh"
[[ ! -e $OPT/current && ! -e $OPT/$PACKAGE_VERSION && ! -e $OPT/v999.0.0 ]]
[[ $(<"$STATE/zsh/history") == persistent-history-sentinel ]]
"$PACKAGE/install.sh"
"$BIN/dev-terminal-check"
[[ $user_hashes == "$(sha256sum "$HOME/.zshrc" "$HOME/.bashrc" "$HOME/.config/nvim/init.lua")" ]]

printf 'release guest tests passed: Ubuntu %s, offline install, functions, corruption, interruption, rollback and reinstall\n' "$VERSION_ID"
: > "$HOME/.release-tests-passed"
