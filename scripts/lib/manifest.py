#!/usr/bin/env python3
import argparse
import json
import re
from pathlib import Path


def scalar(value):
    value = value.strip()
    if len(value) >= 2 and value[0] == value[-1] and value[0] in "\"'":
        return value[1:-1]
    return value


def load(path, section):
    items = []
    current = None
    in_section = False
    for number, raw in enumerate(Path(path).read_text().splitlines(), 1):
        stripped = raw.strip()
        if not stripped or stripped.startswith("#") or stripped.startswith("schema_version:"):
            continue
        if stripped == f"{section}:":
            in_section = True
            continue
        if not in_section:
            raise ValueError(f"{path}:{number}: unexpected content")
        if stripped.startswith("- "):
            current = {}
            items.append(current)
            stripped = stripped[2:]
        if current is None or ":" not in stripped:
            raise ValueError(f"{path}:{number}: expected a flat key/value entry")
        key, value = stripped.split(":", 1)
        current[key.strip()] = scalar(value)
    required = {"components": {"name", "version", "asset", "url", "sha256", "kind", "prefix", "binary", "license"},
                "plugins": {"name", "kind", "version", "repository", "commit", "license"},
                "parsers": {"name", "language", "version", "repository", "commit", "location", "license"}}[section]
    names = set()
    for item in items:
        missing = required - item.keys()
        if missing:
            raise ValueError(f"{path}: {item.get('name', '<unnamed>')} missing {sorted(missing)}")
        identity = item["name"] if section != "parsers" else item["language"]
        if identity in names:
            raise ValueError(f"{path}: duplicate name {identity}")
        names.add(identity)
        if section == "components":
            if not re.fullmatch(r"[0-9a-f]{64}", item["sha256"]):
                raise ValueError(f"{path}: invalid SHA256 for {item['name']}")
            if not item["url"].startswith("https://") or "latest" in item["url"].lower():
                raise ValueError(f"{path}: unpinned or non-HTTPS URL for {item['name']}")
        elif not re.fullmatch(r"[0-9a-f]{40}", item["commit"]):
            raise ValueError(f"{path}: invalid commit for {item['name']}")
    return {"schema_version": 1, section: items}


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("manifest", choices=("components", "plugins", "parsers"))
    parser.add_argument("format", choices=("json", "tsv"))
    parser.add_argument("fields", nargs="*")
    args = parser.parse_args()
    root = Path(__file__).resolve().parents[2]
    data = load(root / "manifest" / f"{args.manifest}.yaml", args.manifest)
    if args.format == "json":
        print(json.dumps(data, indent=2, sort_keys=True))
        return
    if not args.fields:
        raise ValueError("TSV output requires fields")
    for item in data[args.manifest]:
        print("\t".join(item[field] for field in args.fields))


if __name__ == "__main__":
    main()
