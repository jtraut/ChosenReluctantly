# Director open items

Last updated: 2026-12-10 (D69 added: the Battlemage sims; D65-D68 still open; latest tag `playtest-2026-12-09-UX3b`)
**Status:** **The latest tag is `playtest-2026-12-09-UX3b`.** On top of UX3's fixes (slot-cooldown wording, the give-up list's scroll, the merchant's cap note), relic and tree text now names slots one way: "Movement slot (Ctrl) cooldown -3%", not "Movement cooldown" (UX3b). Behind the scenes, the subclass engine is finished: after the act 1 and act 2 bosses a run offers a subclass pick (your D62 = C), on a real pick screen with each option's passive and a peek at 3 of its cards, then 3 of its cards to choose from. No subclass ships yet, so you won't see it until SC2's Battlemage. **New: the stat and gear design you asked for (D63) is written, `docs/STATS.md`, and needs four answers below (D65-D68).** SC2 (Battlemage) goes ahead meanwhile; the stat, gear and enemy work waits for your answers. **New: the Battlemage's content is built and its sims came back weak when played up close (D69).**

Only active items live here. Everything you've answered or acknowledged is in `docs/RESOLVED.md` (newest first). Owned by game-lead. Answer in chat with the ID, for example "D31 = A".

## How to playtest

- **Play while no agent is running, or from a separate copy** (your run closed on its own on 2026-11-20 while bot sims ran from the same folder; the cause is unknown): `git worktree add ../cr-play playtest-2026-12-09-UX3b`, then `godot --path ../cr-play`.
- **Next play (2026-12-07): spend your 91 shares.** Your win today was on an empty account (all 91 shares are still in the wallet). Buy some Rogue tree nodes or Benefits in HQ, then play the Wizard or a non-Bleed Rogue: that's the run that tells us how the upgrades feel and whether "easy" holds outside Bleed.
- **What to try (MER1 + UX1e):** plan your route to the room-9 merchant in act 1 and see whether arriving with about $220 feels like a payoff, or whether money feels pointless before then.
- **What to try (META5): Company Benefits.** In HQ, open the third tab and buy a few ranks. They apply to every class. Tell me whether they feel worth it next to tree nodes; five ranks of Performance bonus (+15% damage) may outshine a tree.
- **What to try (META3-META4): HQ and the trees.** Play a normal run, then press "HQ: spend your shares" on the end screen and buy nodes in the class tree and the Fire tree. Your next run from that loadout gets them. Try a Wizard too: Thesis + Kindling is a good first build. All tree numbers are tuned only after you've played with them, so tell me what felt weak or harsh. Two we already suspect are strong: Charge has no cap (a full Thesis Defense can hit about 267), and the Spontaneous Combustion keystone with a Burn relic melts packs. To try it without earning first: `powershell -File tools\seed_hq_scratch.ps1` (400 shares on a test profile; your real save is untouched).
- **Shares (META1):** only a normal launch (`godot --path .` with no extra flags) earns company shares. A launch with `--class=`, `--deck=`, `--run-room=` or another debug flag earns nothing and leaves your saved profile alone.
- **Still useful when you next play:** time one full three-act run on a clock (the 15-20 minute target, GDD §9), and answer the vision check round 2 below.
- **Latest known-good build:** `git checkout playtest-2026-12-09-UX3b`, play, then `git checkout main`. The one before it is `playtest-2026-12-09-UX3`, then `playtest-2026-12-07-UX2`, then `playtest-2026-12-04-META5`, then `playtest-2026-12-04-META4`, then `playtest-2026-12-03-META3c`, then `playtest-2026-12-03-META3`, then `playtest-2026-12-02-META2b`, then `playtest-2026-12-02-META1b`, then `playtest-2026-11-30-META1`, then `playtest-2026-11-30-UX1e`, then `playtest-2026-11-30-MER1`, then `playtest-2026-11-29-BAL1`. Try the new Wizard decks with `-- --class=wizard --deck=wizard-thesis --full-deck` or `--deck=wizard-ward-battlemage`. Older tags are in `docs/RESOLVED.md`.
- **Relics:** `-- --relics=pyre_insurance+heavy_sigh` starts with relics; `-- --relic-cap=1` tries the give-one-up step.
- **Normal run:** `godot --path .` (three acts of 10 rooms on a branching map; Continue on the class pick resumes a saved run). Extras: `-- --run-seed=5`, `-- --run-room=10` (act 1 mini-boss), `-- --run-room=30` (final boss), `-- --acts=1` (the old one-act run), `-- --no-map` (straight run), `-- --class=wizard`.
- **Preset decks:** `godot --path . -- --list-decks`, then for example `-- --deck=fire-heavy-rogue --full-deck --run-room=10`.
- **Keys (since H3):** WASD move · mouse aims · left click light (also auto-fires) · right click heavy · **Space dodges** · **Q, E, F, Ctrl, R** cast Attack, Area, Utility, Movement, Recovery (hold to aim, release to cast; Q/E/F/R still work while Ctrl is held) · Shift + the same key swaps · Esc pause · F3 debug. On Windows with several keyboard layouts, Ctrl+Shift may switch layout.
- **The boss volley on its own:** `godot --path . -- --scenario=boss_volley`.
- **Test scenarios** (9999 HP): `godot --path . -- --scenario=<name>`; the list is in `data/scenarios.json`.

