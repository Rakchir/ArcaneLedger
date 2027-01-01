"""Build a player-only archive from the checked manifest."""
from pathlib import Path
import re
from zipfile import ZipFile, ZIP_DEFLATED


def check(ok, message):
    if not ok:
        raise SystemExit(message)


root = Path("ArcaneLedger")
check(root.is_dir() and not root.is_symlink(), "Expected ArcaneLedger/ at repository root")
files = sorted(root.iterdir())
for path in files:
    check(path.is_file() and not path.is_symlink() and not path.name.startswith(".")
          and path.suffix in {".lua", ".txt", ".toc"}, f"Unexpected entry {path}")
toc = root / "ArcaneLedger.toc"
check(list(root.glob("*.toc")) == [toc], "Expected one ArcaneLedger.toc")
lines = toc.read_text(encoding="utf-8-sig").splitlines()
entries = [s.strip() for s in lines if s.strip() and not s.lstrip().startswith("#")]
check(sorted(entries) == sorted(p.name for p in root.glob("*.lua")) and entries,
      "TOC must list every Lua file exactly once with matching case")
check("## Interface: 16001" in lines, "Review interface compatibility")
versions = [s.partition(":")[2].strip() for s in lines if s.startswith("## Version:")]
check(len(versions) == 1, "Expected one version")
version = versions[0]
match = re.fullmatch(r"(\d+\.\d+\.\d+)(?:-[A-Za-z0-9.-]+)?", version)
check(match, "Invalid version")
for name in ("Boot.lua", "README.txt", "LEEME.txt"):
    check("Arcane Ledger " + match[1] in (root / name).read_text(encoding="utf-8"),
          f"Version mismatch in {name}")
target = Path("dist") / f"ArcaneLedger-{version}.zip"
target.parent.mkdir(exist_ok=True)
with ZipFile(target, "w", ZIP_DEFLATED) as archive:
    for path in files:
        archive.write(path, path.as_posix())
with ZipFile(target) as archive:
    check(archive.testzip() is None, "Archive CRC failure")
    check(archive.namelist() == [p.as_posix() for p in files], "Invalid ZIP layout")
    for path in files:
        check(archive.read(path.as_posix()) == path.read_bytes(), f"Mismatch in {path}")
print(f"Verified {target} with {len(files)} files")
