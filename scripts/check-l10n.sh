#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
APP_DIR="$ROOT_DIR/AppSigner"
L10N_SWIFT="$APP_DIR/L10n.swift"
LOCALES=("en" "zh-Hans")
TABLES=("Localizable.strings" "Application.strings" "Updates.strings" "InfoPlist.strings")

echo "==> Running plutil -lint on all .strings files..."
for locale in "${LOCALES[@]}"; do
    for table in "${TABLES[@]}"; do
        file="$APP_DIR/${locale}.lproj/${table}"
        if [[ ! -f "$file" ]]; then
            echo "Error: Missing localization file: $file" >&2
            exit 1
        fi
        plutil -lint "$file" >/dev/null
    done
done

echo "==> Validating key parity, duplicate keys, format specifiers, and L10n.swift coverage..."
python3 - "$APP_DIR" "$L10N_SWIFT" "${TABLES[@]}" <<'PY'
import json
import re
import subprocess
import sys
from pathlib import Path

app_dir = Path(sys.argv[1])
l10n_swift_path = Path(sys.argv[2])
tables = sys.argv[3:]

# Regex for unescaped strings keys in .strings lines like "some.key" = "value";
KEY_ASSIGN_RE = re.compile(r'^\s*"((?:[^"\\]|\\.)+)"\s*=\s*"')
# Regex for printf format specifiers like %@, %d, %lld, %1$@, %.2f (ignoring %%)
FORMAT_SPEC_RE = re.compile(r'%(?:\d+\$)?[-+0 #]*\d*(?:\.\d+)?(?:hh|h|ll|l|q|L|z|t|j)?[@dDuUxXoOfeEgGcCsSpn]')


def check_duplicate_keys(path: Path) -> None:
    text = path.read_text(encoding="utf-8")
    # Strip /* ... */ block comments before scanning line assignments
    stripped = re.sub(r'/\*.*?\*/', '', text, flags=re.DOTALL)
    seen = set()
    duplicates = []
    for line in stripped.splitlines():
        m = KEY_ASSIGN_RE.match(line)
        if m:
            key = m.group(1)
            if key in seen:
                duplicates.append(key)
            seen.add(key)
    if duplicates:
        raise SystemExit(f"Duplicate keys in {path}: {duplicates}")


def load_strings(path: Path) -> dict[str, str]:
    check_duplicate_keys(path)
    out = subprocess.check_output(
        ["plutil", "-convert", "json", "-o", "-", str(path)],
        text=True,
    )
    data = json.loads(out)
    if not isinstance(data, dict):
        raise SystemExit(f"Unexpected plist structure in {path}")
    return {str(k): str(v) for k, v in data.items()}


def extract_format_specs(value: str) -> list[str]:
    # Remove escaped literal %% first so it is not treated as a format placeholder
    cleaned = value.replace("%%", "")
    return FORMAT_SPEC_RE.findall(cleaned)


localizable_keys = None

for table in tables:
    en_path = app_dir / "en.lproj" / table
    zh_path = app_dir / "zh-Hans.lproj" / table

    en_dict = load_strings(en_path)
    zh_dict = load_strings(zh_path)

    en_keys = set(en_dict.keys())
    zh_keys = set(zh_dict.keys())

    missing_in_zh = sorted(en_keys - zh_keys)
    extra_in_zh = sorted(zh_keys - en_keys)
    if missing_in_zh:
        raise SystemExit(f"[{table}] Missing keys in zh-Hans.lproj: {missing_in_zh}")
    if extra_in_zh:
        raise SystemExit(f"[{table}] Extra keys in zh-Hans.lproj not in en.lproj: {extra_in_zh}")

    for key in sorted(en_keys):
        if not zh_dict[key].strip():
            raise SystemExit(f"[{table}] Empty translation in zh-Hans.lproj for key: {key}")
        en_specs = extract_format_specs(en_dict[key])
        zh_specs = extract_format_specs(zh_dict[key])
        if en_specs != zh_specs:
            raise SystemExit(
                f"[{table}] Format specifier mismatch for '{key}': en={en_specs} vs zh-Hans={zh_specs}"
            )

    if table == "Localizable.strings":
        localizable_keys = en_keys

    print(f"  OK: {table} ({len(en_keys)} keys verified across en & zh-Hans)")

# Verify L10n.swift references match Localizable.strings exactly
swift_text = l10n_swift_path.read_text(encoding="utf-8")
# Match string literals passed to tr("...") or format("...", ...) or ternary "...one" : "...other"
swift_keys = set(re.findall(r'"([a-z][a-z0-9_]*(?:\.[a-z0-9_]+)+)"', swift_text))

if localizable_keys is None:
    raise SystemExit("Localizable.strings was not checked")

missing_in_strings = sorted(swift_keys - localizable_keys)
unused_in_swift = sorted(localizable_keys - swift_keys)

if missing_in_strings:
    raise SystemExit(f"Keys referenced in L10n.swift but missing from Localizable.strings: {missing_in_strings}")
if unused_in_swift:
    raise SystemExit(f"Keys in Localizable.strings unused in L10n.swift: {unused_in_swift}")

print(f"  OK: L10n.swift coverage ({len(swift_keys)} keys 100% matched)")
PY

echo "All localization checks passed!"
