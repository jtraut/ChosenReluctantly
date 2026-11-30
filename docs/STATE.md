# Handoff State

> **Director: what's waiting on you is in `docs/OPEN_ITEMS.md`.**
> **History: closed slices are in `docs/ROADMAP.md` and `docs/CHANGELOG.md` (newest first). Code map: `docs/ARCHITECTURE.md`. Full STATE history before the 2026-11-12 trim: `git show dca0975:docs/STATE.md`.**

Last updated: 2026-11-30 (MER1 closed and tagged; UX1e next). Latest tag `playtest-2026-11-30-MER1`. STATE holds only what's live (CLAUDE.md "Cost controls").

## In progress
- **UX1e built, qa PASS (4a00bbb), playtester smoke ab140ed (no blocker; arena input confirmed; the pickable-merchant capture is done). The docs pass (tech-writer) is running.** The repo runs.

## Exact next step
1. The tech-writer docs pass for UX1e, then close and tag `playtest-2026-11-30-UX1e`.
2. The optional tools sitting (`safe to chain`). It covers Known issues: run-mode `--press` stalls after the first step; stale node ids in `capture_presets.json`; a new `ux1e_merchant_pickable` preset (`--run-seed=54 --run-node=30 --run-clear-after=1 --run-auto-choose=skip`, `-After 4.0`).
3. Then the meta design pass (ROADMAP order).

**Next role:** tech-writer (UX1e docs pass).

## Current baselines (BAL1 qa 434f492, 2026-11-29; MER1-B rows below supersede SIM1 and the medians)
- **After MER1-A (MER1-B, 72 runs):** SIM1 human Rogue 38, Wizard 32; off Rogue 63 (floor 62), Wizard 61 (floor 60). Relic medians `relic` 15.0 / 14.0, `safe` 5.0 / 5.0, `first` 8.5 / 9.0 (Rogue / Wizard). Leftover money (off): `relic` 24 / 24, `first` 419 / 431, `safe` 332 / 356. Map sweep 1001-4000 worst attempts 275 / 313 / 486. Map-on golden 3529191576.
- Suite 2975 in 223 suites measured (MER1 qa b9fc596; 20 min 4 s), plus qa's `mer1_qa_test` (2 cases) -> 2977 in 224 expected. Before: 2969 in 222 (BAL1 qa 434f492), 0 failures; a full run takes about 23-27 minutes, so run it in the background.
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
- UX1e (f5656b8, 52ed117, qa 4a00bbb): CHANGELOG with the old -> new strings (spend line, merchant hover, "Gold ring" -> "Bright ring"), the merchant's `#ffd23f` outline with no dimming, the greyed blocked removal price (new price mode "blocked"). Note that it reverses game-lead's MER1-C "Gold ring" call. README line ~99 quotes the old spend line; grep the README for "Gold ring". Test baseline 2980 in 225 (expected). Playtester smoke `docs/playtests/2026-11-30-ux1e-smoke.md` (ab140ed), including the pickable-merchant recipe.

## Known issues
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
- `tools/capture_presets.json` has stale node ids after MER1-A: `merchant_shop` and siblings use node 33 (the acts=1 merchant is 32, with `--acts=1`), and their descriptions still say "200 gold" / "Need N more gold"; `map_mid` now lands on a relic screen (room 7 is an elite); `event_screen` uses node 8, but seed 3's events are on 21 and 30. Working recipes are in MER1-C's hand-back (a361e76..04d1f16). Fold into the optional tools sitting.
- **Run-mode scripted input stalls (UX1e smoke ab140ed):** with `-Scenario "" --run-room=1`, only the first `--press` step logs; in the arena every step logs. The suspect is `ScriptedInput` across scene swaps. Until it's fixed, the playtester's input smoke is arena-only. Goes to the tools sitting.
- Next ux polish: the merchant hover repeats "room 9" ("Room 9 - Merchant: always in room 9"); the path highlight is close to the merchant's yellow (UX1e smoke).
- Re-run the reload soak whenever Main, Juice, Player or the autoloads change.

**D-numbers:** D21-D57 answered. Next free: D58. No eyes open (71 expired at MER1's close, default kept). Next eyes number: 72.

**Orchestration:** game-lead has the `Agent` tool. Restart with `claude --agent game-lead` and say "continue the pass". Run roles one at a time; each role commits only its own paths. A role that stops with a `Remaining:` list gets a fresh agent, never a resumed one.

## Open questions
All director-facing items are in `docs/OPEN_ITEMS.md`: the round 2 vision check and a timed run; under "Later, optional", class names and the research digest.
