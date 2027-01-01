# Working together

1. Search existing issues first. Open a bug, scoring review or feature request. Include the exact build. Keep chat, account identifiers and unrelated player names out of attachments.
2. Triage by impact and reproducibility. Wednesday and Saturday research reviews and Monday feedback reviews produce briefs in ChatGPT. A maintainer brings approved work here. GitHub does not run those reviews itself.
3. Use a branch such as `fix/123-shop-price`. Link the issue in a pull request. Keep visual proposals and implementation separate when approval is pending.
4. Use [the handoff](docs/design/HANDOFF.md) between Design Studio and Development. Record accepted decisions in [the register](docs/design/DESIGN-DECISIONS.md). Share the branch and commit with each reviewer.
5. Follow [testing](docs/testing/README.md). Rakchir verifies behavior in game and approves merges and releases. Use [the release checklist](docs/RELEASE.md).

The next proposed work includes a player-reviewed report form, scoring checks for negative stats and bonus armor, and raid-profile validation. Until the form ships, use GitHub Issues directly.
