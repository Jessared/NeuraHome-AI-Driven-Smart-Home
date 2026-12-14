"""Restore the archived images and split model weights beside webcam.py."""
import hashlib
import json
import os
import shutil
import tempfile
import zipfile
from pathlib import Path

BASE = Path(__file__).resolve().parent
DATASET = BASE / "car_dataset"
ARCHIVES = BASE / "dataset-archives"

def safe_path(rel):
    target = (BASE / rel).resolve()
    if not target.is_relative_to(DATASET):
        raise ValueError(f"Unexpected dataset path: {rel}")
    return target

for archive in sorted(ARCHIVES.glob("images-*.zip")):
    with zipfile.ZipFile(archive) as z:
        for info in z.infolist():
            if info.is_dir():
                continue
            target = safe_path(info.filename)
            target.parent.mkdir(parents=True, exist_ok=True)
            if target.exists():
                continue
            with z.open(info) as source, target.open("xb") as dest:
                shutil.copyfileobj(source, dest)

models = json.loads((ARCHIVES / "split-models.json").read_text(encoding="utf-8"))
for entry in models:
    target = (BASE / entry["path"]).resolve()
    if target.suffix != ".pt" or not (
        target.parent == BASE or target.is_relative_to(DATASET)
    ):
        raise ValueError(f"Unexpected model path: {entry['path']}")
    expected = entry["sha256"]
    if target.exists():
        with target.open("rb") as f:
            if hashlib.sha256(f.read()).hexdigest() != expected:
                raise ValueError(f"Refusing to overwrite {target.name}")
        continue
    tmp = None
    try:
        digest = hashlib.sha256()
        with tempfile.NamedTemporaryFile(dir=target.parent, delete=False) as dest:
            tmp = Path(dest.name)
            for index in range(1, entry["parts"] + 1):
                part = target.with_name(f"{target.name}.part{index:02d}").resolve()
                if part.parent != target.parent:
                    raise ValueError(f"Unexpected model part path: {part}")
                with part.open("rb") as source:
                    for chunk in iter(lambda: source.read(1024 * 1024), b""):
                        digest.update(chunk)
                        dest.write(chunk)
        if digest.hexdigest() != expected:
            raise ValueError(f"Checksum mismatch for {target.name}")
        os.link(tmp, target)
        tmp.unlink()
        tmp = None
    finally:
        if tmp is not None:
            tmp.unlink(missing_ok=True)

print("Dataset images and split models restored.")
