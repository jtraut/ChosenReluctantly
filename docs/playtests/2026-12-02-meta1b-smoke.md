# META1b elite severance: smoke check (2026-12-02)

## Build and setup
Real windowed run (not scripted-sim), Godot 4.7.2, rogue, ux's recipe: seed 7, node 33 (act 1 elite, room 9), `--run-clear-after=1`, `--run-hp=1`, scratch profile `user://scratch/m1b_smoke.json` (deleted first and again afterwards; the real profile was never touched). Smoke check only, not a full playtest.

## Smoke check result: PASS, no blocker
- Launched with no errors or warnings in the console (only the engine banner and the ScriptedInput / ScreenshotCapture lines).
- World visible: floor, player, mini-boss cube, lighting, HUD (HP 0/30 after the scripted death, card slots Q/E/F/Ctrl/R, act and room tracker top right).
- Scripted input (ui_accept at 3.0s) responded. I did not hand-test movement, aim or dodge: this was a scripted capture.

## Severance result: confirmed
Game-over screen reads, in order: "Severance (1 elite): +3", "Shares earned this run: 3", "Wallet: 3", then "Spend them at HQ. HQ is under construction."
Scratch file held `shares_wallet: 3`, `shares_earned.total: 3` (rogue 3, fire 3), `elites_defeated` rogue 1 / fire 1, `runs_finished: 1`.
Screenshot: `docs/playtests/img/meta1b/smoke_gameover_1280x720.png`

## Readability and tone (opinion)
- The line is clear and fits the tone. "Severance" is a good joke for an employee-shares world, and the "Spend them at HQ. HQ is under construction." line sets honest expectations.
- On the game-over screen, "Severance +3" and "Shares earned this run: 3" are the same number when only elites paid out. It reads a little redundant, but it will make sense once boss shares sit alongside it.
- On the act screen (`after_act_transition_1152x648.png`, made-up summary) the boss line says "+10 shares" but the severance line says "Severance: 2 elites, +6 shares", while the game-over screen says "+3" with no unit. The format differs between screens; "+3 shares" everywhere would be more consistent.
- The act screen stacks five centered lines (boss, severance, wallet, HQ, flavor). It is a bit text-heavy but readable; the boss lines stay the headline because of the warm color and the larger size.
- Minor, probably pre-existing: on the game-over screen the "Enter" hint sits on top of the dimmed card slot text ("Deep Sigh" is partly covered).

## Known nit: act-screen severance counts the whole run
At act 3 the line would repeat act 1's elites (for example "5 elites, +15 shares") next to this act's boss reward. A new player could read that as this act's payout, or wonder why it is not paid again. Mild confusion, not a blocker. Cheapest fix: label it "so far", for example "Severance so far: 5 elites, +15 shares", or show only this act's elites.

## Top 3 that work
1. The severance numbers and the profile write are correct end to end.
2. The joke lands and does not get in the way.
3. The wallet line makes it clear shares carry between runs.

## Top problems (small)
1. Act-screen line is cumulative with no "so far" label (above).
2. Inconsistent "+N" and "+N shares" wording across screens.
3. "Enter" hint overlaps the dimmed card slots on game-over.

## Questions for the director
- Should the act-screen severance show the running total, labeled as such, or only this act's elites?

## Suggested next playtest focus
Once HQ spending exists: does 3 shares per elite feel worth chasing against the risk of fighting elites? A full-run check of how many shares a typical run banks.
