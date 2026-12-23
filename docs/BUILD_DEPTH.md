# Build depth: design plan (BD0)

Owner: game-lead. Written 2026-11-02 for ROADMAP slice BD0. Status: **[PROPOSED]** until the director approves it (GDD §4a). Everything here is a plan; nothing is built yet.

**Director answers (2026-11-02):** D22 = C in his own wording (relic sources and count, §4.1), D24 = A (relics in BD2, §9), D25 = A plus passive nodes (§3.4), D29 = B (the dodge is back, §8). This doc was first written assuming the dodge stayed off; §8 now describes the dodge-on version.

Card ids below are real ids from `data/cards/`. Cards marked **NEW** don't exist yet. Numbers are starting values for tuning, not final.

---

## 1. Diagnosis: why cards are interchangeable today

Every card today is "do X damage in shape Y" or "heal Z" or "shorten slot S for 6 s". Nothing reads the board, nothing reads the deck, and no card makes another card better. So any card in a slot does roughly what any other card in that slot does, and losing one costs nothing.

| Cause | What it looks like in data | Example cards | Why it kills build depth |
|---|---|---|---|
| **Flat damage, no conditions** | `cone`/`aoe`/`projectile` with a fixed `damage` | `rogue_quick_slash` (5), `rogue_overhand_whatever` (12), `neutral_pointy_stick` (6), `wizard_overqualified_bolt` (10.5) | A card is worth its damage per second and nothing else. Two cards with similar DPS are the same card. |
| **Status applied, never read** | `apply_status` burn/bleed, and no card checks for it | `fire_ember_whatever`, `fire_fine_burn_then`, `fire_fireball`, `rogue_bleed_slash` | Burn is just extra damage over time. "Set them on fire, then..." has no "then". |
| **No tags** | Cards have `slot_type` and `pool` only | all 32 | Nothing can say "your Projectile cards" or "per Burn card in your deck". A deck has no identity beyond its pools. |
| **Statuses don't stack** | Burn refreshes on recast (`CardDamageRule` notes it) | every Burn card | Applying Burn twice is wasted, so piling on Burn isn't a plan. |
| **Buffs are generic cooldown cuts** | `buff` on `slot_cooldown.*` | `fire_hot_head`, `rogue_not_my_problem`, `wizard_borrowed_focus`, `neutral_deep_sigh`, `wizard_footwork_allegedly` | "Your next few casts come sooner" helps any deck equally, so it's never a plan piece. The Rogue has exactly 3 Utility cards, the minimum, so every Rogue deck runs the same Utility slot. |
| **No cross-slot interaction** | Slots only talk through cooldown buffs | (all) | Pressing slots in any order gives the same result, which is the director's "spam blindly" symptom. |
| **One-use effects, no lingering state** | Effects resolve and vanish (Zones last 4 s but nothing cares that they exist) | `fire_wall` | No "while X is active" windows, so timing doesn't matter. |
| **Nothing run-scoped beyond cards** | No relics, no passives yet | — | Two runs on the same class and element differ only by which near-identical cards showed up. |
| **Basic attacks can carry a run** | Light auto-fires, heavy is free, and nothing scales them | `data/attacks.json` | The no-card win (GDD §3). The pressure pass and the dodge-off trial make it harder, but nothing makes cards *necessary* by design. |

**Engine facts that shape the plan (checked in code 2026-11-02):**
- **There is no shared event bus.** Hooks are per-node signals: `Health.damaged/died`, `Player.damage_dealt(target, amount, type, kind)`, `StatusEffectManager.status_applied/expired/refreshed/resisted`, `CardSlotController.card_cast(slot_type, card_id)`, `ZoneManager.zone_started/ended`, `RunController.room_started/room_cleared/run_won`. The autoloads are InputBindings, Juice, Settings and GamePause.
- **`status_expired` never fires when the owner dies** (`StatusEffectManager.gd:238`: the node is freed). No status signal carries a position or a source.
- **A damage event can't tell where it came from.** `kind` is only `hit`, `echo` (hit 2..N of a multi-hit) or `dot`. A light hit, a heavy hit and a card hit all look alike, and no event carries a card id.
- **`CardDamageRule`** requires every Attack-slot card to deal at least 1.5x a light hit per cast and to beat light-attack DPS while cycling, unless the card has a `rule_exception`.
- **Deck rules:** at least 3 unique cards in every slot, a deck of at least 15 (`data/deck_rules.json`).

---

## 2. Goals as measurable checks

These become sim reports in BD1 (informational) and gates once tuned (BD3). Each uses the bot sim (`tools/run_bot_sim.ps1`) over 12+ seeds and 10-room runs.

**Precondition: a plan-aware bot.** Today's bots press cards at random (H2 noted it). With random presses, a keystone looks no better than any other card and every check below reads as noise. BD1 adds a **plan policy**: the bot casts a card when its condition is live (or after a hold limit, default 1.5 s), uses the dead-card swap on a card whose condition can't come true soon, and **uses its dodge charges to escape** (dodge back since D29 = B; the earlier "keep one Movement for escape" rule is dropped, §8). The policy reads hints from the card data (the `condition` block), not a per-card script.

