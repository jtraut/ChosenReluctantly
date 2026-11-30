# Meta-progression design (META0)

Owner: game-lead. Status: **[PROPOSED]**, written 2026-11-30, waiting on the director's D58-D60 (`docs/OPEN_ITEMS.md`). Nothing here is built. The GDD (§8, §9a) is the source of truth; this doc proposes how to fill its [OPEN] parts. Section 9 has the proposed GDD text.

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
- Shares are won from each mini-boss and the final boss.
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
| A won run in total | 70 |

- **Why tens, not ones:** bigger numbers feel like a payout and leave room to tune node costs without fractions. The scale is one data value.
- **What a typical losing run earns.** The human-preset Rogue's losses split by act 3 / 16 / 12 (BAL1-C, 31 losses of 72). On those numbers a losing run dies:
  - in act 1 about 10% of the time, earning 0;
  - in act 2 about 52% of the time, earning 10;
  - in act 3 about 39% of the time, earning 30.
  - That averages **about 17 shares per loss**.
- **Banked by the first win (§9a tries targets):**

| Player | Losses before the first win | Shares from losses | Plus the win | Total after the first win |
|---|---|---|---|---|
| Pro | 0-1 | 0-17 | 70 | 70-87 |
| Advanced | 1-2 | 17-34 | 70 | 87-104 |
| Average | 2-4 | 34-68 | 70 | 104-138 |

- So before the first win an average player has about 35-70 shares to spend. That's 3-7 small nodes, or a notable and a few small nodes (costs in §3).
- **About 1 loss in 10 earns nothing** (an act 1 death). D60 asks whether that's fine.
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
- **Full tree cost:** about 600 shares (30 smalls, 6 notables, 2 keystones).
- **Under the D58 default (C) both trees and the Benefits draw from one wallet.** A full Rogue tree plus a full Fire tree costs about 1200 shares. Every Benefits rank (§5) adds 580, for about 1780 in total. At about 43 shares per run (a mix of wins and losses), that's roughly 25 wins, or about 40 mixed runs. A player who settles on one build after 10-15 runs has its core notables. All of this is data, and META6 measures it.
- **Shares are the points (D59 = A, proposed default):** a node's cost is paid in shares directly. The alternative, B, is that shares buy passive points at a rising price. That's a second currency and a second screen, with no gain we can see.
- **Free respec, per loadout** (director, 2026-11-02): each loadout's `passive_allocation` (already reserved, version 1) holds its picks. Respec is a button, with no cost.

## 4. Who can spend what (the D58 question)

Two director texts meet here:
- §8, **non-negotiable:** "Players grow stronger in the classes and elements they play".
- 2026-11-29: "The player **allocates** shares to different upgrade paths".

**Proposed default (D58 = C): one wallet, capped by where you earned it.**
- All shares go into one account wallet. Each loadout allocates its wallet across its class tree, its element tree and the account layer (§5). Putting shares into one path means not putting them into another.
- **A tree only accepts as many shares as you've earned playing it.** A Fire Rogue run that earns 30 raises both the Rogue cap and the Fire cap by 30. Your Wizard tree stays empty until you play the Wizard.
- The account layer has no cap. It's account-wide by design.
- Why: it keeps both texts. The allocation trade-off is real, and you can't grow a class you never play.

The alternatives:
- **A, one wallet, no caps:** simplest, and closest to his 2026-11-29 wording, but you could build up the Wizard tree by playing only the Rogue.
- **B, each run's shares count in full for that run's class tree, its element tree and the account layer, all at once:** growth tracks play exactly, but there's no trade-off between paths, so "allocates" means little.

The save stores the earned amount per class and per element under every option. META1 can build that before D58 is answered.

**Loadouts have no element yet** (GDD §9: names are free text, and "the element is not enforced yet"). Every run today is Fire. Before META2 and META3, a loadout needs a versioned `element` field, and the run needs to record its element. Until then, META1 records the element as the run's element value, which is `fire` for every run today.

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

## 9. Proposed GDD text (applies after the director's answers)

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
| META2 | gameplay-dev | Tree data format, loader and validator; the Rogue tree (30 nodes) applied at run start; headless tests | After D58-D60 |
| META3 | ux, then gameplay-dev | HQ screen, tree view, allocate and respec per loadout | After META2 |
| META4 | gameplay-dev | Wizard and Fire trees (data), and new relic-rule hooks if notables need them | After META3 |
| META5 | gameplay-dev, then ux | Company Benefits and player level | After D58 |
| META6 | qa / gameplay-dev | Sim allocation policy, upgraded-account rows, input to MD1 | After META4 |

The Water tree comes with the Water element.
