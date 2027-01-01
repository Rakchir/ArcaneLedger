# Review scenarios

| Task | Expected result | Design risk |
|---|---|---|
| First open, close the offer, reopen | Details stay off. Guide can enable them later. Basic tooltip scores remain independent. | A dismiss action accidentally opts in or hides scores |
| Hover an expanded auction listing and trigger a key bound to /alc add | Compare receives the linked variant. Alt also works with Compare open. | Grouped listings may show representative gear |
| Add Evocator’s Blade and Aboriginal Rod of Intellect in either order | One row shows 29.60 + 2.40 = 32.00. Against 30.80 equipped, the gain is +1.20. Remove either hand separately. | The 2.40 component is mistaken for the upgrade |
| Add Acrobatic Staff of Magic | 36.40 wins by +5.60 versus equipped. It leads the pair by 4.40. | Confusing comparison baselines |
| Search, pin a weapon with /alc pin, change search and run Find upgrades | Pin persists. Other suggestions refresh. An empty result explains how to load listings or clear filters. | Empty list looks broken |
| Enter 1.5025 gold, zero and blank | Show 1g 50s 25c, owned and unknown respectively. Estimates use ~. Missing costs cannot fund a plan. | Unknown reads as free |
| Set a cap and filter by weapons | Budget picks recalculate. Reset filters preserves the cap. Run Find upgrades again to expand discovery. | Reset looks destructive |
| Browse Database and return | Actual spec stays unchanged. User can distinguish base and active weights. | Accidental profile change |

Run each critical path in English and Spanish, native and DaylightUI. Test long names and low UI scale. Prices, extras and budget are session data. Reload to confirm settings survive and session data clears. Record actual outcomes separately from expectations.
