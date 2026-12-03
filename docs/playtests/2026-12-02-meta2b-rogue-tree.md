# Playtest: META2b, the Rogue passive tree (2026-12-02)

## Build and setup
- Commit under test: ff5a6e1 (qa PASS 9b6a6e7). Godot 4.7.2, Windows.
- **I did not play by hand.** Everything below is from the human-like bot (`-BotPreset human`, `-Plan`, `-Route first`, full 3-act runs, `-Scale 4`, so these runs are not seed-repeatable) plus a read of the data. Bot results say whether a build works and what it does to damage sources. They do not say whether it feels good in the hand. Feel claims are labelled "theory".
- **Tooling gap (important):** the bot and watch tools ignore `--passives`. `tools/wave_sim.gd` parses its own `--sim-*` args, and the arena path does not go through `RunSession`. The arena runs with `--passives` gave identical state hashes to no passives, so I discarded them. I wrote a two-file shim in `tools/` (untracked, not in my commit): `wave_sim_passives.gd`, `WaveSimPassives.tscn` and `run_wave_sim_passives.ps1`. It sets `RunSession.start_passives` and then runs the normal wave sim. I confirmed it applies: max HP went 30 to 34 (sv1 and sv_hp, +4), and the damage-by-source mix moved. **Proposal for gameplay-dev:** add `--passives` to `wave_sim.gd` and `-Passives` to `run_wave_sim.ps1`, so SIM and playtests can measure trees. This is the same pass-through the shim does.
- Never touched `user://profile.json`. Passives are a debug flag and the sims run headless or on scratch state.
- Runs (all rogue, seed 3, won all three acts):
  1. Baseline: `rogue-bleed-out` deck, no passives.
  2. Capped Bleed: the same deck plus the sample allocation (310 of 336 shares).
  3. Grudge baseline: `rogue-grudge-brawler` deck, no passives.
  4. Grudge keystone: `gb1+gb2+gb3+gb_heavy+gb_n_heavy+gb_k+sv1+sv2+sv3+sv_armor+sv_n_armor+hr1+hr2+hr3+hr_hit` (legal, no budget rule on the debug flag; 270 shares).
  5. Illegal check: `gb_heavy+gb_light` exits nonzero and names the rule: "choice_group: 'gb_heavy' and 'gb_light' are both in the group 'fork_grudge_brawler'; choose one". (The wrapper reports exit 1 because it re-wraps the engine error. The message is right.)
- One seed per build is an anecdote, not a measurement.

## Smoke check result
Pass. No script errors or warnings in any run. Runs reached the end screen. Max HP is correct with the tree (34). A crowded fight shows normally with HUD, floor, damage numbers and card slots (`img/meta2b/bleed-crowded-fight.png`). Other screenshots: `bleed-map.png`, `bleed-reward.png`, `bleed-boss.png`, `bleed-end.png`. Not checked by hand: real keyboard and mouse input.

## What the bot data says

| Run | Result | Fight time (sim s, fights only) | Damage taken | Damage mix |
|---|---|---|---|---|
| Bleed baseline | won | 456 | 328 | aoe 28%, bleed 24%, light 17%, single 15%, heavy 10% |
| Bleed + tree | won | 442 | 235 | bleed 32% (1368 to 1805), aoe 30%, single 14%, light 12% (967 to 676), heavy 5% (571 to 297) |
| Grudge baseline | won | 495 | 279 | aoe 31%, light 20%, single 15%, bleed 13%, heavy 7% |
| Grudge + keystone | won | 465 | 147 | aoe 29%, light 22% (1135 to 1259), single 16%, burn 12%, heavy 5% (393 to 289) |

Total damage is about the same in all four, around 5,500 to 5,700. Fight time is not a human clock. A human run, with map, reward, merchant and rest decisions, is a separate estimate that I did not measure here. The tree does not change run length meaningfully (456 to 442 s).

## Top 3 things that work
1. **The tree changes the build's shape, which is the point.** In the Bleed run, Bleed went from 24% to 32% of damage and light and heavy attacks fell from 27% to 17% combined. That is what Open Wound Policy promises, and the keystone's cost is visible in the numbers. Bleed became the main source of damage, which is the "Bleed Out" fantasy.
2. **The trade-offs are enforced and the error text is good.** Taking both fork sides is refused with a plain message that names the group. The 336 cap leaves 26 shares (two smalls) after the sample Bleed build, so you cannot have everything.
3. **The Survival branch is a real, cheap dip.** The Grudge build with `sv_armor` and `sv_n_armor` took 147 damage against 279 for its baseline, and Workplace Safety (`passive_rogue_sv_n_armor`) shows up in the damage log. Armor plus a notable is a legitimate "tank-brawler" take. This is one seed and I did not isolate it, so treat it as a lead.

