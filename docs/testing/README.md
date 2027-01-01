# Verification
From the repository root with TeX Live's texlua on PATH, run `sh tests/run.sh`. This runs ten mocked suites in enUS, esES and esMX. A failure stops the run. The historical 46-check workspace run included additional external scripts.

Run `texlua tests/weapon201.lua` separately for 5,000 simulated weapon listings. Compare repeated medians on the same machine. These are CPU measurements in a mock environment. Check actual frame time and scrolling in game.

Use [the live plan](../../ArcaneLedger/TESTING.txt) and [capture checklist](CAPTURES.md). Record build, locale, UI scale and auction host. Check tooltip scores, paired hands, cached prices after refresh, filter reset and a fresh login.
