# Character stats, gear and combat gaps (STAT0)

Owner: game-lead. Status: written 2026-12-09 as **[PROPOSED]**; **revised 2026-12-17 from the director's answers D65 = B, D66 = B, D67 = A + B (extended), D68 = B** (recorded in GDD §1, §3, §6, §8). The doc as a whole still waits for his approval ("STATS ok"); nothing here is built before that. The GDD stays the source of truth. Values marked [PROPOSED] are game-lead defaults (DECISIONS 2026-12-17 "STATS revision").

**What the answers changed (2026-12-17):**
- D65 = B: more bodies, with weak fodder, replacing GDD §1's "fewer, more impactful enemies" (§8.3).
- D66 = B: a random evade chance, capped at 20%. The roll-recharge stat (`dodge_cooldown`) is dropped (§3, §4, §5).
- D67 = A + B, extended: gear drops in runs **and** an HQ store that sells gear for shares with a refreshing stock; unwanted loot sells back for shares; a large stash (§6). The old "no salvage, the share economy doesn't move" rule is gone.
- D68 = B: the Assassin's crit passive (§7).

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
- §1 density (D65 = B, 2026-12-17): bigger waves with weak fodder; telegraphed attacks, readable danger and dodge skill still hold.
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
| Defence | **Evade chance** (`evade_chance`) | 0% | **20%** (D66 = B) | new |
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

## 4. Dodge: evade chance (D66 = B, director 2026-12-17)

**Decided:** a random **evade chance** (`evade_chance`) that ignores an enemy hit, **capped at 20%**, like PoE or Grim Dawn. Option C (evade plus roll stats) was not chosen, so the roll's recharge, distance and i-frames stay class data, not sheet stats.

Rules [PROPOSED, game-lead defaults]:
1. **Base 0% for every class.** It comes from class trees, Outfit gear and relics (§5), **never from Company Benefits or a subclass**, so the account layer can't flatten class identity.
2. **What it applies to:** every enemy and boss hit that deals damage directly (melee, projectile, cone, AoE, charge). **Not** to damage-over-time ticks or standing ground hazards, which would make lingering in a hazard a dice roll.
3. **Rolled once per hit**, before armour and `damage_taken_mult`. An evaded hit deals nothing and applies none of its on-hit effects (knockback, statuses).
4. **Its own RNG (`evade_rng`, seeded like `status_rng`) that draws nothing at 0%**, as crit rule 4, so every hash holds until content gives evade.
5. **It reads:** a short grey "Evaded" word over the player and a faint whoosh flash, never colour alone. The player can tell an evade from a miss of the enemy's attack.
6. **The human bot doesn't count on it:** it still dodges telegraphs as before. Evade is measured by SIM rows like any defensive stat.

Unchanged from GDD §3:
- **Company Benefits never touch charges.** Trees may trade charges.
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
| Evade chance | yes (class trees) | **no** | outfit | yes | - |
| Dodge charges | yes (trade-offs) | **never** (§3) | legendary line only | no | - |
| Money found | no | no | accessory | yes | Thief |
| Status stats | element trees | no | legendary lines | yes | Fire subclasses |

Rules:
- **Benefits stay broad and capped by rank.** No crit, armour, evade or dodge, so the account layer can't flatten class identity.
- **Damage taken is subclass-only.** It's the strongest defensive stat (it multiplies with armour), so it stays rare.
- **Gear can't hold everything.** Each slot has its own affix list (§6), so no single item stacks offence and defence.

## 6. Gear's shape (D67 = A + B, extended, director 2026-12-17) [PROPOSED shape]

**Three slots**, named plainly now and renamed in a later story pass:
- **Weapon:** damage, crit, attack stats;
- **Outfit:** max HP, armour, move speed, evade chance;
- **Accessory:** slot cooldowns, crit, money found.

**Rarity, as cards use it:**
- **Common:** 1 affix.
- **Rare:** 2 affixes.
- **Legendary:** 2 affixes plus **1 fixed unique line.** Uniques are hand-written in data, like relics, through the same `modifiers` / `triggers` format. That's how gear "modifies card behaviour" (GDD §8), for example "Movement cards leave a Burn zone" or "Recovery cooldown -20%, its heals 25% smaller". About 6 uniques to start.

