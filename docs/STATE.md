# Handoff State

> **Director: what's waiting on you is in `docs/OPEN_ITEMS.md`.**
> **History: closed slices are in `docs/ROADMAP.md` and `docs/CHANGELOG.md` (newest first). Code map: `docs/ARCHITECTURE.md`. Full STATE history before the 2026-11-12 trim: `git show dca0975:docs/STATE.md`.**

Last updated: 2026-12-04 (META4 qa PASS, smoke no blocker; rename fix and docs pass next). STATE holds only what's live (CLAUDE.md "Cost controls").

## In progress
- **META4, the Wizard and Fire trees plus HQ buy feedback** (brief in ROADMAP, 2026-12-04). Three sittings: 4a (gameplay-dev, Wizard tree), 4b (fresh gameplay-dev, Fire tree), 4c (ux, buy flash and S3 notes). 4a (ba0c101), 4b (2e28586) and 4c (ffdba71, 7d7726c) built; qa FAIL 869cb64 (D1); fixed d52ac0f; qa PASS 37832cf; smoke 00228a0 no blocker; a micro rename fix (duplicate "Standing Desk") then the docs pass. Was: (1) gameplay-dev adds `"target": "self"` to `th_n_stack`'s `apply_status` in data/trees/wizard.json, renames the tree nodes Hot Desking (`cb_n_dur`) and Office Hours (`wd2`), extends the name-clash test to cards; (2) re-run meta4_qa, meta4a_wizard_tree, meta4b_fire_tree, meta4c_ux, tl5_presets; (3) qa flips to PASS. The repo runs.

## Exact next step
1. **ux-designer: META4c** (brief items 1-7, including renaming the Fire notable "Hot Streak").
2. Then ux-designer for META4c, then qa, playtester smoke, docs pass, close, tag `playtest-YYYY-MM-DD-META4`.
3. Rogue tree tuning waits on the director's play (`needs your play first`). META5 (Company Benefits) comes after META4.

**Next role:** gameplay-dev (rename), then tech-writer.