| Check | Measure | Target (start; tune in BD3) |
|---|---|---|
| **Removal pain** | For each archetype deck: remove the keystone, replace it with an off-plan card of the same slot, and rerun. Then do the same with a random off-plan card instead of the keystone. | Keystone removal: median boss time **+25% or more**, or clear rate **down 25 points or more**. Random off-plan removal: boss time within **±8%** and clear rate within **10 points**. |
| **Run fingerprint spread** | Per run, the share of damage by source: light, heavy, each slot, each status (Burn ticks, Bleed ticks), relic. Compare two archetypes on the same class and element. | L1 distance between their median share vectors **at least 0.6** (out of 2.0), and their top damage source differs. |
| **Archetype parity** | Median Rogue/Wizard boss time per archetype vs the standard (preset) deck under the same policy. | Every archetype inside **70-130%** of the standard deck's boss time. Clear rate within 20 points of standard. |
| **No-card run not viable** | `-LightHeavyOnly`, both classes, no relics. | Clears at most **25%** of runs (H1's target; H2 gives 0/16 today). A deliberate light/heavy relic build (Grudge Brawler, §5) is exempt and has its own parity row. |

**What the sim can't tell us:** whether a condition *feels* good to set up, whether the glow reads in a crowd, and whether a human plays an archetype the way the bot does. The director's item-35 playtest is the real gate for "do the runs feel different".

---

## 3. Synergy framework

Rule of thumb: **new code only for a generic mechanic; everything a card or relic does is data on existing templates plus these mechanics.** Element visuals still come from the shared templates.

### 3.1 Tags and keywords

- **Derived tags** come from the card's effects, computed at load. Nobody writes them by hand, so they can't drift.
  - `Projectile` (a `projectile` effect), `Melee` (a `cone`, or a `dash` with `damage`), `Area` (an `aoe`), `Zone` (a `zone`), `Dash` (a `dash` or `pass_through`), `Heal` (a `heal`, or a status of type `heal_over_time`/`lifesteal`), `Burn` / `Bleed` (applies that status), `Buff` (a `buff`).
- **Authored keywords** go in an optional `"keywords": [...]` array, validated against a new `data/keywords.json` (id, display name, one-line rule text). Only for things the effects can't show:
  - `Primer` (sets up a condition for another card), `Payoff` (has a condition that pays off), `Keystone` (the card an archetype is built on; drives the removal-pain check and the reward screen's "On your plan").
  - Later, `Summon` and others, each added when a mechanic needs it.
- A card's tags = derived + authored. Conditions, relics and scaling can all filter by tag.

### 3.2 Conditions and payoffs (new generic mechanic: effect `condition`)

Any effect in a card's `effects` list may carry a `condition`. If the condition is false, that effect is skipped. A payoff card is a base effect plus a conditional extra. Target conditions are checked per target hit; caster conditions once per cast.

| Condition type | Params | Checks | Example |
|---|---|---|---|
| `target_has_status` | `status_id`, optional `min_stacks` | the hit target has it | "+8 fire to Burning targets" |
| `cast_within` | `slot_type` or `tag`, `seconds` | you cast a matching card within the last N s | "After a Movement card: +12 damage" (Hearthstone's Combo idea) |
| `zone_active` | optional `tag` | one of your Zones is alive | "While a Zone is active: cooldown -1 s" |
| `self_stacks_at_least` | `status_id`, `count` | you hold N stacks of a self-status | "With 5+ Charge: pierce" |
| `deck_count_at_least` | `tag`, `count` | your run deck holds N cards with the tag | "If your deck has 6+ Burn cards" |
| `hp_below` (caster) | `fraction` | your HP fraction is below it | Relic and Recovery hooks |

**Payoffs that scale** use an optional `scale` block on an effect's numeric param instead of a condition: `"scale": {"by": "self_stacks", "status_id": "charge", "per": 1.5, "consume": true}` or `{"by": "deck_count", "tag": "Burn", "per": 0.5, "max": 6}`. A generic resolver reads it. *(As built in BD3b-A: `scale` is an effect-level block next to `params`; it adds `per` x count to `damage`, or a heal's `amount`; `max` caps the count and is optional; consume removes every stack once the condition passes.)*

**Data, not code:** a payoff card is `effects: [ {base}, {extra, "condition": {...}} ]`. No per-card script.

### 3.3 Cross-slot hooks (primes)

- **`cast_within`** (above) makes slot B care what slot A did a moment ago. That is the main cross-slot hook, and it needs only the cast history.
- **Primed buff (extension of the `buff` template):** a buff may have `"consume_on_cast": "<slot_type or tag>"` and `"charges": N`. It lasts until it runs out or expires. Example: a Movement card that makes your next Attack: Single cast within 3 s skip its cooldown. This is Slay the Spire's "your next Attack is played twice" idea (Double Tap) in real time.

### 3.4 Scaling stacks (new generic mechanic: stacking statuses)

- Statuses gain optional `"stacking": {"max_stacks": N, "decay_after": s}`. Today every status refreshes (`max_stacks` 1), so nothing changes until data says so.
  - `damage_over_time` multiplies its tick by stacks.
  - A self-status can carry `"per_stack": {"stat": "...", "value": ...}` through `StatModifiers`.
- The max stack count is read through `StatModifiers` (`status_max_stacks.burn`), so a relic, keystone or (later) passive-tree node can raise it. **Director, 2026-11-02 (D25 = A):** Burn and Bleed don't stack in the base game; only those special sources make them stack.
- **New self-status `charge`** (Wizard): stacks to 10, decays 4 s after the last gain. It powers the Bolt Barrage archetype through `scale`.
- Inspiration: Slay the Spire's Poison (stacks; Catalyst doubles it) and Strength (a stacking scaler). Confident.

### 3.5 What's new code vs data

| Piece | New code (generic, once) | Data on existing templates |
|---|---|---|
| Derived tags, keywords table | tag derivation, `keywords.json` loader + validator | `keywords` on cards |
| Effect conditions | condition evaluator (6 types), per-target filtering in cone/aoe/projectile/zone hit paths | `condition` blocks |
| Scaling params | `scale` resolver | `scale` blocks |
| Primed buffs | `consume_on_cast`/`charges` on `buff` | buff params |
| Stacking statuses | `stacking` in StatusEffectManager; DoT x stacks; `per_stack` stats | `stacking` on statuses |
| Cast history | a short ring buffer of (time, slot, tags) | — |
| **CombatEvents relay** (needed by relics, §4) | new autoload; adds a damage `origin` and a status-end event | — |
| New effect types (BD3) | `detonate_status` (consume a status for its remaining damage x mult), `spread_status` (copy a status to enemies nearby) | params |

`CardDamageRule` (decided, see DECISIONS "BD0"): **conditional and scaled damage doesn't count.** Every Attack-slot card must pass the rule on its unconditional damage alone, so a payoff is never a dead card when its condition isn't live. No new `rule_exception` for payoffs.

---

## 4. Relics (run-scoped, rule-changing)

A relic is a passive, run-scoped item that changes a rule. It's found during a run, kept for that run only, and reset when the run ends. (Slay the Spire's relics are the model: passive, from elites, chests and shops, some with a downside. Confident.) The director's example is the first one built: "Burns now explode in an AoE when they expire and/or on death."

### 4.1 Sources and count (director, 2026-11-02: D22 = C, his wording)

**The director's rule:** a player focused on relic hunting should be able to reach **about 6-8 relics per run**, with a **hard cap of 10**. Relics come from a **merchant** (buy several at once if you have the gold), a **dedicated relic stage** (pick a relic), and **elites**. GDD §4a. **Over the three-act run (D34 = C, director 2026-11-04):** the count grows with the run, **hard cap 20** (hard to reach), **swap at the cap** (remove a relic to take a new one), **no duplicates**; relic **tiers 1/2/3/boss** with odds rising per act; elites always give a relic and never cards; **act-end mini-bosses are the only source of boss-tier relics** (2 per run) and also offer 3 rare (act 1) or 3 legendary (act 2) cards (director, revised 2026-11-04). Numbers: `docs/MAP.md` §4.5.

Two of the three sources are map nodes, and gold doesn't exist yet. So relics arrive in two steps:

| Source | BD2 (today's straight 10-room run) | First map build (after MAP0) |
|---|---|---|
| **Elite room cleared** | A relic choice: pick 1 of 3 or skip. Replaces that room's card offer. | Same, on every elite node. |
| **Relic room** (the dedicated relic stage) | New room type in the straight run, like the rest room: 1 per run, rooms 2-8, never next to the rest room or the elite. No fight; pick 1 of 3 relics or skip. | A map node type. A relic-hunting route passes several. |
| **Merchant** | Not yet (needs gold). | A map node. Relics have a price from `rarity` (in `run.json`); the player can buy several if they have the gold. |
| Mini-boss, curse/buff rooms | Reserved `sources` values. | MAP0 decides. **All sources, including events, chests, rest dig, sacrifice and starter relics: §4.7 (director, 2026-11-04).** |
| Boss (multi-act later) | Reserved: `boss` source. | Not used while the boss ends the run. **Three acts from MAP3 (director, 2026-11-04):** act-end mini-bosses give gold, a **boss-tier relic** (pick 1 of 3, no skip; the only source) and 3 rare (act 1) or 3 legendary (act 2) cards; see `docs/MAP.md` §4.5. |
| ~~Rest room (heal or relic)~~, ~~1 in 4 reward screens~~ | **Dropped** (D30 = A, director 2026-11-03: heal-or-relic is too obvious a choice, since a relic is worth more and Recovery already heals). | Same. |

**Count per run:** BD2's straight run gives about **2** (1 elite, 1 relic room). The map is what makes 6-8 reachable for a relic hunter; MAP0 lays out routes so a relic route reaches 6-8 and a route that ignores relics ends with about 2-3. ~~Hard cap 10; at the cap, relic offers are skipped~~ **Hard cap 20** (`run.json` `relics.max_owned`, D34 = C). **At the cap, offers still appear; taking a relic first asks which owned relic to give up** (cancel keeps what you have). Built in BD2 with the offer panel (tested with a low cap), reused by the MAP2 merchant. A relic you gave up isn't offered again that run. ~~No starting relic for now.~~ Starter relics come with loadouts (3d, director 2026-11-04, §4.7). All numbers are data in `run.json` (`relics` block). **Over a 30-room run (three acts, director 2026-11-04):** `docs/MAP.md` §4.5 (D34 = C).

### 4.2 Data format (`data/relics/*.json`, one file per relic, like cards)

```json
{
  "id": "pyre_insurance",
  "name": "Pyre Insurance",
  "pool": "fire",
  "rarity": "tier1",
  "sources": ["elite", "relic_room", "merchant", "mini_boss"],
  "keywords": ["Burn"],
  "modifiers": [],
  "triggers": [
    {
      "event": "status_ended",
      "filter": { "status_id": "burn", "reason": ["expired", "owner_died"], "target_team": "enemy" },
      "at": "event_position",
      "internal_cooldown": 0.0,
      "effects": [ { "template": "aoe", "params": { "damage": 4, "damage_type": "fire", "radius": 2.0 } } ]
    }
  ],
  "curse": null,
  "flavor_text": "Covers fire damage caused by fire. Read the small print."
}
```

- `pool` uses the card pools (class, element, neutral), so a Fire Rogue only sees `rogue`, `fire` and `neutral` relics.
- `modifiers`: permanent `StatModifiers` entries for the run (same shape as `buff` params, without a duration).
- `triggers`: `event` + `filter` + `effects`. **`effects` uses the card effect format and templates**, so a relic is data on the existing templates. `at` picks the origin (`player`, `event_position`, `event_target`).
- ~~`curse`: reserved for curse rooms (a downside modifier block).~~ Not used: curses are cards (D38 = A, director 2026-11-04). The field can be dropped from the schema.
- `rarity`: `tier1`, `tier2`, `tier3`, `boss` (shown as Tier 1/2/3 and Boss; director 2026-11-04, was `common`/`uncommon`/`rare`/`boss`). Odds per act live in `run.json` `relics.tier_weights`. `boss` relics are only valid with source `mini_boss` and are the build-changing ones (design pass before MAP3). The field keeps the name `rarity` because `tiers` already means enemy tiers in `run.json`.
- The validator works like the card validator: known events and filters, valid effects, a known pool, known sources, and an id that matches the filename.

### 4.3 Event hooks: the CombatEvents relay (new)

There's no event bus today (§1). BD1 adds a **`CombatEvents` autoload** (its cast history feeds `cast_within`), and BD2 adds the rest of the events. It only relays, and owns no state. Emitters call it next to their existing signals; nothing that connects to those signals changes.

| Relay event | Fired from | Payload | What's new |
|---|---|---|---|
| `hit_landed` | `Health.take_damage` | target, amount, damage_type, kind, **origin**, position | **`origin`**: `light`, `heavy`, `card:<id>`, `status:<id>`, `relic:<id>`, `enemy`. Passed down from AttackController, EffectTemplates and status ticks. |
| `enemy_killed` | `Health.died` on an enemy | target, position, last origin, statuses held at death | — |
| `status_applied` | StatusEffectManager | target, status_id, stacks, source, position | adds target/position |
| `status_ended` | StatusEffectManager | target, status_id, **reason** (`expired`, `owner_died`, `consumed`), position, source | **today there's no event on death**; it fires before the node frees |
| `card_cast` | CardSlotController | slot_type, card_id, tags | adds tags; also feeds the cast history (§3.3) |
| `attack_fired` | AttackController | `light` / `heavy`, aim point | — |
| `dash_ended` | Player | start, end position, card_id | new |
| `player_damaged` | Player Health | amount, origin | — |
| `zone_started/ended` | ZoneManager | zone id, shape, position | relay only |
| `room_started/cleared` | RunController | index, type | relay only |

- **`RelicManager`** (a child of the run, not an autoload) holds the run's relics, adds their `modifiers` at room start, and connects their triggers to the relay.
- **Recursion guard:** relic-triggered damage has `origin = relic:<id>`. Triggers ignore events whose origin is a relic unless the filter says `"allow_relic_origin": true`, and the chain depth is capped at 1. So a burn explosion that applies Burn can't loop forever.
- `internal_cooldown` per trigger stops a relic from firing 30 times in one frame when it doesn't need to.
- `cooldown_group` (optional string, SC2c1 b765841): triggers on the same relic or buff with the same group share one `internal_cooldown` timer (Closing Ward's three novas). Technical schema note, no design change.
- **Cards can use triggers too** (later): the same block on a buff ("for 6 s, when an enemy dies...") so one mechanic serves both.

### 4.4 Reset, saving, HUD

- **Reset:** relics live in `RunState.relics` (an array of ids, in save order). A new run starts empty, and the run save round-trips them. `RelicManager` rebuilds from `RunState` on load. Nothing persists between runs.
- **HUD:** a row of small relic chips (initials or icon, pool frame colour) top-left under the HP bar. Hover or the pause screen shows name, rule text and flavour. When a trigger fires, its chip flashes (readability: "why did that explode?").
- **Reward screen:** a relic option is drawn as a card-sized panel with a relic frame and the word "Relic", so it can't be mistaken for a card. ux owns the look.

### 4.5 Relic sketches

**Ten for Fire Rogue and Fire Wizard** (pool in brackets):

| # | Name | Rule | Hooks | Slice |
|---|---|---|---|---|
| 1 | **Pyre Insurance** [fire] | **The director's example.** When Burn on an enemy ends (expires or the enemy dies), it explodes: 4 fire, radius 2. | `status_ended` | BD2 |
| 2 | **Smoldering Grudge** [fire] | Your card hits deal +25% to Burning enemies. | modifier with condition | BD2 |
| 3 | **Lingering Embers** [fire] | Your Zones last 50% longer, and their Burn chance becomes 100%. | modifiers `zone_duration_mult`, `zone_status_chance` | BD2 |
| 4 | **Exit Strategy** [fire] | Movement cards leave a 2 s line of fire along the path (2 dmg/0.5 s). | `dash_ended` -> `zone` | BD2 |
| 5 | **Kindling Jar** [fire] | Burn stacks up to 3 (tick damage x stacks). | modifier `status_max_stacks.burn` | BD3 (needs stacking) |
| 6 | **Second Wind, Unwillingly** [neutral] | Killing a Burning or Bleeding enemy takes 1 s off your Movement cooldown. | `enemy_killed` | BD2 |
| 7 | **Hot Streak** [fire] | Three Fire-tag casts within 4 s reset your Attack: AoE cooldown. 8 s internal cooldown. | `card_cast` + cast history | BD3 |
| 8 | **Controlled Panic** [neutral] | The first time each room you drop below 30% HP, your Movement slot is ready at once and the cast releases a 6-fire nova. | `player_damaged` | BD3 |
| 9 | **Paperwork Fire** [wizard] | Every 5th card projectile hit sets the target Burning. | `hit_landed` origin `card:*`, Projectile tag | BD3 |
| 10 | **Thermal Ward** [wizard] | While you have bonus armor, enemies that hit you in melee start Burning. | `player_damaged` + condition | BD3 |

**Five that reward light and heavy attacks** (the basic-attack archetype only exists through these, GDD §4a goal 4):

| # | Name | Rule | Hooks | Slice |
|---|---|---|---|---|
| L1 | **Spite Knuckles** [rogue] | Every 4th light hit sets the target Burning (100%). | `hit_landed` origin `light` | BD2 |
| L2 | **Heavy Sigh** [neutral] | A heavy hit on a Burning enemy explodes: 6 fire, radius 2. | `hit_landed` origin `heavy` + `target_has_status` | BD2 |
| L3 | **Muscle Memory** [neutral] | Each light hit takes 0.15 s off the heavy attack's cooldown. | `hit_landed` origin `light` | BD3 |
| L4 | **Overtime (Unpaid)** [neutral] | Light attacks are 25% faster; card cooldowns are 10% longer. (A trade-off: the first relic with a built-in downside.) | modifiers `attack_interval.light`, `slot_cooldown.*` | BD3 |
| L5 | **Grading Curve** [wizard] | The Wizard's heavy (targeted area) leaves a 2 s burning zone where it lands. | `attack_fired` heavy -> `zone` | BD3 |

**BD2 builds seven:** 1 Pyre Insurance, 2 Smoldering Grudge, 3 Lingering Embers, 4 Exit Strategy, 6 Second Wind, L1 Spite Knuckles, L2 Heavy Sigh. If the slice runs long, Exit Strategy moves to BD3.

**Candidates from a list the director shared (Gemini, 2026-11-04).** These are adapted to our game, which has no mana, energy, hand or draw: cards are typed slots with cooldowns, a visible next card and the dead-card swap (GDD §4). They are not scheduled. They feed BD3 and the boss-relic design pass before MAP3. Names are kept for now (placeholder; the tone pass comes later).

| Source idea | Adapted rule (proposal) | Tier | New code? |
|---|---|---|---|
| Volatile Catalyst | Casting a Movement card leaves a fire mine where you started. The first enemy to touch it within 2 s sets it off: fire damage and knockback around it. | 1-2 [fire] | Small: a contact-triggered zone. |
| Searing Trail | While **all your card slots are on cooldown** (our "empty hand"), you leave a burning trail. | 2 [fire] | Small: a trail zone. |
| Kinetic Battery | Moving for 3 s without stopping stores a charge, and your next card's damage, heal or duration is x1.5. Watch the kiting Wizard (H1). | 2 [neutral] | Small: a movement timer and a primed buff. |
| Phasing Prism | A dodge **through** an enemy attack (it would have hit) makes your next card cast within 3 s skip its cooldown. | 2 [neutral] | Small: detecting a dodged hit. The primed buff exists (§3.3). |
| Thorned Boundary | While you have bonus armor (Ward), melee attackers are stunned 0.5 s and take 10% back. A sibling of Thermal Ward (#10). | 2 [neutral] | No. |
| Adrenaline Vial | Once per room, below 40% HP: card cooldowns run 2x as fast and dodges recharge at once, for 6 s. A sibling of Controlled Panic (#8); pick one. | 2 [neutral] | No. |
| Chronokeeper's Hourglass (second half only) | On entering an elite or mini-boss room, enemies are 15% slower for 10 s. | 1 [neutral] | No (the enemy speed scale exists). |
| Rhythmic Pendulum | A card cast within 0.3 s after a heavy hit lands gets -30% cooldown. Rewards timing casts to attacks. | 2 [rogue] | Small: a timing window. |
| Overcharged Capacitor | Every 5th card cast charges your next light or heavy attack to arc to up to 5 nearby enemies. A bridge to the basic-attack build (§4a goal 4). Fire or neutral; there's no lightning element. | 2-3 [neutral] | Yes: a `chain` effect. |
| Vortex Lens | Area and Zone cards placed on the ground pull light enemies toward their centre over 2 s. | 3 [neutral] | Yes: a pull effect. |
| Echoing Aegis | Casting a Utility armor buff sends out a shockwave that reflects enemy projectiles for 1.5 s. A counter to the boss volley (D36). | 3 [wizard] | Yes: projectile reflection. |
| Chained Anchor | An Attack: Single cast tethers the target for 3 s: 30% slow, and Bleed while it moves away. | 2 [rogue] | Yes: a tether. |
| **Boss-tier:** Cursed Gauntlet | +20% card damage, and **no dodge**. This is the D29 trial as a choice you opt into. | boss | No (`dodge.enabled`). |
| **Boss-tier:** Glass Hourglass | Every slot's cooldown becomes a flat 3 s, so slow, big cards shine and fast ones lose their edge. Taking damage locks a random slot for 2 s. | boss | Small. |
| **Boss-tier:** The Unstable Core | Your Utility slot casts itself whenever it's ready, with a 30% shorter cooldown. You can't cast it by hand. | boss | Small (the auto-fire exists for the light attack). |
| **Boss-tier:** Soul-Stained Crucible | After an elite or mini-boss, you may remove a card (through `can_remove`) for +5% move speed and +10% max HP. Deck-thinning as a build. | boss or 3 | No (the removal list exists). |

**Left out:**
- Hand size, energy and resource costs, and draw speed: we have no resource system (GDD §4).
- Chronokeeper's +1 hand size.
- Lightning as an element: not in the slice.

**Forge** (from the same list): a Forge event kind. You give up 2 non-boss relics and pick 1 of 3 tier N+1 relics that share a tag with them (for example Fire + Dash relics). It's a targeted version of the altar (§4.7, row 5b), built in MAP4.

### 4.6 Branching map hooks (GDD §9; the map itself isn't designed here)

- **`sources`** already names the future map nodes (`merchant`, `curse_room`, `buff_room`, `mini_boss`), so a node only has to call the same "offer relics from source X" function the elite and relic rooms use.
- **`rarity`** (tier) lets later acts roll better relics, and act-end mini-bosses give the boss tier: "the hardest path is the most rewarding".
- **Curse rooms** ("usually both at once") offer a strong relic **plus a curse card** (D38 = A, 2026-11-04), not a relic with a curse block.
- **Merchant (director: several relics can be bought at once):** relics carry no price yet. When gold exists, a price comes from `rarity` in `run.json`, not per relic. MAP0 designs the merchant screen and gold income.
- The offer function takes (source, count, rng), filters by pool, source, owned relics and relics given up this run (no duplicates, D34 = C), and weights by rarity. Elite and relic rooms use it in BD2, and the map uses it later. At the cap (`relics.max_owned`) it still offers; the pick goes through the swap step.


### 4.7 All relic sources (director, 2026-11-04) [PROPOSED details]

**Director's direction (2026-11-04):** he likes the relic sources in Slay the Spire and The Last Flame, from his own summary:
- elites and bosses;
- the merchant, with shop-only relics;
- map events that trade something for a relic;
- treasure chests whose size changes the odds;
- rest-site and sacrifice options;
- a starting relic.

The idea for each source is credited to his summary. Anything about those games beyond it is "unsure". **All numbers and mechanics below are game-lead proposals**, logged in DECISIONS 2026-11-04.

**Starting relics, in his words:** he doesn't want players restarting runs until the RNG gives them what they hoped for. Once a player has **unlocked "starter" tier 1 relics**, they **choose one of the unlocked ones as part of their pre-run loadout**. There is no random opening offer.

| # | Source | How it works (proposal) | Exclusive relics? | Slice |
|---|---|---|---|---|
| 1 | **Elites, act-end mini-bosses** | Unchanged: elites give a tier 1-3 offer at the act's odds; act-end mini-bosses give the boss tier (MAP.md §4.5). | Boss tier: mini-bosses only. | BD2, MAP3 |
| 2 | **Merchant** | Stock is 3 relics. **The third slot only holds shop-only relics** (their `sources` is exactly `["merchant"]`); if none is eligible, it falls back to normal stock. A shop-expanding relic (+1 relic slot, or 1 free reroll per visit) is content, as a `merchant.*` modifier. The Last Flame's "spend trophies to research the shop" waits for between-run currency (GDD §8, open). | Yes: shop-only relics. | MAP2 |
| 3 | **Events ("?" node)** | A new data-driven node type `event`, in rooms 3-9. One event per visit, drawn from `data/events/*.json`, seeded and not repeated within a run. Each event is a short text with 2-3 choices. Every choice shows its costs plainly and is a list of outcomes from a closed set: `lose_hp`, `lose_max_hp`, `gain_max_hp`, `heal`, `gain_gold`, `lose_gold`, `gain_relic` (source and tier), `gain_curse`, `remove_curse`, `remove_card`, `sacrifice_relic`, `start_fight` (elite tier), `leave`. **The curse room and buff room become two event kinds** instead of separate room types. Text stays placeholder (the story role is dormant). | Yes: event-only relics (`sources` `["event"]`), usually with a trade-off. | MAP4 |
| 4 | **Treasure chests** | The relic stage (`relic_room`) gets a **chest size: small, medium or large** (weights 50/35/15). Size is shown on the map, so you can plan for it. Small uses the act's tier odds, medium the next act's row, and large is at least tier 2 using the act 3 row. Pick 1 of 3 or skip, as decided in D22. | No. | MAP1 |
| 5a | **Rest dig** (**D37 = A**, director 2026-11-04) | A relic (placeholder name "Gravedigger's Spade") adds a third rest action, **Dig**: pick 1 of 3 relics at the act's odds, instead of healing or removing a card. | The dig relic itself is event-only or shop-only. | MAP4 |
| 5b | **Sacrifice** | An **altar** event lets you give up a non-boss tier N relic, then pick 1 of 3 from tier N+1 (tier 3 stays tier 3). Some high-tier relics have a **`sacrifice_cost`** (1 or 2): to take one, you give up that many owned non-boss relics. Both reuse the BD2 give-one-up step and the "given-up relics never come back" rule. This lets you take weak relics early as fodder, which is his Last Flame point. A **Forge** variant (give up 2, get a tag-matched tier N+1 relic) comes from the Gemini list in §4.5. | Some `sacrifice_cost` relics. | MAP4 |
| 6 | **Starter relic (loadout)** | Tier 1 relics with `"starter"` in `sources`. ~~found nowhere else~~ They can also drop from their ordinary sources (D53 = B, director 2026-11-18). The loadout (3d) gets one **starter relic slot**, filled from the starter relics the profile has unlocked. Run 1 and the preset start have none. Unlock rules wait for meta-progression (GDD §8, §14 item 11), so 3d ships 2 per class unlocked by default, and the rest `locked` with "TBD". | Yes: starter relics. | 3d |

**Shared rules:**
- **No duplicates and no return:** every source skips relics you own or gave up. Sacrifices count as giving a relic up.
- **Cap 20:** every source goes through the swap step at the cap. Boss-tier relics can't be given up.
- **Curses are cards (D38 = A, director 2026-11-04):**
  - A curse card (`"curse": true`, slot set in data) is shuffled into one slot's mini-deck and does nothing, or something harmful, when it comes up. You dead-card swap past it.
  - Curse cards don't count toward the slot minimums.
  - They're removed like any card: at rest, at the merchant through card removal, or by a `remove_curse` event outcome. `can_remove` always allows removing a curse.
  - They never appear in card offers.
  - Not relics, so they don't touch the cap.
- **Counts:** more sources mean more relics, so MAP.md §4.5's targets stay (hunter 14-17, ignore route 6-8, cap 20 hard to reach) and the sim lowers weights or raises prices to hold them. Starter relics count toward the cap.
- **MAP2 relic picks (game-lead, 2026-11-06; DECISIONS "MAP2 split"):**
  - **Why:** the 6 BD2 relics give a Rogue 6 eligible relics and a Wizard 5, which is too few for a relic hunter's 6-8. MAP2 adds 7, so each class has 11.
  - **Pool** (elite, relic_room, merchant):
    - ASAP Notice [neutral, t1];
    - Severance Package [rogue, t2];
    - Paperwork Fire [wizard, t1];
    - Grading Curve [wizard, t2].
  - **Shop-only** (`["merchant"]`):
    - Liquidate Assets [neutral, t2, was t3]: tier 3 has weight 0 in act 1, so a tier 3 relic would never be stocked;
    - Request for Quotation [neutral, t1; placeholder name]: the shop expander, 1 free reroll per visit;
    - As Per the Attached Document [neutral, t2, re-sourced as shop-only].
  - Re-tier Liquidate Assets at MAP3 once acts 2-3 exist.
- **Content to add over MAP2-3d:**
  - about 3 shop-only relics;
  - about 6 event-only relics;
  - 2-3 curses;
  - about 3 `sacrifice_cost` relics;
  - the dig relic;
  - about 4 starter relics per class.

  This comes on top of MAP.md §4.5's list.


### 4.8 Candidates from the director's Gemini round 2 (2026-11-04)

Generated from a game-specific prompt. **Unscheduled candidates**, like the round-1 list in §4.5; slices pick from them (BD3, the boss-relic pass before MAP3, MAP4 events, 3d starters). Names are kept; the tone fits. "Fix" means I changed the rule to fit our systems.

**Tier 1-3**

| Name | Verdict | Rule as we'd build it | Tier, fit |
|---|---|---|---|
| ASAP Notice | keep | Movement slot base cooldown -15%. | 1, neutral |
| Standard Non-Disclosure | **keep (swap matters)** | A dead-card swap gives a 2 s armor buff. | 1, neutral |
| cc: All Staff | keep | Projectile cards fire +1 projectile in a narrow cone. | 1-2, wizard |
| Watercooler Chat | fix | Standing still inside your own Zone heals 1 HP/s (2 is a lot for 22 HP). | 1, wizard |
| Mandatory Team Bonding | keep, new code | Melee hits pull light enemies slightly toward you (shares the pull effect with Vortex Lens). | 1, rogue |
| Incidental Expense | fix | Ending Burn naturally leaves no damage to deal, so instead: **refreshing** a Burn deals the old Burn's remaining damage at once (refreshes waste damage today, D25). | 1, fire |
| Per My Last Email | keep | Casting from Attack: Single while its **next** card is a Primer applies Bleed (uses the visible next card). | 2, rogue |
| As Per the Attached Document | keep | A heavy hit takes 1.5 s off the Attack: AoE cooldown. | 2, neutral |
| Out of Office Reply | merge | Below 30% HP: knockback shockwave + 1 dodge charge, 15 s internal cooldown. Pick one of this, Controlled Panic (#8) and Adrenaline Vial. | 2, neutral |
| Circle Back | drop | The same as Exit Strategy (#4). | |
| Action Item | fix | No crit exists: casting a Payoff card gives +20% card damage for 3 s. | 2, neutral |
| Severance Package | **keep** | A Bleeding enemy that dies bursts (Bleed in an area). Pyre Insurance for the Bleed Out archetype. | 2, rogue |
| Overtime (Unpaid) | rename | Using your last dodge charge halves the Utility slot's current cooldown. Rename it, because L4 already uses the name. | 2, neutral |
| Synergy Workshop | merge | Burn and Bleed stack to 3. Kindling Jar (#5) covers Burn, so this becomes the Bleed version or a tier 3 "both". | 3, BD3 stacking |
| Bureaucratic Red Tape | fix | Casting a Keystone card stuns enemies in its area for 1.5 s ("root" doesn't exist; stun does). | 3, neutral |
| Performance Review | keep | A card cast within 0.5 s of its slot coming ready gets +30% effect. A skill relic. | 3, neutral |
| Liquidate Assets | keep, shop-only | +1% damage for every 50 gold you spend at the merchant this run. | 3, merchant only |
| Sinking Fund | keep | 10 light hits charge your next card cast to also fire a homing spark. A basic-attack bridge. | 3, neutral |
| The Glass Ceiling | keep, new code | You take damage from the same projectile spread at most once per second (counters the Fan of regrets; D36 left the volley as is, and this is the opt-in answer). | 3, neutral |
| Restructuring Plan | **move** | Not a relic: an altar choice (give up a tier 1 relic, remove 1 card through `can_remove`). Goes in the event list. | event |

**Boss tier** (for the boss-relic design pass before MAP3)

| Name | Verdict | Effect / drawback as we'd build it |
|---|---|---|
| The Micromanager | **keep** | See the next **two** cards in every slot, +25% card damage / no dead-card swap. |
| Corporate Buyout | **keep** | Light attacks fire a 3-pellet spread at +100% damage / every slot's base cooldown +3 s. The basic-attack build; "scales with relics" dropped as vague. |
| The Non-Compete Clause | keep | Each card cast takes 1 s off the other 4 slots' cooldowns / no light or heavy attacks. Corporate Buyout's mirror. |
| Brainstorming Session | fix | A ready slot shows 2 cards; the key casts the first, Shift + key casts the second (it replaces the swap; double-tap clashes with hold-to-aim) / max HP -25%. |
| Burnout Syndrome | fix | Burn ticks 2x faster and stacks to 10 (not infinite) / casting a Burn-tag card costs you 1 HP (2 is harsh at 22 HP). |
| Quarterly Downsizing | keep | Utility and Recovery slots are disabled; the other 3 slots' cooldowns are halved / no healing from cards. Card offers skip the disabled slots. |

**Starter relics** (3d; tier 1, `"starter"` in `sources`, may also have ordinary sources per D53 = B)

| Name | Class | Rule as we'd build it |
|---|---|---|
| Clock-In Punch | rogue | Fix ("shuffles" is unclear): a heavy hit makes your next Attack: Single swap free. |
| Hazard Pay | rogue | While you have bonus armor, Melee cards deal +15%. |
| Chasing Paper | rogue | A Dash card that passes through an enemy gives +30% move speed for 2 s. |
| Desk Lamp Catalyst | wizard | Light attacks travel 20% farther and nudge chasers back slightly. |
| Hot Desk | wizard | While you stand in your own Area or Zone, Projectile slots recover 10% faster. |
| Filing Cabinet | wizard | No dead-card swap penalty on the Utility and Movement slots. |

Which 2 per class start unlocked is decided at 3d.

**Events** (MAP4; they need these outcome types beyond §4.7's list: `chance` (a coin flip between outcome lists), `stat_mod` (a permanent run modifier, e.g. a slot cooldown or dodge charges), `rooms_buff` (a buff for the next N rooms), `next_room_add` (an extra elite in the next fight), `merchant_discount`, and `curse_card` (D38 = A)):
- **The Mandatory Exit Interview:** lose 15% HP for a tier 1 relic; or an elite fight for a tier 2 relic + gold; or leave.
- **The Broken Vending Machine:** pay gold for a 50% chance at a tier 2 relic; or lose 10 max HP for the relic + the "Property Damage" curse; or give up a tier 1 relic for an altar-grade offer.
- **The Performance Evaluation Altar:** destroy a tier 2-3 relic for -1 s base cooldown on both Attack slots; or -15 max HP for gold. Restructuring Plan (above) is a third choice here.
- **The Misplaced Supply Closet:** a tier 3 relic, but an extra elite shooter joins the next fight; or full heal for gold.
- **The Complacency Trap:** -1 dodge charge for -25% Recovery base cooldown (only offered if you have 2+ charges, so the Wizard keeps its one); or +10% move speed for 3 rooms.
- **The Internal Audit:** give up your highest-tier **non-boss** relic for 50% off at the next merchant; or an ambush fight at mini-boss strength.
- Gold amounts in the list (75, 100, 150) are big against our income (combat about 15); scale them at MAP4.

**Not taken up:** Gemini's offers to design cards, curse-card mechanics and the boss behaviour tree. Cards come through BD1/BD3 and the boss exists; curse cards are decided (D38 = A) and designed at MAP4.

---

## 5. Archetypes (Fire only, 4 per class)

Each archetype has a **core** (4-6 cards, the keystone marked), 2-3 relics that push it, and **one full legal deck** (at least 3 unique per slot, 15+ cards, only the class, Fire and Neutral pools). Those decks become `data/debug_decks/` presets (for example `--deck=rogue-kindling`), and the sim checks use them.

**Damage rule check for the new cards** (light hit 3, light DPS 5; Attack: Single base 1.0 s, Attack: AoE base 2.5 s; Burn = 2/s, counted over min(duration, cycle)). Every NEW Attack card passes on its **unconditional** damage:

| NEW card | Unconditional cast | Cooldown mod | Cycle | DPS | Pass? |
|---|---|---|---|---|---|
| `fire_fan_the_flames` | 10 + Burn (3 ticks, 6) | +0.5 | 3.0 s | 5.33 | yes |
| `fire_heat_sink` | 10 + Burn (3 ticks, 6) | +0.5 | 3.0 s | 5.33 | yes |
| `fire_slow_burn` (zone) | 2.5 x 8 ticks = 20 | +0.8 | 3.3 s | 6.06 | yes |
| `wizard_well_actually` | 13 | 0.0 | 2.5 s | 5.2 | yes |
| `rogue_drive_by` | 6 | +0.1 | 1.1 s | 5.45 | yes |
| `wizard_thesis_defense` | 7 | +0.3 | 1.3 s | 5.38 | yes |
| `wizard_footnotes` | 4 x 1.8 = 7.2 | +0.2 | 1.2 s | 6.0 | yes |
| `rogue_open_a_vein` | 6 | +0.1 | 1.1 s | 5.45 | yes |
| `rogue_paper_cuts` | 4 x 1.5 = 6 + Bleed (2 ticks, 2) | +0.3 | 1.3 s | 6.15 | yes |

These are the numbers worked out on paper; BD1/BD3's content test (`CardDamageRule`) is the real gate. The rule is the gate: BD1 sets the final numbers so every new Attack card passes **without** its conditional bonus. Area cards hit several enemies, which the single-target rule doesn't credit; that's an existing property of the rule, not something BD0 changes.

### Fire Rogue

**R-A. Kindling** ("set it alight, then make it worse"). *Plays like:* spread Burn wide with cheap area cards, then cash it in on clusters. Damage is mostly Burn ticks and the payoff. Slice: **BD1**.
- Core: `fire_fan_the_flames` **NEW, Keystone** (Attack: AoE, cooldown +0.5. Area r3.0, 10 fire, applies Burn 4 s. **If the target is Burning: +10 fire and its Burn refreshes to 5 s.**) · `fire_kindling` **NEW, Primer** (Utility. For 8 s, Burn you apply ticks for +50%. New stat `status_damage_mult.burn`.) · `fire_ember_whatever` · `fire_fine_burn_then` · `fire_wall` · `fire_blaze_and_bail`.
- Relics: Pyre Insurance, Smoldering Grudge, Kindling Jar.
- Deck (15): single `fire_ember_whatever`, `rogue_quick_slash`, `rogue_overhand_whatever` · AoE `fire_fan_the_flames`, `fire_fine_burn_then`, `fire_wall` · utility `fire_kindling`, `fire_hot_head`, `neutral_deep_sigh` · movement `fire_blaze_and_bail`, `rogue_ugh_fine_moving`, `neutral_backward_leap` · recovery `neutral_healing_potion`, `rogue_nap_time`, `neutral_regeneration`.

**R-B. Hit and Run** (Hearthstone's Combo idea, in real time). *Plays like:* dash in, hit hard in the 2 s after, dash out. Damage is mostly the Attack: Single slot. The risk: every offensive dash spends your escape. Slice: **BD1**.
- Core: `rogue_drive_by` **NEW, Keystone, Payoff** (Attack: Single. Cone 6 physical, cooldown +0.1. **If you cast a Movement card in the last 2 s: +12 physical and knockback 3.**) · `rogue_momentum` **NEW, Primer** (Movement. Dash 4 m, pass-through. **Primes: your next Attack: Single within 3 s has no cooldown.**) · `rogue_lunge_strike` · `rogue_ugh_fine_moving` · `rogue_quick_slash` · `rogue_not_my_problem`.
- Relics: Second Wind, Exit Strategy, Controlled Panic.
- Deck (16): single `rogue_drive_by`, `rogue_quick_slash`, `rogue_flurry` · AoE `rogue_everyone_calm_down`, `neutral_shrug_bomb`, `fire_fine_burn_then` · utility `rogue_not_my_problem`, `fire_hot_head`, `neutral_deep_sigh` · movement `rogue_momentum`, `rogue_lunge_strike`, `rogue_ugh_fine_moving`, `neutral_backward_leap` · recovery `neutral_healing_potion`, `rogue_nap_time`, `neutral_leech`.

**R-C. Bleed Out.** *Plays like:* many small cuts that stack Bleed, then one cut that cashes them all in. Physical, so armor matters, not resistance: the answer to the fire-resistant golem. Slice: **BD3** (needs stacking and `detonate_status`).
- Core: `rogue_open_a_vein` **NEW, Keystone** (Attack: Single. Cone 6 physical, cooldown +0.1. **Detonates Bleed: deals its remaining damage x2 at once.**) · `rogue_paper_cuts` **NEW** (Attack: Single. 4 hits of 1.5, cooldown +0.3, each adds a Bleed stack.) · `rogue_bad_influence` **NEW** (Utility. For 6 s your Bleeds tick 50% faster. It also gives the Rogue a 4th Utility card, so Rogue Utility slots can finally differ.) · `rogue_bleed_slash` · `rogue_flurry`.
- Relics: Second Wind, Serrated Excuse (**extra sketch**: Bleed stacks to 5), Smoldering Grudge's Bleed twin (later).
- Deck (16): single `rogue_open_a_vein`, `rogue_paper_cuts`, `rogue_bleed_slash`, `rogue_flurry` · AoE `rogue_everyone_calm_down`, `neutral_shrug_bomb`, `fire_fine_burn_then` · utility `rogue_bad_influence`, `rogue_not_my_problem`, `neutral_deep_sigh` · movement `rogue_lunge_strike`, `rogue_ugh_fine_moving`, `neutral_backward_leap` · recovery `neutral_leech`, `neutral_healing_potion`, `neutral_regeneration`.

**R-D. Grudge Brawler** (the basic-attack archetype; GDD §4a goal 4). *Plays like:* the light and heavy attacks do the work; cards keep you alive and buy windows. **Only viable with its relics**, by design: without them it's the no-card run the GDD rules out. Slice: **BD3**.
- Core: `rogue_warm_up` **NEW, Keystone** (Utility. For 6 s, light attacks 30% faster and heavy cooldown -30%.) · `rogue_everyone_calm_down` · `rogue_shadow_step` · `rogue_not_my_problem`.
- Relics: Spite Knuckles, Heavy Sigh, Muscle Memory, Overtime (Unpaid).
- Deck (15): single `rogue_quick_slash`, `rogue_overhand_whatever`, `fire_ember_whatever` · AoE `rogue_everyone_calm_down`, `neutral_shrug_bomb`, `fire_fine_burn_then` · utility `rogue_warm_up`, `rogue_not_my_problem`, `neutral_deep_sigh` · movement `rogue_shadow_step`, `rogue_ugh_fine_moving`, `neutral_backward_leap` · recovery `neutral_healing_potion`, `rogue_nap_time`, `neutral_regeneration`.

### Fire Wizard

**W-A. Controlled Burn** (zone control). *Plays like:* lay fire on the ground and fight inside it; area cards hit harder while a Zone is up. Damage is mostly Zones and Burn. Slice: **BD1**.
- Core: `fire_heat_sink` **NEW, Keystone, Payoff** (Attack: AoE at the aim point, max range 8. Area r2.5, 10 fire, Burn 4 s, cooldown +0.5. **While one of your Zones is active: +10 fire.**) · `fire_slow_burn` **NEW** (Attack: AoE. A circle Zone r2.5 at the aim point for 4 s, 2.5 fire every 0.5 s, Burn 100%, cooldown +0.8.) · `fire_wall` · `fire_fireball` · `wizard_borrowed_focus`.
- Relics: Lingering Embers, Pyre Insurance, Grading Curve.
- Deck (16): single `fire_flaming_nonsense`, `wizard_bolt_volley`, `wizard_overqualified_bolt` · AoE `fire_heat_sink`, `fire_slow_burn`, `fire_wall`, `fire_fireball` · utility `wizard_borrowed_focus`, `fire_hot_head`, `wizard_ward` · movement `wizard_sideways_blink`, `wizard_tactical_hover`, `neutral_backward_leap` · recovery `neutral_healing_potion`, `neutral_leech`, `neutral_regeneration`.

**W-B. Thesis** (stacking charge). *Plays like:* fast multi-shot cards build Charge, and one big bolt spends it. Damage is mostly Attack: Single, in spikes. Slice: **BD3** (needs stacking and `scale`).
- Core: `wizard_thesis_defense` **NEW, Keystone** (Attack: Single. Projectile 7 neutral, cooldown +0.3, **+1.5 per Charge, consumes all Charge** (max 10).) · `wizard_footnotes` **NEW, Primer** (Attack: Single. 4 hits of 1.8, cooldown +0.2; the cast gives you 2 Charge.) · `wizard_bolt_volley` · `fire_flaming_nonsense` · `wizard_borrowed_focus`.
- Relics: Paperwork Fire, Extra Credit (**extra sketch**: every 5th card projectile fires twice), Hot Streak.
- Deck (16): single `wizard_thesis_defense`, `wizard_footnotes`, `wizard_bolt_volley`, `fire_flaming_nonsense` · AoE `wizard_arcane_nova`, `fire_fireball`, `neutral_shrug_bomb` · utility `wizard_borrowed_focus`, `neutral_deep_sigh`, `wizard_footwork_allegedly` · movement `wizard_sideways_blink`, `wizard_tactical_hover`, `neutral_backward_leap` · recovery `neutral_healing_potion`, `neutral_leech`, `neutral_regeneration`.

**W-C. Departure Lounge** (blink-kiting). *Plays like:* every escape leaves a present behind, and area cards hit harder right after a blink. Damage is split between Movement leftovers and the AoE slot. Slice: **BD1**.
- Core: `wizard_parting_gift` **NEW, Keystone** (Movement. Blink 5 m, invulnerable. **Leaves a delayed blast at your start point**: area r2.2, 10 fire, 0.6 s telegraph.) · `wizard_well_actually` **NEW, Payoff** (Attack: AoE. Area r3.0 around you, 13 neutral, cooldown 0. **If you cast a Movement card in the last 1.5 s: +8 and knockback 6.**) · `wizard_footwork_allegedly` · `wizard_sideways_blink` · `wizard_tactical_hover`.
  - Engine note: a delayed `aoe` locks its centre at the aim point today (`EffectTemplates.gd:328`). Parting Gift needs a small generic `anchor: "caster"` param.
- Relics: Exit Strategy, Second Wind, Controlled Panic.
- Deck (16): single `wizard_overqualified_bolt`, `wizard_bolt_volley`, `fire_flaming_nonsense` · AoE `wizard_well_actually`, `wizard_arcane_nova`, `fire_fireball` · utility `wizard_footwork_allegedly`, `wizard_borrowed_focus`, `neutral_deep_sigh` · movement `wizard_parting_gift`, `wizard_sideways_blink`, `wizard_tactical_hover`, `neutral_backward_leap` · recovery `neutral_healing_potion`, `neutral_regeneration`, `neutral_leech`.

**W-D. Ward Battlemage** (a caster that stands in close). *Plays like:* armor up, stay in the crowd, punish what hits you. Damage is AoE plus retaliation. The squishy class fighting up close is the risk. Slice: **BD3** (needs card triggers).
- Core: `wizard_spiteful_ward` **NEW, Keystone** (Utility. +25 armor for 4 s; **while it lasts, each hit you take releases a 6-neutral nova r2.5**, 0.5 s internal cooldown.) · `wizard_ward` · `wizard_arcane_nova` · `neutral_leech` · `fire_fine_burn_then`.
- Relics: Thermal Ward, Heavy Sigh, Grading Curve.
- Deck (15): single `fire_ember_whatever`, `wizard_overqualified_bolt`, `fire_flaming_nonsense` · AoE `wizard_arcane_nova`, `fire_fine_burn_then`, `neutral_shrug_bomb` · utility `wizard_spiteful_ward`, `wizard_ward`, `fire_hot_head` · movement `wizard_sideways_blink`, `wizard_tactical_hover`, `neutral_backward_leap` · recovery `neutral_leech`, `neutral_healing_potion`, `neutral_regeneration`.
- **Superseded in part by the director's direction (2026-11-20, D54 = A; GDD §4a).** The "punish what hits you" idea above is the BD3b build, and it plays like a standard Wizard with a bar (BD3b playtest). W-D becomes a **melee Wizard, a "spellblade"**:
  - it's tankier than the standard Wizard;
  - it dives into packs on purpose, and the ward pays off from that;
  - it gets short-range single and AoE bursts that do slightly more than the ranged versions;
  - a key relic turns the light and heavy attacks into melee.

  **D56 = A (director, 2026-11-28):** no rework of the deck. This spellblade design becomes the **Battlemage subclass** (GDD §6), built with the subclasses in Milestone 4; BD3c is dropped. The `wizard-ward-battlemage` deck stays as it plays. **Starting values [PROPOSED]** for that subclass (game-lead, 2026-11-20; DECISIONS "D54 recorded"):
  - **Burst range.** About melee range, at most 2.5 m, the Rogue's heavy reach (`data/attacks.json`: Rogue light 1.8 m, heavy 2.4 m). Single-target bursts are a short cone or arc. AoE bursts are an area around you.
  - **"Slightly more" damage.** +15% over the comparable ranged card on its unconditional damage (a band of +10% to +20%). `CardDamageRule` still applies.
  - **The ward pays off from closing in, not only from being hit.** While the ward is up, the nova also fires when you dash or blink into enemies, or when at least 2 enemies are within 2.5 m. It keeps the 0.5 s internal cooldown.
  - **"Tankier".** It comes from the kit, because there's no per-archetype stat:
    - more armor and damage reduction on the ward cards;
    - damage reduction while enemies are close;
    - Thorned Boundary and Sick Day.

    A Wizard subclass passive can carry it later (GDD §6, if the director wants a Battlemage subclass).
  - **Key relic (working name "Hands-On Approach").** A Wizard boss-tier relic. Your light attack becomes an arc of 2.0 m, 1.8 neutral (ranged 1.5 x 1.2). Your heavy becomes a burst around you, r2.5, 6.5 neutral (ranged 5.5 x 1.2). Both keep the Wizard's wind-up and cooldowns.
    - It's offered through the boss-tier pool, not as a starter, so ranged stays the default for new players (GDD §5).
    - It needs one generic engine hook: a relic stat that replaces the class's light and heavy attack definitions from `data/attacks.json`.
  - **Bot.** The kiting `PlanPolicy` can't measure a melee build. A close-range mode (D54's old option B) becomes required work.

**Shared Fire cards.** Fire cards are in both classes' pools, so `fire_fan_the_flames`, `fire_kindling`, `fire_heat_sink` and `fire_slow_burn` show up for both. That's intended: a Wizard can drift into Kindling, and a Rogue into Controlled Burn.

**Availability (feeds 3d and D23):** today every card is `starter`. Default for the new cards: **keystones are `reward`, everything else `starter`.** Keystones are found during a run, or planned in a loadout (3d's plan list), and the debug decks give them to testers. 3d adds the field itself; until then it's a label in this doc.

---

## 6. Slot decisions: how timing, cooldowns and the swap start to matter

- **Timing.** A payoff is worth twice as much while its condition is live, so pressing it blindly wastes it. Kindling holds Fan the Flames until a group is Burning. Hit and Run casts Drive-By inside the 2 s after a dash. Controlled Burn lays a Zone before Heat Sink.
- **Reading cooldowns.** The next card is always visible (GDD §4). With primes, the player plans a pair ("Momentum is up next in Movement, and Drive-By in Single, so dash then stab"). The cooldown bar becomes a countdown to a combo, not to "more damage".
- **The dead-card swap earns its place** (the director's 2026-11-02 note): an off-plan card in front of the keystone is worth swapping past, and a payoff whose condition can't come true soon (no Zone up, nothing Burning) is worth cycling. No rule change is needed; the swap stays as it is (GDD §4 says don't change it yet).
- **Slots pull against each other.** In Hit and Run, the Movement slot is both offense and an escape, with only 1-2 dodge charges as backup (§8). In Kindling, the Utility slot feeds Burn instead of shortening cooldowns.
- **Scaling with the deck.** `deck_count_at_least` lets a later card say "if your deck holds 6+ Burn cards", which makes reward picks matter for the plan (Monster Train's clan-focused drafting is the feel I'm after; I'm unsure of its exact card wording).

---

## 7. Readability

- **Tag chips:** a card shows up to 3 tag chips (keywords first, then derived tags) under its name. In slots, a small icon row; in reward offers and the pause card view, text chips. Data: `keywords.json` gives the display names.
- **Condition line:** `CardSummary` gets one more line type: "If Burning: +9 fire". It's built from the `condition` block and the UI strings in `run.json` (`ui.effect.condition.*`), so no card text is hardcoded.
- **Live glow:** a slot glows when its card's condition is live: a target condition counts if at least one enemy inside the card's preview area meets it (the same shape the hold-to-preview draws); a caster condition when it's true. The glow uses the card frame colour, brighter. It's the "now!" cue.
- **Primed state:** a primed slot shows a small marker (an arrow chip) and the remaining window as a thin bar.
- **Stacks:** stacking statuses show a count next to the status cue on the enemy (BD3).
- **Relics:** the HUD chip row and trigger flash (§4.4).
- **Reward screen:** cards with the Keystone keyword get a "Keystone" chip; 3d's "On your plan" highlight sits next to it.
- All of this reuses `CardSummary` and the existing frame colours; ux-designer owns the look.

---

## 8. The dodge and Movement cards (director, 2026-11-02: D29 = B)

The dodge-off trial ended: the director found the game less fluid and fun without it. **The dodge is back on Space with Rogue 2 and Wizard 1 charges, Movement cards move to Ctrl, and enemy attacks and telegraphs get a little faster** (slice H3). What that means here:

1. **One pure escape card per deck is a recommendation, not a deck rule.** The legal archetype decks in §5 keep theirs anyway; nothing needs to change.
2. **Offensive Movement can lean harder into damage.** Hit and Run's Momentum and Departure Lounge's leftovers can be tuned as offense first; the dodge covers emergencies, with only 1-2 charges.
3. **Movement cooldowns stay as they are.** The D29 sub-question about them is moot with the dodge back.
4. **The plan-aware bot (§2) dodges** with its charges and can spend Movement offensively; the "no offensive Movement below 50% HP" rule is dropped.

(The first version of this section, written for the dodge-off trial, is in git history at commit 0ddd630.)

---

## 9. Content budget and slices

Each slice should fit one sitting and gets the full loop (gameplay-dev -> ux-designer -> qa -> playtester -> tech-writer -> close) and a `playtest-YYYY-MM-DD-<slice>` tag. Slices are tied to mechanics, not specific cards: if a card doesn't work, swap it for another card using the same mechanic.

| Slice | Engine | Content | Gate |
|---|---|---|---|
| **BD1: synergy core** | derived tags + `keywords.json`; effect `condition` (`target_has_status`, `cast_within`, `zone_active`); `CombatEvents` autoload with `card_cast` + cast history; primed buff (`consume_on_cast`, `charges`); stat `status_damage_mult.<id>`; `aoe` `anchor: "caster"` | 8 NEW cards (R-A, R-B, W-A, W-C); 4 debug decks; tag chips, condition line, live glow, primed marker (ux) | plan-aware bot; removal pain, fingerprint spread, parity reported (informational) |
| **BD2: relics** | rest of `CombatEvents` (`hit_landed` with origin, `status_ended` with reason incl. `owner_died`, `enemy_killed`, `attack_fired`, `dash_ended`, `player_damaged`); `RelicManager`; relic loader + validator; `RunState.relics` + save; relic offers (elite, relic room; cap 10); recursion guard | 7 relics incl. Pyre Insurance; HUD relic row, relic offer panel (ux) | relic-aware bot; checks rerun with relics; no-card check still holds |
| **BD3: depth 2** | stacking statuses + `per_stack`; `scale`; `detonate_status`; card triggers on buffs; conditions `self_stacks_at_least`, `deck_count_at_least`, `hp_below` | R-C, R-D, W-B, W-D (about 9 NEW cards); the other 8 relics; stack counts on enemies (ux) | checks become **gating** after tuning; Grudge Brawler parity row |
| BD4+ (later) | `spread_status`, cross-element hooks when Water lands (M4) | more archetypes, curse relics (with the map) | — |

**Budget so far:** about 17 new cards, 15 relics (+2 extra sketches), 2 new effect types, 6 condition types, 1 autoload, 1 manager.

**Order (director, 2026-11-02: D24 = A, D28 = A):** BD0 -> H3 (dodge return) -> MAP0 -> PL3 -> **BD1 -> BD2** -> first map build -> 3d -> BD3. BD2 sits before the map build so map nodes can offer relics from day one.

**Split 2026-11-09 (director feedback, below):** BD3 becomes **BD3a, physical Rogue** (run next after MAP3) and **BD3b, Wizard depth** (the rest of BD3, where BD3 was). See §9a. BD3b is designed in §14 (2026-11-18).

## 9a. BD3a: physical Rogue builds (director feedback, 2026-11-09) [PROPOSED details]

**The director's report** (a three-act run as a physical/Bleed Rogue, 2026-11-09): combat felt good, but there are far too few physical and Bleed cards to build around. About half his relics were pointless because they're Fire/Burn. He was "constantly rejecting (and pruning) fire/burn options instead of choosing new things", and he felt "trapped into doing a fire/burn focus". He wants this fixed as a priority, so playtests show real build variety.

**What the data shows (2026-11-09):**
- **Cards:** only one card in the game applies Bleed (`rogue_bleed_slash`).
- **Card offers:** offers draw evenly across a Fire Rogue's pools: Rogue 12, Fire 11, Neutral 7. So about **37% of card offers are Fire** (11 of 30), however many physical cards he has picked.
- **Rogue slot gaps:** the Rogue pool has 1 Attack: AoE card, 1 Utility card and 1 Recovery card.
- **Relics:** 8 relics can come from an elite or a relic room for a Fire Rogue. **5 of the 8 need Burn:** Pyre Insurance, Smoldering Grudge, Lingering Embers, Heavy Sigh, and Spite Knuckles (the Rogue's own relic sets targets Burning). One is Bleed (Severance Package), one reads either status (Second Wind), and one is generic (ASAP Notice).
- **Basic attacks:** the element's 20% Burn chance on light and heavy attacks keeps Burn relics firing a little in any build. That's why they look relevant while doing nothing for the plan.

**Fix: pull R-C Bleed Out and R-D Grudge Brawler (§5) forward from BD3, and add enough content that Fire isn't the default.**

**Engine (sitting A), from §3.4 and the BD3 row of §9:**
- stacking statuses (`stacking.max_stacks`, default 1, so nothing changes until data or a stat says so);
- `status_max_stacks.<id>` read through `StatModifiers`;
- damage-over-time ticks multiplied by stacks;
- `detonate_status` (deal the remaining ticks x N at once and remove the status);
- `status_tick_rate.<id>` (Bad Influence);
- stack counts shown on enemies (ux).
- **D25 = A holds:** Bleed and Burn still don't stack by default. Stacking comes only from a keystone card or a relic, as below.

**Cards: 8 new Rogue cards, all physical, filling the Rogue's thin slots.** The Rogue pool goes 12 -> 20, and a Fire Rogue's Fire share of card offers drops from about 37% to about 29% (11 of 38). Numbers are starting points; `CardDamageRule` is the gate on unconditional damage, as in BD1.

| Card | Slot | Sketch | Archetype | From |
|---|---|---|---|---|
| `rogue_open_a_vein` **Keystone, Payoff** | Attack: Single | Cone 6 physical, cooldown +0.1. Detonates Bleed: its remaining damage x2 at once. | R-C | §5 |
| `rogue_paper_cuts` | Attack: Single | 4 hits of 1.5, cooldown +0.3; each hit applies Bleed (adds a stack when stacking is on). | R-C | §5 |
| `rogue_bad_influence` **Keystone, Primer** | Utility | For 6 s, your Bleed stacks to 5 and ticks 50% faster. **Changed from §5** (it only sped up ticks): D25 = A lets only keystones and relics make Bleed stack, so the archetype needs a keystone that does. | R-C | §5, changed |
| `rogue_warm_up` **Keystone** | Utility | For 6 s, light attacks 30% faster and heavy cooldown -30%. | R-D | §5 |
| `rogue_cut_corners` **NEW** | Attack: AoE | Spin r2.5 around you, physical, applies Bleed to everything hit. | R-C | new, 2026-11-09 |
| `rogue_knife_drawer` **NEW** | Attack: AoE | Throw 5 knives in a fan, each a small physical hit that applies Bleed. The ranged option for a Bleed deck. | R-C | new, 2026-11-09 |
| `rogue_excuse_me` **NEW** | Movement | Dash 4 m with pass-through; every enemy passed through starts Bleeding. | R-C / R-B | new, 2026-11-09 |
| `rogue_blood_money` **NEW** | Recovery | A heal plus a few seconds of Leech, so a physical deck has a Rogue Recovery card besides Nap Time. | any | new, 2026-11-09 |

Names are placeholders; story is dormant, so the names and flavour text follow the existing tone. Every new card uses the existing templates (cone, aoe, projectile, dash, heal, apply_status, buff). Only `detonate_status` and the stacking stats are new code.

**Relics: 6 new non-Fire relics plus one retheme.** With these, Burn needs 4 of the 14 elite and relic-room relics a Fire Rogue can see (29%, down from 5 of 8, 62%).

| Relic | Pool, tier | Rule | From |
|---|---|---|---|
| Serrated Excuse | rogue, 2 | Your Bleed stacks to 5. | §5 |
| Salt in the Wound **NEW** | rogue, 1 | Your cards deal 25% more damage to Bleeding enemies. Smoldering Grudge's Bleed twin, which §5 said would come later. | §5 "twin" |
| Per My Last Email | rogue, 2 | An Attack: Single hit applies Bleed 3 s if you cast a Primer in the last 6 s. (Revised in BD3a: no Attack: Single card is a Primer, so the "next card" reading could never fire. DECISIONS "BD3a sitting B".) | §4.8 |
| Chasing Paper | rogue, 1 | A Dash card that passes through an enemy gives +30% move speed for 2 s. | §4.8 |
| Muscle Memory | neutral, 1 | Each light hit takes 0.15 s off the heavy attack's cooldown. | §4.5 L3 |
| Overtime (Unpaid) | neutral, 2 | Light attacks 25% faster; card cooldowns 10% longer. | §4.5 L4 |
| **Spite Knuckles (retheme)** | rogue, 1 | Every 4th light hit **sets the target Bleeding** (was: Burning). It's the Rogue's own relic and the Grudge Brawler's, so it shouldn't push Fire. | shipped BD2, changed |

Chained Anchor (a tether) stays out because it needs new code.

**Debug decks:** `rogue-bleed-out` and `rogue-grudge-brawler`, from the §5 lists with the new cards swapped in. A legal deck still needs 3 unique cards per slot, using only Rogue, Fire and Neutral cards. The Bleed Out deck should need no more than 2 Fire cards, against 1 in today's §5 list.

**Not in BD3a:** the Wizard's non-Fire archetypes (W-B Thesis, W-D Ward Battlemage), `scale`, card triggers, the extra conditions, Exit Strategy and the other BD3 relics. They stay in **BD3b**. The Wizard has the same "trapped in Fire" problem, so it's a candidate to move up next.

**Card offers lean toward your build (D43, director's call).** Content alone only takes the Fire share from about 37% to about 29%, because offers draw evenly across pools. The real lever is how offers are weighted, which is GDD §9 design and needs the director. If he picks B or C, it's built in BD3a sitting B.

**MAP3b note:** tier 3 and boss-tier relics, and the rare and legendary cards, must cover Bleed and basic attacks as well as Burn. Fire mustn't be the only route to the strong rewards. **Designed in §12 (2026-11-12).**

---

## 10. Sources

No web access was used. "Confident" means I know the mechanic well; "unsure" means I'm not certain how that game does it, so the idea is ours.

| Idea here | From | How sure |
|---|---|---|
| Relics: passive, run-scoped, from elites/rest/shops, some with downsides (Overtime, curse relics) | Slay the Spire | Confident |
| Payoff on a status (Fan the Flames: "if Burning, hit again") | Slay the Spire's Bane ("if the enemy is Poisoned, deal the damage again") | Confident |
| Stacking DoT, cashing it in (Kindling Jar, Open a Vein) | Slay the Spire's Poison and Catalyst | Confident; detonate is our twist |
| Stacking self-scaler (Charge) | Slay the Spire's Strength; also Hearthstone's Spell Damage (`status_damage_mult`) | Confident |
| "Next Attack" primes (Momentum) | Slay the Spire's Double Tap | Confident |
| `cast_within` (Drive-By, Well, Actually) | Hearthstone's Rogue Combo ("bonus if you played another card first this turn") | Confident |
| On-death triggers (Pyre Insurance, Second Wind) | Monster Train's death-triggered abilities | Fairly sure the keyword is "Harvest"; the trigger idea is certain |
| Clan-like focus: reward picks steer toward a plan (`deck_count_at_least`) | Monster Train's primary and allied clans | Confident about clans; unsure about specific card wording |
| Threshold statuses (a status that matters at N stacks) | Gwent's Bleeding/Poison-style statuses | Unsure of the exact rules |
| Gear-shaped decks, many small synergies | Erannorth Chronicles | Unsure; I don't know its mechanics well enough to borrow specifics |
| Burn explosion on expire or death | The director (citing The Last Flame) | The idea is his; unsure how The Last Flame does it |

**Optional:** a research digest on the director's four favourites (Erannorth Chronicles, Gwent, Slay the Spire, Monster Train) would firm up the "unsure" rows. It needs web access, which BD0 doesn't use. It's offered in OPEN_ITEMS, not scheduled.

---

## 11. Questions for the director (answered 2026-11-02)

- **D22 = C, in his wording:** 6-8 relics for a relic hunter, hard cap 10; sources are a merchant (several at once with gold), a dedicated relic stage, and elites. §4.1.
- **D34 = C (2026-11-04), over three acts:** grows with the run, hard cap 20, swap at the cap, no duplicates. **Revised the same day:** relic tiers 1/2/3/boss with odds rising per act; elites always a relic, never cards; boss-tier relics only from the act-end mini-bosses (2 per run), which also offer 3 rare / 3 legendary cards; rare cards from act 2, legendary from act 3. §4.1, `docs/MAP.md` §4.5.
- **D24 = A:** BD1 synergy core, then BD2 relics, before 3d. §9.
- **D25 = A:** no base stacking for Burn and Bleed; relics, keystones and potential passive nodes can allow it. §3.4.
- Follow-up **D30 = A** (director, 2026-11-03): rest rooms and card reward screens don't offer relics. He may also remove the rest-room heal altogether (GDD §9); MAP0 proposes what a rest node offers.

---

## 12. MAP3b: rare and legendary cards, tier 3 and boss-tier relics (game-lead design pass, 2026-11-12) [PROPOSED details]

The content MAP.md §4.5 asks for, written so that **Bleed and basic attacks get as many strong rewards as Burn** (§9a, the director's 2026-11-09 feedback, D48 = A). Every number is a starting value in data. Names and flavour are placeholders until story is active. Logged in DECISIONS "MAP3b design pass".

### 12.1 Rules this pass sets

- **Counting rule.** MAP.md §4.5's "5+ rare and 4+ legendary per class pool" is read as both of these:
  - **Eligible set:** each class + element (class + Fire + Neutral) sees at least 5 rare cards, at least 4 legendary cards and at least 6 boss relics.
  - **Class pool first:** at least half of each class's eligible rare and legendary cards come from the class's own pool. Fire alone must never fill a top-tier offer, which is the director's priority.
- **Retag or new: all new.** No existing card changes rarity. Retagging BD3a's Bleed commons would take them out of act 1 offers, which is the opposite of what the director asked for. Retagging Fire commons would shrink the Fire Wizard's act 1 options before BD3b gives the Wizard anything else. Every common stays common. (The ROADMAP default allowed up to 2 retags per pool. Using none is within it.)
- **How rarity works with the rules already built:**
  1. Each offer slot first rolls a rarity from `cards.rarity_weights` for the act (MAP.md §4.5: act 1 common 100; act 2 80/20; act 3 62/30/8).
  2. It then draws a card of that rarity with today's weights: unowned 4, owned 1, the D43 = B lean, and D47 = B (pruned cards never come back).
  3. If no eligible card of that rarity is left, the slot falls to the next rarity down (legendary -> rare -> common). It never goes up.
  - The mini-boss card offer fixes the rarity: rare after act 1, legendary after act 2. It uses the same fall-down rule, and the lean still applies. Rejects work as normal (D35 = A).
  - Merchant card stock uses the act's rarity weights. Prices come from `merchant.card_prices` (below).
- **Boss relics:**
  - pick 1 of 3, **no skip**;
  - at the cap, the pick goes through the give-one-up step, where Cancel goes back to the boss offer instead of leaving it;
  - they can't be given up (shipped rule);
  - the second offer excludes only the relic you own, so the 6 per class leaves 5 to draw 3 from.
- **Card prices (`merchant.card_prices`), at the three-act relic scale 80/120/170:** common 55, rare 85, legendary 125. Each is below the matching relic tier (tier 1 80, tier 2 120, tier 3 170). ~~The one-act run scales them by the same 0.75 as the relics: 40/65/95.~~ **Corrected at sitting A:** no one-act price scaling exists in code (`--acts=1` already uses 80/120/170 for relics), so the one-act run uses the same 55/85/125 (DECISIONS "MAP3b sitting A triage"). The sim tunes them under D41 = B (income first).
- **Bot-safe rule (SIM1).** Every relic and card here keeps every slot, both attacks and the dodge usable. No auto-cast, no disabled slot, no dodge loss. That's why Cursed Gauntlet, Quarterly Downsizing, The Unstable Core, Glass Hourglass and Brainstorming Session are **not** taken in this pass: each one needs bot rules, input rules or ux work this slice doesn't have. They stay candidates (§4.5, §4.8).

### 12.2 New code (all in gameplay-dev sitting A)

Everything not on this list uses stats, events, templates and conditions that already ship. The "proof" column names shipped data that already uses it.

| Item | Why | Used by |
|---|---|---|
| Card `rarity` (`common` default, `rare`, `legendary`), `cards.rarity_weights` per act, the per-slot roll and fall-down | MAP.md §4.5 | all of §12.3 |
| The mini-boss reward: boss-relic offer (no skip; Cancel at the cap returns to it), then the fixed-rarity card offer | MAP.md §4.5 | §12.5 |
| `merchant.card_prices` by rarity, replacing `card_price` | D41 = B | merchant |
| Stat `attack_damage_mult.<light|heavy>`, read by `AttackController` on the attack's hit | the basic-attack boss relics | Corporate Buyout, The Non-Compete Clause |
| Stat `dead_card_swap_locked` (above 0 = the swap is refused), read by `CardSlotController`; `PlanPolicy` must not try a refused swap | The Micromanager | The Micromanager |
| **Verify, then allow if needed:** cards may use the `reduce_cooldown` template (relics already do: Muscle Memory) | two new cards | Knuckle Sandwich, Golden Handshake |
| **Common only in pool-filled decks.** Random starting slots, the arena Player and the bot sim fill slots from every card in the owned pools (`CardSlotController._owned_card_ids_for_slot`, DECISIONS "BD1-B"). They take only `common` cards. Preset decks that list a card, and `--full-deck` (a debug flag), keep everything. | no legendary in an opening deck; the SIM1 floors and the hashes keep measuring the same decks | every rare and legendary |
| **Stack ceiling in data:** `stacking.hard_cap` in `data/statuses.json` (10 for Bleed and Burn) clamps the stat-raised cap. | Serrated Excuse +4, Blood Oath +9, Bad Influence and Thousand Memos would add up past 20 Bleed stacks before an x3 Exsanguinate | Blood Oath, Burnout Syndrome |
| **Verify:** a primed buff applied by a relic is consumed by a later card cast (not shipped yet: primes have only come from cards) | Sabbatical Fund | Sabbatical Fund |
| **Verify:** projectiles spawned by a relic trigger follow the aim, not the body's facing | Tenured Professor, Endowed Chair, Sinking Fund, cc: All Staff | those four |

**Shipped mechanisms this pass relies on** (no new code):
- `buff` on any stat with a reader:
  - `status_max_stacks.<id>` and `status_tick_rate.<id>`: Bad Influence;
  - `attack_interval.light` and `attack_cooldown.heavy`: Warm Up;
  - `move_speed`: Chasing Paper;
  - `card_damage_mult_vs_status.<id>`: Salt in the Wound;
  - `damage_mult`: Liquidate Assets;
  - `armor`: Ward;
  - `slot_cooldown.<slot>`: ASAP Notice.
- Primed buffs (`consume_on_cast`, `slot_cooldown_skip.<slot>`): BD1.
- `detonate_status` after a hitting effect: Open a Vein. A relic can do the same with an `aoe` at `event_position` before it, as Severance Package does with `aoe` then `apply_status`.
- `apply_status` at `event_target` from a `hit_landed` trigger: Spite Knuckles.
- `every_nth`, `tag` and `slot_type` filters: Spite Knuckles, Paperwork Fire, BD3a.
- `stun` status (elite half, boss immune).

### 12.3 Cards (17 new: 9 rare, 8 legendary)

Starting numbers. `CardDamageRule` is a **floor** (a damage card must beat the light attack; `src/combat/CardDamageRule.gd`), not a ceiling, so it doesn't hold rares back. Power is checked by the sim floors and the playtest instead, and qa reports any card more than twice the best common of its slot in per-cast damage. A rare should beat a common of the same slot; a legendary should change how you play the run.

**Rogue pool (3 rare, 3 legendary): Bleed and basic attacks.**

| Card | Rarity | Slot | Sketch | Build |
|---|---|---|---|---|
| `rogue_arterial_spray` "Arterial Spray" | rare | Attack: AoE | Cone 120 degrees, range 3, 5 physical. Enemies already Bleeding take 4 more (`target_has_status bleed`, before the apply). Then applies Bleed 4 s. | Bleed |
| `rogue_hemorrhage_clause` "Hemorrhage Clause" **Keystone, Primer** | rare | Utility | For 8 s: Bleed stacks +2 and your cards deal +20% to Bleeding enemies. | Bleed |
| `rogue_knuckle_sandwich` "Knuckle Sandwich" | rare | Attack: Single | Cone 7 physical, then your heavy attack is ready at once (`reduce_cooldown` heavy, 99 s). | basic attacks |
| `rogue_exsanguinate` "Exsanguinate" **Keystone, Payoff** | legendary | Attack: AoE | Disc radius 4 around you (`anchor: caster`), 6 physical, then detonates Bleed on everything hit at x3. Cooldown +1.5. | Bleed |
| `rogue_thousand_memos` "Death by a Thousand Memos" | legendary | Attack: Single | 6 hits of 1.5 physical, 0.1 s apart, each applying Bleed; and for 6 s your Bleed stacks +4. | Bleed |
| `rogue_brawl_clause` "Brawl Clause" **Keystone** | legendary | Utility | For 8 s: light attacks 40% faster, heavy cooldown -50%, +10 armor. | basic attacks |

**Wizard pool (3 rare, 3 legendary): no new Fire.** The Wizard's own non-Fire archetypes (Thesis, Ward Battlemage) need BD3b's code. These six use only shipped mechanisms, so they lean on projectiles, armor, the auto bolt and cooldown tricks. **Known gap:** the Wizard's top tier stays thinner than the Rogue's until BD3b.

| Card | Rarity | Slot | Sketch | Build |
|---|---|---|---|---|
| `wizard_reply_all` "Reply All" | rare | Attack: Single | 5 bolts in a fan (`yaw_degrees` -20 to 20), 3 neutral each. | projectiles |
| `wizard_strongly_worded_ward` "Strongly Worded Ward" **Keystone, Primer** | rare | Utility | +12 armor for 6 s, and primes your next Attack: AoE to skip its cooldown. | Ward |
| `wizard_office_hours` "Office Hours" | rare | Attack: AoE | Neutral zone, radius 2.5, 3 per tick for 5 s. | zones, not Fire |
| `wizard_tenure` "Tenure" **Keystone** | legendary | Utility | For 8 s: light attacks (the auto bolt) 50% faster, heavy cooldown -50%. | basic attacks |
| `wizard_peer_review` "Peer Review" **Payoff** | legendary | Attack: AoE | Disc radius 3.5 at the aim point (`max_range` 8, `delay` 0.5), 18 neutral; +10 more if you cast a Utility card in the last 4 s (`cast_within`). | Ward / cooldowns |
| `wizard_sabbatical` "Sabbatical" | legendary | Movement | Invulnerable blink 6 m, leaving a 10-damage nova (radius 3) where you started, +8 armor for 3 s. | defence |

**Fire pool (2 rare, 1 legendary), shared by both classes.**

| Card | Rarity | Slot | Sketch |
|---|---|---|---|
| `fire_controlled_demolition` "Controlled Demolition" **Payoff** | rare | Attack: AoE | Disc radius 2.5 at the aim point, 10 fire, then detonates Burn x2. |
| `fire_hot_desking` "Hot Desking" | rare | Movement | Dash 5 m with pass-through; every enemy passed through starts Burning (Excuse Me's Fire twin). |
| `fire_scorched_earth` "Scorched Earth Policy" **Keystone** | legendary | Attack: AoE | Fire zone radius 4 for 6 s, 3 per tick, Burn chance 100%; and for 6 s your Burn stacks +2. |

**Neutral pool (1 rare, 1 legendary), shared.**

| Card | Rarity | Slot | Sketch |
|---|---|---|---|
| `neutral_second_opinion` "Second Opinion" | rare | Recovery | Heal 8, then Regeneration, then +6 armor for 4 s. |
| `neutral_golden_handshake` "Golden Handshake" | legendary | Recovery | Heal 10, and 3 s off every other slot's cooldown (`reduce_cooldown` x4). |

**What each class can be offered:**

| | Rare (Burn-tagged) | Legendary (Burn-tagged) | From the class pool |
|---|---|---|---|
| Fire Rogue | 6 (2) | 5 (1) | 6 of 11 |
| Fire Wizard | 6 (2) | 5 (1) | 6 of 11 |

- **Fire share of top-tier card offers:** 33% of rares and 20% of legendaries, before the lean. For comparison, today 37% of all offers were Fire before BD3a.
- **Bleed in a Rogue's top tier:** 2 of 6 rares and 2 of 5 legendaries apply or pay off Bleed, and the lean raises that for a Bleed deck.
- **Late-offer Bleed share, for a Bleed Rogue in act 3 (rarity 62/30/8):** about 0.62 x 8.5% + 0.30 x 33% + 0.08 x 40% = **about 18%**, against 8.5% at BD3a. **Target: at least 12%** in the sim with the Bleed plan bot.

### 12.4 Tier 1-3 relics (15 new)

**Neutral (both classes):**

| Relic | Tier | Rule | Hooks | Covers |
|---|---|---|---|---|
| Sinking Fund | 3 | Every 8th light hit also fires a 10-damage bolt forward. | `hit_landed` light `every_nth` 8 -> `projectile` | basic attacks |
| Bureaucratic Red Tape | 3 | Casting a Keystone card stuns enemies within 3 m for 1.5 s. | `card_cast` tag Keystone -> `aoe` 1 dmg + `apply_status` stun | any build |
| Action Item | 3 | Casting a Payoff card gives +25% damage for 4 s. | `card_cast` tag Payoff -> `buff damage_mult` | any build |
| Desk Slam | 2 | A heavy hit sends out a shockwave: 5 physical in a 2 m radius (1 s internal cooldown). **The non-Burn heavy-attack relic** asked for at BD3a. | `hit_landed` heavy -> `aoe` | basic attacks |
| Adrenaline Vial | 2 | Taking a hit of 5 or more makes your card cooldowns 30% faster for 4 s (20 s internal cooldown). | `player_damaged` `min_amount` 5 -> 5 `buff slot_cooldown.*` | any build |

**Fire (both classes):**

| Relic | Tier | Rule | Hooks |
|---|---|---|---|
| Kindling Jar | 3 | Your Burn stacks up to 3. (§4.5 #5.) | modifier `status_max_stacks.burn` +2 |

**Rogue:**

| Relic | Tier | Rule | Hooks | Covers |
|---|---|---|---|---|
| Closing Argument | 3 | A heavy hit on a Bleeding enemy detonates its Bleed (x1.5). 1 s internal cooldown. | `hit_landed` heavy + `target_has_status bleed` -> `aoe` (3 dmg, r 1.2, at `event_position`) then `detonate_status` | Bleed + heavy |
| Synergy Workshop | 3 | Your Bleed ticks 50% faster, and your cards deal +15% to Bleeding enemies. | modifiers `status_tick_rate.bleed`, `card_damage_mult_vs_status.bleed` | Bleed |
| Hostile Work Environment | 3 | Light hits on a Bleeding enemy add a Bleed stack (only useful above the 1-stack cap, so it pairs with Serrated Excuse, Bad Influence or Blood Oath). | `hit_landed` light + `target_has_status bleed` -> `apply_status` at `event_target` | Bleed + light |

**Wizard:**

| Relic | Tier | Rule | Hooks | Covers |
|---|---|---|---|---|
| Faculty Meeting | 3 | Casting a Utility card releases an 8-damage nova around you (radius 3). | `card_cast` `slot_type` utility -> `aoe` | Ward |
| Endowed Chair | 3 | Every 5th light hit fires a 3-bolt fan. | `hit_landed` light `every_nth` 5 -> 3 `projectile` | basic attacks |
| Sabbatical Fund | 3 | After a Movement card, your next Attack: Single has no cooldown. | `card_cast` movement -> primed `buff` (`slot_cooldown_skip.attack_single`) | cooldowns |
| cc: All Staff | 2 | Casting a Projectile card also fires a 6-damage bolt. (§4.8, reworked: an extra projectile per card would be new code.) | `card_cast` tag Projectile -> `projectile` | projectiles |
| Office Supplies | 2 | Every 4th Projectile card hit stuns the target for 0.5 s. Paperwork Fire without Burn. | `hit_landed` tag Projectile `every_nth` 4 -> stun at `event_target` | projectiles |
| Ergonomic Chair | 1 | Utility base cooldown -15%. | modifier `slot_cooldown.utility` | Ward |

All are `sources` `["elite", "relic_room", "merchant"]`. `card_cast` and `player_damaged` carry no position (`RelicSchema.EVENTS`), so every trigger on them uses `at: player` (Red Tape, Action Item, Adrenaline Vial, Faculty Meeting, Sabbatical Fund, cc: All Staff). Trigger rules: a reacting trigger needs `allow_relic_origin` only where it must react to another relic's damage; none of these do. Chain depth stays 1.

**Counts after this pass** (elite, relic room and merchant pool; shop-only excluded):

| | Before | After | Tier 3 | Tier 3 needing Burn | All needing Burn |
|---|---|---|---|---|---|
| Fire Rogue | 14 | 23 | 7 | 1 (14%) | 5 of 23 (22%) |
| Fire Wizard | 10 | 22 | 7 | 1 (14%) | 7 of 22 (32%; it was 6 of 10, 60%) |

### 12.5 Boss-tier relics (8 new; each class sees 6)

`rarity` `boss`, `sources` `["mini_boss"]`. Each one is a strong upside with a real cost, and each keeps the run bot-safe (§12.1).

| Relic | Pool | Upside | Cost | New code? |
|---|---|---|---|---|
| **The Micromanager** | neutral | +25% damage (`damage_mult`). | No dead-card swap. (The "see the next two cards" half is dropped: it's ux work.) | `dead_card_swap_locked` |
| **Corporate Buyout** | neutral | Light and heavy attacks deal +100%. | Card cooldowns +40% (`slot_cooldown.*` x5). | `attack_damage_mult.*` |
| **The Non-Compete Clause** | neutral | Each card cast takes 0.5 s off every slot's cooldown. | Light and heavy attacks deal 50% less. Corporate Buyout's mirror. | `attack_damage_mult.*` |
| **Burnout Syndrome** | fire | Burn ticks twice as fast and stacks to 5. | Recovery cooldown +50%. | no |
| **Blood Oath** | rogue | Bleed stacks to 10, and your cards deal +25% to Bleeding enemies. | Move speed -10%. | no |
| **Fight Club Membership** | rogue | Light attacks 33% faster, and every light hit applies Bleed (3 s). | Attack: Single cooldown doubled. | no |
| **Tenured Professor** | wizard | Each light attack also fires 2 bolts at plus and minus 15 degrees (`attack_fired` light -> 2 `projectile`). | Movement cooldown +50%. | no (verify the extra bolts follow the aim, not the body's facing) |
| **The Ivory Tower** | wizard | +12 armor for the run, and every Utility cast releases a 6-damage nova (radius 3). | Move speed -20%. | no |

- **Fire Rogue sees:** Micromanager, Corporate Buyout, Non-Compete, Burnout, Blood Oath, Fight Club. Burn needs 1 of 6. Bleed 2, basic attacks 3.
- **Fire Wizard sees:** Micromanager, Corporate Buyout, Non-Compete, Burnout, Tenured Professor, Ivory Tower. Burn needs 1 of 6.
- `card_cast` and `attack_fired` triggers here (Non-Compete, Tenured Professor, Ivory Tower) use `at: player`.
- **Liquidate Assets** (shop-only) stays tier 2. That closes §4.7's "re-tier at MAP3" note: tier 2 keeps it stocked in all three acts, and at tier 3 it would never appear in act 1.
- **RelicPolicy at a boss offer:** take the first relic whose keyword is carried by at least 3 deck cards (shipped rule), else the first one. All eight are bot-safe, so no new bot rule is needed. qa reports the floors with each class's first pick forced once, as a spread check (§12.6).

### 12.6 Checks (for the ROADMAP brief)

- The shipped content validators accept every new card and relic.
- Each class's eligible set meets §12.1 (at least 5 rare, 4 legendary, 6 boss relics, about 22 or more tier 1-3 relics (a floor; 29 Rogue and 30 Wizard after BD3b-C2), with 5 or more at tier 3).
- Every card price is below its relic tier price, in both run lengths.
- Every finished three-act run has exactly 2 boss relics.
- MAP.md §4.5's relic targets: `relic` route median 14-17, `safe` 6-8, nobody at the cap in the median run.
- The late-offer Bleed share for a Bleed Rogue in act 3 is at least 12% (from 8.5%).
- SIM1 floors hold: human Rogue at least 21/36, Wizard at least 9/36; off-bot guards 32/36 and 25/36; no-card at most 25%.
- Spread check, reported but not gated: the three-act floors with each boss relic forced as the act 1 pick, using the shipped `--relics=` start flag (a relic held from room 1 is close enough). If the run sim can't pass that flag through, gameplay-dev says so and the check is skipped; it isn't new tooling.
- No rare or legendary card in any starting deck or pool-filled sim deck. So the arena and bot-sim hashes **should not move** in sitting B; any move is a finding.
- Worst-case detonate: qa reports the largest Exsanguinate hit with the stack ceiling.

## 13. MAP4: events, curses, event-only and sacrifice relics, the Dig (game-lead design pass, 2026-11-13) [PROPOSED details]

The MAP4 content listed in §4.7 and §4.8, MAP.md §2 and GDD §9 (D37 = A, D38 = A). Every number is a starting value in data. Names and text are placeholders until story is active. The text stays neutral: GDD's "friends" and "corporate loyalists" framing waits for the director's story decision, so no event is written as one of those factions. Logged in DECISIONS "MAP4 design pass".

### 13.1 Rules

- **The node.** `event` ("?"), rooms 3-9, `no_repeat`, and it isn't a fight, so it counts against `min_fights` like a rest. It replaces the never-generated `curse_room` and `buff_room` node types, which are removed from `data/map.json`, `MapConfig` and the map UI lists. The relic source ids `curse_room` and `buff_room` stay valid in `RelicSchema`, because no shipped relic uses them. **The weight stays 0 until sitting D** (content). D starts it at 12 and tunes it to the checks in §13.7. The validator's relic estimate (MAP.md §4.1) counts an event as 0 relics; the sim measures the real count.
- **In-act `mini_boss` nodes are deferred** (weight stays 0). The only cheap build is MAP3's interim, existing enemies with tier multipliers. D44 = C (GDD §9) replaced exactly that, because the director wants mini-bosses with their own attacks. They come back when there's a third bespoke mini-boss design, or not at all.
- **Drawing an event.** When the player enters an event node, one event is drawn with the run rng from `data/events/*.json`. Only events whose `acts` include the current act are eligible, and each event's `weight` (default 1) applies. There are no repeats within a run until every eligible event has been seen; after that, repeats are allowed. The drawn id is stored in RunState, so resume shows the same event.
- **Choices.** Each event has 2-3 choices, and each choice is a label, an optional `requires` and a list of outcomes. **At least one choice has no `requires`**, so every event can be finished. A choice whose requirement fails is shown greyed with the reason, as at the merchant.
- **Costs shown plainly.** The detail line under each choice is **generated from its outcomes** with format strings in `data/run.json` ("Lose 6 HP", "Gain a tier 2 relic (pick 1 of 3)", "Gain a random curse", "50%: a tier 2 relic"). HP fractions show as this character's actual HP. Authored text is only the event's flavour and the choice label, so the text can't hide a cost.
- **Requirements (closed set):** `gold_at_least` N, `has_curse`, `owns_relic` {`min_tier`, `max_tier`} (non-boss relics only).
- **Outcome order.** Outcomes run in list order. Everything before a `start_fight` applies when the choice is confirmed. Everything after it applies only after the fight is won (losing the fight ends the run, as anywhere). An event's fight gives only the event's listed rewards, not an elite room's gold and relic offer. Follow-ups that need a pick (a relic offer, a card removal, a relic sacrifice) become pending choices, saved like today's pending offers.
- **Safety floors:**
  - `lose_hp` never takes you below 1 HP;
  - `lose_max_hp` never takes max HP below `events.min_max_hp` (10), and current HP is clamped to the new max;
  - `lose_gold` clamps at 0, so "pay 50 gold" with 30 takes 30. A choice that should need the full amount uses `gold_at_least`.
- **Event relic offers** (`gain_relic`) draw from the act's normal relic pool plus the event-only relics (`sources` `["event"]`). **One of the 3 slots is reserved for an event-only relic** while one is eligible, mirroring the merchant's shop-only slot. Tier modes: `act` (the act's tier odds), `next_act` (the next act's row; act 3 uses its own row), a fixed tier 1-3 (falls down a tier when empty, like card rarity), and `sacrificed_plus_one` (the tier of the relic just given up, plus 1, capped at 3). `skip` is true unless the event says otherwise. The cap-20 give-up step applies as everywhere.
- **Save and resume.** The drawn event, a confirmed choice's pending follow-ups, a pending "fight, then these rewards", run modifiers (`stat_mod`), the merchant discount, the cleanse counter and curse cards all round-trip, with MAP3's `from_dict` robustness (wrong types are rejected, not crashed on). Quitting during an event's fight restarts that fight (shipped rule); the costs already paid stay paid.
- **Bot policy** (`RouteBot`): `relic` takes the first available choice with a `gain_relic` while HP is at least 50%, otherwise a choice with no cost; `safe` takes a choice with no `lose_hp`, `lose_max_hp`, `gain_curse` or `start_fight`; `first` takes the first available choice. A choice "with no cost" can always be found, because the no-`requires` choice exists; if that choice has a cost, the bot takes it.
- **A debug flag** `-- --event=<id>` makes the next event node draw that event, for playtests and scenarios.

### 13.2 Outcomes (closed set; each one is used by a shipped event)

| Outcome | Params | Used by |
|---|---|---|
| `lose_hp` | `fraction` of max HP | E1 |
| `lose_max_hp` | `fraction` of max HP | E2, E5 |
| `heal` | `fraction` of max HP | E4, E7 |
| `gain_gold` | `amount` | E1 |
| `lose_gold` | `amount` | E4, E6, E8 |
| `gain_relic` | `tier`, `count` (3), `skip` | E1, E2, E3, E4 |
| `gain_curse` | `id`, or none for a random curse | E2, E4, E8 |
| `remove_curse` | (pick one of your curses) | E7 |
| `remove_card` | (pick one card, through `can_remove`) | E3, E6, E7 |
| `sacrifice_relic` | `select` `pick` or `highest`, `min_tier`, `max_tier` (non-boss only) | E3, E6 |
| `start_fight` | `tier` `elite` (an elite wave of the current act) | E1 |
| `chance` | `p`, `win` and `lose` outcome lists (not nested) | E2 |
| `stat_mod` | `stat`, `modifier_type`, `value`: a permanent modifier for the run, applied like a relic's | E5 |
| `merchant_discount` | `fraction` off relic and card prices at the next merchant visit (not removal); doesn't stack, the larger one is kept | E6 |

**Dropped from §4.8's list,** each because no event below needs it: `gain_max_hp`, `rooms_buff`, `next_room_add`, and the "ambush at mini-boss strength" fight (the same interim problem as the in-act mini-boss). `leave` isn't an outcome: it's a choice with an empty list.

### 13.3 Events (8)

| # | Event | Acts | Choices |
|---|---|---|---|
| E1 | The Mandatory Exit Interview | 1-3 | **a)** lose 20% HP, then a relic at the act's odds. **b)** fight an elite, then a relic at the next act's odds and 40 gold. **c)** leave. |
| E2 | The Broken Vending Machine | 1-3 | **a)** (needs 40 gold) pay 40 gold: 50% chance of a tier 2 relic, otherwise nothing. **b)** lose 10% max HP: a tier 2 relic and the curse Property Damage. **c)** leave. |
| E3 | The Performance Evaluation Altar (the altar) | 1-3 | **a)** (needs a non-boss relic) give up a relic you pick: pick 1 of 3 at its tier + 1, **no skip** (you've paid). **b)** "Restructuring Plan" (needs a tier 1 relic): give up a tier 1 relic you pick, then remove a card. **c)** leave. |
| E4 | The Misplaced Supply Closet (the curse room) | 2-3 | **a)** a tier 3 relic (pick 1 of 3, no skip) and a random curse. **b)** (needs 40 gold) pay 40 gold: heal to full. **c)** leave. |
| E5 | The Complacency Trap (the buff room) | 1-3 | **a)** lose 10% max HP: Recovery slot cooldown -20% for the run. **b)** move speed +5% for the run. (No leave: b is free.) |
| E6 | The Internal Audit | 2-3 | **a)** (needs a non-boss relic) give up your highest-tier non-boss relic (you pick among ties): 50% off at the next merchant. **b)** (needs 30 gold) pay 30 gold: remove a card. **c)** leave. |
| E7 | The Sympathetic Coworker | 1-3 | **a)** (needs a curse) remove a curse. **b)** remove a card. **c)** heal 25%. |
| E8 | The Loyalty Pledge | 1-3, weight 0.5 | **a)** pay 50 gold (or all you have). **b)** take a random curse. (No leave: it's a toll.) |

- E5 and E7 are the "only buff" rooms GDD §9 mentions; E4 is "a strong relic with a curse".
- E3 and E6 make the rule from §4.7 5b concrete: sacrificed relics count as given up, and never come back.
- The gold amounts are set against today's income (combat 24-36, elite 60-80). §4.8's 75/100/150 would be two to five fights' worth.

### 13.4 Curse cards (D38 = A)

| Curse | Slot | When cast |
|---|---|---|
| Property Damage | Attack: Single | Nothing. Its cooldown modifier is +2 s, so casting it costs more than swapping it. |
| Reply-All Storm | Attack: AoE | You're slowed: `move_speed` -30% for 3 s. |
| Mandatory Training Module | Utility | Your Movement slot's cooldown is +3 s for 8 s. |

**Rules:**
- A curse is a card with `"curse": true`, `pool` `neutral`, its own fixed `slot_type`, and an empty or self-harming effect list (`CardSchema` allows empty effects only on a curse). A random `gain_curse` picks uniformly among the curses.
- **Excluded by the flag everywhere a card is offered or filled:** reward offers, the mini-boss offer, merchant stock, pool-filled decks and random starting slots. qa tests every path.
- **Deck rules ignore curses:** they don't count toward a slot's minimums, and `can_remove` always allows removing one.
- **Curses stack** (built for endless, GDD §9a): any number, including several copies of the same curse in one slot. Nothing assumes a curse is rare.
- **A curse is castable,** and casting one uses the slot like any card: it starts the cooldown and draws the next card. This matters for **The Micromanager** (`dead_card_swap_locked`): with no swap, you cast the curse to move on, so the slot is never bricked.
- **The swap works on a curse as on any card** (it discards it and draws the next). That's how "you swap past it" in GDD §9 is read. There's no special skip: if the next card is also a curse, you swap again.
- **Cleanses are counted.** RunState counts every removed curse (rest removal, merchant removal, `remove_curse`, and `remove_card` when it picks a curse). `run.json` `curses.max_cleanses` (default -1, unlimited) caps them for endless later. At the cap, removing a curse is greyed with a reason.
- **The bot** (`PlanPolicy`): a curse as the current card is swapped away; if swaps are locked, it's cast when the slot is ready. SIM1 must not stall on a cursed slot.
- **Disabled slots:** no shipped relic disables a slot (§12.1 kept Quarterly Downsizing out). If one ever ships, `gain_curse` skips disabled slots.

### 13.5 Relics

**Event-only relics (6; `sources` `["event"]`).** Each class sees 5. Each has an upside and a cost, except the Spade, whose cost is the rest it uses.

| Relic | Pool, tier | Rule |
|---|---|---|
| Gravedigger's Spade | neutral, t2 | Rests get a third action, **Dig**: pick 1 of 3 relics at the act's odds, skip allowed. It replaces both the heal and the removal at that rest (D37 = A). New code. |
| Unpaid Intern | neutral, t1 | Utility slot cooldown -20%. Move speed -5%. |
| Golden Handcuffs | neutral, t2 | +20% damage. Move speed -10%. |
| Off the Books | neutral, t3 | Attack: Single and Attack: AoE base cooldowns -1 s. Recovery base cooldown +3 s. |
| Bleeding Edge | rogue, t2 | Bleed max stacks +2. Recovery base cooldown +2 s. |
| Open Plan Office | wizard, t2 | Zones last 30% longer. Light attacks fire 15% slower. |

**Sacrifice relics (4; `sacrifice_cost`; sources: elite, relic_room, merchant).**

| Relic | Pool, tier, cost | Rule |
|---|---|---|
| Hostile Takeover | neutral, t3, give up 2 | +35% damage. |
| Golden Parachute | neutral, t3, give up 1 | Every slot's cooldown -10%. |
| Asset Stripping | rogue, t3, give up 1 | Heavy attacks deal +50%. Bleed max stacks +2. |
| Brain Drain | wizard, t3, give up 1 | Light attacks deal +40% and fire 15% faster. |

**Sacrifice rules** (on top of the shipped `RelicSchema` check that the cost is 1 or 2):
- A sacrifice relic is **left out of an offer** (any source) while you own fewer eligible relics than its cost. Eligible means non-boss: boss relics can't be given up (shipped rule).
- Taking one opens the give-up step `cost` times. You pick every relic first, then confirm once; Cancel at any point cancels the whole take and nothing is lost. At the merchant, the gold is charged on confirm.
- The given-up relics count as given up and never come back.
- **Cap 20:** the cap is checked after the sacrifice. A cost-1 relic at the cap needs no extra give-up; a cost-2 relic lowers your count.

### 13.6 New code, by sitting

- **B1, the event engine:** the `event` node and the removal of `curse_room`/`buff_room`; `data/events/*.json` with a loader and an `EventSchema` validator; the draw; requirements; the outcomes `lose_hp`, `lose_max_hp`, `heal`, `gain_gold`, `lose_gold` and `gain_relic` (tier modes `act`, `next_act` and fixed, plus the reserved event-only slot); the generated cost lines; wiring onto the existing `RunPromptScreen`; save and resume; the `RouteBot` policy; the `--event=` flag. Tests use fixture events. Weight 0.
- **B2, the rest of the outcomes:** `start_fight` (with rewards after the win), `chance`, `stat_mod` (run modifiers in RunState, applied each room like a relic), `merchant_discount`, `sacrifice_relic` with `owns_relic` and the `sacrificed_plus_one` tier, and `sacrifice_cost` relics across every source (the offer filter, the multi-give-up step, the merchant). All of it saved. Fixtures only.
- **C, curses and the Dig:** the card `curse` flag and its schema; the exclusions; deck rules; `gain_curse`, `remove_curse`, `has_curse`, `remove_card`; the cleanse counter and cap; `PlanPolicy`; the Micromanager test; the rest's Dig action and its stat or flag. Fixtures only.
- **D, content and tuning (data only, plus fixes it finds):** the 8 events, 3 curses, 6 event-only and 4 sacrifice relics; the event weight on; the §13.7 checks.

### 13.7 Checks (for the ROADMAP brief)

- Every event validates; every event has a choice with no `requires`; every outcome type in the set is used by a shipped event.
- A sweep over seeds and all three bot routes: every event node resolves, nothing soft-locks, and no curse ever appears in an offer, the merchant or a filled deck.
- **Event visits:** median 2-4 per three-act run on each route. Tune the weight, not the path rules.
- **MAP.md §4.5's relic targets still hold** with events and sacrifices: `relic` route median 14-17, `safe` 6-8, exactly 2 boss relics per finished run, nobody at the cap in the median run.
- SIM1 floors at the values qa re-gates after sitting A.
- Save and Continue at each event step (the choice screen, a pending relic offer, a pending removal, a pending sacrifice, and between paying for a fight and finishing it) gives the same run.
- The Micromanager plus a curse: the slot keeps cycling.
- Hashes don't move in B1, B2 or C (weight 0, fixtures in tests). D moves them; each move is explained before qa re-baselines.

## 14. BD3b: Wizard depth (game-lead design pass, 2026-11-18) [PROPOSED details]

The rest of BD3 (§9, §9a "Not in BD3a"): W-B Thesis, W-D Ward Battlemage, Charge, `scale`, buff triggers and the three remaining conditions. Every number is a starting value in data; names and flavour are placeholders until story is active. Logged in DECISIONS "BD3b brief".

### 14.1 Why: the Wizard is where the Rogue was at BD3a

A Wizard who wants no Fire has exactly 3 common Attack: Single cards (`wizard_bolt_volley`, `wizard_overqualified_bolt`, `neutral_pointy_stick`) and 3 common Attack: AoE cards (`wizard_arcane_nova`, `wizard_well_actually`, `neutral_shrug_bomb`). The deck rule asks for 3 unique per slot, so **every non-Fire Wizard deck is the same deck in both Attack slots.** Fire has 8 common Attack cards. The Wizard class pool also has no Recovery card. The SIM1 human-bot Wizard gap (16/36 against the Rogue's 18/36, with act 1 losses) is a symptom.

### 14.2 Engine (new generic code, all from §3.2-§3.4)

- **`stacking.decay_after`** on a status: all stacks drop N s after the last gain. BD3a built `max_stacks`/`hard_cap`, not this.
- **Self-status `charge`** in `data/statuses.json`: no damage, stacks to 10 (`status_max_stacks.charge`, so a relic can raise it), `decay_after` 4 s. Applied with the existing `apply_status` target `self`.
- **`scale` resolver** on an effect's numeric param: `{"by": "self_stacks", "status_id", "per", "max"?, "consume"?}` and `{"by": "deck_count", "tag", "per", "max"}`. Scaled damage doesn't count for `CardDamageRule` (§3.5).
- **Conditions** `self_stacks_at_least`, `deck_count_at_least`, `hp_below` (caster), in the evaluator, the validator, `SlotSynergy` (live glow), `PlanPolicy` and `CastPreview`. Content uses `hp_below` only. The other two ship with fixture tests and no card, for the passive tree (M4). [Leaving them out: the evaluator, glow and bot are being opened anyway, and §3.2 specs them.]
- **Buff triggers:** a `buff` may carry a `triggers` list in the relic trigger format (event, filter, internal cooldown, effects). They're live only while the buff lasts and go through the same recursion guard. Built for Spiteful Ward.
- **Line zone along a dash path** for Exit Strategy (the `zone_line` shape exists; this places it from the `dash_ended` start and end points).
- **Chain-depth carry-over (BD2 qa):** a relic-spawned projectile or zone that hits later keeps its chain depth, so a buff trigger or relic can't loop through a delayed hit.

### 14.3 Cards (7 new Wizard cards, all non-Fire, all common `starter`)

Keystones are common `starter`, as BD3a's are (`rogue_open_a_vein`, `rogue_bad_influence`); BD0's "keystones are `reward`" default is superseded by D52 (rare and legendary are reward-only).

| Card | Slot | Sketch | Archetype | From |
|---|---|---|---|---|
| `wizard_thesis_defense` **Keystone, Payoff** | Attack: Single | Projectile 7 neutral, cooldown +0.3. +1.5 damage per Charge, consumes all Charge. *(As built in D3: +10 per Charge, uncapped.)* | W-B | §5 |
| `wizard_footnotes` **Primer** | Attack: Single | 4 hits of 1.8 neutral, cooldown +0.2. The cast gives you 2 Charge. *(As built in D3: 3 Charge.)* | W-B | §5 |
| `wizard_citation_needed` **NEW** | Attack: Single | Projectile 6 neutral, cooldown +0.1. +0.5 damage per Projectile card in your run deck (max +3). | W-B | new |
| `wizard_literature_review` **NEW, Primer** | Attack: AoE | Area r2.8 at the aim point (max range 8), 14.5 neutral (13 -> 14.5 in C1 for CardDamageRule), cooldown +0.3. The cast gives you 2 Charge. *(As built in D3: 3 Charge.)* | W-B | new |
| `wizard_spiteful_ward` **Keystone** | Utility | +25 armor for 4 s. While it lasts, each hit you take releases a 6-neutral nova, r2.5, 0.5 s internal cooldown. | W-D | §5 |
| `wizard_hostile_feedback` **NEW, Payoff** | Attack: AoE | Area r2.5 around you, 13 neutral (12 -> 13 in C1 for CardDamageRule), cooldown 0. Below 50% HP: +8 and knockback 6. | W-D | new |
| `wizard_sick_day` **NEW** | Recovery | Heal 10 and +15 armor for 3 s. The Wizard's first class Recovery card. | W-D, any | new |

A non-Fire Wizard then has 6 common Attack: Single and 5 common Attack: AoE cards to choose from. Every Attack card must pass `CardDamageRule` on its unconditional damage; gameplay-dev adjusts the starting numbers to pass and logs any change.

**Debug decks:** `wizard-thesis` and `wizard-ward-battlemage`, from the §5 lists with the new cards swapped in. Each holds at most 1 Fire card (target 0).

### 14.4 Relics (4, plus 1 optional)

| Relic | Pool, tier | Rule | Note |
|---|---|---|---|
| Exit Strategy | fire, 1 | Movement cards leave a 2 s line of fire along the path (2 damage every 0.5 s). | Owed since BD2 (§4.5 #4). |
| Thorned Boundary | neutral, 2 | While you have bonus armor, enemies that hit you in melee are stunned 0.5 s and take 10% of the hit back. | §4.5 candidates. Replaces Thermal Ward, which is Fire. |
| Reading List **NEW** | wizard, 2 | Your Charge stacks to 15. | Data only (`status_max_stacks.charge`). Replaces Extra Credit, which is too close to cc: All Staff and Office Supplies. |
| Filing Cabinet | wizard, 1 | No dead-card swap penalty on your Utility and Movement slots (the ordinary 1 s and the curse 2 s). | §4.8. Ordinary sources only (elite, relic room, merchant), **not `starter` yet:** no lock rule for relics exists, so `starter` would make it a third unlocked Wizard starter against the "2 per class" rule (§4.7). It becomes a starter when unlock rules exist. |
| Hot Streak *(optional)* | fire, 2 | Three Fire-tag casts within 4 s reset your Attack: AoE cooldown. 8 s internal cooldown. | Ships only if the Bleed Rogue's relic Burn share stays at its baseline (§14.5). |

**Dropped:** Controlled Panic (Adrenaline Vial shipped its role; §4.5 said pick one), Thermal Ward and Extra Credit (above).

W-B's relics become Reading List, cc: All Staff and Office Supplies. W-D's become Thorned Boundary, Ergonomic Chair and Heavy Sigh.

### 14.5 Checks (for the ROADMAP brief)

- The validators accept every new card, status and relic; a bad `scale`, `decay_after` or buff trigger fails loudly.
- `CardDamageRule` passes on every new Attack card.
- **Fire share doesn't regress (BD3a's fix):** the Bleed Rogue's relic Burn share and its late-offer Fire and Burn shares (STATE: Fire 22.8%, Burn 10.0%) rise by at most 1 point. For a Thesis Wizard, report the late-offer Fire share before and after; target: down by at least 5 points.
- **Gating for W-B and W-D** (§2, on the plan bot): parity 70-130% of the Wizard preset's boss time; fingerprint L1 at least 0.6 between W-B and W-D, and against W-A, with a different top source; removal pain on the keystone. Older archetypes stay informational.
- SIM1 floors and ceiling (MAP.md §11.4) hold. The Wizard's act 1 losses are measured and reported per room, not tuned (DF1's numbers wait for the director's play).
- Charge decays, caps and is consumed exactly as specified; Spiteful Ward's nova respects its internal cooldown and can't chain through Thorned Boundary or a relic.

## 15. Subclasses (game-lead design pass, 2026-12-07; D61 and D62 decided the same day) [PROPOSED details]

GDD §6 (2 subclasses per class and per element, each about 10 unique cards plus one unique passive, chosen during a run "at milestones") and GDD §14 items 7 and 8. META.md says subclasses get their own design pass and that a subclass passive is not a tree node. Director questions: **D61** (the lists) and **D62** (the pick timing), in `docs/OPEN_ITEMS.md`. The GDD §6 text stays as it is until he answers.

### 15.1 Rules this pass sets

1. **A subclass is data.** One file each, `data/subclasses/<id>.json`, validated at load:
   - `id`, `display_name`, `side` (`class` or `element`), `parent` (`rogue`, `wizard`, `fire`, later `water`), a one-line `concept`;
   - `passive`: the tree and relic modifier and trigger format (`modifiers`, `triggers`), with a `rule_text`;
   - `pool`: its own card pool id (for example `rogue_assassin`), declared in `data/pools.json` with `"kind": "subclass"` and a `parent`.
   A character draws from a subclass pool only after picking that subclass. That's GDD §5's "pools are a data field" rule: no per-subclass code.
2. **The passive is neither a tree node nor a relic.** It's held in its own RunState list and counts toward no relic cap or median and no tree budget. A run without a subclass is exactly today's run.
3. **When:** the pick follows an act boss: after the act 1 and act 2 mini-bosses, after their relic and share rows, before the act screen moves on. D62 decides which side is offered when. SC1 builds the timing as data (`data/run.json` `subclass_picks`), so any D62 answer is a data change.
4. **What the screen offers.** It shows the parent's two subclasses (or, under D62 = C, all the unpicked options of both sides). Each one shows its passive and a peek at 3 of its cards. **No skip:** the passive is pure gain, and the cards only enter the offer pool. The exception: when a side has only one option (the Wizard until Water, 15.4), the screen allows skip, so a lone option isn't forced.
5. **Dilution.** A pool of 5-6 cards added to roughly 45-50 would rarely be offered. Two fixes, both data:
   - **at the pick:** an immediate card offer of 3 cards from the new subclass pool (pick 1 or reject), using the normal reward flow with a fixed pool. **Rejecting it spends one of the run's 3 rejects, like any reward [Director decision, 2026-12-22] (eyes 77 = keep it).** Rejected: making that one reject free;
   - **afterwards:** subclass cards get an offer-weight multiplier (starting value x1.5, `run.json` `rewards`), stacking with D43's status lean and D49's push-away.
6. **Cards** follow D52: subclass cards are `reward` (picked mid-run, so never in a starting deck). Common and rare, with at most one legendary per subclass. A loadout may list them in its plan.
7. **First cut: 5-6 cards per subclass,** against GDD §6's "roughly up to 10". More come after the director's play.
8. **Save:** `RunState.subclasses` (`{class: id, element: id}`) is saved, and an older save loads with none.
9. **Bots** pick with a seeded random draw from their **own RNG stream**, so no existing stream shifts.
10. **Hashes:** with no subclass data, every hash and the map-on golden stay unchanged (SC1's gate). The first subclass content moves the three-act SIM rows and the map-on golden; it doesn't move the 30 s and 90 s wave hashes or the `-Plan` hash, which never reach an act boss. The bot-sim hash (`-Rooms 20`) may move if its stub passes the act 1 boss, and SC1 says which.
11. **Gates:** subclasses add power from act 2 on, and STATE's margins are thin. The off-preset floors are 1 above, and the human Rogue is 4 under its 42 ceiling. Each content slice reports SIM1 at 72 runs. As in MER1, a gate that trips doesn't get tuned in that slice: it goes to the director as a `needs your play first` proposal.
12. **Element subclasses must work for both a melee Rogue and a ranged Wizard,** and none resells an existing tree keystone or notable (15.3 lists the overlaps).

### 15.2 Battlemage (Wizard; decided, D56 = A)

The spellblade design in §5 W-D, "D56 = A" (starting values there), becomes the subclass:
- **Cards (new, 5-6):** short-range single and AoE bursts (at most 2.5 m, +15% over the comparable ranged card), plus a closing ward whose nova also fires when you dash or blink into enemies, or when 2 or more enemies are within 2.5 m. The existing W-D cards (`wizard_spiteful_ward` and the rest) **stay in the base Wizard pool**: D56 keeps `wizard-ward-battlemage` as it plays.
- **Passive (proposed):** "Hazard pay": damage taken is 15% lower while 2 or more enemies are within 3 m. This is the "tankier" the director asked for, carried by the subclass as W-D suggested.
- **The melee relic "Hands-On Approach" stays a relic,** which GDD §5 says only a player who picks it up gets. Battlemage raises its offer weight (x2) instead of granting it. Making the melee attacks the passive would change §5, so it isn't proposed.
- **Required engine work:** the bot's close-range mode (W-D's "Bot"), and the relic hook that replaces the class's light and heavy attack definitions.

### 15.3 Candidates for D61 (decided 2026-12-07: D61 = as proposed. Card lists come in SC3/SC4)

Code cost comes from a grep of `src/` (2026-12-07). Already built: modifiers including `damage_mult` and `slot_cooldown.<slot>`; triggers on `enemy_killed` (which carries the victim's statuses), `hit_landed`, `player_damaged`, `dash_ended`, `card_cast`, `room_cleared`. Not built: crits, enemy facing and "from behind", stealth and aggro, revive or cheat-death, a gold multiplier, cross-pool offers.

| Side | Candidate | Concept | Passive sketch | New code | Bot cost | Overlap to avoid |
|---|---|---|---|---|---|---|
| Rogue | **Assassin** | Burst one target | +30% damage to an enemy with no other enemy within 4 m ("isolated"). The original "from behind" needs enemy facing and positioning the bot can't do. | An "isolated" condition: small. Crit or "behind" instead: medium, plus damage-number work. | none (isolated); high (behind) | ~~Keep Assassin about the target, not the dash.~~ Superseded by D64 = A (2026-12-09): the Assassin is "dash through the target, then burst it". Its ambush card and relic must stay distinct from Combo Meal (+25% after any dash), Landing Fee (dash-end shove) and Exit Strategy: they mark only the enemies the dash passed through. |
| Rogue | **Thief** | Money and stolen cards | +25% money from fights; Utility cooldowns -15% (GDD §6). Cards "steal": 1 of 3 offer slots can draw from the other class's pool. | A money multiplier stat: small. A cross-pool offer slot (GDD §5's planned exception): small to medium. | none | MER1's merchant economy: the gold ties into the room-9 merchant the director built. |
| Rogue | Shadow | Stealth | Not sketched: stealth needs enemy aggro (GDD §15 "planned, later"), and GDD §6 says it "may be cut". | Large (enemy AI) | high | Smoke |
| Fire | **Destruction** | Burn that spreads | When a Burning enemy dies, its Burn jumps to the 2 nearest enemies within 4 m (at its current stacks, at most 3). | none: an `enemy_killed` trigger with a status condition and `apply_status`; check the trigger's target picker. | none | Pyre Insurance (Burn ending explodes for damage), Spontaneous Combustion (stack cap and tick rate), Flashover (zones). Destruction moves the status, it doesn't add damage. |
| Fire | **Phoenix** | Self-heal and a second chance | Once per act, a lethal hit leaves you at 25% max HP and bursts for fire damage in 3 m. | A cheat-death hook in `Health`: small to medium. Run-scoped. | none | Cremation Policy and Sprinkler System (small heals). Phoenix's cards heal through Burn kills; its passive is the revive. |
| Fire | Smoke | Smoke screens, utility | A zone that blinds enemies (they miss more). Stealth paths need aggro, as Shadow does. | A "blind" status (enemy hit chance): medium. | low | Fire zones (Perpetual Flame, Working Lunch) |

**Director decision 2026-12-07 (D61 = as proposed):** Rogue = Assassin + Thief (Shadow cut); Fire = Destruction + Phoenix (Smoke cut); Wizard = Battlemage + Elementalist; Water's two later, with Water. Reasons:
- Shadow and Smoke both need the stealth and aggro system the GDD plans for later, and they overlap each other.
- The four recommended ones are cheap in code and give the bot nothing new to learn.
- They pull in different directions: one target, economy, spreading status, survival.

### 15.4 Elementalist, Water, and the Wizard's interim gap

- **Elementalist** grants a second element's pool. With only Fire and Water, "all non-Light/Dark elements" and "one extra" grant the same content, so GDD §14 item 4 doesn't need an answer until a third element exists. Elementalist ships with Water. So do Water's two subclasses (Ice and Holy Water are GDD §6's placeholders).
- **Until Water exists, the Wizard has one class subclass.** D61 asks how to handle it:
  - (a) the Wizard's class-side pick offers Battlemage alone, with a skip (15.1 rule 4);
  - (b) build Water and Elementalist before any Wizard pick;
  - (c) design a third Wizard subclass now (new design).

  **Decided (a), D61, 2026-12-07.** It keeps the slices moving and costs nothing to replace once Elementalist lands.

### 15.5 Pick timing (D62)

| Option | After act 1 | After act 2 | Notes |
|---|---|---|---|
| A | class subclass (1 of 2) | element subclass (1 of 2) | Simplest; class power from act 2, element power for act 3 only. |
| B | both, back to back | nothing | Most power early, so the most pressure on the SIM ceilings; one long screen. |
| **C (recommended)** | 1 of 4: either side's two | 1 of 2 from the other side | Fits GDD §5's "lean toward one side" dual-class idea: the player decides which side comes first. Same code as A, plus a mixed screen. |
| D | class at room 5 of act 1, element after act 1 | nothing | A new mid-act milestone node; the map generator changes. |

**Decided: C (D62, 2026-12-07).** Every option is data in SC1 except D (a map change).

### 15.6 Slices (sketch for the ROADMAP; each one sitting, smaller than MAP3b's)

- **SC1, subclass engine (gameplay-dev, under about 100 tool calls), `safe to chain`:**
  - the data format and validator, pool `kind: subclass`, `RunState.subclasses` plus save;
  - the pick hook after the act 1 and 2 bosses, driven by `subclass_picks`;
  - pool gating in `RewardOffer`, the pick-time card offer, the weight multiplier;
  - the passive applied like a tree entry but in its own list;
  - the bot's seeded pick on its own stream; a placeholder pick screen.

  It ships with **no subclass data**, so nothing in a run changes and all hashes hold. A test fixture subclass proves the path. Then **SC1b (ux-designer):** the real pick screen.
- **SC2, Battlemage:** W-D's split. (1) the bot's close-range mode and its gate, no content; (2) the attack-override relic hook and the "Hazard pay" passive; (3) cards and data; (4) one tuning sitting. Starts after D61 confirms the Wizard's interim answer.
- **SC3's Assassin ambush kit (D64 = A, 2026-12-09):** one card and one relic that stack. Enemies a Movement-card dash passes through are marked and take extra damage for a few seconds. New code (corrected 2026-12-23): `dash_passed_through` exists since BD3b but carries only a count, so the relic needs a per-enemy target; a dash card can already apply a status to the enemies it passes (Excuse Me). Plus the mark's effect type: small to medium. Design: 15.7. Bot cost: medium; the bots don't dash through enemies on purpose, so SIM1 won't measure the kit unless SC3 gives the bot a dash-through rule or the qa check uses a scenario. The Assassin passive (isolated or crits) waits on STAT0 (GDD §8, D63).
- **SC3 Rogue subclasses** and **SC4 Fire subclasses:** one gameplay-dev sitting each for data plus small hooks (the money stat and cross-pool slot; cheat-death), then qa with SIM1 at 72 runs, smoke, docs. After D61.
- **Elementalist and the Water subclasses:** with Water.
- **D61 and D62 answered 2026-12-07,** so SC2-SC4 are unblocked after SC1. SC1 and the `--run-seed` shuffle micro-sitting can both chain.

### 15.7 Assassin (Rogue; D61, D64 = A, D68 = B) [PROPOSED numbers, game-lead 2026-12-23]

**Passive (decided, D68 = B):** `crit_chance` +0.15 and `crit_mult` +0.5 (150% -> 200%), card hits only. Rule text: "Your cards have +15% crit chance, and crits deal 200%."

**The mark.** A new status effect type, `damage_taken_up`: the holder takes `bonus` more damage from the player's direct hits (cards, attacks and relic hits; not status or zone ticks, and not a status detonation, which is those ticks cashed in).
- It applies before the crit roll, so the two multiply (STATS.md §7).
- There are two statuses of this type, one per source: `marked` (the card, +25%, 4 s) and `noted` (the relic, +15%, 4 s). Neither stacks with itself; a re-apply refreshes it. Held together they add up to +40%. So "one card and one relic that stack" (D64) holds, and recasting the card can't stand in for the relic.
- "Dash through" means a Movement card's `dash` with `pass_through`. Walk Through Everyone (a `pass_through` buff, no dash) and the Space dodge don't mark.

**Relic, "Noted, Thanks"** (pool `rogue_assassin`, tier 2; elite, relic room, merchant): enemies that any Movement-card dash passes through are Noted for 4 s. Only a run holding the Assassin is offered it.

**Cards** (pool `rogue_assassin`, all `reward`, physical, cone range 1.8 m unless said; names are placeholders):

| Card | Slot | Rarity | Cooldown modifier | Effect |
|---|---|---|---|---|
| Right Behind You (the ambush card) | movement | common | +1.0 | Dash 4.0 m at speed 16, passing through, hit radius 0.9: enemies passed through are Marked for 4 s. No damage. |
| Pointed Feedback | attack_single | common | 0.0 | Cone 9; +4 if the target is Marked. |
| Lucky Guess | utility | common | 0.0 | `crit_chance` +0.15 for 6 s, `refresh: true`. |
| Overprepared | attack_single | rare | +1.0 | Cone 20, half angle 30 degrees, range 2.0 m, knockback 3. One big hit, so a crit is worth waiting for. |
| Group Critique | attack_aoe | rare | 0.0 | AoE 14 in 2.5 m; +6 to Marked targets. |
| Effective Immediately | attack_single | legendary | +1.0 | Cone 22, range 2.0 m; +14 if the target is Marked. |

"If Marked" reads `marked` only, so the ambush card matters even with the relic.

### 15.8 Thief (Rogue; D61) [PROPOSED numbers, game-lead 2026-12-23]

**Passive (15.3's sketch):** `money_mult` +0.25 on money from won fights, and `slot_cooldown.utility` -15%. Rule text: "Fights pay 25% more. Utility slot (F) cooldown -15%. One card in each reward is stolen from another class."

**The steal slot.** A subclass data field, `steal`: `{ "pools": ["wizard"], "slots": 1 }`.
- In a normal card reward, the last slot draws from the listed pools instead of the run's own.
- It never draws from another class's subclass pool. It doesn't apply to the mini-boss offer, the pick-time offer or the merchant.
- It never offers the three Charge cards (Footnotes, Literature Review, Thesis Defense), listed in an optional `exclude` field: Charge does nothing for a Rogue holding only one of them.
- It uses the same rarity row and `requires` checks. If nothing is eligible, the slot falls back to a normal draw.

**Cards** (pool `rogue_thief`, all `reward`, physical). The identity is tempo: Utility casts feed the attack slots, and attacks feed Utility.

| Card | Slot | Rarity | Cooldown modifier | Effect |
|---|---|---|---|---|
| Petty Cash | attack_single | common | 0.0 | Cone 7, range 1.8 m; takes 0.5 s off the Utility cooldown. |
| Sticky Fingers | utility | common | 0.0 | `move_speed` +15% and `slot_cooldown.attack_aoe` -0.8 s for 5 s, `refresh: true`. |
| Leaving With Your Stapler | movement | common | 0.0 | Dash 4.5 m at speed 16, passing through; takes 1.0 s off the Utility cooldown. |
| Expense Fraud | attack_single | rare | +0.2 | Cone 9, range 1.8 m; +9 if a Utility card was cast within 2 s. |
| Inventory Shrinkage | attack_aoe | rare | 0.0 | AoE 13 in 2.5 m; +7 if a Utility card was cast within 2 s. |
| Hostile Acquisition | utility | legendary | +2.0 | `damage_mult` +25% for 5 s (`refresh: true`); takes 60 s off the Attack and Area cooldowns (both ready at once). |

No card prints money in this cut: MER1's economy was tuned without it, and a money-per-kill card needs a new effect type.

## Decided in this doc (game-lead defaults, logged in DECISIONS "2026-11-02 - BD0")

- Conditional and scaled damage doesn't count toward `CardDamageRule`; payoffs pass on base damage.
- Tags are derived from effects; only `Primer`, `Payoff`, `Keystone` (and later keywords) are authored.
- Relics use the card effect format; a relay autoload (`CombatEvents`) is the event bus, introduced in BD1 (cast history) and finished in BD2.
- New keystones are `reward`, other new cards `starter` (applied in 3d).
- ~~Every archetype deck keeps a pure escape Movement card while the dodge is off.~~ Now a recommendation (D29 = B, §8).
- The sim checks need a plan-aware bot; BD1 builds it.
