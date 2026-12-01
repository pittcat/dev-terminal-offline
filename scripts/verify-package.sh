#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
# shellcheck source=/dev/null
source "$ROOT/versions.env"
RELEASE_DIR=${DEV_TERMINAL_RELEASE_DIR:-"$ROOT/release"}
ARCHIVE_NAME="dev-terminal-offline-v${DEV_TERMINAL_VERSION}-${DEV_TERMINAL_PLATFORM}.tar.gz"
ARCHIVE=${1:-"$RELEASE_DIR/$ARCHIVE_NAME"}
[[ -f $ARCHIVE ]] || { printf 'release archive not found: %s\n' "$ARCHIVE" >&2; exit 1; }

TEMP=$(mktemp -d)
cleanup() { rm -rf -- "$TEMP"; }
trap cleanup EXIT

(
  cd "$(dirname -- "$ARCHIVE")"
  sha256sum --quiet -c SHA256SUMS
)
gzip -t "$ARCHIVE"
python3 - "$ARCHIVE" <<'PY'
from pathlib import PurePosixPath
import posixpath
import sys
import tarfile

with tarfile.open(sys.argv[1], "r:gz") as archive:
    members = archive.getmembers()
assert members, "empty release archive"
for member in members:
    path = PurePosixPath(member.name)
    assert not path.is_absolute() and ".." not in path.parts, f"unsafe archive path: {member.name}"
    assert path.parts[0] == "dev-terminal-offline", f"unexpected archive root: {member.name}"
    assert member.isfile() or member.isdir() or member.issym(), f"unsupported archive entry: {member.name}"
    if member.issym():
        target = PurePosixPath(member.linkname)
        assert not target.is_absolute(), f"unsafe absolute symlink: {member.name}"
        resolved = PurePosixPath(posixpath.normpath(str(path.parent / target)))
        assert resolved.parts[0] == "dev-terminal-offline" and ".." not in resolved.parts, f"symlink escapes package: {member.name}"
PY
tar -xzf "$ARCHIVE" -C "$TEMP"
PACKAGE="$TEMP/dev-terminal-offline"

for path in runtime config cache installer licenses docs; do
  [[ -d $PACKAGE/$path ]] || { printf 'missing package directory: %s\n' "$path" >&2; exit 1; }
done
for path in install.sh uninstall.sh upgrade.sh check.sh installer/install.sh installer/uninstall.sh installer/upgrade.sh installer/check.sh; do
  [[ -x $PACKAGE/$path ]] || { printf 'package script is not executable: %s\n' "$path" >&2; exit 1; }
done
if find "$PACKAGE" \( -type f -o -type d \) -perm -022 -print -quit | grep -q .; then
  printf 'package contains group/world-writable files\n' >&2
  exit 1
fi
(
  cd "$PACKAGE"
  sha256sum --quiet -c SHA256SUMS
)
python3 - "$ROOT" "$PACKAGE" "$ARCHIVE_NAME" <<'PY'
from pathlib import Path
import json
import sys

sys.path.insert(0, str(Path(sys.argv[1]) / "scripts" / "lib"))
from manifest import load

source = Path(sys.argv[1])
package = Path(sys.argv[2])
archive_name = sys.argv[3]
versions = {}
for raw in (source / "versions.env").read_text().splitlines():
    if raw and not raw.startswith("#"):
        key, value = raw.split("=", 1)
        versions[key] = value.strip('"')
metadata = json.loads((package / "manifest.json").read_text())
assert metadata["schema_version"] == 1
assert metadata["project"] == "dev-terminal-offline"
assert metadata["version"] == versions["DEV_TERMINAL_VERSION"]
assert metadata["package_file"] == archive_name
assert metadata["os"] == "linux" and metadata["architecture"] == "x86_64"
assert metadata["minimum_glibc"] == versions["DEV_TERMINAL_MIN_GLIBC"]
assert metadata["supported_platforms"] == [f"ubuntu-{item}-x86_64" for item in versions["DEV_TERMINAL_SUPPORTED_UBUNTU"].split()]
for section in ("components", "plugins", "parsers"):
    expected = load(source / "manifest" / f"{section}.yaml", section)[section]
    assert metadata[section] == expected, f"manifest mismatch: {section}"

listed = set()
for raw in (package / "SHA256SUMS").read_text().splitlines():
    digest, relative = raw.split("  ", 1)
    assert len(digest) == 64 and relative not in listed
    listed.add(relative)
actual = {path.relative_to(package).as_posix() for path in package.rglob("*") if path.is_file() and path != package / "SHA256SUMS"}
assert listed == actual, f"checksum coverage mismatch: missing={sorted(actual-listed)}, stale={sorted(listed-actual)}"

licenses = {path.name for path in (package / "licenses").iterdir() if path.is_file()}
required = {f"plugin-{item['name']}.txt" for item in metadata["plugins"]}
required |= {f"parser-{item['name']}.txt" for item in metadata["parsers"]}
required |= {"component-zsh.txt", "component-zsh-common.txt", "component-gitstatusd.txt", "component-nvim.txt", "component-fzf.txt", "component-ripgrep-COPYING.txt", "component-ripgrep-MIT.txt", "component-fd-MIT.txt", "component-fd-APACHE.txt", "component-bat-MIT.txt", "component-bat-APACHE.txt", "component-zoxide.txt"}
assert required <= licenses, f"missing licenses: {sorted(required-licenses)}"
assert all((package / "licenses" / name).stat().st_size > 0 for name in required)
PY
"$PACKAGE/installer/check.sh" --root "$PACKAGE" --config "$PACKAGE/config" --skip-launchers
printf 'release verification passed: archive, permissions, licenses, manifest and SHA256SUMS\n'