**Affixes:**
- `data/gear/affixes.json` lists, per slot, the stat, its type and its value range by tier.
- An item's tier is the act it dropped in (1-3), so act 3 items roll higher.
- No two affixes on one item share a stat.

**Where gear comes from (decided, D67):** drops in runs **and** an HQ store, plus selling.

**1. Drops in a run:**
- Each act boss drops 1 item, with rarity weighted up by act, and each elite has a 25% chance [PROPOSED].
- **It shows** on the boss reward rows and the end screen.
- **It's kept whether the run is won or lost,** and **equipped between runs at HQ,** never mid-run. A run's power stays the deck, relics and subclass.
- **Debug launches drop nothing into the profile** (the META1 rule), and tests use the scratch profile.

**2. The HQ store [PROPOSED values, all data]:**
- **Currency: shares**, from the one wallet (GDD §8). Run money never reaches HQ (D57).
- **Stock:** 6 items, at least one per slot, rarity weighted like an act 2 boss drop, tier 2. Legendaries can appear but are rare.
- **Refresh:** a new stock after every finished normal run (win or loss). Debug launches don't refresh it. No paid reroll at first; a later slice can add one.
- **Prices:** common 15, rare 40, legendary 100 shares (next to tree nodes at 10 / 30 / 60).
- **Selling:** any stash item sells for **25% of its rarity's store price** (common 3, rare 10, legendary 25 shares), rounded down. Equipped items must be unequipped first. Selling is instant, with no confirm for commons and a confirm for legendaries.
- **Why 25%:** selling is a new share source. Shares came only from bosses and elites (D60), and drops come from the same fights, so a low sell rate keeps the tree pace close to today's. GEAR5 reports shares per run with and without selling (§9).

**3. Stash and loadouts:**
- Gear is **classless**, in the spirit of one wallet.
- **Equipped per loadout**, beside its `passive_allocation`, so each loadout keeps its own set.
- **The stash is large:** a data cap, **1000 items** to start [PROPOSED]. GEAR1 measures profile save and load time with 1000 items, and GEAR3 measures the HQ stash screen. If both are fine, the cap can go higher; the director asked for unlimited or very high.
- **At the cap,** a new drop is sold automatically at the sell price, with a line on the end screen. Nothing is lost silently.
- **The first stash is one list,** sortable by slot and rarity. Tabs, categories and auto-placing by affinity come later (GDD §15 "Stash organisation", STASH1).

**Save format:**
- `profile.json` gets a version bump:
  - `gear: { next_uid, stash: [ { uid, slot, rarity, tier, affixes: [ { stat, type, value } ], unique: id or null } ], store: { stock: [ ... ], refreshed_at_run: n } }`;
  - each loadout gets `gear: { weapon: uid, outfit: uid, accessory: uid }`.
- Older saves load with an empty stash and a fresh store.
- The loader drops an unknown stat with a warning, as tree data does.

