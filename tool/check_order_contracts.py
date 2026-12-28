#!/usr/bin/env python3
"""Permanent source guard for Stage-16 mobile Order contracts and repair artifacts."""
from __future__ import annotations

import argparse
import json
import os
import shutil
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SKIP_DIRS = {".git", ".dart_tool", "build", "Pods", ".symlinks"}


def is_artifact(path: Path) -> bool:
    name = path.name
    if name == ".DS_Store":
        return True
    if path.is_file() or path.is_symlink():
        return (
            name.endswith(".orig")
            or name.endswith(".rej")
            or name.endswith(".bak")
            or ".bak." in name
        )
    lower = name.lower()
    return name.startswith(".stage") and ("backup" in lower or "repair" in lower)


def iter_artifacts():
    for current, dirs, files in os.walk(ROOT, topdown=True, followlinks=False):
        here = Path(current)
        dirs[:] = [
            name
            for name in dirs
            if name not in SKIP_DIRS and not (here / name).is_symlink()
        ]
        for name in tuple(dirs):
            path = here / name
            if is_artifact(path):
                yield path
                dirs.remove(name)
        for name in files:
            path = here / name
            if is_artifact(path):
                yield path


def cleanup(paths: list[Path]) -> None:
    for path in sorted(paths, key=lambda item: len(item.parts), reverse=True):
        if path.is_symlink() or path.is_file():
            path.unlink(missing_ok=True)
        elif path.is_dir():
            shutil.rmtree(path)


def read(path: str) -> str:
    target = ROOT / path
    if not target.is_file():
        raise SystemExit(f"Mobile Order contract guard: missing {path}")
    return target.read_text(encoding="utf-8", errors="replace")


def require(path: str, *needles: str) -> None:
    text = read(path)
    for needle in needles:
        if needle not in text:
            raise SystemExit(f"Mobile Order contract guard: {path} missing {needle!r}")


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "--cleanup-artifacts",
        action="store_true",
        help="remove only recognized historical repair/backup artifacts before checking",
    )
    args = parser.parse_args()

    artifacts = sorted(set(iter_artifacts()))
    if args.cleanup_artifacts and artifacts:
        cleanup(artifacts)
        artifacts = sorted(set(iter_artifacts()))
    if artifacts:
        print("Mobile Order contract guard: forbidden repair/source artifacts remain:")
        for path in artifacts:
            print(f" - {path.relative_to(ROOT)}")
        return 1

    for arb in ("lib/l10n/app_en.arb", "lib/l10n/app_ru.arb"):
        with (ROOT / arb).open("r", encoding="utf-8") as stream:
            json.load(stream)

    require(
        "lib/src/orders/models/order_models.dart",
        "OrderDurationContract",
        "requestedDurationValue",
        "requested_duration_value",
        "requested_duration_unit",
        "ProviderRequirementItem",
        "providerRequirementIds",
        "provider_requirements",
        "providerRequirementsInherited",
        "providerRequirementsEffective",
        "providerRequirementsDelta",
    )
    require(
        "lib/src/orders/presentation/create_order_screen.dart",
        "providerRequirements",
        "providerRequirementIds",
        "requestedDurationValue",
    )
    require(
        "lib/src/orders/presentation/order_detail_screen.dart",
        "providerRequirementsInherited",
        "providerRequirementsEffective",
        "providerRequirementsDelta",
    )
    require(
        "test/order_models_test.dart",
        "parses tariff duration contract and historical order duration",
        "serializes requested duration separately from quantity and finish",
        "parses selectable provider requirements and sends only selected ids",
        "parses effective and order-local provider requirements from detail",
    )
    require("lib/l10n/app_en.arb", '"orderProviderRequirementsTitle"')
    require("lib/l10n/app_ru.arb", '"orderProviderRequirementsTitle"')

    print("Mobile Order duration/provider-requirements contract guard: OK")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
