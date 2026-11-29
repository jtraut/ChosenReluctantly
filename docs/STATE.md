# Handoff State

> **Director: what's waiting on you is in `docs/OPEN_ITEMS.md`.**
> **History: closed slices are in `docs/ROADMAP.md` and `docs/CHANGELOG.md` (newest first). Code map: `docs/ARCHITECTURE.md`. Full STATE history before the 2026-11-12 trim: `git show dca0975:docs/STATE.md`.**

Last updated: 2026-11-28 (BAL1-A cut off and split into A1/A2). Latest tag `playtest-2026-11-23-M4b`. STATE holds only what's live (CLAUDE.md "Cost controls").

## In progress
- **BAL1-C landed the numbers but stopped with a `Remaining:` list (last commit 71f1a95; changes bd57e85, c347780, 71f1a95).** Remaining:
  1. The Battlemage §2 rows after the change, plus the same deck before (data of 3875197, or stash `data/enemies.json` and `data/run.json`). Form: README "BD3b archetype gates", W-D: `-Plan -NoMap -StartRoom 10 -Acts 1 -Seed 1 -Runs 12 -Class wizard -Deck wizard-ward-battlemage`.
  2. Kindling parity with and without relics, after the change: the boss-room form, with the canonical relic set.
  3. Optional: the loss-room histogram for the four SIM1 rows (`logs/bal1a/c-dmg5-*.txt`, `mine.py`).
- **BAL1-D closes early:** C's shared change took the human Wizard to 35/72, under its ceiling of 40. D only confirms it.
- The repo runs. After pulling, run `godot --headless --path . --import` once. The director's play build is still `playtest-2026-11-23-M4b`.

## Exact next step
1. **A fresh gameplay-dev runs C's Remaining list** (measurement only), plus one extra: the median sim seconds per run before and after C, because elite HP went up by 25%.
2. Then qa: one BAL1 pass (full suite, SIM1 at 72 runs, gates). No smoke check unless something changed on screen. Then the docs pass and the tag `playtest-YYYY-MM-DD-BAL1` (it carries UX1d).
3. D57 (gold) is with the director. It doesn't block BAL1.
4. There is also an optional tools sitting (`safe to chain`): the TL4 qa nits, the hit-flash capture hook, retiring `map_beat_skip` and fixing the `map_mini_boss` preset description. Small tooling gaps from A2: Severance chain depth, a bot reroll policy, and status damage credited to the relic that applied it.

