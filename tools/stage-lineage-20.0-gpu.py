#!/usr/bin/env python3
"""Stage hash-locked r22 GLES inputs without overwriting extracted Flyme blobs."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import subprocess
import tempfile

REVISION = "4a02f8fa24cad769b0208ddc1f25524aba07ceeb"
HASHES = {
    "lib": "9d6a02557055ec1b145269cb39f602bce102da74ae4d71bd0a6169d8a4573da9",
    "lib64": "78411f9894554e0e85bc1d4b7b4394aa3d427be86a5d50eff77b346740111a39",
}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("android_root", type=Path)
    parser.add_argument("donor_repository", type=Path)
    args = parser.parse_args()
    if not (args.android_root / ".repo").is_dir():
        parser.error("android_root must be an initialized Android repo workspace")
    destination = args.android_root / "vendor/meizu/m86/proprietary/gpu/r22p0"
    inputs = []
    # Verify both architectures and all existing destinations before writing.
    for abi, expected in HASHES.items():
        relative = f"vendor/{abi}/egl/libGLES_mali.so"
        data = subprocess.check_output([
            "git", "-C", str(args.donor_repository), "show",
            f"{REVISION}:universal7420-common/proprietary/{relative}",
        ])
        if hashlib.sha256(data).hexdigest() != expected:
            raise SystemExit(f"Unexpected {abi} input hash")
        output = destination / relative
        if output.exists() and hashlib.sha256(output.read_bytes()).hexdigest() != expected:
            raise SystemExit(f"Different staged input exists: {output}")
        inputs.append((output, data, expected))
    for output, data, expected in inputs:
        if not output.exists():
            output.parent.mkdir(parents=True, exist_ok=True)
            with tempfile.NamedTemporaryFile(dir=output.parent, delete=False) as stream:
                temporary = Path(stream.name)
                try:
                    stream.write(data)
                    stream.flush()
                    os.fchmod(stream.fileno(), 0o644)
                except BaseException:
                    temporary.unlink(missing_ok=True)
                    raise
            try:
                os.replace(temporary, output)
            finally:
                temporary.unlink(missing_ok=True)
        print(f"{expected}  {output}")
    manifest = {
        "repository": "https://github.com/samsungexynos7420/proprietary_vendor_samsung",
        "revision": REVISION,
        "release": "r22p0-01rel0",
        "sha256": HASHES,
    }
    (destination / "source.json").write_text(json.dumps(manifest, indent=2) + "\n")


if __name__ == "__main__":
    main()
