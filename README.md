# Arcane Ledger

Gear comparison and Auction House upgrades for WoW Forever. Version 0.21.1 beta, interface 16001.


Open Compare with /alc. Hover the exact Auction House listing until the tooltip appears, then tap Alt to add it without buying. Expand groups first.

Shop > AH beside each item searches DaylightUI Buy across categories. In native Browse press Enter after the name appears. Review filters, suffix and buyout. No bids or purchases. Each hand has a separate button.

Prices / Budget shows the total cap first. Leave it blank for no limit or enter 0 for owned gear only. For each item, blank means unknown and 0 means owned. Check the coin preview before Apply. Cancel discards edits.

Use Reports in the header to prepare feedback. Submission is manual.

[Research paper, calculations and data](https://github.com/Rakchir/ArcaneLedger-DataBase)

Copy the ArcaneLedger folder to Interface/AddOns. Open /alc to compare gear, /alc help for the guide and /alc db for the research link and base profiles.

This beta compares supported main-hand and off-hand arrangements, including two-handed swaps. Auction Score is per item. Upgrade and Up/Gold use the pair difference for weapons. The comparison panel shows individual scores and ranks weapon candidates by resulting pair total. Compare like slots. Treat proficiency, unique restrictions, weapon-specific talents and unusual dual-wield rules as live checks.

[English guide](ArcaneLedger/README.txt) · [Guía en español](ArcaneLedger/LEEME.txt) · [Test plan](ArcaneLedger/TESTING.txt)


## Upgrade discovery
Leave an equipment search open in DaylightUI Buy or standard Browse. Open `/alc shop` with no extras to check loaded results. Choose Best gain or Up/Gold and click Find upgrades to refresh. Find never sends searches, bids or purchases. The shortlist keeps up to eight extras alongside four comparison rows. Enable /alc details on and hover Compare or Shop entries for amount × active weight and points.

Bind `/alc pin` to a key to toggle the hovered item. Pins survive Find. Earlier automatic suggestions and their prices are replaced. Pin both items for a combination that would not improve individually. `/alc unpin` clears extras. Reload ends the session. Prices / Budget has a second page for items 9–16. The budget covers this shortlist, not the entire auction house. Verify group estimates, unique restrictions and variants. See Guide → Find.

## Gear shopping

Use the macro `/alc add` over an exact listing. Open `/alc shop` to rank selected equipment and compatible pairs by gain or gain per gold. The planner does not place orders. Prices are local to your session. Use **Prices / Budget** to enter decimal gold, 0 for owned gear or blank for unknown. A tilde marks a group estimate. Verify the exact buyout and proficiency requirements.

[Release notes](CHANGELOG.md) · [Research](https://rakchir.github.io/ArcaneLedger-DataBase/) · [Report an issue](https://github.com/Rakchir/ArcaneLedger/issues)

Open Guide > Shop for step-by-step instructions. Mix armor, rings, trinkets, weapons and wands. Blank budget highlights per-slot upgrades. Set a gold cap to maximize combined gain across selected rows with known prices. Ties favor lower spend.

Use /alc tips to check state, /alc tips on or off to change it, and /alc tiptest before and after hovering equipment.

Use Apply to save the budget until reload. Review all pages for gold picks. Run texlua tests/perf181.lua enUS from the repository root for offline planner benchmarks.

Shop shows change versus equipped gear and cost. Hover for totals and points per gold. Use /alc status for scan diagnostics.

## 0.21.0 beta

Compare highlights the highest eligible score. Shop highlights planned purchases under your cap. Use `/alc report` or Database → Report issue to draft feedback. Copy the URL and report separately, review for privacy and submit manually. Optional diagnostics start off.

## 0.20.1 controls
Stat details start off and are offered once per character when the panel opens. Use Guide or `/alc details on` and `/alc details off`. Basic tooltip scores remain independent.

Find checks compatible pairs among up to eight high-scoring candidates per hand plus pinned and Compare gear. Pin a weapon across searches. The shortlist can miss cheaper combinations. Filters narrow Shop by positive gains, budget and slot. Set the budget before using Within budget. Hover rows for purchase advice.

Reset filters clears the Shop filters and keeps your budget. Run Find upgrades again to search all loaded listings. Repeat weapon searches reuse scores and refresh prices.

## Feedback and development

[Report a bug, scoring discrepancy or suggestion](https://github.com/Rakchir/ArcaneLedger/issues/new/choose). Include the installed version and remove private information from screenshots.

[Product](docs/PRODUCT.md) · [Commands](docs/COMMANDS.md) · [Roadmap](docs/ROADMAP.md) · [Contributing](CONTRIBUTING.md) · [Design decisions](docs/design/DESIGN-DECISIONS.md) · [Testing](docs/testing/README.md)
