# Development and design coordination
Proposed milestones after 0.20.1. No later release is assumed approved or shipped.

| Milestone | Development | Design Studio | Exit evidence |
|---|---|---|---|
| 0.21.0 | Review profiles, restrictions, enchants, settings migration and both auction hosts | Review three directions, prioritize clarity fixes, hand off selected changes | Approved decision IDs, screenshots and reproducible scoring cases |
| 0.21.1 | Regression, localization, performance and packaging | Review implementation against mockups | No unresolved release blockers, comparable benchmarks |
| 0.99.0 RC1 | Clean install and upgrade tests, publish candidate only when authorized | Capture approved gallery and finalize project copy | Live sign-off with and without DaylightUI |
| 1.0.0 | Stable ZIP, release notes, GitHub and CurseForge preparation | Logo, gallery, accessibility review | Owner chooses license and approves publication |

## Every change
Design proposes → Rakchir selects → Development checks feasibility → implement and test → Design reviews live captures → Rakchir accepts or returns specific issues. Use design/HANDOFF.md in both directions. Development may fix internal defects independently. Return changes affecting visible behavior for review. Maintain the history in DESIGN-DECISIONS.md.

## Baseline for comparison
0.20.1 had 46 offline test executions including locale variants. One simulated 5,000-listing run measured 76.56 ms cold and 18.09 ms warm median weapon search CPU time. These are historical observations, not live frame times or acceptance thresholds. Compare on the same machine. The GitHub archive contains tests/weapon201.lua and the packaged suites. The wider offline harness used additional workspace scripts.

Future scope for separate review includes proc modeling, set bonuses, historical prices, loot recommendations, weight sharing and automation.