## Top 5 problems, ranked
1. **Cannot judge Unmetered Grievance by feel, and the bot does not use it.** Heavy damage went down (393 to 289) with a build that is meant to spam heavies. The bot casts the heavy rarely and does not chain it, and the light-and-heavy-only bot dies in room 2 with or without passives (no cards). So "does spamming heavies feel fun" is **unanswered**. Suggestion: the director plays this build by hand (`--deck=rogue-grudge-brawler --passives=...`), or the bot gets a heavy-chaining mode. I do not know whether it is fun, and nothing I ran shows it is degenerate.
2. **Theory only: the Grudge keystone looks strong rather than degenerate.** Heavy is 8.5 damage, a 0.45 s wind-up (movement slowed) and a 1.8 s cooldown. With -90% cooldown the cycle is about 0.63 s against 2.25 s, and damage is x0.7. That is about 9 damage per second on heavy against about 5 for light, so the keystone makes heavy the best attack. The stun is not a lock: stun is 0.6 s with diminishing returns (x0.5 within 1.5 s, immune after 3), elites get half, and bosses are immune (`data/statuses.json`). The wind-up still makes a hit-and-step rhythm, not a button hold. Stacked with Written Warning (not available, same fork) it does not combine. Risk: with the keystone, heavy is strictly better than light, so light attacks matter less, and every player will click heavy. Suggestion: watch it on the first hand playtest. If it is too good, move the heavy cooldown to -80% rather than changing the damage.
3. **Open Wound Policy is a weak trade in the capped build, per this one seed.** It gave +8 points of Bleed share, but total damage rose only about 3% (5,500 to 5,650) while taking away 35% of the basic attacks. Fight time moved 456 to 442 s. A 60-share keystone plus 30 for Compound Interest (forced on its path) buys a small gain. Suggestion: either raise the Bleed bonus (+25% to about +40%) or make the light and heavy penalty smaller (-35% to about -25%). A bot can not tell me whether the stacking feels strong in the hand, so this is the number I would check first with the director.
4. **Possible overlap in the Bleed cap.** `bl_deep` (+1 stack) and `bl_n_deep` (+2 stacks) are 40 shares of stack cap, and then `bl_k` sets up to 10. I did not verify what the base cap is (the status data shows hard_cap 10). If the base is already 5 or 6, the deep path plus the keystone is partly redundant, and the keystone's stack text is less exciting than its penalty. For game-lead and gameplay-dev to confirm, not a finding.
5. **Smalls are nearly invisible, so the first 3 nodes of any branch are filler.** Examples are +2% move speed, -3% movement cooldown and +4% damage to Bleeding enemies. With no tree screen, nothing in the run says which passives you own, so a player gets no "oh nice" from the 100 shares spent on smalls. This is expected before META3, but the notables and keystones carry the whole feeling of a build. Suggestion: the META3 screen should show the effect of what you own, and maybe a couple of the smalls should be bigger (+6 to 8% instead of 3 to 4%).

No crashes, softlocks or NaN anywhere. Stat gaps: the Bleed deck's bot still drafted Fire cards (the log shows burn damage and Fire cards cast), so my "Bleed build" is not a pure physical build. That is a bot drafting issue, not a tree issue.

## Design observations for game-lead (proposals)
- **Forks work as a rule, but the keystone fork is the only real build decision.** The four forks are all "which two smalls come next", and each side is about 40 shares of similar value. The spend cap (336 of 560) means a player can reach about 60% of the tree. In practice that is one full branch plus one dip, or two half branches. That is a good shape.
- **The cap rule with one keystone group is clear.** Bleed and Grudge keystones are mutually exclusive, so each Rogue run has at most one rule change. I would keep it. A pure Hit and Run build has no keystone at all (its far end is a notable), so it only competes through notables. Proposal: either give Hit and Run a keystone or accept that it is the "no keystone, cheaper, more dips" build, and say so in the tree screen.
- **Total shares matter more than node count.** The sample Bleed build leaves only 26 shares unspent, so the cap is binding and honest. If notables become better, the cap will be what limits builds, so tune it together with node values.
- **Possible trap:** Escalation Notice (light attacks 25% faster for 3 s after a heavy hit) is on the path to the keystone, so every keystone Grudge build gets it. With a near-zero heavy cooldown it is on 100% of the time, so effectively a free +25% light rate. That is an unintended stack of two nodes. Ask gameplay-dev whether that is wanted.

## Questions for the director
1. Will you play the Grudge keystone build by hand before META3? It is the one I could not judge, and it decides whether -90% cooldown is fun or the new default.
2. Is a Rogue tree where the Hit and Run branch has no keystone on purpose?
3. Do you want the keystone penalties to bite a lot (Open Wound Policy: -35% light and heavy), or be a soft trade? The bot says it is soft in effect, because Bleed and cards do most of the damage anyway.

## Suggested next playtest focus
A hand playtest of the three builds (empty, capped Bleed, Grudge keystone) with the same seed, focused on feel. After META3, test whether a player can read what they bought. For SIM: add `--passives` to the bot sim so the tree can be measured over several seeds instead of one.

## Note on files
My shim in `tools/` (`wave_sim_passives.gd`, `WaveSimPassives.tscn`, `run_wave_sim_passives.ps1`) is left untracked, because the brief said to commit only the report and images. Logs are in `logs_pt/` (untracked scratch).
