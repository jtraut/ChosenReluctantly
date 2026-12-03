# Director open items

Last updated: 2026-12-02 (META2b, the Rogue tree, closing; next META3)
**Status:** **META1b is done and tagged `playtest-2026-12-02-META1b`.** Every elite you beat in a normal run now pays a 3-share severance. The act and end screens show it, for example "Severance (1 elite): +3", and "Shares earned this run" includes it. Before that, META1 (`playtest-2026-11-30-META1`): beating a boss now earns company shares (act 1 mini-boss 10, act 2 mini-boss 20, final boss 40), and they're saved between runs. The act screen and the end screens show what you earned and your wallet. Nothing spends shares yet; the screens say "Spend them at HQ. HQ is under construction." Before that (same day): MER1 (one merchant per act, always in room 9; money shows as `$`), UX1e (a clearer room-9 merchant on the map) and TL5 (tool fixes). **Your D58-D60 answers and your trade-off note are now in GDD §8:** one wallet, shares are the node costs, and elites pay a small severance. Each tree has a spend cap, and some of its forks are choose-one. Next: META2a (the tree format, with nothing to see yet), then META2b (the Rogue tree).

Only active items live here. Everything you've answered or acknowledged is in `docs/RESOLVED.md` (newest first). Owned by game-lead. Answer in chat with the ID, for example "D31 = A".

## How to playtest

- **Play while no agent is running, or from a separate copy** (your run closed on its own on 2026-11-20 while bot sims ran from the same folder; the cause is unknown): `git worktree add ../cr-play playtest-2026-12-02-META1b`, then `godot --path ../cr-play`.
- **What to try (MER1 + UX1e):** plan your route to the room-9 merchant in act 1 and see whether arriving with about $220 feels like a payoff, or whether money feels pointless before then.
- **Shares (META1):** only a normal launch (`godot --path .` with no extra flags) earns company shares. A launch with `--class=`, `--deck=`, `--run-room=` or another debug flag earns nothing and leaves your saved profile alone.
- **Still useful when you next play:** time one full three-act run on a clock (the 15-20 minute target, GDD §9), and answer the vision check round 2 below.
- **Latest known-good build:** `git checkout playtest-2026-12-02-META1b`, play, then `git checkout main`. The one before it is `playtest-2026-11-30-META1`, then `playtest-2026-11-30-UX1e`, then `playtest-2026-11-30-MER1`, then `playtest-2026-11-29-BAL1`. Try the new Wizard decks with `-- --class=wizard --deck=wizard-thesis --full-deck` or `--deck=wizard-ward-battlemage`. Older tags are in `docs/RESOLVED.md`.
- **Relics:** `-- --relics=pyre_insurance+heavy_sigh` starts with relics; `-- --relic-cap=1` tries the give-one-up step.
- **Normal run:** `godot --path .` (three acts of 10 rooms on a branching map; Continue on the class pick resumes a saved run). Extras: `-- --run-seed=5`, `-- --run-room=10` (act 1 mini-boss), `-- --run-room=30` (final boss), `-- --acts=1` (the old one-act run), `-- --no-map` (straight run), `-- --class=wizard`.
- **Preset decks:** `godot --path . -- --list-decks`, then for example `-- --deck=fire-heavy-rogue --full-deck --run-room=10`.
- **Keys (since H3):** WASD move · mouse aims · left click light (also auto-fires) · right click heavy · **Space dodges** · **Q, E, F, Ctrl, R** cast Attack, Area, Utility, Movement, Recovery (hold to aim, release to cast; Q/E/F/R still work while Ctrl is held) · Shift + the same key swaps · Esc pause · F3 debug. On Windows with several keyboard layouts, Ctrl+Shift may switch layout.
- **The boss volley on its own:** `godot --path . -- --scenario=boss_volley`.
- **Test scenarios** (9999 HP): `godot --path . -- --scenario=<name>`; the list is in `data/scenarios.json`.

## Needs your decision

Nothing right now. Next new number: D61.

## Needs your eyes

Reply with the number and a word or two. **Each item has a default. If it's still unanswered when the slice after the one that added it closes, the default applies and it moves to `docs/RESOLVED.md` (your rule, 2026-11-12).**

- **73. The Rogue tree and its trade-offs** (your D58 note; GDD §8; the tree as a list: `docs/playtests/rogue_tree_v1.txt`). It ships in META2b.
  - **The trade-off rules:**
    - Each tree takes at most **60%** of its cost (336 of 560 shares; your range was 50-75%).
    - Each of the four branches (Hit and Run, Bleed Out, Grudge Brawler, Survival) forks into a **pick one of 2**.
    - The two keystones are a pick one, and no legal build reaches more than 4 of the 8 notables.
  - **No tree screen yet (META3).** Try a build from the launch flag:
    - **Bleed:** `godot --path . -- --class=rogue --deck=rogue-bleed-out --passives=rogue:bl1+bl2+bl3+bl_deep+bl_n_deep+bl_k+sv1+sv2+sv3+sv_hp+sv_n_hp+hr1+hr2+hr3+hr_run+gb1+gb2+gb3+gb_light+gb_n_light`.
    - **Heavy spam:** `godot --path . -- --class=rogue --deck=rogue-grudge-brawler --passives=rogue:gb1+gb2+gb3+gb_heavy+gb_n_heavy+gb_k+sv1+sv2+sv3`.
    - Debug launches earn no shares.
  - **What the bot saw (no human feel yet):**
    - Bleed becomes the main damage source, but total damage barely rose, so Open Wound Policy's "-35% to your hits" may be too harsh.
    - The bot can't judge heavy spam; that one needs your hands.
    - The first small nodes (+2% speed, -3% cooldown) don't register.
  - **Tell me:**
    - both mechanisms, or only one, and a different %?
    - should keystone penalties bite hard or be a soft trade?
    - should Hit and Run get its own keystone? (Today it's the cheap branch to dip into.)
  - **Default: keep it all as built.** I tune keystones and small nodes after your play, not before. This expires at META3's close, when you can see the tree on screen.

## Later, optional

- **Modern class names?** The Wizard may become the "IT Wizard" (your lean) and the others get modern names too (GDD §11 "Setting"). No default needed: names change in a naming pass when story work is scheduled. Send other name ideas whenever you have them.

- **Research digest.** BD0 used no web research, so it marks some ideas from Erannorth Chronicles, Gwent and Monster Train as "unsure". If you'd like, a later task can research your four favourite games and firm those up. Say "digest" to schedule it; otherwise I won't.

## Vision check, round 2 (still open: answer whenever you like)

Your round-1 answers are in `docs/RESOLVED.md`.

1. Does moment-to-moment combat feel good?
2. Do the five card slots create interesting decisions in real time, or do you mostly ignore them?
3. Does the same deck feel different from fight to fight, and from run to run? Which slots feel samey?
4. Do you use the dead-card swap (Shift + the slot's key), and does it feel good or like a chore?
5. Which cards are great, which are dull, and what is missing?
6. Is the game fun enough to keep building on, or does something need to change first?
7. Could you win with a deck you built on purpose in a different style from last run?
