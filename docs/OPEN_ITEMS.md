# Director open items

Last updated: 2026-12-29 (SC3 measured; D74 added)
**Status:** **The latest tag is still `playtest-2026-12-10-SC2` (the Battlemage).** The Battlemage is closed as a risky pick (your D73 = D). Its crowd cards' "LIVE" glow now lights in a crowd; see it with `godot --path . -- --scenario=sc2f_crowd_glow` (or `sc2f_crowd_glow_far` for dark). The crit and evade plumbing (STAT1a) is in, invisible until something grants them. STAT1b (damage types, resistances, energy shield, your 75% armour cap) passed qa; it's invisible until gear and new enemies use it. SC3 (the Rogue's Assassin and Thief) is built and measured; its final checks are running and it has no tag yet.

Only active items live here. Everything you've answered or acknowledged is in `docs/RESOLVED.md` (newest first). Owned by game-lead. Answer in chat with the ID, for example "D31 = A".

## How to playtest

- **Play while no agent is running, or from a separate copy** (your run closed on its own on 2026-11-20 while bot sims ran from the same folder; the cause is unknown): `git worktree add ../cr-play playtest-2026-12-10-SC2`, then `godot --path ../cr-play`.
- **SC2: try the Battlemage if you like** (you chose to tune it without waiting for your play, D69 = B, so this is optional). Play a Wizard, take Battlemage after the act 1 boss, and fight up close. Or jump in: `godot --path . -- --deck=wizard-battlemage --subclass=battlemage --full-deck` (add `--run-room=10` to start at the act 1 boss, or `--relics=hands_on_approach` for its boss relic, which swaps your Wizard attacks for a close arc and burst). Tell me: is the short range clear from the cards, is Closing Ward's shockwave too loud, do you feel Hazard pay, and is it fun up close or just risky?
- **Next play (2026-12-07): spend your 91 shares.** Your win today was on an empty account (all 91 shares are still in the wallet). Buy some Rogue tree nodes or Benefits in HQ, then play the Wizard or a non-Bleed Rogue: that's the run that tells us how the upgrades feel and whether "easy" holds outside Bleed.
- **What to try (MER1 + UX1e):** plan your route to the room-9 merchant in act 1 and see whether arriving with about $220 feels like a payoff, or whether money feels pointless before then.
- **What to try (META5): Company Benefits.** In HQ, open the third tab and buy a few ranks. They apply to every class. Tell me whether they feel worth it next to tree nodes; five ranks of Performance bonus (+15% damage) may outshine a tree.
- **What to try (META3-META4): HQ and the trees.** Play a normal run, then press "HQ: spend your shares" on the end screen and buy nodes in the class tree and the Fire tree. Your next run from that loadout gets them. Try a Wizard too: Thesis + Kindling is a good first build. All tree numbers are tuned only after you've played with them, so tell me what felt weak or harsh. Two we already suspect are strong: Charge has no cap (a full Thesis Defense can hit about 267), and the Spontaneous Combustion keystone with a Burn relic melts packs. To try it without earning first: `powershell -File tools\seed_hq_scratch.ps1` (400 shares on a test profile; your real save is untouched).
- **Shares (META1):** only a normal launch (`godot --path .` with no extra flags) earns company shares. A launch with `--class=`, `--deck=`, `--run-room=` or another debug flag earns nothing and leaves your saved profile alone.
- **Still useful when you next play:** time one full three-act run on a clock (the 15-20 minute target, GDD §9), and answer the vision check round 2 below.
- **Latest known-good build:** `git checkout playtest-2026-12-10-SC2`, play, then `git checkout main`. The one before it is `playtest-2026-12-09-UX3b`, then `playtest-2026-12-09-UX3`, then `playtest-2026-12-07-UX2`, then `playtest-2026-12-04-META5`, then `playtest-2026-12-04-META4`, then `playtest-2026-12-03-META3c`, then `playtest-2026-12-03-META3`, then `playtest-2026-12-02-META2b`, then `playtest-2026-12-02-META1b`, then `playtest-2026-11-30-META1`, then `playtest-2026-11-30-UX1e`, then `playtest-2026-11-30-MER1`, then `playtest-2026-11-29-BAL1`. Try the new Wizard decks with `-- --class=wizard --deck=wizard-thesis --full-deck` or `--deck=wizard-ward-battlemage`. Older tags are in `docs/RESOLVED.md`.
- **Relics:** `-- --relics=pyre_insurance+heavy_sigh` starts with relics; `-- --relic-cap=1` tries the give-one-up step.
- **Normal run:** `godot --path .` (three acts of 10 rooms on a branching map; Continue on the class pick resumes a saved run). Extras: `-- --run-seed=5`, `-- --run-room=10` (act 1 mini-boss), `-- --run-room=30` (final boss), `-- --acts=1` (the old one-act run), `-- --no-map` (straight run), `-- --class=wizard`.
- **Preset decks:** `godot --path . -- --list-decks`, then for example `-- --deck=fire-heavy-rogue --full-deck --run-room=10`.
- **Keys (since H3):** WASD move · mouse aims · left click light (also auto-fires) · right click heavy · **Space dodges** · **Q, E, F, Ctrl, R** cast Attack, Area, Utility, Movement, Recovery (hold to aim, release to cast; Q/E/F/R still work while Ctrl is held) · Shift + the same key swaps · Esc pause · F3 debug. On Windows with several keyboard layouts, Ctrl+Shift may switch layout.
- **The boss volley on its own:** `godot --path . -- --scenario=boss_volley`.
- **Test scenarios** (9999 HP): `godot --path . -- --scenario=<name>`; the list is in `data/scenarios.json`.

## Needs your decision

Next new number: D75.

- **D74: the Rogue is slightly outside both win-rate limits after SC3. Accept it for now?** These are bots playing 72 runs each, with a random subclass:

  | Bot | Before SC3 | Now | Limit |
  |---|---|---|---|
  | Human-like | 38 wins | 43 | at most 42 |
  | Perfect | 63 wins | 58 | at least 62 |

  The two moved in opposite directions, each by about the normal luck of 72 runs, so this doesn't show that SC3 made the Rogue easier or harder. Assassin and Thief came out equal (42 and 59 each). The bots don't dash through enemies on purpose, so the Assassin's marks are barely tested.
  - **A (my pick):** accept it, change nothing, keep the limits, and let you play both first. The difficulty pass (MD1) sets the final numbers.
  - **B:** run 72 more on new seeds before deciding (about an hour of sims, no design change).
  - **C:** tune the Rogue now. I'd advise against it, because one bot says too easy and the other says too hard.

  This doesn't hold up the SC3 build.

## Needs your eyes

Reply with the number and a word or two. **Each item has a default. If it's still unanswered when the slice after the one that added it closes, the default applies and it moves to `docs/RESOLVED.md` (your rule, 2026-11-12).**

Nothing right now.

Next new number: 78.

## Waiting for a later slice

Nothing right now.

## Later, optional

- **Modern class names?** The Wizard may become the "IT Wizard" (your lean) and the others get modern names too (GDD §11 "Setting"). No default needed: names change in a naming pass when story work is scheduled. Send other name ideas whenever you have them.

- **Research digest.** BD0 used no web research, so it marks some ideas from Erannorth Chronicles, Gwent and Monster Train as "unsure". If you'd like, a later task can research your four favourite games and firm those up. Say "digest" to schedule it; otherwise I won't.

## Vision check, round 2 (still open: answer whenever you like)

Your round-1 answers are in `docs/RESOLVED.md`.

1. Do the five card slots create interesting decisions in real time, or do you mostly ignore them?
2. Does the same deck feel different from fight to fight, and from run to run? Which slots feel samey?
3. Do you use the dead-card swap (Shift + the slot's key), and does it feel good or like a chore?
4. Which cards are great, which are dull, and what is missing?
5. Is the game fun enough to keep building on, or does something need to change first?
6. Could you win with a deck you built on purpose in a different style from last run?