**RNG:** drop, affix and store rolls use new streams (drops: the run seed and `stream_index()` with their own salt; the store: the profile's run count with its own salt), so no existing stream moves.

**Power budget (the gear gate):**
- A full set of three act-2 rares on an otherwise empty account (a "geared" preset) **may not beat the META6 `early` account's human rows** (Rogue 34, Wizard 30 of 36 today), measured the same way (36 runs, `-Route first`, seeds 1/13/25).
- That keeps a decent gear set about as strong as an early tree spend, not on top of it.
- The gate doesn't care where the items came from: a bought set and a dropped set are the same preset.
- The `mid` and off rows can't serve as the gate: they already sit at or near 36/36.

## 7. Subclasses: the Assassin's passive (D68 = B, director 2026-12-17)

**Decided: crits.** +15% crit chance and +50 points of crit damage (150% -> 200%), on card hits. It's GDD §6's first version, it makes the crit stat a build path, and it works on every target and with any gear. D64 = A's ambush kit (a Movement-card dash marks the enemies it passes through; one card and one relic in SC3) ships with it.

**How the mark reads beside crits:**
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
  - the crit style from §3, and the evade style from §4.
- **Hit-stop with more bodies:** with bigger waves (D65 = B), hit-stop must not stack across many hits in one frame. One hit-stop per frame, the largest tier wins.
- **Hashes:** knockback moves positions, so the 30 s and 90 s wave hashes and the SIM rows move. qa reports the new values and that the rows hold their bands.

### 8.2 Enemy variety and behaviour
- **The gap:** 3 normal enemies, and 2 of them are a chaser and a shooter.
- **Cheapest path:** let normal enemies use the boss's data-driven move kinds (`cone`, `aoe`, `volley`, `charge`). Each new enemy is then mostly data, not a script.
- **ENM1:**
  - move kinds for normal enemies;
  - 2 archetypes: a **Lunger** (a telegraphed charge) and a **Volatile** (on death, it leaves a telegraphed blast);
  - a **Fodder** archetype for D65 = B: low HP (dies to one or two card hits), a weak, short-telegraphed melee hit, and a smaller, plainer body so the dangerous enemies stay readable among them. ENM1 only adds it to a few rooms' rosters; PACE1 sets the wave sizes;
  - per-act roster lists in `waves.json`.
- **ENM2:** 2 more:
  - a **Zoner** that drops ground hazards (it reuses zones);
  - a **Supervisor** that buffs nearby allies until it's killed first.

  Together they give a reason to pick targets.
- **Telegraphs:** every new attack has a telegraph, per §1.
- **Bot:** the human bot must dodge the new telegraphs. Each slice checks it, or SIM measures nothing.

### 8.3 Pace and density (D65 = B, director 2026-12-17)
**Decided: more bodies.** Bigger waves, with weak fodder among the dangerous enemies. It replaces GDD §1's "fewer, more impactful enemies"; telegraphs and readable danger still hold for the dangerous enemies.

**PACE1 [PROPOSED shape]:**
- **Wave sizes are data:** today about 6 to 15 at once. A first target of about **12 to 25 at once**, where the extra bodies are mostly Fodder, and the count of dangerous enemies stays near today's.
- **Readability:** the Fodder body, colour and numbers stay quieter than the dangerous enemies'. Damage numbers on Fodder are smaller, and a crowd mustn't hide a telegraph (the SC2 smoke already saw stacked numbers hide a fight).
- **Performance gate:** a windowed run at 1152x648 holds about 60 fps with the largest wave on screen, measured on the director's machine profile by qa (frame time, enemy count, live effect count). If it doesn't, PACE1 caps the wave size in data and reports it.
- **Sim cost:** more enemies make the wave sim slower. PACE1 reports the SIM1 wall time before and after.
- **Tag:** `needs your play first`. It changes the feel of combat he has played, and it comes after FEEL1 and ENM1, which change pace themselves.

## 9. Effect on the sims and MD1

- **Empty-account rows don't move from gear or Benefits,** since an empty account has neither. MD1 (the "it felt easy" fix) tunes the empty account, as the director's own 2026-12-07 win was.
- **MD1 waits for FEEL1, ENM1 and now PACE1** [PROPOSED order change]. Under D65 = B, PACE1 roughly doubles the bodies in a room, which moves difficulty far more than a pace tweak would. Tuning difficulty before it would be undone. This pushes MD1 later still, so it's an ordering call for the director (§11).
- **Selling moves the share economy:** a run that drops gear now pays shares when the loot is sold. GEAR5 reports shares per run (median, off and human bots) with and without selling. A rise above 25% goes to the director as a proposal, not a tune.
- **What the sims need:**
  1. crit and evade rolls on their own RNGs, drawing nothing at 0% (STAT1);
  2. a `gear` field in `data/sim_accounts.json` and a "geared" preset for the gear gate (§6), plus `-Gear` on the wave sim;
  3. the human bot dodging the new telegraphs (ENM1 and ENM2), and handling bigger waves (PACE1);
  4. the subclass pick tally (built in SC2a).
- **Gates:**
  - each content slice reports SIM1 at 72 runs;
  - as in BUILD_DEPTH §15.1 rule 11, a tripped gate goes to the director as a `needs your play first` proposal, not a tune in that slice;
  - STATE's margins are thin: the off rows are 1 above their floors.

## 10. Slices (sketches; ROADMAP briefs come as each one is next; each is one sitting, smaller than MAP3b's)

| Slice | Role | What | Tag | Waits on |
|---|---|---|---|---|
| STAT1 | gameplay-dev | `data/stats.json` and one place that applies caps; `crit_chance`, `crit_mult` (+ `.light`/`.heavy`), `damage_taken_mult`, `evade_chance`, `money_mult` keys; `crit_rng` and `evade_rng` that draw nothing at 0%; crit numbers and the "Evaded" word; a `StatSheet` helper. No content, so every hash holds. | `safe to chain` | approval |
| STAT2 | ux-designer | The character sheet: an HQ tab and the pause screen. | `safe to chain` | STAT1 |
| FEEL1 | gameplay-dev | Card `impact` tiers, hit flash, stagger, kill pop, one hit-stop per frame (§8.1). | `safe to chain` | approval |
| ENM1 | gameplay-dev | Move kinds for normals, Lunger, Volatile and Fodder, per-act rosters, bot dodge check. | `safe to chain` | approval |
| ENM2 | gameplay-dev | Zoner and Supervisor. | `safe to chain` | ENM1 |
| PACE1 | gameplay-dev | Bigger waves as data, Fodder readability, the performance gate, SIM wall time (§8.3). | `needs your play first` | his play of FEEL1 and ENM1 |
| GEAR1 | gameplay-dev | Gear data, affix tables, the save, the 1000-item stash with its load-time check, per-loadout equip, stat application. Fixtures only, no drops. | `safe to chain` | approval |
| GEAR2 | gameplay-dev | Drops from bosses and elites, reward rows and the end-screen line, the drop stream, auto-sell at the cap, the debug-launch rule. | `safe to chain` | GEAR1 |
| GEAR3 | gameplay-dev | The store and selling: stock, refresh after a run, prices, the sell rate, the store stream, save. Logic and data, no screen. | `safe to chain` | GEAR1 |
| GEAR4 | ux-designer | HQ's gear screens: the stash list (sort by slot and rarity), equip, compare, sell, and the store. Measures the stash screen at 1000 items. | `safe to chain` | GEAR2, GEAR3 |
| GEAR5 | gameplay-dev | The affix content, about 6 legendaries, the "geared" sim preset, the gear gate and the shares-per-run report. | `safe to chain` (first gear content) | GEAR4 |
| GEAR6 | gameplay-dev | Tuning gear, prices and the sell rate. | `needs your play first` | his play of GEAR5 |
| STASH1 | ux-designer | Stash tabs, categories and auto-placing by affinity (GDD §15). | not scheduled | GEAR6 and his ask |

GEAR4 may split into a stash sitting and a store sitting when it's briefed.

**Proposed order:**
SC2e (D69 = B) -> STAT1 -> SC3 (the Assassin uses crit, D68 = B) -> FEEL1 -> SC4 -> ENM1 -> ENM2 -> PACE1 (after his play of FEEL1 and ENM1) -> MD1 -> STAT2 -> GEAR1-GEAR5.

STAT2 can move earlier if he wants to see the sheet first. The change from the 2026-12-09 order: PACE1 now comes before MD1 (§9).

## 11. Questions for the director (OPEN_ITEMS)

- D65-D68 answered 2026-12-17 (GDD §1, §3, §6, §8).
- **Approve the revised doc** as a whole: "STATS ok" (with any changes). The values marked [PROPOSED] (store prices, the 25% sell rate, the 1000-item cap, the wave-size target) are defaults he can change now or after play.
- **The ordering call:** MD1 (the "it felt easy" fix) now waits for PACE1 too, so it's later than planned. Say if you want MD1 sooner, knowing PACE1 would then move the difficulty again.

Until he approves, the slices that wait on approval don't start. SC2e continues (D69 = B).