**Next role:** gameplay-dev (C's Remaining list).

## Current baselines (SIM2a-4 qa f6c9db1, 2026-11-21; suite from TL4 qa f072262)
- Suite 2966 in 221 suites measured (UX1d qa 1c2bee7), 0 failures; a full run takes about 23-27 minutes, so run it in the background.
- Hashes 3172486861 / 916264160 / **2427461800** / 3476063471. The `-Plan` hash was 1317880580; BAL1-C's `attack_damage` retune changed it (71f1a95).
- **SIM1 after BAL1-C** (72 runs): human Rogue 41 (ceiling 42), Wizard 35 (ceiling 40); off Rogue 65 (floor 62, margin 3), Wizard 67 (floor 60). Relic medians are unchanged (`relic` 14.0, `safe` 5.0).
- Formulated at 72 runs (BAL1-A2 923b625; seeds 1/13/25/37/49/61): human Rogue 45, Wizard 44; off 72, 68. The old 36-run rows (seeds 1/13/25) reproduce 22 / 25 / 36 / 34.
- **SIM1 `-Route first` at 72 runs (BAL1-A1 5b445bf..622e52c, seeds 1/13/25/37/49/61):** human Rogue 48/72 (ceiling 42, over by 6), Wizard 44/72 (ceiling 40, over by 4); off 67/72 and 67/72 (floors 62 / 60). Gate at 72 runs: MAP.md §11.4. Attribution for the human Rogue: max HP relics removed 44, zeroed 48, as built 48, so the trip isn't HP1's doing. Seeds 1/13/25 alone still reproduce 25 / 19 / 34 / 34 of 36. SIM1's human preset presses slots at random (no PlanPolicy).
- Fingerprint 0.79 with relics, 0.45 without (Rogue). W-B vs W-A 0.71 with relics; W-B parity 79%, removal pain +22% to +28%. W-D informational (D54 = A). Boss parity 92% / 109% / 106%.
- Relic medians, A2 at 72 runs (off): `relic` 14.0 for both classes, and `safe` 5.0. Both sit on the lower edge of their MAP.md §4.5 bands, so there's zero margin. Exactly 2 boss relics. Map generator worst attempts per act over seeds 1001-4000: 421 / 341 / 751 of 2000.
- Boss-room form (A2 ffc15f6): Controlled Burn 30.0 s with no relics (70.6%) and 27.2 s with relics (64%, against the relic-free standard's 42.5). W-B 78% / 70.6%. W-D 112%. Human Kindling 92% with no relics and 68.3% with relics; off 71.5%. W-B removal pain is +30-34% with no relics and +21-23% with relics. W-D vs W-A fingerprint is 0.77.
- Request for Quotation's shop share by act 1/2/3, after BAL1-B: 35 / 42 / 38% (it was 70 / 13 / 10%). Liquidate Assets and As Per the Attached Document are now each 35-42% in every act. Relic medians after B: `relic` 14.0, `safe` 5.0, `first` 8.5 / 9.0. Human SIM1 after B: Rogue 46/72, Wizard 44/72. No bot rerolls. Median leftover gold, Rogue/Wizard, off bot: `first` 628/606, `safe` 402/378, `relic` 301/334 (the merchant is visited in 94% of `relic` runs).
- Late shares for a Bleed Rogue: Bleed 12.5%, Fire 22.8%, Burn 10.0%. Relic Burn share 21.1% (4 of 19). Thesis Wizard late Fire share about 26%.

## Pending for the next docs pass
- [Director decision] D56 = A (2026-11-28): no Battlemage rework; the deck stays as it plays, and the spellblade design becomes the Battlemage subclass in M4. BD3c dropped. Recorded in GDD §4a/§5/§6, BUILD_DEPTH W-D and ROADMAP. RESOLVED: D56 with the answer (text in OPEN_ITEMS at 871685c).
- README's older "Last verification" section still shows UX1c-era figures, and its SIM1 baselines are the 36-run ones. Refresh both at BAL1's pass (72-run rows: STATE baselines).
- BAL1-C (bd57e85..71f1a95). `attack_damage`: melee_chaser 5.0 -> 5.25, ranged_shooter 4.0 -> 4.25, fire_resistant_golem 9.0 -> 9.5. `tiers.elite.hp_multiplier` 2.0 -> 2.5. The `-Plan` hash is now 2427461800, which goes in README's Wave sim line.
- BAL1-B (918f2c4, f7d6b03): the `tiers.boss` stat fields are deleted, and ARCHITECTURE or README may still list them. Request for Quotation moved from tier 1 to tier 2, price 80 -> 120, with the shop shares above.
- BAL1-A2 (923b625..ffc15f6): its baselines go in the README's formulated table and fingerprint paragraph. Items dropped from BAL1, and parity with relics is no longer a target (DECISIONS "BAL1-A2 triage").
- Process change for the CHANGELOG: the SIM1 gate now runs at 72 runs a row at the same rates (MAP.md §11.4; DECISIONS "SIM1 gate at 72 runs").
- Process change for the CHANGELOG: BAL1-A split into A1 (SIM1 rows, attribution) and A2 (baselines, ranked list) after a cutoff (DECISIONS "BAL1-A split").
- Process change for the CHANGELOG: BAL1 re-briefed as four `safe to chain` sittings (DECISIONS "BAL1 brief"); old eyes 61 re-asked as eyes 71.

## Known issues
- **The game closed on its own during the director's run (2026-11-20, about 21:44), while gameplay-dev's SIM2a-3 sims ran from the same working tree.** Cause unknown; the evidence rotated out. TL3a (293572a) stops tools writing to `user://logs`, so a future game log survives. The shared `.godot` import cache suspect remains: the director plays from a separate worktree of the tag (`git worktree add ../cr-play <tag>`) or while no agent runs.
- Next ux polish: a "now +N" readout for Performance Review (HP1).
- In `docs/playtests/img/ux1b/crowd-1152x648_0.png` an enemy overlaps the top edge of the bottom-right card strip (camera framing or card layering). Not fixed in UX1b; a later ux polish item.
- **Thin margins after BAL1-C:** off Rogue 3 above its floor, human Rogue 1 under its ceiling, and both relic medians on their lower edges. The human Wizard fell 44 -> 35 on a shared change that moved the Rogue only 5; it's unexplained, but within §11.4. Also: Wizard `relic` median 14.0, W-B removal pain +22% to +28%.
- Wall-clock test waits remain in `attack_meter_test.gd:79`, `player_attack_test.gd:86`, `slice1_qa_test.gd:69` and `slice4_qa_test.gd:320`.
- An old git stash (`stash@{0}`, from 85cd564) is still in the repo; the director decides whether to drop it.
- ScreenshotCapture restarts its clock on a scene swap, so `map_beat_skip`'s 2.0 s shot fires about 2 s after the swap (TL4 note; not a blocker).
- Watch mode at `-Scale 4`: `_process`-driven systems (spawner, statuses, boss) still step once per rendered frame. That costs 1-2 `src` sittings, only if the numbers ever call for it (TL4).
- TL4 qa nits (f072262, non-blocking): the watch restore tests only grep the source (a try/finally or save-and-restore of the originals would be sturdier); parallel watched runs share `user://run_save.json` and log a warning, which can make a won batch exit 1 (run watched runs one at a time); `tools/run_tests.ps1` isn't job-guarded.
- UX1c smoke (76be1c5), minor: the ready and cooling card plates are now close in tone, so cooling reads only through dimmed text and the bar (a stronger cooling cue if players miss it); a live check of a Wizard hit right after its violet Heavy; a 7-pile bar tower under the status text near the top of the screen in a real fight; `ux1c_hit` captures can't time the 0.15 s flash (a capture hook to hold it).
- Re-run the reload soak whenever Main, Juice, Player or the autoloads change.

**D-numbers:** D21-D56 answered; D57 open (gold sink). Next free: D58. Eyes 71 open (BAL1 brief; expires at the close of the slice after BAL1). Next eyes number: 72.

**Orchestration:** game-lead has the `Agent` tool. Restart with `claude --agent game-lead` and say "continue the pass". Run roles one at a time; each role commits only its own paths. A role that stops with a `Remaining:` list gets a fresh agent, never a resumed one.

## Open questions
All director-facing items are in `docs/OPEN_ITEMS.md`: D57, eyes 71; the round 2 vision check and a timed run; under "Later, optional", class names and the research digest.