## Needs your decision

Next new number: D70.

- **D69. The Battlemage makes the Wizard much weaker in the bot sims** (`docs/reviews/2026-12-10-sc2c2-sim.md`). When the bot takes Battlemage and closes in, as the subclass intends, the human-like Wizard bot wins 5 of 72 runs (target 20-40) and the strong bot 43 of 72 (target 60+). The same bots kiting with the same subclass win 39 and 62. Most losses come early in act 2, right after the pick. Your rule is that a tripped gate isn't tuned until you decide. **qa's check (`docs/reviews/2026-12-10-sc2c2-qa.md`): it's mostly the bot.** The bot takes the subclass but hardly drafts its cards (Battlemage cards and the ward deal only 2-5% of its damage), and up close it walks to 2 m and never backs off a pack. So it measures an ordinary ranged Wizard deck standing too close, not a Battlemage build. Even so, the no-mistakes bot still drops from 62 to 43, so the subclass doesn't yet pay for the risk of closing in under this bot. I counted the close-in rows as the target rows, since closing in is the subclass's point; say so if you'd rather judge the kiting rows.
  - **A (recommended): play it first.** After SC2d, I tag a build. You play a Wizard, take Battlemage after the act 1 boss and fight up close. SC2e then teaches the bot to draft Battlemage cards, re-runs the sims, and tunes from your feel plus those numbers.
  - B: tune now, without your play. SC2e teaches the bot to draft Battlemage cards, re-runs the sims, then buffs the Battlemage (Hazard pay, range, ward) until the close-in rows are back inside the targets.
  - C: leave it. The Battlemage is a risky pick and the targets apply to the kiting rows only.

**The stat and gear design (`docs/STATS.md`, about a 10-minute read).** Short version: crit chance and crit damage join the sheet (from trees, gear, relics and the Assassin, not from Company Benefits); a character sheet on HQ and the pause screen; three gear slots (Weapon, Outfit, Accessory) with common/rare/legendary items, where legendaries change how a card or slot behaves; and enemy and hit-feel work for the gaps you named. Reply "STATS ok" (with any changes) to approve it. Nothing in it is built before that, except SC2. **One ordering call inside it:** the fix for "it felt easy" (MD1) now comes after the new enemies and hit-feel work, so the new enemies don't undo the difficulty tuning. That's later than planned. Say if you want MD1 sooner.

- **D65. What does "pace and density" mean to you?** Your GDD rule says "fewer, more impactful enemies".
  - **A (recommended): faster fights.** Shorter rooms, enemies that attack sooner and die a bit faster, about the same number of them. Keeps your rule.
  - B: more bodies. Bigger waves with weak fodder among the dangerous enemies. This changes your rule.
  - C: a bit of both. A, plus one "dies in one hit" fodder enemy in a few rooms.
- **D66. Dodge as a stat.**
  - **A (recommended): no random evade.** "Dodge" stats make your roll better: a faster recharge, and charges (still 0-4) from trees and gear. Getting hit always means you missed a dodge.
  - B: a random evade chance (up to 20%) that ignores a hit, like PoE or Grim Dawn. Telegraphs and dodging matter less.
  - C: both, with evade capped at 10%.
- **D67. Where gear comes from.**
  - **A (recommended): drops in runs, equipped at HQ.** Each act boss drops an item and elites sometimes do. You keep it whether you win or lose, and equip it between runs per loadout. A run's power stays your deck, relics and subclass.
  - B: bought at HQ with shares. Simpler, but HQ becomes more of a shop.
  - C: found and equipped mid-run, then kept. The most ARPG-like, but it adds a mid-run menu and stacks gear on top of the run.
- **D68. The Assassin's passive** (your ambush mark from D64 ships with it either way).
  - A: +30% damage to an enemy with no other enemy near it.
  - **B (recommended): crits.** +15% crit chance, and crits deal 200% instead of 150%, on card hits. That's the GDD's first idea. It makes crit gear and crit tree nodes a real Assassin build.
  - C: +25% crit chance against isolated enemies only.

## Needs your eyes

Reply with the number and a word or two. **Each item has a default. If it's still unanswered when the slice after the one that added it closes, the default applies and it moves to `docs/RESOLVED.md` (your rule, 2026-11-12).**

Nothing right now. (76, one name per slot, expired with its default kept: written relic and tree text says "Area slot (E)"; the slot names "Attack: Single" / "Attack: AoE" stay on cards and deck messages. Say "rename" any time to change those too.)

Next new number: 77.

## Waiting for a later slice

- **When the first subclass ships (SC2-SC4): should rejecting the pick-time card offer cost a reject?** Right after a subclass pick you're offered up to 3 of its cards. As built, rejecting them spends one of the run's 3 rejects, like any reward, and it comes right after the boss's own card offer. Default: keep it. You'll see it first when SC2's Battlemage ships; tell me then if it stings.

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
