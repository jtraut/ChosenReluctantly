# Director open items

Last updated: 2026-12-17 (SC2e2 missed its targets in both rounds, D72 asked; STAT1a next)
**Status:** **The latest tag is still `playtest-2026-12-10-SC2` (the Battlemage).** The Battlemage tuning you asked for (D69 = B) **missed in both rounds and shipped nothing** (D72 below). Meanwhile the stat work starts: STAT1a lays the plumbing for crits, evade and stat caps, and changes nothing you can see yet.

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

Next new number: D73.

- **D72. The Battlemage tuning missed** (`docs/reviews/2026-12-17-sc2e2-sim.md`). Wins of 72; targets: up close 20-40 for the human-like bot and 60+ for the strong bot, while the kiting Wizard's human row stays at 40 or under.

  | Row | Before | Round 1 | Round 2 |
  |---|---|---|---|
  | Up close, human-like | 5 | 11 | 11 |
  | Up close, strong | 37 | 50 | 54 |
  | Kiting, human-like (max 40) | 38 | 48 | 52 |

  Round 1 raised card damage, Hazard pay and the ward. Its card numbers went far past your "slightly stronger" rule (+73% to +157% over the comparable ranged cards, where the rule is about +15%), so they couldn't ship anyway. Round 2 kept the cards and raised only the close-range bonuses. **What it tells us:** doubling Hazard pay left the human-like close bot at 11, still dying early in act 2. That looks like a bot that walks in and dies, not a build with weak numbers. And any buff also helps the kiting bot, because it takes the Battlemage too and stands close 13-18% of the time.
  - A: you play it first (`playtest-2026-12-10-SC2`), as D69's original default. It needs your time.
  - **B (recommended): fix the bot first.** One tooling slice teaches the close-range bot to use Closing Ward and the dash-in novas on purpose, then re-measures. It costs none of your time, and it tells us whether the build or the bot is weak. Your play is still welcome whenever you have it.
  - C: widen your "slightly stronger" rule for Battlemage cards (for example to +40%) and tune again. The kiting row would likely still break.
  - D: accept the Battlemage as a risky pick and judge only the kiting rows.

- **The ordering call:** with more bodies, the bigger-waves slice (PACE1) changes difficulty a lot, so I moved it **before** MD1 (the fix for "it felt easy"). That puts MD1 later: after FEEL1, the new enemies, and your play of them. **Default: keep that order.** Say "MD1 sooner" if you'd rather tune difficulty first, knowing the bigger waves would move it again.

## Needs your eyes

Reply with the number and a word or two. **Each item has a default. If it's still unanswered when the slice after the one that added it closes, the default applies and it moves to `docs/RESOLVED.md` (your rule, 2026-11-12).**

- **77. Does rejecting the Battlemage's card offer cost one of your 3 rejects?** Right after you pick a subclass you're offered 3 of its cards; as built, rejecting them spends a reject, like any reward, right after the boss's own card offer. **Default: keep it.** Say "free" to make that one reject free.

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
