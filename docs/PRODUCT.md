# What players can do
Arcane Ledger helps a player decide which gear to equip and which upgrades justify spending gold. The addon estimates weighted score changes. Only clicking AH starts a DaylightUI search. Native Browse waits for Enter. The addon never bids or buys.

| Surface | Shipped behavior | Where to verify |
|---|---|---|
| Compare | Four rows, class/spec selection, My class, editable weights, bag and worn gear, Alt, drag or hovered link. Compatible hands share a row and have separate remove controls. | Panel.lua, Items.lua, Upgrades.lua |
| Guide | Weights, auction instructions, commands, Shop and discovery guidance. Optional stat breakdown offered once per character. Closing leaves it off. Basic tooltip scores have an independent switch. | Panel.lua, Boot.lua |
| Database | Browse 28 base profiles across nine classes without switching active spec. Copy the research address. | Database.lua, Profiles.lua, Panel.lua |
| Shop | Up to eight extra items alongside four Compare rows, up to 16 items with pairs. Best gain, gain per gold, price entry, cap, filters, pins and paging. | Planner.lua |
| Auction House | Native Browse or optional DaylightUI Buy. Score, Upgrade and Up/Gold. A single listing’s effect can differ from a proposed purchase of two items. | Auction.lua, Daylight.lua |
| Scoring | Sum supported stat amounts multiplied by active weights. Level bands, talent adjustments and overrides can change effective weights. Procs and set bonuses are excluded. | Stats.lua, Weights.lua, Detection.lua |

## Interpretation
Gold can mark a winning eligible comparison or selected Shop purchases. Green and red changes need signs and labels. A missing price, no change, a locked item and an unreadable item are different states. Do not rank a wand against a staff. An unsupported effect is not evidence that an item is worthless.

Discovery uses loaded listings and a bounded pool of eight candidates per hand plus selected gear and pins. The budget plan optimizes shortlisted choices. It cannot promise the cheapest or best item on the entire market. The 0.20.1 cache reuses scores, refreshes prices and releases discovery data on auction close.

[Addon source](https://github.com/Rakchir/ArcaneLedger) · [Research](https://github.com/Rakchir/ArcaneLedger-DataBase)
