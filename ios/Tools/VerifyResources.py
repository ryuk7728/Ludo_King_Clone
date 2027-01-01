"""Verify iOS images, font, sounds and video against a local Android checkout."""
from hashlib import sha256
from pathlib import Path
import argparse
import json


def digest(file):
    return sha256(file.read_bytes()).digest()


def verify(checkout):
    source = checkout / "app/src/main/res"
    if not source.is_dir():
        raise SystemExit(f"Android resource folder missing at {source}")
    originals = {digest(f) for f in source.rglob("*") if f.is_file()}
    catalog = Path(__file__).resolve().parents[1] / "LudoApp/Assets.xcassets"
    errors, checked = [], 0
    for manifest in sorted(catalog.glob("*/Contents.json")):
        if manifest.parent.suffix == ".appiconset":
            continue  # The Android adaptive icon is cropped and resized for iOS.
        info = json.loads(manifest.read_text())
        for entry in info.get("images", []) + info.get("data", []):
            if "filename" not in entry:
                continue
            resource = manifest.parent / entry["filename"]
            checked += 1
            if not resource.exists() or digest(resource) not in originals:
                errors.append(str(resource.relative_to(catalog)))
    if errors or not checked:
        raise SystemExit(f"Unmatched resources among {checked} entries: {errors}")
    print(f"Matched {checked} resources byte for byte.")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("android", type=Path)
    verify(parser.parse_args().android)
