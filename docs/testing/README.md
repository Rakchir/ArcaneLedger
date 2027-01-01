# Verification
From the repository root with TeX Live's texlua on PATH, run `sh tests/run.sh`. This runs ten mocked suites in enUS, esES and esMX. A failure stops the run. The historical 46-check workspace run included additional external scripts.

Run `texlua tests/weapon201.lua` separately for 5,000 simulated weapon listings. Compare repeated medians on the same machine. These are CPU measurements in a mock environment. Check actual frame time and scrolling in game.

Use [the live plan](../../ArcaneLedger/TESTING.txt) and [capture checklist](CAPTURES.md). Record build, locale, UI scale and auction host. Check tooltip scores, paired hands, cached prices after refresh, filter reset and a fresh login.

## GitHub Actions
Arcane Ledger CI runs on pull requests targeting main and pushes to main. After merge, use Actions → Arcane Ledger CI → Run workflow for a manual check. Runs have read-only source access. The weapon benchmark checks execution and reports timings without imposing a machine-dependent speed threshold.

Open a successful run while signed in to GitHub. Use **Download Arcane Ledger for testing** in the job summary or the versioned ZIP in Artifacts within 14 days. Extract once into Interface/AddOns. Verify ArcaneLedger/ArcaneLedger.toc sits directly under AddOns. No release is published.

To reproduce locally, run the regression and benchmark commands above, then run `python3 tests/package.py` from the repository root. The packager expects a flat addon folder, one TOC and matching Lua filenames. Review the allowed files and interface number when adding assets or changing client builds.
