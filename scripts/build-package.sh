#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
# shellcheck source=/dev/null
source "$ROOT/versions.env"
BUILD_ROOT=${DEV_TERMINAL_BUILD_DIR:-"$ROOT/build"}
RELEASE_DIR=${DEV_TERMINAL_RELEASE_DIR:-"$ROOT/release"}
PACKAGE_PARENT="$BUILD_ROOT/package"
PACKAGE_ROOT="$PACKAGE_PARENT/dev-terminal-offline"
ARCHIVE_NAME="dev-terminal-offline-v${DEV_TERMINAL_VERSION}-${DEV_TERMINAL_PLATFORM}.tar.gz"

fail() { printf 'package build error: %s\n' "$*" >&2; exit 1; }
copy_license() {
  local source=$1 destination=$2
  [[ -f $source ]] || fail "missing license: $source"
  cp -- "$source" "$PACKAGE_ROOT/licenses/$destination"
}
copy_first_license() {
  local source_dir=$1 destination=$2 candidate
  for candidate in LICENSE LICENSE.md LICENSE.txt COPYING COPYING.md; do
    if [[ -f $source_dir/$candidate ]]; then
      copy_license "$source_dir/$candidate" "$destination"
      return
    fi
  done
  fail "missing license in $source_dir"
}

for path in runtime config cache; do
  [[ -d $BUILD_ROOT/$path ]] || fail "missing build payload: $BUILD_ROOT/$path; run make build first"
done
[[ -f $ROOT/docs/RELEASE_NOTES.md ]] || fail 'missing release notes'

rm -rf -- "$PACKAGE_ROOT"
mkdir -p "$PACKAGE_ROOT/licenses" "$RELEASE_DIR"
for path in runtime config cache; do
  cp -a "$BUILD_ROOT/$path" "$PACKAGE_ROOT/"
done
for path in installer install.sh uninstall.sh upgrade.sh check.sh versions.env README.md docs; do
  cp -a "$ROOT/$path" "$PACKAGE_ROOT/"
done

copy_license "$BUILD_ROOT/extracted/zsh/usr/share/doc/zsh/copyright" component-zsh.txt
copy_license "$BUILD_ROOT/extracted/zsh-common/usr/share/doc/zsh-common/copyright" component-zsh-common.txt
copy_license "$ROOT/.cache/plugins/powerlevel10k/gitstatus/LICENSE" component-gitstatusd.txt
copy_license "$ROOT/licenses/upstream/neovim-LICENSE.txt" component-nvim.txt
copy_license "$ROOT/.cache/plugins/fzf/LICENSE" component-fzf.txt
copy_license "$BUILD_ROOT/extracted/ripgrep/ripgrep-14.1.1-x86_64-unknown-linux-musl/COPYING" component-ripgrep-COPYING.txt
copy_license "$BUILD_ROOT/extracted/ripgrep/ripgrep-14.1.1-x86_64-unknown-linux-musl/LICENSE-MIT" component-ripgrep-MIT.txt
copy_license "$BUILD_ROOT/extracted/fd/fd-v10.2.0-x86_64-unknown-linux-musl/LICENSE-MIT" component-fd-MIT.txt
copy_license "$BUILD_ROOT/extracted/fd/fd-v10.2.0-x86_64-unknown-linux-musl/LICENSE-APACHE" component-fd-APACHE.txt
copy_license "$BUILD_ROOT/extracted/bat/bat-v0.25.0-x86_64-unknown-linux-musl/LICENSE-MIT" component-bat-MIT.txt
copy_license "$BUILD_ROOT/extracted/bat/bat-v0.25.0-x86_64-unknown-linux-musl/LICENSE-APACHE" component-bat-APACHE.txt
copy_license "$BUILD_ROOT/extracted/zoxide/LICENSE" component-zoxide.txt

while IFS=$'\t' read -r name kind; do
  if [[ $name == vim-surround ]]; then
    copy_license "$ROOT/licenses/upstream/vim-surround-LICENSE.txt" "plugin-$name.txt"
  else
    copy_first_license "$ROOT/.cache/plugins/$name" "plugin-$name.txt"
  fi
done < <(python3 "$ROOT/scripts/lib/manifest.py" plugins tsv name kind)

declare -A parser_seen=()
while IFS=$'\t' read -r name language; do
  if [[ -z ${parser_seen[$name]:-} ]]; then
    copy_first_license "$ROOT/.cache/parsers/$name" "parser-$name.txt"
    parser_seen[$name]=1
  fi
done < <(python3 "$ROOT/scripts/lib/manifest.py" parsers tsv name language)

python3 "$ROOT/scripts/lib/package_metadata.py" manifest "$ROOT" "$PACKAGE_ROOT/manifest.json"
find "$PACKAGE_ROOT" -type d -exec chmod 755 {} +
find "$PACKAGE_ROOT" -type f -exec chmod u+rw,go+r,go-w {} +
chmod 755 "$PACKAGE_ROOT"/{install.sh,uninstall.sh,upgrade.sh,check.sh}
chmod 755 "$PACKAGE_ROOT"/installer/{install.sh,uninstall.sh,upgrade.sh,check.sh}
python3 "$ROOT/scripts/lib/package_metadata.py" sums "$PACKAGE_ROOT" "$PACKAGE_ROOT/SHA256SUMS"

archive_tmp="$RELEASE_DIR/.$ARCHIVE_NAME.tmp"
tar --sort=name --owner=0 --group=0 --numeric-owner -czf "$archive_tmp" \
  -C "$PACKAGE_PARENT" dev-terminal-offline
mv -f -- "$archive_tmp" "$RELEASE_DIR/$ARCHIVE_NAME"
cp -- "$ROOT/docs/RELEASE_NOTES.md" "$RELEASE_DIR/release-notes.md"
release_files=("$ARCHIVE_NAME" release-notes.md)
if [[ -f $ROOT/docs/TEST_REPORT.md ]]; then
  cp -- "$ROOT/docs/TEST_REPORT.md" "$RELEASE_DIR/TEST_REPORT.md"
  release_files+=(TEST_REPORT.md)
fi
(
  cd "$RELEASE_DIR"
  sha256sum "${release_files[@]}" > SHA256SUMS
)
printf 'package created: %s\n' "$RELEASE_DIR/$ARCHIVE_NAME"
