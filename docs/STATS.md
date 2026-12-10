# Character stats, gear and combat gaps (STAT0)

Owner: game-lead. Status: written 2026-12-09 as **[PROPOSED]**. Nothing here is decided or built until the director answers D65-D68 and approves the doc (GDD §8, D63 = A). GDD §8 and §14 item 15 change only after his answers. The GDD stays the source of truth.

## 1. Scope

**In:**
- the stat sheet: which stats exist, their caps, and how the player sees them;
- dodge, against GDD §1's density principle and §3's dodge rules;
- stat sources (trees, Company Benefits, gear, relics, subclasses), so nothing stacks past its cap;
- gear's shape (GDD §8, the Tower of Babel model);
- the Assassin's passive, and how D64's ambush mark reads next to crits;
- the combat gaps the director named: hit weight and impact, enemy variety and behaviour, and pace and density;
- the effect on the sims and MD1;
- the build slices.

**Out:** art (dormant; the director's "art will help" note schedules nothing), difficulty tiers and endless mode (MD0), and new elements (Water).

**Fixed by the director already:**
- A PoE / Diablo / Grim Dawn style character sheet, tuned through gear and tree nodes between runs (D63 = A).
- §1 pillars, in order: deep theorycrafting, no two runs alike, the ARPG and deck-builder blend.
- §1 density: "fewer, more impactful enemies", with telegraphed attacks, readable danger and dodge skill.
- §3 dodge:
  - charges are hard-limited to 0-4;
  - level-up boosts never change charges;
  - the roll is a modest escape (about 5 m), and survival moves come from Movement cards;
  - the roll doesn't pass through enemies.
- §3 and §4a: cards are the heart of the game, and a no-card run must not be easy.
- §7: armour and resistance give comparable mitigation (parity); hyperbolic armour with K = 50 and a 50% cap.
- §8: equipment can modify slot cooldowns and card behaviour. One share wallet. Free respec.

## 2. What exists today (code check, 2026-12-09)

- **One modifier system** (`src/core/StatModifiers.gd`): additive and multiplicative stacks keyed by stat name. Trees, relics, Benefits and buffs all push into it.
- **Stats data already uses:**
  - `damage_mult`, `attack_damage_mult.light/heavy`, `attack_interval.light`, `attack_cooldown.heavy`;
  - `slot_cooldown.<slot>` for all five slots;
  - `max_hp`, `armor`, `move_speed`;
  - per status: `status_max_stacks.*`, `status_tick_rate.*`, `status_damage_mult.*`, and `card_damage_mult_vs_status.*`;
  - zone stats, plus a few run hooks (rerolls, the Dig).
- **Player armour** works through the same formula as enemy armour (GDD §7 item 9). **Every enemy and boss attack is `physical` today**, so a player elemental resistance would have nothing to resist.
- **Dodge** (`data/player.json`, `characters.json`):
  - charges per class (Rogue 2, Wizard 1; limits 0-4) and a 1.2 s recharge per charge;
  - a 0.25 s roll at speed 20 (5 m);
  - **invulnerable for the whole roll** (`start_forced_move(..., true)`).
- **Not built:** crits, evade, a damage-taken multiplier, a money multiplier, gear of any kind, and a stat screen. (HQ's "Your build" lists the tree and Benefit modifiers, not final numbers.)
- **Combat RNG:** the Player owns its own seeded RNGs (`status_rng`, `card_rng`). Run streams key off `RunState.stream_index()`.
- **Juice:**
  - basic attacks and boss moves carry hit-stop, shake and knockback in data (`attacks.json`, `bosses.json`);
  - card effects carry `knockback_strength` only, with no per-card hit-stop or shake.
- **Enemies:**
  - 3 normals (Melee Chaser, Ranged Shooter, Fire-Resistant Golem), 2 elites (Brute, Duelist) and 1 boss (Guardian);
  - normals run on one generic, data-driven `Enemy.gd`;
  - the boss runs a move engine whose move kinds (`cone`, `aoe`, `volley`, `charge`) are data;
  - waves hold "about 6 to 15 at once".

## 3. The stat sheet [PROPOSED]

One new data file, `data/stats.json`, lists every player stat with its base, its floor or cap, and its display name. **Caps are applied in one place, when the final value is read**, so no mix of sources can pass them. Values are data defaults.

| Group | Stat (key) | Base | Cap or floor | New? |
|---|---|---|---|---|
| Offence | Damage (`damage_mult`) | 0% | none (watched by the sims) | exists |
| Offence | **Crit chance** (`crit_chance`) | **0%** | **69%** (director, 2026-12-09) | new |
| Offence | **Crit damage** (`crit_mult`) | 150% | **420%** (director, 2026-12-09) | new |
| Offence | Light / heavy attack damage | 0% | none | exists |
| Offence | Status damage, stacks, tick rate (per status) | per status | the existing status caps | exists |
| Offence | Armour penetration (`armor_penetration`) | 0 | floored at the target's 0 | plumbing exists |
| Speed | Slot cooldowns (per slot and "all") | 0% | each slot's existing minimum cooldown | exists |
| Speed | Light attack rate, heavy cooldown | class data | existing limits | exists |
| Speed | Move speed (`move_speed`) | class data | +40% | exists; cap new |
| Defence | Max HP (`max_hp`) | class data | none | exists |
| Defence | Armour (`armor`) | 0 | 50% reduction (50 armour at K = 50) | exists |
| Defence | **Damage taken** (`damage_taken_mult`) | 0% | -40% | new (Battlemage's Hazard pay) |
| Defence | Dodge charges | class data | 0-4 (GDD §3) | exists |
| Defence | **Dodge recharge** (`dodge_cooldown`) | 1.2 s | floor 0.6 s | new key |
| Utility | **Money found** (`money_mult`) | 0% | +50% | new (Thief) |

**Crit caps [DIRECTOR DECISION, 2026-12-09]:** crit chance caps at **69%** and crit damage at **420%**, "a little easter egg for anyone that pushes their build(s) to the limits". They replace the proposed 60% / 300%. The caps are data, and the character sheet shows them with "(cap)" like any other.

**Crit rules:**
1. **A crit multiplies the hit by `crit_mult`.** It's rolled once per hit, after the damage rules and before armour or resistance. Elemental and non-elemental hits crit the same way (§7 parity).
2. **Generic crit applies to card hits only.** Light and heavy attacks crit only through attack-specific stats (`crit_chance.light`, `crit_chance.heavy`), so a Benefit or a gear roll can't feed the no-card path (§3, §4a).
3. **Status ticks don't crit** (Bleed, Burn). DoT builds scale through their own status stats, which keeps the two build styles apart.
4. **No draw at 0%.** The crit roll uses its own Player RNG (`crit_rng`, seeded like `status_rng`) and **draws nothing when the chance is 0**, so every hash holds until content gives crit.
5. **Base crit is 0% for every class.** PoE's 5% base would move every SIM row and hash for a stat nothing builds into yet.
6. **Crit damage adds in points:** +50% crit damage takes `crit_mult` from 150% to 200%, not x1.5.
7. **A crit reads:** a bigger, yellow damage number with a "!" and a short extra hit-stop (§7.1). It never uses colour alone.

**No player elemental resistance** until an enemy deals elemental damage. Every enemy attack is physical today, so it would be a dead stat.

**How the player sees it:**
- **The character sheet**, a tab beside HQ's "Your build", shows the final numbers for the selected loadout: base plus tree, Benefits and gear. A capped stat shows "(cap)". Only stats that differ from base show by default, with "Show all".
- **In a run**, the pause screen shows the same sheet live, with relics, the subclass passive and buffs.
- Both read one `StatSheet` helper, so the two screens and the sims can't disagree.

## 4. Dodge: evade chance or better rolls (D66)

| Option | What it is | For | Against |
|---|---|---|---|
| **A (recommended)** | **No evade stat.** "Dodge" stats improve the roll: **recharge** (`dodge_cooldown`, floor 0.6 s) and **charges** (0-4, trees and gear only). | Rewards the skill §1 asks for ("dodge skill over chaotic hordes"); readable; nothing random about getting hit. | Less like the PoE / Grim Dawn sheet he named. |
| B | A random **evade %**: a chance to ignore a hit (cap 20%). | Familiar from those games. | Telegraphs and dodge skill matter less; a hit you read and failed to dodge sometimes doesn't count. That works against §1's "readable danger". |
| C | Both: roll stats, plus a small evade cap (10%). | Some of each. | B's problem, only smaller; two stats to balance. |

Under A:
- **Distance and i-frames are not stats.** §3 keeps the roll modest, survival comes from Movement cards, and the roll is already invulnerable throughout.
- **Company Benefits never touch charges** (§3's level-up rule). Trees may already trade charges (§3).
- **Gear may add or remove a charge only on a legendary's unique line**, and the 0-4 limit still holds.

## 5. Where each stat comes from [PROPOSED]

| Stat | Trees | Benefits | Gear | Relics | Subclass |
|---|---|---|---|---|---|
| Damage | yes | yes (exists) | weapon | yes | - |
| Crit chance / damage | yes (class trees) | **no** | weapon, accessory | yes | Assassin (D68) |
| Attack crit (light/heavy) | yes | no | weapon | yes | - |
| Slot cooldowns | yes | yes (exists) | accessory | yes | Thief (Utility) |
| Move speed | yes | yes (exists) | outfit | yes | - |
| Max HP | yes | yes (exists) | outfit | yes | - |
| Armour | yes | no | outfit | yes | - |
| Damage taken | no | no | no | no | Battlemage only |
| Dodge recharge | yes | no | outfit | yes | - |
| Dodge charges | yes (trade-offs) | **never** (§3) | legendary line only | no | - |
| Money found | no | no | accessory | yes | Thief |
| Status stats | element trees | no | legendary lines | yes | Fire subclasses |

Rules:
- **Benefits stay broad and capped by rank.** No crit, armour or dodge, so the account layer can't flatten class identity.
- **Damage taken is subclass-only.** It's the strongest defensive stat (it multiplies with armour), so it stays rare.
- **Gear can't hold everything.** Each slot has its own affix list (§6), so no single item stacks offence and defence.

## 6. Gear's shape (D67) [PROPOSED]

**Three slots**, named plainly now and renamed in a later story pass:
- **Weapon:** damage, crit, attack stats;
- **Outfit:** max HP, armour, move speed, dodge recharge;
- **Accessory:** slot cooldowns, crit, money found.

**Rarity, as cards use it:**
- **Common:** 1 affix.
- **Rare:** 2 affixes.
- **Legendary:** 2 affixes plus **1 fixed unique line.** Uniques are hand-written in data, like relics, through the same `modifiers` / `triggers` format. That's how gear "modifies card behaviour" (GDD §8), for example "Movement cards leave a Burn zone" or "Recovery cooldown -20%, its heals 25% smaller". About 6 uniques to start.

**Affixes:**
- `data/gear/affixes.json` lists, per slot, the stat, its type and its value range by tier.
- An item's tier is the act it dropped in (1-3), so act 3 items roll higher.
- No two affixes on one item share a stat.

**Where it drops (D67), as recommended:**
- **In a run:** each act boss drops 1 item, with rarity weighted up by act, and each elite has a 25% chance.
- **It shows** on the boss reward rows and the end screen.
- **It's kept whether the run is won or lost,** and **equipped between runs at HQ,** never mid-run. A run's power stays the deck, relics and subclass.
- **Debug launches drop nothing into the profile** (the META1 rule), and tests use the scratch profile.

**Stash and loadouts:**
- Gear is **classless**, in the spirit of one wallet.
- **Equipped per loadout**, beside its `passive_allocation`, so each loadout keeps its own set.
- The stash holds **40 items**. A drop beyond that is shredded with a line on the end screen.
- The player discards items in HQ. **No salvage**, so the share economy doesn't move.

**Save format:**
- `profile.json` gets a version bump:
  - `gear: { next_uid, stash: [ { uid, slot, rarity, tier, affixes: [ { stat, type, value } ], unique: id or null } ] }`;
  - each loadout gets `gear: { weapon: uid, outfit: uid, accessory: uid }`.
- Older saves load with an empty stash.
- The loader drops an unknown stat with a warning, as tree data does.

**RNG:** drop and affix rolls use a new stream (the run seed and `stream_index()`, with its own salt), so no existing stream moves.

**Power budget (the gear gate):**
- A full set of three act-2 rares on an otherwise empty account (a "geared" preset) **may not beat the META6 `early` account's human rows** (Rogue 34, Wizard 30 of 36 today), measured the same way (36 runs, `-Route first`, seeds 1/13/25).
- That keeps a decent gear set about as strong as an early tree spend, not on top of it.
- The `mid` and off rows can't serve as the gate: they already sit at or near 36/36.

Options for D67:
- **A (recommended):** drops in a run, kept win or lose, equipped at HQ.
- B: bought at HQ with shares. That's simpler, but it's a shop again, and META5 smoke already said HQ reads like one.
- C: found and equipped mid-run, then kept. It's the most ARPG-like, but it adds a mid-run menu and puts gear power on top of the run's tuning.

## 7. Subclasses: the Assassin's passive (D68)

D64 = A already gives the Assassin its kit: a Movement-card dash marks the enemies it passes through, and they take extra damage for a few seconds (one card and one relic in SC3). The passive must work for a player who never finds that card or relic.

| Option | Passive | For | Against |
|---|---|---|---|
| A | +30% damage to an isolated enemy (no other enemy within 4 m), as BUILD_DEPTH §15.3 sketched | No crit dependency; cheap. | Unused by the new crit stat; "isolated" is rare in a pack. |
| **B (recommended)** | **+15% crit chance and +50 points of crit damage (150% -> 200%) on card hits** | GDD §6's first version; makes the crit stat a build path; works on every target and with any gear; no bot cost. | Adds variance to a burst kit (by design). |
| C | +25% crit chance against isolated enemies | Keeps the identity. | Both A's and B's downsides at once. |

**How the mark reads beside crits (under B):**
- The mark is a debuff icon over the enemy plus a tinted outline: "takes +X% damage".
- A crit is a separate yellow "!" number.
- The two multiply. The mark's bonus applies before the crit roll and is shown on the enemy, not on the number.

**Other subclasses touch stats only as §5 says:**
- Battlemage's Hazard pay uses `damage_taken_mult`.
- Thief uses `money_mult` and Utility cooldowns.
- Destruction and Phoenix use no new stat.

## 8. Combat gaps (the director's answer to D63)

### 8.1 Hit weight and impact (`safe to chain`; he has played this combat)
- **The gap:** cards, the heart of the game, have no hit-stop or shake of their own. Only basic attacks and boss moves do.
- **FEEL1:**
  - an `impact` tier on each damaging card effect (light / medium / heavy, data) that sets hit-stop, shake and knockback from one table in `data/vfx.json`;
  - an enemy hit flash and a short stagger on heavy-tier hits;
  - a kill "pop" (a brief scale and particle burst);
  - the crit style from §3.
- **Hashes:** knockback moves positions, so the 30 s and 90 s wave hashes and the SIM rows move. qa reports the new values and that the rows hold their bands.

### 8.2 Enemy variety and behaviour
- **The gap:** 3 normal enemies, and 2 of them are a chaser and a shooter.
- **Cheapest path:** let normal enemies use the boss's data-driven move kinds (`cone`, `aoe`, `volley`, `charge`). Each new enemy is then mostly data, not a script.
- **ENM1:**
  - move kinds for normal enemies;
  - 2 archetypes: a **Lunger** (a telegraphed charge) and a **Volatile** (on death, it leaves a telegraphed blast);
  - per-act roster lists in `waves.json`.
- **ENM2:** 2 more:
  - a **Zoner** that drops ground hazards (it reuses zones);
  - a **Supervisor** that buffs nearby allies until it's killed first.

  Together they give a reason to pick targets.
- **Telegraphs:** every new attack has a telegraph, per §1.
- **Bot:** the human bot must dodge the new telegraphs. Each slice checks it, or SIM measures nothing.

### 8.3 Pace and density (D65)
GDD §1 says "fewer, more impactful enemies", and that's his decision, so this doc doesn't assume it loosens. D65 asks what "pace and density" means to him:

| Option | What changes | Density principle |
|---|---|---|
| **A (recommended)** | **Faster rooms and kills:** shorter rooms, enemies that commit to attacks sooner, a little less enemy HP, more aggression. About the same number of enemies. | Kept. |
| B | **More bodies:** larger waves, with weak fodder among the dangerous ones. | Changes §1; he would be reversing his own call. |
| C | Both a little: one fodder archetype that dies in one hit, in a few rooms, plus A. | Bent, not broken. |

**PACE1** (after his answer and after FEEL1 and ENM1, which change pace themselves) is `needs your play first`: it tunes the feel of slices he hasn't played.

## 9. Effect on the sims and MD1

- **Empty-account rows don't move from gear or Benefits,** since an empty account has neither. That's why **MD1 (the "it felt easy" fix) doesn't wait for gear.** It tunes the empty account, as the director's own 2026-12-07 win was.
- **MD1 waits for FEEL1 and ENM1,** because they change how combat plays and moves the same rows. Tuning difficulty and then changing enemies would undo it.
- **What the sims need:**
  1. a crit roll on its own RNG, drawing nothing at 0% (STAT1);
  2. a `gear` field in `data/sim_accounts.json` and a "geared" preset for the gear gate (§6), plus `-Gear` on the wave sim;
  3. the human bot dodging the new telegraphs (ENM1 and ENM2);
  4. the subclass pick tally (already planned for SC2).
- **Gates:**
  - each content slice reports SIM1 at 72 runs;
  - as in BUILD_DEPTH §15.1 rule 11, a tripped gate goes to the director as a `needs your play first` proposal, not a tune in that slice;
  - STATE's margins are thin: the off rows are 1 above their floors.

## 10. Slices (sketches; ROADMAP briefs come as each one is next; each is one sitting, smaller than MAP3b's)

| Slice | Role | What | Tag | Waits on |
|---|---|---|---|---|
| STAT1 | gameplay-dev | `data/stats.json` and one place that applies caps; `crit_chance`, `crit_mult` (+ `.light`/`.heavy`), `damage_taken_mult`, `dodge_cooldown`, `money_mult` keys; `crit_rng` that draws nothing at 0%; crit damage numbers; a `StatSheet` helper. No content, so every hash holds. | `safe to chain` | approval; D66 |
| STAT2 | ux-designer | The character sheet: an HQ tab and the pause screen. | `safe to chain` | STAT1 |
| FEEL1 | gameplay-dev | Card `impact` tiers, hit flash, stagger, kill pop (§8.1). | `safe to chain` | approval |
| ENM1 | gameplay-dev | Move kinds for normals, Lunger and Volatile, per-act rosters, bot dodge check. | `safe to chain` | approval |
| ENM2 | gameplay-dev | Zoner and Supervisor. | `safe to chain` | ENM1 |
| PACE1 | gameplay-dev | The D65 answer, as data. | `needs your play first` | D65; his play of FEEL1 and ENM1 |
| GEAR1 | gameplay-dev | Gear data, affix tables, the save, the stash, per-loadout equip, stat application. Fixtures only, no drops. | `safe to chain` | D67 |
| GEAR2 | gameplay-dev | Drops from bosses and elites, reward rows and the end-screen line, the drop stream, the debug-launch rule. | `safe to chain` | GEAR1 |
| GEAR3 | ux-designer | HQ's gear screen: the stash, equip, discard, compare. | `safe to chain` | GEAR2 |
| GEAR4 | gameplay-dev | The affix content, about 6 legendaries, the "geared" sim preset and the gear gate. | `safe to chain` (first gear content) | GEAR3 |
| GEAR5 | gameplay-dev | Tuning gear. | `needs your play first` | his play of GEAR4 |

**Proposed order:**
SC2 (doesn't wait on this doc) -> STAT1 -> SC3 (the Assassin uses crit under D68 = B) -> FEEL1 -> SC4 -> ENM1 -> ENM2 -> MD1 -> STAT2 -> GEAR1-GEAR4 -> PACE1 when his answers and play allow.

STAT2 can move earlier if he wants to see the sheet first.

## 11. Questions for the director (OPEN_ITEMS)

- **D65:** pace and density. A faster rooms and kills (recommended); B more bodies; C both a little.
- **D66:** dodge. A roll stats only, no evade (recommended); B an evade % stat; C both.
- **D67:** gear. A drops in a run, kept, equipped at HQ (recommended); B bought with shares; C equipped mid-run.
- **D68:** the Assassin's passive. A isolated +30%; B crit (recommended); C crit against isolated.
- **Approve the doc** as a whole: "STATS ok" (with any changes).

Until he answers, the slices that wait on approval don't start. SC2 continues.
