#!/usr/bin/env python3
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
APP_LOCALES = {"ko", "en", "ja", "es", "zh-Hans", "zh-Hant"}
SAFARI_LOCALES = {"en", "ko", "ja", "es", "zh_CN", "zh_TW"}
PLACEHOLDER_PATTERN = re.compile(r"%@|%[0-9]+\$[sd]|%[sd]")


def check_catalogs(errors):
    catalog_dir = ROOT / "Projects/Localization"
    for catalog_path in catalog_dir.glob("*.xcstrings"):
        catalog = json.loads(catalog_path.read_text())
        for key, entry in catalog.get("strings", {}).items():
            localizations = entry.get("localizations", {})
            if set(localizations) != APP_LOCALES:
                errors.append(f"{catalog_path.name}: {key}: incorrect locale set")
            values = [
                value.get("stringUnit", {}).get("value", "")
                for value in localizations.values()
            ]
            counts = {len(PLACEHOLDER_PATTERN.findall(value)) for value in values}
            if len(counts) > 1:
                errors.append(f"{catalog_path.name}: {key}: placeholder mismatch")

    catalog_keys = {
        path.stem: set(json.loads(path.read_text()).get("strings", {}))
        for path in catalog_dir.glob("*.xcstrings")
    }
    for source in (ROOT / "Projects").rglob("*.swift"):
        content = source.read_text()
        references = re.findall(
            r'String\(localized:\s*"([^"]+)"(?:,\s*table:\s*"([^"]+)")?',
            content,
        )
        references.extend(
            (key, table)
            for key, table in re.findall(
                r'Bundle\.main\.localizedString\(forKey:\s*"([^"]+)".*?table:\s*"([^"]+)"',
                content,
            )
        )
        for key, table in references:
            catalog = table or "Localizable"
            if key not in catalog_keys.get(catalog, set()):
                errors.append(f"missing catalog key in {catalog}: {key}")


def check_safari_messages(errors):
    resources = ROOT / "Projects/App/SafariExtension/Resources"
    manifest = json.loads((resources / "manifest.json").read_text())
    manifest_keys = re.findall(r"__MSG_(\w+)__", json.dumps(manifest))
    used_keys = set(manifest_keys)
    for source in resources.glob("*.js"):
        used_keys.update(
            re.findall(r"browser\.i18n\.getMessage\(['\"]([^'\"]+)", source.read_text())
        )

    for locale in SAFARI_LOCALES:
        messages_path = resources / "_locales" / locale / "messages.json"
        messages = json.loads(messages_path.read_text())
        for key in sorted(used_keys - messages.keys()):
            errors.append(f"missing Safari key {key} in {locale}")


def check_bundles(errors, bundle_arguments):
    for bundle in map(Path, bundle_arguments):
        if not bundle.is_dir():
            errors.append(f"app bundle does not exist: {bundle}")
            continue
        for locale in APP_LOCALES:
            if not (bundle / f"{locale}.lproj").is_dir():
                errors.append(f"{bundle}: missing {locale}.lproj")


def main():
    errors = []
    check_catalogs(errors)
    check_safari_messages(errors)
    check_bundles(errors, sys.argv[1:])
    print("\n".join(errors) if errors else "Localization checks passed")
    return bool(errors)


if __name__ == "__main__":
    sys.exit(main())
