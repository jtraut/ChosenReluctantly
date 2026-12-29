# Changelog: Chosen, Reluctantly

A plain-language history of the project for the director, grouped by date (from git commit dates). **Newest entry first:** new entries are always added directly under this header, never at the bottom. Hashes in parentheses are short git commit IDs.

## 2026-12-29 (SC3 closes: the Rogue subclasses measured and made readable)

**What SC3 gives you.** After the act 1 boss a Rogue now picks a subclass: two options, no skip.
- **Assassin:** your cards crit more often and crits hit harder. Dash through enemies to **mark** them (they take more damage from your direct hits), then hit them with a card that pays off on a mark.
- **Thief:** fights pay more and your Utility slot is faster. Utility cards feed the attacks and attacks feed Utility. One card in each room reward is **stolen** from the Wizard, and is tagged "Stolen from Wizard".
- **On screen:** a mark shows an icon and a violet outline, and blinks in its last second. The subclass you hold shows as a chip above the relic row, with its passive on the pause screen. A slot says "Out of reach" when the marked enemy is outside the card's area.
- Numbers: `data/subclasses/`, `data/cards/` and `data/statuses.json`; design in `docs/BUILD_DEPTH.md` sections 15.7 and 15.8.

**The measurement (SC3f1, `docs/reviews/2026-12-23-sc3f-sim.md`).** Bots, 72 runs a row, `-Route first`; wins of 72. Nothing was tuned (dfc18ba to c6687bc).

| Rogue | Before SC3 | After, random pick | Assassin forced | Thief forced | Gate |
|---|---|---|---|---|---|
| Human-like bot | 38 | 43 | 42 | 42 | at most 42 |
| Perfect bot | 63 | 58 | 59 | 59 | at least 62 |

- Both gates tripped: the human-like row is 1 over its ceiling and the perfect row 4 under its floor. Each change is about one standard deviation and they point in opposite directions, so this does not show that SC3 made the Rogue easier or harder.
- Relic medians pass: `relic` route 15.0 (was 15.0), `safe` route 5.0 -> 6.0.
- Wizard runs were identical before and after over the 48 runs compared (seeds 1 and 49), not all 144.
- The bots do not dash through enemies on purpose, so these rows measure the crit passive and the cards, not the ambush kit.
- qa PASS for SC3a to SC3f as a whole (4593d14, acf27fd; `docs/reviews/2026-12-29-sc3f-qa.md`). Smoke test of both subclasses: no blocker (dc367c3, c2f6c4e; `docs/playtests/2026-12-29-sc3-smoke.md`).

**SC3g: readability fixes from the smoke test.** Commits f8d62b1, acc8fb2, b59306a, 64a98b0, 1fde55c; qa PASS 2300a4f, 261057d (`docs/reviews/2026-12-29-sc3g-qa.md`). Wording and display only.

*Changed*
- Conditional bonus damage now reads as an addition ("+4 physical damage if the target is Marked"), on every class's cards. The damage was always added on top: the old text was wrong, not the damage (f8d62b1).
- "Noted" looks weaker than "Marked" (smaller icon, thinner outline), and "Marked" wins the outline when both are on (64a98b0).
- The pause screen drops its joke line when the subclass block leaves no room (1fde55c).

*Added*
- Subclass chip above the relic row (`src/ui/SubclassChip.gd`) and the passive's rule on the pause screen (b59306a).
- Mark icons blink in their last second (64a98b0). "Out of reach" on a card slot (acc8fb2).
- Suites `sc3g_readability` and `sc3g_qa`.

*Docs and process*
- [Director decision] D74 = A (2026-12-29): accept the Rogue at 43 / 58 wins of 72. The limits stay as they are, nothing is tuned until you have played both subclasses, and MD1 sets the final numbers. Recorded in `docs/MAP.md` section 11.4 (750c984).
- Full suite: **3730 cases in 298 suites, 0 failures**, one full run at a1b86ea. `sc3g_qa` (6 cases) was added after that run and passed alone. The four sim hashes are unchanged.
- No new third-party assets.

*Known and open*
- Hit order in a sim depends on earlier runs in the same process, so one seed does not always repeat outside its batch. Older than SC3; the fix is planned for ENM1.
- D75 (crowd-bonus timing on Mandatory Team Hug and Open Door Policy) is with you. It is older than SC3g.

## 2026-12-23 (SC3a to SC3e: the Assassin and the Thief built; the ordering call)

*Added*
- **SC3a, the mark engine** (38832eb, ac79a38, aa259a5; qa 48f3b42). A status type `damage_taken_up` that raises the player's direct hits (not status or zone ticks); a per-enemy `dash_passed_enemy` event; relics can be gated by a subclass pool. Fixtures only.
- **SC3b, the Assassin** (69d90b7, 83cdb21, 14696c2, 19695e9; qa bb892c9). Passive: +15% card crit chance, crits deal 200%. Statuses `marked` (+25% damage taken, from the dash card) and `noted` (+15%, from the relic); together +40%. Six cards, the relic "Noted, Thanks", preset deck `rogue-assassin`, scenario `sc3b_assassin_ambush`. A status detonation can crit but gets no mark bonus.
- **SC3c, the Thief's engine** (894a764, 12c72ba; qa ef711d3). `money_mult` on won-fight money, and a subclass `steal` slot in room rewards, on its own random stream.
- **SC3d, the Thief** (c2b13a3, f15ce25; qa 61a03cd). Passive: fights pay 25% more, Utility slot cooldown -15%, one stolen card per room reward. Six cards, preset deck `rogue-thief`, `run_wave_sim.ps1 -Subclass <id>`. The map hover shows the Thief's real fight pay.
- **SC3e, readability** (28ac1a9 to 6f836cc; fixes 104e6c4, 192db77). Mark icons and outline, the "Stolen from Wizard" tag, a two-option subclass pick readable at 1152x648. qa failed it first on one validation gap, then passed (a570f77).
- `run_wave_sim.ps1 -Tally`: a read-only per-run count of casts, offers, stolen cards, marks and money (5c09dd4).

*Changed*
- A picked subclass's passive now runs at once, for every subclass. Before, it waited for the next room (f15ce25).
- Every pass-through dash card now says it goes through enemies (202ae23).

*Docs and process*
- [Director decision] The ordering call (2026-12-23): "sounds good", keep PACE1 (bigger waves) before MD1. This puts MD1 later. Recorded in `docs/STATS.md` sections 9 to 11 (15fcd68).
- SC3 brief (41ca262): six sittings; designs in `docs/BUILD_DEPTH.md` sections 15.7 and 15.8 (the numbers there are proposed defaults).

## 2026-12-22 (SC2f: crowd-card glow fix; SC2e closes; STAT1b: defence layers)

**STAT1b: player resistances, energy shield, a higher armour cap.** Commit 461570e; qa b7dd810 PASS (`docs/reviews/2026-12-22-stat1b-qa.md`: full suite 3604 cases in 284 suites, 0 failures; four sim hashes unchanged; 72 Wizard runs identical to the parent run by run). Nothing you see changes today: every shipped enemy hit is physical, and nothing grants resistance or energy shield.

*Changed*
- Player armour damage-reduction cap: **50% -> 75%** (D71 = A). Enemies and bosses stay at 50% (`data/armor.json`).
- An evaded boss attack no longer fires screen shake or hit-stop, and counts as a miss.

*Added*
- Resistances for fire, cold, lightning and poison (cap 75% each), for elemental hits; physical and neutral hits use armour.
- Energy shield: takes damage before health and recharges after a pause without hits.
- One damage order: evade, then armour or resistance, then damage taken, then energy shield, then health.
- Enemy and boss attacks carry a damage type (default physical).
- Suite `stat1b_defences` (16 cases).

**SC2f: the "LIVE" glow for crowd cards.** Commits 6f54e49, scenarios df88afd; qa 8d2cb90 PASS (`docs/reviews/2026-12-22-sc2f-qa.md`); smoke 166dbca and re-shoot 87bd331 (`docs/playtests/2026-12-22-sc2f-smoke.md`), all four re-shot images pass. Full suite 3588 cases in 283 suites, 0 failures. The four sim hashes are unchanged (30 s 3172486861, 90 s 916264160, `-Plan` 2427461800, bot sim 3476063471). No new third-party assets.

*Fixed*
- Open Door Policy and Mandatory Team Hug never showed the slot "LIVE" glow, because `SlotSynergy.condition_live` had no `enemies_within` branch (found by qa in SC2e3). It now lights when 2 or more enemies are within 2.5 m of the player (6f54e49).

*Changed*
- New `EnemyProximity.condition_met_at(condition, center)`. The glow and the cast now share this one check (count, flat XZ distance, `<=` at the edge), so they cannot disagree. `condition_met(condition, caster)` calls it.
- `CardSummary.DEFAULT_TEXT` gained an `enemies_within` entry, so `CardSummary.effect_line` no longer errors on that condition without a text dict (a standing SC2d3 nit).
- Closing Ward deliberately has no glow: its conditions sit on the buff's triggers, not on a cast condition (DECISIONS 2026-12-22).

*Added*
- Test suite `sc2f_crowd_glow` (3 cases).
- Capture scenarios `sc2f_crowd_glow`, `sc2f_crowd_glow_hug`, `sc2f_crowd_glow_far`, `sc2f_crowd_glow_far_hug` (`data/scenarios.json`) and presets `sc2f_crowd_glow` (lit) and `sc2f_crowd_glow_far` (dark) in `tools/capture_presets.json` (df88afd).

*Docs and process*
- [Director decision] D73 = D (2026-12-22): the Battlemage is accepted as a risky pick for now, with no further tuning. SC2e closes. Recorded in GDD section 6 "Final selection".
- [Director decision] Eyes 77 = keep it (2026-12-22): rejecting the subclass pick-time card offer spends one of the 3 rejects. Recorded in BUILD_DEPTH section 15.1 item 5.
- RESOLVED.md now holds D65 to D73, "STATS ok with changes" and eyes 77.

## 2026-12-21 (SC2e3: the close bot; STAT1a: stat caps and rolls)

**SC2e3: the close bot plays the Battlemage on purpose.** Commits 9ff1c17, bef6f03, 19fb22e; qa a50ff23 PASS (`docs/reviews/2026-12-21-sc2e3-qa.md`, sim report `-sc2e3-sim.md`). Full suite at qa: 3585 cases in 282 suites, 0 failures. No data or game source changed (only `src/debug/BotClose.gd` is new); hashes unchanged. **Exit missed.**

*Added*
- `src/debug/BotClose.gd`, used by `tools/wave_sim.gd` behind the tight-close gate: the bot casts Closing Ward on purpose, dashes in while warded, and holds crowd cards until they are live. Rogue and the kite stance never reach it. Suite `sc2e3_bot_close` (11 cases).
- The bot reads crowd-card liveness from `EnemyProximity` (bef6f03), because `SlotSynergy.is_live` never read `enemies_within` (fixed for the player in SC2f).

*Changed (measurements, no data change)*
- Wizard wins of 72 under `-Stance auto`: human-like 5 -> 1 (band 20-40), strong 37 -> 25 (band 60 or more). The managed slots lose their random presses, which qa's A/B suggests explains part of the strong-row drop. The Battlemage's damage share stayed at 2.5 to 5%.

*Docs and process*
- [Director decision] D72 = B (2026-12-21): fix the close bot before any more Battlemage tuning (this slice).

**STAT1a: stat caps, crit and evade plumbing.** Commits 906c8dd, qa fixes 047d8d1 (`docs/reviews/2026-12-21-stat1a-qa.md`). qa first failed 906c8dd (3 sc2b2 test cases red under the new 0.6 floor); the tests were updated and it passed at 047d8d1. Nothing visible changes at 0% crit and evade; hashes unchanged.

*Added*
- `data/stats.json`: every player stat with base, floor, cap and display name. `src/core/StatCaps.gd` is the one place a cap is applied, when a final value is read. `src/core/StatSheet.gd` reads rows for a stat screen.
- Caps now enforced: evade chance soft cap 0.75 (past it each point counts half), hard cap 0.95; crit chance cap 0.69; crit damage base 1.5, floor 1.0, cap 4.2; `damage_taken_mult` floor 0.6 (-40%); money found cap 1.5 (+50%, no consumer yet).
- Crit and evade rolls in `Health`, on isolated RNG streams (salts 7919 and 104729) that draw nothing at 0%. Crit applies to card hits and to light and heavy attacks through their own stats; evade skips damage-over-time and status ticks.
- Readouts from `stats.json`: crit shows a larger yellow "!" number with a longer hit-stop; evade shows a grey "Evaded" word.
- Suites `stat1a_caps`, `stat1a_rolls`, `stat1a_qa` (6 cases) and `sc2e2_wave_sim_gate` (5 cases).

*Changed*
- `damage_taken_mult` now has a floor of 0.6. Its only shipped source is Battlemage Hazard pay (-15%), so no shipped value moves. Three older sc2b2 test cases that pinned "no cap" were changed to assert the floor.
- Left uncapped: `move_speed` is listed with a design cap of +40% but not enforced, because shipped content already reaches +45% (Chasing Paper's +30% on top of permanent sources); applying it would be a balance change (MD1). The player's 75% armour cap (D71) is also not applied yet: `ArmorConfig` still caps every body at 50% (STAT1b).
- A bad `stats.json` logs one error and leaves every stat uncapped.

*Docs and process*
- Known nits recorded in STATE: evaded boss hits still fire shake, hit-stop and `attack_landed(true)` (fix before content grants evade); `StatSheet.for_player` passes no class bases (STAT2).

## 2026-12-17 (SC2e1, SC2e2: sim drafting, Battlemage tuning missed; STATS approved)

**SC2e1: the wave sim drafts the Battlemage.** Commits 3ca0738, 65fdcb7; qa ae10f23 PASS (`docs/reviews/2026-12-17-sc2e1-qa.md`, sim report `-sc2e1-sim.md`). Full suite 3542 cases green. No game content changed; hashes unchanged and the Rogue is byte-identical.

*Added*
- The wave sim drafts the held subclass pool and, optionally, backs off a pack, both only on the tight close path (`src/debug/BotDraft.gd`; the kite stance and the Rogue are never affected).
- `run_wave_sim.ps1 -Draft full|draft|none` (`--sim-draft=`; a bad value exits 2). `draft` is the default (drafting only); `full` adds the pack back-off (off by default: it did not help in the A/B); `none` is the earlier bot. New lines `SUBCLASS DRAFT` and `SUBCLASS DAMAGE SHARE`. Suite `sc2e1_bot_draft` (7 cases).
- Result: Wizard auto rows still out of band (human-like 5 of 72, band 20-40; strong 37, band 60 or more). That triggered SC2e2.

**SC2e2: two Battlemage tuning rounds, both missed (b734517).** No game data shipped; the Battlemage keeps its SC2e1 values (`docs/reviews/2026-12-17-sc2e2-sim.md`).
- Round 1 raised card damage, Hazard pay (-15% -> -30% damage taken) and the ward; its card numbers were +73% to +157% over their comparable cards, past the "+15% to +20%" rule that `sc2c1_qa_test` enforces, so it could not ship. Round 2 changed only close-range levers. Wizard wins of 72: human auto 5 -> 11 (band 20-40), off auto 37 -> 54 (band 60 or more), human kite guard 38 -> 52 (max 40, broken).
- Added the `_tight_close()` gate test `sc2e2_wave_sim_gate` (5 cases). Reported to the director as D72.

*Docs and process*
- [Director decision] D65 = B: more bodies, bigger waves with weak fodder; replaces GDD section 1's "fewer, more impactful enemies".
- [Director decision] D66 = B: random evade chance capped at 20% (later superseded by "STATS ok with changes" below: cap 95%).
- [Director decision] D67 = A + B, extended: gear drops in runs and an HQ store with a refreshing stock, bought with shares; sell unwanted loot; a large stash; PoE-style stash organisation later.
- [Director decision] D68 = B: the Assassin's passive is crits (+15% chance, 200% crit damage on card hits).
- [Director decision] D69 = B: tune the Battlemage now without his play (became SC2e1 and SC2e2).
- [Director decision] "STATS ok with changes": `docs/STATS.md` approved, STAT0 closed. Evade cap 20% -> 95% with diminishing returns past 75%; three defence archetypes (armour, evasion, energy shield); player resistances capped at 75% each; shares are the "investment portfolio" for passives and a separate bank account holds cash for equipment. Recorded in GDD sections 3, 7 and 8.
- [Director decision] D70 = A: the bank account is paid by selling loot plus a small payout from each act boss and elite. D71 = A: the player's armour cap rises 50% -> 75% (enemies keep 50%); armour keeps GDD section 7's formula.

## 2026-12-10 (SC2a to SC2d3: the Battlemage subclass ships; STAT0)

**SC2 second half, SC2c1 to SC2d3** (commit range 719f42c..e0d9707). The Battlemage is the first shipped subclass (`data/subclasses/battlemage.json`). Suite after SC2d3: 3535 cases in 276 suites, 0 failures (qa c087fbb, `docs/reviews/2026-12-10-sc2d3-qa.md`). The four sim hashes and the map-on golden are unchanged, and the Rogue is byte-identical. No new third-party assets. Smoke: `docs/playtests/2026-12-10-sc2-smoke.md`, no blocker (738831a).

**SC2d3: offer fill, reach text, `--deck` with `--subclass`.** Commits 032ad82, fix f3c0721; qa c087fbb PASS.

*Added*
- Preset deck `wizard-battlemage` (`data/debug_decks/wizard-battlemage.json`); it needs `--subclass=battlemage`. Presets 14 -> 15.

*Changed*
- The card offer opened by a subclass pick now fills to 3 cards (it had 2): `RewardOffer.generate(..., fill_up)` takes the next rarity up when a rarity runs short, legendary last. Other offers are unchanged.
- Generated card text adds ", up to N m" for a projectile whose max range is 3.0 m or less and for a caster-centred area with radius 2.5 m or less (10 cards, 5 of them not Battlemage). Wording: `data/run.json` ui.effect `reach`.
- `--deck=<preset>` now refuses a preset that holds a subclass pool's cards unless `--subclass=<id>` names it ("holds <subclass> cards; add --subclass=<id>"). A preset may hold its own class's subclass pool.

*Fixed*
- Two full-suite regressions from the build: a preset starter must be common-only, and the deck-pool guard now allows a class's subclass pools (f3c0721).

**SC2d + SC2d2: subclass pick polish.** Commits f70aca0, 1c5aa05; qa 418ecc8 PASS (`docs/reviews/2026-12-10-sc2d-qa.md`; 3527 cases, 3531 with `sc2d_qa`).

*Added*
- Pick screen: a one-line explainer (`line` in `data/run.json` ui.subclass, plus the subclass `concept`), a `peek_label`, and Skip wording by act (`skip_detail_again` in act 1, `skip_detail_final` in act 2). `subclass_id` and `concept` are read from the pick models.
- Gamepad A confirms menus (`InputBindings.add_menu_gamepad_accept`; it refuses to add the binding if another action holds the button). A real gamepad press was not verified.
- `Sc1cCapture` modes `real_act1`, `real_act2`, `real_offer` (real Battlemage data) and `real_two` (a duplicated second panel, for the two-option layout).

*Changed*
- Layout: a lone option is an 820-wide two-column panel; two options are 440 wide each. New `data/ui.json` run_ui keys `option_subclass_wide_widths`, `subclass_two_column_min_inner`, `option_subclass_skip_wide_width`.

**SC2c2: SIM1 rows with the Battlemage (report only; nothing tuned).** Commits e8168a8, 2606cfe; qa d870600 PASS (`docs/reviews/2026-12-10-sc2c2-sim.md`, `-sc2c2-qa.md`). 72 runs a row, seeds 1/13/25/37/49/61.
- Wizard wins of 72: human auto stance 5, off auto 43, human kite 39, off kite 62. Rogue 38 (human) and 63 (off), identical to MER1-B.
- The two Wizard auto-stance gates tripped (human 5 against a 20-40 gate; off 43 against a gate of 60 or more). Both rows pass on kite. Reported to the director as D69; SC2e decides. qa's diagnosis is the bot's close stance, not the content.
- Wizard relic medians: `relic` 13.0, `safe` 4.0, `first` 8.0. The first two are 1.0 under their bands.

**SC2c1: the Battlemage.** Commits b5f1270, b637f6f, follow-up b765841; qa 3e342e5 FAIL (three red guard tests, blank `enemies_within` card text), fixes 78cfd69 and 95c6844, re-check 176f7bd PASS (`docs/reviews/2026-12-10-sc2c1-qa.md`).

*Added*
- Subclass `battlemage` (class side, parent Wizard, pool `wizard_battlemage`, `bot_stance` "close", `relic_weights` favouring Hands-On Approach). Passive "Hazard pay": 15% less damage taken while 2 or more enemies are within 3 m.
- Six cards, `data/cards/battlemage_*.json`: Point-Blank Review, Double Take, Personal Space Violated, Open Door Policy, Mandatory Team Hug (legendary) and Closing Ward. The five damage cards are +15% over their comparable cards (qa measured 1.150 to 1.171).
- Wizard boss relic Hands-On Approach (`data/relics/hands_on_approach.json`): swaps the Wizard's light and heavy attacks for a short arc and a burst around the caster (`data/attacks.json` `attack_overrides`).
- Subclass key `bot_stance`. Trigger key `cooldown_group`: triggers of one owner in the same group share one internal cooldown (needs `internal_cooldown`). Closing Ward's three nova triggers share one 0.5 s cooldown (game-lead's call, DECISIONS "SC2c1").
- Card text for the `enemies_within` condition ("With at least N enemies within R m").
- Suites `sc2c1_battlemage` (15) and `sc2c1_qa` (10).

*Changed*
- Counts guarded by tests: shipped attack cards 38 -> 43, rare cards 9 -> 12, legendary 8 -> 9 (`card_damage_rule`, `map3b_content`).
- `--subclass=<id>` with a class-side subclass of another class is refused at run start (`SubclassStart.grant_problem`): an error is logged and the run starts without it. It is not a "Launch refused" exit.

*Docs and process*
- SC2c was split into SC2c1 (content, guards, tests, hashes) and SC2c2 (the 72-run SIM rows) to fit the cost controls (DECISIONS "SC2c split", 9de37c2).

**Earlier on this day: SC2a, SC2b1, SC2b2, STAT0.**

Commit range 97cd6f1..78355f8. Everything here is tooling, engine hooks and test fixtures: no shipped content and nothing the player sees changed. The four sim hashes (3172486861 / 916264160 / 2427461800 / 3476063471) and the map-on golden (3529191576) are unchanged. Suite after SC2b2: 3492 cases in 271 suites, 0 failures (qa 01e8fd2). No new third-party assets. The SC2 brief splits Battlemage into SC2a, SC2b1, SC2b2, then SC2c content, SC2d ux, SC2e tuning (DECISIONS "SC2 brief").

**SC2b2: proximity.** Commit 7467b24; qa 01e8fd2 PASS (`docs/reviews/2026-12-10-sc2b2-qa.md`).

*Added*
- `src/combat/EnemyProximity.gd` (new class; counts enemies near a point; `positions_override` is a test seam). Adding a `class_name` means rebuilding the class cache once: `godot --headless --path . --import`.
- A relic modifier can carry an optional `condition`. Only `enemies_within` is allowed, and not on `max_hp`. New `EffectCondition` type `enemies_within` {radius above 0 up to 30, count 1 to 999}; distance is flat and a point exactly at the radius counts.
- Trigger event `proximity_tick`: raised by `RelicManager` every 0.2 s, only while a listener exists. It is not a relay signal and it is level-based, so pair it with `enemies_within` and an `internal_cooldown`.
- Stat `damage_taken_mult`: a factor (base 1.0) applied after armour and resistance on both damage paths, floored at 0. No cap until STAT1.
- Suites `sc2b2_proximity` (11) and `sc2b2_qa` (9).

*Changed*
- Blinks now fire `dash_ended` (Sideways Blink goes through `start_forced_move`); a relic- or buff-origin dash and the boss blink still fire none.

*Fixed*
- `RelicManager._exit_tree` now clears its own attack-override entry.

**SC2b1: attack overrides and relic weights.** Commits e353f19, fix ea6e37e; qa 8e32b53 FAIL (B1), re-check 901c460 PASS.

*Added*
- `data/attacks.json` `attack_overrides`: partial attack entries merged over the class attack. A relic names them with the new key `attack_override {light, heavy}`. Two held relics on one slot: the first held wins. No shipped relic uses it.
- Subclass key `relic_weights` {relic id: factor, above 0 to 100}; `RelicOffer` takes `relic_mult` and applies it on every relic offer path. `tools/offer_report.gd` ignores it.
- `BotStance.is_ranged_light`. Suites `sc2b1_override` (15) and `sc2b1_qa` (3).

*Fixed*
- **B1: the run's second RelicManager (the passive manager) wiped the relic's attack override** (qa 8e32b53; fixed ea6e37e). The player now keys overrides by source (the manager's instance id) and merges them, first source wins on a conflict, and rebuilds only when the merged result changes. Latent: no shipped relic overrides.

**SC2a: the bot's close stance.** Commits 881ad1a, 7bdead4, be3bbfe; qa 50ba4ff PASS.

*Added*
- `run_wave_sim.ps1 -Stance close|kite|auto` (`--sim-stance=`; an unknown value exits 2). `auto` is today's behaviour. `close` walks in to about 2.0 m and backs off inside 1.5 m; `kite` is the ranged stand-off, even for a melee light. Code: `src/debug/BotStance.gd`.
- Report lines: `proximity` (every run), and with `-Run` `PROXIMITY`, `HIT EVENTS BY CARD` (counts a buff's trigger source too) and `SUBCLASS PICKS` (`src/debug/SubclassTally.gd`).
- `subclass_id` and `concept` on the subclass pick models. Suites `sc2a_stance` and `sc2a_qa` (5).

**STAT0: stats and gear design pass.** Commits 4edd91d, aa7b5f0, 1f660fd. Design only; no code changed.

*Added*
- `docs/STATS.md` (game-lead owned, proposed): stats, gear and combat gaps. D65 to D68 are with the director.
- **[Director decision] Crit caps at 69% chance and 420% damage** (df14db2), an easter egg for maxed builds. Replaces STAT0's proposed 60% and 300%. Recorded in GDD section 8 and STATS.md section 3. Not built yet (STAT1).

*Docs and process*
- CLAUDE.md's doc ownership list now includes `docs/STATS.md` under game-lead.
- Docs pass for these slices: `README.md` (docs table, `-Stance`, last verification), `docs/ARCHITECTURE.md`, `docs/RESOLVED.md` (Eyes 76).

## 2026-12-09 (SC1a: subclass plumbing; D63 and D64)

**SC1c: the subclass pick screen.** Commits 3c2c875, a50b615, fix 3ef4eab. qa 4546eba FAIL (D1), re-check 851bdb0 PASS; playtester smoke 4a68be2, no blocker. Suite after SC1c: 3439 cases, 0 failures; the four sim hashes are unchanged.

*Added*
- **The pick screen** (3c2c875, a50b615): one panel per option with a side badge (Class filled, Element outlined), the name, the concept, the passive's rule text and a 3-card peek of the subclass's pool. Skip sits in the footer and shows only when it is allowed (declining a lone option). Works by keyboard, controller and mouse, with 2 to 4 options at 1152x648 and 1366x768. Code: `RunPromptScreen` "subclass" layout, `RunOptionCard` `Look.SUBCLASS`, `src/ui/SubclassPeek.gd`.
- The peek is a fixed choice (rarity order, then id) and draws no random number, so it moves no stream.
- The pick-time card offer names its subclass in its title and line.
- New `data/run.json` `ui.subclass` keys `card_title_named`, `card_line_named`, `passive_label`, `peek_label`, `pick_hint`, `peek_count`; new `data/ui.json` `run_ui.option_subclass_width`.
- Capture tool `tools/Sc1cCapture.tscn` (fixture subclasses, test-only; writes only the PNG). Tests: new suites `sc1c_subclass_screen` (11 cases) and `sc1c_qa` (7).

*Fixed*
- **D1: Down on the subclass screen with no skip moved focus to another panel** (qa 4546eba; fixed 3ef4eab). It now stays on the panel.

**SC1b: the subclass pick after the act 1 and act 2 bosses.** Commits f86ffa3, fix ab9b00f. qa cbe24de FAIL (B1), re-check 8c4db64 PASS. The four sim hashes are unchanged.

*Added*
- **The pick hook** (f86ffa3): `src/run/SubclassPick.gd`. After the act 1 boss and again after the act 2 boss, the run opens a subclass pick before the next act. The rules are data in `data/run.json` `subclass_picks` (validated by `RunConfig`): both sides at act 1, and at act 2 a side already held is not offered again. This is D62 = C; options A and B are data-only changes. Skip is allowed only when there is one option. Taking a subclass grants it (`SubclassStart.grant`), then offers 3 cards from its pool as a normal reward. No subclass data ships yet (SC3), so a normal run still has no pick.
- `RunState.PENDING_SUBCLASS` (the pick is a save point, as is its card offer) and the save field `subclass_hook_act` (written only when above 0; an older save loads 0). Words for the screen are in `data/run.json` `ui.subclass`.
- The wave sim's bot draws its pick on its own seeded stream (`_subclass_rng`) and never skips. Test suites `sc1b_subclass_pick` (15 cases) and `sc1b_qa` (14).

*Fixed*
- **B1: a stale saved pick soft-locked the run** (qa cbe24de; fixed ab9b00f). Loading dropped the whole pick if any offered id was unknown, and on an act's last node nothing was reachable. Now unknown ids are filtered (logged by id) and the pick stays while any remain. If none remain, or a saved card offer's subclass is gone, the choice is dropped and the run resumes at the act end through the transient `resume_to_act_end` flag. The same flag fixes the same soft lock for any choice dropped from a save on an act's last node.
- The pick-time card offer draws on its own stream (`stream_index() + 1000003`, `SubclassPick.OFFER_STREAM_SHIFT`), so it cannot collide with the room offers.

**UX3b: one name per slot in relic and tree text.** Commit ef6c60a; qa 6a43ad5 PASS. Wording only.

*Changed*
- 38 `rule_text` fields in 16 files (`data/relics`, `data/trees`) now name a slot one way, "<Slot> slot (<key>)", as UX3's cooldown labels do (e.g. "Attack slot (Q)"). Nothing else in those files changed.
- Off the Books' text was shortened to fit the 110-character tile limit.
- New test `ux3b_slot_names` (2 cases) fails on a slot name without its key, so new content keeps to the form. Like the UX3 labels, the keys are static text for the default bindings.

*Docs and process*
- Smoke 4a68be2 (SC1b, SC1c and UX3b together): no blocker. No director decisions and no new third-party assets in these slices.

**UX3: run-screen fixes (after SC1a, same date).** Commit range 850a147..27fff93. Build b02ff3e; qa PASS (5f161a9, b1cfe7a; `docs/reviews/2026-12-09-ux3-qa.md`); playtester smoke 27fff93, no blocker (`docs/playtests/2026-12-09-ux3-smoke.md`, screenshots only). The four sim hashes are unchanged. Suite per qa: 3385 cases in 259 suites, 0 failures; 3390 in 260 with qa's `ux3_qa`. No new commands or assets.

*Fixed*
- **Slot-cooldown labels name the slot and its key** (b02ff3e), e.g. "Recovery slot (R) card cooldowns". Text only, in `data/run.json` (`event.stat_names` and the `ui.hq` stat labels). The keys are static text for the default bindings, so a rebind would leave them stale.
- **Give-up modal jumped its scroll.** Two causes: hovering a relic tile called `grab_focus`, and `ScrollContainer.follow_focus` then scrolled the list under the pointer; and a refill (a pick toggled, a purchase) rebuilt the list and reset the scroll. Now `RunOptionCard` takes hover focus with `follow_focus` switched off for that call (keyboard focus still scrolls), and `RunPromptScreen` restores the scroll after a refill.
- **Give-up modal shows at least 2 whole rows.** New config key `data/ui.json` `run_ui.relic_min_rows` (2; read in `src/ui/UiConfig.gd`). A long give-up list also uses a smaller title and tighter spacing, and hides the key hint line. Captured at 1152x648 and 1366x768.
- **Merchant "At the relic limit" note showed below the cap** on a sacrifice-cost relic. The tile mapped `needs_giveup` to `needs_swap`; `src/run/RunMerchant.gd` now sets `needs_swap = needs_giveup and RunRelics.needs_swap(state, ctx)` (a one-line fix). The note shows only at the cap.

*Changed*
- Tests: `map4b2_test` had asserted the bug (the note below the cap) and was flipped; `map4ux_test` and `meta3c_ux_test` got small updates. New suites `ux3_run_screens` (5 cases) and `ux3_qa` (5).

*Docs and process*
- **Eyes 75 expired, default kept:** the HQ and start-screen level line stays "Difficulty modes will scale a little with your level (coming later)." Moved to `docs/RESOLVED.md`.
- For game-lead (qa and smoke notes, non-blocking): `src/debug/FormulatedShop.gd` line 108 applies a swap penalty when `needs_swap` is true; that flag is now false for a below-cap sacrifice relic, so the shop bot values it differently (sim hashes did not move). Authored relic and tree `rule_text` still uses the old slot names, so a slot now has three names on screen.

SC1a details follow.

SC1a builds the engine side of subclasses. **No subclass ships**: `data/subclasses/` does not exist yet, so a normal run is exactly the run before. The four sim hashes are unchanged (wave 3172486861 / 916264160, `-Plan` 2427461800, bot sim `-Rooms 20 -Seed 3` 3476063471). Code fd1242a; qa PASS 10db409 (`docs/reviews/2026-12-09-sc1a-qa.md`); qa added `sc1a_qa` (12 cases). Suite after SC1a per qa: 3377 cases in 258 suites, 0 failures (taken when `sc1a_qa` had 10 cases; it now has 12). No new third-party assets.

*Added*
- **Subclass data and loader** (fd1242a): `src/run/SubclassDatabase.gd` loads and validates `data/subclasses/*.json` (a missing folder is fine; the passive is checked through `RelicSchema`). A new pool kind `subclass` in `data/pools.json` needs a `parent` (a class or element pool); only a subclass pool may have one.
- **Run state:** `RunState.subclasses` and `subclass_passives`, saved only when non-empty (a run with no subclass saves exactly as before; an older save loads with none). `src/run/SubclassStart.gd` grants a subclass (`grant`), lists the pools it opens (`pools_for`) and snapshots its passive. The passive runs in the run's `PassiveRules` manager with the id `subclass_<id>`; it is not a relic and not a tree node.
- **Pool gating:** a subclass pool is open to card offers and the merchant only while the run holds that subclass.
- **`--subclass=<id>[+<id>]`** debug launch flag: the run starts holding those subclasses. Sticky for the launch, no save or profile write. An unknown id, an empty value or two ids on one side exits 2 with "Launch refused: ...". Every id is unknown until SC3 ships a real subclass.
- **New data key** `data/run.json` `rewards.subclass_weight`: 1.5 (validated to [1, 100]). It multiplies the offer weight of subclass-pool cards and stacks with the D43 status lean and the D49 prune factor. A subclass card needs a held subclass to appear at all, so with none held it changes nothing.
- **Tests:** `sc1a_subclass` (15 cases) and `sc1a_qa` (12), with fixtures in `tests/fixtures/subclasses_valid/` and `subclasses_bad/`. Run one with `powershell -File tools
un_tests.ps1 -Suite sc1a_subclass`.

*Changed* (design)
- **[Director decision] D63 = A (character stats and gear: a design pass first).** The director wants a PoE / Diablo / Grim Dawn style character sheet (crit, dodge, armour, HP and so on) tuned through gear and tree nodes between runs. game-lead writes the design doc (STAT0) before anything is built. Recorded in GDD section 8 and section 14 item 15.
- **[Director decision] D64 = A (the "ambush" Rogue kit is Assassin content).** Enemies the player dashes through with a Movement card are marked and take extra damage for a few seconds; one card and one relic that stack, built in SC3. It supersedes BUILD_DEPTH 15.3's earlier "keep Assassin about the target, not the dash". Recorded in GDD section 6 and BUILD_DEPTH sections 15.3 and 15.6.
- **[Director decision] Vision check round 2, Q1 (combat feel).** Combat has "a long way to go" next to PoE, Diablo, Grim Dawn and Torchlight (2026-12-07). What it misses most: "hit weight and impact, variety / behavior, and pace & density ... once graphics/art styles are going it may help" (2026-12-09). Recorded in GDD section 8 and fed into STAT0.

*Docs and process*
- The answered items (D61 to D64, the vision check answer, the 2026-12-07 playtest notes) moved to `docs/RESOLVED.md`.
- README: `--subclass` row and the TL7 `--run-seed` wording; ARCHITECTURE: a "Subclasses (SC1a)" section and the TL7 sharp edge.

## 2026-12-07 (UX2: HQ readability)

Display only: nothing in a run changes, and every sim hash is unchanged (wave 3172486861 / 916264160, `-Plan` 2427461800, bot sim `-Rooms 20 -Seed 3` 3476063471, map-on golden 3529191576). Commit range cc3b7c2..00b1a5f. Code 2ce9722 (ux build), e933d48 (qa tests and preset fix), 2015bbf (ux fixes). Reviews: qa re-check PASS 1bd8084 (`docs/reviews/2026-12-07-ux2-qa.md`); playtester smoke 8f7dfdc (no blocker, `docs/playtests/2026-12-07-ux2-smoke.md`). No new third-party assets, no director decisions.

*Added*
- **Run-start note** (2ce9722): `RunHud` shows "Benefits applied: ..." and "Tree passives applied: N" on a dark panel at the top right, from `RunState.benefits` and `RunState.passives`. It fades after `run_note_seconds` (`data/ui.json`), waits while the class pick or start screen is open, and shows nothing on an empty account.
- **Per-tab legend** for the Benefits tab (`legend_benefits`), and a line under the level bar: "Difficulty modes will scale a little with your level (coming later)." (`level_purpose`).
- **Over-budget notice:** `HqView.stale_kind` returns "budget" when the only broken rule is the budget. The notice reads "! Over budget: these passives won't apply in a run" with "Picks cost more than %d shares. Reset them, or earn more." The wallet uses the warning colour.
- **Capture presets** `hq_rogue_overbudget`, `hq_rogue_level`, `hq_rogue_start_level`, `run_start_note` (`tools/capture_presets.json`), and fixtures `tests/fixtures/hq/profile_over.json` (150 shares) and `profile_445_ranks.json` (445 earned, level bar part full).
- **Tests:** `ux2_hq` (10) and `ux2_qa` (3). Suite after UX2: 3347 cases in 254 suites, 0 failures.

*Changed*
- **HQ header:** title and the "Class, loadout n: Name" line are stacked in a VBox with a fixed minimum height, so it fits every class.
- **"Your build":** empty line now reads "Nothing bought in this loadout yet. Every pick adds up here." (`summary_empty`). "Show all N more stats" is pinned under the scrolling list. Rows are ordered penalties, then notables and keystones, then gains (`HqView.summary_rows`). The two respec buttons share one row.
- **Level bar** is one shared builder (`HqScreen.level_bar`) for HQ and the start screen, with new `data/ui.json` keys `level_bar_track_color`, `level_bar_edge_color`, `level_bar_height`.
- Strings live in `data/run.json` `ui.hq`: `legend_benefits`, `level_purpose`, `over_budget_title`, `over_budget_line`, `run_note_*`.

*Fixed*
- qa's first verdict was a FAIL: D1, the Wizard HQ header overflowed and clipped on the right (introduced in 2ce9722). Fixed in 2015bbf; qa N1/N2/N4 fixed in the same commit; re-check PASS (1bd8084).
- e933d48: `tl5_presets` now covers the new presets (`run_start_note` carries an `unchecked_reason`; screen-preset count 12 -> 15).

*Docs and process*
- README: UX2 bullet, the older "Last verification" lines now name the bot-sim command (`-Rooms 20 -Seed 3`) next to its hash.
- ARCHITECTURE: shared level bar, run-start note, `stale_kind` "budget".

*TL7: `--run-seed` seeds the hand* (commits e562b40, fix 200a2d3, qa 285c864 FAIL then 6b89ac8 PASS, `docs/reviews/2026-12-07-tl7-qa.md`)

*Fixed*
- **`--run-seed=N` now also fixes the starting hand** (e562b40). Before, two launches with the same seed drew different hands, because card shuffles, status rolls and camera shake used an unseeded RNG. Now `RunController.begin` re-seeds them each room from the run seed and the room's stream index (`room_rng_seed`), so a room repeats and different rooms differ. Launches without `--run-seed`, Try again and the sims are unchanged (seeding only applies while `Player.default_rng_seed` is negative).
- qa's first verdict was a FAIL: choosing a class or the start-screen option re-begins the run with the live seed and cleared the seeded flag. Fixed in 200a2d3 (the flag survives a re-begin on the live run's seed); re-check PASS (6b89ac8).
- **Reload soak tool** (b57f3d9): `tools/reload_cycle.gd` looked up the Try again button by a path from before META3b, so the soak printed OK but exited 1. Path corrected.

*Docs and process*
- **[Director decision] D61 = as proposed, D62 = C** (2026-12-07). D61: Rogue gets Assassin + Thief (Shadow cut); Fire gets Destruction + Phoenix (Smoke cut); Wizard gets Battlemage + Elementalist, and until Water exists the Wizard's class-side pick offers Battlemage alone with a skip (option (a)); Water's two come with Water. D62: both picks follow an act boss; after act 1 the player picks any 1 of the 4, after act 2 one of the other side's 2. Recorded in GDD section 6 "Final selection" and BUILD_DEPTH section 15.
- Director playtest notes of 2026-12-07 were triaged into UX3, D63, D64 and the MD1 inputs (see `docs/RESOLVED.md`).

## 2026-12-04 (META6: measuring an upgraded account)

The sims can now play as an account with passives and Company Benefits, so balance can be measured past the empty account. Sim tooling only: nothing the player sees changes. Commit range 1f84dcb..c049b11. Code c05756a; qa PASS fd5577a (`docs/reviews/2026-12-04-meta6-qa.md`). No new third-party assets, no tag.

*Added*
- **`tools/run_wave_sim.ps1` flags** `-Account early|mid|max`, `-Passives <ids>` and `-Benefits <id:rank,...>` (c05756a). All need `-Run`; `-Account` cannot be combined with the other two. A refusal (unknown preset, missing `-Run`, wrong-class tree) exits 2. Not supported by `run_bot_sim.ps1` or watch mode.
- **`data/sim_accounts.json` + `src/loadouts/SimAccounts.gd`:** per-class account presets following an "average player" rule. Shares: early 150 (trees 110, Benefits 40), mid 500 (300 / 200), max 1200 (620 / 580). Max reaches 310 of each tree's 336 cap, one pick per choice group, with keystones Rogue Unmetered Grievance, Wizard Publish or Perish, Fire Spontaneous Combustion. Presets are validated and legal by `PassiveAllocation.check`. An account is read-only (sets `RunSession.start_passives` / `start_benefits`, never touches a profile) and applies on every run of a multi-run batch.
- **`LoadoutSession.benefit_ranks()`:** returns `{}` in a gated (debug or sim) launch without building or caching a profile. Fixes META5 qa D1 at the source.

*Fixed*
- Both sim wrappers now pass the game's nonzero exit code through, or exit 1 when the game returned 0 on a failure.
- The previously untracked Godot `.uid` files are now committed.

*Result (headline)*
- Wins of 36 (Rogue off / Rogue human / Wizard off / Wizard human): empty 33/17/30/19, early 36/34/36/30, mid 36/36/36/35, max 36 on all four. Suite: 3334 cases in 252 suites.

*Docs and process*
- Game-lead judgment call (not a director decision): GDD section 9a's tries targets are read as a trajectory from a fresh account at about 25 shares a loss, not a per-run rate on one preset (DECISIONS 2026-12-04 "MD1 target").
- README: bot-sim checksum 3476063471 is for `-Rooms 20 -Seed 3`; the bare default gives 3284418030 (qa N3). README gains the account-sim commands.

## 2026-12-04 (META5: Company Benefits and player level)

Account-wide stat ranks bought from the same share wallet, a player level, and a third HQ tab. Design from `docs/META.md` section 5 (director's D58 = A made Benefits spend from the shared wallet). All META5 choices were game-lead or agent calls, none is a `[Director decision]`; calls are in the 2026-12-04 META5 entries of DECISIONS. Commit range 53bac5f..3476063. gameplay-dev META5a daa8dad; ux META5b 0f2ac60; qa PASS 3345ad4 (`docs/reviews/2026-12-04-meta5-qa.md`); playtester smoke 63c1701 (no blocker, `docs/playtests/2026-12-04-meta5.md`). Tag `playtest-2026-12-04-META5` is planned by game-lead at close (not checked here). All five sim hashes are unchanged with no ranks. No new third-party assets.

*Added*
- **Company Benefits** in `data/meta.json` `benefits` (daa8dad): Health plan (+2 max HP, 5 ranks), Performance bonus (+3% damage, 5), Flexible hours (+2% move speed, 3), Lumbar support (-2% on all five slot cooldowns, 3). Rank costs 20/30/40/50/60; all four fully bought cost 580. "Lumbar support" was "Ergonomic chair" in META.md; renamed because that is a relic name.
- **`src/loadouts/Benefits.gd`**: validation, `held`, `buy`, `refund`, `respec_all`, `can_buy`, `rows`, `budget_split`, `level_info`, `parse_flag`. `PassiveAllocation.benefits_held` is now real, so a loadout's budget is wallet minus Benefits. A buy that would push a saved loadout over budget is refused ("Free N shares in <loadout> first").
- **Run start:** ranks are snapshotted into `RunState.benefits` and `benefit_max_hp`, kept on resume; log line "Benefits applied: ...". Benefits are not relics or passives.
- **Player level** = 1 + floor(shares ever earned / `shares_per_level`, 50) (`PlayerProfile.player_level()`).
- **Debug flag** `--benefits=<id>:<rank>+...` (earns nothing; in `RunSave.DEBUG_FLAG_PREFIXES`).
- **Company Benefits HQ tab** (`--hq-tab=3`, 0f2ac60): rank pips, Buy/Refund, pulse, a blocked line, "Respec benefits"; the wallet split in one or two lines; a "Level N: X shares to level N+1" bar on HQ and the start screen; a "Company Benefits (all loadouts)" block in "Your build", which now scrolls in the side panel.
- **Capture:** `--hq-flash=<benefit id>`; presets `hq_benefits_none`, `hq_benefits_ranks`, `hq_benefits_blocked`, `hq_rogue_ranks`. Captures in `docs/playtests/img/meta5/`.
- Tests: suites `meta5a_benefits` (20), `meta5b_ux` (12), `meta5_qa` (13). qa's full run: 3326 cases in 251 suites, 0 failures, 1 error.

*Changed*
- Keystone name and cost now sit beside their own hexagon; the side panel keeps the bought node (0f2ac60).
- `tl5_presets` test pin: menu-screen preset count 8 -> 12.

*Fixed*
- Test isolation (qa D1): a cached `LoadoutSession` profile leaked between `meta4b_fire_tree` and `meta4c_ux` and caused one error; fixed in the tests (3345ad4).

*Docs and process*
- README: HQ section, `--benefits` flag, test commands, last verification. ARCHITECTURE: Company Benefits section, budget note, a corrected tool path, one stale tests line removed. RESOLVED: nothing added.

## 2026-12-04 (META4: the Wizard and Fire trees)

Both classes now have a class tree to spend shares on, and both share a Fire element tree. No new engine hook, no new third-party assets. The sim hashes are unchanged with no allocation (3172486861 / 916264160 / 2427461800 / 3476063471; golden 3529191576). Commit range a9e4d09..5957d1e. gameplay-dev META4a ba0c101, META4b 2e28586; ux META4c ffdba71, 7d7726c; qa FAIL 869cb64, fixed d52ac0f, PASS 37832cf; playtester smoke 00228a0 (no blocker, `docs/playtests/2026-12-04-meta4.md`); rename 5957d1e. Calls: the 2026-12-04 META4 entries in DECISIONS. Tag `playtest-2026-12-04-META4` is planned by game-lead at close (not checked here).

*Added*
- **Wizard tree** `data/trees/wizard.json`, "Wizard: Tenure Track" (ba0c101, fix d52ac0f): 31 nodes (start, 20 small, 8 notable, 2 keystones), full cost 560, cap 60% = 336. Branches Thesis, Departure Lounge, Ward, Tenure. Keystones: Publish or Perish (Thesis), Immovable Object (Ward). Listing: `docs/playtests/wizard_tree_v1.txt`.
- **Fire tree** `data/trees/fire.json`, "Fire: Open Flame Policy" (2e28586), used by both classes: 31 nodes, cost 560, cap 336. Branches Kindling, Controlled Burn, Open Flame, Fire Safety. Keystones: Spontaneous Combustion (Burn +4 stacks, ticks +50% faster, direct damage -10%) and Perpetual Flame (zones last x2, move speed -8%). Listing: `docs/playtests/fire_tree_v1.txt`.
- **HQ buy/refund pulse** (ffdba71): a ring moves outward on buy and inward on refund or respec; the wallet line tints. `HqScreen.motion_reduced` shortens it (a code hook, no setting yet).
- **"Show all N more stats" toggle** with a scrolling list in the build summary. Penalty rows are marked `!` in red-orange; gains are green. The explainer line reads the share values from `data/meta.json` (mini-boss 10 / 20, final boss 40, elite 3).
- **Stat labels** for `zone_duration_mult` and `zone_status_chance`; new `ui.hq.percent_stats` list in `data/run.json`.
- **Capture flags** `--hq-tab=<n>`, `--hq-flash=<node id>`, `--hq-summary=open`; presets `hq_rogue_fire`, `hq_wizard_fire`, `hq_rogue_flash`, `hq_rogue_bleed_open` in `tools/capture_presets.json`. Captures in `docs/playtests/img/meta4/`.
- Tests: suites `meta4a_wizard_tree` (15), `meta4b_fire_tree` (16), `meta4c_ux` (16), `meta4_qa` (3). New checks: no tree node shares a relic or card name; node names are unique across trees. qa's full run: 3276 cases in 247 suites, 1 failure (D2, a `tl5_presets` count, fixed by qa).

*Changed*
- Summary limit (`ui.hq.summary_limit`): 8 -> 6.
- "Coming later" tabs now show only for scopes with no tree (Water).
- Renames for name clashes: Fire notable Hot Streak -> Burn Rate (clashed with a relic); Fire notable `cb_n_dur` Hot Desking -> Standing Desk -> Working Lunch (a card, then a Wizard node); Wizard small `wd2` Office Hours -> Flexible Lunch (a card) (d52ac0f, 5957d1e).

*Fixed*
- Wizard node Marginal Notes never gave Charge: its effect lacked `"target": "self"` (qa D1, d52ac0f).
- `tl5_presets` preset count in its test (4 -> 8) (qa D2, 869cb64).

*Docs and process*
- README: the HQ section and the tree listing and test commands now cover three trees. ARCHITECTURE: HQ and trees sections updated. RESOLVED: nothing added (no director items answered or expired).

## 2026-12-03 (META3c: HQ polish)

The HQ screen now explains itself: stat labels on small nodes, a plain-words cap line, a "Your build" summary, one wallet line, and focus that follows the layout. No balance changes. No new third-party assets. The sim hashes are unchanged (3172486861 / 916264160 / 2427461800 / 3476063471; golden 3529191576). Commit range 303b46d..fa7c494. gameplay-dev eb98ed5; ux beb820b, D1 fixes bcff89c and 50b15a6; qa 302462c (`docs/reviews/2026-12-03-meta3c-qa.md`; full run 3223 cases, 0 failures, 20 min 40 s, counted before `meta3c_qa`); playtester fa7c494 (no blocker, `docs/playtests/2026-12-03-meta3c.md`). Calls are in DECISIONS "META3c calls".

*Added*
- **Stat labels:** small nodes always show a short stat label ("+4% dmg", "+2 HP"). Words come from `data/run.json` `ui.hq` (`stats`, `stat_words`) (beb820b).
- **Explainer line:** "Shares buy passives for this loadout. Each tree takes at most 336 of its 560 shares (60%): the cap. Respec is free." It drops the cap part when the scope has no tree.
- **"Your build" summary panel:** sums the owned nodes' modifiers the way a run stacks them. Penalties (bad for the player) come first and are never folded; a lower-is-better stat counts an increase as a penalty (bcff89c, 50b15a6). Gains follow by size; gains beyond `summary_limit` (8) fold into "and N more stats". Notable and keystone names are listed underneath.
- **New `data/run.json` `ui.hq` keys:** `stats`, `stat_words`, `summary_limit` and `lower_is_better` (prefixes `slot_cooldown.`, `attack_cooldown.`, `attack_interval.`).
- **Passives log line:** at run start, `Passives applied: <tree> <n> nodes (<spend> shares)` is printed per tree (`PassiveStart.applied_lines`). Nothing prints for an empty allocation (eb98ed5).
- **Missing-folder warning:** `LoadoutSession.path_warning` warns and names the path when a named `--profile-path=` or `--loadouts-path=` has a folder that does not exist (a bash `/c/...` path, for example). Verified: a headless launch with `--profile-path=/c/nonexistent_dir/p.json` printed the warning and exited 0.
- Tests: `meta3c` (4), `meta3c_ux` (18), `meta3c_qa` (5).

*Changed*
- **One wallet line** replaces the two: "400 shares in the wallet: 310 used on this loadout, 90 left to spend."
- **Empty trees** are dimmed: "no tree yet. Coming later. Your shares keep."
- **Focus and controller:** arrow-key and controller focus in the tree follows the layout (`HqView.neighbours`).
- **Start screen:** the HQ button is bigger and outlined. Focus returns to the loadout row that opened HQ.
- **Capture tool:** `tools/ux_capture.gd` modes `act_severance` and `act_no_severance` also set a scratch loadouts path (`user://scratch/ux_capture_loadouts.json`).

*Docs and process*
- README: the "bad path fails quietly" note now describes the warning. ARCHITECTURE: the HQ section covers the summary, `neighbours` and the log line. RESOLVED: eyes 74 (expired, defaults kept: the cap explained in words, Wizard "no tree yet" tabs until META4, a short build summary panel).

## 2026-12-03 (META3: the HQ screen)

You can now spend company shares. A new HQ screen buys and refunds nodes on a loadout's class and element trees. Nothing changes in a run that has no allocation, and the sim hashes are unchanged (3172486861 / 916264160 / 2427461800 / 3476063471; golden 3529191576). No balance changes. No new third-party assets. Commit range dbc780e..840c086. gameplay-dev (3a) aac7782, 6b49f49; ux (3b) 10b20a0, d07c925, fd529a2, f34618f, a3e68c8; qa PASS 31d5fee (`docs/reviews/2026-12-03-meta3-qa.md`; full run 3199 cases in 240 suites, 0 failures, about 20 min 30 s); D1 fix 6b3bf20; playtester 684011c (no blocker, `docs/playtests/2026-12-03-meta3.md`). Calls are in DECISIONS "META3 brief calls", "META3a calls" and "META3b calls".

*Added*
- **The HQ screen** (`src/ui/HqScreen.gd`, `src/ui/HqView.gd`; d07c925, f34618f). It shows the wallet and the budget left, and one tab per tree (class, then element), each with a spend-against-cap bar. Node shapes show the kind (start, small, notable, keystone). A tick, plus, padlock or cross shows the state, so state never rests on colour alone. Nodes lost to a fork are greyed, not hidden. Hover or focus reads the node, and a blocked node says why in plain words. Click buys; click an owned node to refund it, allowed only when no other pick depends on it. Respec tree and Respec all are free, with no confirm. A stale allocation (a tree changed, or the wallet fell) shows a notice and a reset button. The Wizard class tree and the Fire element tree show "no tree yet" until META4. Every change saves at once. Space never buys or refunds (it is the Movement card key).
- **Where HQ opens from:** the start screen ("HQ: <loadout>"), and the game-over and victory screens ("HQ: spend your shares", beside Try again on game over, under New run on victory). Leaving HQ from an end screen goes on to the next run (a3e68c8).
- **HQ model** (`src/loadouts/HqModel.gd`; aac7782): a pure model over `PassiveAllocation` with `for_slot`, `state()`, `buy`, `refund`, `respec_tree`, `respec_all`, `reset_stale` and a save sink. The screen holds no rules.
- **Loadout `element` key** (optional; absent means the class's `element_pool`). `LoadoutCheck` gained `allowed_elements`, `element_of`, `element_problems` and `OPTIONAL_KEYS`. `loadouts.json` stays version 1 (aac7782).
- **Run save `element` key** (optional; the run save format stays 2). `MetaShares.run_element` reads it, so tallies by element follow the loadout's element instead of always "fire" (aac7782).
- **Tree node `ui_pos: [x, y]`** (optional layout hint; `PassiveTree` accepts it). `HqView.layout` lays a tree out from its graph when no hints are given (aac7782, d07c925).
- **Launch flag `--open-hq=<n>`**: opens HQ for loadout n (1-based) at the start screen. It is a debug launch, so it earns nothing; it is in `RunSave.DEBUG_FLAG_PREFIXES` (6b3bf20).
- **Tools:** `tools\seed_hq_scratch.ps1 [-Class rogue|wizard] [-Dir] [-NoLaunch]` copies 400 shares plus Bleed Out and Mages Anonymous loadouts into `screenshots\scratch\hq\`, prints the launch args and launches; it never touches real files (6b49f49). Capture presets `hq_rogue`, `hq_rogue_bleed`, `hq_wizard`, `hq_rogue_start` and `hq_game_over` in `tools/capture_presets.json`. A preset can carry `seed_profile` and `seed_loadouts`, which `capture_screenshot.ps1` copies fresh to `screenshots\scratch\<preset>\`, and a `screen` key ("hq" or "start") checked by the TL5 guard. `tools\run_tests.ps1 -Suite meta3a|meta3b|meta3_qa`.
- Tests: `meta3a_test`, `meta3b_test`, `meta3_qa_test` (aac7782, fd529a2, 31d5fee).

*Changed* (display only)
- **The end-screen share rows say "+N shares"** (the boss and severance rows). Before, they showed a bare "+N" (10b20a0).
- **The act screen's severance line counts this act's elites only.** Before, it counted the whole run's. New: `MetaShares.elite_summary_for_act`, `RunController.elite_severance_for_act` and `elite_severance_last_act` (10b20a0).
- **`ui.shares.hint`** (`data/run.json`) now reads "Spend them at HQ, between runs." It shows on the act screen; the end screens show the HQ button instead (10b20a0).
- **Passives bought in HQ apply to the next run started from that loadout.** The playtester confirmed max HP live.

*Fixed*
- qa D1 (non-blocking): `--open-hq` was not a debug flag, so a launch with it could earn and save. It is now in `RunSave.DEBUG_FLAG_PREFIXES`, its skipped test is back on, and the flag is in `threed_c`'s `NEW_FLAGS` (6b3bf20).

*Docs and process*
- README: the HQ section, the `--open-hq` row, the new commands and the test counts. ARCHITECTURE: a new "The HQ screen (META3)" section, the loadout and tree schemas, and the tools list. RESOLVED: eyes 73.
- Testers: pass Windows paths (`C:\...`), not bash `/c/...` paths, to `--profile-path=` and `--loadouts-path=`. A bad path fails quietly (playtester finding; not re-tested here).
- A note on line endings: git stores these four docs as LF; the working copies of `README.md`, `ARCHITECTURE.md` and `CHANGELOG.md` showed a mixed state. Nothing to fix in the repo, so no separate normalising commit.

## 2026-12-02 (META2b: the Rogue tree)

The first passive tree ships. Nothing changes in a normal game: with no allocation nothing applies, and the sim hashes are unchanged. There is no HQ screen yet (META3), so the tree is reachable only through the `--passives` debug flag or a saved loadout's `passive_allocation`. No new third-party assets. Commit range 1fb34ef..ec88fd4. gameplay-dev 8a3033c, d5edf42; qa FAIL ab7be2f, PASS 9b6a6e7; playtester b300a72 (no blocker; bot-driven); game-lead 641942e, 7b19b08, 114f8a6, ff5a6e1, d86f470, ec88fd4 (calls in DECISIONS "2026-12-02 - META2b calls"). qa's full run: 3135 cases in 238 suites, 0 failures.

*Added*
- **The Rogue tree** (`data/trees/rogue.json`, class tree, `spend_cap_pct` 60): 31 nodes (a start node, 20 smalls, 8 notables, 2 keystones). Full cost 560 shares, cap 336. Four branches: Hit and Run, Bleed Out, Grudge Brawler and Survival. Each is a chain of 3 smalls, a 2-way choice-group fork, then a notable behind each side. The keystones, Open Wound Policy (`bl_k`) and Unmetered Grievance (`gb_k`), share one choice group. No legal build reaches more than 4 of the 8 notables (8a3033c).
- **`tools/run_tree_print.ps1 [-Tree rogue] [-Dir res://data/trees]`** (with `tools/tree_print.gd`): prints a tree as a list; exit 1 on a missing or invalid tree. The Rogue listing is saved as `docs/playtests/rogue_tree_v1.txt` (8a3033c).
- **`buff` option `refresh: true`** (`EffectTemplates.gd`, d5edf42). It keeps one modifier per origin, stat and modifier type; a re-cast replaces it and restarts the duration, and a generation counter stops the old timer removing it. `validate_params` rejects a non-bool `refresh` and `refresh` with `consume_on_cast`. The default is unchanged (buffs still stack), so no shipped card or relic changed.
- Tests: `meta2b_rogue_tree_test`, `meta2b_qa_adversarial_test`, `meta2b_qa_refresh_test` (8a3033c, ab7be2f, 9b6a6e7).
- Playtest report `docs/playtests/2026-12-02-meta2b-rogue-tree.md` with screenshots in `docs/playtests/img/meta2b/` (b300a72).

*Fixed* (qa FAIL ab7be2f, fixed in d5edf42)
- Escalation Notice (`gb_n_heavy`) stacked without a bound, so light attacks reached the 0.05 s floor. It now uses `refresh: true`.
- Combo Meal (`hr_n_hit`) stacked up to about +75%. It now uses `refresh: true`.
- Open Wound Policy's text said Bleed can stack "+7" but the hard cap is 10. It now reads "Bleed can stack up to 10".
- A stale comment on the `meta2a_tree` shipped-trees test was corrected (ab7be2f).

*Docs and process*
- README: the Rogue try-it lines for `--passives` (Bleed and heavy spam; both verified to launch headless, exit 0, not played), the `run_tree_print.ps1` command, and the `docs/META.md` row (META1, META1b, META2a and META2b are built). ARCHITECTURE: the META2a section now covers the shipped tree and `refresh`, the tools list and the `trees/` row. Nothing new for RESOLVED.md.

## 2026-12-02 (META2a: passive tree format, caps and choice groups)

No player-visible change, no tree content ships, no new third-party assets. Commit range ab6ad2b..c019eae. gameplay-dev 9588f5b, 615fdb5, 8502f7f, 20938ee, D1 fix c019eae; qa PASS 84b8dd2; game-lead a83c506, 5fb5ad0 (calls in DECISIONS "2026-12-02 - META2a calls"). Sim hashes unchanged. Suite: 3078 cases in 234 suites (qa full run, 19 min 32 s, 0 failures); 3102 in 235 with `meta2a_qa_test`, all green after c019eae (not re-run in full).

*Added*
- **Passive tree format and validator (META2a).** A tree is one file, `data/trees/<id>.json`: `{id, name, scope: class|element, owner, spend_cap_pct 50..75, nodes[]}`, with start / small / notable / keystone nodes, links, optional `cost` and `choice_group`, and relic-format effects. The validator checks two-way links, one start node with everything reachable, a cap below the full cost, choice groups of 2 or more, no triggers on a small, no node that copies a relic's rule, and no `per_run_stat`. These enforce the trade-off rule (GDD section 8, META.md 3a). New: `PassiveTree`, `TreeDatabase` (9588f5b). No tree ships; a missing `data/trees/` means no trees.
- **Node costs.** Optional `data/meta.json` `node_costs`: small 10, notable 30, keystone 60 (new; no costs existed). The start node is free (9588f5b).
- **Loadout allocation v2 and the legality check.** `PassiveAllocation.check` returns `{ok, problems, messages, spend, caps, total}` for the rules `unknown_tree`, `unknown_node`, `duplicate`, `scope`, `adjacency`, `choice_group`, `cap` and `budget`; also `can_add` and `budget_for(profile)` (wallet minus Benefits) (615fdb5).
- **Passives at run start.** `PassiveStart.apply`, called from `LoadoutStart.apply`, writes a `RunState.passives` and `RunState.passive_max_hp` snapshot that is saved with the run. Notables and keystones run in a separate `PassiveRules` RelicManager under RunController: not relics, not on the relic HUD, nothing created with no allocation. An illegal allocation applies no passives and logs a warning (8502f7f, 20938ee).
- **Debug flags** `--passives=<tree>:<node>+<node>` (`;` between trees; skips only the budget rule; a bad allocation exits 2 naming the rule) and `--passives-dir=<dir>` (trees from another directory, for example `res://tests/fixtures/trees_valid`). Both are debug flags and earn nothing (8502f7f).
- Tests: `meta2a_tree_test`, `meta2a_allocation_test`, `meta2a_apply_test`, `meta2a_qa_test` (qa, 84b8dd2), the fixture tree `tests/fixtures/trees_valid/test_tree.json`.

*Changed*
- **`passive_allocation` goes from v1 to v2:** `{version: 2, trees: {<tree>: [node ids]}}`. A v1 entry migrates to empty; v3 or later, or a v1 with extra keys, is now a loadout entry problem (615fdb5).

*Fixed*
- `PassiveTree.node_cost` counted a non-numeric `cost` by raising an engine error; it now counts 0, and the validator still reports it (D1, c019eae).
- Missing suite `.uid` files committed (84b8dd2).

*Docs and process*
- README: the `--passives` and `--passives-dir` flags and `node_costs`. ARCHITECTURE: new section "Passive trees and allocation (META2a)". Nothing new for RESOLVED.md.

## 2026-12-02 (META0 close, META1b: elite severance)

Player-visible: elites now pay shares. Commit range 9072f09..3a81362. gameplay-dev 934c8f6, ux 98b429b, qa PASS 5336446, playtester smoke fe156c9 (no blocker; `docs/playtests/2026-12-02-meta1b-smoke.md`). No new third-party assets. Sim hashes unchanged. Suite: 3034 cases in 230 suites (qa full run, 19 min 21 s), 3035 in 231 with `meta1b_qa_test`.

*Added*
- **Elite severance (META1b).** Each elite beaten in a real run banks `shares_per_elite` shares at the kill, once per run and elite. New value in `data/meta.json`: 3 (there was no severance before). The marker is written first, so a resume cannot pay twice. Elite-tier event fights pay; normal fights do not. Kills made before this change are not back-paid. Same earn gate as META1: debug launches, sims, scenarios and headless runs earn nothing; `--profile-path=` scratch files do (934c8f6).
- New API: `PlayerProfile.bank_elite`, `MetaShares.elite_summary`, `RunController.elite_severance()` returning `{count, per_elite, total}`. `act_summary()` has no severance key; the act screen reads `elite_severance()` (934c8f6, 98b429b).
- Screens: the act screen shows "Severance: 2 elites, +6 shares"; the game over and victory rows show "Severance (2 elites): +6". "Shares earned this run" now includes severance. Strings are in `data/run.json` `ui.shares` (98b429b).
- `tools/ux_capture.gd` modes `act_severance` and `act_no_severance`. Run in this pass: `act_severance` saved a PNG, exit 0 (98b429b).
- `meta1b_test` (gameplay-dev) and `meta1b_qa_test` (qa, 5336446).

*Changed*
- **[Director decision] D58 = A, D59 = A, D60 = B (2026-12-02), plus a trade-off rule.** One wallet, shares spendable on any tree (D58). Shares are the node costs (D59). Elites also pay a small severance (D60). Trees must force trade-offs: a spend cap per tree ("about 50-75% of the tree"; default 60%, [PROPOSED]) and choose-one splits at forks and keystones. Spending is still not built. Recorded in GDD §8 and §14 and `docs/META.md` §2, §3, §3a, §4 (21767d1). META0, the meta design pass, is closed.

*Fixed*
- `meta1_test` no longer reads the real `user://profile.json` (934c8f6).

*Docs and process*
- Eyes 72 (the META1 share lines and tone) expired at META1b's close; default kept (as built). Archived in `docs/RESOLVED.md`.
- README: "Elite kills are counted, not paid" corrected; severance capture commands added.

## 2026-12-02 (TL6, tools sitting)

No player-visible change, no tag, no new third-party assets. No `src/` or `data/` changes, so sim hashes are unchanged. Commit range e4f2764..fabf512. Code: a355745, 7f28284, 9db17a3. qa: PASS (no commit): 104 cases across 9 targeted suites, all passing; the full suite was not re-run. Suite total expected 3024 in 229 (3021 plus 3 new `tl5_presets_test` cases); not re-measured.

*Added*
- `tools/run_tests.ps1 -Suite <name>` runs one suite. It accepts `x`, `x_test`, `x_test.gd` or `unit/x_test.gd`, case-insensitive. An unknown suite name exits 2 with an error. qa ran `-Suite tl5_presets`: 8 of 8 passed, exit 0 (a355745, 7f28284, 9db17a3).
- `RUN_TESTS_DRYRUN=1` makes `run_tests.ps1` print the Godot command line and exit 0 without running it (9db17a3).
- `tools/capture_screenshot.ps1 -ReplaceExtra` (the old replace behaviour of `-Extra` with `-Preset`) and `-PrintArgs` (print the resolved game args and exit 0 without launching).
- Preset `game_over_shares`: the game over with the boss share line, the run total and the wallet. It uses a scratch profile (`user://scratch/shares.json`) and never touches the real `user://profile.json`. The scratch wallet grows across captures; delete the file for a fresh one.
- Preset guard in `tests/unit/tl5_presets_test.gd` (5 cases to 8): every run-mode preset with an empty scenario must carry either a `node_type` that resolves on the right act's map, or a non-empty `unchecked_reason`, not both and not neither. Unchecked presets are capped at 8 on purpose. Six carry one today: `map_start`, `removal_screen`, `bd2_relic_elite`, `bd2_relic_room`, `bd2_relic_swap`, `sacrifice_giveup`. The ps1 ignores `unchecked_reason`, `node_type`, `leads_to` and `chest`.

*Changed*
- `run_tests.ps1` parses its arguments by hand (no `param()` block). `-?`, `-h`, `-help`, `--help`, `/?`, unknown arguments and a bare `-Suite` print usage and exit 2 without launching Godot. A plain run with no arguments still runs everything (9db17a3).
- `capture_screenshot.ps1 -Preset X -Extra ...` now merges into the preset's extras. When both give the same `--flag=`, the explicit value wins and is appended at the end. Before, `-Extra` replaced the preset's list.

*Removed*
- Preset `map_beat_skip` (stale since UX1d). One `tl3b_capture_test` case that read it was replaced; that suite has 13 cases.

*Docs and process*
- README: the one-suite command, the `-Extra` merge rule, the `game_over_shares` row, the preset fields, and the new test counts. The `map_beat_skip` row is gone. ARCHITECTURE: the preset schema line, the tools list and the `-Extra` gotcha are updated.
- Correction: the first TL6 hand-back claimed `-?` was safe. A `-?` check had in fact started the full suite (PowerShell bound it to a built-in parameter); game-lead killed that run and 9db17a3 fixed the script. game-lead's DECISIONS entry in c0280bd, which accepted `-?` with exit 0, was wrong and was removed in aeb645d.
- Fixed a stray carriage-return typo in the README's `run_map_print.ps1` command.

## 2026-11-30 (MER1, the room-9 merchant and "money"; D57 = D)

**META0 and META1: company shares earned and saved**

No new third-party assets. Commit range d51e1ff..315cb88. Code: 2c7c6ea, 241a002 (gameplay-dev), 501c6e7 (ux-designer). qa: PASS (00f9f36, `docs/reviews/2026-11-30-meta1-qa.md`). Playtester smoke: no blocker (6ce7902, `docs/playtests/2026-11-30-meta1-smoke.md`). Suite: 3021 cases in 229 suites expected (3014 in 228 was measured by qa before the last follow-up; the new total is not re-measured). In this docs pass the three META1 suites were run on their own: 36 cases, 0 failures. Sim hashes unchanged.

*Added*
- `docs/META.md` (META0, game-lead, docs only): a proposal for the between-run layer. Shares per boss 10 / 20 / 40, passive trees of 30-40 nodes with node costs 10 / 30 / 60, Company Benefits as the account layer, profile version 2, slices META1 to META6. Nothing in it is decided: questions D58 to D60 are open with the director. `CLAUDE.md` now lists it under game-lead's docs.
- [Director decision] (2026-11-29, GDD section 8): company shares, won from bosses, are the between-run currency. META1 builds the earning and saving half of it. Spending is not built (META2 on).
- `data/meta.json`: `shares_per_boss` for `mini_boss_act1`, `mini_boss_act2` and `final_boss` (the amounts are in the file). `src/loadouts/MetaConfig.gd` validates it, and `Main` checks it at every run start (a bad file is a `push_error`, and no boss pays) (2c7c6ea).
- `src/loadouts/MetaShares.gd`: the banking rules. A boss kill pays its shares once. An elite kill (also an event's elite fight) is counted, not paid. Runs have no element yet, so the element is `DEFAULT_ELEMENT` ("fire") (2c7c6ea, 241a002).
- `user://profile.json` is now version 2. It keeps `runs_finished` and adds `shares_wallet`, `shares_earned {total, by_class, by_element}`, `bosses_defeated` (per boss key), `elites_defeated {by_class, by_element}` and `benefit_ranks {}`. A version 1 file migrates with zeros and keeps a `.bak`. New `PlayerProfile.can_earn()`.
- Only a plain launch (no debug flag) earns, or a launch that names a `--profile-path=` scratch file (that file is then the profile). Any debug flag, sim, scenario, headless or script launch earns nothing and writes nothing, so tests and tools never touch the real profile.
- No double pay: `RunState` has `shares_paid` and `kills_counted` (saved). `RunSave.patch_markers` writes the marker into the existing save at the kill, so quitting and choosing Continue cannot pay twice. Hooks: `RunController._finish_room` and `_finish_event_fight`.
- Act screen after a mini-boss kill shows "+N shares", "<boss>, terminated. Their shares go back to the company employees. You are one, technically." and "Wallet: N shares", and only right after the kill (`ActScreen.show_act(summary, fresh_kill)`, so a Continue into the same act does not repeat it). The end screens show a row per boss ("<boss>, terminated" / "+N"), "Shares earned this run" and "Wallet". With no boss killed: "No executives terminated. Their shares stay put." Boss labels: "Head of Facilities", "Corporate Raider", "The Overly Enthusiastic Guardian". Strings are `ui.shares` in `data/run.json`, built by `src/ui/ShareText.gd` (501c6e7).
- Follow-up: a one-line hint under the wallet, "Spend them at HQ. HQ is under construction.", and a blank-line gap before the share block on game over (86a690a).
- Tests: `meta1_test` (18 cases), `meta1_ux_test` (15), `meta1_qa_test` (3). Screenshots in `docs/playtests/img/meta1/` (d66869c). ad92b14 committed stray `.uid` files.

*Fixed*
- `tests/unit/map3_ux_test.gd` asserted "coin" in `spend_line`, which UX1e changed to "room 9". The test now expects "room 9" (155f2f1).

*Docs and process*
- README: test baseline, `data/meta.json`, the profile v2 shape and who earns, the capture recipe for a game over with a share line, and the `-Preset` / `-Extra` gotcha. ARCHITECTURE: a "Shares and the profile (META1)" section.

**TL5, tools sitting: run-mode scripted input and capture presets**

No new third-party assets. Commit range 1ab7031..7bbc448. Code: 5ac0c4c. qa: PASS (89b2e49, `docs/reviews/2026-11-30-tl5-qa.md`). Suite: 2985 cases in 226 suites expected (2980 in 225 plus the 5 cases of `tl5_presets_test`; the docs pass did not re-run the full suite, only that new suite: 5 cases, 0 failures). Sim hashes unchanged.

*Fixed*
- `tools/capture_screenshot.ps1` split every `-Extra` element at every comma, so `--press=0.15:a,1:b` reached the game as one step plus stray args. It now splits only at a comma followed by `--`, so a `--press` list or `--run-auto-choose=a,b` goes in `-Extra` intact. The UX1e smoke report had blamed ScriptedInput; that was wrong (5ac0c4c).
- Stale preset ids in `tools/capture_presets.json`: `merchant_shop`, `merchant_shop_poor`, `merchant_removal` -> node 32 (acts=1, seed 54); `event_screen`, `event_screen_requires` -> node 21 (seed 3); `rest_dig` -> node 19; `map_mid` adds `--run-auto-choose=relic_skip`; `map_room9` -> node 34 with `relic_skip` and `-After 3.0`; `map_chest_large` -> seed 2, room 3; `map_chest_medium` -> seed 157, room 8. Preset descriptions say `$` for money, and two `tools
un_map_print` backslashes that JSON read as carriage returns are fixed.

*Changed*
- `src/debug/CaptureArgs.gd`: a bare stray `<t>:<action>[:<hold>]` arg now sets `press_error`, and the launch exits 2 with "stray press step". Valid arg forms are unchanged.
- Presets take optional keys `node_type`, `leads_to` and `chest` (the ps1 ignores them). A preset with `--run-node` must carry `node_type`. `map_beat_skip` stays as it was (stale since UX1d, read by `tl3b_capture_test`).

*Added*
- Preset `merchant_pickable`: `--run-seed=54 --run-node=30 --run-clear-after=1 --run-auto-choose=skip`, `-After 4.0`.
- `tests/unit/tl5_presets_test.gd` (5 cases): presets with a `node_type` resolve through `MapGenerator` to a node of that type; the `merchant_pickable` recipe; no "gold" in preset descriptions; the stray-step guard; the ps1 split.

*Docs and process*
- README: `-Extra` and `--run-auto-choose` descriptions use the new split rule, the preset table is updated, and a one-suite test command is documented. ARCHITECTURE notes the split rule, the stray-step refusal and the preset keys.

**UX1e, room-9 merchant readability (from the MER1 smoke check)**

No new third-party assets. Commit range 67893f1..c90f967. Code and data: f5656b8 (before captures), 52ed117 (changes). qa: PASS (4a00bbb, `tests/unit/ux1e_qa_test.gd`, 3 cases, `docs/reviews/2026-11-30-ux1e-qa.md`). Playtester smoke: ab140ed (`docs/playtests/2026-11-30-ux1e-smoke.md`, no blocker). Suite: 2980 cases in 225 suites expected (the docs pass did not re-run it). Sim hashes unchanged (3172486861 / 916264160 / `-Plan` 2427461800, bot sim 3476063471, map-on golden 3529191576).

*Changed*
- Map spend line (`ui.map.spend_line`, `data/run.json`): "Spend your money at the merchant (the square with the coin)." -> "The merchant is always in room 9. Spend your money there."
- Map hover for the merchant: "Merchant: spend money on relics, cards or a card removal" -> "Merchant: always in room 9. Spend money on relics, cards or a card removal".
- Map legend: "Gold ring: you are here." -> "Bright ring: you are here." This reverses game-lead's MER1-C call to keep "Gold ring" (DECISIONS 2026-11-30), because "gold" now reads as money.
- `MapNodeButton`: the merchant node is no longer dimmed (it was alpha 0.5) while it cannot be picked yet. It gets a `#ffd23f` outline, from an optional `merchant_outline_color` key with a code default (not in `data/ui.json`). Other node types are unchanged.
- `RunOptionCard.shop_price_state` has a new mode "blocked" for the reason codes `none_removable` and `removal_blocked`: the removal tile's `$50` draws grey with no coin at minimum deck.

*Added*
- Captures in `docs/playtests/img/ux1e/`: before/after at 1152x648 and 1366x768, plus the playtester's `pt-map_pickable-*`.

No new third-party assets. Commit range 4692d26..78b3eeb. Code and data: gameplay-dev 4692d26, 610612e (A) and 31bb006, 7eceaee, 015f21b..84065b2 (B, measurement); ux-designer 4554002, a361e76, 04d1f16, 83cb772 (C). qa: PASS (b9fc596). Playtester smoke check: a0971a6 (`docs/playtests/2026-11-30-mer1-smoke.md`). Suite: 2977 cases in 224 suites expected (2975 in 223 measured, plus the 2 cases of qa's `mer1_qa_test`; the docs pass did not re-run it). The four sim hashes are unchanged. Plan: ROADMAP "MER1, the room-9 merchant".

**Added**
- Optional per-type key `exactly` in `data/map.json`: a type with it is placed on exactly that many nodes of its one room and is never drawn by weight. `MapConfig` accepts only `exactly` 1, a one-room window and a type that is not a fixed room. The placement is redrawn on each generator attempt (4692d26, 610612e).
- Tests: `tests/unit/mer1a_room9_merchant_test.gd` (6 cases: one merchant in room 9 of every act over a seed sweep, none in rooms 1-8, reachability, a pre-MER1 save keeps its map). qa's `tests/unit/mer1_qa_test.gd` (2 cases) fails if lowercase "gold" appears in any data string (b9fc596).
- `tools/wave_sim.gd` prints a new `merchant arrivals (MER1-B)` line per run (output only).
- 16 before/after capture pairs in `docs/playtests/img/mer1/` (HUD, map, merchant, poor merchant, removal list, reward, event, act summary, at two sizes).

**Changed**
- [Director decision] D57 = D (2026-11-29): each act has exactly one merchant, in room 9, and none in rooms 1-8. Before, a merchant could draw in rooms 4 to 9, at most one on any route. Merchant on the route, act 1 / 2 / 3: `relic` 0.47 / 0.47 / 0.68 -> 0.97 / 0.97 / 0.98; `first` 0.23 / 0.25 / 0.32 -> 0.37 / 0.38 / 0.37; `safe` 0.22 / 0.24 / 0.28 -> 0.35 / 0.36 / 0.34. Every map-on map is redrawn; pre-MER1 saves keep their saved map.
- Map sweep, seeds 1001-4000: 0 failures. Worst attempts per act 421 / 341 / 751 -> 275 / 313 / 486 (of 2000).
- `GOLDEN_HASH_MERCHANT_ON` (`map1_qa_test`) 1726783216 -> 3529191576, because every map-on map is redrawn. The four sim hashes (3172486861 / 916264160 / 2427461800 / bot sim 3476063471) are unchanged.
- SIM1 at 72 runs (MER1-B, measurement only; no gate tripped, nothing tuned), wins: human Rogue / Wizard 41 / 35 -> 38 / 32; off Rogue / Wizard 65 / 67 -> 63 / 61 (floors 62 / 60, so a margin of 1 each). Relic medians (Rogue / Wizard): `relic` 14.0 / 14.0 -> 15.0 / 14.0; `safe` 5.0 / 5.0 and `first` 8.5 / 9.0 unchanged. Median leftover money (off bot): `relic` about 315 -> 24, `first` about 615 -> 425, `safe` about 380 -> 345. Merchant reached at least once (Rogue / Wizard of 72): `relic` 68 / 66 -> 71 / 71, `first` 42 / 41 -> 54 / 53, `safe` 44 / 47 -> 53 / 53. Money on arrival at the merchant: about 220 in act 1 and 330-580 in acts 2-3. Details: ROADMAP MER1-B.
- [Director decision] D57 = D, "money": player-facing "gold" now reads `$N` (a361e76, 83cb772). Proper names such as Golden Handshake, code identifiers and data keys keep "gold". The text lives in `data/run.json` and `data/relics/liquidate_assets.json`, plus UI fallbacks. Strings, old -> new:
  - `%d gold` / `+%d gold` (price, HUD badge, map badge) -> `$%d` / `+$%d`; map label "Gold" -> "Money".
  - Merchant line "Spend your gold, then leave. You have %d gold." -> "Spend your money, then leave. You have $%d."; item and removal formats `%s - %d gold`, `Remove a card - %d gold` -> `%s - $%d`, `Remove a card - $%d`.
  - "Need %d more gold" -> "Need $%d more"; "Not enough gold" -> "Not enough money"; swap and removal lines "It costs %d gold..." and "Removing a card costs %d gold..." -> `$%d`.
  - Removal detail "Each removal costs %d more." -> "Each removal costs $%d more." (83cb772).
  - Events: "Gain %d gold" / "Lose %d gold" -> "Gain $%d" / "Lose $%d"; the requirement "Needs %d gold (you have %d)" -> "Needs $%d (you have $%d)".
  - Act summary "HP %d of %d, %d gold, relics: %d" -> "HP %d of %d, $%d, relics: %d".
  - Map hovers "Combat: pick 1 of {cards} cards, {gold} gold" -> "..., ${gold}" (same for Elite and Mini-boss); "Merchant: spend gold on relics, cards or a card removal" -> "...spend money on...".
  - Liquidate Assets: "for every 50 gold you have spent" -> "for every $50 you have spent".
- Money stays in the run: it never converts into the between-run currency (company shares, GDD section 8) and gets no new sink.

**Docs and process**
- Eyes 71 (Thesis Defense's big hit) expired at MER1's close with the default kept: both cards as built. It moves to `docs/RESOLVED.md`.
- README: MER1 test baseline, MER1-B SIM1 rows, `exactly` notes, `$` strings in the preset table, the merchant examples (seed 54 with `--acts=1` is node 32), and a repair of three README lines where a stray carriage return broke the `tools\run_wave_sim.ps1`, `tools\run_offer_report.ps1` paths. ARCHITECTURE: the generator's `exactly` placement.

## 2026-11-29 (BAL1, balance; D56 and D57)

No tag, no new third-party assets. Commit range 918f2c4^..52e2d2d. Code: gameplay-dev b5be991, 918f2c4, f7d6b03, bd57e85, c347780; the rest are results-only commits and game-lead docs. qa: PASS (434f492, `docs/reviews/2026-11-29-bal1-qa.md`). Suite: 2969 cases in 222 suites, 0 failures (qa measured; was 2966 / 221). The `-Plan` wave-sim hash changed (see Changed); the other three are unchanged.

**Added**
- `tools/shop_report.gd`: prints each relic's share of first merchant stocks per act (`--seeds=1000`, optional `--class=`), calling the real `Merchant.draw_stock`; test `tests/unit/bal1a_shop_report_test.gd` (b5be991).
- A test that `tiers.boss` has no stat fields (918f2c4).

**Changed (balance)**
- Normal enemy `attack_damage` in `data/enemies.json`: melee_chaser 5.0 -> 5.25, ranged_shooter 4.0 -> 4.25, fire_resistant_golem 9.0 -> 9.5 (bd57e85). `enemy_stats_5d_test` follows the new values (c347780).
- `tiers.elite.hp_multiplier` in `data/run.json` 2.0 -> 2.5 (bd57e85).
- Effect in the sim (72 runs a row): human Rogue 46 -> 41 wins (ceiling 42), human Wizard 44 -> 35 (ceiling 40), off Rogue 68 -> 65 (floor 62), off Wizard 67 (floor 60). Won runs got under 3% longer; elite rooms +8-13%. Sim seconds count room time only, so the sim cannot check the 15-20 minute target. Margins are thin (see `docs/STATE.md`).
- Request for Quotation moved from relic tier 1 to tier 2, and its price 80 -> 120 (f7d6b03). Its shop share by act 1 / 2 / 3: 70 / 13 / 10% -> 35 / 42 / 38% (qa, 1000 seeds). Liquidate Assets and As Per the Attached Document are each 35-42% in every act. Relic medians are unchanged (`relic` 14.0, `safe` 5.0).
- The `-Plan` wave-sim hash (`-Seed 1 -Seconds 30 -Plan`) 1317880580 -> 2427461800, from the `attack_damage` retune (bd57e85). Hashes 3172486861 / 916264160 / 3476063471 are unchanged.
- Measurement, no balance change (BAL1-A1/A2): at 72 runs a row, before BAL1-C, human Rogue was 48 (ceiling 42) and human Wizard 44 (ceiling 40), both over; the off rows were 67 / 67. Several old outliers were noise and were dropped, and parity with relics is no longer a target (DECISIONS "BAL1-A2 triage"). Median leftover money (off bot): `first` about 600-630, `safe` about 380-400, `relic` about 300-330.

**Fixed**
- Deleted the dead `hp_multiplier`, `armor`, `resistance_floor` and `resistance_cap` fields under `tiers.boss` in `data/run.json`; the boss takes its stats from `data/bosses.json`. `Enemy.apply_tier` and `RunConfig` no longer expect them (918f2c4). Hashes unchanged by this step.

**Docs and process**
- [Director decision] D56 = A (2026-11-28): no Battlemage rework. The deck `wizard-ward-battlemage` stays as it plays, and the spellblade design becomes the Battlemage subclass, built in Milestone 4. BD3c is dropped. Recorded in GDD sections 4a, 5 and 6, BUILD_DEPTH W-D and the ROADMAP.
- [Director decision] D57 = D (2026-11-29): leftover money stays in the run and never converts or gets a new sink. "Gold" is called money (`$`) in player-facing text from slice MER1 (code identifiers keep `gold`). Company shares, won from mini-bosses and the final boss, are the between-run currency (GDD section 8); the two currencies never mix. One merchant per act, in room 9 only and nowhere else (GDD section 9). Slice MER1 builds this; it is planned, not built (fec2556).
- Process: the SIM1 gate now runs at 72 runs a row at the same rates (`docs/MAP.md` section 11.4; DECISIONS "SIM1 gate at 72 runs"). Before: 36 runs a row.
- Process: BAL1-A was split into A1 (SIM1 rows, attribution) and A2 (baselines, ranked list) after a cutoff (DECISIONS "BAL1-A split").
- Process: BAL1 was re-briefed as four `safe to chain` sittings (DECISIONS "BAL1 brief"). Old eyes 61 (Thesis Defense's big hit) was re-asked as eyes 71.
- README refreshed: suite count, the `-Plan` hash, the 72-run SIM1 baselines, the new shop report, the `--quit-after` exit code (0), and a new "Last verification" entry. ARCHITECTURE: the `tiers.boss` notes and Request for Quotation's shop share.

## 2026-11-24 (UX1d, the map never picks a room; director play notes)

No tag, no new third-party assets. Commit range d7f6298..1c2bee7. Code: ux-designer 638b787, c41a17f; qa 1c2bee7 (`docs/reviews/2026-11-24-ux1d-qa.md`, PASS; screenshot `docs/playtests/img/ux1d/map_single_option_5s.png`). Suite: 2966 cases in 221 suites, 0 failures (qa measured). Sim hashes unchanged.

**Changed**
- [Director decision] The map never picks or starts a room on its own, even with one path left (GDD section 9, `docs/MAP.md`). This reverses game-lead's UX1b call. The one reachable node stays highlighted and focused; Enter or a click starts it (638b787).
- Removed UX1b's single-option beat: the beat code and `human_session`/`automated_session` in `src/ui/MapScreen.gd`; `map_screen.auto_advance_seconds` (old value 1.0) from `data/ui.json` and `src/ui/UiConfig.gd`; `beat_line`/`beat_hint` from `data/run.json`; the `automated_session` line in `tools/wave_sim.gd`; `tools/probe_human_session.gd` and `tools/ProbeHumanSession.tscn` (deleted) (638b787).
- An audit found no other between-room screen that starts a room without a press (638b787).

**Added**
- `tests/unit/ux1d_test.gd` (5 cases); `tests/unit/ux1b_test.gd` lost its 11 beat cases (638b787, c41a17f).

**Docs and process**
- [Director decision] Battlemage is a Wizard subclass (GDD section 6). He said the current `wizard-ward-battlemage` deck "feels fun, synergies working". Whether the BD3c rework still runs is now open as D56 (d7f6298).
- [Director decision] A larger boss rotation, more than one boss per act, is preferred (GDD section 10); it is planned at content planning after Milestone 4 (d7f6298).
- The director played `playtest-2026-11-23-M4b` and his notes are recorded in d7f6298. Eyes 68 to 70 answered "keep" (see `docs/RESOLVED.md`). The vision check round 2 and a timed run are still open.
- Capture tip from qa: `tools/capture.ps1 -Preset map_mini_boss -After "5.0"` shows the single-option map idle; explicit parameters override the preset. The `map_beat_skip` preset is stale (its beat is gone) and stays until a tools sitting retires it, because `tests/unit/tl3b_capture_test.gd` reads it.
- README and ARCHITECTURE updated to match (beat paragraph, probe tool, `any_key` wording, preset rows, suite count).

## 2026-11-23 (UX1c, display polish)

Display only: gameplay numbers and the four sim hashes are unchanged (3172486861 / 916264160 / 1317880580 / 3476063471). No tag, no new third-party assets, no director decisions. Commit range 0371dd0..76be1c5. Code: ux-designer 0371dd0; qa 91dfbe4 (`docs/reviews/2026-11-23-ux1c-qa.md`, PASS); playtester smoke 76be1c5 (`docs/playtests/2026-11-23-ux1c-smoke.md`, NO BLOCKER). Suite: 2972 cases in 220 suites expected, not measured (the last full run, 2965 in 219, was before qa's guard fix and 7 new cases).

**Added**
- Performance Review readout: the pause relic list shows "Now: +N max HP" for a relic that has given max HP. It also covers Mandatory Wellness Pack. New `RunRelics.max_hp_text`; the string is `data/run.json` `ui.relic.max_hp_now` ("+%d max HP") (0371dd0).
- Crowd HP bars: overlapping enemy bars stack upward into rows. New `src/ui/HpBarLayout.gd` (layout math) and `src/ui/HpBarStacker.gd` (node); `EnemyHpBar` registers with the stacker. New `data/ui.json` `hp_bars` keys, validated in `UiConfig`: `stack_row_height` 0.3, `stack_gap` 0.04, `stack_max_rows` 5 (0 = off), `stack_smooth` 14 (0371dd0).
- Capture scenarios `ux1c_strip` and `ux1c_hit` in `data/scenarios.json`. `ux1c_hit` cannot reliably time the 0.15 s flash (0371dd0).
- Tests: `tests/unit/ux1c_test.gd` (13 cases), `tests/unit/ux1c_qa_test.gd` (7 cases) (0371dd0, 91dfbe4).
- Captures: `docs/playtests/img/ux1c/` (16 before and after PNGs), `docs/playtests/img/ux1c-smoke/`.

**Changed**
- Player hit flash colour (both classes): `Player.HIT_FLASH_COLOR` Color(1, 0.3, 0.3) to violet Color(0.65, 0.35, 1.0). `HIT_FLASH_DURATION` stays 0.15 (0371dd0).
- Card slot plates denser: ready `slot_plate_ready_color` `#0d080b50` to `#0d080bb0`; cooling `slot_plate_cooling_color` `#0d080bc0` to `#0d080bee`. An enemy under the strip is dimmed, not hidden. Camera framing is not changed (deferred: it is feel) (0371dd0).

**Fixed**
- `tests/unit/slice5_qa_test.gd`: guard cases for the four new `hp_bars` keys. The suite was red (4 failures) as handed off, because the guard needs a bad-value case for every key (91dfbe4).

**Docs and process**
- qa found: the readout is keyed on `RunState.relic_max_hp`, so Mandatory Wellness Pack also gets a "+4" line (game-lead to keep or restrict); ready and cooling plates now differ less in tone (the cooling cue is dimmer text and the bar colour). Smoke: the readout shows only on pause; the bar tower plus status text is tight at 1152x648 for a pile of 7; the violet flash was not seen in motion. Eyes items 68 to 70 are still open in `docs/OPEN_ITEMS.md` (smoke says keep on all three).
- qa committed `tests/unit/tl4_qa_test.gd.uid` (91dfbe4).

## 2026-11-23 (TL4, watch-mode fidelity and TL3b nits)

Tooling only: no game data, balance or game-rule changes, no tag, no new third-party assets, no director decisions. Commit range 0eeb22f..f072262. Code: 3103566, 92e9342, 1106a39, 4e2b9d2, 84d3cf3; qa f072262 (`docs/reviews/2026-11-23-tl4-qa.md`, PASS). Suite: 2952 cases in 218 suites, 0 failures (from qa; was 2869 at HP1 and 2813 at TL2 in the README). Headless is unchanged: hashes 3172486861 / 916264160 / 1317880580 / 3476063471, SIM1 human Rogue 25, Wizard 19, off 34 / 34.

**Fixed**
- Watch mode cadence (3103566): the bot now decides once per physics tick at 60 Hz of game time at any `-Scale`, in watch mode only. Physics ticks are 60 x scale, the steps cap is max(8, 2 x scale), and input is unbuffered; all three are restored at run end. Before: about 15 decisions per game second at `-Scale 4` (14.9 measured); now about 60 (59.6-60.0). The watched off-preset Rogue (`-Route first`, seeds 1-4) won 2/4 at `-Scale 4` before; it wins 4/4 at `-Scale 4` and at `-Scale 1`.
- `ScriptedInput` (`--press`) carries its position across a scene swap instead of replaying from t=0, which fired bound actions twice (1106a39; TL3b nit 1).
- `capture_screenshot.ps1 -AtBossAttack` exits 2 at once when there is no boss (it needs a `boss*` scenario key or `--run-room=` / `--run-node=`); it used to wait out a 90 s anchor timeout (3103566, kept in 92e9342; TL3b nit 3).
- Removed the unreachable `leveraged_dash` alias from `tools/boss_attack.ps1` (3103566; TL3b nit 4).

**Added**
- `run_wave_sim.ps1` switches: `-DecisionLog` (prints `DECISIONS room N:` lines), `-NoVsync` (`--disable-vsync`), `-LegacyCadence` (the old behaviour, for A/B runs only).
- `tools/job_guard.ps1` (`Add-KillOnCloseJob`): `capture_screenshot.ps1` and `run_wave_sim.ps1` join a kill-on-close Job Object, so a hard-killed wrapper takes Godot with it. Exit codes are unchanged. `tools/run_tests.ps1` is not covered (4e2b9d2, 84d3cf3).
- Tests: `tests/unit/tl4_watch_cadence_test.gd`, `tl4_job_guard_test.gd`, `tl4_qa_test.gd`, support scripts `tests/support/job_guard_probe.ps1` and `job_guard_check.ps1`; `tl3b_capture_test.gd` extended, including a test that seed 1's act 1 boss offer includes `burnout_syndrome` (1106a39; TL3b nit 2).

**Changed**
- `src/main/Main.gd`: one debug line in `_setup_debug_capture` (sets `carry_across_swaps`).

**Docs and process**
- README: watch-mode cadence note, new switches, job guard section, caveats (run watched runs one at a time: parallel runs share `user://run_save.json`, warn, and can exit 1 on a won batch; dot-running a wrapper in an interactive shell puts that shell in the job), counts updated. A won `-Scale 1` watched run takes about 9-10 minutes of wall clock; the README said about 30 minutes.
- Not verified: watched Wizard and human-preset win rates at the new cadence; the `-LegacyCadence` A/B arm was not re-run by qa.

## 2026-11-23 (TL3, tooling hygiene: TL3a + TL3b)

Tooling only: no game data, balance or game-rule changes, no tag, no new third-party assets. Commit range 307b8f5..9c5cbb7. Code: TL3a 293572a, 1dccbc5, bfeec3a; TL3b d6122ba. qa: TL3a a5201fa (`docs/reviews/2026-11-23-tl3a-qa.md`), TL3b 5bcb17a (`docs/reviews/2026-11-23-tl3b-qa.md`), both PASS; suite 2937 cases in 215 suites (as reported in the handoff; not re-run in this docs pass). Sim hashes and SIM1 unchanged (qa).

**Added**
- Log isolation (TL3a): every tool runner (`tools/sim_log.ps1`, `Get-ToolLogArgs`) and every Godot-spawning test (`tools/tool_log.gd`, `ToolLog.args`) passes `--log-file`, so engine logs go to `logs/sim/<name>-<time>-<pid>.log` (gitignored, newest 60 kept) and never to `user://logs`; a sim can no longer push a played game's log out of Godot's log window. New rule: a new Godot-spawning `OS.execute` in a test must pass `ToolLog.args` (293572a, 1dccbc5, bfeec3a).
- `tools/watch_text.gd` (`WatchText`): the watch log's wording and argument rules (TL3a).
- `--run-hp=N` (debug, first run only): start the run at N HP, whole number from 1, capped to max HP; a bad or repeated value exits 2. In the debug-flag list, so the save is untouched (d6122ba).
- `--press=<t>:any_key`: a raw F13 tap for "any key" screens such as the map beat; no hold time (d6122ba).
- `capture_screenshot.ps1 -AtBossAttack` accepts an attack id or its label name (`ground_pound` is `slam`); a bad name exits 2 and lists the valid names (new `tools/boss_attack.ps1`) (d6122ba).
- Capture presets `act_transition_hurt` (`--run-hp=8`) and `map_beat_skip` (proves the map beat's key skip) (d6122ba).

**Changed**
- Watch log (TL3a): a bare `--watch-shots` exits 2; "HP at end" is the current HP on a loss; BOSS and CROWD lines show the run-wide room and the act room; crowd shots are numbered `NN-crowded-fight.png` instead of one overwritten `crowded-fight.png`.
- Preset `act_transition` now takes the boss relic (Burnout Syndrome on seed 1), because that screen has no skip; the old `relic_skip` stalled there (d6122ba).

**Docs and process**
- Header comments of `tools/run_wave_sim.ps1` and `tools/pool_formulated.ps1` now cover `-FormulatedOff` and the `route=` / `off=` fields (TL3a).
- After pulling, run `godot --headless --path . --import` once (new `class_name` scripts).
- README: `--run-hp`, `any_key`, `-AtBossAttack` names, the two presets, the watch-log section and an "Engine logs" note. ARCHITECTURE: the TL3a and TL3b tool and debug-hook notes.
- Known nits left for the next tooling sitting (qa 5bcb17a): `press any_key` logs twice when the tap swaps the scene; the `act_transition` test checks the preset string only; the `leveraged_dash` alias is unreachable; `-AtBossAttack` with no boss attack waits for the anchor timeout and can orphan the Godot child if the wrapper is killed. TL3a qa: child logs are not pruned (fixed names, bounded); parallel children of one test share a log name.

## 2026-11-21 (SIM2a, formulated bot; SIM2a-4)

### Slice SIM2a-4, removal guard for the formulated bot (bot tooling only, no game data or game code changes)

Commit range ba86ffc..f6c9db1. Code ba86ffc, 598b26e, bbdcb09. qa f6c9db1 (PASS, `docs/reviews/2026-11-21-sim2a4-qa.md`; suite 2913 expected: 2911 measured + 2 qa cases).

**Fixed**
- The formulated removal scorer stripped Wizard starters (the SIM2a cause of the Wizard drop). `src/debug/FormulatedShop.gd` now has a guard, with starters read from `CharacterDatabase.starting_deck` (no ids): the last non-curse card of a slot type never goes; a starter scores the better of the current deck and the starting deck's profile; a card cannot go while the deck holds no more copies than the starting deck; merchant `buy_removal` gives no margin when nothing can go. Helpers `is_last_of_slot`, `is_protected_starter`; `FormulatedBot.parse_off`, `off_label` (ba86ffc, 598b26e, bbdcb09).

**Changed**
- `FORMULATED RUN` gains `route=` and `off=`; `tools/pool_formulated.ps1` groups by profile, class, preset, route and off (older logs pool as `-`). The bad-profile error text now says `-BotProfile`.
- `-FormulatedOff` without `-BotProfile formulated` now warns and is ignored; `tools/run_wave_sim.ps1` fails on any WARNING line, so it exits 1 in that case.
- Tests: `tests/unit/sim2a4_test.gd` (9 cases), `sim2a4_qa_test.gd` (2, f6c9db1).

**Results** (wins of 36; Rogue human / Wizard human / Rogue off / Wizard off), old -> new
- formulated 23/14/35/33 -> 22/25/36/34; `-Route first` 25/18/36/34 -> 24/17/-/31; shop off (human) 23/21 -> 26/25; Wizard removals off 24 -> 24. Flag off unchanged (hashes, SIM1 Rogue 25 / Wizard 19).

### Slice SIM2a (below)

### Slice SIM2a, build-aware "formulated" bot (bot tooling only, no game data changes)

Commit range 89d5a4e..1c5250f. Code 89d5a4e, 2ee9665, ce0c54b, 552b116, 87b944b. qa 1c5250f (PASS, `docs/reviews/2026-11-21-sim2a-qa.md`; suite 2902 cases, 0 failures).

**Added**
- `-BotProfile plan|report|formulated` for the wave sim (needs `-Run`): `formulated` drafts, routes, shops and removes against the deck's archetype and casts with PlanPolicy; `plan` is the control row; `report` is today's behaviour with the report printed (2ee9665, ce0c54b). New: `src/debug/DraftPolicy.gd`, `FormulatedBot.gd`, `FormulatedRoute.gd`, `FormulatedShop.gd`.
- `-FormulatedOff shop,removal` attribution switches (an unknown part exits 2), and a per-death `FORMULATED DEATH` line (87b944b).
- `FORMULATED RUN` per-run line and FORMULATED SUMMARY; `tools/pool_formulated.ps1` pools three seed logs into a 36-run summary (2ee9665).
- Tests: `tests/unit/sim2a1_test.gd`, `sim2a2_test.gd` (552b116). Suite is now 2902 cases.

**Fixed**
- SIM2a-1 correction: its drafter was written but never called by the sim, so the SIM2a-1 numbers did not measure it. It was wired in SIM2a-2 (ce0c54b).

**Results** (wins of 36, pooled seeds 1/13/25; Rogue human / Wizard human / Rogue off / Wizard off)
- off 25/19/34/34; plan 27/25/36/33; formulated 23/14/35/33; formulated `-Route first` 25/18/36/34; shop off 23/21 (human); removals off 22/24 (human).
- Cause of the formulated Wizard drop: the formulated removal scorer strips Wizard starters. Follow-up: SIM2a-4.
- Leftover gold median is 317 to 391 even with spending.
- The README SIM1 human `-Route first` baselines are now Rogue 25/36 and Wizard 19/36.

**Docs and process**
- `docs/OPEN_ITEMS.md` now advises the director to play from a separate worktree or with no agent running: his game closed on its own on 2026-11-20 while sims ran from the same tree (cause unknown; logged in STATE Known issues) (e51fcaa).
- Recorded director feedback (2026-11-20, partial run, source 008f756): the loadouts change is nice; he built his first deck and enjoyed the Bleed Rogue. The game closed on its own in act 1, room 6 (cause unknown). His autosave survived.

## 2026-11-20 (HP1, UX1b, setting and tone; Milestone 3 review, D55, UX1a, BD3b)

### Slice HP1, max HP relics

Commit range 4633c02..HEAD. gameplay-dev dd4f802, efe7c58, a55dde2. qa 5c516d8 (PASS, `docs/reviews/2026-11-20-hp1-qa.md`, plus `tests/unit/hp1_qa_test.gd`). game-lead 3701cf5, ef74297.

**Added**
- **[Director decision] D55 = B (2026-11-20) is built:** two neutral tier 1 relics, sources elite, relic_room and merchant (`data/relics/`). Their values are defaults for BAL1 to tune.
  - `wellness_pack`, "Mandatory Wellness Pack": +4 max HP, and heals 4 when gained. Flavor: "A stress ball, a granola bar and a pamphlet. You are the stress ball."
  - `performance_review`, "Performance Review": +1 max HP, and heals 1, for each elite room cleared after you own it. Not retroactive; mini-bosses and elite fights inside events do not count; no cap. Flavor: "Exceeds expectations. The expectations were to not die."
- **Engine:** `src/run/RunMaxHp.gd` (pure statics); `RunState.relic_max_hp` `{relic_id: boost}`, saved (an old save loads it empty, no save format bump); a relic modifier `{stat: "max_hp", additive}` applied by the run layer (`RunState.add_relic`, `give_up_relic`) and skipped by `RelicManager`; a new effect template `gain_max_hp {amount}`, allowed only in relic triggers on `room_cleared` (`CardSchema` and `EffectTemplates` reject it elsewhere).
- **Tests:** `tests/unit/hp1_max_hp_relics_test.gd` (18 cases) and qa's `tests/unit/hp1_qa_test.gd` (6 cases: merchant buy, cap swap, clamp).

**Changed**
- `RunController._finish_room` calls `RunMaxHp.on_room_cleared`; `_sync_relics` pushes the run's HP to the live player. The relic badge pulses exactly once per elite clear.
- Losing the relic (give-one-up) removes its boost, floors max HP at `events.min_max_hp` (`data/run.json`) and clamps HP; HP that was healed stays.
- Catalog pins: `bd2b_relics_test` Rogue offer pool 19 -> 21 and Wizard 20 -> 22; `map2b_relics_test` `extra` 11 -> 13 (Rogue) and 12 -> 14 (Wizard).
- **SIM1 baselines** (`-Run -Route first`, pooled seeds 1/13/25, 36 runs; old -> new):
  - human Rogue 19 -> 25 (above the DF1 ceiling of 21; waived for HP1 by game-lead and carried to BAL1);
  - human Wizard 20 -> 19;
  - off Rogue 35 -> 34;
  - off Wizard 31 -> 34.
- qa's attribution (human Rogue): relics removed 19, effects zeroed 24, built 25. About 5 of the +6 is the offer reshuffle from two more relics in the pools, and about +1 is the max HP, which is within noise (36 runs, SD about 2.9). BAL1 should re-read it with more seeds.
- Relic medians: Rogue `first` seed 25 7.5 -> 7.0; Wizard `relic` 14.5 / 13.5 / 14 -> 15 / 14 / 14; the rest unchanged. Seed hashes unchanged.
- Suite: 2869 cases measured by gameplay-dev; 2875 expected with qa's 6 (unverified, not re-run in this pass).

**Docs and process**
- **[Director decision] Eyes 66, the humor line (2026-11-20, 3b1d924):** the line holds. No slurs; no punchline that is a real-world group's ethnicity, religion, disability, gender or sexuality; no real people or brands. Crude and dark are fine. In-world groups are fair game: NPCs can stereotype the game's classes and elemental affinities, like office gossip ("Fire people are always so hot-headed"). Recorded in GDD section 11 and `.claude/agents/story.md`.
- Eyes 67 (the UX1b run-screen changes) expired at HP1's close with the default kept: all three as built. See `docs/RESOLVED.md`.

### Slice UX1b, run-screen readability

Commit range 5ddd3b0..HEAD. ux f7d895e, c40ccdd, 7100d50, 86eaf8c, 820d6a4, b64bba0, adf2e8a (two sittings), then fixes 69fafd7 and 57660d4. qa: c7269ea (fixed a stale `w1a_test` colour pin), b7b102c (FAIL: B2 watch mode ran the map beat, B3 crowd digits overprinted), 6386562 (re-review PASS, `docs/reviews/2026-11-20-ux1b-qa.md`). Playtest 2ae2d92 (`docs/playtests/2026-11-20-ux1b.md`, no blocker). Calls: `docs/DECISIONS.md` "UX1b calls" and "UX1b playtest triage". Display and run-screen flow only: the four state hashes and SIM1 are unchanged. Suite 2819 -> 2851, 0 failures. No third-party assets were added. The director has not played UX1b (eyes 67).

**Added**
- **First-time status names:** the first time a status shows on any enemy, its name ("Bleed") appears over it for 3 s, once per launch (`StatusStackLabel`, `data/ui.json` `intro_seconds`). The red triangle the playtester asked about was the Bleed pip.
- **Single-option map beat:** when exactly one node is reachable the map shows for 1 s (`map_screen.auto_advance_seconds`) with the node highlighted, then picks it. Any key or click skips; pause holds it. Human sessions only: `tools/wave_sim.gd` sets `MapScreen.automated_session`, so bots, SIM and watch mode skip it. New strings `ui.map.beat_line` and `beat_hint` (in `data/run.json`).
- **Crowd number ring:** in a pile of 6+ enemies (`crowd_min` 6, `crowd_radius` 3.0) damage numbers move to a ring around the pile (`crowd_margin` 2.6, `crowd_front_drop` 2.3), one lane per damage type (`crowd_type_order`, `crowd_lane_lift` 0.85) with a bump to a free lane. The heal number sits beside the pile. All keys are under `data/ui.json` `damage_numbers`. Read-only `Enemy.live_positions()` added.
- **Tooling:** capture-only scenario `ux1b_crowd` (`data/scenarios.json`: 7 idle melee enemies, Burn and Bleed, an Area card cast twice, a Healing Potion at 2.2 s); probe scene `tools/ProbeHumanSession.tscn`; captures in `docs/playtests/img/ux1b/` and `ux1b-playtest/` (`boss-banner-recheck-*` supersedes `boss-banner-*`).

**Changed**
- **Class colours** (`data/characters.json`; each is above an RGB distance of 0.45 from all 13 enemy colours, checked by a test): Rogue #338ce6 (blue) -> #1fd6c4 (teal); Wizard #8a4fe0 (purple) -> #f4f1ff (ivory).
- **Number heights** (`data/ui.json`): `spawn_height` 1.9 -> 2.9, `rise_distance` 1.2 -> 0.5, stack label 3.5 -> 4.1, IMMUNE 3.3 -> 4.6. Crowd tuning in the fix sitting: ring margin 1.7 -> 2.6, front drop 1.8 -> 2.3.
- **Act screen heal line:** "You recover N HP. Rests are on the map." -> "+N HP (act heal 30%)" (`data/run.json` `ui.act.heal`). N is the applied heal clamped to max; the percent is read from data (`acts.start_heal`); hidden at full HP.
- **Capture presets** (`tools/capture_presets.json`): `map_room9` now captures at 1.3 s; `map_mini_boss` is `--run-auto-choose=skip`, `after` 1.7; `map_act2` is `--run-room=12` with `skip`, `after` 1.6.
- `StatusStackLabel.setup()` now ends with a refresh. Tests that assert a lone Bleed label must call `StatusStackLabel.reset_intros()`.

**Fixed**
- **`[Arm n]` / `<Res n>` overprint** (carried from UX1a): numbers merge on the spawn point (`DamageNumber.merge_anchor`), armored hits of any type share one key, numbers pinned under the boss bar drift down, and a new number is clamped before its first drawn frame. qa's guess (no camera on the first frame) was not the cause; `Juice` also falls back to the world viewport camera.
- **Boss attack banner covering numbers:** the boss bar clamp keeps a number's top edge below the whole bar block (`half_height_px`).
- **qa B2:** watch mode ran the map beat (`human_session()` was true for a scene-hosted WaveSim); fixed with the explicit `automated_session` opt-out. **qa B3:** crowd ring numbers overprinted and the heal number landed on bars; fixed with lanes per type, a free-lane bump and `heal_spot`.
- `w1a_test` pinned the old Rogue colour; it follows the data colour now (c7269ea).

**Docs and process**
- README: capture preset rows, `ux1b_crowd`, the map beat, the probe; the Rogue `-Acts 1` SIM1 boss median is now 35.9 s (was 34.5 s; human 40.6 s, was 41.9 s).
- Eyes 65 expired at UX1b's close, default kept (`docs/RESOLVED.md`). Eyes 66 and 67 are open in `docs/OPEN_ITEMS.md`.

### [Director decision] Setting and tone (415e217)

- **[Director decision]** The world is a modern-day metropolis where magic is real (SF/NYC vibes, office jobs, most people attuned to an element). Humor is edgy and lightly offensive; the heroes are lazy and self-deprecating. Tone references: Borderlands 1-3, South Park: The Fractured But Whole, Disco Elysium. Recorded in `docs/GDD.md` section 11 ("Tone", "Setting"), section 14 item 10 and section 15, and in `.claude/agents/story.md` and `art.md`. The story and art roles stay dormant.
- Class names will be modernized later (the Wizard may become the "IT Wizard"; not final). Nothing is renamed yet.
- game-lead set a default working line for "lightly offensive" for the story role (eyes 66; `docs/DECISIONS.md` "Setting and tone recorded").

### Earlier on 2026-11-20

The sections below are the earlier work of the same date.


### Milestone 3 review, D55 and UX1a

Commit range 3a46fc6..63492cb. UX1a: ux 1abef8c, qa PASS e732d2e (`docs/reviews/2026-11-20-ux1a-qa.md`), playtest b06a637 (`docs/playtests/2026-11-20-ux1a.md`, no blocker). No third-party assets were added. The BD3b section below is the earlier work of the same date.

**Added**
- **Capture-only scenario `ux1a_boss_statuses`** in `data/scenarios.json` (ux 1abef8c): a boss with Burn and Bleed, 20 relics, a Fire deck, auto attack on. Run with `godot --path . -- --scenario=ux1a_boss_statuses`.
- **Element word pill** (1abef8c): element-pool cards show a "Fire" pill, keyed on pool data (`data/pools.json` `kind` and `tag`), so Kindling and Hot Head are not told apart by colour alone.
- **[Director decision] D55 = B** (cc75f62; GDD section 9): max HP can grow during a run through two relics, a flat boost (starting +4) and +1 max HP per elite beaten. Old: max HP could only go down in a run (two events lowered it) and nothing raised it. Not built yet; new slice HP1 in `docs/ROADMAP.md`, values tuned in BAL1.

**Changed**
- **Relic procs pulse their HUD badge** (1abef8c) instead of floating the relic's name in the field. Buff cues (for example Spiteful Ward) still float.
- **Relic badges:** size 30 -> 40 px, font 15 -> 18 (`data/ui.json`). The `xN` burst counter is a strip along the bottom of the badge, no longer a pill over the letters. 20 relics (the cap) fit as 5 x 4 at 1152x648.
- **Damage numbers:** armored `[n]` -> `[Arm n]`, resisted `<n>` -> `<Res n>`, and they spread sideways so the two do not print over each other (new `data/ui.json` key `damage_numbers.style_spread`, 1.3 m). Display only: amounts and timing are unchanged.
- **Swap pills:** "Swap: free" is hidden on ready cards and while swaps are locked; the curse swap line is hidden while locked.
- **Milestone 3 closed** after game-lead's fresh-session review (0c384cb; `docs/DECISIONS.md` "Milestone 3 review"). Watch mode at `-Scale 4` is not evidence of difficulty (headless SIM1 disagrees). The max HP drops in the milestone playtest came from the Complacency Trap event. Milestone 4 order: UX1a -> UX1b -> HP1 -> SIM2a -> BAL1 and BD3c. SIM2's "formulated" profile is pulled forward as SIM2a. Map single-option auto-advance is game-lead's call (UX1b).

**Fixed**
- Nothing in UX1a was a bug fix. Known gap: `[Arm n]` and `<Res n>` can still overprint in the first frame after a hit (qa, `docs/reviews/2026-11-20-ux1a-qa.md`, cause not found); passed to UX1b.

**Docs and process**
- Tests: suite 2819 cases, 0 failures (2813 + 6 new UX1a cases); the four sim hashes are unchanged (qa).
- Eyes items 62, 63 and 64 expired at UX1a's close, defaults kept (see `docs/RESOLVED.md`). D55 archived there.

### Slice BD3b

Commit range bc463f5..41c0bc9 (committed 2026-11-18 to 2026-11-20). Brief bc463f5. Sittings: BD3b-0 (ux polish) bc463f5..ddb0d1b; A (engine: scale, conditions, Charge) 0436585..e9dfacf; B (buff triggers, line zone, chain depth) 070ffd6..23370fe; C1 (7 Wizard cards) 1865109..97acc3d; C2 (5 relics and the engine work behind them) 65be0d9..8fe0560, verified in 069f3ef (C2's hand-back was lost; the work was checked from the commits); D1 (pool tag to data, sim caster) b9b3687..0477a81; D2 (plan bot plays Charge and Ward) 7d1b197..c678b24; D3 (tuning) 16b1e81..76001b1; ux d39b156..9040ef4. qa PASS 664bfec (`docs/reviews/2026-11-19-bd3b-qa.md`). Playtest a454d6d (`docs/playtests/2026-11-19-bd3b.md`, no blocker). D54 recorded 41c0bc9. Design: `docs/BUILD_DEPTH.md` section 14. Calls: `docs/DECISIONS.md` entries "BD3b brief" through "D54 recorded". Tag: `playtest-2026-11-20-BD3b`. No third-party assets were added (`docs/ASSETS.md` is unchanged). The director has not played BD3b.

### Added
- **Seven Wizard cards, all `starter`** (C1 ffdc2be, 009cadc): Thesis Defense (Keystone, Payoff, Attack: Single, damage scales with Charge), Footnotes and Literature Review (Primers: each cast gives 3 Charge), Citation Needed (Attack: Single, scales with the Projectile cards in the deck), Hostile Feedback (Attack: AoE, a second hit below 50% HP), Spiteful Ward (Keystone, Utility, armor buff with a nova when an enemy hits you), Sick Day (Recovery, heal plus short armor). Numbers live in `data/cards/`. Two debug decks: `wizard-thesis` (archetype W-B) and `wizard-ward-battlemage` (W-D); `mixed-wizard` now holds the new cards. The Wizard's full pool goes 39 -> 46 cards.
- **Five relics** (C2 65be0d9, 79a74f0): Exit Strategy (Movement cards leave a short line of fire), Thorned Boundary (with bonus armor, melee attackers are stunned and take a share of the hit back), Reading List (Charge stacks higher), Filing Cabinet (swapping a dead Utility or Movement card costs no cooldown), Hot Streak (Fire casts reset the Attack: AoE cooldown). All sourced from elite, relic room and merchant, not `starter`.
- **Charge** (A aa3e3c2): a new self status of the new `counter` type. It stacks, has no damage of its own, and drains after a while (`stacking.decay_after`). Data in `data/statuses.json`.
- **Engine, for data to use** (A d2f31c7, aa3e3c2, a01d834; B 6758827; C2 65be0d9, 79a74f0):
  - effect `scale` block (damage or heal grows per Charge stack or per matching card in the deck, optional cap, optional consume);
  - conditions `self_stacks_at_least`, `deck_count_at_least`, `hp_below` (A), `has_bonus_armor` and `cast_within` with a `count` (C2);
  - buff triggers (a buff can carry triggers that fire effects on events, for example Spiteful Ward's nova), a line zone along a dash path, and a chain-depth guard carried by delayed hits (B);
  - `player_damaged` now carries the attacker and a melee flag; `at: attacker` triggers; a trigger-level `condition`; `scale` by the event's amount (relics only); the stat `swap_penalty_mult.<slot>` (C2).
  Details and file names in `docs/ARCHITECTURE.md`.
- **Pool `tag` in data** (D1 b9b3687): `data/pools.json` gains `"tag": "Fire"` on the Fire pool, so the tag a pool puts on its cards is data, not code. Behaviour is unchanged. Every Fire card now carries the "Fire" tag (C2 79a74f0).
- **HUD readouts** (ux d39b156..9040ef4):
  - a Charge counter ("Charge 6/10", with a drain line, gold at the cap) and a Spiteful Ward row (timer, live bar, a flash and a floating "Spiteful Ward x3" when it fires) under the dodge pips; the rows are always reserved, so the relic row does not jump (the Rogue has a small empty gap);
  - slot pills: the live scale value ("+10/Charge: +60" short form at 1024x600, "+10 per Charge, now +60" at 1600x900), "Below 50% HP", a bonus-armor line, a cast-count line, and "Swap: free" (shows when the swap price is zero); at most 2 pills, priority curse, scale, reason, swap;
  - the pause relic list shows a "Now:" line for Liquidate Assets;
  - new `data/ui.json` keys `status_*`, `chip_hide_pool_tags`, `scale_color`, `pill_max`, `relic_now_color`; new `data/run.json` keys under `ui.status_readout`, `ui.slot_condition`, `ui.effect.condition`, `ui.relic.now_format`, plus `ui.effect.scale` and three condition strings (A) and `ui.start_screen.preset_title` (A, replaces the hardcoded "Preset deck", qa N2 from 3d).
- **Capture tooling:** `UxCapture` modes `loadout_editor_open`, `loadout_editor_plan_full`, `slot_names` (BD3b-0), `bd3b_hud`, `bd3b_hud_fired`, `bd3b_fire_offer` (ux) and the preset `bd3b_fire_reward`. Captures are in `docs/playtests/img/bd3b0/` and `docs/playtests/img/bd3b-ux/`.
- **Tests:** suite 2796 cases in 202 suites. New suites include `bd3b_*_test.gd` and, from qa, `bd3b_qa_test.gd` (a keyboard walk across the one-row relic buttons, a 24-character name in an editor tab, and a static scan that fails on any `CombatEvents.<signal>.connect(func` lambda in `tests/unit`).

### Changed
- **BD3b-0 polish, the 3d playtest list** (bc463f5..ddb0d1b, all 9 items; item 8 was not reproduced at first, then was at 1152x648):
  1. The cursed slot's swap hint shows the price: "Shift+E swaps (2 s)" (`slot_condition.curse_swap_timed`, price read from `data/run.json` `curses`).
  2. The starter relic is named for 4 s under the relic chips at run start ("Starter relic: <name>", `relic_start_hold` 4.0 in `data/ui.json`); it shows for any relic held at room 0, including debug `--relics` starts.
  3. The editor explains Plan in one line (`plan_explain`). `plan_empty` text old -> new: "Nothing planned. Reward and locked cards go on the plan; you will see them marked in rewards and shops." -> "Nothing planned yet."
  4. Editor tabs show the draft's name and an "unsaved" word (`tab_unsaved`) instead of "1. Empty".
  5. Default loadout name "Loadout %d" -> "%s loadout %d" (for example "Rogue loadout 2"). A blank name is filled with the default on Save; it no longer blocks it.
  6. The plan box fits at 1024x600: editor columns 3:2 -> 5:4, relic buttons in one row (Left/Right move between them, not Down), the plan as one paragraph.
  7. The collection list resets to its top on open and on a tab change.
  8. Slot names keep their second line below 720 px (958fdba): `TextFit.fit` gains a `max_height` argument (default 0 = unlimited) and `TextFit.line_count` counts a measured line wider than the width as wrapped. It first did not reproduce at 1280x720; it did at 1152x648.
  9. The detail strip shows keywords (right of the name) and slot-mates (one line).
- **Balance and text (old -> new):**
  - Office Supplies and Bureaucratic Red Tape `rule_text`: "... stuns the target for 0.5 s." / "... stuns enemies within 3 m for 1.5 s." gain "(halved on elites)" (A a01d834). Text only; the relics' data is unchanged.
  - Hostile Feedback damage 12 -> 13 and Literature Review 13 -> 14.5, against the design sketch, forced by `CardDamageRule` (C1).
  - Thesis Defense per Charge +1.5 -> +10 (so a cast at 6 Charge does 67 base damage, and 157 with Reading List's 15 stacks); Footnotes and Literature Review give 2 -> 3 Charge per cast; cc:All Staff bolt damage 6 -> 3, with its `rule_text` "6-damage bolt" -> "3-damage bolt" (D3 8115904). D3 tried Thesis 24 per Charge and Charge `decay_after` 8 and a Spiteful Ward nova on every hit first; the final state keeps `decay_after` 4 and the nova on `player_damaged` only, because a nova on the player's own hits took the SIM1 human Wizard to 24-26/36.
  - `map3b_content_test` relic upper bound per class 26 -> 32 (C2). BUILD_DEPTH section 12.1's "about 22 tier 1-3 relics" is now a floor (Rogue 29, Wizard 30 by game-lead's count).
  - Relic Burn share 25.0% -> 21.1% (4 of 16 -> 4 of 19 relics, with the 5 new ones); Hot Streak was kept because the card offer shares held (79a74f0).
  - Thesis Wizard's late Fire share 32.7% -> 25.8% (C1; target was 5 points lower, met).
  - SIM1 human Wizard `-Route first`: 27/36 after C1 (over the ceiling) -> 20/36 after C2 (at the ceiling). The drop came from C2's data, not from a fix aimed at it (DECISIONS "BD3b-D2 triage" corrects the earlier "machine load" reading).
- **Sim tooling** (D1, D2):
  - the bot sim's caster (`tools/sim_caster.gd`) now has a Hurtbox and a status manager, so plan mode sees Charge, `hp_below` and the other live fields; the plan view gains `self_stacks`, `hp_fraction`, `deck_card_ids`, and later `self_decay_left`;
  - `PlanPolicy` plays Charge (spends at 6 or more stacks, or before decay) and Spiteful Ward (casts it before contact); the wave sim's plan line prints the spender's casts and stacks spent;
  - the offer report gets a Wizard "thesis" bot;
  - D1's melee audit found nothing missing: enemy and boss cones and the boss charge were already marked melee; projectiles, ground aoes, damage over time and zones are not.
- **Measured at qa's review (664bfec):**
  - suite 2796 cases in 202 suites, 0 failures, 0 flaky, 0 skipped, 0 orphans; a full run takes about 23 minutes on a quiet machine (about 90 under heavy sim load);
  - hashes unchanged: 3172486861 / 916264160 / `-Plan` 1317880580 / bot sim 3476063471;
  - SIM1 `-Route first`, 36 pooled runs: human Rogue 19/36 (was 18), Wizard 20/36 (was 16; at the 20 ceiling); off bot Rogue 35/36 (was 34), Wizard 31/36 (was 34; 1 over the 30 floor);
  - `-Route relic` medians (seeds 1/13/25): Rogue 14.5 / 14 / 14; Wizard 14.5 / 13.5 / 13.5, pooled Wizard median 14.0 (mean 13.5); `safe` 5 to 6.5; boss relics exactly 2 per won run in all 24 logs;
  - W-B (Thesis, boss-room form, no relics) boss time 79% of the standard Wizard deck (gate 70 to 130%); removal pain +28% with D3's swap (Thesis -> Overqualified Bolt) and +22% with a Pointy Stick swap (bar +25%); fingerprint against W-A 0.71 with relics (needs 0.6, different top source);
  - W-D (Ward Battlemage) reported, not gated: parity 109%, L1 0.33 against W-B with the same top source, removal pain +1%.
- `[Director decision]` D54 = A, 2026-11-20: Ward Battlemage ships as built and its checks stay informational. The director plays it in the Milestone 3 playtest. His direction for the rework (new slice BD3c, after that playtest): a melee "spellblade" Wizard with higher defense that dives into packs so the ward pays off, short-range single and AoE bursts at about melee range for slightly more damage, and a key relic that makes light and heavy attacks melee. Recorded in GDD section 4a (plus a section 5 note that ranged stays the default), BUILD_DEPTH W-D, ROADMAP BD3c and DECISIONS "D54 recorded". Moved to `docs/RESOLVED.md`.
- `[Director decision]` D53 = B, 2026-11-18: starter relics may also drop as ordinary relics. The four 3d starters keep their elite, relic room and merchant sources; no data change. Recorded in GDD section 4a and BUILD_DEPTH section 4.7 row 6. Moved to `docs/RESOLVED.md`.

### Fixed
- **Buff trigger host without a relay** (B 23370fe): no buff-trigger host is made when the caster has no CombatEvents relay.
- **Sim caster** (D1 0477a81): the bot sim could not see Charge or `hp_below` (no status manager), so any Thesis measurement would have run a Thesis that never scales.
- **A listener leak in tests** (qa 664bfec): `tests/unit/bd3b_test.gd` (BD3a era) connected two anonymous lambdas to `CombatEvents.dash_passed_through` and never disconnected them. They are now named and disconnected. Test side only.
- **C2 test leak** (069f3ef): the C2 test stopped no RelayLog, and the stale listener broke 8 later suites; it now stops it. Three old tag tests got Fire pool tag expectations.
- **A CRLF in a `.gd` string** (ux 9040ef4): a scripted edit turned an embedded newline in `CardSummary` into CRLF, which broke 7 tests. Fixed; qa found no carriage return in any `.gd` file under `src`, `tools` or `tests`.
- **The 3d polish list** above, items 1 to 9, closes the 3d "BD3b-0 polish list" known issue.

### Docs and process
- Eyes item 60 (play the 3d loadouts) expired at BD3b's close with its default kept: the 3d polish list and nothing else, which BD3b-0 shipped. Moved to `docs/RESOLVED.md`.
- **Correction to the 2026-11-18 entry below** (factual fix): its "Known issues" called D53 a conflict with a director rule. The director answered D53 = B on 2026-11-18: starter relics may also drop as ordinary relics, so there is no conflict and no data change.
- Playtest triage (DECISIONS "BD3b playtest triage"): a TL1 movement and aim hold for `--press` goes before the Milestone 3 playtest; Thesis's 67 / 157 hit and a spender sharing a slot with its builders are an eyes item (61) for when the director plays BD3b.
- Process lesson from ux: scripted edits of source files must keep line endings (`.gitattributes` forces `eol=lf` for `.gd`, `.md`, `.json`).

### Known issues, left open
- "Swap: free" shows permanently, and also while swaps are locked (The Micromanager), a false promise; the curse swap line has the same gap (qa, code reading, not run in a scene).
- Two-letter relic badges are unreadable in combat (playtest).
- Kindling and Hot Head show Fire by colour only (orange frame, no Fire chip). The editor's tag line does show it.
- Thin balance margins carried into BAL1: the human Wizard is at its 20/36 ceiling with no headroom; the off Wizard is 1 above its 30 floor; the Wizard `relic` median is 14.0 (seeds 13 and 25 are 13.5); W-B keystone removal pain is +22% to +28% depending on the replacement card (bar +25%).
- W-D fails its own checks (D54 = A: informational until the Milestone 3 playtest).
- `w1a_test`'s bolt-range case failed once in a full run under load (D2) and passed alone and in qa's loaded run; it stays here until it passes a few quiet runs.
- Not verified by qa: real key events on the relic buttons (the focus-neighbour search is tested), a HUD capture with 3 or more relics and no pause panel, any capture at 1366x768, a save round trip with Charge held and Ward live.

### Milestone 3 playtest (c50c360, no tag)

Commit range 02b908a..b813a41. The baseline milestone report is `docs/playtests/2026-11-20-milestone-3.md`, with 16 screenshots in `docs/playtests/img/milestone-3/`. Verdict: no blocker. There is no earlier milestone report, so it is a baseline for later comparison, not a better-or-worse verdict.

### Docs and process
- **Milestone 3 playtest recorded** (c50c360, game-lead's record b813a41). A bot played, not a human, so feel is read from screenshots and logs. 9 windowed watch runs (TL2 watch mode, `-Scale 4`): Rogue and Wizard each won seed 1 with `-BotPreset off`; the human-preset Wizard died by room 9 on all 3 seeds (rooms 2, 9 and 2). Findings are reported in the file and are under game-lead review; game-lead triages them in a fresh session, and none is a decision yet.
- ARCHITECTURE trimmed from 543 to about 393 lines (history and detail that the code headers or README already hold were cut). README: watch-mode note and a Last verification entry for TL1, TL2 and the playtest.

### TL1 and TL2: playtester tooling (no tag)

Commit range 492078f..e408be7. TL1 build 77e3c9d, qa ad617bf (`docs/reviews/2026-11-20-tl1-qa.md`), fix e93ffa3. TL2 build dd13031..0e5875e (3e1c3b6 and 0e5875e are a double commit with the same message), qa 63e0531 and d2218fb (`docs/reviews/2026-11-20-tl2-qa.md`). Calls: DECISIONS "TL1 calls", "TL1 qa triage", "TL2 calls", "TL2 qa triage". Tooling only, so no tag and no gameplay change; the suite is 2813 cases, 0 failures, and the hashes and SIM1 are unchanged. No third-party assets.

**Added**
- **`--press` holds and aim** (TL1 77e3c9d): `<t>:<action>:<hold>` holds an action for `<hold>` seconds (0 < hold <= 120), so the four move actions can be held and two holds at the same t make a diagonal. `<t>:aim_nearest` keeps the aim on the nearest live enemy until `<t>:aim_off` (through `Player.aim_point_override`). The console logs each step with the player's (x, z). `capture_screenshot.ps1 -Actions` takes the same grammar. Tests: `tests/unit/tl1_press_test.gd`, `tests/unit/tl1_qa_test.gd`.
- **Watch mode** (TL2 dd13031): `tools\run_wave_sim.ps1 -Run ... -Shots <dir>` plays whole seeded runs in a window and saves screenshots of the real UI plus a text log (`log.txt`) to `<dir>\<class>-seed<N>\`. Code: `src/debug/WatchMode.gd`, gated on `--watch-shots` in `tools/wave_sim.gd`, so the headless sim is unchanged. Test: `tests/unit/tl2_watch_mode_test.gd`. The log names the map route (0e5875e). Details in the README, "Watch the bot (TL2)".

**Fixed**
- **A `--press` launch could touch the real save** (TL1 77e3c9d): `--press` was not a debug flag. It is now in `RunSave.DEBUG_FLAG_PREFIXES`, so a `--press` launch never reads, writes or deletes the save, profile or loadouts.
- **TL1-1: held keys stuck after a scene swap** (e93ffa3, found by qa in ad617bf): `ScriptedInput` now releases pending holds in `_exit_tree`.

**Docs and process**
- `/shots/` is gitignored (d2218fb).
- No separate playtester smoke check for TL1 and TL2: they are tooling, and the Milestone 3 playtest is the mode's first real use (DECISIONS "TL2 qa triage").
- Eyes item 61 expired at TL2's close with its default kept; see `docs/RESOLVED.md`.

**Known issues, left open (TL2 log nits from qa; none blocks the playtest)**
- A bare `--watch-shots` (no `=`) is ignored by a hand-typed Godot command. The ps1 script cannot produce it.
- "HP at end" is stale on a loss.
- CROWD and BOSS log lines use act-local room numbers.
- `crowded-fight.png` is overwritten by each bigger crowd, so only the biggest survives.

## 2026-11-18 (Slice 3d: loadouts)

Commit range 0a321ad..58c73cc (sittings A and B were committed on 2026-11-17, the rest on 2026-11-18). Five build sittings, then qa and a playtest. gameplay-dev A eea038b..dc39f28, B 41b6b01..501dcd0, C 221768b and 68e38d6..25b010d; ux D 0bc25be..a95c3ac, E 9eef38b..4e7f104; qa 7e22f98 and 0f2a0a2 (PASS: `docs/reviews/2026-11-18-3d-qa.md`); playtest 5520044 (`docs/playtests/2026-11-18-3d.md`, no blocker; the playtester used scripted launches and captures, not hand play). Calls: `docs/DECISIONS.md` entries "3d brief" through "3d playtest triage". GDD section 9 "Loadouts" is the design.

### Added
- **Run counting and a start screen** (C 68e38d6, D 0bc25be, a95c3ac): the game counts finished runs (won or lost, once per run) in `user://profile.json`. Run 1 starts straight away with the class's preset deck. From run 2 a start screen opens after the class pick: the preset, each saved loadout (card count, plan size, starter relic), skipped loadouts with the checker's reason, and "Edit or create a loadout". The last used row is preselected with a "Last used" pill, so one Enter starts the run. Up/Down and Enter, or the mouse.
- **Loadouts** (B 41b6b01, 9b59312): saved in `user://loadouts.json`, limits in the new `data/loadouts.json` (slots per class, copies, deck size, name length). A loadout is a name, a deck of `starter` cards, a plan of `reward` and `locked` cards, and an optional starter relic. Code in the new `src/loadouts/` group; see `docs/ARCHITECTURE.md` "Loadouts (3d)".
- **Card `availability`** (B 41b6b01, `[Director decision]` D52 = A, answered 2026-11-18, GDD section 9): 48 cards are `starter`, 17 are `reward` (every rare and legendary card), and the 3 curses have none. Before, the GDD line said every card that existed on 2026-11-02 is `starter`; that line predated card rarity.
- **Starter relics** (B 41b6b01): `starter` is now a relic source, set on Chasing Paper, Spite Knuckles (Rogue) and Ergonomic Chair, Paperwork Fire (Wizard). See D53 under "Known issues" (corrected 2026-11-20: no conflict).
- **Plan and the "On your plan" pill** (C 221768b, D 0bc25be): `RunState.plan` is saved (optional, empty by default, so a DF1-era save still loads; `SAVE_VERSION` is unchanged). Card offers after a fight and after a mini-boss, and merchant cards, show a green "On your plan" pill when the card is on the plan and not in the deck yet.
- **The loadout editor** (C 68e38d6 placeholder, E 9eef38b, cc13628, 4e7f104): slot tabs, the collection grouped by slot with a Starter, Reward or Locked badge and copy counts, live counts and the checker's own reasons, a plan list, a starter relic pick, and Save, Delete and Back. Up/Down, Enter or click to add, Delete, Backspace, Minus or right-click to remove, Left/Right to switch panels, Esc to go back, Ctrl+S to save. Leaving or switching slots with unsaved edits, and Delete, ask once. Save is blocked while the deck breaks a rule.
- **Launch flags** (A dc39f28, C 68e38d6): `--run-curse-first=<id>`, `--runs-finished=N`, `--profile-path=<file>`, `--loadouts-path=<file>` and `--loadout=<n|preset>` (needs `--loadouts-path`). All are debug flags: the launch never reads, writes or deletes the save, the profile or the loadouts, except the scratch files it names. Bad values exit 2 with "Launch refused: ...". Details in the README launch table.
- **Capture tooling:** preset `sacrifice_giveup` (A dc39f28, the sacrifice relic's give-up step); `UxCapture` modes `loadout_editor_legal` and `loadout_editor_blocked` (E cc13628) and `shop_plan_act2` (qa 7e22f98: a real act 2 shop whose plan holds rare and legendary cards).

### Changed
- **Balance (old -> new), `data/run.json` `curses`:** the curse swap penalty (the cooldown left by swapping a cursed card away) 1.0 s -> 2.0 s, on curses only (eea038b). An ordinary dead-card swap stays 1.0 s. Both values are now data: `curses.swap_penalty` (1.0) and `curses.curse_swap_penalty` (2.0). `[Director's default applied]`: this is the default of eyes item 58, which expired at DF1's close. The sim hashes did not move (the arena and bot sims never swap past a curse) and SIM1 did not move.
- **Debug flags and the save** (A dc39f28): `--run-auto-choose` and the new `--run-curse-first` are now in `RunSave.DEBUG_FLAG_PREFIXES`, so a launch with either never reads, writes or deletes the save (before, a windowed capture using `--run-auto-choose` could). The loadout flags joined the list in C 68e38d6.
- **Start flow:** a loadout start rebuilds the run as a fresh scene with the same seed and start room (C 68e38d6). A loadout that fails its checks at start logs an error and the run starts with the preset. The start screen stays closed headless, in scenarios, with `--deck`, `--full-deck` or `--loadout`, and with `--class` alone (it opens with `--class` plus `--runs-finished` or `--profile-path`).
- **Measured (qa, unchanged by 3d):** suite 2623 cases in 186 suites, 0 failures, 0 flaky, 0 skipped, 0 orphans. Hashes: 3172486861 / 916264160 / `-Plan` 1317880580 / bot sim 3476063471. SIM1: human Rogue 18/36, Wizard 16/36; off bot 34/36 and 34/36, inside the DF1 floors and ceilings.

### Fixed
- **Sim report fixes** (A 8cde9dc): the wave sim's HP report now compares each room with its own max HP (the Wizard "HP 22 against 20" was an event cutting max HP mid-run, not a bug in the game), and `-BossLog` matches boss hits through the act's `damage_scale` (the mini-boss's hits used to show as "unknown").
- **A profile that counted runs across test suites** (C, `h2_test`; qa 7e22f98): the in-memory profile carried its count from one suite into the next, which made the start screen open under a later test. qa added an `after()` reset of `LoadoutSession` and `StartScreen` to 33 suites and a guard test (`threed_qa_test`) that fails for any suite that can end a run without it. The game code was not changed.
- **Ctrl+S in the editor's hint text** failed the K1 hint scan; the hint no longer names it (E 4e7f104). Ctrl+S still saves.
- **Try again after a lost run** now has a test (A dc39f28).

### Docs and process
- Eyes item 59 (play DF1) expired at 3d's close with its defaults kept (58c73cc): keep the difficulty shape, keep the Raider, no map HP, no Wizard boss trim, readability fixes as they are. Moved to `docs/RESOLVED.md`.
- `[Director decision]` D52 = A, 2026-11-18: moved to `docs/RESOLVED.md`.
- `[Director decision]` 2026-11-17: SIM2, see the 2026-11-17 section below.

### Known issues, left open
- **D53 (corrected 2026-11-20, factual fix):** this entry first called it a conflict with a director rule (qa N1) and said game-lead's default (starter-only) would land in BD3b. Wrong: the director answered D53 = B on 2026-11-18, so the four 3d starter relics (Chasing Paper, Spite Knuckles, Ergonomic Chair, Paperwork Fire) may also drop as ordinary relics. No data change. See `docs/RESOLVED.md`.
- **BD3b-0 polish list (all 9 items shipped in BD3b-0, see the 2026-11-20 entry):** (playtest, DECISIONS "3d playtest triage"): show the curse swap price on the cursed slot's swap hint; name the starter relic in the run (the HUD shows only a two-letter chip); explain "Plan" in the editor; editor tabs read "1. Empty" while a draft is filled; give new loadouts a default name; the plan box clips at 1024x600 (blocked Wizard); the card list opens scrolled partway down; slot names are cut off; keywords and slot-mates in the detail strip. Also "Preset deck" is hardcoded in `LoadoutChoices` (qa N2).
- Nobody has hand-played the start screen or editor with a real mouse and keyboard (scripted keys and captures only), and a real window has not finished a run into the default `user://profile.json` (covered by tests with scratch paths).

## 2026-11-17 (Slice DF1: the difficulty bump, D51 = C)

Commit range 9c69a58..HEAD (8f0d595). `[Director decision]` D51 = C, 2026-11-12: make the campaign harder, with a human-bot win target of 40 to 50% (14-18 of 36). gameplay-dev sitting A 9c69a58..5da7427 (MAP4 carry-overs), sitting B 57b0a83..e3e1ac1 (the data-only bump), ux 1fb09b3..6b12a6d, qa 83d06d3, 604466d and 4026720 (first review FAIL, re-check PASS: `docs/reviews/2026-11-17-df1-qa.md`), playtest 8f0d595 (`docs/playtests/2026-11-17-df1.md`, no blocker; the playtester cannot hand-play, so its feel findings are bot numbers and theory). Calls: `docs/DECISIONS.md` entries "DF1 brief" and the four DF1 triage entries; `docs/MAP.md` sections 11.3 and 11.4. The director has not played the bump yet.

### Changed
- **Balance (old -> new), `data/run.json` `acts`, enemy damage multiplier:** act 2 `damage` 1.0 -> 1.05, act 3 `damage` 1.0 -> 1.1 (e3e1ac1). Act 1 stays 1.0 and every act's `hp` is untouched (1.0 / 1.1 / 1.2). Sitting B tried 1.0 / 1.15 / 1.25 first (17/36 Rogue, 13/36 Wizard); the rounds were not monotonic, so it stopped at 1.05 / 1.1.
- **SIM1 human bot** (pooled seeds 1/13/25, `-Route first`, 36 runs): Rogue 21 -> 18/36, Wizard 20 -> 16/36. **Off bot:** Rogue 36 -> 34/36, Wizard 35 -> 34/36. All four reproduced by qa. The human Rogue's losses are spread (rooms 13-15 hold 8 of 18, so no single wall). The sim hashes did not move, because the arena and bot sims are act 1 only.
- **The Corporate Raider stays at act 2 x1.05** (game-lead's call, `docs/MAP.md` 11.3). Its hardest sequence is now 10.5 instead of 10, and three sequences in a row total at most 30.45: a full-HP Rogue with no armor now dies to three in a row by 0.45 (before, it survived on 1). A full-HP Wizard (22 HP) survives two sequences, on 1 HP. Cheap to reverse; eyes 58 already asks whether the Raider is act-ending.
- **SIM1 floors re-gated** (qa's proposal, about 2 binomial SDs under the new pooled values; `docs/MAP.md` 11.4). Human three-act at least: Rogue 21 -> 12/36, Wizard 9 -> 10/36. Off-bot guards at least: Rogue 32 -> 31/36, Wizard 25 -> 30/36. **New ceiling** on the human bot, so a later slice cannot silently undo the bump: at most 21/36 Rogue, 20/36 Wizard (MAP4 was 21 / 20). Unchanged: the no-card clear at most 25%, boss-room parity 70-130%, fingerprint at least 0.6.
- **Fingerprint relic sets are now canonical** (game-lead): qa's sets, taken from the BUILD_DEPTH archetypes and listed in `docs/reviews/2026-11-17-df1-qa.md` (Kindling: `pyre_insurance`, `smoldering_grudge`, `kindling_jar`; Bleed Out: `second_wind_unwillingly`, `serrated_excuse`; Grudge Brawler: `spite_knuckles`, `heavy_sigh`, `muscle_memory`, `overtime_unpaid`), give 0.79 with relics and 0.45 without. SIM1's earlier 0.61 used a set recorded nowhere, so it is not comparable.
- **Map generator:** `data/map.json` `max_attempts` 1000 -> 2000 (6be42da). A sweep of seeds 1001-4000 had 0 failures; worst case 421 / 341 / 751 attempts for acts 1 / 2 / 3 (act 3 uses 37.5% of the new limit).
- **Curse casts** no longer count as a card cast (6be42da): no `card_cast` relay event and no cast-history entry, so a curse cannot satisfy Peer Review or fire Faculty Meeting, The Ivory Tower or The Non-Compete Clause (GDD section 9: "useless or harmful"). It still uses its slot cooldown and still uses up primed buffs, as a fair cost.
- **A map failure at an act change is a loss** (6be42da; it used to end the run as a win): the save is deleted and there is no win screen. a66b470: `Main` now listens to `run_lost` and shows Game Over when the player is still alive (the first qa review found a dead screen).
- **Debug flags and tooling** (6be42da, 5da7427): `--run-curses`, `--run-discount` and `--merchant` are now debug flags (`RunSave.DEBUG_FLAG_PREFIXES`) and never read, write or delete the save. `--merchant` on its own jumps to the first merchant node (it used to open the map). `--run-room=N` with `--event=<id>` now opens the event (it opened a combat room). `run_wave_sim.ps1 -BossLog` no longer ends with a script error.
- **Readability (ux, 6b12a6d, f9f5c58):**
  - A cursed current slot shows a "Shift+<key> swaps" pill (`data/run.json` `slot_condition.curse_swap`).
  - Curse event lines end with "(a dud card in one slot)".
  - The curse removal list has its own title, "Remove which curse?", and a line that names no key (K1 forbids a key hint in JSON).
  - The merchant-discount line reads "..% off at the next merchant, only if one is ahead on your route".
  - "Give up N relic(s) to take it." is gone from four sacrifice relics' rule text (Asset Stripping, Brain Drain, Golden Parachute, Hostile Takeover); the separate "Cost - Give up N relics" line stays.
  - "Bleed detonated" shows once per cast (new `data/ui.json` `detonate_word_window`, 0.3 s of real time); `Juice.reset()` clears that memory.
  - The sacrifice give-up step starts its focus on the first relic, since nothing is lost before its Confirm. The plain over-cap swap still starts on Cancel (BD2).
- **Measured at DF1's qa re-check:** suite 2490 cases in 178 suites, 0 failures, 0 skipped, 0 orphans. Hashes unchanged: 3172486861 / 916264160 / `-Plan` 1317880580 / bot 3476063471. Reload soak OK (Rogue and Wizard). The no-card ceiling holds (0/12 each).

### Fixed
- Fixes to sitting B and the ux session found by qa's first review (all in the re-check): the K1 scan failure on the curse removal line (f9f5c58), the `mb1b_test` duelist test, which now reads act 2's scale and derives its limits from it (d67276f), and the dead screen when a run is lost with the player alive (a66b470).

### Docs and process
- `[Director decision]` 2026-11-17 (added in the 3d docs pass): SIM2, decision-skill bots. A "winging it" (random) profile against a "formulated" (synergy-seeking, good routes) profile, with a noticeable win-rate gap. Recorded in GDD section 12 "Automated QA" and ROADMAP Milestone 4 SIM2; the defaults are in DECISIONS "SIM2 defaults" (d74cce3). No code yet.
- Eyes item 58 (play MAP4) expired at DF1's close with its default kept; it moved to `docs/RESOLVED.md`.
- New qa tests in `tests/unit/df1_qa_test.gd` (a curse cast still uses up a primed buff; the act-change failure shows Game Over) and `df1_ux_test.gd`.

### Known issues, left open
- Human-bot Kindling boss parity with relics is 67%, under the 70% line (not a DF1 regression: act 1 is untouched and the no-relics numbers equal SIM1's).
- No test covers Try again after `run_lost` (checked by reading the code only).
- `_apply_debug_room_type` (the `--event` and `--merchant` conversion) has no unit test; qa ran the commands.
- `-BossLog` labels the mini-boss's hits as "unknown".
- The three-act Wizard sim prints "HP at each room end" 22.0 under a header of max 20.0 (playtester; a tooling label or a stale list, not diagnosed).
- Boss-room parity runs on act 1, so it cannot see an act 2 or 3 damage change; the Raider regression was caught only by the unit suite.
- The human-bot Wizard's standard-deck act 1 boss takes about 88 s (81-95 s over 4 runs; the volley is 75% of the damage it takes). Long, not dangerous; with relics it is 28-34 s. Playtester default: no change until the director sees it.
- The curse swap penalty goes from 1 s to 2 s in 3d's first sitting (eyes 58's default).

## 2026-11-13 (Slice MAP4: events, curses, sacrifice relics)

Commit range 3545c02..dae7855. Design: `docs/BUILD_DEPTH.md` section 13 (written after sitting A), `docs/MAP.md` sections 2 and 11.3. gameplay-dev sittings A 6cd1c44..b2ae51b (carry-overs), B1 6c49bd0..7fecaae (event engine), B2 866ac63..fc444cd (outcomes, sacrifice), C 5b85aad..eeae97c (curses, the Dig), D fa94a97..33eff21 (content); ux 6bc84d9..000d63b; qa 35f19c2..d57b750 (PASS, `docs/reviews/2026-11-13-map4-qa.md`); playtest c85b692 (`docs/playtests/2026-11-13-map4.md`, no blocker; the playtester cannot hand-play, so its feel findings are theory); game-lead triage commits. Calls: `docs/DECISIONS.md` entries dated 2026-11-13. The director's decisions that shaped the slice (D49, D50, D51) are in the 2026-11-12 section below. The director has not played this slice yet: his play is eyes item 58.

### Added
- **The event node and engine** (6c49bd0, 6d04282): a "?" node on the map replaces the unused `curse_room` and `buff_room` types. Entering it draws one event (seeded from the run seed and room; `events_seen` carries across acts) and opens a choice screen with 2 or 3 choices. Costs and gains are generated from each choice's outcomes, so the text cannot hide a cost; greyed choices say why (not enough gold, no relic to give up, no curse, and so on). New code in `src/events/`: `EventSchema` (validator), `EventDatabase` (loads `data/events/`), `EventEngine` (draw, requirements, apply, queue). `RunState` gained `event_id`, `events_seen`, `event_queue` and, in B2 and C, `event_fight`, `run_mods`, `merchant_discount`, `sacrifice_picks`, `sacrificed_tier`, `cleanses`. Details: `docs/ARCHITECTURE.md` "Events (MAP4)".
- **14 outcomes** (`EventSchema.OUTCOMES`): `lose_hp`, `lose_max_hp`, `heal` (fractions of max HP, so they are fair to both classes), `gain_gold`, `lose_gold`, `gain_relic` (pick 1 of 3), `gain_curse`, `remove_curse`, `remove_card`, `sacrifice_relic`, `start_fight` (an elite), `chance`, `stat_mod` (a run-long stat change) and `merchant_discount` (the next merchant visit). Built in B1 (6 of them), B2 (`start_fight`, `chance`, `stat_mod`, `merchant_discount`, `sacrifice_relic`) and C (the curse and card removals).
- **8 events, in `data/events/`** (6c9306f): Broken Vending Machine, Complacency Trap, Mandatory Exit Interview (an optional elite fight), Internal Audit, Loyalty Pledge (a toll with no upside, rare on purpose: `weight` 0.5), Performance Evaluation Altar, Misplaced Supply Closet and Sympathetic Coworker. Each lists the acts it can appear in and may carry `weight`. Event text is neutral; GDD section 15's story characters wait for the director's story decision.
- **Sacrifice relics** (B2, D): a relic with `sacrifice_cost` N can be taken only by giving up N other relics. The give-up step is multi-select with a Confirm and a Cancel; nothing is lost until Confirm. 4 shipped, all tier 3, offered by the elite, relic room and merchant sources: Asset Stripping, Brain Drain and Golden Parachute (give up 1 each) and Hostile Takeover (give up 2). They are left out of offers while you cannot pay.
- **6 event-only relics** (`sources` is `["event"]`): Unpaid Intern, Bleeding Edge, Golden Handcuffs, Open Plan Office, Off the Books and Gravedigger's Spade. An event's relic offer reserves one slot for an event-only relic when the offer has 2 or more slots.
- **Curses** (C, D): a card with `curse: true` in `data/cards/` (`CardSchema.is_curse`). It has a fixed slot, can be cast and is swapped like any card, but does no good. It counts toward no deck minimum and never blocks a removal. 3 shipped: Mandatory Training Module (utility), Property Damage (attack single) and Reply-All Storm (attack AoE). Curses never appear in card offers. A cleanse counter (`data/run.json` `curses.max_cleanses`, -1 = no limit) is built so endless mode can cap removals later; removing a curse is not a prune.
- **The Dig** (C): the relic Gravedigger's Spade (stat `rest_dig`) adds a third action to a rest, Dig: pick 1 of 3 relics or skip, instead of the heal and the removal.
- **Events are on, in three-act runs only** (D, `data/map.json` `multi_act.types`): `event` weight 0 -> 28 and `relic_room` weight 14 -> 18 for the three-act run. A plain event weight made the one-act generator fail seeds, and the one-act run is a debug mode, so it keeps its old maps. Event visits per route: median 2 to 3 (qa). The `relic` route bot breaks relic-estimate ties toward events.
- **Save boundaries** (B1, B2, C): the event choice screen, the relic offer it opened, the give-up step, the removal pick and the start of an event fight all save (`RunSave.choice_is_savable`), so quitting after paying a cost cannot refund it. The Dig is not a boundary: a reload redraws the same seeded offer.
- **Launch flags and tooling:** `--event=<id>` (the next event node draws that event; a debug flag, never saves; an unknown id exits 2 and lists the ids), `--run-curses=id+id` (new runs start holding those curses; capture tooling) and `--run-discount=<0..1>` (new runs start with that fraction off the next merchant visit). Scenarios `map4ux_bleed4` and `map4ux_sand_telegraphs`. Capture presets `event_screen`, `event_screen_requires`, `rest_dig` and `curse_hud`. `run_map_print.ps1 -Sweep N -Routes` prints an events column per route; `run_wave_sim.ps1 -Run` prints an `EVENT SUMMARY` line and a `BOSS RELICS` line and flags a curse that shows up in a card offer as an error.
- **UX** (6bc84d9..000d63b): the event screen colours each outcome line by kind (cost, gain, risk, and a separate colour for chance) with a glyph, and one "If you win:" header over an elite fight's rewards; the event node is a speech bubble with a drawn "?" on the map, legend, room indicator and prompt header; curse cards read as curses (a HUD slot chip and purple frame, a "Curse" band in lists, curses lead the removal column, a cleanse counter shown only when a cap applies and a curse is held); sacrifice relics show "Cost - Give up N relics" on offer and shop tiles; the give-up step marks picks (check, "Picked", green) with Confirm beside Cancel; the shop strikes through old prices under an event discount; the pause screen lists what events changed (run modifiers and a waiting merchant discount); enemy telegraph wedges get a dark band and a thicker edge (they were hard to read on act 3's sand floor).
- **Tests:** `map4a_test`, `map4b1_test`, `map4b2_test`, `map4c_test`, `map4d_test`, `map4ux_test`, `map4ux2_test`, `map4_qa_test`, `map4_qa_ui_test`. qa's forced-choice sweep takes every choice of every shipped event to its end, with a save at each step.

### Changed
- **Balance and design (old -> new):**
  - The Corporate Raider (`boss_duelist`) `max_health` 120 -> 180 and phase 2 `attack_gap` 0.9 -> 0.75 (d553f1c; `data/bosses.json`). Off-bot Raider fight time, seeds 1-4: 12.6 / 11.3 / 7.9 / 12.3 s -> 21.3 / 14.2 / 11.6 / 16.3 s with the HP change alone, so the gap was tightened too. The Raider is now the human bot's biggest single killer (6 Rogue and 5 Wizard losses of 36). The "fight at least 20 s" check became report-only: the director's own play is the check, and DF1 follows. This answers his "too easy, died super fast" (see 2026-11-12).
  - The Non-Compete Clause's cooldown refund 0.5 s -> 0.3 s per cast, on all five slots (d553f1c; `data/relics/the_non_compete_clause.json`, rule text updated). The eyes-56 default; it expired with the default kept.
  - D49 built (0c8c2f5): before, pruning or rejecting had no effect on offers. Now each prune and each reject multiplies the offer weight of the statuses on that card by `rewards.prune_reject_factor` 0.8, never below `rewards.prune_reject_floor` 0.4 (`data/run.json`). It applies to card offers and the merchant's card stock; a merchant removal counts as a prune; a multi-status card takes the largest of its statuses' multipliers. **Refined by the director (2e4595b, `[Director decision]`, 2026-11-13, eyes 57): a reject discounts only offered cards that are not already in your deck** (before, every card in the offer). Late shares for a Bleed Rogue in the offer report: Fire 31.3% -> 22.8%, Burn 19.9% -> 10.0%, Bleed 11.8% -> 12.5% (12.2% before the refinement). His words: "I don't like that dynamic, so let's try rejecting only pushes away cards not currently in your deck".
  - For the three-act run only, `event` node weight 0 -> 28 and `relic_room` weight 14 -> 18 (see Added).
  - The `safe` route's relic target 6-8 -> 5-8 (`docs/MAP.md` section 4.5; game-lead's call, not the director's). The safe bot never takes an event relic and events take nodes it used to visit; measured medians 5 and 5.5.
  - The end-of-run and room-cleared stat label "Time" -> "Fight time" (38a359a; the stat adds up fight time only; see D50).
- **Knuckle Sandwich's tile text** (b2ae51b): a `reduce_cooldown` of 30 s or more reads "ready again" instead of "Take 60 s off".
- **The give-up step keyboard flow** (61ce263): Up from Cancel reaches the relics, Down goes to Confirm or Cancel. A greyed relic tile at the cap now shows its reason instead of the "give one up first" note (000d63b); the unused `ui.relic.sacrifice_cost_note` key was removed.
- **Measured at MAP4's qa** (pooled seeds 1/13/25, `-Route first`): SIM1 human Rogue 21/36, Wizard 20/36; off bot 36/36 and 35/36 (MAP3b: 27, 23, 33, 35). The human Rogue sits on the 21 floor and the losses cluster in rooms 13-15 (act 2's start and the Raider); not tuned, because DF1 re-gates the floors. Relic medians: `relic` route 14 to 14.5, `safe` 5 to 5.5, `first` 9 to 8.5; exactly 2 boss relics per won run; no curse in any offer. Sim hashes unchanged: 3172486861 / 916264160 / `-Plan` 1317880580 / bot 3476063471. Suite 2478 cases (the last full run was 2477, then qa added one), 0 skipped, 0 orphans, about 22 min.

### Fixed
- **The `-RelicCap 1` sim bug from MAP3b** (b2ae51b): at a relic cap of 1 with a boss relic held, the option now shows disabled with a reason in the model, so the sim bot no longer picks a relic it cannot take. The skipped regression test now runs, and the suite has 0 skipped.
- A forced `--relic-offer` at a mini-boss stays a boss offer (b2ae51b).

### Known issues, left open (from qa and the playtest; scheduled for DF1 or the next ux pass)
- **A map generator failure at an act change ends the run as a win.** qa found the generator's headroom shrank with events (act 3's worst seed needed 751 of 1000 attempts); no seed fails today. Scheduled for the start of DF1 (more headroom, and a failure that is not a win). qa added a test that pins the act-change failure (d57b750).
- Tool bugs: `run_wave_sim.ps1 -BossLog` ends with a script error and exit 1 at `tools/wave_sim.gd` `_boss_summary` (a boss with no volley attack); `--run-room` together with `--event` opens a combat room (use `--run-node`); a `--merchant` capture with `--run-discount` opened the map instead of a shop (maybe a misuse; unverified).
- A curse cast still fires `card_cast`, so a curse can satisfy a `cast_within` payoff and trigger relics (Mandatory Training satisfying Peer Review). Scheduled to stop at the start of DF1.
- Readability items from the playtest, for the next ux pass: the swap hint on a cursed slot, curse descriptions in event and removal lists, the Internal Audit's merchant note, the repeated sacrifice text, a doubled "Bleed detonated", and the give-up step starting its highlight on Cancel.
- The playtester thinks a curse is a cheap tax (a swap past it costs the normal 1 s). game-lead's default is to raise the swap penalty on curses to 2 s after the director's play (eyes 58). It is **not applied**.

### Docs and process
- README and ARCHITECTURE updated: the events section, new flags and tools, baselines, save boundaries, the curse card format. RESOLVED.md archives eyes 35 to 56 as "expired, default kept", D49, D50, D51, and eyes 53 and 57.
- `docs/ASSETS.md`: nothing new (no files added under `assets/`).
- `[Director decision]` D49 refinement (eyes 57, 2026-11-13): see Changed. The other director decisions and process rules of this period are in the 2026-11-12 section below.

## 2026-11-12 (Slice MAP3b: rarity, rare and legendary cards, tier 3 and boss relics)

Commit range b14cfa2..d6aab3c. game-lead design pass 093450c, 3526e32, 8ef7637, 81c8e76 (`docs/BUILD_DEPTH.md` section 12); gameplay-dev sitting A 5d5678c..472beb0 (engine), B 22a9d8f, f6bbf46, 3da6356 (content), C 13dcb05, c891d70, 8157c59 (tuning); ux e596c5a..f59e2c6; qa 7ed9fc0..02ed622 (PASS, `docs/reviews/2026-11-12-map3b-qa.md`); playtest bffaf3a (`docs/playtests/2026-11-12-map3b.md`, no blocker, smoke only: the playtester cannot hand-play); game-lead triage commits. One tag, three gameplay-dev sittings: A engine, B content, C tuning. Calls: `docs/DECISIONS.md` entries dated 2026-11-12.

### Director decisions, feedback and process after MAP3b closed (the same day; built in MAP4 unless noted)
- **`[Director decision]` D49 = B (b0222f9, GDD §9):** pruning or rejecting a card now pushes that card's status away in later offers. Old: no effect (default A). New: each prune or reject multiplies that status's offer weight by 0.8, never below 0.4 (the GDD says "for example"; the shipped values are `rewards.prune_reject_factor` and `prune_reject_floor` in `data/run.json`). Refined on 2026-11-13: see the 2026-11-13 entry. Rejected: no new rule (A) and pruning only (C).
- **Director feedback on MAP3b** (c922381, recorded, not a decision): the Bleed Rogue "feels a lot more put together now" and probably holds up against Fire and Burn; he finished with zero Fire cards; the act 2 Raider was "maybe too easy, like died super fast"; the run took a bit under 7 minutes. game-lead applied the Raider change (120 -> 180 HP, see 2026-11-13).
- **`[Director decision]` D50 = B (dca0975, GDD §2 and §9, `docs/MAP.md` section 1):** the target run length is about 15 to 20 minutes of real time, decisions included. Old: 30 to 45 minutes (2026-11-04). The 6:56 he reported was the end-of-run time, which counts only fight time, "not wall clock time". Fights stay snappy; they get a bit tougher for challenge, not for length. The playtester's pacing target moved from 30-60 to about 15-20 minutes with it (37c1361).
- **`[Director decision]` Game modes and difficulty (6dec638, GDD §9a, §8 and §14):** the main campaign is hard (expected tries before the first win: an average gamer 3 to 5, advanced 2 to 3, pro 1 to 2); **endless mode** unlocks after the first final-boss clear (enemies grow each act, bosses shuffled in every 10th stage, continuous curses with limited cleanses); an **account-wide power layer** besides the per-class and per-element trees, with minor scaling by player level; and a difficulty ladder Normal -> Hard -> Very Hard -> Master -> Nightmare -> Ultra Nightmare -> Torment -> Torment II-X (old working names: Normal, Hard, Torment). The mechanisms are [OPEN] (GDD §14 item 14). A roadmap block MD0 to MD2 was added.
- **`[Director decision]` D51 = C (0a5232e, GDD §9, §9a, §14):** a modest difficulty bump in a short slice after MAP4 (DF1: enemy health and damage knobs, all data; the human-like bot's win rate from about 70% to about 40-50%), with the final calibration to the tries targets coming with between-run upgrades (Milestone 4). **No Easy tier** (old, 2026-10-30: today's tuning is "Easy"): every player starts on Normal and can never go below it, and the next tier unlocks only after completing the highest unlocked one. Today's tuning, after the bump, is Normal.
- **`[Director decision]` Process rules, 2026-11-12 (c5f5879, fc165a0, f949d14, 37c1361; in `CLAUDE.md` "Cost controls"):** build roles stop at a clean point after about 150 tool calls with a `Remaining:` list (game-lead copies it into STATE and starts a fresh agent); smaller briefs; each slice brief is tagged `safe to chain` or `needs your play first`; "Needs your eyes" items state a default and expire one slice later with the default kept; each director answer is recorded once; STATE.md stays short (no slice history); and each milestone closes with a full three-act-per-class milestone playtest, then game-lead reads the report and looks at the screenshots in a fresh session before writing the next brief.
- **Docs and process (not a director decision):** engineering-skills configuration: a local-markdown issue tracker under `.scratch/`, the default triage labels and single-context domain docs (e038fa5; `docs/agents/`, `CLAUDE.md` "Agent skills").

### Added
- **Card rarity** (bef0d27): each card has `rarity` (`common`, `rare`, `legendary`). Every card-offer slot rolls a rarity from `data/run.json` `rewards.rarity_weights` for the act (act 1: common only; act 2: common 80 / rare 20; act 3: common 62 / rare 30 / legendary 8). A rarity with no eligible card falls down to the next one. Starting decks and pool-filled decks take common cards only; `--full-deck` keeps every card (Rogue 38 -> 49, Wizard 28 -> 39).
- **17 new cards, all data** (22a9d8f, f6bbf46): 9 rare and 8 legendary, in `data/cards/`; list and design: `docs/BUILD_DEPTH.md` section 12.3. The payoff cards pass the damage floor on base damage (Arterial Spray 8, Controlled Demolition 13, Exsanguinate 21).
- **15 tier 1 to 3 relics and 8 boss relics** (22a9d8f), in `data/relics/` (section 12.4 and 12.5). Boss relics have rarity `boss`, each with a real upside and a real cost, and can't be given up.
- **New mini-boss reward** (bef0d27, 472beb0): gold, then a boss relic pick (1 of 3, no Skip tile; every won three-act run holds exactly 2 boss relics, 189 of 189 in qa's sims), then a card offer of fixed rarity (`rewards.mini_boss_rarity`: rare after act 1, legendary after act 2). At the relic cap, Cancel on the give-one-up step returns to the boss offer; if nothing held can be given up the Skip tile appears, so there is no deadlock. `RunState.offer_rarity` is saved. Quitting inside this reward resumes at the room start and replays the fight with the same offers; a boss relic already taken is lost (by design: saves are at room boundaries only).
- **Engine keys:** the stats `attack_damage_mult.light` / `.heavy` and `dead_card_swap_locked` (with `PlanPolicy.swap_locked`); `stacking.hard_cap` 10 on Bleed and Burn; boss aoe `scatter_min`; `SlotSynergy` `detonate_status` / `detonate_stacks`; `AttackController.get_damage`; `GroundClamp` (stops two bodies on one spot climbing without limit); `blink_*` look keys moved into `data/vfx.json`.
- **UX** (e596c5a..f59e2c6): rarity bands and chips on card tiles ("Rare", and "Legendary" with a gold frame); the boss-relic tile and offer screen; the Open a Vein slot glows when the target has at least 2 Bleed stacks (`data/ui.json` `hud.detonate_live_stacks`); stack labels dim under a damage number that covers them (`DamageNumber.live`); slot views show stack counts. New keys: `ui.option.rarity_names`, `ui.relic.boss_title`, `boss_line`, `cost_format`, the `run_ui` rarity colours. New `UxCapture` mode `shop_rarity`.
- **Tests:** `map3b_a_test`, `map3b_content_test`, `map3b_ux_test`, `map3b_qa_test`.

### Changed
- **Balance and design (old -> new):**
  - Raider (`boss_duelist`) `max_health` 90 -> 120 (5d5678c). The MB1 eyes-55 default, applied with no director answer yet.
  - Wet floor gets `scatter_min` 3.0: the outer discs are at least 3 m from the player (5d5678c). Same eyes-55 default, same note.
  - Card price 40 flat -> `merchant.card_prices`: common 55 / rare 85 / legendary 125, in both run lengths (bef0d27). A one-act 40 / 65 / 95 scale was planned and dropped. The old `card_price` key is now refused. Gold income and relic prices are unchanged.
  - Large chest `min_tier` 1 -> 2 (6ca2c5c).
  - Act 3 floor tint `#704840` -> `#8f8060` (39a7ba2, 9645396): it was too close to the red chasers (contrast 1.31 -> 1.67). This is also in the director's eyes list.
  - Armor buffs on the new cards were shortened under their recast: Brawl Clause 8 -> 3.5 s, Strongly Worded Ward 6 -> 3.5 s, Sabbatical 3 -> 1.4 s (3da6356; new cards, so no shipped old values).
- **Pyre Insurance no longer lists `mini_boss` as a relic source** (13dcb05): boss offers hold boss relics only.
- **The sim's merchant bot** (8157c59): on non-relic routes it now buys relics with leftover gold after the removal and card (the `safe` route used to end with 600+ gold and 0 relics). Relic medians on the off bot: `relic` route 15 (qa 15), `safe` 6.5 (qa 6.5). `offer_report` now rolls the act's rarity (c891d70).
- **Measured:** late Bleed share in card offers 11.8% (8.5% before; target 12%, accepted by game-lead). SIM1 `-Route first`, pooled seeds 1/13/25: human Rogue 27/36, Wizard 23/36; off Rogue 33/36, Wizard 35/36 (SIM1: 26, 15, 35, 29). Not like for like with MB1, because the merchant bot changed. Sim hashes unchanged: 3172486861 / 916264160 / `-Plan` 1317880580 / bot 3476063471. Suite 2273 cases, 1 skipped, 0 orphans.
- **Quick-look findings, left as is** (DECISIONS "MAP3b qa PASS" and "playtest triage"): Exsanguinate's worst case is 480 raw, 1332 with every amplifier at 10 Bleed stacks; The Non-Compete Clause is strong (12/12 for both classes in qa's cells); fire still crowds a Bleed Rogue late (31% Fire against 12% Bleed).

### Fixed
- Stack-label size cache and `StatusStackLabel.text_size` splitting on an escaped rather than a literal newline (6ca2c5c, f59e2c6); a `reduce_cooldown` tile text fix (6ca2c5c).
- Not fixed, open: at `-RelicCap 1` with a boss relic held, the sim bot picks a relic it cannot take and the wave sim fails. Debug flag only; the game is fine. qa's regression test is committed skipped (7ed9fc0).

### Docs and process
- game-lead's design pass wrote BUILD_DEPTH section 12 and a ROADMAP brief before any code (093450c, 3526e32).
- Open for the director: D49 (pruning or rejecting a card type shrinks its offers; default A, game-lead now recommends B), eyes 55 (its defaults were applied above with no answer) and eyes 56 (a proposed Non-Compete refund 0.5 s -> 0.3 s, applied in MAP4). No `[Director decision]` this slice.
- README, ARCHITECTURE updated: card prices, rarity, mini-boss reward, SIM1 baselines, suite count, the `-RelicCap 1` note.

## 2026-11-11 (Slices MB1 and SIM1; MB1 mini-boss and act identity, D44 = C; SIM1 is tooling only, no tag, D48 = A)

### Slice MB1: mini-boss and act identity

Commit range 5ecbbf9..dd57b4a. Design note: `docs/MAP.md` section 11. gameplay-dev 5991616, f0fbdc3 (sitting A), a284270, 7cb5ea0, 8dae255 (sitting B); ux 1b3fe3a, 543fc64, c229682, 869a1ae, 7897d66; qa e3835d0 (PASS, `docs/reviews/2026-11-11-mb1-qa.md`); playtest 73e844b (`docs/playtests/2026-11-11-mb1.md`, no blocker); game-lead triage commits d5e7cde, 2e67155, 4bf78dd, 394d893, dd57b4a. The director's call that started this slice (D44 = C) is already recorded as a `[Director decision]` entry from the BD3a pass; it is not repeated here.

#### Changed
- **The act 1 mini-boss is now "Head of Facilities" (`boss_brute`)** (5991616, f0fbdc3). Old: the `fire_resistant_golem` at the x3.5 `mini_boss` tier, 175 HP, with adds in a second wave stage. New: a slow yellow box, 170 HP, armor 22, resistance 0.3, attacks Mop sweep, Wet floor (3 discs) and Forklift charge, 3 phases, `melee_chaser` summons at 60% and 30% HP. Values: `data/bosses.json`.
- **The act 2 mini-boss is now "The Corporate Raider" (`boss_duelist`)** (a284270, 2e67155). Old: the golem at the tier, about 192 HP in act 2, with adds. New: small and fast, 90 HP (99 in act 2), armor 10, resistance 0.17, no adds. Attacks: Hostile takeover (9), Leveraged dash (a two-link combo, 5 + 5), and Golden parachute (a blink behind the player) into Backstab (7). Armor and resistance were left untuned for the playtest.
- **Mini-bosses run on `Boss.gd`** through a `mini_boss: true` field in `data/bosses.json`: status rank elite, a 1.0 s death beat, and a mini-boss death ends the act, never the run. Final HP is `max_health` x `acts.N.hp`, with no tier multiplier. `tiers.mini_boss` stays in `data/run.json` for MAP4.
- **Elite-rank bosses can be stunned** (f0fbdc3): a stun cancels the wind-up and lasts half as long; the Guardian stays immune. **Bosses ignore knockback during a wind-up or an active attack** (8dae255); before, a boss that takes knockback could slide during a locked wind-up or charge.
- **Act 2 screen tag "Low HP" is now "Running low"**, and the doubled HP on that screen is fixed (543fc64).

#### Added
- **Boss-data features:** aoe `count` / `scatter` (several discs per cast, hit once per cast); a `chain` field (the next attack winds up straight after; at most 2 attacks, no cycles; a chain-only attack gets no weight); a `blink` attack kind (no damage, a landing marker, arena-clamped). New validators `BossConfig.weighted_attack_ids` and `is_mini_boss`; `BossRules.blink_landing` and multi-disc `escape`.
- **Act tint** (5991616): `data/run.json` `acts.N.tint` {floor, light}: act 1 #4d734d / #ffffff, act 2 #46606f / #dce8ff, act 3 #704840 / #ffe3cf. New `src/run/ActTint.gd` (`act_of`, `apply`).
- **Boss-bar and cue UX** (ux): a "Act N Mini-boss" subtitle on the boss bar (fixes the BD3a bug where the bar could say Act 2 behind the Act 2 screen); a "(1/2)" / "(2/2)" chain cue on the attack line; a cyan ring-and-ghost blink marker; thicker boss wedges; a compact multi-disc telegraph; stack labels that lift clear of each other on screen; the "Bleed detonated" word kept clear of the damage number; Open a Vein's slot shows "Wants Bleed stacks" (`ConditionCue.detonate_short`); `!is_inside_tree()` log housekeeping. New `data/ui.json` keys: `boss_bar` `subtitle_height`, `subtitle_font_size`, `subtitle_whiten`, `chain_format`; `status_stacks` `detonate_word_clamp_extra`, `detonate_word_above_number`, `overlap_pad`, `lift_speed`.
- **Scenarios and captures:** `--scenario=mini_boss_act1`, `mini_boss_act2`, and capture-only `mini_boss_blink`, `mini_boss_dash_combo`, `mini_boss_wet_floor`; scenario keys `natural_hp`, `standard_deck`, `act`, `boss_attacks`; capture presets `mini_boss_act2`, `mini_boss_blink`, `mini_boss_dash_combo` (`mini_boss_act1` was repointed to the brute). `mini_boss_wet_floor` is a scenario only: `tools\capture_screenshot.ps1 -Scenario mini_boss_wet_floor -AtBossAttack wet_floor -After "0.3,0.9"`.
- **Baselines** (qa): 2191 test cases, 163 suites, 0 orphans (SIM1 ended at 2100 / 160). Sim hashes unchanged: arena 3172486861 / 916264160, `-Plan` 1317880580, bot 3476063471. SIM1 three-act `-Route first`, pooled seeds 1/13/25: human Rogue 28/36 and Wizard 15/36, off Rogue 35/36 and Wizard 30/36 (SIM1 baselines were human Rogue 26, Wizard 15, off Rogue 35, Wizard 29). The sim's BOSS TIMES line now includes the mini-boss fights, so it is not comparable with older final-boss-only figures.

#### Fixed
- **`player_death_test` flake** (qa, e3835d0): the test enemy no longer spawns inside the player, which gave a flaky sideways velocity; the test now has a diagnostic message.
- A node leak on every non-boss wedge (the dark band is now allocated only for boss wedges, c229682); the mb1 ux suite resets the clock and juice state afterwards, since a boss death leaves slow-mo behind (7897d66).

#### Docs and process
- gameplay-dev, ux and qa now follow the session attribution line on their commits.
- README: the `mini_boss_act1` preset row no longer says "golem plus chasers". The `-StartRoom 10` three-act form was not verified by qa and stays marked unverified.

### Slice SIM1: a human-like sim bot and new floors

Commit range ca7cc1d..8c02798. gameplay-dev d15e691, 85e7d6a, a047b9b; qa e19ecec (FAIL), c5202ff, 95aebd7 (PASS; review `docs/reviews/2026-11-11-sim1-qa.md`, which holds the full baseline table); game-lead ca7cc1d, 2b6ff27, 1664f71, 8c02798. Tooling only: nothing a player sees changed, so there is no playtest and no tag.

#### Added
- **Human-like bot settings** (d15e691, 85e7d6a): `reaction_delay` (a lag on everything the bot decides), `aim_error_degrees` (a random aim offset, re-rolled every `aim_resample` s) and `cast_hesitation` (a random extra wait before a card press). The jitter is seeded from the sim RNG, so a seed repeats exactly. All settings are off by default, so every sim hash is unchanged (3172486861 / 916264160 / `-Plan` 1317880580 / bot sim 3476063471).
  - New code: `src/debug/BotSettings.gd`, `src/debug/HumanBotFilter.gd`. Presets: `data/bot_presets.json`, `off` (the perfect bot) and `human` (0.2 s delay, 25 degrees aim error).
- **Flags.** Godot args `--bot-preset=<name>`, `--bot-delay=`, `--bot-aim-error=`, `--bot-hesitation=` (the last three are wave sim only). PowerShell: `-BotPreset <name>` (wave sim and bot sim), `-BotDelay`, `-BotAimError`, `-BotHesitation` (wave sim). In the bot sim the preset only validates the name, because that sim has no aim or movement.
- **A new baseline form:** `-Relics pyre_insurance+heavy_sigh`.
- **Tests** (2083 -> 2100 cases, 157 -> 160 suites, exit 0, 0 orphans): `tests/unit/sim1_bot_settings_test.gd`, `sim1_qa_test.gd`, `sim1_flag_validation_test.gd`.
- **Baselines** (qa, pooled seeds 1/13/25, `-Route first`, `off` bot / `human` preset; the rest of the rows are in the review):
  - Three-act win rate: Rogue 35/36 / 26/36; Wizard 29/36 / 15/36.
  - One-act (`-Acts 1`): Rogue 12/12 (boss median 34.5 s) / 12/12 (41.9 s); Wizard 12/12 (36.7 s) / 11/12 (69.8 s).

#### Changed
- **The engine-error filter in `run_wave_sim.ps1`, `run_bot_sim.ps1` and `run_reload_cycle.ps1` is now case-sensitive and anchored to a line prefix** (`^\s*(SCRIPT )?ERROR:|^\s*WARNING:`) (a047b9b). The old case-insensitive `ERROR|WARNING` match flagged the `aim_error` settings line, so every run with aim error exited 1 (qa's blocker in e19ecec).
- **Non-numeric `--bot-*` values now exit 2** instead of reading as 0, and the bot sim no longer prints an empty preset name (a047b9b).
- **Sim floors replaced** (from MB1 on; DECISIONS "SIM1 qa FAIL triage and the floors"). Win rate is the calibration axis; boss time is information only. Gate on pooled counts over seeds 1/13/25, `-Route first`, 36 runs, never on one seed:
  - Old floor: 8/12 on the fixed bot, which now wins 35/36 and so can no longer fail. New floors, human three-act: Rogue at least 21/36, Wizard at least 9/36 (about 2 binomial SDs under today's 26 and 15). Per class, not one floor, because one floor would fail the Wizard today and block MB1 on a gap MB1 is not scoped to fix.
  - Off-bot guards: Rogue at least 32/36, Wizard at least 25/36.
  - No-card ceiling at most 25%, measured on the `off` bot (a weaker bot makes it trivially true).
  - Parity 70-130% of the standard deck's boss time, on both bots.
  - Fingerprint at least 0.6 with relics, on the `off` bot (today 0.61 off, 0.73 human).
- **MB1 gates on `-Route first` only;** it reports `safe` per class for information.

#### Findings
- **The Wizard gap** is a named finding for BD3b: three-act 81% off -> 42% human against the Rogue's 97% -> 72%. The human Wizard won 0/12 on `-Route safe` (seed 1, the route with the fewest relics; furthest room 20). Neither is gated today.
- The `human` preset moves the Wizard's boss time to 50-70 s but the Rogue's only to 35-43 s.

#### Director decisions
- **[Director decision] D48 = A** (2026-11-11): Bleed content timing. No Bleed top-up sitting now; BD3a closes as it is. The late-offer Bleed share stays at about 8.5% (6 Bleed cards) until MAP3b adds Bleed and physical rare and legendary cards. Recorded in the ROADMAP MAP3b entry and the BD3a playtest line (ba252e3).

#### Docs and process
- README: the stale `-Run` baselines were replaced by the SIM1 table, the new flags were documented, and a note was added that a plain headless `--run-room=N` waits for input by design (add `--quit-after N` for an exit-code check; `--run-clear-after=1` alone does not exit).
- `docs/RESOLVED.md`: D48 archived. `docs/ARCHITECTURE.md`: BotSettings, HumanBotFilter and the presets file added.

## 2026-11-09 (Slice BD3a: physical Rogue; Slice MAP3: three acts, mini-bosses, scaling, save and resume; D41 = B built; director decisions D43 to D47 and dual-class)

### Slice BD3a: physical Rogue (stacking Bleed, detonate, 8 cards, 6 relics, the offer lean)

Commit range d198161..42787f8. gameplay-dev sitting A 7625eee..6f57756 and sitting B 4afe5b9..f48e696; lean measurement a41dfd0 and 49f3f3e (D46); D47 build 7b81933..29da9bf; ux aa02650..cff56aa; qa 4477c95 (FAIL on the orphan leak), 8e8c3bc (FAIL on one ERROR line) and 4b97a61 (PASS on e51981e, `docs/reviews/2026-11-09-bd3a-qa.md` and `docs/reviews/2026-11-09-bd3a-recheck-qa.md`); playtest 2034c6e (no blocker, `docs/playtests/2026-11-09-bd3a-short.md`); game-lead triage 42787f8. Calls: `docs/DECISIONS.md`, the 2026-11-09 entries "BD3a placement and scope" to "BD3a playtest triage". Plan: `docs/BUILD_DEPTH.md` 9a. **The slice's own answer: it does not weaken the Rogue (about 1 win in 36 against the pre-BD3a build on the fixed bot), and the director's complaint (Fire in every offer) is measurably smaller, but Bleed content is still thin (6 Bleed cards; late offers about 8.5% Bleed, D48 for the director).** The playtest used captures, the offer report and bot runs, no hand play.

#### Added
- **Engine (all data-driven, no new card needs a script):**
  - **Stacking statuses.** A status's `stacking.max_stacks` (optional, `data/statuses.json`, damage-over-time only) is read through the applier's `status_max_stacks.<id>` stat. A reapply adds a stack only below the cap; shipped Bleed has no `stacking` block, so it stacks only while a card or relic raises the stat. `status_applied` does not fire on a stack gain; the new signal `StatusEffectManager.status_stacks_changed(status_id, stacks)` does.
  - **`status_tick_rate.<id>`** stat: the applier's tick-rate stat divides the tick interval (read every tick, floored at 0.1 s).
  - **`detonate_status` effect template** (`status_id`, `multiplier`): every target in `last_hits` holding that damage-over-time status takes its remaining ticks at once, then loses it with end reason `detonated`. The damage lands first, so a killing detonate still counts as killing a Bleeding enemy (Severance Package keeps working). Pyre Insurance ignores `detonated`, so a Burn detonate does not explode twice. It is a `KIND_HIT` (hit-stop) and not a status source (it does not count for `requires.status_sources` or the offer lean). New signal `StatusEffectManager.status_detonated(status_id, amount, stacks)`.
  - **`status_id` + `status_duration` on `projectile` and `dash`:** a hit applies a status. A dash can apply a status with no damage, through `hit_radius`.
  - **`reduce_cooldown` with `attack_id`** (a relic can shorten the heavy attack's cooldown, not only a slot's).
  - **`hit_landed` relic filter `slot_type`**, and the new relay event **`dash_passed_through(card_id, count, position)`** (card dashes only; the dodge never fires it).
- **8 Rogue cards** (the Rogue pool is now 38 cards: 20 Rogue, 11 Fire, 7 neutral; was 30):
  - Attack: Single: Open a Vein (Keystone, Payoff: a cone, then detonates Bleed), Paper Cuts (a multi-hit, each hit applies a short Bleed);
  - Utility: Bad Influence (Keystone, Primer: raises the Bleed stack cap and speeds up Bleed ticks for a few seconds), Warm-Up, Reluctantly (Keystone: faster light attacks and a faster heavy for a few seconds);
  - Attack: AoE: Cutting Corners (an area hit that applies Bleed), The Knife Drawer (a fan of five knives, each applying Bleed);
  - Movement: Excuse Me (a dash that applies Bleed to every enemy it passes through, with no damage of its own);
  - Recovery: Blood Money (a heal plus Leech on yourself).
  - Balance rows (cast damage per cooldown, the `CardDamageRule` value; the light attack is 5.00): Open a Vein 6.0 / 1.1 = 5.45, Paper Cuts 8.0 / 1.3 = 6.15, Cutting Corners 5.56, The Knife Drawer 5.36. All pinned in `slice3b_qa_test`. Paper Cuts' Bleed lasts 2.0 s per hit (the plan implied about 1 s).
  - **[Game-lead call, not a director directive]** Bad Influence is a Keystone that lets Bleed stack to 5 (D25 = A allows stacking only from keystones, relics or passives); the four cards beyond BUILD_DEPTH 5 (Cutting Corners, The Knife Drawer, Excuse Me, Blood Money) fill the Rogue's thin AoE, Movement and Recovery slots so a physical deck is not pushed into Fire AoE cards.
- **6 relics** (19 in all; was 13), all tier 1 or 2, offered by the elite, the relic stage and the merchant: Serrated Excuse (Bleed stacks to 5), Salt in the Wound (cards hit Bleeding enemies harder), Per My Last Email (an Attack: Single hit starts Bleeding if you cast a Primer in the last 6 s; the plan's "next card is a Primer" wording could never fire), Chasing Paper (a dash through an enemy gives move speed), Muscle Memory (a light attack that hits shortens the heavy's cooldown), Overtime (Unpaid) (faster light attacks, slower card cooldowns). Numbers are in `data/relics/`.
- **Debug decks** `rogue-bleed-out` (R-C) and `rogue-grudge-brawler` (R-D), both legal decks whose `starter` and `full` lists are the same. `mixed-rogue` `full` is the whole 38-card Rogue pool, so `--full-deck` for the Rogue is now 38 cards (was 30).
- **The D43 offer lean** (`RewardOffer`): an unowned card that applies Bleed or Burn weighs x (1 + `rewards.status_lean` per owned card applying it), capped at `status_lean_max`. Shipped 0.25 and 3.0 (`data/run.json` `rewards`). The merchant's card stock uses the same weights. A card with two statuses takes the larger factor; the element pool's own status is not counted.
- **UI:**
  - "Bleed xN" over enemies and the boss from 2 stacks, "MAX" at the cap (`data/ui.json` `status_stacks`; `StatusStackLabel`). The detonate cue: an enlarged number with a "!", a burst ring and the word "Bleed detonated".
  - A named mini-boss HP bar ("Act N Mini-boss", `MiniBossBar`; the name is data: `tiers.mini_boss` `display_name` and `name_format`) and a bigger mini-boss marker.
  - The act screen's heal line ("You recover N HP. Rests are on the map.", hidden when nothing healed) and low HP in red with a "Low HP" tag below 50% of max (`run.json` `ui.act`). The 50% is because the 30% heal means HP can never be at or under 30% after it.
  - "In slot: A / B / C" shows 3 names and then "+N more" (`ui.option.slot_now_max`); the offer fit was failing at 0.7 because of the unbounded list.
  - Excuse Me's cast preview shows its sweep; a five-knife fan previews as 5 lanes; new `ui.effect` text keys (detonate, stack cap, tick rate, attack speed); card text collapses identical shots to "N x (...)".
- **Tool:** `tools\run_offer_report.ps1 [-Seeds 1000] [-Offers 18] [-Lean X] [-Class rogue] [-SkipStarter | -CountStarter] [-Matrix]` (`tools/offer_report.gd`): the Fire, Bleed and Burn share of card offers and the Burn-dependent share of relic offers over many seeds, for a neutral bot, a Bleed-picking Burn-pruning bot and its mirror. With neither switch it reads the shipped `run.json` flag.
- Tests: 1954 -> 2083 test cases, 149 -> 157 suites, 1 skipped -> 0 skipped, 0 orphans, exit 0 (qa, 4b97a61).

#### Changed
- **[Director decision] D45 = B: a heal at the start of acts 2 and 3.** Old: no heal between acts (HP carried over). New: 30% of max HP (`data/run.json` `acts.start_heal` 0.3; 0 restores the old behaviour). The act summary reports `healed`; a run resumed from a save reports 0 (the heal is already in the saved HP). The bot cannot measure it (it ends every act at full HP); unit tests cover it and the playtester asks for a human run.
- **[Director decision] D44 = C: mini-bosses get their own attacks and behaviours, and each act gets a visible change.** Old (MAP3): a mini-boss is an existing enemy plus the mini-boss tier, with no new AI. New: a design change built in the **new slice MB1** (nothing built yet; GDD section 9, `docs/MAP.md` section 2 marks the old text superseded). The act 3 damage bump from the old option B waits for the sim after the heal.
- **[Director decision] D46 = B: the lean counts only cards added after the starting deck.** Old: every owned card counted, so a Fire Rogue's three starter Burn cards pushed Fire before any pick: a neutral Fire Rogue's Fire share of offers was 38.2% (30.0% with no lean; about 37% before BD3a). New: 30.0 / 30.8 / 29.8% (early / mid / late). `rewards.status_lean_skip_starter` true (`data/run.json`); false restores the old count. A starter card that is pruned and picked again still counts as starter.
- **[Director decision] D47 = B: a card you remove is never offered again that run.** Old: a pruned card came back at full weight. New: `RunState.removed_cards` (saved as `removed_cards`; an old save without it reads empty; `RunSave` refuses a non-string, empty or unknown id) is excluded from card offers and the merchant's stock; removing one copy bans the id; a pruned card on the shelf of the same merchant visit leaves it. Only debug paths (`--full-deck`, `--run-offer`, presets) can put one back in a deck. The Bleed-picking, Burn-pruning bot's late Fire share: 39.1% -> 31.6%.
- **Spite Knuckles retheme, old -> new:** "Every 4th light attack that hits sets the target Burning" (Burn 4 s) -> "...sets the target Bleeding" (Bleed 4 s). It is the Rogue's own relic and the Grudge Brawler relic, so it no longer pushes Fire.
- **`physical-rogue` debug deck** has 0 Fire cards (was 2, the rules' minimum before this slice: Hot Head became Bad Influence in sitting A and Fine Burn Then became Cutting Corners after qa's review). The deck rules need no Fire card.
- **Relic offers:** the share of the Rogue's elite and relic-room relics that need Burn: 62.5% -> 28.6% by count (4 of 14). Burn-dependent means keyword Burn and not Bleed (Second Wind reads either).
- **Pinned seeded hashes (re-baselined; the new cards fill the arena slots, and the aim fix below moved positions):** arena `-Seed 1 -Seconds 30` 1897787086 -> 3172486861, 90 s 4207041509 -> 916264160, `-Plan -Seed 1 -Seconds 30` 1160207333 -> 1317880580 (bare `-Plan` defaults to 90 s and is not pinned); bot sim `-Rooms 20 -Seed 3` 846850403 -> 3476063471 (moved with the new cards, unchanged by the aim fix).
- **The sim floors are re-scoped.** The old three-act floor (8/12 wins) is not a gate any more: the Rogue was 9/12 (MAP3), then 7/12, 21/36 pooled and 17/36 as BD3a landed, and 35/36 once the bot's aim was fixed (below). A plan-following bot with its own floor is MAP3b's; SIM1 (below) re-calibrates every floor.

#### Fixed
- **The sim bot's aim (a9d56fc).** `Player._apply_aim` ignored `aim_point_override`, so in every headless sim the bot's body faced a fixed direction and cones, projectile fans and attack dashes whiffed; the plan bot held facing-dependent cards uncast. Real play was never affected (the override is null for a person). **Every bot-measured balance number from before this fix is stale**: the H1 and H2 dodge-off clears, the MAP1 to MAP3 run baselines (including MAP3's 9/12, 10/12 and 57.5 s style numbers), and the BD3a fingerprint. No shipped value changed because of this. After the fix: `rogue-bleed-out` from room 1 went 0/12 -> 12/12; the Rogue three-act pooled score (seeds 1, 13, 25) 17/36 -> 35/36 (36/36 for the pre-BD3a build plus the fix); the Wizard seed 1 10/12 -> 9/12.
- **Fixed-bot numbers (information only until SIM1):** Rogue three-act pooled 35/36, Wizard 29/36. Boss-room parity against the standard Rogue deck: bleed-out 92%, grudge-brawler 109%, kindling 106% (inside the 70-130% line). Kindling vs Bleed Out fingerprint 0.61 with relics (0.45 without); a thin pass, re-measured by SIM1.
- `RelicManager._live_target`: a deferred relic trigger aimed at an enemy freed in the meantime raised "Trying to cast a freed object".
- `EnemyHpBar` leaked a `StatusStackLabel` per enemy freed before a deferred add (71 orphans, suite exit 101) (a614f76); the first fix logged "Error calling deferred method" once per run and one loaded run crashed with exit 139, so the label is now built inside the deferred call (e51981e).
- **MAP3 carry-overs closed:** `RunSave` refuses (does not clamp) `hp` at or under 0, `hp` above max, and `rejects_remaining` outside 0..`rejects_per_run`; `GamePause.reset()` now unpauses the tree; a straight (`--no-map`) run's win or loss deletes a save only when it owns a map run (the MAP3 entry's note that it deleted any save is fixed); `--run-room` must be a whole number from 1 to the run's room count (`abc`, bare, `0`, `1.5` and past the end exit 2; `--acts=1 --run-room=11` too).
- `tools\run_wave_sim.ps1` streams its output as it arrives. The Wizard `-Run` "hang" the MAP3 playtest hit was `Out-String` buffering; a 12-run three-act sim takes 12 to 15 minutes.

#### Playtest (2034c6e, no blocker; captures, the offer report and sims; no hand play)
- Difficulty check: not harder than the MAP3 tag, slightly easier (enemy, boss and player data unchanged since the tag; D45's heal is the only difficulty change). A human three-act run is the only real read while the bot is uncalibrated (eyes item 53).
- Findings routed by game-lead (42787f8): late offers are about 8.5% Bleed with 6 Bleed cards, so D48 asks whether to add common cards now or leave it to MAP3b's rares and legendaries (default: leave it). Stacking needing a source (Bad Influence or Serrated Excuse) is D25 = A working as designed; ux adds a cue that Open a Vein is better on stacks. Grudge Brawler using Heavy Sigh (a Burn relic) is accepted; a non-Burn heavy-attack relic goes on MAP3b's list. Pruning or rejecting a type also shrinking its offers is a MAP3b design-pass candidate. To MB1's ux: stack labels overlap each other, the elite marker and the detonate word; the mini-boss bar behind the Act 2 screen says "Act 2 Mini-boss"; "HP" is repeated on the low-HP line.

#### Director decisions (2026-11-09)
- **[Director decision] D44 = C, D45 = B, D46 = B, D47 = B.** Details under Changed above. Archived with their question text in `docs/RESOLVED.md`.
- **Playtest input:** the BD3a playtest found the Fire Rogue three-act run not harder than MAP3 (by data; no hand play yet).

#### Docs and process
- **New slice SIM1 (tooling) before MB1.** Re-baselines every sim number and makes the bot human-like enough (reaction delay, aim error, or a tuned plan) for floors to mean something; new floors come from human reports, including the director's "felt good mostly" three-act Rogue run. **Run order: BD3a -> SIM1 -> MB1 -> MAP3b -> MAP4 -> 3d -> BD3b** (MB1 is new from D44; before it the order was BD3a -> MB1 -> MAP3b).
- OPEN_ITEMS now holds only active items; answered ones go to `docs/RESOLVED.md` (D43 to D47 are there).
- Commits from sitting B carry a "Claude Sonnet 5.5" co-author line instead of the session's. Cosmetic; history was not rewritten.

### Slice MAP3: three acts, mini-bosses, scaling, save and resume

Commit range 05b7999..602210a. gameplay-dev sitting A 239c856..da739de (2026-11-07) and sitting B 5d85ee4..cd17992; ux 5a75570..96bbdeb; qa 890c9eb (PASS with carry-overs, `docs/reviews/2026-11-09-map3-qa.md`); playtest 02a8c5f (no blocker, `docs/playtests/2026-11-09-map3-short.md`); game-lead triage 40d64ee. Plan: `docs/MAP.md` sections 4.5 and 8; calls: `docs/DECISIONS.md`, the "MAP3 split", "MAP3 sitting A calls", "MAP3 sitting B calls", "MAP3 ux calls", "MAP3 qa calls" and "MAP3 playtest triage" entries. **A normal run is now 30 rooms in 3 acts.** The playtest used captures and bot runs, no hand play; a human run's length is not measured yet (OPEN_ITEMS 52).

#### Added
- **Three acts of 10 rooms** (30 in all). Each act is its own generated map, seeded from the run seed and the act number, with the same path rules per act plus two multi-act changes (`data/map.json` `multi_act`: relic route [4, 6] per act and at most 2 relic stages per path per act). Gold, HP, deck, relics and rejects carry from act to act. **There is no free heal between acts** (a game-lead interim call, now a director question, D45). `data/map.json` `acts` is the count (1 plays as MAP2).
- **Act-end mini-bosses** in acts 1 and 2 (room 10); act 3 ends in the existing boss. A mini-boss is a golem with its own tier entry plus adds (`data/run.json` `rooms.mini_boss`: `mini_boss_act1`, `mini_boss_act2`; no new AI; tier `tiers.mini_boss`; gold `gold.mini_boss`). **Interim reward (until MAP3b):** gold, a normal relic offer (pick 1 of 3 or skip) at the next act's tier odds, then a normal card offer. MAP3b replaces it with a boss-tier relic and rare or legendary cards.
- **Act scaling** (`data/run.json` `acts`, new: before this every room was x1): per-act multipliers for enemy HP, damage and gold. **Act 1 x1 / x1 / x1; act 2 HP x1.1, act 3 HP x1.2; damage x1 and gold x1 in every act.** The brief's starting values were act 2 HP x1.35 / damage x1.15 and act 3 HP x1.7 / damage x1.3; the run sim met its gates with the lighter ones (the new wave lists already add difficulty).
- **Wave lists for acts 2 and 3:** 4 combat and 2 elite lists per act from existing enemies (bigger mixes, more golems and shooters). Lists carry an `acts` field; act 1 keeps its lists.
- **Save and resume** (`RunSave`, `src/run/RunSave.gd`): one slot, `user://run_save.json`, versioned and validated. It is written at the map screen and at each room start, and deleted on a win or a loss. Quitting mid-fight and resuming restarts that room. A bad or old file is ignored with a warning, never a crash. Runs with a debug launch flag (including `--acts`) and headless runs never read, write or delete it. Straight (`--no-map`) runs are never saved, but by code reading a windowed one that ends in a win or loss still deletes an existing save (reported to game-lead). API: `RunSave.has_save()`, `load_save()`, `delete_save()`, `summary()`.
- **Continue** on the class pick screen when a save exists (it shows class, act and room, starts focused, and the class cards then say "(replaces your saved run)"). **The act transition screen** (`ActScreen`: "Act 2", a one-line summary of HP, gold and relics, a dry line and Continue; the map pick waits behind it).
- **UI wording and look:** a two-line HUD plate on multi-act runs ("Act 2 of 3" and "Room 14 of 30 - Type"; one-act runs are unchanged); whole-run room numbers on the reward, merchant, cleared, Game Over and win screens (`ActText`); the map shows act titles, rooms 11-20 and 21-30 in acts 2 and 3, and mini-boss node and "only way on" text; the merchant's coin on the map legend, the HUD plate and the shop title (`RunTypeIcon.coin`).
- **Launch and tools:**
  - `--acts=N` (debug: the run has N acts, 1 to 9; `--acts=1` is the MAP2 run; refused with exit 2 on a bad or repeated value; never saves). `--run-room=N` now takes 1 to 30 on a three-act run (31 exits 2).
  - `tools\run_wave_sim.ps1 -Acts N` (the run sim plays N acts; the report adds ACT lines and an ACTS TOTAL line), `tools\run_map_print.ps1 -Act N [-Acts M]` (print or sweep one act's map).
  - Capture presets `mini_boss_act1`, `final_boss_act3`, `act_transition`, `map_mini_boss`, `map_act2`; the one-act presets are pinned with `--acts=1`. `UxCapture` mode `continue_pick`.
- Tests: 1843 -> 1954 test cases (1 skipped: a deliberate bug probe for a hand-edited save), 143 -> 149 suites. New suite `map3_qa_test.gd` (act-boundary resume, 364 hostile save files, truncated files, determinism over 3 acts, exhausted pool in acts 2 and 3). Test `.uid` files are now tracked.

#### Changed
- **[Director decision] D41 = B, built here: relic prices and gold income, old -> new.**
  - Relic prices (tier 1 / 2 / 3, `data/run.json` `relics.prices`): 30 / 45 / 65 (MAP2) -> **60 / 90 / 130** on a one-act run (sitting A) -> **80 / 120 / 170** with three acts (sitting B).
  - Gold income doubled (`data/run.json` `gold`, combat / elite / mini-boss): combat 12-18 -> **24-36**, elite 30-40 -> **60-80**, mini-boss 45-55 -> **90-110**. `map.json` `estimate.gold_mean` 15 / 35 / 50 -> **30 / 70 / 100**; `estimate.merchant_prices` [30, 30, 45] -> **[60, 60, 90]** (one act) and **[80, 80, 120]** with three acts (`multi_act`). Every generated map, the golden-map hash and the capture presets stayed valid. Gold went up more than the brief's "only as far as needed" (25/55/80 would have failed the sweep's headroom); MAP3b does the final gold tuning.
  - Card price stays 40 flat until MAP3b adds rarity.
- **Strings, old -> new** (`data/run.json` `ui`):
  - merchant tile reason "No card can go: deck minimums" -> "No card can go. Add a card first.";
  - removal-screen text "Every card is needed to meet the deck minimums" -> "Every card is needed to meet the deck minimums. Add a card first, then come back.";
  - map line "Spend your gold at the merchant (the square)." -> "Spend your gold at the merchant (the square with the coin).";
  - act summary "HP %d of %d, %d gold, %d relics" -> "HP %d of %d, %d gold, relics: %d" (so it never says "1 relics").
  - New: the act screen's flavor line, button and hint; the map's per-act title and "Pick the next room. Every route ends at the mini-boss."; the mini-boss "only way on" lines; the class pick's Continue lines.
- The shop shrinks instead of scrolling when it is up to 4% too tall (`data/ui.json` `run_ui.shop_scroll_slack` 0.04). This fixes the 4 px overflow at 1280x720 when every tile says "Need N more gold".
- Relic offers in act 3 draw tier 1 and 2 at 5:25 for now (there are no tier 3 relics yet). An exhausted pool keeps the BD2 fallback: an elite or relic room with nothing left to offer gives a card offer.
- **`--run-node` now refuses a non-integer value with exit 2** (it was silently ignored; a MAP2 qa carry-over). `--run-node=999` still only logs an error.
- Save robustness (sitting A): `RunState.from_dict` no longer crashes on wrongly-typed `offer`, `deck` or `choice_log` entries or a null, array or object offer entry; a stale `offer` is cleared when nothing is pending; a damaged map drops `pending: "node"` (a soft lock); negative gold is clamped to 0; overlapping, over-cap and unknown relic ids are refused; `BossConfig.validate` no longer script-errors on a non-object attack. MAP1's two skipped save tests were un-skipped.
- Other MAP2 housekeeping (sitting A): run-arg refusals with tests, Liquidate Assets refreshing on every purchase, `Merchant.items()` at the relic cap, stale comments.

#### Verification (qa, 890c9eb)
- PASS with carry-overs. Per-act 1000-seed sweeps: 0 failures (worst 79 / 86 / 126 of 1000 attempts). Reload soak OK four ways. No-card gate 0/12 for both classes.
- **Unchanged:** arena `state_hash` 1897787086 (30 s) and 4207041509 (90 s), `-Plan` 1160207333, bot sim 846850403, `-NoMap` Rogue 12/12 at 57.5 s and Wizard 12/12 at 63.3 s.
- **Acceptance** (`-Run -Seed 1 -Runs 12 -Route first`, three acts): Rogue 9/12 and Wizard 10/12 wins (gate: 8/12); every act within +13% of act 1's bot time. Final boss median 47.0 s (Rogue) and 56.9 s (Wizard). Median relics at the end of acts 1 / 2 / 3: 3.0 / 5.5 / 7.0 (Rogue), 3.5 / 6.0 / 7.5 (Wizard). Median gold at the end of each act: 328 / 611 / 902 (Rogue), 333 / 611 / 835 (Wizard).
- **Other baselines (not gated):** `relic` route Rogue 10/12 at 43.3 s with 11 relics, Wizard 10/12 at 52.4 s with 11; `safe` Rogue 8/12 at 54.4 s with 5 relics, Wizard 10/12 at 63.5 s with 5. The old relic targets (`relic` 14 to 17, `safe` 6 to 8) are not met; they moved to MAP3b.
- Carry-overs: BD3a sitting A housekeeping (a hand-edited save with `hp` 0 or above max, or a bad `rejects_remaining`, still loads: a skipped probe; `GamePause.reset()` does not unpause the tree; the Wizard `-Run` sim that gave the playtester no output after 15 min); MAP3b (bots hoard 835 to 902 gold by the end of act 3; no tier 3 relics).

#### Playtest (02a8c5f, no blocker; captures and sim only)
- Smoke pass. The structure reads clearly (HUD, map titles, rooms 11-30, mini-boss node text) and the Act 2 screen's tone and single button work. Bot act times 246 / 288 / 251 s (Rogue, seed 300).
- Findings routed by game-lead (40d64ee): acts 2 and 3 feel like "act 1 with more" and the mini-boss does not look like an act-ender (director question D44, plus a named bar and a bigger marker for BD3a ux); the missing heal between acts is invisible (D45, plus an act-screen line "Your HP carries over. Rests are on the map." and low HP in red for BD3a ux); gold has no job in acts 2 and 3 (259 / 629 / 960 median) and goes to MAP3b's design pass; the win rate swings by seed (Rogue seed 300 won 2 of 6, against seed 1's 9 of 12). Human run length is unmeasured (the playtester guesses 20 to 30 min against the 30 to 45 target).

### Director decisions and feedback (2026-11-09)
- **[Director decision] D43 = B: card offers lean toward the statuses your deck applies.** It replaces the even draw across pools (GDD section 9). Built in BD3a. The starting rule is a game-lead default in `docs/DECISIONS.md`: weight x (1 + 0.25 per owned card that applies the status), capped at x3, tuned by data. Archived in `docs/RESOLVED.md`.
- **[Director decision] Class and element are a dual-class system; there is no "no element" option.** A player leans toward either side or stays hybrid. Recorded in GDD section 5 "Character creation".
- **[Director decision] Reprioritisation: non-Fire build variety is a priority.** BD3 is split: **BD3a** (physical Rogue: stacking, `detonate_status`, Bleed Out and Grudge Brawler cards, non-Fire relics) runs after MAP3 and before MAP3b; **BD3b** (Wizard depth) stays after 3d. MAP3b's relics and rare and legendary cards must cover Bleed and basic attacks as well as Burn.
- **Director feedback (his three-act physical/Bleed Rogue run, on the sitting B build):** "It felt good mostly." Problems: far too few physical and Bleed cards (1 card applies Bleed); about half his relics were Fire or Burn and no use to his build; he kept rejecting and pruning Fire offers; he felt trapped into Fire. game-lead's data: about 37% of a Fire Rogue's card offers are Fire, and 5 of the 8 elite and relic-room relics the Rogue can see need Burn, including Spite Knuckles. This is the only hand-play input on MAP3 so far.

### Docs and process
- **MAP3 split (2026-11-07):** MAP3 (structure: acts, mini-bosses, scaling, save and resume) and **MAP3b** (content: card rarity, rare and legendary cards, tier 3 and boss-tier relics, final gold tuning), each with its own tag. Reason: there were 13 relics (tier 1 and 2 only), no boss relics and no card `rarity`, so the 14 to 17 relic target and the mini-boss reward could not be built or tested.
- **MAP3 acceptance restated:** the bot's 30 to 45 min gate is replaced by 8 of 12 three-act wins per class on the `first` route and bot time per act within about 30% of act 1's. A human run of 30 to 45 min (GDD section 9) goes to the playtest and the director. Relic counts and "2 boss relics per run" moved to MAP3b.
- BD3 split into BD3a and BD3b on 2026-11-09 (see above). The README, ARCHITECTURE, CHANGELOG and RESOLVED updates are the MAP3 docs pass.

## 2026-11-06 (Slice MAP2: the merchant; D40 = A)

### Director answers on relic prices and merchants (D41, D42; answered 2026-11-06 after the MAP2 playtest)
- **[Director decision] D41 = B: keep the relic prices at 60 / 90 / 130 and raise gold income instead.** The shipped 30 / 45 / 65 was a game-lead default. Cards are tiered by rarity too, and a card is always cheaper than the equivalent relic tier (card price 40 flat -> by rarity in MAP3b). Built in MAP3 (see 2026-11-09). Recorded in GDD sections 4a and 9 and `docs/MAP.md` sections 3, 4.4 and 4.5; archived in `docs/RESOLVED.md`.
- **[Director decision] D42 = A: no merchant guarantee on a route** (the shipped behaviour, unchanged). A skipped merchant costs less from MAP3 on, because gold carries between acts.

### Slice MAP2: the merchant

Commit range ca5574a..110cc45. game-lead docs 4145235, b050aab, 1b43709, 1bf9eb6, a9c4f52, 46065c1, 110cc45; gameplay-dev MAP2-A 66ba317, bf80b35, 9321820 and MAP2-B 5801fe7..6a3e780; ux 8897701..accf46f (the merchant was turned on in 8994863); qa bbac2e0..38f20bd (PASS with carry-overs, `docs/reviews/2026-11-06-map2-qa.md`); playtest d503d36 (no blocker, `docs/playtests/2026-11-06-map2-short.md`). Plan: `docs/MAP.md` section 4.4. Calls: `docs/DECISIONS.md`, the four "2026-11-06 - MAP2" entries and the qa and playtest triage entries. **The merchant is on in shipped data.** Nobody has hand-played the shop yet (the playtest used captures and bot runs).

#### Added
- **The merchant node** (weight 8, at most 1 on any route (`max_merchants` is a path rule), rooms 4 to 9; some routes pass none). A merchant room has no fight. What it sells (amounts are `data/run.json` `merchant` and `relics.prices`):
  - 3 relics: 2 normal merchant-source slots plus a third slot that holds only shop-only relics (it falls back to normal stock when none is eligible);
  - 3 cards at 40 gold each (drawn by the reward weights);
  - card removal at 50 gold, then +25 for each removal bought at the merchant (rest-room removals do not raise the price). It goes through the same deck-minimum guard as the rest room;
  - relic prices by tier: 30 / 45 / 65. Boss-tier relics are never sold.
  - Stock is seeded from the run seed and node id, with no owned or given-up relics and no duplicates. Buy any number of items in any order, then Leave. Gold never goes negative.
  - **At the relic cap** a relic is still buyable: you give one up first (the BD2 step); Cancel charges nothing.
  - **Rerolls** only come from the relic Request for Quotation. A reroll redraws only the unsold slots.
  - **You can save mid-visit:** the open visit (stock, what is sold, rerolls used) is part of `RunState`, so a restore gives the same stock. Three pending screens: the shop, the removal list and the give-one-up step.
- **7 new relics (13 in total in `data/relics/`).**
  - Pool relics (sources elite, relic room, merchant): ASAP Notice [neutral, tier 1], Severance Package [rogue, tier 2], Paperwork Fire [wizard, tier 1], Grading Curve [wizard, tier 2].
  - Shop-only relics (`sources` exactly `["merchant"]`): Liquidate Assets [neutral, tier 2], Request for Quotation [neutral, tier 1], As Per the Attached Document [neutral, tier 2]. Each class now has 11 eligible relics (6 were not enough for a relic hunter to reach the merchant with a full pool).
  - Why Liquidate Assets is tier 2, not the documented tier 3: act 1's tier weights are 80/20/0 and a weight-0 tier is never stocked. Re-tier it in MAP3.
  - Rules are in the files (`rule_text`); numbers are not repeated here.
- **Engine** (66ba317, b521aeb): `Merchant` (stock, buying, reroll; pure), `RunMerchant` (turns it into the choice model and builds the panel's `view`), `MerchantConfig` (the `run.json` `merchant` block), `MerchantSwitch` (the all-or-nothing on switch, with `shipped_problems` checking the data lines flip together) and `MerchantPolicy` (the bots' choices). `RunState` gained `merchant_removals`, `gold_spent_merchant` and `merchant_visit`, all in the save round trip. The UI hook is `RunController.merchant_view()`.
- **New relic engine pieces** (5801fe7): a `damage_mult` stat (multiplies a source's hits before armor, and scales damage-over-time ticks), relic modifiers that scale with a run stat (`per_run_stat` and `per`; today `gold_spent_merchant`), a `merchant.free_rerolls` modifier, and a `tag` filter on the `hit_landed` relic event.
- **The shop panel** (ux 335f7bb..accf46f): two columns (relics left, cards right), Remove, Reroll and Leave in the footer, price pills, "Need N more gold", "Only sold here", a gold-left line and a give-one-up cost line. The tile reasons are short, with the full text in the tooltip. It fits 1024x600. Look values: `data/ui.json` `run_ui` (`shop_*`); words: `data/run.json` `ui.merchant`.
- **Launch flags and tools:**
  - `--run-node=N` (start a map run at node N) and `--run-gold=N` (start with N gold), for captures. `--run-auto-choose` now also splits ids on `+` (merchant ids hold a colon, and `capture_screenshot.ps1` splits `-Extra` on commas).
  - `--merchant`: turns the merchant on for one launch from `data/merchant_on.json`. Now redundant, because the shipped data has it on.
  - `tools\run_wave_sim.ps1 -Merchant` (same patch, for the sim), `tools\run_map_print.ps1 -Merchant -Routes -From N -Set "path=JSON"` (`-Routes` prints per-route medians in a sweep, `-From` starts the sweep at a seed, `-Set` overrides one config value and may repeat). `-Seed` map prints now list node ids per type.
  - `data/merchant_on.json`: the patch that holds exactly the values the merchant switch changes.
  - Capture presets `merchant_shop`, `merchant_shop_poor` and `merchant_removal` (qa). The wave sim reports merchant spending and a relic-trigger counter (`relic triggers fired:`) (qa).
- Tests: 1737 -> 1843 test cases (2 skipped), 137 -> 143 suites.

#### Changed
- **[Director decision] D40 = A (2026-11-06): every route has at least 1 rest.** `data/map.json` `path_rules.min_rest` none -> 1 (a new rule, validated, checked on every path and by the sweep). The other options were B (no guarantee) and C (a fixed rest on room 9). Recorded in GDD section 9 and `docs/MAP.md` section 3; archived in `docs/RESOLVED.md`.
- **Data values forced by `min_rest` (MAP2-A, accepted by game-lead), old -> new:**
  - `types.rest.weight` 10 -> 25 (20 and 30 were tried: a worst case of 905 attempts, or no better). Cost: more rest nodes. `max_rest` 2 and `min_fights` 6 still cap them per path.
  - `max_attempts` 200 -> 1000 (the allowed ceiling). At 200, 351 of 1000 seeds failed.
  - `MapGenerator` `TYPE_DRAWS_PER_GRID` (code) 10 -> 40, plus a one-pass rest pre-check. About 3x faster (a 1000-seed sweep took about 305 s at 10). Seeds that succeeded within 10 draws on their first grid keep their map; the rest generate different maps.
- **Switching the merchant on (ux, 8994863), old -> new:**
  - `types.merchant.weight` 0 -> 8.
  - `path_rules.relic_route` [5, 7] -> [6, 8] (the director's 6 to 8 relics for a relic hunter).
  - `estimate`: `merchant_price` 60 and `merchant_stock` 3 replaced by `merchant_prices` [60, 60, 90], then set to [30, 30, 45] with the prices below.
  - **Relic prices (new): none -> 30 / 45 / 65 for tier 1 / 2 / 3.** MAP0 had planned 60 / 90 / 130. With 60/90 the relic route's median was 5 relics, with 40/60 also 5, with 30/45 it is 6. With the old estimate and `relic_route` [6, 8], 284 of 1000 seeds failed to generate. **This is D41, a game-lead default waiting on the director, not a director decision** (the playtest added option D, 45/65/90, which qa's numbers say drops the relic route below 6). Cost: a tier 1 relic (30) is cheaper than a card (40) or a removal (50). The relic route sits exactly on the floor of 6.
  - The four lines flip together; `MerchantSwitch.shipped_problems` checks it.
- **The safe-route bot target** changed from a median of 2 to 3 relics to **at most 3** (the median is now 1 with the merchant on). The safe bot buys a removal, then a card, never a relic. `first` and `random` shop the same way.
- **Run sim baselines, old -> new:**
  - The straight run (`-NoMap`) moved because the 7 new relics widen the offers: Rogue 12/12, 57.3 s -> 57.5 s; Wizard 12/12, 62.5 s -> 63.3 s.
  - The arena hashes (1897787086, 4207041509, `-Plan` 1160207333) and the bot sim (846850403) did not move.
  - Map-on route numbers (`-Run -Seed 1 -Runs 12`, merchant on, median relics in brackets; qa's re-baseline). MAP1 values in the last column are for comparison:

    | Route | Rogue | Wizard | MAP1 (Rogue / Wizard) |
    |---|---|---|---|
    | first | 11/12, 58.1 s (3) | 11/12, 70.9 s (3) | 12/12, 66.2 s / 10/12, 60.6 s |
    | relic | 12/12, 56.4 s (6) | 12/12, 54.6 s (6) | 12/12, 52.1 s / 11/12, 63.2 s |
    | safe | 10/12, 57.6 s (1) | 12/12, 67.3 s (1) | 12/12, 58.4 s / 12/12, 65.0 s |

- **Capture presets re-pinned** (9321820): `map_mid`, `map_room9` and `map_chest_medium` to seed 54, `map_chest_large` to seed 157, because the generator change moved their maps. `removal_screen` and `bd2_relic_*` now pass `--no-map` (MAP1 carry-over fixed).
- **UI text and layout, old -> new** (ux; full list in DECISIONS "MAP2 ux calls" and `git diff ca5574a..110cc45 -- data/run.json data/ui.json`):
  - The room 9 to boss pick is now labelled "Face the boss" (title, line) instead of a bare one-option pick.
  - The relic-room offer title shows the chest size: "Relic room" -> `room_title_chest` "%s (%s chest)".
  - Relic Skip line: "Take nothing. It is free and leaves your card rejects alone." -> "Take nothing. Free: your card rejects stay as they are."
  - Map merchant hover: "Merchant: spend gold" -> "Merchant: spend gold on relics, cards or a card removal".
  - Map legend font 15 -> 18 and hint font 15 -> 17 (`data/ui.json` `map_screen`); the small-chest dots and Spite Knuckles' pips were enlarged for 1024x600.
  - New: a gold line on the map ("Spend your gold at the merchant (the square)."), shown only while a merchant can still be reached; the merchant node has a coin. The legend's merchant icon is still a plain square (cosmetic, open).

#### Fixed
- **`MapGenerator` script error when no node type is a candidate** (the `:59` carry-over): fixed in 66ba317 and its test un-skipped.
- **Capture presets landing on the wrong rooms with the map on** (`removal_screen`, `bd2_relic_elite`, `bd2_relic_room`, `bd2_relic_swap`): they now pass `--no-map`.
- **The dead `RelicProgress._triggers` fallback** was removed (8897701).
- The suite was ready for the switch before it happened: it ran green with the merchant off and on (e59a25f), so there was no red-suite return trip like MAP1's.

#### Docs and process
- **qa verdict: PASS with carry-overs** (no blocker). The sweeps found 0 failures on seeds 1 to 1000 (worst 479 of 1000 attempts) and on 9000 to 9999 (worst 410). The no-card gate is 0/12. Every number that must not move did not move. qa wrote 22 independent cases (shop fuzz, stock, determinism, prices, removal guard, swap, reroll, saves). Carry-overs are routed: gameplay-dev MAP3 housekeeping (`--run-node` and `--run-gold` accept bad values silently and have no unit tests; a stale "ships off" comment in `RunController.gd`; Liquidate Assets' stat refreshes only on a relic buy; `Merchant.items()` shows a relic as buyable at the cap when nothing can be given up, unreachable until boss relics exist), and BD3 (Request for Quotation is in about 79% of shops because the shop-only slot is tier-weighted; the Rogue safe route went from 12/12 to 10/12; Paperwork Fire rarely fires in real runs; watch Severance Package chains).
- **Playtest: no blocker** (captures and 40 bot runs, seed 200; nobody played by hand). Rests do not make runs too safe (about 1.1 to 1.4 per run, still 6 to 7 combat rooms). Findings routed: the shop opens focused on a purchase and stays that way (the 0.4 s arm delay already catches a carried-over Enter; eyes item 51 asks the director); **D42** (should every route pass a merchant? 5 of 8 first/safe routes reached one; default A, no guarantee) goes to the director; D41 got option D.
- Open director questions after this slice: D41 (relic prices) and D42 (a merchant on every route); see `docs/OPEN_ITEMS.md`.

## 2026-11-05 (Slice MAP1: the branching map)

### Slice MAP1: the branching map

Commit range 9cde725..bb328ed. gameplay-dev MAP1-A afdf30d..ed4e2aa, MAP1-B 2181b9b..3a2d9d8 and the post-flip fixes 3841b41..0226ec9; ux a1a4155..ac7baa2 (map turned on); qa 19272da..e1c7c5d (PASS with carry-overs, `docs/reviews/2026-11-05-map1-qa.md`); playtest e1e31b5 (no blocker, `docs/playtests/2026-11-05-map1-short.md`). Plan: `docs/MAP.md`. Calls: `docs/DECISIONS.md`, entries "MAP1 relic nodes on rooms 3-8" to "MAP1 qa: correction and carry-overs routed". The map is on by default.

#### Added
- **The run is a branching map of 10 rooms, on by default** (`data/map.json` `enabled` true; turned on in 9dd161b).
  - The map is generated from the run seed (its own RNG stream, so the spawner and player streams are untouched) and checked against every path rule (`MapRules`). A map that cannot meet the rules after `max_attempts` fails loudly.
  - You pick each next room on the map screen. A view-only map opens from the pause screen.
  - **Node types and what they pay:**
    - combat: a card offer and gold (12 to 18);
    - elite: a relic offer and gold (30 to 40);
    - relic stage (`relic_room`): a treasure chest, small, medium or large (weights 50/35/15), no fight, on rooms 3 to 8;
    - rest: heal or remove a card;
    - boss: room 10, pays nothing.
  - Merchant, mini-boss, curse and buff nodes are in the schema with weight 0 (not generated yet; MAP2 to MAP4).
  - **Gold is earned only**; spending comes in MAP2. It is paid once, when the room is finished (`_finish_room`), rolled from the run seed and node id so a reload cannot pay twice. Gold shows on the HUD, with a "+N" when a fight pays. Amounts: `data/run.json` `gold`.
  - `--no-map` gives the old straight run unchanged (verified by qa: Rogue 12/12 at 57.3 s, Wizard 12/12 at 62.5 s, the BD2 numbers exactly).
- **Engine** (afdf30d, ed4e2aa, 2181b9b): `MapConfig` (loader and validator, unknown keys rejected at every level), `MapGraph` (pure helpers), `MapRules` (path rules and the relic estimate), `MapGenerator` (seeded grid walks), `RunNodes` (the pick-next-node choice, gold rolls, chest odds, hover text; pending choice `PENDING_NODE`), `MapLaunch` (`--map` / `--no-map`) and `RouteBot` (route policies for the sim). A run is a map run when its `RunState` holds a map; `RunState` also gained `map`, `path`, `gold` and `xp_earned`. Chest sizes are assigned in a post-pass with their own stream, so map layouts did not change when chests were added.
- **Launch flags:** `--map` and `--no-map` (give both, repeat one, or give either a value and the launch exits 2 with "Launch refused: ..."). `--run-room=N` now lays the path along the first route (no gold for the skipped rooms).
- **Map screen and gold UI** (ux a1a4155..ac7baa2): `MapScreen`, `MapCanvas`, `MapNodeButton`, `MapLayout` (pure geometry and focus order), `GoldBadge` (HUD and map header). Default focus lands on a plain fight, so a reflexive Enter never takes an elite or a chest. Only reachable nodes take focus while picking. The pick swallows Space and the slot keys. New node shapes: merchant square, mini-boss triangle, curse X, buff up-arrow; chest size shows as hexagon size plus 1 to 3 dots. The legend lists only the types on the current map. The gold badge steps aside for the class pick and Game Over.
- **BD2 playtest readability carry-overs** (b6a76cf): `RelicCueLayer` and `RelicCues` (a floating relic name and ring where it triggered; repeats merge into "x3", at most 6 cues), `RelicProgress` (pips on a chip of an every-Nth relic; reads the new `RelicManager.trigger_progress`, 1958843), distinct chip marks within the held set, the pause relic list on an opaque plate, clearer Skip text that explains rejects, and an "After Move (Ctrl)" tag of 12 px or more above the slot.
- **Tools:**
  - `tools\run_map_print.ps1` (`-Seed`, `-Route`, `-Sweep N`): prints a seed's map and path-rule scores, or sweeps seeds 1..N for failures. Exit 1 on a rule break.
  - Wave sim: `-Route first|relic|safe|random`, `-Map`, `-NoMap`, and per-run route lines plus a ROUTE SUMMARY. Route bots live in the run sim because `bot_sim` builds no rooms.
  - Reload soak: `-Map` adds a map pass; without it the soak pins the straight run.
  - Capture presets `map_start`, `map_mid`, `map_room9`, `map_chest_large` and `map_chest_medium`.
- Tests: 1591 -> 1737 test cases (3 skipped, the carry-over tests below), 130 -> 137 suites.

#### Changed
- **Data and design values, old -> new:**
  - `data/map.json` `path_rules.min_branching` 0.6 -> 0.4. Four random walks gave no valid grid in 20,000 draws at 0.6. Revisit if routes do not feel like decisions (a merge-biased walk is the fix).
  - Type weights: combat 50 -> 40, elite 14 -> 16, relic_room 10 -> 14, rest 10 -> 10. Cost: fewer combat nodes, so fewer card offers and less gold per route; more elites and relic stages.
  - Relic node window (rooms) 3-9 -> 3-8, so room 9 never holds one (the BD2 playtest said a relic on room 9 gets one fight of use). The straight run's relic room is unchanged.
  - Large chest `min_tier` 2 -> 1 until tier 3 relics exist (with 2 tier 2 relics and no tier 3, a large chest with the floor would offer at most 2 relics, then fall back to cards). Restore 2 in MAP3.
  - `data/run.json` gained a required `gold` block (combat, elite and mini-boss ranges; boss, rest and relic stage pay 0).
  - The `rooms.relic_room: []` stopgap in `data/run.json` is removed.
  - `ui.relic.swap_line_one` is now validated by `RunConfig` when present.
- **Map screen layout values, old -> new** (ux; table in DECISIONS "MAP1 ux calls"): room plate 280 -> 304, relic chip 26 -> 30, relic font 12 -> 15, condition font 11 -> 13, `relic_list_max_height` 150 -> 320 (new min 90), `relic_list_width` 560 -> 640. The boss bar width is now floored to whole pixels.
- **Run sim baselines with the map on** (`-Run -Seed 1 -Runs 12`; plain `-Run` follows the first route): Rogue 12/12 at 66.2 s boss median, Wizard 10/12 at 60.6 s. Other routes are in the README. The map-off run (`-NoMap`) keeps the BD2 numbers.
- Elites and the relic stage on the map reuse the BD2 relic offer; the class pick still comes first and only at the start of a map run (788eca8).

#### Fixed
- **c1e ghost-look flake root-caused and fixed** (eee5813, qa): a test setup race (the pass-through grant landed after depenetration had already separated the bodies under load). 24/24 under CPU load, was 7/24 failing. The flake the README listed as known and unfixed is gone.
- **The suite was briefly red after the map flip** (49 of 1709 cases fail, 3b78f46): tests about the straight run now pin it with `RunSession.map_override = 0` (3841b41, ac7baa2, 19272da); old-data pins were updated to the shipped data.
- The reload soak runs with the straight run pinned and gained a map pass (1958843).

#### Docs and process
- MAP1 ran as two gameplay-dev sittings: A (engine, shipped with the map off) then B (run flow), then ux turned the map on and qa re-baselined. Route bots live in the run sim, not the bot sim; this corrects MAP.md section 8 (DECISIONS, "MAP1 split into two gameplay-dev sittings").
- **qa verdict: PASS with carry-overs** (no blocker). Independent generator sweep: 1000 seeds the dev sweep never used (5000..5999), all pass; maps identical across processes. qa corrected a dev baseline: Rogue relic route is 12/12 at 52.1 s, not 11/12 at 52.9 s (the README has the corrected number). Carry-overs routed: the `bd2_relic_elite`, `bd2_relic_room`, `bd2_relic_swap` and `removal_screen` presets land on the wrong rooms with the map on, the generator script error and the dead `_triggers` fallback (all MAP2); the `from_dict` node-pending soft lock and negative gold (MAP3, before any save file exists). None is reachable from play or shipped data.
- **Playtest: no blocker** (bot sim and captures only; nobody played by hand). Findings: both room-1 nodes are plain combat, so the first choice is cosmetic; the "safe" route often is not safer (3 of 4 Rogue routes had no rest); gold has no use until MAP2; the bot runs are far shorter than the GDD's 30 to 60 minute target (a pacing question, not a MAP1 regression).
- **New director question D40: should every map route have a rest?** Options A (default: at least 1 rest on every path, a new `min_rest` rule, built in MAP2), B (no guarantee), C (a fixed rest before the boss). Open, no decision yet (`docs/OPEN_ITEMS.md`).
- **Human-playtest note, 2026-11-05 (director feedback, recorded):** "Relics feel fun so far, builds are starting to get more exciting and strategy starting to fold in." Archived with the answered part of item 49 in `docs/RESOLVED.md`.

## 2026-11-04 (Slice BD2: relics; Slice BD1: synergy core; director decisions D34-D39; Slice PL3 below)

### Slice BD2: relics

Commit range de84af1..eb290e1. gameplay-dev BD2-A 3b1ac07..fe051cc (engine) and BD2-B 673db13..1af42c5 (content and run flow); ux 4040259..92e4a31 and the fix 9901776; qa 9f9a241..1d9d3b9 and the addendum 1b53f62 (PASS with carry-overs, `docs/reviews/2026-11-04-bd2-qa.md`); playtest no blocker (`docs/playtests/2026-11-04-bd2-short.md`, 87116a8). Planned tag: `playtest-2026-11-04-BD2`. Plan: `docs/BUILD_DEPTH.md` section 4. No director decisions were made in this slice.

#### Added
- **Six relics** (673db13), one file each in `data/relics/`: Pyre Insurance, Smoldering Grudge, Lingering Embers, Second Wind (Unwillingly), Spite Knuckles and Heavy Sigh. Rules and numbers are in the files. Exit Strategy slipped to BD3 (a line of fire along the dash path needs new zone placement code).
- **Elite rooms now offer a relic** (pick 1 of 3, or a free Skip that spends no reject) instead of a card offer; with nothing eligible the elite gives its card offer (0273b65).
- **A relic room** (0273b65, aa6be14): once per straight run, with no fight, offering the same. It turns one combat room into the relic room (the run stays 10 rooms), on on-screen rooms 3 to 9 (`first: 2, last: 8` in `data/run.json`), never beside the rest room, the elite or another relic room. Its plate reads "Relics". MAP1 replaces it with a map node.
- **Relic cap 20 and the give-one-up step** (0273b65; the rule is D34 = C, decided earlier in BD1 and built here): at the cap, taking a relic first asks which owned relic to give up. Cancel keeps everything (and, since 9901776, is focused by default). Boss-tier relics can't be given up. No duplicates, and a given-up relic never returns that run. Tier odds per act are in `data/run.json` `relics.tier_weights` (act 1: 80/20/0, act 2: 15/70/15, act 3: 5/25/70; the straight run uses act 1). `relics.enabled` false gives the pre-BD2 run exactly.
- **The full CombatEvents relay** (93abb5c): `hit_landed`, `enemy_killed`, `status_applied`, `status_ended` (reasons `expired`, `owner_died`, `consumed`), `attack_fired`, `dash_ended`, `player_damaged`, `zone_started/ended`, `room_started/cleared`, with an `origin` string on every hit and status (`light`, `heavy`, `card:<id>`, `status:<id>`, `relic:<id>`, `enemy`). On a kill the order is `hit_landed`, `enemy_killed`, `status_ended(owner_died)`, then the enemy's own died handler.
- **`RelicManager`** (c51c718, fe051cc): a per-room child of the run, not an autoload. Relic effects run deferred (end of frame) because Godot blocks spawning a projectile or dash inside a physics callback. A recursion guard ignores relic-origin events unless a trigger sets `allow_relic_origin`, and chains stop at depth 1. Counters and internal cooldowns reset every room.
- **Relic loader and validator** (c51c718): `RelicSchema`, `RelicDatabase`, `RelicConfig`, `RelicOffer`. Reserved `sources` values (`starter`, `event`, `altar`, ...) and `sacrifice_cost` are accepted but unused; `rule_text` and `flavor_text` are required (673db13). A missing or empty `data/relics/` means no relics.
- **New stats and effect template** (673db13): `card_damage_mult_vs_status.<id>` (card-origin damage only), `zone_duration_mult` (clamped to the zone cap) and `zone_status_chance` (additive, capped at 1); the effect template `reduce_cooldown {slot_type, seconds}` (used by Second Wind).
- **`JsonDataTable.get_raw`** (7d11d75), for validators that must see a non-object entry.
- **HUD and screens** (ux 4040259, e1a216f, 2d04186, 6ffff7b):
  - a relic chip row under the dodge pips (two-letter mark, pool-colour frame); a trigger lights the chip and shows a name tag, and rapid repeats stay lit with an "xN" count instead of strobing (`RelicRow`, `RelicFlash`);
  - relic offer cards (a "Relic" band, tier, pool, keyword chips, rule text, flavour) and a green "Free" Skip tile;
  - the give-one-up screen (a "Taking: X" plate, the list to give up, a "Cannot be given up" row for boss relics, Cancel);
  - the pause screen lists owned relics (name, rule, flavour) and notes given-up ones; the list scrolls with Up and Down.
- **Launch flags** (0273b65): `--relics=a+b`, `--relic-offer=a+b+c` and `--relic-cap=N`. Bad input (unknown or repeated id, an offer longer than `relics.offer_count`, a cap below 1) exits 2 with "Launch refused: ...".
- **Capture tooling** (2ccbc73, 92e4a31): presets `bd2_relic_elite`, `bd2_relic_room`, `bd2_relic_swap` and `bd2_pyre_explosion`; a scenario `relics` key; the scenario `bd2_pyre_explosion`.
- **Sim tooling** (2ccbc73, 1f74ff6, 1aff708): wave sim `-Relics`, `-RelicCap`, `-Swap`, `-NoRelics`, damage by source (including relics), fingerprint spread, relic pick/skip/swap counts, a `BOSS TIMES` line with timed-out fights apart, and a soft-lock detail line; bot sim `-Swap` (with `-Plan -Deck`); the bot relic policy `RelicPolicy`.
- Tests: 1413 -> 1591 test cases, 121 -> 130 suites (gameplay-dev's BD2 suites, ux's, and qa's `bd2_qa_test`; 1591 verified by a full run in the docs pass).

#### Changed
- **`chip_keyword_color` `#d8c8ff` -> `#b8dcff`** in `data/ui.json` (ux 6ffff7b), so keyword chips don't clash with the relic violet.
- **BD1 readability fixes from the playtest** (ux 3bf739a): the primed marker has a 12 px font floor and flashes "USED" or "GONE" when the prime ends; an unlit slot shows a dim condition line such as "Needs Burn" (it honours its font floor, 6ffff7b); a card that is both Keystone and Payoff gets one gold "Keystone + Payoff" chip; reward cards that need a Movement cast note that the dodge doesn't count; "3 s" no longer breaks across a line.
- **`status_damage_mult` validator floor** (7d11d75): a buff or relic modifier at or below -1 is rejected. The factor stats added in 673db13 have the same floor.
- **Run baselines with relics on** (wave sim `-Run -Seed 1 -Runs 12`, verified by tech-writer): Rogue and Wizard each won 12 of 12; boss-time medians are 57.3 s (Rogue) and 62.5 s (Wizard); relic damage is about 1% of all damage (Rogue 0.45%, Wizard 1.15%, from qa). The bot sim can't carry relic baselines (it builds no rooms), so these are `wave_sim -Run` numbers. With relics off (`-NoRelics`) the run line matches the pre-BD2 repo.
- **No seeded hash moved.** Arena `-Seed 1` 30 s 1897787086 and 90 s 4207041509, arena `-Plan` 1160207333, bot sim 846850403 and every `-Plan` checksum are unchanged from BD1.
- Relics roll their chances on the player's `status_rng`, so holding relics shifts card status rolls (expected; only relic runs).

#### Fixed
- The seed 7 no-card Rogue "soft lock" (`-Run -LightHeavyOnly -Class rogue -Seed 7`) was a bot deadlock, not a game bug: after 45 s with no kill and one enemy left, the bot stopped dodging. It now reads LOST (1aff708).
- `JsonDataTable.get_entry` no longer crashes on a non-object entry; it errors loudly and returns `{}` (7d11d75).
- The `slice6_qa_test` same-seed crowd flake is mitigated by one discarded warm-up crowd run (7120158 found the cause: the first crowd run in a suite differs from the rest from tick 73; qa applied the patch in b770c4c). About 1 failure in 10 isolated runs before, 0 in 15 after.
- Give-one-up screen (9901776): it opens with Cancel focused, and the text is singular for a cap of 1 ("You hold 1 relic").
- BD1 qa carry-overs (qa b55f5e8): Fan the Flames' cooldown is asserted on the first card line, `w1b_content_test` skips the four BD1 Fire cards by id instead of tag, an escaped newline in `m3c_qa_test`.

#### Docs and process
- BD2 ran as two gameplay-dev sittings, BD2-A (engine, no visible change) and BD2-B (content and run flow), then one ux, qa, playtest and docs pass (3b1ac07).
- Correction to the BD2 plan: the bot sim can't move with relics (see Changed); relic baselines are the `wave_sim -Run` numbers (DECISIONS "BD2-B").
- The relic room keeps on-screen rooms 3 to 9 for now (about 31% of seeds put it on room 9); MAP1 replaces it. 3d item 6a (save robustness: `RunState.from_dict` crashes on a null, array or object `offer` entry) moved into MAP3, before the save file ships.
- Known issues, not fixed in BD2 (full list: `docs/reviews/2026-11-04-bd2-qa.md`, "Carry-overs"): `c1e_cues_test` "ghost look lasts until the player is clear" is a flake that predates BD2 (about 1 in 5 isolated runs), routed to qa with MAP1; the chain-depth cap covers only work inside the deferred flush (a relic-spawned projectile or zone that hits later runs at depth 0; nothing shipped does this); `from_dict` doesn't check that owned and given-up relics are disjoint, fit the cap or exist; `RunConfig._validate_relic_text` doesn't format-check `swap_line_one`; the pause relic list has no backing panel at 1024x600; the `rooms.relic_room: []` stopgap in `data/run.json` goes with MAP1.
- Playtest findings (`docs/playtests/2026-11-04-bd2-short.md`): no blocker; captures and scripted input only, no hand play. Fixed before close: the give-one-up focus and plural. Not faults: the Wizard offered Spite Knuckles (only through `--relic-offer`, which skips the pool filter), and "20 held" (the cap is 20). Carried to MAP1's ux step: a floating relic name or ring at the trigger point, a Spite Knuckles counter, hard-to-tell-apart chip initials, the pause list showing 2 of 3 relics in a short box, "Reject" unexplained on the relic offer, and "After Move" naming the key. Kept as built (game-lead): the relic room up to room 9, and Spite Knuckles counting per room. Balance signal for BD3: with relics on, the Controlled Burn `-Plan` boss median drops 73.4 s -> 54.2 s (6 runs, noisy).
- Director note, not a decision: a playtester (the director's brother) suggested making the game free to play and charging only for cosmetics. The director isn't on board: in a single-player game cosmetics probably sell poorly, since they sell mostly where players want to look good in front of others. Recorded in GDD section 15 (de84af1), not scheduled.
- README (tech-writer): new Relics section, the `--relics`, `--relic-offer` and `--relic-cap` flags, the four BD2 capture presets and the pause capture command, the wave sim and bot sim BD2 options, and a rewritten Last verification block. ARCHITECTURE: the Relics section (relay, `RelicManager`, offers, `RunController` relic API, UI pieces), "A relic" checklist and the new sharp edges.

### Slice BD1: cards start to work together

Commit range c1754cd..33765f0. gameplay-dev BD1-A a141865..7c5a66b (engine), BD1-B 3e297d5..49b117b (content and tooling); ux b61c388..1d3cbda; qa PASS with carry-overs (`docs/reviews/2026-11-04-bd1-qa.md`, 2796aa4); playtest no blocker (`docs/playtests/2026-11-04-bd1-short.md`, 433ca0b). Planned tag: `playtest-2026-11-04-BD1`. Plan: `docs/BUILD_DEPTH.md` sections 3 and 5 to 7.

#### Added
- **Tags and keywords** (a141865). A card's tags are derived from its effects (Projectile, Melee, Area, Zone, Dash, Heal, Burn, Bleed, Buff) by `src/cards/CardTags.gd`, so nobody writes them by hand. Authored `keywords` (Primer, Payoff, Keystone) are validated against the new `data/keywords.json` (`src/cards/KeywordDatabase.gd`). `CardDatabase.tags_for(card_id)` is the API.
- **The CombatEvents relay** (6ca48f0). A new autoload, `src/core/CombatEvents.gd` (class `CombatEventsRelay`). It holds a game-time clock and a short cast history (`src/cards/CastHistory.gd`) and announces each card cast. BD2's relics will listen here. Code that must also compile in an `-s` script reaches it through `CombatLink.events()`.
- **Effect conditions** (6ca48f0). Any card effect can carry an optional `condition` next to `template` and `params`; the effect is skipped when it is false. Types built: `target_has_status`, `cast_within` and `zone_active` (`src/combat/EffectCondition.gd`). The later BUILD_DEPTH condition types are rejected by the validator until they exist.
- **Primed buffs** (6ca48f0, 7c5a66b). A `buff` with `consume_on_cast` and optional `charges` is used up by the next matching casts, or when its duration ends. A primed cooldown skip is the stat `slot_cooldown_skip.<slot>`. A card never uses up its own prime.
- **`status_damage_mult`** (6ca48f0): a stat (`status_damage_mult.<status>`) that scales the damage a caster's damage-over-time statuses deal. Only status ticks read it.
- **aoe `anchor: "caster"`** (6ca48f0): a delayed blast stays where the caster stood when the card was cast (Parting Gift uses it). It can't be combined with `max_range`.
- **8 new cards** (3e297d5): Fan the Flames, Heat Sink, Kindling and Slow Burn (Fire pool), Drive-By and Momentum, Unfortunately (Rogue pool), Parting Gift and Well, Actually (Wizard pool). They carry the new keywords and conditions. Numbers are in `data/cards/`.
- **4 archetype debug decks** (3e297d5): `rogue-kindling`, `rogue-hit-and-run`, `wizard-controlled-burn`, `wizard-departure-lounge` in `data/debug_decks/`. `--list-decks` shows them. The five older presets were updated for the new cards (the `mixed-*` decks' `full` lists now include them).
- **Plan-aware bot** (3e297d5, 5be84e9, 22ee886). `src/debug/PlanPolicy.gd` plays the card slots from the `condition` data: it casts a payoff when its condition is live, swaps a card that can't pay off soon, and spends Movement to set up a combo. Both sims take it: `tools\run_wave_sim.ps1 -Plan` and `tools\run_bot_sim.ps1 -Plan`; the bot sim also takes `-Deck <preset>` with `-Plan`. Without `-Plan` the standard policy runs unchanged. The bot sim uses a stand-in caster (`tools/sim_caster.gd`).
- **HUD cues for the new rules** (ux b61c388, ba8c9ad):
  - tag chips on every slot (up to 3; keywords filled, derived tags outlined; `src/ui/ChipRow.gd`);
  - a **LIVE glow** (yellow rings, corner brackets and a LIVE pill) on a slot whose condition is true now, eased so it doesn't flicker (`src/ui/SlotCues.gd`);
  - a **primed marker** (a cyan bolt, "xN" for several charges, and a drain bar) on a slot with a primed buff.
  - The data for all three comes from `src/cards/SlotSynergyView.gd` and `SlotSynergy.gd`; look values are in `data/ui.json` `hud`.
- **Keystone chips on rewards and removal** (ba8c9ad): the card offers and the removal grid show the same chips; a keyword's rule text is a tooltip only.
- **Capture and launch tooling** (17fbe44): `tools\capture_screenshot.ps1 -Preset <name>` runs a named capture from `tools/capture_presets.json` (`reward_screen`, `removal_screen`, `boss_smash`, `bd1_reward_keystone`, `bd1_reward_keystone_wizard`, `bd1_glow_target`, `bd1_primed`, `pl3_heavy_bolt`). `--run-offer=a+b+c` forces the first reward offer (capture only). Scenarios take two new keys, `deck` (a fixed card list) and `_note`. New capture scenarios `bd1_glow_target` and `bd1_primed`; the `pl3_*` ones now use fixed decks.
- Tests: 1289 -> 1413 test cases, 111 -> 121 suites (gameplay-dev's BD1 suites, ux's, and qa's `bd1_qa_test`).

#### Changed
- **HUD card slot height 134 -> 142 px** (ux 4c8ffb6) to make room for the chip row (`data/ui.json` `hud`). The `pl3_qa_test` pin moved with it.
- `CardSummary.effect_line` puts condition lines after the cooldown, each on its own line (ux ba8c9ad).
- Card buff wording now covers the primed cooldown skip and `status_damage_mult` (3e297d5).
- **Seeded baselines rebaselined.** The new cards fill the sim slots, because the arena player and the bot sim fill slots from every card in the owned pools; qa proved the 8 new cards are the only cause (taking them out restores the old hashes).
  - arena wave sim, seed 1, 30 s `state_hash`: 2333565009 -> 1897787086;
  - arena, 90 s: 1212800 -> 4207041509;
  - bot sim `-Rooms 20 -Seed 3`: 2281795515 -> 846850403.
  - New plan baselines (`-Plan`, bot sim `-Rooms 20 -Seed 3`): standard 2387448677, `rogue-kindling` 3642396276, `rogue-hit-and-run` 212612574, `wizard-controlled-burn` 1247966865, `wizard-departure-lounge` 1255552678. Wave sim arena `-Plan`, 30 s, seed 1: 1160207333 (DECISIONS "BD1-B").
  - Side effect: a new run can now roll the new cards into its random starting slots, as any pool card can. The preset decks are unchanged. Availability control is 3d item B (D23).
- **New `data/player.json` key `dodge.counts_as_movement_cast`** (false): the one switch for D39 (below).
- **[Director decision, D34 = C]** Relics over a 30-room run: relics grow with the run, with a hard cap of **20** that is hard to reach, no duplicates, and a swap at the cap. Old: 6-8 relics for a hunter, cap 10 (D22). The at-cap fallback changed from "a card offer instead" to "give a relic up" (the swap). BD2 builds it.
- **[Director decision, D35 = A]** Card rejects stay at 3 per run.
- **[Director decision, D36 = A]** The boss volley is unchanged up close for the Wizard.
- **[Director decision]** Relic tiers are 1/2/3/boss, with odds that rise per act (numbers in `docs/MAP.md` section 4.5, all data).
- **[Director decision]** Elites always give a relic and never cards.
- **[Director decision]** Boss-tier relics come only from the act-end mini-bosses (2 per run).
- **[Director decision]** Mini-bosses also offer rare cards (act 1) and legendary cards (act 2).
- **[Director decision]** Card rarity by act: rare cards from act 2, legendary cards from act 3.
- **[Director decision]** The knockback fix is good ("always found it strange to be flung across the room").
- **[Director decision]** Relic sources follow the Slay the Spire / The Last Flame model (plan in `docs/BUILD_DEPTH.md` section 4.7).
- **[Director decision]** The starter relic is chosen in the loadout from the unlocked tier 1 starter relics, with no random restarts. This reverses the BD0 default "no starting relic for now".
- **[Director decision, D37 = A]** A dig relic adds a rest Dig action that replaces both the heal and the card removal at a rest site (MAP4).
- **[Director decision, D38 = A]** Curses are cards: a useless or harmful card in a slot's mini-deck that you swap past, removed like any card. They don't count toward slot minimums (MAP4).
- **[Director decision, D39 = A]** The dodge roll doesn't count as a Movement cast for card combos; only Movement cards do. It is built that way. Switch: `data/player.json` `dodge.counts_as_movement_cast` (false = A).
- Director feedback, not decisions: boss length is fine, and the 1-dodge Wizard still seemed fine.
- Director note, not a decision: an idea for a corporate-office setting. The run would be a 30-floor skyscraper with elevators between rooms, matching three acts of 10 rooms. It is an idea in GDD section 15, not scheduled.

#### Fixed
- The 1024x600 card-strip row overflow (3.3 px -> 0.3 px) and the Next line sitting under the slot frame (ux b61c388, 4c8ffb6).
- **PL3 carry-overs** (17fbe44, 22ee886): a scenario with its own `character` plus a different `--class` is now refused with exit 2 (as `--deck` is); `-StartRoom` past the last room prints a plain "note:", because the PowerShell wrappers fail on any WARNING line; capture scenarios use fixed decks so a capture shows the same cards every time; new capture presets (above); the dodge input is released in `DodgeSwitch.reset()` so a press can't leak between test suites.

#### Docs and process
- README (tech-writer): the corrupted `tools\run_wave_sim.ps1` command lines are `tools\run_wave_sim.ps1` again (a lone carriage return in the file had also made git treat README as binary); the contradictory `--class` lines are one rule; `--full-deck` counts are 30 Rogue / 28 Wizard (were 24 / 22); the removal example uses room 6; new sections for `-Plan`, `-Deck`, `-Preset`, `--run-offer`, the `deck` and `_note` scenario keys and the HUD cues; the Last verification block is rewritten with this pass's runs.
- BD1 was split into two gameplay-dev sittings (BD1-A engine, BD1-B content and tooling), with one ux, qa, playtest and docs pass after both (b66bc0a).
- The relic candidate lists from the director's two Gemini rounds are adapted, unscheduled, in `docs/BUILD_DEPTH.md` sections 4.5 and 4.8.
- Still open in `docs/OPEN_ITEMS.md`: item 47 (my numbers for the relic and card tiers) and item 35 (builds, after BD2). D34 to D39 and items 39 to 42 are archived in `docs/RESOLVED.md`.
- Known issues from qa, not fixed in BD1 (full list: `docs/reviews/2026-11-04-bd1-qa.md`, "Carry-overs"): the `slice6_qa_test` same-seed crowd test is flaky (1 failure in 6 isolated runs at the PL3 close, 2 in 6 at BD1; it predates BD1); `JsonDataTable.get_entry` crashes loudly on a non-object entry; the Rogue with no cards soft-locks on seed 7 room 1 in the wave sim (`-Run -LightHeavyOnly -Class rogue -Seed 7`, predates BD1); balance signals left for BD3 (Controlled Burn reaches 59% of the standard Wizard's boss time against a 70% floor; removing Drive-By helps Hit and Run by 23%).

### Slice PL3: playtest fixes; director decisions D31-D33 (earlier the same day)


Commit range 9532409..7f21afb. Planned tag: `playtest-2026-11-04-PL3`. qa: PASS (`docs/reviews/2026-11-04-pl3-qa.md`, 16387bf, e38bdd2). Playtest: no blocker (`docs/playtests/2026-11-04-pl3-short.md`, 7f21afb).

#### Added
- Ward aura: while an armor buff is up the player shows a pulsing ground ring and a faint bubble. Look is data: `data/vfx.json` `buff_cues`, keyed by the buffed stat (`TemplateVfx.buff_aura`, `VfxConfig.buff_cue`).
- Card projectile `look` ({color, scale, ball_scale}, validated by `EffectTemplates.validate_look`): Three Bolts is lime, Overqualified Bolt is white, ball 1.9x and trail 2.4x. The hit radius is unchanged.
- Volley safe-gap tint is now drawn only where a gap is really clear (`src/effects/VolleyGaps.gd`, new `boss_volley_gap_*` keys in `data/vfx.json`; minimum half width `boss_volley_gap_min_half_width`).
- New tooling (see README): capture `--press=<t>:<action>` (`-Actions`) via `src/debug/ScriptedInput.gd`; `--at-boss-attack=<id>` (`-AtBossAttack`); `--class` now applies to scenarios (`-Class`); wave sim `-StartRoom N` (with `-Run`); `tools/VolleyProbe.tscn`. New capture-only scenarios `pl3_ward`, `pl3_bolts`, `pl3_heavy_bolt`.
- Tests: 1244 -> 1289 test cases, 108 -> 111 suites.

#### Changed
- **[Director decision, D31 = A]** The rest stop stays "heal 30% or remove a card". The heal is one number in data.
- **[Director decision, D32 = A, plus his additions]** Map shape as proposed (4 lanes, whole map visible, left to right). Also, a run becomes **three acts of 10 rooms (30 rooms)**. Acts 1 and 2 end in a mini-boss, act 3 in the final boss. Target run length is 30-45 min (old: 30-60 min, with a 15-25 min prototype note). A player can save progress and return later (autosave between rooms, built in MAP3). Until MAP3 a run stays one 10-room act.
- **[Director decision, D33 = B]** Mini-bosses and curse/buff rooms come before loadouts. Slices are now MAP3 (three acts, mini-bosses, act scaling, save/resume) and MAP4 (curse/buff rooms). Run order: PL3 -> BD1 -> BD2 -> MAP1 -> MAP2 -> MAP3 -> MAP4 -> 3d -> BD3 (old: ... MAP2 -> 3d -> MAP3 -> BD3).
- Damage numbers move below the boss bar while it shows (`data/ui.json` `damage_numbers.boss_bar_gap`; `BossHpBar.occupied_bottom()`).
- Dodge return pulse: 0.3 s -> 0.6 s, with a swell.
- Reward and removal screens: **[Director decision, 2026-11-02]** the number keys, number hints and badges are gone. The hint now reads "Arrow keys move, Enter or click confirms". "Key Q" chips are key caps. The reward line "Recovery (R) now: A" became "In slot: A" (`data/run.json` `ui.option`).
- HUD card slots 126 -> 134 px, preview row 38 -> 46 px.
- Seeded baselines (wave sim, qa's figures): arena 90 s `state_hash` 819020947 -> 1212800. The 30 s hash (2333565009) and bot sim checksum (2281795515) are unchanged.

#### Fixed
- Knockback on the player: a 9 m/s hit carried the Wizard 19.6 m, now 2.25 m. The cause was the walking velocity being read back with last tick's knockback still in it (`Player._applied_knockback`). It applied to every hit on the player.

#### Docs and process
- **New director questions** (waiting in `docs/OPEN_ITEMS.md`): D34 (relics over 30 rooms), D35 (rejects over 30 rooms), D36 (the boss volley up close for the Wizard).
- Volley fairness measurement (`tools/VolleyProbe.tscn`): mostly a bot blind spot. There is no safe gap at 6 m or closer. Nothing was retuned.
- Director decisions recorded in GDD §9, `docs/MAP.md`, BUILD_DEPTH §4.1 and the ROADMAP (6c020cf). Answers archived in `docs/RESOLVED.md`.

## 2026-11-03 (Slice H3: dodge return and enemy speed-up; MAP0: map design doc; director decision D30)

Commit range 0cf2a09..305b13b (D30 records from 98efccd). Planned tag: `playtest-2026-11-03-H3`. qa: PASS (`docs/reviews/2026-11-03-h3-qa.md`). Playtest: no blocker (`docs/playtests/2026-11-03-h3-short.md`).

### Added
- **MAP0 (design only, docs, no code, no tag; commits 1db347a, ee38ac0, e77653d, adf6468):** new `docs/MAP.md` (owner game-lead), the [PROPOSED] branching map plan:
  - Grid of 10 rooms x 4 columns, read left to right, whole map visible. Every path is 10 rooms with at least 6 fights.
  - Node types: combat, elite (relic), relic stage, rest, merchant. Later: mini-boss, curse room, buff room.
  - Gold (run-only): combat 12-18, elite 30-40, mini-boss 45-55. Prices: relics 60/90/130 by rarity, cards 40, card removal 50 (+25 each time).
  - Route arithmetic: a relic-hunter route gets 6-8 relics but about 3 card offers. An ignore-relics route gets 2-3 relics.
  - A `map.enabled` switch. XP and between-run points are reserved only.
  - Build plan: MAP1 (map, gold), MAP2 (merchant), MAP3 (mini-bosses, curse and buff rooms).
  - GDD §9 summary and §14 items 12-13 updated. New director questions D31 (rest stop), D32 (map shape), D33 (MAP3 timing), each with default A, waiting in `docs/OPEN_ITEMS.md`.
  - Run order is now H3 -> MAP0 -> PL3 -> BD1 -> BD2 -> MAP1 -> MAP2 -> 3d -> MAP3 -> BD3.
- Dodge is back on **Space**. This is the build of the D29 = B decision from 2026-11-02 (the values below are game-lead's) (cee653d).
- New scenario `boss_volley`: a boss with 9999 HP that only throws Fan of regrets, for wind-up and mid-flight captures (d22b08d).
- New `pressure.telegraph_scale` in `data/enemies.json` (optional, default 1.0), shipped at 0.85 (783d552).
- New `data/vfx.json` keys `boss_volley_lane_alpha_start`, `boss_volley_lane_alpha_end` and `boss_volley_lane_max_length`, and a `ramp` parameter on `TemplateVfx.enemy_shot_lane` (6f89eea).
- Tests: Ctrl-held E/F/R casts, swap binding flags, the phase-3 lane ramp, boss add telegraph scale, volley threat tip (3dc74fb, 44eff31, f1a3f88). Suite now 1244 test cases in 108 suites.

### Changed
- **[Director decision, D30 = A]** Relics come only from the merchant, the relic stage and elites. Rest rooms and card reward screens do not offer relics. Old plan: rest room "heal 30% or a relic", and 1 in 4 reward screens showing a relic. His reason: heal-or-relic is too obvious a choice, and Recovery already heals. His note: the rest-room heal may be removed altogether; MAP0 will propose. Recorded in GDD §4a and §9, BUILD_DEPTH §4.1 and §11, ROADMAP BD2 and MAP0 (98efccd).
- Dodge (cee653d), values from D29 = B:
  - `dodge.enabled` in `data/player.json`: false -> **true**.
  - Default charges: 3 -> **2**. Rogue 3 -> **2**, Wizard 2 -> **1** (`dodge_charges` in `data/characters.json`).
  - Movement slot key: Space -> **Ctrl**. Movement swap: Shift+Space -> **Shift+Ctrl**. The dodge action is bound to Space.
  - Slot keys Q/E/F/R now still cast while Ctrl is held. Old: Ctrl+key did nothing. Shift pressed after Ctrl still swaps (`Player._swap_by_late_modifier`).
  - Windows caveats, not fixed: Ctrl+Shift is the layout-switch hotkey on multi-layout machines, and Ctrl+Space toggles the IME on some CJK setups.
- Enemy speed-up (783d552):
  - `pressure.attack_rate_scale`: 1.0 -> **1.1**.
  - New `pressure.telegraph_scale`: 1.0 -> **0.85**, applied to non-boss telegraphs, boss adds included. Telegraph durations: 0.45 -> 0.38, 0.7 -> 0.6, 0.9 -> 0.77.
  - Fan of regrets wind-up: 0.9 -> **0.75** (phase 3: **0.64**).
- Fan of regrets lanes now ramp in alpha from 0.22 to 0.9 across the wind-up, capped at 14 m. Old: the lanes started at 0.5 and faded to 0 (6f89eea).
- Bot clear rates, 20 seeds, H3 as shipped: Rogue 17/20, Wizard kite 15/20, Wizard no-kite 18/20. Every `-LightHeavyOnly` config 0/20 (no-card gate passes).
- Arena sim hashes moved: seed 1, 30 s: 2816045921 -> 2333565009 (as recorded in the README before H3); 90 s: 3667433295 -> 819020947. Bot sim `-Rooms 20 -Seed 3` is unchanged at 2281795515.

### Fixed
- `Boss.in_threat` measured the volley lane from the boss centre, 0.6 m short of the drawn lane and the pellets' reach. It now measures from the muzzle (`BossRules.MUZZLE`), which fixes the bot's and the threat check's view of the volley (d22b08d). A new test traces every pellet of a real volley against the drawn lanes (within 0.03 m).

### Docs and process
- CLAUDE.md now lists `docs/MAP.md` under game-lead's docs.
- Director feedback on H3 (2026-11-03): one Rogue run "still felt good, never overwhelmed, let's keep going." OPEN_ITEMS item 38 (H1 pace) was merged into item 40 (Wizard side still open). It was not resolved, so nothing was added to RESOLVED.md.
- docs/RESOLVED.md gains D30. README controls, scenario list and last-verification block updated. ARCHITECTURE updated for the dodge, `telegraph_scale` and the lane ramp.

## 2026-11-02 (Slice BD0: build-depth design doc; Slice H2: dodge-off trial; Slice H1: enemy pressure pass; Slice K1: key labels follow the bindings; director decisions: build depth, pressure pass, loadouts, run order, OPEN_ITEMS pass)

### Director answers: dodge return (D29), relics (D22, D24), stacking (D25), menu keys (D26), map (D28)

Docs only: no code, no new commands, no new assets. Commit range a6c33e6..c475c58 (touched GDD, BUILD_DEPTH, ROADMAP, DECISIONS, OPEN_ITEMS, STATE). **Nothing in the game has changed yet:** the dodge change is built in the upcoming slice H3.

#### Changed
- **[Director decision, D29 = B: the dodge is back]** Recorded in GDD §3 and §5, built in H3. His reason: without the dodge the game didn't feel as fluid or fun, though it was still very winnable. Old -> new:
  - `dodge.enabled` false -> **true**.
  - Dodge charges: Rogue 3 -> **2**, Wizard 2 -> **1** (the `data/player.json` default 3 -> **2**).
  - Dodge key: none -> **Space**. Movement slot: Space -> **Ctrl**. Movement swap: Shift+Space -> **Shift+Ctrl**. Utility stays **F**.
  - Enemy attacks and telegraphs get "a little faster", especially the boss's Fan of regrets.
- Game-lead starting values for that speed-up, **not** a director decision, all planned for H3: `pressure.attack_rate_scale` 1.0 -> **1.1**; new `pressure.telegraph_scale` **0.85** on non-boss telegraphs; volley windup 0.9 -> **0.75**.
- **[Director decision, D22 = C]** Relics (GDD §4a, BUILD_DEPTH §4.1). In his words: a relic-hunting player can reach about 6-8 relics per run, hard cap 10. Sources: a merchant (buy several at once with gold), a dedicated relic stage, and elites. Old plan (BD0 default A): elite relic choice, rest room heal-or-relic, 1 in 4 reward screens, about 3-4 per run.
  - Game-lead interim, not a director decision: BD2 adds one relic room to the straight run (about 2 per run until the map exists). Rest and reward relics are dropped pending the new question D30.
- **[Director decision, D24 = A]** Relics get their own slice BD2, after BD1 and before 3d.
- **[Director decision, D25 = A]** Burn and Bleed don't stack in the base game. Stacking comes only from relics, keystone cards and potential passive-tree nodes (he added the passive nodes).
- **[Director decision, D26 = A]** Fixed menu keys (Enter, arrows, class-pick 1/2) may be named on screen. Gameplay keys still come from the bindings.
- **[Director decision, D28 = A]** The MAP0 design doc comes first, then the first map build after BD2 and before 3d.

#### Docs and process
- New slice H3 (dodge return) is next, then MAP0, PL3, BD1, BD2, the map build, 3d and BD3. PL3 item 6 (Fan of regrets lanes) moved into H3.
- BUILD_DEPTH §8 was rewritten for the dodge-on case: one pure escape card per deck is now a recommendation.
- New director question D30 added to OPEN_ITEMS.
- Answered items moved from OPEN_ITEMS to `docs/RESOLVED.md`.

### Slice BD0: build-depth design doc

Docs only: no code, no tag. Commit range 81fb65e..0ddd630. Everything here is [PROPOSED]; the director has not approved it. The director's own directives for BD0 were recorded earlier (ab00c50).

#### Added
- `docs/BUILD_DEPTH.md` (game-lead doc, 6784049): why cards are interchangeable today; measurable checks (removal pain, run fingerprint spread, archetype parity, no-card runs at most 25%), which need a plan-aware bot; a synergy framework (derived tags, Primer/Payoff/Keystone keywords, effect conditions, primed buffs, stacking statuses); relics (sources, data format, a new `CombatEvents` relay because there is no event bus today, 15 sketches including the burn explosion "Pyre Insurance", map-node hooks); 4 Fire archetypes per class with a keystone and a full legal deck; readability; Movement with the dodge off; slices BD1, BD2, BD3; sources; 3 questions.
- Open questions for the director in `docs/OPEN_ITEMS.md`, each with default A: D22 (relic sources and count), D24 (relics in their own BD2 slice before 3d), D25 (Burn/Bleed stacking in the base game). BD0 ran on D29's default A (the dodge stays off) because D29 was unanswered. An optional research digest is offered. (0ddd630)

#### Changed
- GDD §4a "Mechanics [PROPOSED]" now holds a summary of BUILD_DEPTH; §14 item 12 points at D22/D25. (3b10461)
- ROADMAP: the BD1 brief was rewritten from BUILD_DEPTH; BD2 (relics) and BD3 were added. Run order after BD0: MAP0, PL3 (rest), BD1, BD2, first map build, 3d, BD3. (50cc867)

#### Docs and process
- `docs/DECISIONS.md` "2026-11-02 - BD0" logs game-lead's defaults. `CLAUDE.md` lists BUILD_DEPTH.md as a game-lead doc. (db20d6b)
- README docs table lists `docs/BUILD_DEPTH.md`.

### Slice H2: dodge-off trial

Commit range d88bf9e..ebde769 (gameplay-dev 120bfef..dacc680; ux e155c3e, ff3ef4f). qa review: PASS (`docs/reviews/2026-11-02-h2-qa.md`, 4aa7141). Playtester (short): no blocker (`docs/playtests/2026-11-02-h2-short.md`, ebde769). Decisions: `docs/DECISIONS.md` "2026-11-02 - H2".

**Outcome, plainly:** the dodge is off in the shipped data and the game is much harder without it. The bots' numbers are pessimistic (they press cards at random and never escape on purpose). Nothing was retuned to compensate. The director decides whether the dodge stays off.

#### Added
- `dodge.enabled` in `data/player.json` (shipped false; a missing value reads as false). While off, the dodge never fires, charges freeze, and the HUD dodge row is hidden. Code: `PlayerConfig.dodge_enabled()` / `set_dodge_enabled`, `Player.get_dodge_state()["enabled"]`, `DodgePips` visibility.
- To restore the dodge: set `dodge.enabled` to true and give `dodge` a non-clashing key in `data/input_bindings.json` (it is `[]` now; for example G). With the dodge on and no key, startup logs an error (`InputLabels.find_missing_required`).
- Tests: `tests/unit/h2_test.gd`, `tests/unit/h2_qa_test.gd`, helper `tests/support/dodge_switch.gd` (`DodgeSwitch.enable()` binds the dodge to F9 for tests). Suite 1197 -> **1220**, 103 -> 105 suites.

#### Changed
- **[Director decision, dodge-off trial]** Keys (old -> new): Movement `slot_4` 2 -> **Space** (swap Shift+2 -> Shift+Space); Utility `slot_3` 1 -> **F** (swap Shift+1 -> Shift+F); dodge Space -> unbound. The card strip now reads Q E F Space R.
- **[Director decision, D20 = B]** Wizard max HP 26 -> **22** (`data/characters.json`).
- Game over screen: a 0.4 s arm delay (reuses `run_ui.prompt_option_arm_delay`), Space is swallowed, and the hint "Enter or Space" -> "Enter".
- The binding validator now allows an action bound to an empty list.
- Sim baselines moved: arena seed 1, 30 s `state_hash` 2816045921 -> **2591372848**; 90 s 3667433295 -> **4009010406**. With the dodge on, the arena hashes equal H1's. Bot sim `-Rooms 20 -Seed 3` checksum 2281795515 is unchanged.

#### Trial result (bots, 16 seeds, 10-room runs)
- Standard-deck clears, dodge on -> off: Rogue 16/16 -> 3/16; kiting Wizard 16/16 -> 8/16; non-kiting Wizard 16/16 -> 7/16.
- Wizard at 22 HP alone, dodge on: kiting Wizard 15/16.
- No-card runs clear 0/16 in every column, and now die in room 1.

#### Fixed
- `tests/unit/w1a_test.gd` waits are bounded in physics ticks (flake fix). (4aa7141)

### Earlier on 2026-11-02 (H1, K1 and the director's decisions)


### Slice H1: enemy pressure pass

Commit range 36d7315..98595d4. qa review: PASS (`docs/reviews/2026-11-02-h1-qa.md`, 42cdb13). Playtester (short): no blocker (`docs/playtests/2026-11-02-h1-short.md`, a8123b5). Decisions: `docs/DECISIONS.md` "2026-11-02 - H1".

**Outcome, plainly:** the gates were met (standard runs still clear; Rogue boss time 66.1 s), but the goal was missed in the director's hands. A Wizard with no cards still looked winnable at enemy speed x1.25, only slower. The follow-up is H2, the dodge-off trial (below).

#### Added
- `pressure` block in `data/enemies.json` with two shared knobs, `speed_scale` and `attack_rate_scale`. Each is validated to 0.25-4.0 and unknown keys are rejected (`EnemyConfig.validate_pressure`). Applied in `Enemy._apply_stats`: move speed is multiplied by `speed_scale`, attack cooldown is divided by `attack_rate_scale`. The boss is not scaled; its adds are. The future difficulty tiers reuse these knobs. (0c834a0)
- Tests: `tests/unit/h1_qa_test.gd` (elites, boss adds, boss unscaled, validation edges), knob tests in `tests/unit/enemy_config_test.gd`, and updates to `enemy_stats_5d_test.gd` and `slice5d_qa_test.gd`. Suite 1190 -> **1197**. (0c834a0, 4e72dda, 42cdb13)

#### Changed
- **[Director decision, 2026-11-02] Slightly raise all enemy movement speed, then attack speed only if needed.** Balance (old -> new): `pressure.speed_scale` 1.0 -> 1.25, so chaser 4.0 -> 5.0, shooter 3.0 -> 3.75, golem 2.0 -> 2.5. The boss is unscaled (2.6 / 3.0 / 3.4). `attack_rate_scale` stays 1.0: at 1.25 or more it dropped the Rogue's standard clear rate from 100% to 50-62% and still did not touch the kiting Wizard. (4e72dda)
- Sim baselines moved: arena seed 1, 30 s `state_hash` 2484586390 -> **2816045921**; 90 s 3255493562 -> **3667433295**. Bot sim `-Rooms 20 -Seed 3` checksum 2281795515 is unchanged. (4e72dda)
- `tools/wave_sim.gd` `-LightHeavyOnly` now presses no card slot at all (it used to skip only slots 1 and 2, which left Ward, blinks and heals in play). RNG draws are unchanged. (e4f4cbe)

### Director decisions on his OPEN_ITEMS pass (2026-11-02)

Verbatim in `docs/playtests/2026-11-02-director-open-items-pass.md`, recorded in 3befb9d; answers archived in `docs/RESOLVED.md`.

#### Changed
- **[Director decision, D19 = A, GDD section 3]** A dodge in the post-dash ghost window may pass through enemies. The "dodge does not go through enemies" rule keeps this one exception.
- **[Director decision, D20 = B, GDD section 5]** Wizard HP 26 -> 22 ("a player realistically shouldn't be hit by a full volley, only partial"). Decided now, built in H2.
- **[Director decision, D21 = B]** Housekeeping before H2 (done, see Docs and process below).
- **[Director decision, D23 = A, GDD section 9]** Every current card is `starter`. Reward and merchant offers flag a loadout-plan card you don't own. Built in 3d.
- **[Director decision, dodge-off trial]** The dodge is removed behind a data switch (code kept, easy to bring back). Movement moves 2 -> Space, Utility 1 -> F. Decided now, built in H2.
- **[Director decision, call 16]** Reward and removal screens drop their number keys; mouse, arrows and Enter remain. Built in PL3 (not yet built; the screens still have number keys today).
- **[Director decision]** A branching map is wanted soon (GDD section 9). When to build it is open as D28.
- **[Director decision]** Rest heal of 30% is kept (it may be removed later). Resistance floors confirmed, to stay similar to armor. No-card runs shouldn't be easy to complete, regardless of duration.
- D27 (enemy attack speed) was not answered directly. game-lead read it as A: speed x1.25, attack rate unchanged (`docs/DECISIONS.md`).

#### Docs and process
- **[Director decision]** `docs/OPEN_ITEMS.md` holds only active items. Resolved, received and acknowledged items move to `docs/RESOLVED.md`, owned by tech-writer (`CLAUDE.md`). New file `docs/RESOLVED.md` created with the history up to 3befb9d.
- Housekeeping (D21): `docs/.gdignore` so Godot stops importing playtest PNGs (642d546); missing `.uid` files tracked (c3f5ac1); `.gitattributes` extended: `text=auto`, LF for text types, binaries marked (98595d4). No renormalisation commit was needed; the index was already LF.
- README: removed 4 stray CR bytes that made git treat it as binary (they had turned `tools\run_*.ps1` into `tools\run_*.ps1` in the "Last verification" list), updated the test count, hashes and `-LightHeavyOnly` description, and added notes on LF and `docs/.gdignore`. ARCHITECTURE: added the pressure knobs and the `-LightHeavyOnly` fix.

### Slice K1: key labels follow the bindings

Commit range a848395..2c0d185. qa review: PASS (`docs/reviews/2026-11-02-k1-qa.md`). Playtester smoke: PASS (`docs/playtests/2026-11-02-k1-short.md`).

#### Added
- `src/core/InputLabels.gd`, a static helper that turns the live bindings into UI text: "Q", "Shift+Q", "LMB", or "?" for an unbound action. Slot helpers (`slot_name`, `slot_key`, `slot_label`, `slot_swap_key`, and `_at(i)` variants) take names from `data/slot_types.json`, so Recovery shows as "Recovery (R)". Physical keycodes are shown as the player's keyboard layout names them. (04ac813, 7f4b136)
- `InputBindings.bindings_changed` signal and `InputBindings.last_conflicts`. No new autoload. (04ac813)
- A binding validator, `InputLabels.find_conflicts`: two actions with the same key plus modifiers (or the same mouse button) are reported by `InputBindings.load_bindings` with `push_error` at startup. It does not quit the game. Plain R and Shift+R are not a conflict. (04ac813)
- `HudLayout.key_label_width`, so longer key labels (for example "Shift+Q") fit their label slot. (6204f2a)
- Tests: `tests/unit/input_labels_test.gd`, `k1_ux_test.gd`, `k1_qa_test.gd`, and `k1_key_hint_scan_test.gd`, which fails if a hardcoded slot, mouse or modifier key hint appears in `src/` or `data/`. The suite is now 1190 of 1190 (was 1156); qa's reload soak is OK and the arena hashes are unchanged (2484586390 for 30 s seed 1, 3255493562 for 90 s). (04ac813, 6204f2a, 8752a1c)
- Captures `docs/playtests/img/k1-*.png` (HUD strip, reward, removal grid, pause) and `k1-pt-*.png` (playtest). (81abc85, 2c0d185)

#### Changed
- **[Director decision, GDD section 3] Key labels follow `data/input_bindings.json`; no UI text may hardcode a key.** Recorded 2026-11-02 and built here. The HUD slot keys, the LMB and RMB meters and the dodge label are read from InputLabels and refresh on `bindings_changed`. (04ac813, 6204f2a)
- **[Director decision, GDD section 3] The Recovery slot moved from 3 to R.** `slot_5`: 3 -> R. `dead_card_swap_5`: Shift+3 -> Shift+R. Default slot keys are now Q, E, 1, 2, R (were Q, E, 1, 2, 3). (04ac813)
- **[Director decision, GDD section 3] Duplicate key plus modifier bindings fail loudly at startup** (see the validator above).
- UI text values (old -> new):
  - `data/ui.json` `dodge_label`: "Space" -> removed; the label comes from InputLabels.
  - `data/ui.json` pause hint: "Esc also resumes" -> template "%s also resumes" (now reads "Escape also resumes").
  - `data/run.json` option `slot_now`: "Slot %d now: %s" -> "%s now: %s" (for example "Recovery (R) now: ...").
  - `data/run.json` option `slot_key`: "Slot %d" -> "Key %s".
  - `data/run.json` option `slot_label`: new, "%s (%s)".
  - `data/run.json` option `remove_list_hint`: "Keys 1-%d jump to that slot column, Enter confirms" -> "Keys 1-%d jump to a column, Enter confirms" (menu digits are positional and are allowed by the scan test). (6204f2a)

#### Fixed
- **Slot and swap keys leaked through an open reward prompt.** `RunPromptScreen` did not stop Q, E, R (and Shift plus them) from reaching the Player, so a card could cast behind the reward screen. It now swallows press and release of every slot and swap action (`RunPromptScreen.swallows_slot_action`, via `event.is_action`). (6204f2a)

#### Docs and process
- The 2026-11-02 decision entry below says K1 is "not built yet", and the 2026-11-01 entry says the UI shows 1-5 "until K1"; both were true when written and are now superseded by this slice.
- Replaced the notes saying the UI "still shows 1-5 until K1" in `README.md` and `docs/ARCHITECTURE.md`; the K1 rules are now in ARCHITECTURE section 4 (HUD and UI).
- No new commands and no new third-party assets.

### Director decisions of 2026-10-31 to 2026-11-02 (no code)

Recorded by game-lead in 0e2e60c and fe1bf72 from the director's notes of 2026-10-31 to 2026-11-02. Design lives in `docs/GDD.md`; these are decisions, not builds.

### Docs and process
- **[Director decision, 2026-11-02] Run order after W1b: K1 -> H1 -> BD0 -> PL3 -> BD1 -> 3d.** Reason: cards and decks do not yet change how a run plays, and that comes before more screens, art or staging. game-lead's one reorder suggestion (move the PL3 housekeeping earlier) is D21, open; the default is the director's order. (`docs/ROADMAP.md`)
- **[Director decision, 2026-11-02] Build depth and synergy are the top pillar-1 priority (new GDD section 4a).** A player should be able to enter runs with very different plans on the same class and element, and removing a card the plan depends on should hurt. Relics and enchants reset every run. The dead-card swap stays as is until synergies give a card a reason to be saved.
- **[Director decision, 2026-11-02] A no-card run should not be able to win.** The director won a 10-room Wizard run with no cards and no healing in 5:25 on 2026-10-31 (`docs/playtests/2026-10-31-director-wizard-no-cards.md`). One future exception: a deliberate build that invests in light and heavy attacks through relics and passives.
- **[Director decision, 2026-11-02] Pressure pass (slice H1):** an explicit exception to "do not retune the base game until the tiers exist". First raise all enemy movement speed slightly; if that is not enough, raise attack rate. It sits behind two shared data knobs (an enemy speed scale and an attack-rate scale). Player stats, card numbers and boss mechanics are not changed. No numbers are changed yet.
- game-lead's default for H1 (a judgment call in `docs/DECISIONS.md`, not a director directive): telegraphs never shorter than 0.45 s; boss attacks keep their 0.6 s minimum.
- **[Director decision, 2026-11-02] Key labels follow the bindings (slice K1).** Whatever is in `data/input_bindings.json` is what the UI shows; no UI text may hardcode a key; two actions with the same key and modifiers must fail loudly at startup. K1 also moves Recovery (slot 5) from 3 to R. Not built yet.
- **[Director decision, 2026-11-02] Loadouts and passives:** at least 5 named loadouts per class (a data value), card availability flags (default under D23: every existing card is `starter`), and an empty versioned `passive_allocation` field on each loadout. Passive allocations are linked to loadouts, and respeccing is free between runs. Scheduled with the loadout screen in 3d, the last slice in the run order; nothing built.
- Open decisions for the director are D19, D20, D21 and D23; D22, D24 and D25 are reserved for BD0's questions (`docs/OPEN_ITEMS.md`).

## 2026-11-01

### Fixed
- The three failing assertions in `tests/unit/cast_input_6a_test.gd` (see the known side effect below) are fixed. Test-only change by qa: the tests now read slot keys from the InputMap instead of hardcoding `KEY_1`/`KEY_2`, three tests were renamed, and `tests/unit/slice6_qa_test.gd` was hardened the same way. The suite is green again at 1156 of 1156 (98 suites) and arena hash 2484586390 is unchanged. (0119999)

### Changed
- **[Director decision] Card slot keys are Q, E, 1, 2, 3** (slots 1 to 5 in order), and the dead-card swap is Shift plus the same key. Old: 1-5 and Shift+1-5. The director changed `data/input_bindings.json` himself after Luke's playtest, whose only suggestion was friendlier keys (`docs/playtests/2026-11-01-luke-keybinds.md`). The HUD slot hints and the "Slot N" text on reward screens still show 1-5 until K1. (24530e4)
- **Known side effect:** the keybind change broke three assertions in `tests/unit/cast_input_6a_test.gd` (two test cases), which send `KEY_1` and `KEY_2` and expect slots 1 and 2. The full suite is 1156 cases with 3 failures at fe1bf72 (it was green at qa's W1b review). Found in the W1b docs pass. Fixed in 0119999; the suite was red between 24530e4 and 0119999.

## 2026-10-30 (Slice W1b: Wizard content and balance; Slice P-dodge: dodge charges, boss stagger, dodge pips; Slice F1: director feedback batch; Slice PL2: small polish; Slice W1a: a playable Fire Wizard; decisions for F1, P-dodge and W1b)

### Slice W1b: Wizard content and balance

Commits aaa933a..ecec528, game-lead doc commits excluded. Content aaa933a; tooling 8b1778a, 45ed585; tuning 2128ae4, 0754483; ux 245d8e3; qa d531102 and review 6f26ff9 (PASS, `docs/reviews/2026-10-30-w1b-qa.md`, suite 1156 of 1156); playtest d74e0df (`docs/playtests/2026-10-30-w1b-wizard-cards.md`, smoke PASS, no blocker).

#### Added
- **Four Wizard cards in the `wizard` pool (now 8 cards), all data, no new template.** Three Bolts, Reluctantly (`wizard_bolt_volley`, Attack: Single, a 3-hit projectile), Overqualified Bolt (`wizard_overqualified_bolt`, Attack: Single), Personal Space, Enforced (`wizard_arcane_nova`, Attack: AoE with knockback) and Ward, Technically (`wizard_ward`, Utility, a `buff` of additive armor). They deal `neutral` damage, so armor applies. (aaa933a)
- **Ward, Technically is the first player armor source.** It is in the pool but not in the starter. Its duration is kept below its own cycle so two copies cannot give permanent armor. (aaa933a, 2128ae4)
- **A caster starter for the Wizard** (still 15 cards, 3 per slot). Out: Pointy Stick, Ember Whatever, Shrug Bomb, Blaze and Bail. In: Three Bolts, Overqualified Bolt, Personal Space, Tactical Hover. About 58% of reward offers are now duplicates, against 86% before (gameplay-dev, 12 seeds). (aaa933a)
- **Three Wizard debug presets** with a `"class": "wizard"` key: `fire-heavy-wizard`, `arcane-heavy-wizard`, `mixed-wizard` (`--list-decks` shows six presets now). (aaa933a)
- **Wave sim flags** `-WizardNoKite` (a non-kiting Wizard bot policy), `-DodgePellets` (the bot dodges projectiles in flight; off by default) and `-BossLog` (per boss attack: thrown, hits, HP cost; needs `-Run`). (8b1778a)
- **`wall_crossing` scenario:** walking enemies cross a Fire Wall, to check the Wall buff by eye (the F1 playtest could not). No automated check. (8b1778a)
- **`Health.last_source_id`:** the instance id of the last damage source, used only as sim telemetry (a test pins it). (8b1778a, 45ed585)
- qa tests: a live Ward path test, an invariant that an armor buff survives a recast, and a volley invariant over every class. (d531102)

#### Changed
- **Card text:** an additive armor stat reads "+25 armor" in `CardSummary`. (aaa933a)
- **Balance, Wizard tuning (2128ae4), old -> new:**
  - Wizard max HP 26 -> 22, then 22 -> 26 again in 0754483, so the net change from before W1b is none (see below).
  - Wizard auto light 2.4 -> 1.5 damage per hit (about 50% of the Rogue's light DPS; it was about 80%, a W1a test pin rather than a GDD rule).
  - Wizard heavy 8.5 -> 5.5.
  - Three Bolts, Reluctantly damage per hit 2.5 -> 2.2; Overqualified Bolt 12 -> 10.5; Personal Space, Enforced 11 -> 10.5. (These three cards were new in aaa933a; the old values are their first values.)
  - Ward, Technically duration 6 s -> 4 s (its cycle is 5 s).
  - Card cooldown modifiers and enemy data did not change. Exact values: `data/attacks.json`, `data/cards/wizard_*.json`.
- **Wizard max HP 22 -> 26 (0754483).** One full "Fan of regrets" boss volley is 5 pellets x 5 = 25 physical damage, and the player has no armor. At 26 HP a volley cannot kill from full HP. A test pins "max HP above one full volley" for every class from data. The Wizard's HP is therefore the same as before W1b, which does not match the GDD line that the Wizard should be "squishier". That conflict is **D20**, open with the director (`docs/OPEN_ITEMS.md`); it is a one-value change in `data/characters.json` (the test then has to be relaxed or the volley changed).
- **Sim findings that shaped the tuning (gameplay-dev and qa, pellet-dodging bot, 12 seeds):** the bot used to never dodge pellets, so about two thirds of the Wizard's "boss cliff" was a sim artefact. After tuning, the Wizard's boss fight takes about 103% of the Rogue's time when kiting and about 72% when walking in; every run was won and rooms cost HP, less than the Rogue's. qa's 24-seed re-run puts the non-kiting boss time at 70.7-73.1%, on the 70% floor (N1, accepted for now). A pellet-blind kiting bot died in 3 of 12 runs on seeds 13-24 (two volleys, not one-shots); with pellet dodging, 0 of 48 died (N2). Playtest, 72 runs on seeds 31-42: no Wizard deaths, non-kiting boss at about 77%.
- **STAGGERED banner vs boss bar (ux 5e, 245d8e3), checked, no fix needed:** there was no real overlap. The playtest overlap was a world-space damage number over the boss's head. The stagger capture now uses a normal-sized hit so the shot is representative. Damage numbers drawing over the boss bar when the boss stands under it stay in the backlog.

#### Fixed
- qa: the `w1a` bolt auto-fire tests were flaky under load; they now poll on real time (up to 4 s). (d531102)

#### Docs and process
- Open after W1b: the Ward cast has no visible cue, the new bolt cards look alike, the boss smash knockback is long, and volley damage numbers are hard to read. They go to a new polish slice PL3, not a W1b reopen (ecec528). The Wizard's auto bolt stays at 50% until the director has played it.
- Generated files (`*.uid`, `docs/playtests/img/*.import`) are untracked; housekeeping goes to PL3.

### Slice P-dodge: dodge charges, boss stagger, dodge pips

Commits fd49ca5..60d86fd, game-lead doc commits excluded. Gameplay 0209de4, 96bae8c, 3d74345, a8d0b71, 1fdca8a, 4986db4, 6243785, bc976ca; ux 8566b9e, 74a972c; qa review 14eadd1 (PASS, `docs/reviews/2026-10-30-p-dodge-qa.md`); short playtest 60d86fd (`docs/playtests/2026-10-30-p-dodge-short.md`, smoke PASS, no blocker).

#### Added
- **[Director decision, 2026-10-29] Dodge charges.** New `src/player/DodgeCharges.gd` (pure logic). Each dodge spends a charge; charges come back one at a time. `data/player.json` `dodge` has new required keys `charges` 3, `min_charges` 0, `max_charges` 4. The count is clamped to that range after `StatModifiers`. A lowered maximum clamps the current count at once and `Player.dodge_charges_changed` fires. (96bae8c, 1fdca8a)
- **[Director decision, 2026-10-30] Per-class dodge counts:** Rogue 3, Wizard 2, through the new optional `characters.json` key `dodge_charges`. (96bae8c)
- **[Director decision, D16 = B] The boss staggers at each phase threshold.** New `bosses.json` `transition.stagger` (optional, default 0.8 s, 0 = off). The stagger drops the boss's current attack, comes before the roar, and adds a `STAGGER` state plus `stagger_started` / `stagger_ended` signals on `Boss`. Player damage counts during it: the HP floor drops to the next threshold, so one hit cannot pass two thresholds. The stagger into the last phase keeps a 1 HP floor, so the boss cannot die in it. (3d74345, bc976ca)
- **Dodge pips on the HUD** (`src/ui/DodgePips.gd`, `dodge_*` keys in `data/ui.json` `hud`): under the LMB and RMB meters, a "Space" label and one pip per charge, a recharge fill, and an EMPTY state (word plus red frame at 0 charges, NO DODGE at a maximum of 0). (8566b9e)
- **Boss bar stagger cue:** a STAGGERED label, the phase line reads "Hit it now", and the phase notch counts as crossed from the stagger start. "Invulnerable" shows only in the roar. (8566b9e)
- `tools/UxCapture.tscn` + `tools/ux_capture.gd`: HUD state captures, `-- --size=WxH --class= --mode=pips|pips_recharge|pips_empty|stagger --out=`; needs a renderer. (74a972c)
- Tests: 1102 -> 1147. New: `tests/unit/p_dodge_test.gd`, `p_dodge_boss_test.gd`, `p_dodge_ux_test.gd`, `tests/support/boss_stagger.gd`. (96bae8c, 3d74345, 8566b9e)

#### Changed
- **[Director decision, 2026-10-29] Dodge cooldown is now a per-charge recharge:** `data/player.json` `dodge.cooldown` 0.8 -> 1.2 s per charge. (96bae8c)
- **[Director decision, D13 = B] Recovery base cooldown** 8 -> 12 s (`data/slot_types.json`). (96bae8c)
- **[Director decision] Wizard's Recovery is slightly longer:** 14 s (game-lead's number), through the new optional `characters.json` key `slot_base_cooldowns`. (96bae8c)
- `rules.max_transition` 1.5 -> 2.0 s in `data/bosses.json`, so the 0.8 s stagger plus the 1.2 s roar fit. The validator rejects a total over the cap. Not a director decision (gameplay-dev call, accepted by game-lead). (3d74345)
- Wave sim bot dodges whenever a charge is ready, throttled to the roll length (it was one dodge per 0.9 s). (6243785)
- Arena hash baselines changed (seed 1). 30 s: 3513335656 -> 1867641457 (Recovery 12 s) -> 2484586390 (charge-aware bot). 90 s: 2081798188 -> 3255493562. (96bae8c, 6243785)

#### Fixed
- Upward launch when a pass-through move ends concentric with an enemy: `Enemy.clearing_offset` plus a horizontal nudge out of the body. A stale "Ctrl" comment was fixed too. (96bae8c, 1fdca8a)
- The reload soak "damage immunity leaked" flake was a wrong assumption in the soak, not a game bug: a rest room is immune by design while its choice is open, and Try again picks a random seed, so about 1 in 7 landed on a rest room. The soak now expects immunity in rest rooms only and prints the room type and seed on failure. 8 of 8 soak runs clean in qa (before: about 1 in 5 failed). (0209de4)
- The soak waits for the boss roar by state, not frame count. (a8d0b71)

#### Docs and process
- qa baseline for W1b (10 rooms, seeds 1-12, charge-aware bot): Rogue 12 of 12 won, boss fight mean 64.3 s (47.8 to 81.3). Wizard (kiting bot) 11 of 12 won, boss fight mean 55.0 s; its one loss died in the boss room (the "boss cliff" for W1b). Do not read charge balance from the 60 s arena sim: the bot's dodge use is a behaviour artefact.
- The playtester committed 7 capture PNGs in `docs/playtests/img/` (our own captures, no third-party license). (60d86fd)
- Not verified by qa: the roar frame of the boss bar visually (unit test only) and interactive play at a window.
- README and `docs/ARCHITECTURE.md` updated: test count, dodge and boss data keys, hashes, UxCapture, dodge controls, DodgeCharges, boss stagger, DodgePips. No new third-party assets, so `docs/ASSETS.md` is unchanged.

### Slice F1: director feedback batch

Commits 937a388..4904390. Gameplay efb0516, cef82c5; ux a1504cc; qa review c4c93ff, f305fae (PASS, `docs/reviews/2026-10-30-f1-qa.md`); short playtest 027d65a (`docs/playtests/2026-10-30-f1-short.md`, no blocker).

#### Added
- **[Director decision] Movement cards pass through enemies while they move.** New optional `dash` template param `pass_through` (bool, `src/combat/EffectTemplates.gd`). Set on the six movement dash cards: `fire_blaze_and_bail`, `neutral_backward_leap`, `rogue_lunge_strike`, `rogue_ugh_fine_moving`, `wizard_sideways_blink`, `wizard_tactical_hover`. Shadow Step (a buff) is unchanged. The dodge still does not pass through. `Player.start_forced_move` takes a new `pass_through` argument; the grant lasts exactly the move. A dash that ends inside a body reuses Shadow Step's restore (ghosted for up to 3 s until clear). Reluctant Lunge on 3 enemies in a line: damage [8, 0, 0] -> [8, 8, 8], travel 0.73 m -> 3.0 m. (efb0516)
- `ghost_show_delay` in `data/vfx.json` (0.35 s): the ghost look shows only after pass-through has lasted that long, so short dashes do not flicker. (a1504cc)
- Tests: 1082 -> 1102. New: `tests/unit/f1_movement_test.gd`, `tests/unit/f1_qa_test.gd`. (efb0516, c4c93ff)

#### Changed
- **[Director decision] Wall of Mild Fire is bigger** (`data/cards/fire_wall.json`): length 5.0 -> 7.5 m, width 1.2 -> 1.8 m. The preview and burn-down follow. (efb0516, cef82c5)
- **[Director decision] Dead-card swap key:** Ctrl+1-5 -> Shift+1-5 (`data/input_bindings.json`). Shift+N only swaps; Ctrl+N does nothing. (efb0516)
- **[Director decision] Runs are 10 rooms, not 8** (`data/run.json`): composition 5 combat / 1 elite / 1 rest / 1 boss -> 7 / 1 / 1 / 1. Placement ranges: elite [3, 6] -> [3, 8], rest [2, 6] -> [2, 8]. The boss is room 10 (`--run-room=10`). "of 10" strings, fixtures and comments updated. (efb0516, a1504cc)
- Boss spawn box `screen_up` 2.2 -> 1.5 (`data/bosses.json`) so the boss's head clears the HUD at 1024x600. Not a director decision. The fallback sweep is finer: `BOSS_SWEEP_ANGLES` 72, tried at three distances (`src/enemies/EnemySpawner.gd`). (efb0516)
- Arena sim hash baselines changed. The Wall change caused it (bisected). 30 s seed 1: 2792856473 -> 3513335656. 90 s seed 1: 4120250839 -> 2081798188. (efb0516)

#### Fixed
- The focus ring on reward cards is no longer clipped by the scroll area (`RunOptionCard.focus_ring_width` helper). (a1504cc)

#### Docs and process
- Open item: D19 (should the dodge work during the post-dash ghost window?) waits on the director. As built, the dodge passes through enemies in that window. A launch quirk was routed to P-dodge. (eb8b3ad)
- README: run length, `--run-room=10`, swap key, test count, arena hashes, and two `tools\run_...` paths that had lost a backslash (a literal carriage return) are fixed.

### Slice PL2: small polish before W1b

Commits 351840f..fab00a7. Gameplay 6a2c573, c29aa9d, 5079a2a, 3b8359e; ux ad77847, cb2be67; qa review b7ba7fe, delta re-review PASS 8a99ce4 (`docs/reviews/2026-10-30-pl2-qa.md`, FAIL on a Wizard node leak, then PASS); playtest 4dd2eaa, no blocker (`docs/playtests/2026-10-30-pl2-polish.md`). Tests 1053 -> 1082.

#### Added
- **[Director decision] Card frame colours by family (D17).** `frame_color` on every pool in `data/pools.json` (fire `#ff6a1f`, Rogue and Wizard class pools `#d9b48a` light bronze, neutral `#9a9a9a` grey), validated on load. Accessor `PoolDatabase.frame_color_for_card(card_id)` / `frame_color_for_pool(pool_id)`. Frames are drawn on `CardSlotWidget` (active card frame and next-up swatch), `RunOptionCard` reward offers and rest-room removal cells; the reject tile keeps its own border. (3b8359e, ad77847)
- **Rogue melee reach cue:** new `src/ui/MeleeReachCue.gd` and a `melee_cue` block in `data/ui.json`. A faint pale-blue arc at light-attack reach, shown only when nothing is in reach, brighter on a whiffed click. It keys on the light attack's `arc` shape, so the Wizard never shows it. (ad77847, leak fix cb2be67)
- New tests: `pool_frame_color_test.gd`, `boss_spawn_pl2_test.gd`, `projectile_first_hit_test.gd`, `pl2_ux_test.gd`, `pl2_qa_test.gd`; fixture `tests/fixtures/pools_noframe/`.

#### Changed
- **Boss spawns fully on screen in room 8.** New optional `spawn` block on `boss_guardian` in `data/bosses.json` (`distance_min` 7, `distance_max` 9, `screen_half_width` 9, `screen_up` 2.2, `screen_down` 3.6), used by `EnemySpawner._boss_spawn_position`. Old: a plain ring 9 to 13 m from the player. A test pins the box to `scenes/camera/CameraRig.tscn`. (6a2c573, 5079a2a)
- **Slot ready cue moved off the border** to the plate and text brightness. Removed `slot_ready_border_color` and `slot_ready_border_width`; new keys `slot_frame_width`, `slot_frame_keyline_*`, `slot_plate_ready_color`, `slot_plate_cooling_color`, `slot_next_swatch_width`, `option_frame_width`, `option_card_focus_color`. (ad77847)
- **HUD slot strip 8 px taller:** `hud.slot_size` [150, 118] -> [150, 126], `key_height` 20 -> 24, `preview_height` 34 -> 38. (ad77847)
- The class pick screen now hides the HUD behind it (it showed the previous class's HUD). (ad77847)
- Scenario `character` now also sets the body look, so `wizard_bolt` shows a purple Wizard. (3b8359e)
- `SlotStateCapture` rewritten: `godot --path . res://tools/SlotStateCapture.tscn -- 1280 720 <out.png>`. (ad77847)

#### Fixed
- A projectile can no longer damage two hurtboxes in the same physics step (all projectiles; `_spent` guard). (c29aa9d)
- A bad `--class` or `--deck` now prints only "Launch refused: ..." on stderr and exits 2, with no stack trace. (3b8359e)
- Wizard node leak in `MeleeReachCue` (qa B1): the band is created only when the cue is armed. (cb2be67)

#### Docs and process
- qa measured a Rogue boss baseline over 12 seeds: mean 66.7 s (range 49.7 to 75.6). Recorded for the later difficulty work.
- Removed junk `scratch_suite.txt`. (3b8359e)
- **[Director decision] Run order changed to PL2 -> F1 -> P-dodge -> W1b -> 3d** (game-lead call). Director decisions below are recorded but not built yet.
- README fixes: the stack-trace note and the `wizard_bolt` known issue are gone (both fixed), three command paths that had `tools
...` mangled into a carriage return are repaired, the removal-capture example now uses `--run-seed=1 --run-room=5` (seed 1's rest room is room 5; the old `--run-room=3` example without a seed depended on the seed), and `frame_color` and `melee_cue` are documented. ARCHITECTURE gains the frame-colour accessor and data, `MeleeReachCue` and the boss spawn box.
- No new third-party assets, so `docs/ASSETS.md` is unchanged.

### Director decisions recorded, not yet built

All are `[Director decision]`. Each is scheduled in the slice named; none is in the code yet.
- **D18 = A: Wizard rooms cost some HP, less than the Rogue's.** The Wizard is squishier than today's 26 HP (the final value is set when built). Scheduled in P-dodge.
- **Dodge charges:** Wizard 2, Rogue 3. Scheduled in P-dodge.
- **Wizard Recovery slightly longer than the Rogue's.** game-lead set 14 s against the Rogue's 12 s. Scheduled in P-dodge.
- **Wall of Mild Fire x1.5:** length 5 -> 7.5, width 1.2 -> 1.8. Scheduled in F1.
- **Movement cards pass through enemies; the dodge does not.** Old: both are the same. Scheduled in F1.
- **Dead-card swap key:** Ctrl+1-5 -> Shift+1-5. Scheduled in F1. (README controls still say Ctrl until it is built.)
- **Runs are at least 10 rooms:** 8 -> 10 (7 combat, 1 elite, 1 rest, boss). Scheduled in F1.
- **Difficulty tiers:** today's tuning becomes "Easy"; later tiers Normal, Hard and a top tier are planned (names open). Scheduled in W1b.

### Slice W1a: a playable Fire Wizard

Commits 451eaf3..HEAD. Gameplay 0c9704e and 39fe0c6; ux 7d93d1c, 82bce4e and 672622f; qa PASS b799153 (1053 of 1053; `docs/reviews/2026-10-30-w1a-qa.md`); playtest b5f2e02, no blocker (`docs/playtests/2026-10-30-w1a-wizard.md`). Judgment calls are in `docs/DECISIONS.md` under 2026-10-30 ("W1a gameplay build", "W1a ux"); the W1 split is under 2026-10-29.

#### Added
- **[Director decision] A second playable class, the Fire Wizard** (GDD section 5, "Wizard moved earlier"). New `data/characters.json` (read by `CharacterDatabase`): per class id, name, description, pools, starting deck, max HP and body colour. (0c9704e)
- **Wizard stats:** 26 HP (Rogue 30), purple body. Light attack: an auto-firing bolt, 2.4 neutral damage every 0.6 s = 4.0 DPS (80% of the Rogue's 5.0), range 12 m, speed 24 m/s, drawn cyan `#3fd9ff` via `attacks.json` `light_variants.wizard.bolt_look`. Heavy (`heavy.wizard`): a 2.0 m disc at up to 7 m, damage type physical -> neutral. (0c9704e, 7d93d1c)
- **Four Wizard cards** (pool `wizard`): Borrowed Focus, Footwork Allegedly, Sideways Blink, Tactical Hover. The Wizard starter is 15 cards; `--full-deck` gives 18 cards for the Wizard (24 for the Rogue). (0c9704e)
- **Class pick screen** (`ClassPickScreen`, `ClassPickCard`): opens on every run, including Try again and New run, and pauses the room behind it. 1/2 or the arrows highlight, Enter or a click confirms, Space is ignored during the arm delay, and the last pick is preselected. It is skipped when `--class` or `--deck` is given, headless, and in the arena. The last pick is remembered in `user://last_class.json` in windowed play only (`CharacterPick`). New `ui.json` blocks: `class_pick`, and `hud.meter_windup_words` / `hud.meter_ready_word`. (82bce4e)
- **The heavy meter says CAST for a targeted heavy (Wizard) and SWING for the Rogue's arc**, from data. (672622f)
- **Launch options** `--class=rogue|wizard` and `--show-class-pick` (forces the screen, for captures). Presets may carry `"class"`, and `--deck` alone sets the class. A `--class`/`--deck` mismatch, a bare `--class`, `--class` twice or an unknown class exits 2 with "Launch refused: ...". (0c9704e, 82bce4e)
- **Tools:** `run_wave_sim.ps1 -Class wizard` (whole runs, with `-Run`) and `run_reload_cycle.ps1 -Class wizard`; a `-Deck`/`-Class` clash is refused. (0c9704e, 39fe0c6)
- **Scenario** `wizard_bolt` and the new scenario key `character`. Known issue: the scenario body stays Rogue-coloured. (672622f)
- The projectile effect template gains the code-only params `direction`, `lane` and `look`. (0c9704e, 7d93d1c)

#### Changed
- **`starting_deck` and `character_pools` moved from `data/run.json` to `data/characters.json`** (per class). The Rogue's starter is unchanged. (0c9704e)
- **`RunState` saves a `character`;** a save without it loads as the Rogue. (0c9704e)
- `Player.owned_pools` is no longer a fixed export default: it is filled from the character unless a test or capture sets its own. (0c9704e)
- Captures should always pass `--class`, because the last pick persists in windowed play.

#### Docs and process
- **Process:** W1a's docs pass followed the per-slice rule (game-lead runs tech-writer once at the end of each slice, as in `CLAUDE.md`; the rule dates from 2026-10-28). *Correction (PL2 docs pass): this rule dates from 2026-10-28, not from W1a; W1a only followed it. Correction (W1b docs pass): the bullet is reworded; it used to say the docs pass "now happens per slice", which read as if W1a introduced it.*
- Docs pass for W1a: README, ARCHITECTURE and this file. No new third-party assets, so `docs/ASSETS.md` is unchanged.
- README: fixed two mangled command paths (`tools\run_wave_sim.ps1` and `tools\run_tests.ps1` in the examples and "Last verification" had a stray carriage return).
- Test count 996 -> 1053 across W1a (qa's figure; this pass re-ran it, see README).

## 2026-10-29 (Slice T-decks debug preset decks; Slice A1 armor; Milestone 3c boss encounter; Milestone 3b rewards and deck-clean; Milestone 3a run structure; content slice C1: deck rules, nine Fire Rogue cards, solid enemies, status cues)

### Slice T-decks: debug preset decks

Commits e7b0029..HEAD; build 9b6e8a6. qa passed (deb6ff1; `docs/reviews/2026-10-29-t-decks-qa.md`): 987 tests on HEAD plus 9 qa tests in `tests/unit/t_decks_qa_test.gd`.

#### Added
- **[Director decision] Debug preset decks for launches.** Named decks in `data/debug_decks/<name>.json` (`name` equals the file name, `description`, `full`, `starter` a sub-multiset of `full`). Adding a preset is one file, no code. Both lists must pass the deck rules; there is no bypass. Shipped: `fire-heavy-rogue`, `physical-rogue` (has 2 Fire cards, the minimum the rules allow) and `mixed-rogue`. New `src/run/DebugDecks.gd` and `RunSession.debug_deck`. (9b6e8a6)
- **Launch options** `--deck=<name>` (the preset's `starter`), `--deck=<name> --full-deck` (its `full` list) and `--list-decks` (prints names and descriptions, exits 0; exits 2 if a preset file is broken). The preset applies to the whole launch, so Try again keeps it. `--deck` is ignored with `--scenario` and in the arena. An unknown name, `--deck` twice, a bare `--deck` or an invalid preset exits 2 with "Launch refused: ...". (9b6e8a6)
- **Wave sim `-LightHeavyOnly`:** a bot policy that never presses card slots 1 and 2, so only light and heavy attacks hit. Not a deck; the random stream is unchanged. (9b6e8a6)
- README: a "Launch options" table listing every launch option with an example.

#### Changed
- **Wave sim `-Deck` now takes a preset name or `standard`** (passed to the game as `--sim-deck=`). Old: `standard|fire|physical|lightheavy`, test families that fixed the two attack slots. New: real, legal preset decks. A preset is only the starting deck; rewards change it during the run. (9b6e8a6)
- **`RunSession.skip_deck_minimums` is removed.** Nothing can start a run below the deck minimums any more. (9b6e8a6)

#### Docs and process
- 12-seed boss-fight result, `-Run -God`, median as a multiple of the standard deck: fire-heavy 1.02x, physical 1.07x, both inside the director's 70 to 130% band, so no retune. The A1 numbers (fire 0.93x, physical 1.04x) were seed noise. Details in `docs/DECISIONS.md`, "T-decks qa PASS". (43b7e35)
- Known: the reload soak (`tools/reload_cycle.gd`, "damage immunity leaked into a new room") flaked 2 of 3 under load before T-decks; it is assigned to P-dodge. Re-run once and note it until then.
- Docs pass for T-decks: README, ARCHITECTURE and this file. No new third-party assets, so `docs/ASSETS.md` is unchanged.

### Slice A1: armor

Commits b23d7df..HEAD. Director decision b6f85bd (GDD section 7, "Armor"). Gameplay b23d7df..e141dfe; ux 1604f6b..bcf13a5; readability fix f0cb109. qa passed at 965 of 965 (9292e4b; `docs/reviews/2026-10-29-a1-armor-qa.md`), and the readability fix at 966 of 966 plus 2 qa tests (70a761f; `docs/reviews/2026-10-29-a1-uxfix-qa.md`). Playtest found no blocker (ff6e7f6; `docs/playtests/2026-10-29-a1-armor.md`).

#### Added
- **[Director decision] Armor, a non-elemental mitigation channel** (GDD section 7). Physical and neutral damage is reduced by armor: reduction = armor / (armor + K), K 50, capped at 50%. Elemental damage still goes through resistance, and armor never touches it. Before A1, physical was skipped by a hardcoded check, so the boss took 0% from physical and 50% from fire. Settings are in the new `data/armor.json`, read by `ArmorConfig`; which damage types count as non-elemental is data (`non_elemental_types`). (735bda7, b6f85bd)
- **`Health.take_damage` is the single choke point** for both channels. Penetration is flat, read from the attacker's `armor_penetration` stat through `StatModifiers`. The player has armor 0 for now. Bleed ticks go through armor, Burn ticks through resistance, heals are untouched. (735bda7)
- **Armor values (new):** elite tier 17, `tiers.boss` 27 (unused by the real boss), `boss_guardian` 50 (`data/run.json`, `data/bosses.json`). Armor and resistance of one tier must give reductions within 2 points; checked at load and by tests. (735bda7)
- **Boss bar:** a shield pip and "Armor N% - Resists ..." text next to the resistance line. (1604f6b)
- **Elite bars:** a shield pip left of the resistance diamond; size is `hp_bars.pip_scale` in `data/ui.json`. (62463d8, f0cb109)
- **Damage numbers:** an armor-reduced hit shows `[9]` in muted grey at 85% size; a resisted hit shows `<4>`. The style appears only above a minimum reduction (`armor_min_reduction`, `resist_min_reduction`). Values under 1 show one decimal, never "0". (f67c317)
- **F3 overlay "Defense" block:** armor and resistance of the enemy under the cursor (else the nearest), plus the player's armor. (4d22904)
- **Scenarios** `boss_f3`, `elite_f3`, `armor_numbers` (new key `elite_indices`) for captures. (4d22904)
- **Wave sim `-Deck <standard|fire|physical|lightheavy>`:** fixed test decks for armor comparisons. The decks are not legal (a tool-only flag skips the run-start minimums). (62fa964)
  - Correction (T-decks docs pass): this wording is out of date. In T-decks (9b6e8a6) `-Deck` became a preset name or `standard`, the `fire`/`physical`/`lightheavy` families and the minimums skip (`skip_deck_minimums`) were removed, and the decks are legal.

#### Changed
- **Balance (re-tune to keep fight length, whole-run sim, 16 seeds):** elite `hp_multiplier` 2.5 -> 2.0; boss `max_health` 280 -> 195. Armor alone had stretched the median elite room from 41.9 s to 56.9 s and the boss fight from 63.7 s to 85.9 s; after the re-tune they are 40.6 s and 63.4 s. (e141dfe)
- **`tiers.boss.resistance_floor` 0.25 -> 0.35**, so its armor 27 passes the parity check and matches GDD section 7's 35% for bosses. (735bda7)
- **Boss bar width 480 -> 560 px** (`boss_bar_size` is now 560 x 104). At 1024x768 the bar fits and the blocks stack. (1604f6b, f0cb109)
- **Boss "all elements" text** is judged against the game's element list, not only the listed keys. (f0cb109)
- Deck families against the standard deck, real HP (bot, god mode, 8 seeds): fire 0.93x, physical 1.04x boss fight time (before armor: 1.08x and 0.85x), both inside the director's 70 to 130% band. Details in `docs/DECISIONS.md`.

#### Fixed
- A `BossHpBar` error when the boss is freed while the bar is binding (seen in long light/heavy-only runs; also present on the 3c tag). (1604f6b)

#### Docs and process
- Docs pass for A1: README, ARCHITECTURE (new "Armor and mitigation" part, `armor.json`, sharp edges) and this file. No new third-party assets, so `docs/ASSETS.md` is unchanged.
- Test count 907 -> 968 across A1.
- Known and logged: a light and heavy only bot is about 3.2x slower on the boss (was 3.5x); game-lead judged it a bot limit, not a director question. `armor_reduction(INF)` returns NaN (not reachable from data).


### Milestone 3c: the boss encounter, and the reward-screen scroll fix

Commits a35501d..8bc7241 (a35501d is the gameplay follow-up commit; gameplay a35501d..2234dc8; ux b8af93f..5245779; fix pass 741c624..b7a6a01). qa passed 3c at 903 of 903 tests (64df947; `docs/reviews/2026-10-29-m3c-qa.md`) and the fix pass at 907 (8bc7241). Playtest found no blocker (81b03d8; `docs/playtests/2026-10-29-m3c-boss.md`).

#### Added
- **A real boss: "The Overly Enthusiastic Guardian" (placeholder name, per DECISIONS)** replaces the 3a placeholder (a golem with HP x7). Everything is data in `data/bosses.json`, read by `BossConfig` (validator) and `BossRules` (pure rules); the brain is `src/enemies/Boss.gd` on `scenes/enemies/BossGuardian.tscn`. The boss is 280 HP, resists every element by 50% (GDD section 7, final boss), cannot be stunned, and takes no knockback. (31fa26e, a5303c2, 72b7985)
- **Four telegraphed attacks:** smash (cone), slam (disc on where you stood), volley (5 shot lanes), charge (a lane). Wind-ups run 0.77 to 1.1 s; the data floor is `rules.min_telegraph` 0.6 s, and a test (not load-time validation) checks every attack can be escaped by walking or by the dodge. (31fa26e)
- **Three phases** at 66% and 33% of HP: faster, a shorter gap between attacks, more attacks (charge from phase 2). Each change is a 1.2 s invulnerable roar. Phase 2 summons 2 chasers and phase 3 summons 2 shooters, at most 3 adds alive; the boss kills its adds when it dies. `Health.hp_floor` holds each threshold, so one big hit cannot skip a phase or kill the boss before its last one. (31fa26e)
- **Pinning rule:** the boss is not solid to the player or other enemies while it charges, and turns solid again only once it no longer overlaps the player, so a charge cannot trap you against a wall. (31fa26e)
- **Death beat:** 1.6 s of slow-motion and a burst with the player immune, then the win screen. The beat counts game time when hit-stop is off, so seeded sims still repeat exactly. (31fa26e, 2234dc8)
- **Template params** (optional, used by the boss): projectile `yaw_degrees` (turns the shot about the vertical axis, a fan) and aoe `vfx: false` (skip the template's own impact visual). (31fa26e)
- **`RunController.boss_spawned(boss)` and `current_boss()`** (the boss bar does not use them; it finds the boss by class). (a5303c2)
- **Boss HP bar (ux),** top centre while a boss lives: name, fill with ghost trail, a notch and line at each phase threshold, "Phase N of 3: name", a striped "Invulnerable" look during the roar, the resistance line, and the current attack's label with a draining wind-up strip. It finds the boss by class, so it also works in scenarios. New: `BossHpBar`, `BossMeter`, `BossAttackStrip`, `HudLayout.boss_bar_rect` and `debug_overlay_top`. (b8af93f)
- **Debug scenarios `boss`, `boss_edge`, `boss_phase3`** (9999 HP for both sides) for captures. The boss room itself: `-Scenario "" -Extra "--run-seed=1","--run-room=8"`. (a5303c2, b8af93f)
- **Sim tooling:** the run-mode bot leaves wind-up areas and dodges, and `run_wave_sim.ps1 -Run` prints a `boss fight (spawn to death)` line per run. The reload soak covers the boss fight, a phase transition and the death beat. (a5303c2, 72b7985)
- Test count 826 -> 907 across 3c and its fix pass.

#### Changed
- **Room indicator moved from top centre to top right** to make room for the boss bar; the F3 overlay now sits under the boss bar block (`HudLayout.debug_overlay_top`). (b8af93f)
- **Boss telegraphs are bolder:** lane alpha 0.3 -> 0.5 for boss lanes (`boss_lane_alpha` in `data/vfx.json`), the slam gets an inner ring, and cone outlines and aoe rings draw over bodies. Sizes are unchanged. (b8af93f, b7a6a01)
- **Boss attack label font 15 -> 22 px** (`boss_bar.attack_font_size`), attack row 22 -> 30 px, bar block 96 -> 104 px (`boss_bar_size`). (b7a6a01)
- **Boss pacing** (bot, seeds 1-8, 15-card starter): fight 52 to 67 s, mean 61 s (about 80 s with the placeholder); the bot won 8 of 8. HP tuned 520 -> 280. (72b7985)
- **The boss spawns with no tier,** so `tiers.boss` in `data/run.json` (HP x7) is now unused; qa logged removing it for 3d. (31fa26e)
- **3b follow-ups (ux):**
  - Offers list the slot's cards: "Slot N now: A / B / C" (separator is " / " because card names contain commas; first version used ", "). (5245779, 5a85712)
  - Effect lines carry units, from data (status numbers come from `statuses.json`).
  - Reject tile width 188 -> 216 px (`option_reject_width`) so "Reject" fits on one line.
  - Locked removal reads "Get another card for the Utility slot first (minimum 3 different)" on both the tile and the grid (`ui.rest.remove_locked`).
  - Continue and New run now ignore input for the arm delay (0.4 s), Space no longer confirms them, and the hints say Enter.
  - The reward panel sits below the HUD band, clear of the HP label.
- **`RunState.from_dict` rejects a bad `pending` value** (closes the 3b qa note; it now drops an unknown value and logs an error). The choice model gained `owned`, `next_room_type` and per-option `slot_contents`. (a35501d)

#### Fixed
- **[Director decision] Reward selection scrolled and clipped** in windows near or under 720p. Cause: the container around the panel reset the panel's fit scale to 1 every time it sorted its children, undoing the shrink-to-fit. The scale is now re-applied after every sort. Offers never scroll (tests from 1024x600 to 2560x1440, including a live window resize); only the removal grid scrolls. New `run_ui.offer_min_fit_scale` 0.45 (the removal grid keeps `option_min_fit_scale` 0.8); panel padding 28 -> 22 px (`prompt_panel_padding`). (741c624, qa 8bc7241)

#### Docs and process
- **[Director decision] Planned, not built: dodge charges** (GDD section 3; scheduled as slice P-dodge after the 3c close). The dodge gets charges, 3 to start (maybe 2; a data value), each recharging on a slightly longer cooldown than the old single dodge, with a HUD indicator. Passives may raise or lower the baseline (for example fewer charges for a tankier build); level-ups must never change it. Hard limits 0 to 4 after all modifiers. Today the dodge is still a single dodge with one cooldown (`data/player.json`). (bef7a8c, 467383d)
- Docs pass for 3c: README, ARCHITECTURE and this file. No new third-party assets, so `docs/ASSETS.md` is unchanged.
- Known and logged (not fixed): the Game Over screen still accepts Space and says "Enter or Space"; the boss body can cover the resist text; a doubled cooldown in some buff lines; player card visuals are drawn against the 0.45 m enemy radius so they understate reach on the boss's larger body (safe direction, accepted). qa's save-robustness findings go to 3d.

### Milestone 3b: reward screen and deck-clean

Commits fd2f644..d2cd00a (gameplay fd2f644..b8564cd; ux 56a76f0..d2cd00a). qa passed it at 826 of 826 tests (0a19808; review in `docs/reviews/2026-10-29-m3b-qa.md`). Playtest found no blocker (f2a3283; `docs/playtests/2026-10-29-m3b-rewards.md`).

#### Added
- **Card rewards.** After each won combat or elite room (never the boss or the last room) you get 3 card offers (`rewards.offer_size` in `data/run.json`). Pick one, or reject the whole offer. [Director decision] (GDD section 9): pick 1 of 3 or reject all, with 3 rejects per run (`rejects_per_run`). At 0 rejects you must pick. (fd2f644)
- **Seeded, pool-limited offers.** The offer comes from the run seed, the room index and the current deck, on its own RNG stream. Candidates are only cards in the character's pools. Cards you do not own weigh 4 and owned ones 1 (`unowned_weight`, `owned_weight`), so duplicates are possible but rarer. The offer shrinks if fewer cards qualify. (fd2f644)
- **Optional card field `requires`** (`slot_types`, `pools`, `status_sources`): a card is only offered when the deck and character meet it. No shipped card uses it yet. Checked by `CardSchema`. (fd2f644)
- **Rest room is now a choice:** Heal (30% of max HP, `rest_heal_fraction`) or Remove a card, then a card list with Back. Removal goes through the deck rules (`can_remove`): a card whose removal would drop a slot below its minimum is greyed out with the reason, and the remove tile is disabled when nothing can go. (fd2f644)
- **Reusable choice model.** `RunChoices` turns the run state into a list of options and resolves one; `RunController` gained `choice_requested`, `choice_resolved` and `choose()`. The same model can serve a later level-up screen. (fd2f644)
- **Choice screen (ux).** Reward cards show a number badge, name, slot pill, effect line, flavor and "You own N". The reject tile is narrower and darker, with pips for rejects left. Rest has two action tiles. The removal list is a per-slot grid that scrolls; keys 1-5 jump to a slot column. Keys 1-N highlight, Enter or a click confirms. Effect lines are built from effect params by `CardSummary.effect_line`, with wording in `data/run.json` `ui.effect`. (56a76f0, d2cd00a)
- **"Next: Room N of 8 - Type"** line on the choice screen (`ui.next_line`). (d2cd00a)
- **Save format v2.** `RunState` gained `pending`, `offer` and `choice_log`. A reload mid-reward reopens the same offer without replaying the room; a v1 state still loads. (fd2f644)
- **Debug args:** `--full-deck` (all 24 cards for the whole launch, including Try again) and `--run-auto-choose=<option ids>` (picks those options in turn, skipping the arm delay; for captures). (fd2f644, d2cd00a)
- **Bot sim plays the choices.** `run_wave_sim.ps1 -Run` picks, rejects and removes with a seeded policy and prints HP at each room end, the final deck size and per-slot composition, picks, rejects used, removals and rest heals, plus the mean room-end HP share per room. The reload soak also covers a reload mid-reward and Try again from a reward state. (82bf5d9, 9043866)
- 60 more test cases: 766 at the end of 3a, 826 at the qa pass, including 17 adversarial qa tests (removal fuzz over 300 decks, offers, rejects, real key input, a `force` audit). (689f2fd, 0a19808)

#### Changed
- **Starter deck 24 -> 15 cards:** the full rogue + fire + neutral pool (7 + 5 + 3 + 5 + 4) is now 3 cards per slot (`starting_deck` in `data/run.json`). Reason: with the full pool every reward was a duplicate and every removal was blocked. `--full-deck` restores all 24. Consequence: with exactly 3 unique per slot, no starter card can be removed until a pick adds a duplicate or a 4th card in that slot, so early rest rooms are mostly heal. (fd2f644)
- **Rest text:** a rest at full HP no longer says "Healed +0"; the heal tile reads "HP is already full". (fd2f644)
- **Rest room no longer ends at once:** it opens the heal-or-remove menu and the next room loads when you choose. (fd2f644)
- **Input safety on the choice screen:** options ignore input for 0.4 s after the panel opens (`run_ui.prompt_option_arm_delay` in `data/ui.json`), because the player is usually still mashing keys after a fight. Number keys only move the highlight. Presses are ignored while paused. (b8564cd)
- **`RunController.continue_to_next_room(force)`:** while a choice is open it does nothing; `force = true` (tests and debug only) discards the choice. Only `choose()` ends a choice in play. (fd2f644)
- **Game-lead calls** (not director decisions, logged in `docs/DECISIONS.md`): reject gives no card (no reroll); 4:1 weights; boss rooms are not reward rooms (`reward_room_types`); offers regenerate from the seed, a reload resumes the saved offer.

#### Fixed
- **Space confirmed the focused option** on the choice screen (it is also dodge); it is now swallowed while options are open. Focus returns to the highlighted option after a pause. (d2cd00a)
- **Buff cards showed raw ids** in the effect line; they now read like "Attack: Single cooldown -0.5 s for 6 s", with wording from data. (56a76f0)

#### Docs and process
- Docs pass for 3b: README, ARCHITECTURE and this file. No new third-party assets, so `docs/ASSETS.md` is unchanged.
- **Correction to the 3a entry below and the 3a README:** the wave sim does not fail on card pick-rate outliers; it prints them as a NOTE (`wave_sim.gd`, `_print_pick_rates`). The README and ARCHITECTURE are corrected.
- Known and logged by qa (not fixed): an unknown `RunState.pending` string would load as a choice with no options (not reachable until real saves exist); a few effect lines read oddly ("dash 6.5"); the 1440p reward panel slightly overlaps the dimmed HP label; the Continue / New run button has no arm delay.

### Milestone 3a: run structure

Commits a7731e2..013e7d7. qa passed it at 766 of 766 tests (a6a5d68; review in `docs/reviews/2026-10-29-m3a-qa.md`). Playtest found no blocker (013e7d7; `docs/playtests/2026-10-29-m3a-run-structure.md`).

#### Added
- **A normal launch is now a run.** The project's main scene is `scenes/main/RunMain.tscn`: 8 rooms in a straight line (5 combat, 1 elite, 1 rest, boss last), built from a seed. The elite lands in rooms 4-7 and the rest in rooms 3-7, and the first room is always combat. `scenes/main/Main.tscn` stays the endless arena for tests, scenarios, the wave sim and VpCapture. A `--scenario` launch keeps the arena. (a7731e2)
- **Run state across rooms.** `RunState` holds seed, room index, HP, deck card ids, rejects (3 per run), and room history; it serializes to JSON. Each room is a fresh scene, so cooldowns, the shuffle bag, zones, statuses and timers reset per room while HP and the deck carry over. A room won makes the player damage-immune until Continue, so a shot still in the air can't kill a winner. (a7731e2)
- **Run data in `data/run.json`:** room composition and placement rules, rest heal fraction, rejects per run, the starting deck (the whole current pool), elite and boss tiers, finite wave lists per room type, and the UI wording. The wave schema gained `finite` (the table ends instead of looping) and a per-spawn `tier`. (a7731e2)
- **Elites and a placeholder boss.** Elite: HP x2.5. Boss: HP x7, cannot be stunned (3c replaces this boss). Both: resistance becomes the larger of the enemy's own and 25%, capped at 50%. A flat diamond (elite) or star (boss) sign floats above the HP bar. The shape carries the rank, and the body is not bigger. (a7731e2, 8b54b25, c560d83)
- **Rest room.** Heals 30% of max HP and ends at once. (a7731e2)
- **Run UI (ux).** A "Room X of Y - Type" indicator at the top centre with a shape per type: circle combat, diamond elite, plus rest, star boss. A "Room cleared" panel with Continue shows HP and time ("Healed +N" on a rest room). A win screen shows rooms cleared, total time and HP left, with New run. The panel is generic (`show_content`, `options_box`), so the 3b reward screen can reuse it. (0f4e317)
- **Game Over in a run** adds "Reached room X of Y." Try again and New run both start a new seed. (0f4e317)
- **Launch args:** `--run-seed=N` (first run only), `--run-room=K` (1-based), `--run-clear-after=S`. (f47ae2e, f00ee65)
- **Tooling:** `run_wave_sim.ps1 -Run` plays whole seeded runs and checks for soft locks (`-RoomTimeout`), an empty deck, a stuck cooldown, and card pick-rate outliers; it reports lowest HP per room and the room-type distribution over 1000 seeds. `capture_screenshot.ps1` gained `-Extra` (comma list of game args), `-Scenario ""` to capture the normal run, and `-TrueSize` with `-Scenario ""` hosts RunMain in VpCapture. The reload soak also covers run mode. (f47ae2e, f00ee65, c560d83)
- 70 more test cases: 696 at the end of C1, 766 at the qa pass. (a7731e2..a6a5d68)

#### Changed
- **Elite and boss body scale** is 1.0 in `data/run.json` (the marker is the cue; hit shapes keep their data size). (c560d83)
- **Game-lead calls** (not director decisions, logged in `docs/DECISIONS.md`): linear rooms, 8 rooms, rest heals 30%, elite resistance is the larger of own and 25% (cap 50%).
- **Run stats on Game Over (D1)** were deferred "until the run structure"; a minimal one-line version shipped: "Reached room X of Y." (0f4e317)

#### Fixed
- **qa N5:** `Main` and `GameOverScreen` no longer depend on `current_scene`, so scene transitions work inside VpCapture.
- **Flaky `slice6_qa_test` crowd test:** tolerance 1e-6 -> 0.01 m. The drift (about 1e-4 m) comes from physics-engine sensitivity to allocation history, not from non-deterministic game code. (a6a5d68)

#### Docs and process
- Docs pass for 3a: README, ARCHITECTURE and this file. No new third-party assets, so `docs/ASSETS.md` is unchanged.

### Content slice C1

Slice C1 ran 2026-10-28 to 2026-10-29 (commits 2a985e4..d94676a; C1-a, C1-b1 and C1-t were built on 10-28). qa passed it at 696 of 696 tests (76bca75). The tooling task (true-size capture, seeded sims, dodge values in data) is listed under 2026-10-28.

### Added
- **Deck rules (C1-a).** `data/deck_rules.json` sets how many different cards each slot needs: 3 by default, with optional per-slot overrides and named slot groups with a combined minimum. A checker (`DeckRules`, `DeckCheck`) counts unique cards. Copies never count twice ([Director decision] D10: duplicates are allowed). Removing or swapping a card is refused when it would drop a slot below its minimum (`can_remove`, `can_swap`). The F3 overlay shows each slot's count and shortfalls. The director's example (attack group 10, utility 5, movement 3, recovery 3 = a 21-card minimum) exists only as a test fixture. (2a985e4, 73c8e72)
- **A run with a short deck is blocked (C1-c).** At run start, a deck that misses the minimums logs an error, switches the spawner off and emits `Main.run_start_blocked`. In C1-a it only warned, because the shipped deck was short. The shipped deck now passes. (22c8321)
- **New generic card abilities (C1-b1, C1-b2), all driven by data:**
  - `apply_status` can have a `chance`, and `hits`/`hit_interval`; cone, aoe and projectile can repeat `hits` times, `hit_interval` apart. (4236e5a)
  - Three statuses: **Bleed** (damage over time), **Regeneration** (heal over time) and **Leech** (lifesteal: a share of the damage you deal comes back as HP, with a per-hit cap). A `damage_dealt` event feeds Leech. (4236e5a, 87dbb87)
  - New `zone` template: a circle or line on the ground that ticks damage and an optional status chance for a set time. `data/zones.json` caps live zones (`max_live`) and holds the look. (b60fbe6)
  - New `pass_through` template: for a time, the player walks through enemy bodies. (114a1b3)
  - Dash gets `direction_mode` (`forward` or `away_from_aim`) and optional path damage (each enemy hit once). (114a1b3)
  - aoe gets `max_range` (placed at the aim point, clamped) and `delay` (the centre locks at cast and the telegraph grows). (114a1b3, 22c8321)
  - Placed skills draw a range reticle, with its look in data. (114a1b3, 3079dc7)
- **Nine new cards (C1-c; names and flavor by story in C1-d).** The preset Fire Rogue deck is now the whole rogue + fire + neutral pool. Slots hold attack_single 7, attack_aoe 5, utility 3, movement 5 and recovery 4 cards. Numbers live in `data/cards/`. (22c8321, 1b35908)
  - Slash, Then Bleed (single): a direct hit plus Bleed.
  - Four Quick Stabs (single): four small hits in a row.
  - Fireball, Incoming (aoe): aimed, delayed, with Burn.
  - Wall of Mild Fire (aoe): a line zone that burns whoever stands in it.
  - Walk Through Everyone (movement): pass through enemies for a few seconds. [Director decision] D9: Stealth is pass-through only for now; dropping enemy aggro comes later.
  - Reluctant Lunge (movement): a short dash that damages the first enemy it meets and stops there.
  - Nope, Leaping Away (movement, neutral pool): a long dash away from the aim, not invulnerable.
  - Heal By Hurting (recovery, neutral pool): Leech.
  - Eventual Healing (recovery, neutral pool): Regeneration.
- **Status and skill cues (C1-e).** Bleed shows a droplet pip on the enemy HP bar (alternating with the Burn pip); Regeneration a green ring; Leech a ring and a drain bead on hits. Heals on the player show "+N" numbers, batched every 0.25 s. Shadow Step makes the player see-through with a pale ring (a ghost). The Fire Wall has a burn-down timer bar that empties as the zone ends and blinks near the end. Dashes preview with arrowheads. Placed skills show a range ring and a marker where the aim lands (a diamond with a link line when clamped to max range). The F3 overlay is styled. A new `PlayerCues` node, attached from Main, holds the player cues. [Director decision] D11: the neutral cards use the neutral palette. (31fece2, 3079dc7, 353070f)
- **New capture scenarios:** `c1_status`, `c1_status_crowd`, `c1_placed`, `c1_placed_near`, `c1_moves`, `c1_names`, `c1_overlay` (see the README). (3079dc7)
- **Test helpers and sim lines:** `tests/support/body_flag.gd`, `test_caster.gd` and `test_clock.gd`; the wave sim prints pinned-frame and max-feet-height lines. (de9f916, 87ede1f)

### Changed
- **[Director decision] D8 = C: dodge speed 28 -> 20** (distance 7.0 m -> 5.0 m; the 0.25 s duration and i-frames are unchanged). It is one number in `data/player.json`. The code fallbacks were aligned to 20 too. History: 3.5 m intended, about 7.1 m in practice (slide bug), 3.5 m after S6-2, 7.0 m under the D8 default, now 5.0 m. (73c8e72, 4b1820a)
- **Enemies are now solid bodies.** `data/player.json` `body.collide_with_enemies` is true; before, player and enemy bodies effectively never collided. Neither body can ride the other, and enemies spawn in place. This is game-lead's call, not a director decision (logged in `docs/DECISIONS.md`, kept on pending the playtest). In the seeded sim (seeds 1/2/3, 150 s) HP lost about doubled: 49/47/41 with the flag off and the new cards, 86/91/83 with it on. The bot never uses Shadow Step on purpose, so this overstates the cost for a human. Set the flag to false to restore the old behaviour. (fcc72af, de9f916)
- **Hit-stop and screen shake now fire only on direct hits.** Before, every damage event did, including Burn ticks. Burn, Bleed, zone ticks and follow-up hits now show the number and flash only. A multi-hit dash hit-stops once per enemy. (4236e5a, 114a1b3)
- **Status tuning:** Regeneration `heal_per_tick` 1.0 -> 2.0 (14 HP over 7 s). Leech `fraction` 0.3 -> 0.4 and `max_heal_per_hit` 2.0 -> 3.0. Bleed unchanged. (22c8321)
- **A one-card slot's "next" preview** now shows that card instead of being blank (side effect of the shuffle fix). (741816c)
- **Card name rows** use `fit_padding` 12 (was 2) and line spacing 0, so a two-line name fits. (16eecd9)

### Fixed
- **Shuffle bag.** The old shuffle ran while the last-drawn card was still in hand, so that card was missing from the next cycle (a 3-card deck could cycle c1, c1, c2). The bag now refills from all owned copies, and the first card of a new bag is never the card just drawn (when another unique card exists). (741816c)
- **Game Over beat was too short** (869 of 900 ms under slow-mo). It is now counted from `Time.get_ticks_usec()`, with paused time excluded. (4b1820a)
- **Card name rows clipped their second line** (found on "Walk Through Everyone"). A test now pins every card name at 720p, 1080p and 1440p. (16eecd9)
- **Lifesteal no longer heals at full HP,** and counts HP actually removed (no overkill). (87dbb87)
- **A player standing at the arena origin was popped onto a spawning enemy.** Enemies now spawn in place, and a Shadow Step that ends inside an enemy restores collision only once the player is clear (3 s cap). (de9f916)
- **Flaky tests (C1-t):** the pause and crowd-determinism tests used timers that Godot overcounts after a hit-stop (a 0.1 s timer fired after 76 ms) and unisolated hit-stop. They now wait with `TestClock.wait_real`; 597 of 597 passed in 3 of 3 runs. (da1115a)
- **Reload soak** now places a Fire Wall and a pass-through grant, reloads with the buff live, and checks the static pass-through flag and mask. The attack_meter and slice4 node-growth tests were hardened. (76bca75)

### Docs and process
- **C1-t test gate repair (qa).** Flaky tests were fixed before more content landed. (da1115a)
- **qa C1-f PASS** (76bca75, 696 of 696): review in `docs/reviews/2026-10-29-c1f-qa.md`. Known gap: the Lunge preview shows the full 3 m path even when a body will stop it short.
- **Playtest C1-g / Polish 1 close-out** (d94676a): `docs/playtests/2026-10-29-c1-and-polish1-closeout.md`.
- **[Director decision] D12:** the order of work was the tooling task, then C1, then the end-of-pass playtest.
- game-lead housekeeping (fe3c785): `docs/OPEN_ITEMS.md` restructured; `.claude/settings.local.json` added to `.gitignore`.
- **Docs pass C1-h** also covers the tooling task: README, ARCHITECTURE and this file updated. There are no new third-party assets, so `docs/ASSETS.md` got no new entries.

## 2026-10-28 (Polish 1: Slice 6 fix pass, Slice 5 waves and readability, Slice 4 skill visuals, Slice 3b attack rework, director open items)

### Added
- **Tooling task: true-size capture.** `capture_screenshot.ps1 -TrueSize WxH` runs the real game inside a SubViewport of exactly that size (`tools/VpCapture.tscn`), so 1920x1080 and 2560x1440 captures are no longer clamped to the monitor. A new `WorldRef` helper tells effects, popups and screens where the arena is when `current_scene` is null. Normal play and tests are unchanged. (c4a3747; qa PASS b5a796a, 552 of 552 tests)
- **Tooling task: seeded sims repeat exactly.** The same `-Seed` now gives the same wave-sim and bot-sim result on the same machine and build. This closes qa finding S6-4. Fixes: card shuffles, the player's status RNG and the camera-shake RNG are seeded, the sims run at a fixed 60 fps (`--fixed-fps 60`), hit-stop is off in the wave sim, and buff ids use a counter. `run_bot_sim.ps1` gained `-Seed` and prints a checksum. (3402446)
- **Dodge values are data.** New `data/player.json` holds dodge speed, duration, cooldown and the post-pause block ticks, read and checked by `PlayerConfig`. (3e9e02a)

- **Pause and settings screen (Slice 6b).** Esc pauses and opens a small screen with one toggle, "Cast cards on: Release (preview) / Press", which saves at once. It never opens over Game Over. The cast preview now uses the player's element colour, draws over the enemies it targets, and dims while the card is cooling down. When enemies hide the player, a pale silhouette shows through them. (9ff60d8, 98ee2ea, 2f44346, 567cdc4)
- **[Director decision] D7 applied:** enemy HP bars now show only on damaged enemies; elites and bosses always show theirs. Before, every bar was always visible. (efaf164)
- **Hold-to-preview casting (Slice 6a, director D2 = C).** Holding a card key shows its exact hit area on the ground (cone, area, projectile lane, dash path, or a small ring for self cards). The area follows your aim, and the card casts when you let go. A `cast_trigger` setting (`release` or `press`) switches back to casting on press. Settings now have a store (defaults in `data/settings.json`, your choices in `user://settings.cfg`), and the game can pause without breaking hit-stop or the death slow-mo. Attack and card keys are now read through input events, so an open screen can block them. (aecde4f, d2463f0, 7bfdb6f, 29656c2, 4f5220e)
- **Enemies spread out (5d).** Enemies steer away from each other, so chasers surround the player instead of stacking in one column. In the seeded sim, the share of frames where nearby chasers are readably apart went from about 33-48% to about 80-96% (depending on seed). Spacing values are data. Enemy combat stats (speed, damage, wind-up, cooldown, ranges) moved from scene files into `data/enemies.json`, with values unchanged. The training dummy no longer appears in normal runs. (6db688d, 13435db, 5e6ea32)
- **Staged enemy waves (Slice 5a).** Up to 12 enemies at once, arriving in four stages. Each stage opens after a delay and only while few enough enemies are alive. The wave table is data in `data/waves.json`. Enemies can't attack for their first 1.5 s, and the first wave arrives after 3 s. Before, first contact came about 1 s after spawn. (3af4538, 8e05395)
- **Enemy warnings.** Chasers show a ground wedge during their wind-up, and shooters show a lane strip where the shot will go. Enemy shots and wedges are tinted pink so they look different from the player's (D3, default A). (caab2c0, 079e1f4)
- **Arena walls.** Invisible walls stop the player and enemies falling off the floor edge, a bug found by the new wave simulator tool. (079e1f4)
- **Card-cast test scenario.** A capture scenario casts every card effect type in turn and confirms each slot really goes on cooldown, which is the first live check of slot cooling. Later it gained a fire projectile cast and a spread-out layout with idle enemies, so screenshots read clearly. (42f4599, 30d6d87)
- **Shared effect pool.** Visual effects come from one reusable pool with a cap on how many can show at once. The cap was 48, raised to 64 to leave room for Burn flames. The pool uses simple shapes instead of particles because that is cheapest and runs headless. (57c874f, ba993b4)
- **Element colours as data.** Fire is orange, and the neutral/physical look is cream. Adding Water later is a data entry only, and a test proves it. (993c6c8)
- **Visuals that match hit areas.** Cone, area and projectile visuals take their size from the same data as the hit check, and tests enforce it. (1d87756)
- **Visuals for every card effect.** Projectiles get a muzzle flash, trail and impact, and fizzle at max range. Cones sweep, area attacks charge then burst, dashes leave puffs and a trail, heals sparkle, buffs ring, and Burn puts a lasting flame on the enemy. (ba993b4, 7755fbf)
- **Aim indicator.** A quiet ring follows the mouse on the ground, and fading dots show the direction you face. Player projectiles and dashes leave a brief ground marker of their path. (7d8817e, 6aaa203, 51fc5b0)
- **Enemy data file.** `data/enemies.json` holds enemy shot size and cone angle (values unchanged), and later an enemy rank (normal/elite/boss). Every current enemy is normal. (ad3db20, 7192e13)
- **Data checks for status effects.** A typo in a status such as Burn now raises an error on load instead of silently showing nothing. (b5180a8)
- **Click cap as a ratio.** Spam-clicking the light attack is capped at 1.5x the automatic rate, so the minimum gap is 0.4 s at the current 0.6 s timer. It scales with any future attack-speed boost. (961d7c6)
- **"Cards beat the free attack" rule check.** Every attack card must deal at least 1.5x a light hit per cast and more damage per second than the auto light attack. A check at load and a test fail if a card drifts below. (961d7c6)
- **Heavy attack redesign.** Heavy attacks are defined per class in data, with two shapes: a wide melee arc, and a targeted area at the mouse point for casters. The Rogue heavy stuns on hit and has a 50% chance to Burn for 3 s. The Wizard's targeted area exists only as data plus a test scenario; no Wizard class was built. (7192e13, 5a45938, 89c9634, ee9adbe)
- **Stun status.** Stunned enemies don't move or attack. Repeat stuns within a short window get shorter, then stop working after the third. Elites take half-length stuns and bosses are immune. (7192e13)
- **Stun cue.** Three yellow stars orbit a stunned enemy and its body turns paler. A rate-limited "IMMUNE" popup shows when a stun doesn't land. The targeted-area telegraph now fills in as the wind-up charges. (7d58f95, ad9ee04)
- **More tests.** qa added real-scene tests for Slice 4 and 3b, and the bot simulator is now seeded so its failures can be reproduced. (6f82a4b, 8cc7b92, 552ef04)

### Changed
- **Dodge speed 14 -> 28 (distance 3.5 m -> 7.0 m)** in the tooling task, as the director-question D8 default while it was open. It was changed again on 2026-10-29 (see there). (3e9e02a)
- **Enemy shot lane tip padding.** The pink lane strip an enemy shooter draws now extends by the real reach against the player's capsule, matching its sides (it ended a few cm short). (968e9f0)
- **Feel change (S6-2): dash and dodge now stop at their data distance.** Before, a forced move kept sliding after it ended (friction carried it about twice as far, and the extra depended on frame rate). Now it ends exactly at speed x duration and stops, at any frame rate. Dodge roll: about 7.1 m -> 3.5 m (*correction 2026-10-29: the dodge values were Player exports at the time; they moved to `data/player.json` in the tooling task, see below*). Blaze and Bail dash: about 8.1 m -> 4.0 m. Ugh, Fine, Moving (data distance 4.5 m) uses the same code and shortened too; its old distance was not measured (unverified). Dodge i-frame time and cooldown are unchanged. In qa's seeded wave sim the bot lost about 2.5x more HP after this. The preview and the data distance already said 4.0 m, so the fix moved the player, not the preview. **D8 was open then** (*correction 2026-10-29: the director answered D8 = C; the final dodge is 5.0 m, see the 2026-10-29 entry*). (7b7a471)
- **Balance: golem wind-up** 0.45 s -> 0.7 s (director item D6, default A applied). Its attack cycle goes 2.25 s -> 2.5 s and its damage per second 4.0 -> 3.6. Hit damage is unchanged at 9. (acc26a4)
- **Damage numbers are bigger:** about 12 px -> 20 px at 720p, with an outline. Quick hits on the same spot merge into one number, and at most 16 show at once. **IMMUNE** now draws above HP bars. The cone, heal, dash and projectile trails read more strongly, and their timings are now data. A ring shows when a stun cancels an enemy's wind-up. Enemy HP bar visibility is now one data setting with four modes (shipped as "always" at the time; switched by director call D7 in 6b, see efaf164). (058d3dd, 3ae40b7, 39c03e6, b50aa0c, bff7581)
- **Enemy HP bars** are slightly smaller (1.4 x 0.19 -> 1.2 x 0.16) and hidden behind models in front of them. Before, they drew over everything. (caab2c0, 8e05395)
- **Golem shape.** Its hit area went from a box to a capsule (radius 0.45). Ground markers now show its true hit area; before, they understated it by about 20-30 cm. Its body went from a box to a capsule, and its movement collision is unchanged. (caab2c0)
- **Attack wedge size.** The light and heavy wedges are now drawn to where hits really land, about 0.45 past the old drawn edge. They were later trimmed 4-5 cm to the exact reach at floor height. The projectile path marker's half-width went from 0.75 to 0.60 (so the lane is 1.5 -> 1.2 wide). How attacks hit did not change. (1d87756, 5807412)
- **Light attack and heavy telegraph look.** The light flash went from pale yellow (#ffe27a) to saturated yellow (#ffcf1a) and from 0.12 s to 0.2 s. The heavy wind-up is now a pale pulsing outline, clearly different from the solid impact flash. (0e2646d)
- **Death cue.** Death now flashes white then red, greys and topples the player, with a burst, a ring and a camera shake. (e046cdd, 6583dbf)
- **Arena background.** The pale-blue sky past the floor edge became a dark void. The floor stays 40x40; a trial 60x60 floor was reverted. (888e37b, 7755fbf)
- **[Director decision] Basic attacks.** Clicking is an early-game crutch. Basic attacks are weaker than cards. Heavy trades sustained damage for burst and utility. The heavy wind-up slows and never roots. GDD §3 was updated; this resolves balance questions P1-P4. (5a3b998)
- **Balance: light attack** damage per hit 8 -> 3, which is 13.3 -> 5.0 damage per second. (961d7c6)
- **Balance: Shrug Bomb** 5 -> 12 damage. **Everyone Calm Down** 8 -> 16 damage. Both changes make them beat the new light attack. No other card changed. (961d7c6)
- **Balance: spam-click advantage** 2.4x -> 1.5x the auto rate (minimum click gap 0.25 s -> 0.4 s). (961d7c6)
- **Balance: Rogue heavy** 22 -> 8.5 damage per hit (1.8 s cooldown). Its area is 3x the light attack's. Direct damage per second is 12.2 -> 4.7, about 5.8 with Burn. (7192e13)
- **Balance: heavy wind-up** now slows movement by 35%. Before, it neither slowed nor rooted. (7192e13)
- **Balance: stun** is 0.6 s. The window in which repeat stuns shrink went 4 s -> 1.5 s, so every heavy swing gets the full stun. (7192e13, 8a9c704)
- **Balance: Fine, Burn Then** direct damage 7 -> 12, because after the Burn fix it really did less damage per second than the light attack (3.9 vs 5.0). It is now about 5.6. With the honest Burn count, Ember's credited figure fell from 11.8 to 6.4 DPS; how it actually plays did not change. The Rogue heavy's total with Burn is about 6.0. (9d91d7a)
- **Balance (side effect of a bug fix): projectile hit size** now really reads its data. Flaming Nonsense hits at 0.3 (was 0.25), and ranged enemy shots at 0.3 (was 0.25). (1d87756)

### Fixed
- **Slice 6 fix pass** (qa FAIL 957fa16, re-check PASS 57be0a1, 542 of 542 tests):
  - **S6-1:** an attack click latched just before a pause no longer fires when you resume. The latch is cleared on pause, death, focus loss and a cast-trigger change. (17b28a2)
  - **S6-3:** the projectile preview lane and ground marker now reach the true hit distance (they stopped short of the real hit reach; qa saw a hit still land 0.3 m past the drawn tip). (0e4d9b5)
  - **S6-5:** pressing Space on the focused Resume button no longer also dodges. Dodge is ignored for 2 physics ticks after a pause or resume (a code constant, `DODGE_BLOCK_TICKS_AFTER_PAUSE`). (6738109)
  - **S6-6 (test-only):** removed four stray engine error lines (`Parameter "material" is null`) from full test runs. Nothing changed in play. (1ed76f4, 5095be9)
  - **S6-7:** if the settings file can't be saved, the settings screen shows a note and logs an error instead of forgetting the choice silently. New `data/ui.json` keys `settings_screen.save_failed` and `settings_screen.save_failed_color`. (9e6c417)
  - **S6-4 is still open:** a seeded sim run does not repeat (see the README). It is a non-blocking item for a later capture and sim tooling task. *(Correction 2026-10-29: fixed in the tooling task, listed above; the same seed now repeats exactly.)*
- **5d fixes from qa:** a crowded enemy waiting to swing could slide faster than its top speed (now capped). A broken enemy stats block is now caught when the game loads. Enemy sidestep direction now comes from spawn order instead of an internal object id, so the steering itself repeats (a whole simulated run still does not repeat from a seed; see the 6c review). (c3d244f, 6e8c3e6, a23a960)
- **The old bot-sim tool had been silently broken since 5b.** It stopped compiling but still printed "OK". It is fixed, and now fails loudly on any error. (c13a43a, e100f09)
- **Slice 5 cleanups:**
  - Enemies can no longer spawn right next to a player standing in a corner (min 9 m).
  - A fresh killing-blow number is never the one dropped when 16 are showing.
  - Every HP bar setting is now checked on load.
  - The arena size check matches the real walls.
  - Less per-frame waste.
  - Broken characters in the README commands are fixed.

  (8634b2b, 24480cc, 6115702, 20483c7, c3c67f6, 1b6e725, c9925fb, 26c0c3a)
- **Burn did less damage than intended.** Recasting a Burn card restarted Burn's tick timer, so Burn often ticked only once. A refresh now keeps the timer, and the card rule only credits Burn damage that really lands. (9d91d7a)
- **Cleanups from the Slice 3b review:**
  - The heavy wind-up now sets its state before telling the rest of the game it started.
  - Re-stuns now signal.
  - Test scenarios are checked for typos on load.
  - Some per-frame waste removed before Slice 5 adds more enemies.
  - Damage values must be real numbers.

  (ffd14f3, 482031b, 5710d0d, 5f49c33, 9c7d874)
- **Projectiles ignored their hit-size data** and all used 0.25. They also shared one collision shape. (1d87756)
- **The player's hit and death colour flashes never showed.** The code read the wrong material, so only the topple ran. (9ef095a, 6583dbf)
- **The pale blue triangle in the top-left corner** was the sky colour showing past the floor edge on wide screens. (888e37b)
- **The restart test failed about 1 run in 8.** It was a harmless one-frame timing gap that predated this work. The test now measures the gap and allows up to 50 ms. (9ef095a, 6f82a4b)
- **DECISIONS.md had a stray non-UTF-8 character.** (cd60da8)

### Docs and process
- **Docs pass for the Slice 6 fix pass and the new reference docs.** New `docs/ARCHITECTURE.md` (code map, data flow from a card press to an applied effect, how-to-add checklists, gotchas). `docs/ASSETS.md` now lists everything in the repo: one third-party library (gdUnit4, MIT), no art, audio or fonts, and three project-authored files. README commands were run and the README corrected (6f67367). README rewritten after running every command: it now has a docs index, repo layout, controls, a table of all 12 capture scenarios with working capture times, the two extra capture helpers, the sim flags, and a truthful note on seeds. The wave sim prints "rerun with --seed=N" and the README called the sims "seeded"; that is only partly true: the wave plan and steering repeat, a whole run does not (S6-4). The bot sim wrapper `run_bot_sim.ps1` has no seed parameter, so its own "rerun with --seed" hint can't be followed through the wrapper. README capture example `--screenshot-out=shots/a.png` pointed outside the gitignored `screenshots/`; it now uses `screenshots/`. (6f67367)
- **[Director decision] tech-writer role added, and doc ownership split.** tech-writer owns `README.md`, `docs/CHANGELOG.md`, `docs/ASSETS.md` and `docs/ARCHITECTURE.md`. game-lead owns `docs/GDD.md`, `docs/DECISIONS.md`, `docs/ROADMAP.md`, `docs/STATE.md`, `docs/OPEN_ITEMS.md` and `CLAUDE.md`. Other roles don't edit docs they don't own; they report needed changes in their hand-back. (b4c735a)
- **[Director decision] one docs pass per slice or multi-agent task.** game-lead runs tech-writer once at the end, between playtester and close, with a short doc handoff note. The loop is now build -> qa -> playtester -> tech-writer -> game-lead close; a slice can't be marked done until the docs pass is complete. Whoever adds a third-party asset gives tech-writer its source, author and license at that time. qa's slice review checks that the README commands work and the CHANGELOG has an entry. The changelog rule now names tech-writer as its owner. (b4c735a)
- **[Director decision] what goes in `docs/DECISIONS.md`.** Only assumptions, defaults and judgment calls that agents make on their own. Director directives are recorded in the GDD (design), `CLAUDE.md` (process), and this changelog with the `[Director decision]` tag. Existing DECISIONS entries stay as they are. (b4c735a)
- qa's Slice 6 re-check passed all six items (blockers S6-1 and S6-2; plus S6-3, 5, 6, 7) with 542 of 542 tests, plus two extra qa probes. qa flagged that the bot lost about 2.5x more HP with the shorter dodge, as a playtest call (see the S6-2 entry). (57be0a1)
- game-lead recorded the fix pass and the D8 question. (84abe1e, 44c5d73, dcdb043)
- game-lead corrected the 5b damage-numbers bullet the 5b damage-numbers bullet: the HP bar mode note had gone stale after D7 (fact fix, qa S6-9).
- **5d closed** (qa re-check PASS 957fa16). **Slice 6 qa FAIL** on two small blockers: an attack click latched before a pause fired after resume, and the dash preview showed 4 m while the dash really ends about 8 m away. A fix pass is in progress. (957fa16, 0d670df) **Correction (tech-writer, 2026-10-28):** the fix pass finished and qa's re-check passed (57be0a1, 542 of 542 tests); see the Slice 6 fix pass entries under Changed and Fixed above.
- **[Director decision] Answers to D1-D7.**
  - D1 A: no Game Over stats yet.
  - D2 C: hold-to-preview casting becomes the default, with a setting to cast on press. It is added to GDD §3 and scheduled as Slice 6.
  - D3 A: team tint confirmed.
  - D4 A: light stays at 3.
  - D5 A: heavy Burn stays at 50%.
  - D6 A: golem wind-up 0.7 s confirmed.
  - D7 B: HP bars are switching from always visible to damaged-only plus elites and bosses (applied in Slice 6).
- **Slice 5 closed.** qa first failed it on a broken tool, then passed it after a fix pass. The playtest found no blocker: the opening is calm (first damage at about 5.4 s), enemy shots are clearly pink, and the numbers and IMMUNE read well. The top issue is chasers stacking into one blob on the player, which goes to new step 5d along with removing the training dummy from normal runs. The HP bar look waits on director call D7. (c13a43a, 45ae002, f79455f)
- **Slices 4 and 3b closed.** The combined playtest found no blocker; the visuals and the stun read well. Should-fix items moved to Slice 5: tiny damage numbers, the faint Pointy Stick projectile, and weak reads on the cone, heal and dash. Balance questions went back to the director as D4 and D5. (68324d2)
- qa checked this file against git on 2026-10-28 and corrected three wording errors (projectile marker is a half-width; light flash start colour is pale yellow, not tan; camera basis was transposed, not flipped). All hashes and dates verified. (see docs/reviews/2026-10-28-changelog-qa.md)
- Slice 4 was split into four steps (4a-4d), and Slice 3b into four (3b-1 to 3b-4), so each step fits in one sitting. The Slice 4 playtest was folded into the 3b playtest. (0a8f929, 877a46c)
- Hold-to-preview was logged as a proposal only; nothing was built. (0a8f929)
- **New `docs/CHANGELOG.md`** (this file): backfilled from git history. It became a standing rule in CLAUDE.md, with pointers in README and STATE. Most of it landed inside commit 9d91d7a by accident, because a parallel commit picked up the files. (9d91d7a, d8cf75f)
- **New `docs/OPEN_ITEMS.md`**: one page listing everything waiting on the director. It became a standing rule in CLAUDE.md, with a pointer in STATE.md. (1d4a1fc)
- Director questions D4 (light attack cut) and D5 (heavy attack damage with Burn) were added. (493c1a3, 3ebe6c9)
- qa reviews: Slice 4 PASS, its re-check PASS, and Slice 3b PASS with should-fix items. A Burn bug found by the 3b review is being fixed before the playtest. (6f82a4b, 8cc7b92, 552ef04, 8501ce1)
- Hand-offs and status notes were kept up to date throughout the day. (6ce6189, 8566242, ebd0f0f, 0ac753b, 3a1aba1, b7ec0d0)

## 2026-10-27 (Camera fix, enemy HP bars, agent team, Polish 1 Slices 0-3)

### Added
- **Enemy HP bars.** Bars float above every enemy and show damage, a fading "ghost" segment, Burn and resistance markers. Settings live in `data/ui.json`. (b31cbde, 0309f86, bcbfe34, e60e515, 621cfa2)
- **Screenshot tooling.** A capture command plus test scenarios, so the team can see the game without a person playing it. Bad arguments fail loudly. (f468959, 96ca1a1, 083a8cf)
- **Startup self-check.** The game reports an error if the camera, player, floor, light or spawner is missing, or if the camera can't see the player. A smoke test covers it. (be64ea9)
- **Player death and Game Over (Polish 1, Slice 1).** At 0 HP the player dies once, input stops, and a slow-mo beat plays. A Game Over screen offers "Try again", which reloads the arena fresh. The HUD now reads "HP x / y". qa added a restart soak tool. (9744135, 99f6af2, 1f24ceb, d268f19, 7ad85ee)
- **Automatic light attack and manual heavy attack (Polish 1, Slice 3).** These replaced the old click-only basic attack. The light attack auto-fires at enemies in range and also fires on left click. The heavy is on right click, with a wind-up telegraph. Both are defined in `data/attacks.json`. The HUD gained LMB/RMB meters and slot ready/cooling states. (1c12fd9, de415be, b4011aa, ed0bf58, e8b7e45, 1fe89e5)
- **The agent team is in place**: game-lead, gameplay-dev, qa, ux-designer and playtester are active; art, audio and story are dormant. playtester and ux-designer were added on this date, and game-lead got the ability to run the other roles itself. (d6a6546, 112f5f0, 64e10ac)

### Changed
- **HUD layout (Polish 1, Slice 2).** Slots are fixed-size and long card names wrap, shrink, then truncate. The HUD has safe margins and a higher-contrast HP bar. Card names over 25 characters raise a warning. (f5b0c19, 88732cf, 366eabd, 60cd11e)
- **[Director decision] Polish 1 approved (Slice 0):**
  - Card rewards: pick 1 of 3 or reject all, with 3 rejects per run.
  - Density: fewer, more impactful enemies.
  - Controls: light attack (auto + left click), heavy attack (right click).
  - A survivor-style level-up idea was parked, with "do not implement".

  Recorded in the GDD. (a941ddd)
- **[Director decision] Enemy HP bars:** always visible while the enemy is alive, and the current size is fine. (edb92e4)
- **Balance: new attack numbers.**
  - Light: 8 damage every 0.6 s; clicks at most every 0.25 s.
  - Heavy: 22 damage, 1.8 s cooldown, 0.45 s wind-up.
  - Values before this are unclear from history; the old basic attack was a fixed-cooldown click arc.

  (1c12fd9)

### Fixed
- **The game showed only sky.** The camera's orientation was saved transposed (a file error), so it looked upward and the world never appeared; movement and aim were also wrong. (be64ea9)
- **Player kept moving and casting at 0 HP.** Death was never handled; fixed by Slice 1. (9744135)
- **HUD slots swallowed mouse clicks.** (b4011aa)
- **A flaky test** and a wrong README path. (ed0bf58)

### Docs and process
- Roadmap planning for HP bars and Polish 1 Slices 1-5, director answers logged, and balance questions P1-P4 raised for the director. (fe43425, edb92e4, b854bca, 1fe89e5, 4c2bfef)
- A session where role hand-offs were blocked was logged. The cause was that game-lead lacked the tool to run other roles, and it was fixed. (07aff8c, 64e10ac)
- Hand-off and status updates throughout. (43c8b48, bc5abb1, e34179e, afb47c8, 61d642c, 796542d, 612a0b6, 42c9d8c, 26d26f6, 9ec2e03, 7271aaa)

## 2026-10-26 (Milestone 1 GDD, project scaffold, Milestone 2 combat prototype)

### Added
- **Repository created** (3f3edce, an empty README). **GDD added** (c3ebd6d): the design document from the director's design interview, which is Milestone 1 (engine, 3D isometric view, Rogue/Wizard and Fire/Water for the first slice).
- **Project scaffold (Milestone 1.5).** Godot 4.7.2 project, gdUnit4 test framework, folder layout, working agreements, README, docs, and the first role agents: game-lead, gameplay-dev, qa, plus dormant art, audio and story. (5496508, 4fdcf86)
- **Milestone 2: combat feel prototype**, in one arena room:
  - Isometric camera, WASD movement and mouse aim. (4cb6e37)
  - Click basic attack, dodge roll with i-frames, and the health/damage foundation. (479a755)
  - Stat-modifier system for future passives and gear. (d6c266b)
  - Status effect system with Burn. (d031edd)
  - Seven reusable card effect templates: projectile, cone, area, dash, heal, apply status, buff. (f747a95)
  - Card data format and loader; slot types and card pools as data. (bfd3361)
  - The five card slots, each with a mini-deck, cooldowns and dead-card swap. (f613475, a82e756)
  - Three enemy types (melee chaser, ranged shooter, fire-resistant golem) and a wave spawner. (d311d28)
  - A 15-card Fire Rogue starter set. (4f27a16)
  - Bottom HUD and an F3 debug overlay. (680be9a)
  - Hit-stop, screen shake, damage numbers and hit flash. (1973fd1)
  - Headless bot-sim stub. (b6d370d)
  - Milestone 2 marked complete. (6c74bdc)

### Fixed
- **The test command could silently pass without running tests**, and a signal parameter shadowed a built-in name. (3432239)

### Docs and process
- Hand-off notes. (aed6cf9, 505ff8f) gitignore updates; the exact purpose of the second update is unclear from history. (5496508, 939e70b)
