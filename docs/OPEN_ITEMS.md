# Director open items

Last updated: 2026-12-07 (your playtest notes triaged; D61 and D62 recorded; latest tag `playtest-2026-12-07-UX2`)
**Status:** **UX2 is done; the latest tag is `playtest-2026-12-07-UX2`: HQ readability on top of META5's Company Benefits and player level.** UX2 makes HQ clearer before your first play of the trees: a filled level bar with a line saying what level is for, a warning when a loadout's picks cost more than its budget, notables listed before plain stats, a Benefits legend, and a short note at run start listing the Benefits and passives that applied. Before it: HQ has a third tab, Company Benefits: account-wide ranks (Health plan, Performance bonus, Flexible hours, Lumbar support) bought from the same share wallet as the trees, for every class and loadout. HQ won't let a Benefit buy starve a saved loadout's tree picks; it tells you which loadout to trim. Your player level shows on HQ and the start screen (difficulty modes will use it later). META4 (the Wizard and Fire trees) is in this build too. Since then META6 closed: the sim can now play as an upgraded account (tooling only, no new tag). It shows upgrades lift the win rate fast; the difficulty work (MD1) will use it after you've played.

Only active items live here. Everything you've answered or acknowledged is in `docs/RESOLVED.md` (newest first). Owned by game-lead. Answer in chat with the ID, for example "D31 = A".

## How to playtest

- **Play while no agent is running, or from a separate copy** (your run closed on its own on 2026-11-20 while bot sims ran from the same folder; the cause is unknown): `git worktree add ../cr-play playtest-2026-12-07-UX2`, then `godot --path ../cr-play`.
- **Next play (2026-12-07): spend your 91 shares.** Your win today was on an empty account (all 91 shares are still in the wallet). Buy some Rogue tree nodes or Benefits in HQ, then play the Wizard or a non-Bleed Rogue: that's the run that tells us how the upgrades feel and whether "easy" holds outside Bleed.
- **What to try (MER1 + UX1e):** plan your route to the room-9 merchant in act 1 and see whether arriving with about $220 feels like a payoff, or whether money feels pointless before then.
- **What to try (META5): Company Benefits.** In HQ, open the third tab and buy a few ranks. They apply to every class. Tell me whether they feel worth it next to tree nodes; five ranks of Performance bonus (+15% damage) may outshine a tree.
- **What to try (META3-META4): HQ and the trees.** Play a normal run, then press "HQ: spend your shares" on the end screen and buy nodes in the class tree and the Fire tree. Your next run from that loadout gets them. Try a Wizard too: Thesis + Kindling is a good first build. All tree numbers are tuned only after you've played with them, so tell me what felt weak or harsh. Two we already suspect are strong: Charge has no cap (a full Thesis Defense can hit about 267), and the Spontaneous Combustion keystone with a Burn relic melts packs. To try it without earning first: `powershell -File tools\seed_hq_scratch.ps1` (400 shares on a test profile; your real save is untouched).
- **Shares (META1):** only a normal launch (`godot --path .` with no extra flags) earns company shares. A launch with `--class=`, `--deck=`, `--run-room=` or another debug flag earns nothing and leaves your saved profile alone.
- **Still useful when you next play:** time one full three-act run on a clock (the 15-20 minute target, GDD §9), and answer the vision check round 2 below.
- **Latest known-good build:** `git checkout playtest-2026-12-07-UX2`, play, then `git checkout main`. The one before it is `playtest-2026-12-04-META5`, then `playtest-2026-12-04-META4`, then `playtest-2026-12-03-META3c`, then `playtest-2026-12-03-META3`, then `playtest-2026-12-02-META2b`, then `playtest-2026-12-02-META1b`, then `playtest-2026-11-30-META1`, then `playtest-2026-11-30-UX1e`, then `playtest-2026-11-30-MER1`, then `playtest-2026-11-29-BAL1`. Try the new Wizard decks with `-- --class=wizard --deck=wizard-thesis --full-deck` or `--deck=wizard-ward-battlemage`. Older tags are in `docs/RESOLVED.md`.
- **Relics:** `-- --relics=pyre_insurance+heavy_sigh` starts with relics; `-- --relic-cap=1` tries the give-one-up step.
- **Normal run:** `godot --path .` (three acts of 10 rooms on a branching map; Continue on the class pick resumes a saved run). Extras: `-- --run-seed=5`, `-- --run-room=10` (act 1 mini-boss), `-- --run-room=30` (final boss), `-- --acts=1` (the old one-act run), `-- --no-map` (straight run), `-- --class=wizard`.
- **Preset decks:** `godot --path . -- --list-decks`, then for example `-- --deck=fire-heavy-rogue --full-deck --run-room=10`.
- **Keys (since H3):** WASD move · mouse aims · left click light (also auto-fires) · right click heavy · **Space dodges** · **Q, E, F, Ctrl, R** cast Attack, Area, Utility, Movement, Recovery (hold to aim, release to cast; Q/E/F/R still work while Ctrl is held) · Shift + the same key swaps · Esc pause · F3 debug. On Windows with several keyboard layouts, Ctrl+Shift may switch layout.
- **The boss volley on its own:** `godot --path . -- --scenario=boss_volley`.
- **Test scenarios** (9999 HP): `godot --path . -- --scenario=<name>`; the list is in `data/scenarios.json`.

