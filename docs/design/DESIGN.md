# Design constraints and review criteria
## Existing geometry
Panel.lua builds a 502 × 570 frame in WoW UI units. Header height 27, four right tabs 44 × 46, four comparison rows 468 × 70, standard item icon 42 square, paired icon 24 square, buttons 24 high. First-use offer 418 × 154. Planner.lua uses 468 × 49 rows. Screen pixels vary with UI scale. Preserve room for the side tabs and the bag picker on the left.

## Visual language
Keep the Classic frame, dark warm surfaces, bronze edging, restrained gold headings and red controls. The underlying panel fill is approximately #100F0E at 98% opacity, header #30281E before textures. Use native fonts and textures where feasible. Keep item quality colors on names. Add readable signed numbers and status words alongside color. Keep prices aligned. Reserve decorative accents for branding and frame edges. Preserve native Browse and DaylightUI styling independently.

## Guardrails
Show the buying recommendation, change against equipped gear and cost before extra metrics. Use hover for secondary detail. Preserve independent Tips and Details settings. Provide a useful next action for unavailable data. Test “Dentro del tope”, “Todas las ranuras” and “Quitar filtros” alongside long item names. Keep English, esES and esMX instructions in sync.

Use reusable frames and event-driven updates. Avoid per-frame scans, repeated tooltip parsing and full list rebuilding on hover. Specify texture sizes, anchors, truncation, hit areas and hover behavior for engineering. Record any proposed change to dimensions with a reason and test at 1366 × 768 and 1920 × 1080.

## D08 · live follow-up to D07
See [design review #7](https://github.com/Rakchir/ArcaneLedger/issues/7). The 44-unit seal extends six units below the header. Keep its noninteractive frame above content (+34 vs +30) and below the full-screen weight editor (+35). Reserve the header right side for Reports and close. The first-use card is now 418 × 204 to fit Alt guidance above the optional setting. Price rows occupy y149–448, eight per page. Check both hands, budget paging, focus, long coin values and language clipping in both hosts before approval.
