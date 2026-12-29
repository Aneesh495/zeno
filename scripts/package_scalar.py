"""Build a deterministic source-only package for the Q16.16 calculator."""
import hashlib
import pathlib
import sys
import zipfile

FILES = (
    "LICENSE",
    "docs/fixed-scalar-arithmetic.md",
    "scripts/package_scalar.py",
    "src/zeno/math/FPNumber.hx",
    "src/zeno/math/ScalarMain.hx",
    "tests/haxe/FixedScalarProof.hx",
    "tests/verify_scalar_cli.py",
)
ROOT = pathlib.Path(__file__).resolve().parent.parent


def build(output):
    entries = {name: (ROOT / name).read_bytes() for name in FILES}
    entries["SHA256SUMS"] = "".join(
        f"{hashlib.sha256(data).hexdigest()}  {name}\n" for name, data in sorted(entries.items())
    ).encode("utf-8")
    with zipfile.ZipFile(output, "w", compression=zipfile.ZIP_STORED) as archive:
        for name, data in sorted(entries.items()):
            info = zipfile.ZipInfo(name, (1980, 1, 1, 0, 0, 0))
            info.create_system = 3
            info.external_attr = 0o100644 << 16
            archive.writestr(info, data)


if __name__ == "__main__":
    if len(sys.argv) != 2:
        raise SystemExit("usage: package_scalar.py OUTPUT.zip")
    build(pathlib.Path(sys.argv[1]))
