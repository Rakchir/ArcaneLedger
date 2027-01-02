"""Prepare release notes and check the selected WoW Forever version."""
import json
import os
from pathlib import Path
import re
import sys

tag = os.environ["TAG"]
mode = os.environ["MODE"]
version = 17053
client = "1.60.1"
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
    matches = [row["id"] for row in versions if row["name"] == client]
    if matches != [version] or sum(row["id"] == version for row in versions) != 1:
        sys.exit("Expected exactly one CurseForge mapping for 1.60.1 to 17053. Review the client version before publishing.")
    with open(os.environ["GITHUB_STEP_SUMMARY"], "a") as out:
        print(f"\nProject 1929413 · {channel} · WoW Forever {client} · verified ID {version}", file=out)
    if mode == "curseforge":
        data = dict(gameVersions=[version], releaseType=channel,
                    displayName="Arcane Ledger " + tag[1:], changelog=notes.strip(),
                    changelogType="markdown")
        Path("metadata.json").write_text(json.dumps(data))
