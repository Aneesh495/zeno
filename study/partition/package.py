"""Deterministic source-only package for isolated finite partition mathematics."""
from pathlib import Path
import sys
from zipfile import ZipFile, ZipInfo, ZIP_STORED

ROOT = Path(__file__).resolve().parent
FILES = (
    "PartitionCertificate.hx",
    "PartitionLattice.hx",
    "PartitionLatticeProof.hx",
    "PartitionStudyMain.hx",
    "README.md",
    "package.py",
)

def main():
    if len(sys.argv) != 2:
        raise SystemExit("usage: python3 package.py output.zip")
    with ZipFile(sys.argv[1], "w", compression=ZIP_STORED) as archive:
        for name in sorted(FILES):
            info = ZipInfo(name, (1980, 1, 1, 0, 0, 0))
            info.create_system = 3
            info.external_attr = 0o100644 << 16
            archive.writestr(info, (ROOT / name).read_bytes())

if __name__ == "__main__":
    main()