## Current baselines (BAL1 qa 434f492, 2026-11-29; MER1-B rows below supersede SIM1 and the medians)
- **After MER1-A (MER1-B, 72 runs):** SIM1 human Rogue 38, Wizard 32; off Rogue 63 (floor 62), Wizard 61 (floor 60). Relic medians `relic` 15.0 / 14.0, `safe` 5.0 / 5.0, `first` 8.5 / 9.0 (Rogue / Wizard). Leftover money (off): `relic` 24 / 24, `first` 419 / 431, `safe` 332 / 356. Map sweep 1001-4000 worst attempts 275 / 313 / 486. Map-on golden 3529191576.
- **Suite after META3c (qa 302462c): 3223, 0 failures, 20 min 40 s; about 3231 with `meta3c_qa_test` and the D1 tests, not re-measured.** Suite after META3 (qa 31d5fee): 3199 in 240, 0 failures, about 20 min 30 s; 3204 in 241 with `meta3_qa_test` (the skip removed in 6b3bf20).** Suite after META2b (qa 9b6a6e7): 3135 in 238 measured, 0 failures, 20 min 58 s.** Suite after META2a (qa 84b8dd2): 3078 in 234 measured, 0 failures, 19 min 32 s; 3102 in 235 with `meta2a_qa_test`, all green after c019eae.** Suite after META1b (qa 5336446): 3034 in 230 measured, 0 failures, 19 min 21 s; 3035 in 231 with `meta1b_qa_test`.** Older: suite 3014 in 228 suites measured (META1 qa 00f9f36, about 21 min; 1 stale failure, since fixed), plus `meta1_qa_test` (3) and 4 `meta1_ux_test` cases (86a690a) -> 3021 in 229 expected; TL6 adds 3 (tl5_presets 5 -> 8) -> **3024 in 229** expected, not re-measured. Before: 2969 in 222 (BAL1 qa 434f492), 0 failures; a full run takes about 23-27 minutes, so run it in the background.
- Hashes 3172486861 / 916264160 / **2427461800** / 3476063471. The `-Plan` hash was 1317880580; BAL1-C's `attack_damage` retune changed it (71f1a95).
- **SIM1 after BAL1-C** (72 runs): human Rogue 41 (ceiling 42), Wizard 35 (ceiling 40); off Rogue 65 (floor 62, margin 3), Wizard 67 (floor 60). Relic medians are unchanged (`relic` 14.0, `safe` 5.0). The boss-room rows are unchanged by C: W-D 112%, Kindling 92.5% / 68.3% human and 97% / 71.8% off. Run length rose under 3% (elite rooms +8-13%). Loss rooms after C: human Rogue 31 (act 1/2/3: 3 / 16 / 12; 17 in elites); human Wizard 37 (7 / 20 / 10; it was 3 in act 1 at A1, because the +5% damage reaches act 1).
- Formulated at 72 runs (BAL1-A2 923b625; seeds 1/13/25/37/49/61): human Rogue 45, Wizard 44; off 72, 68. The old 36-run rows (seeds 1/13/25) reproduce 22 / 25 / 36 / 34.
- **SIM1 `-Route first` at 72 runs (BAL1-A1 5b445bf..622e52c, seeds 1/13/25/37/49/61):** human Rogue 48/72 (ceiling 42, over by 6), Wizard 44/72 (ceiling 40, over by 4); off 67/72 and 67/72 (floors 62 / 60). Gate at 72 runs: MAP.md §11.4. Attribution for the human Rogue: max HP relics removed 44, zeroed 48, as built 48, so the trip isn't HP1's doing. Seeds 1/13/25 alone still reproduce 25 / 19 / 34 / 34 of 36. SIM1's human preset presses slots at random (no PlanPolicy).
- Fingerprint 0.79 with relics, 0.45 without (Rogue). W-B vs W-A 0.71 with relics; W-B parity 79%, removal pain +22% to +28%. W-D informational (D54 = A). Boss parity 92% / 109% / 106%.
- Relic medians, A2 at 72 runs (off): `relic` 14.0 for both classes, and `safe` 5.0. Both sit on the lower edge of their MAP.md §4.5 bands, so there's zero margin. Exactly 2 boss relics. Map generator worst attempts per act over seeds 1001-4000: 421 / 341 / 751 of 2000.
- Boss-room form (A2 ffc15f6): Controlled Burn 30.0 s with no relics (70.6%) and 27.2 s with relics (64%, against the relic-free standard's 42.5). W-B 78% / 70.6%. W-D 112%. Human Kindling 92% with no relics and 68.3% with relics; off 71.5%. W-B removal pain is +30-34% with no relics and +21-23% with relics. W-D vs W-A fingerprint is 0.77.
- Request for Quotation's shop share by act 1/2/3, after BAL1-B: 35 / 42 / 38% (it was 70 / 13 / 10%). Liquidate Assets and As Per the Attached Document are now each 35-42% in every act. Relic medians after B: `relic` 14.0, `safe` 5.0, `first` 8.5 / 9.0. Human SIM1 after B: Rogue 46/72, Wizard 44/72. No bot rerolls. Median leftover gold, Rogue/Wizard, off bot: `first` 628/606, `safe` 402/378, `relic` 301/334 (the merchant is visited in 94% of `relic` runs).
- Late shares for a Bleed Rogue: Bleed 12.5%, Fire 22.8%, Burn 10.0%. Relic Burn share 21.1% (4 of 19). Thesis Wizard late Fire share about 26%.

## Pending for the next docs pass
- Nothing yet. (tech-writer note: `docs/ARCHITECTURE.md` is 449 lines, over its ~400 target; trim in a later pass.)

## Known issues
- META3 qa nits (31d5fee, non-blocking): N1 the game-over Try again and HQ buttons overlap the card hand at 1152x648 (older than META3); N2 the TL5 guard treats a `screen` key as typed, so a preset with `--run-room=N` and `screen` would skip the node check; N4 `seed_hq_scratch.ps1 -Dir` overwrites the profile and loadouts in any folder it's given. N3 is in META3c.
- The Bleed notables and keystones in a real windowed run were not seen live (META3 and META3c smoke proved max HP and the log line only).
- **Next HQ ux polish (META4 smoke 00228a0, S3):** keystone hexagons show no cost, and Fire's second keystone label sits between two hexagons; after a buy the side panel shows the entry node, not the bought one; the pulse timing (0.35 s / 0.5 s) was only seen as a frozen frame; the full focus walk and a controller are untested. META3c's S3 notes were done in META4c.
- **Charge and Burn stacks weren't visible in the META4 smoke's scripted Wizard fight** (S2), so the tree's build feel is unjudged; check the stack labels on a live fight, and add a capture or log of status stacks for the playtester (tooling gap, with a `--passives=` capture preset).
- **Tree tuning flags for the director's first tree play (META4 qa N1, N2):** Charge has no `hard_cap` (21 stacks with the tree, 26 with Reading List; a full Thesis Defense is about 267); Spontaneous Combustion plus a Burn tick relic reaches about 50-60 Burn DPS per enemy at 10 stacks for -10% direct damage.
- `capture_screenshot.ps1 -Extra` with several space-separated flags passes them as one argument (META3c smoke N4); pass them comma-separated or as separate quoted strings.
- `data/run.json` has two `lower_is_better` lists, `ui.hq` (with `attack_cooldown.`) and `ui.event` (without). Unify them next time either is touched.
- **The game closed on its own during the director's run (2026-11-20, about 21:44), while gameplay-dev's SIM2a-3 sims ran from the same working tree.** Cause unknown; the evidence rotated out. TL3a (293572a) stops tools writing to `user://logs`, so a future game log survives. The shared `.godot` import cache suspect remains: the director plays from a separate worktree of the tag (`git worktree add ../cr-play <tag>`) or while no agent runs.
- Next ux polish: a "now +N" readout for Performance Review (HP1).
- In `docs/playtests/img/ux1b/crowd-1152x648_0.png` an enemy overlaps the top edge of the bottom-right card strip (camera framing or card layering). Not fixed in UX1b; a later ux polish item.
- **Thin margins after MER1-B:** off Rogue and off Wizard are each 1 above their floor (63 / 61), and the `safe` relic median sits on its lower edge. Any shared change that makes runs harder has to check the off rows. The off Wizard fell 67 -> 61 from the merchant move alone (about 1.6 SD).
- **Older, after BAL1-C:** off Rogue 3 above its floor, human Rogue 1 under its ceiling, and both relic medians on their lower edges. The human Wizard fell 44 -> 35 on a shared change that moved the Rogue only 5; it's unexplained, but within §11.4. Also: Wizard `relic` median 14.0, W-B removal pain +22% to +28%.
- Wall-clock test waits remain in `attack_meter_test.gd:79`, `player_attack_test.gd:86`, `slice1_qa_test.gd:69` and `slice4_qa_test.gd:320`.
- An old git stash (`stash@{0}`, from 85cd564) is still in the repo; the director decides whether to drop it.
- ScreenshotCapture restarts its clock on a scene swap, so `map_beat_skip`'s 2.0 s shot fires about 2 s after the swap (TL4 note; not a blocker).
- Watch mode at `-Scale 4`: `_process`-driven systems (spawner, statuses, boss) still step once per rendered frame. That costs 1-2 `src` sittings, only if the numbers ever call for it (TL4).
- TL4 qa nits (f072262, non-blocking): the watch restore tests only grep the source (a try/finally or save-and-restore of the originals would be sturdier); parallel watched runs share `user://run_save.json` and log a warning, which can make a won batch exit 1 (run watched runs one at a time); `tools/run_tests.ps1` isn't job-guarded.
- UX1c smoke (76be1c5), minor: the ready and cooling card plates are now close in tone, so cooling reads only through dimmed text and the bar (a stronger cooling cue if players miss it); a live check of a Wizard hit right after its violet Heavy; a 7-pile bar tower under the status text near the top of the screen in a real fight; `ux1c_hit` captures can't time the 0.15 s flash (a capture hook to hold it).
- Next ux polish: the merchant hover repeats "room 9" ("Room 9 - Merchant: always in room 9"); the path highlight is close to the merchant's yellow (UX1e smoke).
- After a new `class_name` file, captures need `godot --headless --path . --import --quit` first, or they hit a parse error (META1 ux).
- `meta1_test.test_a_named_scratch_profile_earns_into_that_file_only` reads the director's real `user://profile.json` (read-only). The fix is in META1b's brief.
- A run saved before META1 and resumed at a boss start has no paid marker, so it can pay once. One-time and harmless (META1 qa).
- TL6 qa nits (non-blocking): `capture_screenshot.ps1`'s comment says an overridden `-Extra` flag "keeps its place", but it moves to the end; the preset guard caps `unchecked_reason` presets at 8 by design (raise it deliberately). `run_tests.ps1` still isn't job-guarded. The `<t>:enter` step was not added.
- META1b qa nits (5336446, non-blocking): the act screen's severance line counts the whole run, so at act 3 it shows act 1's elites again as "+N" (fix: show this act's elites only, in the next ux sitting that touches the act screen, META3 at the latest; the smoke check fe156c9 agrees, and adds: say "+N shares" on the end rows too, not a bare "+3"); a resumed pre-META1b save shows severance it never paid (dev-only); with an invalid `meta.json` an elite's marker is written but pays 0.
- **Shipped buff cards stack on a same-card re-cast within their duration** (qa 9b6a6e7, item 5). Utility buffs last 6-8 s against a 4 s cooldown: `rogue_warm_up`, `rogue_brawl_clause`, `wizard_tenure`, `fire_kindling`, `fire_hot_head`, `rogue_not_my_problem`, `neutral_deep_sigh`, `rogue_bad_influence`, `rogue_hemorrhage_clause`, `wizard_borrowed_focus`, `wizard_footwork_allegedly`, `curse_mandatory_training`. Also the relic `action_item` (unbounded across Payoff casts). It needs the same card back inside its duration (duplicates or a small slot pool), so it's rare in play. Warm Up, Brawl Clause and Tenure could reach the 0.05 s floor, like D1, and a stacked curse penalty looks accidental. A later data-only fix adds `refresh: true` to these cards; it changes card behaviour, so it's checked against the SIM rows. Not scheduled yet.
- **The wave sim, the bot and watch mode ignore `--passives`,** so SIM can't measure trees yet. That's for META6 (playtester b300a72). The `--passives` refusal exits 2 in the game, but the run wrapper reports 1.
- `src/combat/EffectTemplates.gd`'s header comment doesn't list the `buff` `refresh` option (tech-writer 47e9944). Next time gameplay-dev touches the file.
- Re-run the reload soak whenever Main, Juice, Player or the autoloads change.

**D-numbers:** D21-D60 answered. Next free: D61. Eyes 73 expired at META3's close (default kept); eyes 74 expired at META3c's close (defaults kept and built). No eyes open. Next eyes number: 75.

**Orchestration:** game-lead has the `Agent` tool. Restart with `claude --agent game-lead` and say "continue the pass". Run roles one at a time; each role commits only its own paths. A role that stops with a `Remaining:` list gets a fresh agent, never a resumed one.

## Open questions
All director-facing items are in `docs/OPEN_ITEMS.md`: no eyes open; the round 2 vision check and a timed run; under "Later, optional", class names and the research digest.
