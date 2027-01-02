"""Prepare release notes and check the selected WoW Forever version."""
import json
import os
from pathlib import Path
import re
import sys

tag = os.environ["TAG"]
mode = os.environ["MODE"]
version = os.getenv("VERSION_ID", "")
match = re.fullmatch(r"v(\d+\.\d+\.\d+)(?:-(beta|alpha|rc\d*)\d*)?", tag)
if not match or mode not in ("preview", "github", "curseforge"):
    sys.exit("Invalid tag or destination")
if not Path(f"dist/ArcaneLedger-{tag[1:]}.zip").is_file():
    sys.exit("Tag must match the packaged TOC version")
channel = match[2] or "release"
if channel.startswith("rc"):
    channel = "beta"
section = re.split(r"(?m)^# ", Path("CHANGELOG.md").read_text(), maxsplit=2)[1]
title, _, notes = section.partition("\n")
if title.split()[0] != match[1] or not notes.strip():
    sys.exit("Update the first changelog section")
Path("notes.md").write_text(notes.strip() + "\n")
if sys.argv[1:] == ["versions"]:
    versions = json.loads(Path("versions.json").read_text())
    candidates = {}
    for row in versions:
        name = row["name"]
        if re.search(r"forever|camelot|(?<![\d.])1\.60\.1(?!\d)", name + " " + row.get("slug", ""), re.I):
            candidates[str(int(row["id"]))] = name
    if not candidates:
        sys.exit("No matching Forever build. Check CurseForge version names before uploading.")
    with open(os.environ["GITHUB_STEP_SUMMARY"], "a") as out:
        print(f"\nProject 1929413 · {channel} · matching game versions", file=out)
        for key, name in candidates.items():
            print(f"- {key} — {name}", file=out)
    if mode == "curseforge":
        if version not in candidates:
            sys.exit("Choose a verified Forever version ID from preview")
        data = dict(gameVersions=[int(version)], releaseType=channel,
                    displayName="Arcane Ledger " + tag[1:], changelog=notes.strip(),
                    changelogType="markdown")
        Path("metadata.json").write_text(json.dumps(data))
