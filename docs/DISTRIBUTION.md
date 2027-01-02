# Owner release procedure

Only Rakchir runs Arcane Ledger distribution on main. Merging, pushing tags and opening pull requests do not publish anything. Use the exact TOC version prefixed by v. Confirm the live-tested commit before each run.

1. Run preview. It checks the build and reads CurseForge game versions using the GitHub Actions secret CF_API_KEY. It does not upload a file or prove project write access.
2. Check the run summary, changelog, current build and project 1929413. Preview and upload automatically verify WoW Forever 1.60.1 against ID 17053. If the mapping changes, review tests/distribution.py before retrying. Never enter the token in a workflow input.
3. Choose github to create a new release and tag. Beta, alpha and RC builds are prereleases. Existing tags are refused.
4. Independently choose curseforge to submit that build for moderation. Skip if already submitted. Check the dashboard after network errors before starting a fresh run. RC maps to beta. Unsuffixed versions are stable.

Only run the destinations you intend to publish. Keep public notes clean and bump the version for changed builds.
