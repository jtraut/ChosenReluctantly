# Meta-progression design (META0)

Owner: game-lead. Status: written 2026-11-30 as **[PROPOSED]**; **D58 = A, D59 = A, D60 = B answered 2026-12-02**, plus the director's trade-off rule (§3a), all applied to GDD §8. META1 (shares earned and saved) is built. The numbers here are still [PROPOSED] defaults in data. The GDD (§8, §9a) is the source of truth.

## 1. Scope

**In:**
- company shares (how they're earned and saved);
- the passive trees (one per class, one per element);
- the account-wide power layer (GDD §8, §9a);
- a minimal between-run screen;
- the account save;
- the build slices.

**Out (owned elsewhere or later):**
- **Equipment and loot (§8):** deferred to after the trees are playable. It is scheduled later, not forgotten.
- **Difficulty tiers, endless mode, and the player-level scaling formula:** these belong to MD0 (ROADMAP "Modes and difficulty"). This doc defines the *player level* number MD0 will scale from (§5) and the account save it will extend (§6). MD0 doesn't redo either.
- **Subclasses (§6):** they get their own design pass. A subclass's "unique passive" is not a tree node.

**Fixed by the director already:**
- Shares, not run money, buy between-run upgrades (§4a, D57 = D).
- Shares are won from each mini-boss and the final boss, and a small severance from each elite (D60 = B).
- One wallet, spend anywhere (D58 = A). Shares are the node costs (D59 = A).
- Trees force trade-offs: a spend cap per tree (about 50-75% of it) and exclusive splits (director, 2026-12-02; §3a).
- The player allocates shares to upgrade paths: the class and element trees and the account layer.
- Passive allocations belong to loadouts.
- Respec is free.
- The trees are Path of Exile-style and "the main source of excitement between runs" (non-negotiable).
- A first win takes an average player about 3-5 tries (§9a).

## 2. Earning shares

A terminated executive's shares are "redistributed back to the company employees" (director, 2026-11-29).

| Boss | Shares [PROPOSED default, data] |
|---|---|
| Act 1 mini-boss | 10 |
| Act 2 mini-boss | 20 |
| Final boss (act 3) | 40 |
| Each elite beaten (severance, D60 = B) | 3 [PROPOSED, flat in every act] |
| A won run in total | 70 from bosses, plus about 13 from about 4-5 elites: **about 83** |

- **Why tens, not ones:** bigger numbers feel like a payout and leave room to tune node costs without fractions. The scale is one data value.
- **Severance (D60 = B, 2026-12-02):** 3 shares per elite, flat, as data (`shares_per_elite`). A typical path fights about 1-2 elites per act (MAP.md §4.5). Elites are banked at the kill with a paid marker, like bosses. Kills counted before severance existed (META1's `elites_defeated`) are not back-paid.
- **What a typical losing run earns.** The human-preset Rogue's losses split by act 3 / 16 / 12 (BAL1-C, 31 losses of 72). On those numbers a losing run dies:
  - in act 1 about 10% of the time, earning about 2 (an elite, if one was beaten);
  - in act 2 about 52% of the time, earning about 17 (10 plus 2-3 elites);
  - in act 3 about 39% of the time, earning about 41 (30 plus about 4 elites).
  - That averages **about 25 shares per loss** (17 before severance).
- **Banked by the first win (§9a tries targets):**

| Player | Losses before the first win | Shares from losses | Plus the win | Total after the first win |
|---|---|---|---|---|
| Pro | 0-1 | 0-25 | 83 | 83-108 |
| Advanced | 1-2 | 25-50 | 83 | 108-133 |
| Average | 2-4 | 50-100 | 83 | 133-183 |

- So before the first win an average player has about 50-100 shares to spend. That's 5-10 small nodes, or a notable and a few small nodes (costs in §3).
- An act 1 death that beat no elite still earns nothing. With severance that's now well under 1 loss in 10.
- Every value above is a sim estimate from bot data, not a human measurement. META6 measures it.

## 3. The passive trees

- **One tree per class and one per element** (Rogue, Wizard, Fire, Water). Each has **30-40 nodes** for the slice (GDD §8 [PROPOSED], §10). The format is data, so a tree can grow.
- **Node kinds** (costs are [PROPOSED] defaults, data):

| Kind | Cost | What it does | How it's built |
|---|---|---|---|
| Small | 10 | One stat step, e.g. +4% damage, +1 max HP, -3% Attack cooldown, +2% move speed | A `StatModifiers` entry on stats that exist today (`damage_mult`, `max_hp`, `move_speed`, `armor`, `slot_cooldown.<slot>`) |
| Notable | 30 | A build hook tied to an archetype in BUILD_DEPTH §5 (Bleed Rogue, Burn, Thesis, Ward Battlemage), e.g. "Bleed ticks 15% faster" | **The relic rule format** (BUILD_DEPTH §4.2). A notable is a permanent relic without a relic slot. No new effect code unless a notable needs a new hook |
| Keystone (1-2 per tree) | 60 | A rule change with a cost, e.g. "Your Heavy has no cooldown meter but deals 30% less" | The relic rule format |

- **Shape:** a start node, then 3-4 branches, one per archetype, with smalls leading to a notable. One keystone sits at the far end. You can only buy a node next to one you own (the Path of Exile rule).
- **Full tree cost:** about 600 shares (30 smalls, 6 notables, 2 keystones). **A loadout can spend only 60% of it, about 360** (§3a).
- **Pacing under D58 = A and the cap.** A loadout's class tree and element tree take at most about 720 together. Every Benefits rank (§5) adds 580, so a fully built loadout costs about 1300. At about 54 shares per run (half wins at about 83, half losses at about 25), that's about 24 mixed runs. It was about 40 under the old no-cap estimate. A player who settles on one build after 10-15 runs has its core notables. If maxing out comes too fast, raise node costs or grow the trees, not the cap. All of this is data, and META6 measures it.
- **Shares are the points (D59 = A, director 2026-12-02):** a node's cost is paid in shares directly. No second currency.
- **Free respec, per loadout** (director, 2026-11-02): each loadout's `passive_allocation` (already reserved, version 1) holds its picks. Respec is a button, with no cost.

## 3a. Trade-offs inside a tree (director, 2026-12-02)

The director: "I like when build crafting requires tradeoff decisions though, so for example each passive tree only allows up to a certain amount of shares spent on it, maybe totaling to about 50-75% of the tree, or you have destinct one or the other node splits (or even 1 of several), and the paths diverge based on selections."

The format supports both. Defaults [PROPOSED], all data:
- **Spend cap:** each tree has `spend_cap_pct` (default 60, the validator accepts 50-75). A loadout can spend at most that % of the tree's full cost on it. It's a % so it scales when a tree grows. The validator also checks that the cap really is below the full cost, so no tree can be completed.
- **Exclusive groups:** a node may belong to a `choice_group`. Only one node per group can be owned. Default shape: every branch fork is a choose-one group of 2-3, and the tree's keystones form one group, so a build takes one keystone. Nodes past an unpicked fork node stay out of reach unless another owned path connects to them, so the paths diverge.
- **Adjacency still holds:** you buy a node only next to one you own. A node in a lost group is greyed out, not hidden, so the player sees what the choice cost.
- **Respec is free and per loadout,** so a choice binds that loadout's build, not the account. A second loadout can take the other side.

## 4. Who can spend what (D58 = A, 2026-12-02)

**One wallet, spend anywhere.**
- Every share goes into one account wallet (`shares_wallet`). Any class or element tree can take it. Playing only the Rogue can grow the Wizard tree.
- **Company Benefits (§5) really spend from the wallet.** They are global and respeccable for free.
- **Each loadout allocates against what's left.** A loadout's budget is the wallet minus what the Benefits hold. It spends that on its class tree and its element tree, each up to its cap (§3a). Loadouts don't compete with each other: each one is a free-respec plan against the same budget. That follows "passive allocations belong to loadouts" and "respec is free" (GDD §8).
- The save still keeps the earned amount per class and per element (META1). Nothing spends by it now. Later unlocks or stats can use it.

The rejected options were B (each run's shares count in full for its class, its element and the account at once) and C (a tree takes only as many shares as were earned playing it). The director chose A and added the trade-off rule (§3a), so the build choices come from inside the trees.

**Loadouts have no element yet** (GDD §9: names are free text, and "the element is not enforced yet"). Every run today is Fire. Before META3, a loadout needs a versioned `element` field, and the run needs to record its element. Until then, META1 records the element as the run's element value, which is `fire` for every run today.

## 4b. The D58 question as asked (answered: A, kept for the record)

Two director texts meet here:
- §8, **non-negotiable:** "Players grow stronger in the classes and elements they play".
- 2026-11-29: "The player **allocates** shares to different upgrade paths".

**The proposed default was C: one wallet, capped by where you earned it.**
- All shares go into one account wallet. Each loadout allocates its wallet across its class tree, its element tree and the account layer (§5). Putting shares into one path means not putting them into another.
- **A tree only accepts as many shares as you've earned playing it.** A Fire Rogue run that earns 30 raises both the Rogue cap and the Fire cap by 30. Your Wizard tree stays empty until you play the Wizard.
- The account layer has no cap. It's account-wide by design.
- Why: it keeps both texts. The allocation trade-off is real, and you can't grow a class you never play.

The alternatives:
- **A, one wallet, no caps:** simplest, and closest to his 2026-11-29 wording, but you could build up the Wizard tree by playing only the Rogue.
- **B, each run's shares count in full for that run's class tree, its element tree and the account layer, all at once:** growth tracks play exactly, but there's no trade-off between paths, so "allocates" means little.

The save stores the earned amount per class and per element under every option. META1 can build that before D58 is answered.

## 5. The account-wide layer ("Company Benefits")

- **A short list of global stats bought with shares from the same wallet**, each with a few ranks. It applies to every class and loadout (§8, §9a). Proposed (data):

| Benefit | Per rank | Ranks | Rank costs |
|---|---|---|---|
| Health plan | +2 max HP | 5 | 20 / 30 / 40 / 50 / 60 |
| Performance bonus | +3% damage | 5 | same |
| Flexible hours | +2% move speed | 3 | 20 / 30 / 40 |
| Ergonomic chair | -2% all slot cooldowns | 3 | 20 / 30 / 40 |

- **No starting money and no relic perks.** Those would move the MER1 money and relic bands, which today hold on an empty account.
- The layer is **global, not per loadout**. That's why it lives outside `passive_allocation`. It is also respeccable for free.
- **Player level** = 1 + floor(total shares ever earned / 50). It's a display number and the input MD0 scales from. MD0 owns the formula that uses it.

## 6. The account save and test isolation

- **`user://profile.json` goes to version 2.** It keeps `runs_finished`, and adds:
  - `shares_wallet`;
  - `shares_earned` (total, per class and per element);
  - `benefit_ranks`;
  - `bosses_defeated` (counts, for later unlocks).
  - A version 1 file migrates with zero shares and keeps the old file as `.bak`, as today.
- **Hard rule: sims, scenarios, debug launches, headless runs and tests never read or write the real account.** `PlayerProfile.in_memory()` already gates this for `runs_finished`, and shares use the same gate. Every SIM gate (MAP.md §11.4 floors, the relic bands) and all four hashes stay defined on an empty account. A test proves that a sim with a populated profile on disk gives the same hashes. A leak would silently move every baseline.
- **What earns.** Shares are banked at the boss kill, not at run end, and only once per run and boss. A save and resume can't pay twice, and a crash doesn't lose them. Only launches allowed to write the real profile earn: the same `LoadoutSession` gate as `runs_finished`. A launch with any debug flag (`--class=`, `--deck=`, `--run-room=`, scenarios, sims) earns nothing, so `--run-room=30` can't hand out 40 for free.
- **The raw counts are saved too:** bosses beaten per tier, and elites beaten, per class and element. If the share values or D60 change, shares can be worked out again from those counts.
- Trees and benefits apply when a run starts. Each run reads them once into its stats, so a saved run keeps the power it started with.

## 7. The between-run screen

The game-over and victory screens add "Shares earned: N", a share line per boss, and the wallet total. From there the player goes to an **HQ screen**: the wallet, Company Benefits, and the class and element trees for the chosen loadout, then on to the start screen. It's minimal and data-driven, and the ux-designer lays it out. Pan and zoom on the tree only if 40 nodes don't fit on screen.

## 8. Dependencies and risks

- **Upgrades force a harder base campaign.** §9a wants a pro to be able to win run 1 with no upgrades, and an average player to win in 3-5 tries. Today the off bot wins 61-63 of 72 runs on an empty account. Adding power means the base must get harder, and that calibration is **MD1's job** (tiers and the hard campaign), measured by META6. This doc doesn't retune anything.
- **The sim needs an allocation policy** (META6) to measure an upgraded account: a fixed "average player after N runs" allocation per class.
- **Notables reuse relic rules,** so a notable that copies a relic stacks with that relic. The validator rejects a notable that copies a relic's rule exactly, so a run can't get it twice.
- **Notables are not relics.** They must not count toward the 20-relic cap, the act summary's "relics: N", any relic-count trigger, or the sim's relic medians. The `safe` median already sits on its band's lower edge, so a leak would quietly trip a gate. This is a must-hold for META2.

## 9. GDD text (applied 2026-12-02 in a reworded form: GDD §8 and §14 are the current text)

- **§8, the [OPEN] bullet on shares** becomes:
  - Shares per boss: 10 / 20 / 40, as data.
  - Shares are the passive points themselves (D59).
  - Who can spend what follows D58.
  - Node costs are 10 / 30 / 60, with trees of 30-40 nodes in data.
- **§8 XP [OPEN]:** follows D60.
- **§8 account layer "mechanism is [OPEN]":** Company Benefits, global stat ranks bought with shares. Player level = 1 + floor(shares earned / 50).
- **§14 item 6** (passive point currency and pacing) is resolved by §8 and `docs/META.md`.
- **§14 item 13:** remove "between-run points" from the open list. XP follows D60.

## 10. Build slices (ROADMAP gets the briefs as each one comes up)

| Slice | Who | What | Gate |
|---|---|---|---|
| META1 | gameplay-dev, then ux | Profile v2, shares earned at each boss (tagged by class and element), the end-screen share lines, sim isolation and its test | `safe to chain`: doesn't depend on D58-D60 and tunes nothing |
| META1b | gameplay-dev, then ux | Elite severance (3 shares per elite, banked at the kill), its end-screen line, and `meta1_test`'s scratch profile | `safe to chain` |
| META2 | gameplay-dev | Tree data format (spend cap, choice groups), loader and validator; the Rogue tree (30 nodes) applied at run start; headless tests | `safe to chain`, after META1b |
| META3 | ux, then gameplay-dev | HQ screen, tree view, allocate and respec per loadout | After META2 |
| META4 | gameplay-dev | Wizard and Fire trees (data), and new relic-rule hooks if notables need them | After META3 |
| META5 | gameplay-dev, then ux | Company Benefits and player level | After META3 |
| META6 | qa / gameplay-dev | Sim allocation policy, upgraded-account rows, input to MD1 | After META4 |

The Water tree comes with the Water element.