## Needs your decision

Next new number: D65.

**D63. Deep ARPG character stats: how do we get there?** Your 2026-12-07 note: you want the PoE / Diablo / Grim Dawn style character sheet, crit chance, crit multiplier, dodge rate, armour, HP and so on, tuned through gear and tree nodes between runs. What exists today:
- Gear is already in GDD §8 ("equipment and loot"), but nothing is built or designed yet.
- Player armour works under the hood (GDD §7), but nothing grants it yet. Max HP exists (trees, Benefits, relics).
- Crits don't exist at all. Neither does a passive dodge or evade chance.
- One tension to settle: a passive "dodge rate" (random avoidance) pulls against Pillar 1's "dodge skill over chaotic hordes". Options there are a random evade stat, or "dodge" stats that improve the dodge roll (charges, recharge, distance, i-frames).

Options:
- **A (recommended): a design pass first.** I write a short doc like META0: the stat sheet (which stats, their caps, how they show), where each comes from (trees, Benefits, gear, relics), gear's shape, and what it does to the subclass list (Assassin could go back to crits, as GDD §6 first had it). You approve it, then it's built in slices.
- B: add crit and defence stats to the existing trees and Benefits now, and design gear later.
- C: leave it for a later equipment milestone.

**Also, in a sentence or two: what does combat miss most next to those games?** For example: hit weight and impact, enemy variety and behaviour, build-defining skills, loot excitement, or pace and density. I'll take your answer into the D63 pass rather than guess from one line.

**D64. The "ambush" Rogue kit you suggested: where does it go?** Enemies you dash through with a Movement card take extra damage for a few seconds; a card and a relic that stack. Close relatives already exist: the Rogue tree's Combo Meal (+25% damage for 2 s after a dash ends) and Landing Fee (a shove and 4 damage when a dash ends), and the Exit Strategy relic. None marks the enemies you pass through. Options:
- **A (recommended): Assassin subclass content.** One Assassin card and one relic, in SC3. My design note had steered Assassin away from dash payoffs, to keep it about one target; this makes "dash through the target, then burst it" the Assassin's identity instead. The mark would need a small new effect.
- B: base Rogue pool cards plus a relic, so every Rogue can draft it.
- C: both: a base card, and an Assassin card and passive that make it stronger.

## Needs your eyes

Reply with the number and a word or two. **Each item has a default. If it's still unanswered when the slice after the one that added it closes, the default applies and it moves to `docs/RESOLVED.md` (your rule, 2026-11-12).**

**75. The level line on HQ and the start screen** (UX2) reads "Difficulty modes will scale a little with your level (coming later)." Default: keep it. Reword it any time; it's one line of data (`level_purpose` in `data/run.json`).

Next new number: 76.

## Later, optional

- **Modern class names?** The Wizard may become the "IT Wizard" (your lean) and the others get modern names too (GDD §11 "Setting"). No default needed: names change in a naming pass when story work is scheduled. Send other name ideas whenever you have them.

- **Research digest.** BD0 used no web research, so it marks some ideas from Erannorth Chronicles, Gwent and Monster Train as "unsure". If you'd like, a later task can research your four favourite games and firm those up. Say "digest" to schedule it; otherwise I won't.

## Vision check, round 2 (still open: answer whenever you like)

Your round-1 answers are in `docs/RESOLVED.md`.

1. Does moment-to-moment combat feel good? *(Partly answered 2026-12-07: "a long way to go" next to PoE, Diablo, Grim Dawn and Torchlight. The follow-up is under D63.)*
2. Do the five card slots create interesting decisions in real time, or do you mostly ignore them?
3. Does the same deck feel different from fight to fight, and from run to run? Which slots feel samey?
4. Do you use the dead-card swap (Shift + the slot's key), and does it feel good or like a chore?
5. Which cards are great, which are dull, and what is missing?
6. Is the game fun enough to keep building on, or does something need to change first?
7. Could you win with a deck you built on purpose in a different style from last run?
