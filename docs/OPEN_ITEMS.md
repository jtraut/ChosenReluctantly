# Director open items

Last updated: 2026-12-02 (TL6 tools sitting closed, nothing new to play; D58-D60 open)
**Status:** **META1 is done and tagged `playtest-2026-11-30-META1`.** Beating a boss now earns company shares (act 1 mini-boss 10, act 2 mini-boss 20, final boss 40), and they're saved between runs. The act screen and the end screens show what you earned and your wallet. Nothing spends shares yet; the screens say "Spend them at HQ. HQ is under construction." Before that (same day): MER1 (one merchant per act, always in room 9; money shows as `$`), UX1e (a clearer room-9 merchant on the map) and TL5 (tool fixes). **The passive trees wait on D58-D60 below.**

Only active items live here. Everything you've answered or acknowledged is in `docs/RESOLVED.md` (newest first). Owned by game-lead. Answer in chat with the ID, for example "D31 = A".

## How to playtest

- **Play while no agent is running, or from a separate copy** (your run closed on its own on 2026-11-20 while bot sims ran from the same folder; the cause is unknown): `git worktree add ../cr-play playtest-2026-11-30-META1`, then `godot --path ../cr-play`.
- **What to try (MER1 + UX1e):** plan your route to the room-9 merchant in act 1 and see whether arriving with about $220 feels like a payoff, or whether money feels pointless before then.
- **Shares (META1):** only a normal launch (`godot --path .` with no extra flags) earns company shares. A launch with `--class=`, `--deck=`, `--run-room=` or another debug flag earns nothing and leaves your saved profile alone.
- **Still useful when you next play:** time one full three-act run on a clock (the 15-20 minute target, GDD §9), and answer the vision check round 2 below.
- **Latest known-good build:** `git checkout playtest-2026-11-30-META1`, play, then `git checkout main`. The one before it is `playtest-2026-11-30-UX1e`, then `playtest-2026-11-30-MER1`, then `playtest-2026-11-29-BAL1`. Try the new Wizard decks with `-- --class=wizard --deck=wizard-thesis --full-deck` or `--deck=wizard-ward-battlemage`. Older tags are in `docs/RESOLVED.md`.
- **Relics:** `-- --relics=pyre_insurance+heavy_sigh` starts with relics; `-- --relic-cap=1` tries the give-one-up step.
- **Normal run:** `godot --path .` (three acts of 10 rooms on a branching map; Continue on the class pick resumes a saved run). Extras: `-- --run-seed=5`, `-- --run-room=10` (act 1 mini-boss), `-- --run-room=30` (final boss), `-- --acts=1` (the old one-act run), `-- --no-map` (straight run), `-- --class=wizard`.
- **Preset decks:** `godot --path . -- --list-decks`, then for example `-- --deck=fire-heavy-rogue --full-deck --run-room=10`.
- **Keys (since H3):** WASD move · mouse aims · left click light (also auto-fires) · right click heavy · **Space dodges** · **Q, E, F, Ctrl, R** cast Attack, Area, Utility, Movement, Recovery (hold to aim, release to cast; Q/E/F/R still work while Ctrl is held) · Shift + the same key swaps · Esc pause · F3 debug. On Windows with several keyboard layouts, Ctrl+Shift may switch layout.
- **The boss volley on its own:** `godot --path . -- --scenario=boss_volley`.
- **Test scenarios** (9999 HP): `godot --path . -- --scenario=<name>`; the list is in `data/scenarios.json`.

## Needs your decision

Next new number: D61.

The full proposal is `docs/META.md`. In short: the act 1 mini-boss pays 10 shares, the act 2 mini-boss 20 and the final boss 40, so a won run pays 70. A tree node costs 10, a build-defining one 30, and a big rule-changer 60. A full tree is about 600 shares. A full class tree, a full element tree and every Company Benefit together come to about 1780, which is roughly 25 wins or about 40 mixed runs. An average player banks about 35-70 shares before their first win. All of these numbers are data and easy to change. Tell me if any feel off.

- **D58. Who can spend shares where?** Your §8 line says players "grow stronger in the classes and elements they play". Your 2026-11-29 note says the player "allocates shares to different upgrade paths". These pull slightly apart.
  - **A.** One wallet, spend anywhere. Simplest, but playing only the Rogue could fill the Wizard's tree.
  - **B.** A run's shares count in full for that run's class tree, its element tree and the account layer, all at once. Growth follows play exactly, but there's no choosing between paths.
  - **C (my default).** One wallet you split between paths. But a tree only takes as many shares as you've earned playing it. A Fire Rogue run that earns 30 adds 30 to your wallet and raises both the Rogue and the Fire limits by 30. You choose how to split those 30 between the two trees and the account-wide layer. Your Wizard tree stays empty until you play the Wizard. It keeps both of your lines.
- **D59. Are shares the passive points themselves?**
  - **A (my default).** Yes: a node costs shares.
  - **B.** Shares buy passive points at a rising price. That's a second currency and another screen, and I don't see what it adds.
- **D60. Does anything besides bosses earn shares?** You said shares come from the mini-bosses and the final boss. That means about 1 losing run in 10 (dying in act 1) earns nothing.
  - **A (my default).** Bosses only, as you said.
  - **B.** Also a small "severance" for each elite beaten, so every run pays something.
  - **C.** Also XP that levels up separately and earns passive points (§8 lists XP as open).

## Needs your eyes

Reply with the number and a word or two. **Each item has a default. If it's still unanswered when the slice after the one that added it closes, the default applies and it moves to `docs/RESOLVED.md` (your rule, 2026-11-12).**

- **72. The share lines, next time you finish a run** (a plain `godot --path .` launch; screenshots in `docs/playtests/img/meta1/after_*`). After the act 1 mini-boss, the act screen says: "+10 shares. Head of Facilities, terminated. Their shares go back to the company employees. You are one, technically." The end screens list each boss paid, the run total, your wallet, and "Spend them at HQ. HQ is under construction." Does the tone land, and do the lines read clearly? **Default: keep as built.** Added at META1's close; it expires at the close of the next slice you can play (META2). TL6 was a tools-only sitting, so it didn't count.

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
