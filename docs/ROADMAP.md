# Roadmap

Milestones match `docs/GDD.md` §13. Task status within a milestone is tracked here; design intent lives in the GDD; one-off technical/assumption calls live in `docs/DECISIONS.md`.

## Milestone 1 — GDD v0.2 — **Done**
Engine, perspective, and slice classes/elements decided (Godot, 3D isometric, Rogue/Wizard, Fire/Water).

## Milestone 1.5 — Project scaffold — **Done**
- [x] Move `GDD.md` to `docs/GDD.md`
- [x] Create `/src /scenes /data /assets /tests /tools /docs` layout
- [x] `project.godot`, `.gitignore`, `.gitattributes` for Godot 4
- [x] Install Godot 4.7.2, verify headless run with zero errors/warnings
- [x] Pick and wire up a headless-runnable test framework (gdUnit4)
- [x] Root `CLAUDE.md` working agreements
- [x] Role agents in `.claude/agents/`
- [x] `README.md` with run/test instructions

## Milestone 2 — Combat Feel Prototype — **Done**
Goal: one arena room where moving, aiming, and using card slots already feels good. The only question this milestone answers is "is the core combat fun?"

- [x] Camera and player: fixed isometric 3D camera, capsule player, WASD movement, mouse-raycast aim, smooth camera follow
- [x] Basic attack: left click, fixed cooldown, melee arc (see DECISIONS.md)
- [x] Dodge roll: Space, i-frames, own cooldown, universal (separate from Movement slot)
- [x] Generic stat-modifier system (stub values, data-driven hook for future passives/equipment)
- [x] Card data schema + loader + validation (fails loudly on malformed JSON)
- [x] Effect-template registry: projectile, cone, aoe, dash, heal, apply_status, buff
- [x] Card slot system: 5 data-driven slots, mini-decks, shuffle/reshuffle, cooldown = base + modifier, dead-card swap with penalty cooldown
- [x] Status effect system, generic, with Burn as the first implementation
- [x] Damage/resistance model: elemental-only resistance, caps per GDD §7
- [x] Enemies: melee chaser, ranged shooter, resistant elemental type; health, hit reactions, knockback, simple chase AI
- [x] Wave spawner for the arena
- [x] HUD: 5 slot widgets (name, cooldown sweep, next-card preview), health bar
- [x] Debug overlay (F3): FPS, slot cooldowns, deck contents
- [x] Starter card set: ~12-15 JSON cards for Fire Rogue (class/element/neutral pools)
- [x] Juice pass: hit-stop, screen shake, damage numbers, hit flash, enemy attack telegraphs
- [x] Unit tests: cooldown math, slot cycling/reshuffle, dead-card swap penalty, resistance math, Burn tick, card schema validation
- [x] Headless bot-simulation stub in `/tools`
- [x] QA pass over the milestone before marking done

## Post-milestone polish
Small director-requested items between milestones. Not Milestone 3 scope.

- [x] **HP bars above enemies** — **Done** 2026-10-27 (qa PASS e60e515, 83/83 tests; playtester: no blockers)
  - **Shipped as:** `scenes/ui/EnemyHpBar.tscn`, `src/ui/EnemyHpBar.gd`, `src/ui/UiConfig.gd`, `assets/shaders/enemy_hp_bar.gdshader`, config in `data/ui.json` (`hp_bars`) - names differ from the brief's guesses below. Commits b31cbde, 0309f86, bcbfe34, e60e515. Ghost trail and Burn flame pip included; resistant enemies get a tinted thick frame + diamond pip.
  - **Goal:** every enemy shows a world-space health bar so the player can read fight state at a glance.
  - **Owner sequence:** gameplay-dev -> ux-designer -> qa -> playtester -> game-lead (close).
  - **Files likely touched:** new `scenes/ui/EnemyHealthBar.tscn` + `src/ui/EnemyHealthBar.gd`, `scenes/enemies/*.tscn`, `scenes/debug/TrainingDummy.tscn`, new data config (e.g. `data/enemy_health_bar.json`), `src/combat/Health.gd` (read-only unless a signal is missing), new tests in `tests/unit/`.
  - **GDD sections:** §3 (fixed isometric camera), §7 (elemental resistance), combat-feel/readability notes. Visibility default logged in `docs/DECISIONS.md` (2026-10-27).
  - **Acceptance criteria:**
    1. Every enemy (melee chaser, ranged shooter, fire-resistant golem) and the TrainingDummy shows a health bar floating above it in world space.
    2. The bar always faces the camera, has a consistent on-screen size under the fixed orthographic isometric camera, and stays readable when enemies are clustered.
    3. Fill is proportional to current/max HP and updates immediately on damage, healing, and Burn ticks. Ghost trail (lighter segment draining after the main bar drops) is nice-to-have, only if cheap.
    4. Visibility follows the config value (default: always visible while alive, hidden on death). Changing the rule (e.g. "show only after damage") must be a data change, not a code change.
    5. Enemy types are distinguishable where it helps (e.g. a subtle tint or marker for elemental resistance), never relying on color alone. Kept simple.
    6. Optional if trivial: a small Burn status indicator on the bar; otherwise logged as a follow-up item.
    7. Performance: no per-frame allocations, no SubViewport per enemy, no Control node per enemy. Lightweight billboard approach (billboard quad meshes with an unshaded material or one small shared shader).
    8. One reusable scene driven by `Health` signals (`health_changed`, `died`); no per-frame HP polling; no hardcoded enemy types inside the bar.
  - **Done requires:**
    - qa PASS: tests for ratio math, clamping at 0 and at max, updates on damage and heal, hidden on death, no errors when an enemy spawns or is freed mid-frame; full suite green; 20-second headless run; zero errors and warnings.
    - playtester report with no blockers: smoke check, a screenshot of a wave, readability notes.
  - **Follow-ups** (director answers 2026-10-27, logged in `docs/DECISIONS.md`):
    - [x] (a) gameplay-dev: screenshot tooling - **done** (f468959, 96ca1a1, 083a8cf; qa PASS on 083a8cf, 91/91 tests). `powershell -File tools\capture_screenshot.ps1 -Scenario hp_bars -After "2.0,2.9,3.6"` (see README).
    - [ ] (b) visual check - **partially covered** by an hp_bars capture: damaged fills, Burn triangles, and resistant frames read clearly; ghost segment is subtle at 720p; in a very tight cluster bars stack and are hard to match to bodies. **Remaining:** director's hands-on look at bars over/near the player while playing.
    - [ ] (c) ux-designer (later): resistance marker reads as "armoured", not "resists fire". Director: acceptable for now; tooltip/legend stays open for later.
    - ~~(d) size bump~~ - dropped; director says size is fine.
    - [ ] (e) ux-designer (small): damage-number readability - numbers are ~10 px at 720p and hard to read (pre-existing, not caused by the bars).
    - [ ] (f) ux-designer (optional, config-only in `data/ui.json`): make the ghost segment more visible at 720p.
  - **Deferred idea (not a task):** show HP as a number or % (e.g. "34/100") on or near the bar.

## Post-milestone polish 1
Director-approved combined polish pass before Milestone 3 (2026-10-27). **Not Milestone 3.** Every slice runs the full loop one role at a time: game-lead brief -> gameplay-dev -> ux-designer (anything seen or clicked) -> qa (PASS/FAIL) -> playtester (smoke check + play) -> game-lead close. Commit after each slice; update `docs/STATE.md` between slices.

**Standing rules for every slice:** typed GDScript, content as data, placeholder visuals only, small commits, repo always runs. Tuned numbers and assumptions go in `docs/DECISIONS.md`.

**qa note on "zero warnings":** `docs/DECISIONS.md` (2026-10-26, test framework) records that ordinary GDScript lint warnings do not print in any CLI mode in Godot 4.7.2. qa reports "zero errors/warnings" only for what `--headless --editor --quit`, the 20 s `--headless --quit-after 1200` run, and the test runner actually surface, and says so explicitly. No blanket "zero warnings" claim.

**Visual verification:** use `tools/capture_screenshot.ps1 -Scenario <name> -After "<s,...>"` (README). New scenarios may be added to `data/scenarios.json` for a slice.

**Pass definition of done:** zero errors (and CLI-visible warnings) on `--headless --editor --quit` and a 20 s headless run; full suite green; SceneSelfCheck passes; one playtester report in `docs/playtests/` covering the whole pass with screenshots of each skill type cast, an auto light attack and a heavy attack, the death + game over flow, the HUD at 1280x720 / 1920x1080 / 2560x1440, and a wave at the new density, explicitly saying whether any single enemy feels unfair or unreadable; every tuned number in `docs/DECISIONS.md`; STATE.md points at Milestone 3a.

- [x] **Slice 0: Record director decisions (docs only)** - **Done** 2026-10-27 (game-lead)
  - GDD §9: reward offer is pick 1 of 3 or reject the whole offer; reject token spent only on whole-offer reject; 3 rejects per run; offer size is data. Reward screen NOT built (Milestone 3b).
  - GDD §1: density principle `[DIRECTOR DECISION]`.
  - GDD §3: light attack auto on a timer + left click; heavy attack right click.
  - GDD §15 (new, appended so existing §13/§14 references stay valid): survivor-style level-up layer `[IDEA, not scheduled]`, DO NOT IMPLEMENT.
  - GDD §14 item 1 narrowed to shops/drops only.

- [x] **Slice 1: Death and game over** - **Done** 2026-10-27 (game-lead). gameplay-dev 9744135, ux-designer 99f6af2, qa PASS 1f24ceb (`docs/reviews/2026-10-27-polish1-slice1-qa.md`, real 5x reload soak via `tools/run_reload_cycle.ps1`), playtester no blocker d268f19 (`docs/playtests/2026-10-27-polish1-slice1-death.md`).
  - **Follow-ups (not blocking):** (s1-a) death beat is subtle in stills: only the topple reads; add a flash/stronger grey-out cue, fold into Slice 4 (visuals); director to watch the slow-mo once. (s1-b) killing-blow damage number tiny/overlapping, joins follow-up (e). (s1-c) "Enter or Space" hint detached from button; world/HP bars show through backdrop (consider darker dim). (s1-d) HUD HP bar thin/low contrast, fold into Slice 2. (s1-e) in-flight projectiles still hit after death; enemies idle not wander; Burn ticks on dead player (harmless). (s1-f) first contact ~1 s after spawn, fold into Slice 5 density review.
  - **Owner sequence:** gameplay-dev -> ux-designer (Game Over screen) -> qa -> playtester -> game-lead.
  - **GDD:** §1 (density/readability), §11 (feel, tone), §3.
  - **Investigation result (game-lead, read-only):** the top-left "0 / 30" is **player HP** (`src/ui/Hud.gd:30`, `"%d / %d"` of `player.health`). `Player.gd` never connects `Health.died`, so when HP hits 0 nothing happens and the player keeps moving and casting at 0. That is what the director saw. Before the camera fix the unseen player died to wave 1 within ~7 s (STATE.md). Fix: handle death. Label the HUD value clearly (e.g. "HP 0 / 30").
  - **Note:** `Health` already guards double death (`_is_dead`, emits `died` once). Consume that signal. Don't build a second guard; do test it under simultaneous hits and Burn ticks.
  - **Files likely touched:** `src/player/Player.gd`, `src/enemies/Enemy.gd` (targets the player without checking death), `src/enemies/EnemySpawner.gd` (stop/reset waves), `src/main/Main.gd` (restart orchestration), `src/ui/Hud.gd`, new `scenes/ui/GameOverScreen.tscn` + `src/ui/GameOverScreen.gd`, `src/core/Juice.gd` (slow-mo beat), `data/ui.json` or a new data entry for death timings, `data/input_bindings.json` if "Try again" gets a key, tests in `tests/unit/`.
  - **Acceptance criteria:**
    1. At HP <= 0 the player dies exactly once: input disabled, placeholder death animation (collapse or flash), short slow-mo or hit-stop beat, then the Game Over screen.
    2. Death is idempotent: simultaneous hits or Burn ticks cannot trigger two game-overs.
    3. After death: no damage taken or dealt by the player, no card use, no dodge, no basic attack. Enemies stop chasing and attacking (idle or wander).
    4. A clear death signal/event exists that the Milestone 3 run system can listen to later (e.g. a `player_died` signal on Player or a small event hub). Don't build the run system.
    5. "Try again" cleanly restarts the arena: fresh HP, decks, cooldowns, enemies, wave state, status effects, timers; no leaked nodes, no stale signal connections, `Engine.time_scale` restored to 1.0. Simplest acceptable approach is a scene reload; log the choice.
    6. Enemy death still works, and effects, damage numbers, and HP bars clean up.
    7. ux-designer: Game Over screen is readable, dry in tone (GDD §11), and "Try again" is unmistakable (large, focused by default, keyboard + mouse).
    8. HUD HP value is clearly labelled.
  - **qa tests:** death at exactly 0 and below 0; idempotent death (two hits same frame, hit + Burn tick); input blocked after death; enemies stop targeting; restart resets all state (HP, decks, cooldowns, enemy count, wave index, time_scale); no errors and no orphan growth across e.g. 5 repeated death/restart cycles.
  - **playtester:** smoke check; screenshots of death beat and Game Over screen; is "Try again" obvious?

- [x] **Slice 2: HUD text overflow and safe layout** - **Done** 2026-10-27 (game-lead). ux-designer f5b0c19, qa PASS 88732cf (`docs/reviews/2026-10-27-polish1-slice2-qa.md`), playtester no blocker 366eabd (`docs/playtests/2026-10-27-polish1-slice2-hud.md`).
  - **Follow-ups:** (s2-a) raise `preview_min_font_size` 9 -> 10 (decided, see DECISIONS; ux-designer does it in Slice 3). (s2-b) slot cooldown/ready state not visible: ux-designer in Slice 3 alongside attack timer indicators. (s2-c) two-line "Next:" looks ragged; HP bar low-HP cue and colour distinct from enemy bars (nice-to-have). (s2-d) pale blue triangle top-left at 8 s, unknown (likely world/sky edge, seen by ux too at wide aspect) - check in Slice 4. (s2-e) no test for F3 overlay or slots ignoring mouse; qa adds in Slice 3 (left click attack must not be eaten by slots).
  - **Owner sequence:** ux-designer (lead; gameplay-dev only if a data hook is missing) -> qa -> playtester -> game-lead.
  - **GDD:** §4 (next card visible), §11.
  - **Files likely touched:** `scenes/ui/Hud.tscn`, `scenes/ui/CardSlotWidget.tscn`, `src/ui/CardSlotWidget.gd`, `src/ui/Hud.gd`, `src/ui/DebugOverlay.gd`, `data/ui.json` (font sizes, min size, margins), `src/cards/CardSchema.gd` (name-length warning), tests.
  - **Acceptance criteria:**
    1. Slot widgets have a fixed size; the five slots always align and nothing shifts. Cooldown bar and next-card preview have fixed positions.
    2. Card names: max two lines, then shrink font to a minimum (data value), and only as a last resort truncate with an ellipsis. Same rules for the "Next:" preview.
    3. Full name available in the F3 overlay, and as a tooltip if cheap.
    4. Bottom HUD anchored with safe margins; nothing touches or crosses a screen edge at 1280x720, 1920x1080, 2560x1440 (capture all three).
    5. Schema **warning** (not failure) for card names over 25 characters; logged in DECISIONS.md.
  - **qa tests:** a check that loads every card in `/data/cards` and flags any name or flavor line that would not fit at the minimum font size; a deliberately ~60-character name (test fixture, not a real card) does not overflow; layout checks at the three resolutions.
  - **playtester:** HUD screenshots at the three resolutions.

- [x] **Slice 3: Automatic light attack, manual heavy attack** - **Done** 2026-10-27 (game-lead). gameplay-dev 1c12fd9 + de415be, ux-designer b4011aa, qa PASS ed0bf58 (`docs/reviews/2026-10-27-polish1-slice3-qa.md`), playtester no blocker e8b7e45 (`docs/playtests/2026-10-27-polish1-slice3-attacks.md`).
  - **Folded into Slice 4:** (s3-a) wedge drawn to `range` but hits reach ~range + 0.45 (hurtbox radius) - fix under criterion 4. (s3-b) auto light flash too faint/short (pale tan, 0.12 s); damage numbers tiny. (s3-c) heavy wind-up telegraph indistinguishable from impact in stills (muddy brown) - needs a distinct telegraph look. (s3-d) blue triangle top-left (also s2-d) - investigate.
  - **Other follow-ups:** (s3-e) LMB meter thin and unlabelled. (s3-f) slot cooling state still unverified in live play (no card cast in scenarios) - add a scenario that casts a card. (s3-g) clustered enemy HP bars unreadable in crowds -> Slice 5. (s3-h) F3 DebugOverlay Panel has STOP mouse filter (dev-only). (s3-i) same-tick test weak (min gap masks ordering). (s3-j) attacks poll `Input`; latch in `_unhandled_input` before the 3b reward screen.
  - **Balance proposals for the director (no change until decided):** (P1) spam-click light ~32 DPS vs auto ~13.3 (2.4x): lower cap to 0.4 s gap? (P2) heavy ~12.2 single-target DPS is below auto light: give it a reason (stagger, bonus damage)? (P3) root/slow during heavy wind-up? (P4) auto light 8 dmg beats most cheap cards (5-9): intended? (P5, info) 4a fixed projectile hit radius to read data: Flaming Nonsense 0.25 -> 0.3 actual. (P6, info) same fix widened all ranged enemy shots 0.25 -> 0.3 (kept, see DECISIONS 2026-10-28).
  - **Owner sequence:** gameplay-dev -> ux-designer (timer indicators, bindings) -> qa -> playtester (feel report) -> game-lead.
  - **GDD:** §3 (as updated in Slice 0), §11, §12 (data-driven).
  - **Files likely touched:** `src/player/Player.gd` (replace the export-based basic attack), new attack config in `/data` (e.g. `data/attacks.json`) + loader/validation, `src/core/StatModifiers.gd` (read-only unless a hook is missing), `src/combat/EffectTemplates.gd` / `MeleeQuery.gd` (reuse, no new template), `data/input_bindings.json` (`attack_light` LEFT, `attack_heavy` RIGHT), `src/ui/Hud.gd` + small indicator widgets, tests.
  - **Acceptance criteria:**
    1. Each attack type (light, heavy) is data: `auto` (bool), interval/cooldown, damage, range, arc, wind-up, knockback, effect settings (hit-stop, shake, color/scale).
    2. Light: auto-fires on its interval toward mouse aim; **default (logged): only when at least one enemy is within range and arc**, so it never whiffs.
    3. Left click fires light immediately and restarts the auto timer; a click on the same tick as the auto timer fires once, never twice.
    4. Right click fires heavy: longer cooldown, visible wind-up telegraph, wider arc, more damage, stronger knockback, bigger hit-stop and shake. Manual by default; setting heavy `auto: true` in data is the only change needed to make it automatic.
    5. Intervals/cooldowns resolve through `StatModifiers` (e.g. `attack_interval.light`, `attack_cooldown.heavy`) so passives/gear can speed them up.
    6. Both reuse shared effect templates; heavy looks clearly different from light. Neither uses card slots, affects slot cooldowns, or is affected by dead-card swap.
    7. Nothing fires while dead (Slice 1) or in any already-blocking state (e.g. during dodge if dodge already blocks attacks; keep existing rules).
    8. Bindings configurable via `data/input_bindings.json`, defaults left/right click.
    9. ux-designer: small, unobtrusive light and heavy timer indicators.
    10. Placeholder numbers logged in DECISIONS.md.
  - **Also in this slice (from Slice 2 follow-ups):** ux-designer raises `preview_min_font_size` to 10 (s2-a) and adds a visible slot cooldown/ready state (s2-b); qa tests that HUD slots don't swallow left clicks (s2-e).
  - **qa tests:** auto interval math incl. modifiers; manual click resets timer; no double fire; no fire without a target in range/arc; no fire while dead; heavy cooldown; data flag switches heavy to auto.
  - **playtester:** does auto-fire feel good; is clicking worth doing; is heavy meaningfully different; is auto light too strong or weak versus cards. Screenshot of an auto light and a heavy attack.

- [x] **Slice 4: Skill visuals and targeting readability** - **Done** 2026-10-28 (game-lead). 4a-4c built, qa PASS 6f82a4b + re-check 8cc7b92, playtester no blocker 68324d2 (`docs/playtests/2026-10-28-polish1-slice4-3b.md`).
  - **Owner sequence:** gameplay-dev (effect visuals, pooling, hitbox-driven sizing) -> ux-designer (aim indicator, ground markers, readability tuning) -> qa -> playtester -> game-lead.
  - **Sub-steps (scoping split, 2026-10-28; each one committed and runnable on its own):**
    - [x] **4a, foundation (gameplay-dev):** BUILT 2026-10-28 (42f4599..91587d5, 187/187 tests, reload soak clean); qa at 4d. Note for balance: projectile hit radius now really reads data (Flaming Nonsense 0.25 -> 0.3, bug fix). 4b hint: card_cast enemies clump on the player by ~1.5 s; consider stationary enemies for shots.
      s3-f card-cast capture scenario first (casts each card/template type, verifies slot cooling live); shared pooled VFX node with a simultaneous-effect cap from data; element visual data (color/scale) added to the existing element entries in `data/pools.json` (no parallel `elements.json` unless logged why); hitbox-driven sizing for cone, aoe, projectile plus the visual-vs-hitbox test; s3-a fix (default: draw the wedge to the current effective reach, range + hurtbox radius; don't change the hit query).
    - [x] **4b, template visuals (gameplay-dev):** BUILT 2026-10-28 (ba993b4..7755fbf, 208/208 tests, soak OK); qa at 4d. qa must check: soak flake (time_scale 0.25 ~1/8 runs, 250 ms grace added; pre-existing or not unverified), vfx cap 48 -> 64, projectile Area3D not pooled (visual is), enemy shots neutral-colored, player hit flash was dead code until now (now visible). Left: dodge roll has no trail.
      all seven template visuals from criterion 1; s3-b (stronger light flash), s3-c (distinct heavy telegraph look), s1-a (death flash/grey-out); s3-d/s2-d blue triangle, investigate and fix if cheap.
    - [x] **4c, aim and markers (gameplay-dev exposes aim point/direction if missing, then ux-designer draws):** aim reticle, direction line/arc, cast ground markers, readability tuning. BUILT 2026-10-28 (7d8817e..51fc5b0, 221/221, soak OK); qa at 4d. Follow-ups: (s4-a) enemy vs player physical shots both neutral cream, team tint needs code in `ElementVisuals` (gameplay-dev, later); (s4-b) tall golems occlude ground shapes and reticle -> Slice 5 enemy review; (s4-c) cone sweep duration 0.25 s is a constant in `TemplateVfx.cone_sweep`, move to data; (s4-d) dodge roll has no trail; (s4-e) director: check reticle with a real mouse and at 1440p.
    - [ ] **4d:** qa (whole slice) PASS 6f82a4b (`docs/reviews/2026-10-28-polish1-slice4-qa.md`), with should-fix S4-1/2/3 -> gameplay-dev fix pass done 5807412..b5180a8 -> qa re-check RESOLVED/PASS 8cc7b92 -> playtester folded into the Slice 3b playtest (one report, see DECISIONS 2026-10-28) -> playtester -> game-lead close. Follow-ups from review: S4-4 scenario flags unvalidated; DamageNumber only colors fire; CardDatabase fixture leak between suites (call `load_all()`).
    - Criterion 6 (hold-to-preview): proposal logged by game-lead in DECISIONS.md 2026-10-28. Done, no code.
  - **GDD:** §11 (shared templates recolored/rescaled per element), CLAUDE.md "Content is data".
  - **Also in this slice (from earlier follow-ups):** s1-a (stronger death cue: flash/grey-out), s3-a (attack wedge vs real reach), s3-b (light flash readability), s3-c (distinct heavy telegraph), s3-d/s2-d (blue triangle), s3-f (a capture scenario that casts each card/skill type, needed for this slice's screenshots and to verify slot cooling live). Note: scenarios default player HP to 9999 (`Scenario.gd`), so scenario shots say nothing about danger.
  - **Files likely touched:** `src/combat/EffectTemplates.gd`, `src/combat/Projectile.gd`, new `src/effects/*` (pooled visual nodes), `scenes/effects/*`, new element visual data (e.g. `data/elements.json` with color/scale; per-card overrides optional), `src/player/Player.gd` (aim indicator), `src/combat/StatusEffectManager.gd` (Burn visual hook), tests.
  - **Acceptance criteria:**
    1. Every template gets basic particles/animation, built once: projectile (trail, muzzle flash, impact burst); cone/melee arcs (sweep matching true shape and range); aoe (ground radius indicator, wind-up flash, impact burst); dash/movement (trail, start/end puffs); heal (rising sparkles); buff (short aura/ring); apply_status Burn (persistent flame on the enemy for the duration).
    2. Element looks are recolor/rescale from data; Fire is orange/red. Adding Water later is a data change only.
    3. Aim indicator: subtle ground reticle at the target point plus a direction line/arc. Aimed skills show a brief ground marker at the target or along the path on cast.
    4. **Visuals match hitboxes:** visual size is driven by the same data as the hitbox; a test asserts it for cone, aoe, and projectile. A visual that lies about the hit area is a bug.
    5. Performance: pooled/reused instances, a cap on simultaneous effects (data value), no per-frame allocations, cheapest particle type that runs headless (choice logged). Effects free/return themselves, don't leak over many casts, and don't error if caster or target is freed mid-effect.
    6. Hold-to-preview mode: game-lead logs a proposal only. Don't build it.
  - **qa tests:** visual-vs-hitbox size test; pool cap and no leak over N casts; caster/target freed mid-effect; headless run clean.
  - **playtester:** from a screenshot or short capture, can you tell which skill was cast, where it went, what it hit? Screenshots of each template type.

- [x] **Slice 3b: Attack rework (director decisions 2026-10-28, resolves P1-P4)** - **Done** 2026-10-28 (game-lead). qa PASS 552ef04 + re-check 0d454ae, playtester no blocker 68324d2. Playtest follow-ups -> Slice 5 (damage numbers, Pointy Stick visibility, weak cone/heal/dash reads); balance calls D4/D5 for the director.
  - **GDD:** §3 "Role of basic attacks [DIRECTOR DECISION, 2026-10-28]", §7 (statuses), §4 (slot cooldowns). DECISIONS 2026-10-28 "[DIRECTOR DECISION] Role of basic attacks".
  - **Owner sequence:** 3b-1 gameplay-dev -> 3b-2 gameplay-dev -> 3b-3 ux-designer -> 3b-4 qa (whole 3b) -> playtester (one report covering Slice 4 visuals and 3b) -> game-lead closes Slice 4 and 3b.
  - [x] **3b-1, click cap and cards-beat-light (gameplay-dev):** BUILT 2026-10-28 (961d7c6..4fb5b57, 260/260). Light 8 -> 3; Shrug Bomb 5 -> 12, Everyone Calm Down 8 -> 16; table in DECISIONS. Director call D4 (OPEN_ITEMS). qa at 3b-4.
   
    1. Replace light `manual_min_gap` with `manual_click_max_rate_ratio` (1.5). Min gap = resolved auto interval / ratio (0.4 s at 0.6 s), so it scales with attack-speed modifiers. Heavy keeps "click only when ready".
    2. Rule (game-lead default, logged): a **damage card** is any card in an `attack_single` or `attack_aoe` slot. Each must satisfy both:
       - (a) per-cast damage >= 1.5x the light hit.
       - (b) single-target DPS while cycling (per-cast / (slot base cooldown + modifier)) > auto light DPS.

       Per-cast damage includes guaranteed status damage from the card itself (e.g. Burn ticks over full duration, no resistance). Movement, utility and recovery cards are exempt and unchanged (Blaze and Bail is listed, but exempt). Fast, low-damage exceptions are allowed only with a logged `rule_exception` reason in the card data.
    3. Lower the light per-hit damage (8) and raise damage cards until the rule holds. Do not change non-damage cards, enemy numbers, or the light interval. If the rule forces any card past ~2x its current damage, still apply the simplest compliant numbers, and put a proposal in the hand-back (for example, slowing the light interval).
    4. A data validation check and a test that fail when any damage card breaks the rule.
    5. A before/after table in DECISIONS: every damage card's cast damage, slot cooldown and DPS, plus light and heavy for comparison. Also report rough time-to-kill per enemy type, before and after.
  - [x] **3b-2, heavy redesign (gameplay-dev):** BUILT 2026-10-28 (7192e13..ee9adbe, 292/292, soak OK). Rogue heavy 8.5 / 1.8 s (4.72 DPS direct, about 5.8 with Burn), arc area 3x light, stun, 50% Burn; Wizard `targeted_aoe` is data-only with a scenario. Director call D5. Follow-ups: (3b-a) a character entry in `/data` replacing the Player `owned_pools` export -> Milestone 3a; (3b-b) a Burn refresh resets its tick timer, so refreshes faster than 1 s deal 0 Burn (pre-existing; gameplay-dev, later); (3b-c) `attack_started` emitted before the wind-up state is set; (3b-d) re-stun emits no signal; qa at 3b-4.
   
    1. Per-class heavy definitions in data (for example under `heavy`, keyed by class id; the current character's class picks one). Shapes:
       - `arc`: wide melee, larger area than light.
       - `targeted_aoe`: centred on the mouse point, capped at `max_range`, with a ground telegraph during the wind-up. Clamp the target to the max range and the arena, with no errors when off the arena.
    2. Rogue heavy [PROPOSED]: wide arc, burst, a brief stun on hit. Wizard heavy [PROPOSED]: `targeted_aoe`, as a data definition only, proven by a test and a capture scenario. Do NOT build the Wizard class.
    3. Heavy numbers (default, updated after 3b-1, light is now 3 / 0.6 s = 5 DPS): about 8.5 per 1.8 s (4.7 direct DPS, burst 2.8x light). The current 22 beats every card and must come down. Burst per hit clearly larger than light (>= 2.5x), area meaningfully larger, sustained single-target DPS slightly below light. Report the final numbers.
    4. Element flavour: element status (Burn for Fire), chance = element base chance x the attack's `status_chance_multiplier`. Defaults: base 0.2 (in element data), light multiplier 0.0, heavy 2.5 (= 50%), heavy Burn duration 3 s. All in data.
    5. Stun: a new generic status in `statuses.json`. Stunned enemies don't move or attack, and an active wind-up is cancelled. Defaults:
       - Base duration 0.6 s.
       - Diminishing returns: each repeat within a 1.5 s window (was 4 s; changed by game-lead after 3b-2) x0.5; immune after the third stun until the window clears.
       - Elites x0.5; bosses immune.
       - Enemy `rank` (normal/elite/boss) in `data/enemies.json`. Current enemies are all normal unless logged otherwise. Test fixtures cover elite and boss.
    6. Wind-up slow: -35% move speed via StatModifiers, for the wind-up only. Removed on release, death, cancel, and scene reload. Never a root.
  - [x] **3b-3, ux-designer:** BUILT 2026-10-28 (8a9c704..ad9ee04, 306/306, soak OK). Stun stars + desaturate tint, IMMUNE popup (rate-limited), growing targeted_aoe telegraph, DR window 1.5 s. Follow-up (3b-e): IMMUNE can sit behind HP bars in tight crowds -> Slice 5 bar work. qa at 3b-4.
   
    - A clear stunned cue on enemies (for example spinning stars or a ring plus desaturation, via the shared pool).
    - A readable `targeted_aoe` ground telegraph that matches the hitbox via VfxSizing.
    - Heavy meter or labels updated if the heavy's shape or class matters to the player.
    - Any new bindings in `input_bindings.json`.
  - [ ] **3b-4, qa:** PASS 552ef04 (`docs/reviews/2026-10-28-polish1-slice3b-qa.md`, 326/326, DoD clean) with should-fix items. **Fix pass (gameplay-dev) done 9d91d7a..cdcdf47, 337/337; Fine, Burn Then 7 -> 12 (accepted, game-lead):** S3B-1 (Burn keeps its tick phase on refresh, and the card rule credits only the Burn that really lands, then Fine, Burn Then is retuned to comply), S3B-3..S3B-8, S4-4. qa re-check PASS 0d454ae (337/337, all RESOLVED; CHANGELOG accuracy PASS). Then the playtester (in progress) (Slice 4 + 3b), then close. S3B-2 (IMMUNE clipped by HP bars) -> Slice 5.
  - **qa tests:**
    - The click ratio never exceeds ratio x auto DPS, including under attack-speed modifiers.
    - The card rule check (fails on a bad fixture).
    - Stun: applies and expires; diminishing returns; elite and boss rules; stunned enemies don't move or attack.
    - Status chance multiplier math (seeded).
    - Wind-up slow is applied and removed, including on death and interruption.
    - `targeted_aoe` range cap; no errors when the target is off the arena.
    - DoD: zero errors and warnings on startup and in a 20 s headless run; full suite passes; SceneSelfCheck passes.
  - **playtester:** the heavy (stun, slow, element status, area), light-vs-card balance, and the 1.5x click cap, plus the Slice 4 questions (can you tell what was cast, where it went, what it hit). Screenshots.

- [x] **Slice 5: Wave density, enemy readability, HP bars** - **Done** 2026-10-28 (game-lead). 5a + 5b built; qa FAIL c13a43a -> fix pass -> re-check PASS 45ae002 (417/417); playtester no blocker f79455f (`docs/playtests/2026-10-28-polish1-slice5.md`). HP bar default: stays `always_alive` pending director D7 (playtester and ux both recommend B). Playtest should-fix items -> 5d.
- [x] **5d: Crowd readability follow-up** - **Done** 2026-10-28 (game-lead). Re-check PASS 957fa16 (in the Slice 6 review). Playtest folds into the pass close-out. BUILT 2026-10-28 (6db688d..0ca0afb, 426/426): steering raises spread frames from about 33-48% to 84-96%, the dummy is out, stats are in data. qa FAIL 8751371 (`docs/reviews/2026-10-28-polish1-5d-qa.md`): blockers S5d-1 (the in-range slide isn't speed-clamped; flaky test) and S5d-2 (stats validator never called on load), should-fix F1 (swirl side from instance id, not seeded). Fix pass done c3d244f..b1383f0 (435/435, 3 consecutive runs; spacing 84-86%). The qa re-check is folded into 6c. Original title: **5d (gameplay-dev -> qa, folded into the pass close-out playtest)**
  - (1) Separation steering for chasers (F-E3). Chasers must not stack into one blob on the player; the overlapping wedges and the hidden player were the playtest's top finding. Parameters go in data. Make sure the wedge telegraphs still match the real hits.
  - (2) Remove the TrainingDummy from the normal run (keep it available to scenarios). It reads as an enemy and clutters every run.
  - (3) Move per-type enemy combat stats (wind-up, damage, speeds, cooldown) from scene exports into `data/enemies.json`, with values unchanged. Only if it fits in the sitting; otherwise list it as a follow-up.
  - **qa:** no stacking (minimum pair distance over a seeded wave sim), telegraph/hit match, wave sim clean, DoD.
- **Slice 5 brief and sub-steps (reference, done):**
  - **Owner sequence:** gameplay-dev (spawner, enemy fixes, bar rendering) -> ux-designer (bar visibility/size options) -> qa (incl. bot-sim) -> playtester (compare bar options, density screenshots) -> game-lead (pick bar default, close).
  - **GDD:** §1 density principle, §7.
  - **Sub-steps (game-lead, 2026-10-28):**
    - [x] **5a, gameplay-dev:** BUILT 2026-10-28 (3af4538..8e05395, 365/365, soak OK). Waves `data/waves.json` (cap 12, 4 stages), enemy wedge/lane telegraphs, 1.5 s spawn grace, depth-tested bars (1.4x0.19 -> 1.2x0.16), golem capsule hurtbox (N1), enemy team tint (D3-A), arena walls, `tools/run_wave_sim.ps1`. Director: D6 (golem wind-up). Follow-ups F-E2 (thin roles), F-E3 (no separation steering), F-E5 (stun cancel cue). qa at 5c.
      criteria 1-3 and 5. Also:
      - Rendering side of criterion 4 (bar depth/priority).
      - N1: per-enemy reach for ground shapes vs the golem box hurtbox, or a capsule hurtbox.
      - D3 default A: team tint for shots, so enemy shots look different from player physical shots. Code in `ElementVisuals`, colour in data.
      - Reuse the physics query in `Player._attack_has_target` if profiling at the new density shows a cost.
      - s1-f: first contact about 1 s after spawn; add a spawn grace.
    - [x] **5b, ux-designer:** BUILT 2026-10-28 (058d3dd..642b1ee, 378/378, soak OK). Bar modes as data (shipped value still `always_alive`; director call D7), damage numbers ~12 -> ~20 px with merge/cap 16, IMMUNE above bars, cone/heal/dash/projectile reads in data, stun-cancel ring. Follow-up (5-a): the player's damage-taken numbers look like damage dealt (needs a caller change, gameplay-dev, later). qa at 5c.
      bar visibility modes as data (criterion 4). Also:
      - S3B-2: the IMMUNE popup is drawn above HP bars.
      - Damage numbers readable at 720p (old follow-up (e), playtest should-fix).
      - Pointy Stick / neutral projectile clearly visible.
      - s4-c: cone sweep duration moves to data, with the cone, heal sparkle and dash trail reads strengthened.
      - s4-b: golem occlusion of ground shapes (cheap fix or a note).
    - [x] **5c:** qa FAIL c13a43a (`docs/reviews/2026-10-28-polish1-slice5-qa.md`): blocker S5-1 (old bot-sim broken since 058d3dd, and it still printed OK). One intentionally red test until it's fixed. **Fix pass (gameplay-dev) done e100f09..2669d26, 416/416, bot-sim fixed, golem wind-up 0.7 s (D6-A).** qa re-check PASS 45ae002 (417/417). Playtester in progress. Items were: S5-1, S5-2..S5-7, S5-10, D6 default A, README CR bytes (S5-8), untracked .uid files. Then the qa re-check -> playtester -> close. Original line: qa (incl. bot-sim at the new density) -> playtester -> game-lead picks the bar default and closes.
  - **Also in this slice:** (s4-b) tall golems occlude ground shapes; (N1) ground shapes understate hit area vs FireResistantGolem box hurtbox (~20-30 cm short; per-enemy reach or accept); s3-g (enemy HP bars clump into an unreadable cluster in crowds), s1-f (first contact ~1 s after spawn).
  - **Files likely touched:** `src/enemies/EnemySpawner.gd`, new wave table data (e.g. `data/waves.json`), `src/enemies/Enemy.gd`, `scenes/enemies/*.tscn`, `src/ui/EnemyHpBar.gd`, `assets/shaders/enemy_hp_bar.gdshader`, `data/ui.json`, `tools/bot_sim.gd`, tests.
  - **Acceptance criteria:**
    1. Spawner holds about 6 to 15 simultaneous enemies, waves arrive in stages; cap and wave table are data.
    2. Each enemy type reviewed against the density principle (clear telegraph, distinct role, punishable window); findings in DECISIONS.md; cheap fixes done, rest listed as follow-ups.
    3. Enemy damage checked against player HP and the dodge i-frame window; numbers reported, adjustments proposed, any balance change logged.
    4. HP bar visibility default re-evaluated (always / after damage / hidden at full / always for elites+bosses) as a data config value. Bars depth-tested or otherwise not drawn over unrelated models, slightly smaller, consistent on-screen size.
    5. Headless bot-sim at the new density: report crashes, NaN, soft locks.
  - **qa tests:** spawner cap never exceeded; wave staging from data; bar config modes; bot-sim clean.
  - **playtester:** screenshots comparing bar options at the new density; a wave screenshot; explicitly say whether any single enemy feels unfair or unreadable. game-lead picks and logs the bar default.

- [x] **Slice 6: Hold-to-preview casting and a minimal settings screen (director D2 = C, 2026-10-28)** - **Done** 2026-10-28 (game-lead). 6a + 6b built; qa FAIL 957fa16 -> fix pass -> re-check PASS 57be0a1 (542/542); tech-writer docs pass 6f67367..af47c91. The playtest folds into the pass close-out.
  - **GDD:** §3 "Hold-to-preview casting [DIRECTOR DECISION, 2026-10-28]", §4. DECISIONS 2026-10-28 "Answers to D1-D7".
  - **Owner sequence:** 6a gameplay-dev -> 6b ux-designer -> 6c qa -> playtest folded into the pass close-out -> game-lead.
  - [x] **6a, gameplay-dev:** BUILT 2026-10-28 (37c42b6..4f5220e, 495/495). Settings store + `Settings` autoload, `CastInput` latched in `_unhandled_input` (s3-j closed), `CastPreview` sized via VfxSizing, `GamePause` with Juice freeze/thaw, `cast_preview` scenario. qa at 6c.
   
    - Card slot input becomes press / hold / release. In `release` mode (default), pressing starts a preview and releasing casts.
    - Cancel rules: releasing while the slot isn't ready doesn't cast. Death, the Game Over screen, or the settings screen opening cancel the preview. Only one preview at a time; pressing a second key switches to it. Dead-card swap (Ctrl+N) is unaffected.
    - In `press` mode, behaviour is exactly as today.
    - The preview shows the exact hit area for every aimed shape, sized via `VfxSizing` from the same data as the hitbox: cone wedge, aoe disc (centred where it really lands), projectile lane, dash path. Non-aimed cards (heal, buff) show a small self ring or nothing; log which.
    - The preview follows the aim live.
    - Settings store: defaults in `data/settings.json`, user overrides in `user://settings.cfg`, validated, with a getter API for the UI. The setting key is `cast_trigger: "release" | "press"`.
    - Input latched in `_unhandled_input` so UI screens can consume clicks and keys (also closes follow-up s3-j).
  - [x] **6b, ux-designer:** BUILT 2026-10-28 (efaf164..567cdc4, 512/512, soak OK). Esc settings screen, preview in player element colour drawn over enemies and dimmed when not ready, D7 applied, player occlusion silhouette. qa at 6c.
   
    - A minimal settings screen: Esc pauses and opens it. One toggle, "Cast cards on: Release (preview) / Press", plus Resume. Keyboard and mouse, readable, dry tone.
    - The preview look is distinct from the cast effect and from enemy telegraphs: an outline in the player's element colour, low fill.
    - **Apply D7:** set `hp_bars.visibility_mode` to `elite_boss_always`.
    - **Player occlusion cue (from 5d):** when enemies hide the player in the iso view, show a silhouette or outline of the player through them (e.g. a second material pass that draws only where the player is occluded). Colour and alpha go in data. It must not show when the player is visible.
  - [ ] **6c, qa:** FAIL 957fa16/0d670df (`docs/reviews/2026-10-28-polish1-slice6-qa.md`): blockers S6-1 (attack latch survives a pause) and S6-2 (dash coasts about 8.1 m against the previewed 4.0 m). **Fix pass done** 17b28a2..dcdb043 (540/540). Dodge is now 3.5 m and the dash 4.0 m, both frame-rate independent. qa re-check PASS 57be0a1 (542/542). tech-writer docs pass next, then close. Follow-up (6-a): the enemy shot lane tip also understates, so apply `projectile_lane_length` padding in the capture-tooling task. S6-4 (seeded sims don't repeat) moves to the capture-tooling task. (also: the 5d re-check of S5d-1, S5d-2, F1, F3, which must PASS before 5d closes)
    - Preview size equals hitbox size for every shape.
    - Release casts exactly once; press mode casts on press.
    - No cast while on cooldown.
    - Cancel cases: death, settings open, switching key.
    - The settings value persists across reload.
    - A bad settings file fails loud and falls back to defaults.
    - Pausing restores time correctly.
    - DoD.

- [x] **Docs pass (tech-writer, first job):** Done 6f67367..af47c91 (ARCHITECTURE.md 212 lines, README commands verified, ASSETS filled: gdUnit4 MIT, the rest project-authored or unverified). create `docs/ARCHITECTURE.md` (about 400 lines max, links not code); verify the README commands by running them; fill `docs/ASSETS.md` from the repo, marking anything unverified; add CHANGELOG entries for the Slice 6 fix pass and the tech-writer [Director decision]. It runs after the Slice 6 qa re-check, and Slice 6 closes after it.

- [x] **Tooling: true-size capture (gameplay-dev, before pass close-out)** **DONE 2026-10-29** (docs pass 4c7b490). BUILT 2026-10-28 (c4a3747..7a372b9, 552/552): `-TrueSize WxH` via `tools/VpCapture.tscn` + `WorldRef`; dodge in `data/player.json` (D8 B applied, so C1-a sets C); seeded sims repeat exactly (`--fixed-fps 60`, hit-stop off in the wave sim); enemy lane tip padded. **qa PASS b5a796a (552/552)** (`docs/reviews/2026-10-28-polish1-tooling-qa.md`). Closes with C1 after the C1-h docs pass (README capture/sim sections are stale until then: `-TrueSize`, fixed-fps, `run_bot_sim -Seed`). Non-blocking follow-up: `Main.gd:74` and `GameOverScreen.gd:26` still use `current_scene` (restart-after-death won't work inside VpCapture; normal play unaffected).
  - The OS window is clamped to the monitor (1061 px tall), so `capture_screenshot.ps1` can't produce real 1920x1080 / 2560x1440. qa's `tools/vp_capture.gd` (88732cf) renders into an oversized SubViewport but `current_scene` is null there, so spawner/card code errors ("add_child on null") and no waves spawn; abrupt exit leaks RIDs.
  - **Also in this task:** D8 (dodge distance; default B = `dodge_speed` 14 -> 28, same 0.25 s) with dodge values (`dodge_speed`, `dodge_duration`, cooldown, `DODGE_BLOCK_TICKS_AFTER_PAUSE`) moved from Player exports into data; S6-4 (seeded wave sims don't repeat: card shuffle RNG, status RNG, Juice wall-clock hit-stop) and the README reproduce claim; follow-up 6-a (enemy shot lane tip padding); `tools/run_bot_sim.ps1` passes a `-Seed`; the stale header comment in `src/enemies/Enemy.gd` (per-scene exports -> `data/enemies.json`).
  - **Acceptance:** a documented command produces true-size PNGs at 1280x720, 1920x1080, 2560x1440 with waves spawning and scenarios working; no error lines; spawn code uses a world/arena reference instead of `get_tree().current_scene` where needed (no behaviour change in normal play); clean exit. qa verifies; reload soak still clean.

- [x] **Content slice C1: Fire Rogue card expansion and unique-card minimums (director request 2026-10-28)** **DONE 2026-10-29**: qa PASS 76bca75 (696/696), playtest d94676a (no blocker), docs pass 4c7b490. Tag `playtest-2026-10-29-C1`.
  - **Order:** this was queued "after the current slice closes, ahead of Slice 5". Slice 5 had already closed, so C1 runs right after the tooling task (the one in flight) and before the pass close-out. The close-out playtest then covers C1. The reasoning is in OPEN_ITEMS (D12).
  - **GDD:** §4 "Shuffle bag" and "Unique-card minimums [DIRECTOR DECISION, 2026-10-28]", §15 "Slot cooldown reset effects [IDEA]", §3 (cards beat basic attacks), §7. The full director text is in the 2026-10-28 request (Parts 1-7). Number values are [PROPOSED] and get tuned to the card rule.
  - **Owner sequence:** C1-a, C1-b1, C1-b2, C1-c (gameplay-dev) -> C1-d (story: names and flavor) -> C1-e (ux-designer) -> C1-f (qa) -> C1-g (playtester, merged with the pass close-out report) -> C1-h (tech-writer) -> game-lead closes.
  - [x] **C1-a, deck rules plumbing (gameplay-dev):** BUILT 2a985e4..73c8e72 (571/571, soak OK). Shuffle bag bug fixed; dodge 28 -> 20; recovery cooldown unchanged. Shipped deck short Movement 2/3, Recovery 2/3, so run start warns for now (DECISIONS). qa reviews in C1-f. Flaky tests to investigate in C1-f: `pause_6a_test > test_a_hit_stop_that_ended_during_the_pause_does_not_come_back` (fails intermittently on baseline too) and `slice6_qa_test > test_f1_same_seed_crowd_is_bit_identical...` (failed once in a full run).
    - `data/deck_rules.json`: global `min_unique_per_slot` 3, optional per-slot `min_unique`, optional `slot_groups` [{name, slots, min_unique_total}]. Shipped with no overrides and no groups.
    - Validation fails loudly when a group minimum is below the sum of its members' minimums, when a slot name is unknown, or when any minimum is <= 0.
    - One reusable checker returns per-slot and per-group counts and shortfalls, with clear messages (e.g. "Utility needs 5 unique cards, deck has 4", "Attack group needs 10, has 8"). It is used by:
      - deck validation at run start: the preset deck now, loadouts later;
      - a reusable `can_remove(card)` / `can_swap` guard for future in-run removals;
      - content validation per class + element + neutral.
    - The F3 overlay shows counts ("Movement 4/3", plus the group line only when a group exists), with shortfalls highlighted. Expose the data; ux styles it in C1-e.
    - Shuffle bag: verify the current behaviour, fix it if needed, add the no-back-to-back rule across a reshuffle, add tests, and log what you found.
    - Test fixture with the director's example (attack group of 10, 3 per attack slot, utility 5, movement 3, recovery 3). Shipped data stays at 3 per slot.
    - **D8 = C (director):** dodge about 5 m. The tooling task applies default B (`dodge_speed` 28, 7 m) and moves the dodge values to data. C1-a changes the data value to 20 (20 x 0.25 s = 5.0 m) and updates tests. If the tooling task didn't land the data move, do it here.
    - Recovery gets the longest base cooldown: check `data/slot_types.json`, check no other slot's default effective cooldown is longer, and log old/new.
  - [x] **C1-b1, generic capabilities part 1 (gameplay-dev):** BUILT 4236e5a..87dbb87 (596/597; the one failure is the pre-existing pause_6a test). Data shapes are in the hand-back summary in DECISIONS. ux note: Bleed/Regen/Leech cues need code (`StatusDatabase.VISUAL_KINDS` only allows flame/stars). Rerun the seeded sims once C1-c cards use `hits`/`chance`.
  - [x] **C1-t, test gate repair (qa, inserted 2026-10-28):** DONE da1115a, 597/597 in 3 of 3 full runs (`docs/reviews/2026-10-28-c1t-test-gate.md`). pause_6a was a test-timer bug (ignore_time_scale timer counts the scale-change frame 10x); slice6 crowd test now runs with hit-stop off and asserts time_scale 1.0 per tick. Follow-ups: harden `attack_meter_test > test_meters_track_player_and_heavy_ready_state` (seen flaking once) in C1-f; `Main.gd:70` Game Over timer fix goes into C1-b2; enemy movement changes under `Engine.time_scale` despite a fixed delta (investigate with the enemy AI pass, not now). Original brief: `pause_6a_test > test_a_hit_stop_that_ended_during_the_pause_does_not_come_back` fails every time when its suite runs alone (on the baseline too). `slice6_qa_test > test_f1_same_seed_crowd_is_bit_identical...` drifts about 1e-4 in some full runs. Find the cause. Fix the tests if they're wrong; if game code is wrong, report it for gameplay-dev. Goal: a green, repeatable suite before C1-b2.
    - `chance` on `apply_status`, reusing the 3b element-chance code.
    - `hits` and `hit_interval` on cone, aoe and projectile.
    - Bleed status: physical DoT that ignores elemental resistance and refreshes rather than stacking.
    - Regeneration status: heal over time.
    - Lifesteal timed modifier: a single "damage dealt" event covering every source, with a per-hit cap.
    - All in data.
  - [x] **C1-b2, generic capabilities part 2 (gameplay-dev):** BUILT 4b1820a..5fbc715+uid (630/630, reload soak OK). The `zone` and `pass_through` templates; dash `direction_mode` and path damage; aoe `max_range` placement; Game Over beat counted from usec ticks with pause excluded; dodge fallbacks set to 20. Finding: player and enemy bodies never collided, so pass-through was a no-op. Resolved in C1-c (game-lead call, DECISIONS 2026-10-29). (also: `Main.gd:70` Game Over wait counts from `Time.get_ticks_msec()` instead of an ignore_time_scale timer, from C1-t)
    - Zone template: circle or line; size, duration, tick, damage and status chance; placed at a point within a range cap; pooled, capped and self-cleaning; safe if the caster dies.
    - Dash path damage: each enemy is hit once, using the shared query.
    - Dash `direction_mode` `forward` | `away_from_aim`.
    - Pass-through buff: disables player-vs-enemy body collision, restored on end, death or reload.
    - Placed skills use a reticle clamped to the range cap (data exposed for ux).
    - Align the dodge fallbacks to data: the `PlayerConfig.gd` default dict and the `Player.gd` export go from 28 to 20; update any test that pins 28 (added 2026-10-29). Rerun the reload soak (Main and Player change).
  - [x] **C1-c, cards (gameplay-dev):** BUILT 87ede1f..de9f916 (666/666; all gates clean). Balance table in DECISIONS. Solid enemies are on (HP lost about 2x in the sim; the playtester judges it). Capture scenarios not re-run after warn -> block (qa checks them in C1-f).
    - Cards: `rogue_bleed_slash`, `rogue_flurry`, `fire_fireball` (reuses `targeted_aoe`), `fire_wall` (line zone), `rogue_shadow_step` (pass-through only), `rogue_lunge_strike` (about 3.0 m with path damage), `neutral_backward_leap` (about 6-7 m, away from aim), `neutral_leech`, `neutral_regeneration`. Give them placeholder names.
    - Neutral cards must not reference class or element data.
    - Tune the numbers to the card-beats-basic rule, and put a balance table in DECISIONS.
    - The preset deck contains all Fire Rogue cards.
    - Content validation passes at 3 per slot (fixes Movement 2/3 and Recovery 2/3 from C1-a).
    - Then switch the run-start deck check from warn to block (fail loud), and delete the tripwire branch in `test_shipped_content_meets_the_minimums_PENDING_C1C`.
    - **Solid enemies (game-lead call 2026-10-29):** new data flag `data/player.json` `body.collide_with_enemies` (default true, validated) that turns on player-vs-enemy body collision both ways, so Shadow Step's pass-through means something. The dodge does NOT pass through bodies (escaping a crowd is the Movement cards' job, per D8). Guard against soft-pinning: separation steering keeps working, and enemies must not shove the player through arena walls. Rerun the seeded wave sim and report before/after HP lost and any stuck frames. False restores today's feel.
    - Rerun the seeded sims now that cards use `hits`/`chance` (C1-b1 note). Report numbers.
  - [x] **C1-d, story:** DONE 1b35908 (9 card names and flavor, plus 3 status flavor lines; the JSON parses; no test pins the names). names (25 characters or fewer) and flavor (80 characters or fewer) for the 9 new cards, in the dry weary-hero voice. Data text only.
  - [x] **C1-e, ux-designer:** BUILT 16eecd9..353070f (688/688 on 3079dc7; the last commit ran only the targeted suites). Bleed, Regeneration and Leech cues; the Shadow Step ghost; the Fire Wall timer; dash arrowheads; the range reticle; F3 styling; names fit at 720p/1080p/1440p. New scenarios: c1_status, c1_status_crowd, c1_placed, c1_placed_near, c1_moves, c1_names, c1_overlay.
    - Readable visuals via the shared VFX for Fireball (telegraph and burst), Fire Wall (line plus a duration indicator), Bleed, Regeneration, Stealth (ghosted player), Lunge, Backward Leap and Leech (drain plus heal cue).
    - Range-clamped reticle for placed skills.
    - F3 counts styling.
    - Names fit the HUD.
    - Visuals match hitboxes.
  - [x] **C1-f, qa:** PASS 76bca75 (696/696; soak extended to zones and pass-through; `docs/reviews/2026-10-29-c1f-qa.md`). Non-blocking N1-N6; N3 (bot-sim charter checks) goes into M3a. Docs inputs go to C1-h. everything in the director's Part 5, plus the README and CHANGELOG checks.
  - [x] **C1-g, playtester:** DONE d94676a (`docs/playtests/2026-10-29-c1-and-polish1-closeout.md`). Smoke PASS; no blocker; keep solid enemies on. the director's Part 6, merged into the pass close-out report.
  - [x] **C1-h, tech-writer:** DONE 4c7b490 (also covers the tooling task). the docs pass (ARCHITECTURE adds deck rules, the example config and the new templates; README; CHANGELOG).

- [x] **Pass close-out:** DONE 2026-10-29 (C1-g report covers the whole pass). **Post-milestone polish 1 is closed.** (Original: whole-pass playtester report, DoD verified, STATE points at 3a.)

- [ ] **Backlog (C1 and 3a playtests, qa follow-ups) (not scheduled; small UX/content items, game-lead picks them up between M3 slices if cheap):** real-cast C1 scenarios in `data/scenarios.json`; a brief card-name pop-up on cast; a stronger Bleed cue and four distinct Flurry flashes; a brighter enemy projectile and stronger player outline in dense crowds; the Lunge preview shows the full path even when a body stops it; `Main.gd:74`/`GameOverScreen.gd:26` use `current_scene` (qa N5); bot-sim charter checks (qa N3, done in 3a). From 3a: keep elites from spawning under the card row; the LOST line shows a stale HP; the `--run-room` win count; run-mode sim results depend on earlier runs in the same process; +1 object per soak cycle; `-RoomTimeout` clamps silently. From W1b (ux): world-space damage numbers can draw over the boss bar when the boss stands right under it; keep them below the HUD or draw them under it.

## Later (director, 2026-10-28)
- **Difficulty tiers (director 2026-10-29, confirmed 2026-10-30, GDD §9; unscheduled).** Today's tuning is the lowest tier ("Easy"); later tiers working names Normal, Hard, and a top tier like "Torment" (names open, tone-fitting ideas welcome). The director finds the opening and busy waves comfortable and would lean toward a harder run overall. Plan the tiers as data multipliers (enemy HP and damage, wave density and pacing, maybe elite and boss numbers), picked at run start. Don't retune the base game until then. **Exception (director, 2026-11-02):** the director asked for one pressure pass now (slice H1: enemy movement speed, then attack rate if needed, behind shared data knobs the tiers will reuse). It is the only exception; the tiers themselves are still unscheduled.
- **Heavy attack (director note 2026-10-29):** it feels good now. It may later be weakened or given a longer cooldown. No change scheduled.
- **Pause shows card details (director request 2026-10-29, unscheduled; ux-designer, with a small gameplay hook if needed).**
  - When the player pauses (Esc), every slot's **active card and next-up card** (including slots on cooldown) expand upward so the player can read what each card does before resuming.
  - The card frame colour (GDD §4, director 2026-10-30) is the quick family cue; this view adds the detail.
  - Show the name, the effect line (reuse `CardSummary.effect_line`, as on the reward screen), the cooldown, and the remaining cooldown for cooling slots.
  - It must coexist with the pause/settings panel and fit at 720p, 1080p and 1440p with no scrolling. It collapses on resume.
- Stealth makes enemies drop aggro (GDD §15 "Stealth drops enemy aggro [PLANNED, later]"). Do it with the enemy targeting/AI pass.

## Milestone 3 — Card system and run loop
Director run order 2026-10-29: start right after C1 and Polish 1 close; one slice at a time, each with the full loop (build -> ux where seen/clicked -> qa -> playtester -> tech-writer docs pass -> game-lead close), then a `playtest-YYYY-MM-DD-<slice>` tag. GDD §2, §4, §5, §7, §9, §13. No art, audio, passive tree, Wizard or Water.
**Coupling rule for every M3 slice:** run-loop code must not know specific cards. It handles card ids, slot types and pools through the existing deck/card APIs, so a card-system change after the director's vision check doesn't strand it.

- [x] **3a, run structure** — **DONE 2026-10-29.** Gameplay a7731e2..c560d83; ux 8b54b25..0f4e317; qa PASS a6a5d68 (766/766); playtest 013e7d7 (no blocker); docs 15250c4. Tag `playtest-2026-10-29-3a`. The playtest found the boss room drags (65-98 s, fixed by 3c) and no attrition (3b starter shrink plus D13); the next-room preview and the rest text are in 3b.
  - **Goal:** a run is a seeded sequence of rooms you fight through, carrying your state, ending in a win or a loss.
  - **Acceptance:**
    1. **Run generation:** seeded generator builds a room sequence from data (`data/run.json` or similar): room count, the type mix and placement rules. Types: `combat`, `elite`, `rest` (placeholder: heal a data % of max HP, or a "deck-clean coming in 3b" note), `boss` (placeholder until 3c: a beefed-up elite). The same seed gives the same sequence.
    2. **Rooms:** each combat, elite or boss room has a finite wave list in data (reusing the existing spawner and wave schema where possible). A room is won when its waves are done and no enemy is alive. Elites use 25% resistance across elements (GDD §7). Schema validation fails loud.
    3. **RunState:** one object holding HP (current and max), deck (card ids), rejects remaining (3, data), seed, room index and room history. It survives room transitions. It serializes to and from a Dictionary/JSON (round-trip test). Nothing in it is card-specific.
    4. **Transitions:** a won room shows "Room cleared" and a Continue button (3b replaces it with the reward screen), then loads the next room with state carried over. Slot cooldowns and the shuffle bag reset per room. HP carries over.
    5. **HUD:** a minimal "Room X of Y" indicator (with the room type) (ux-designer).
    6. **End screens:** a placeholder win screen after the last room. The lose screen reuses the existing death and Game Over flow. "Try again" starts a new run with a new seed (and the same deck rules).
    7. **Bot sim:** the sim plays whole seeded runs headless and reports crashes, NaN, soft locks (a room that never ends), rooms reached, the win or loss, and the room-type distribution across N seeds.
    8. **Hygiene:** test scenarios and the capture tool still work. Zero errors on startup and in the 20 s headless run. Full suite green. Reload soak clean. SceneSelfCheck passes.
  - **Also in 3a (game-lead, 2026-10-29):**
    - **Normal launch vs scenarios:** a normal launch starts a run with finite room waves. Capture scenarios and `wave_sim` keep the current endless arena (`loop_from_stage`), and their seeded baselines must not change.
    - **Starting deck from data:** RunState takes its starting deck from a data list (`data/run.json` `starting_deck` or similar, validated by the deck rules). Ship it as the full Fire Rogue pool, as now. 3b will shrink it to a starter subset (the full pool would make every reward a duplicate). Keep a way to get the full deck (a scenario or debug flag).
    - **RunState lifetime:** if it is an autoload or a static, the reload soak must cover a mid-run reload and "Try again after death starts a fresh RunState with a new seed". No state may leak across runs.
    - **qa N5:** replace `get_tree().current_scene` in `Main.gd:74` and `GameOverScreen.gd:26` with the WorldRef path. Room transitions must work inside VpCapture.
    - **Elite resistance:** each element = max(the enemy's own value, 25%), capped at 50% (GDD §7). Elites are existing enemy types with a data HP multiplier and a visible marker (ux).
    - **Bot sim:** add qa's N3 charter checks: empty deck, stuck cooldown, pick-rate outliers per card.
  - **Files likely touched:** new `src/run/` (generator, RunState, room controller), `data/run.json` and room/wave data, `src/main/Main.gd`, the spawner, new HUD bits under `src/ui/`, `tools/bot_sim.gd`, and tests.
  - **Defaults (game-lead calls, logged in DECISIONS and "Calls I made"):** a linear sequence, no branching map (routing comes later); 8 rooms (5 combat, 1 elite, 1 rest, 1 boss last); rest heals 30% of max HP; short prototype runs (GDD §9 [PROPOSED]).

- [x] **3b, reward screen and deck-clean** — **DONE 2026-10-29.** Gameplay fd2f644..b8564cd; ux 56a76f0..d2cd00a; qa PASS 0a19808 (826/826); playtest f2a3283 (no blocker; attrition is real now, mean room-end HP about 85%); docs 16deeb2. Tag `playtest-2026-10-29-3b`.
  - **Goal:** after each won room you choose how your deck grows: pick 1 of N cards or reject the whole offer. Rest rooms let you trade the heal for removing a card. GDD §4 (deck rules, unique minimums), §5 (pools), §9 (rewards), §15 (the level-up idea reuses the screen).
  - **Acceptance:**
    1. **Offer:** after every won combat or elite room (not the last room, and not the rest room) the reward screen offers `offer_size` cards (data, default 3; distinct within an offer). Seeded from the run seed and room index, so the same seed gives the same offers.
    2. **Pools:** offers come only from the character's pools (class + element + neutral, read from data, never hardcoded). Cards that "do nothing for the build" are filtered by a generic data hook: an optional card field `requires` (for example a slot type the character lacks, or a status source), checked against the current deck and character. No shipped card needs it yet, so test it with fixtures. Weighting: cards not yet owned are preferred (data weight); duplicates are allowed (D10).
    3. **Pick or reject:** picking adds the card to RunState's deck. Rejecting spends 1 reject (`rejects_per_run` 3 from RunState). At 0 the Reject button is disabled with the reason shown. The rejects left are visible on the screen.
    4. **Deck-clean at rest rooms:** the rest room offers two options: heal (30% of max HP) or remove 1 card. Removal goes through the existing `can_remove` guard: cards that can't be removed are shown disabled with the reason (e.g. "Utility needs 3 unique cards"). No removal can break a slot minimum (tested).
    5. **Generic screen:** one reusable choice screen built on RunPromptScreen's `options_box`. It takes a list of options of any kind (card, remove, heal, skip), so level-up choices can reuse it later. Card options show name, slot, flavor and a short effect line. Keyboard (1-N, Enter) and mouse both work.
    6. **Starter deck shrink:** `data/run.json` `starting_deck` becomes 15 cards, 3 per slot (below). The full pool stays reachable with the launch arg `--full-deck` (and in scenarios), so every card is still testable by hand.
    7. **Room-cleared panel fixes from the 3a playtest:** a "Next: Room N of 8 - Type" line with its shape, and a rest-room text that doesn't say "Healed +0".
    8. **Bot sim:** picks rewards (a seeded simple policy), uses rejects and deck-clean, and reports deck size and composition at run end, plus HP at each room end. Soft-lock and N3 checks still pass.
    9. **Coupling:** reward and run code handles card ids and pools only, never specific card content.
    10. **Gates:** suite green; zero errors on startup and in the 20 s headless run; reload soak clean (mid-reward reload, Try again from a reward state); SceneSelfCheck; capture scenarios unchanged.
  - **Starter deck (game-lead call):** the original Polish starters plus one escape card and one regen card, 3 per slot:
    - single: Quick, I Guess; Overhand, Whatever; Ember, Whatever;
    - aoe: Fine, Burn Then; Everyone Calm Down; Shrug Bomb;
    - utility: all 3;
    - movement: Blaze and Bail; Ugh, Fine, Moving; Nope, Leaping Away (the escape, needed with solid enemies);
    - recovery: Healing Potion; Nap Time; Eventual Healing.

    Reward-only at start: Flaming Nonsense, Pointy Stick, Slash Then Bleed, Four Quick Stabs, Fireball, Wall of Mild Fire, Walk Through Everyone, Reluctant Lunge, Heal By Hurting.
  - **Known limit:** Utility has exactly 3 cards in the whole pool, so it can never be cleaned or grow until more Utility cards exist. Accepted for the prototype.
  - **Owner sequence:** gameplay-dev (logic, data, a placeholder screen) -> ux-designer (the choice screen) -> qa -> playtester -> tech-writer -> close, tag `playtest-2026-10-29-3b`.
- [x] **3c, boss encounter** — **DONE 2026-10-29.** Gameplay a35501d..2234dc8; ux b8af93f..5245779; qa PASS 64df947; playtest 81b03d8 (no blocker); director-requested no-scroll fix 741c624..b7a6a01 with qa PASS 8bc7241 (907/907); docs b4c7a1d. Tag `playtest-2026-10-29-3c`. Backlog from the playtest: marked resisted damage numbers (A1 covers armor and resist number styles), Leech explanation, boss spawn position (starts partly off screen in room 8), adds standing on the cone wedge (outline now drawn on top).
  - **Goal:** the last room ends the run with a real fight: one boss with readable phases and telegraphed attacks, replacing the 3a placeholder (a golem with HP x7). GDD §7 (final boss: 50% resistance to every element, equal), §11 (telegraphs, feel).
  - **Acceptance:**
    1. **Data-driven boss** (`data/bosses.json` or a `boss` block in `data/enemies.json`, schema-validated): HP, move speed, 50% resistance to every element (physical ignores resistance as usual), and a phase list with HP thresholds (default 3 phases: 100-66%, 66-33%, 33-0%).
    2. **Attacks:** an attack list per phase, each built from existing shared shapes (cone, ground disc/aoe, lane or projectile volley, charge along a lane), parameterised in data: wind-up, damage, size, cooldown and weight. At least 3 distinct attacks. Every attack shows a telegraph in the existing enemy telegraph language for at least 0.6 s (data). Visuals match hitboxes (`VfxSizing`, tests).
    3. **Phases:** crossing a threshold triggers a short, readable transition (a brief invulnerable roar or flash, max 1.5 s, data) and changes the pattern: new attacks and/or faster cadence. Optional: the phase may summon a few normal enemies (data), capped well under the room cap.
    4. **Fairness:** the boss can't be stunned (or stun is heavily reduced; data). No attack is undodgeable: each one can be escaped by walking or with the 5 m dodge given its telegraph. Pinning against solid bodies must not trap the player (it pushes, or the boss isn't solid while charging; pick one and test it).
    5. **HUD:** a boss HP bar (name, phase pips at the thresholds) at the top of the screen while the boss lives (ux-designer). The room indicator keeps working.
    6. **Pacing target:** for the sim bot with the 15-card starter plus about 4 rewards, the boss room takes 45-75 s, and the bot wins in most seeds without god mode. Report the numbers.
    7. **Feel:** hit-stop and shake on its big hits, a heavier screen shake on phase change, knockback the player feels, and a death beat (slow-mo plus burst) on the boss's death before the win screen.
    8. **Gates:** suite green; zero errors on startup and in the 20 s headless run; reload soak clean (reload during the boss fight and during a phase transition); SceneSelfCheck; capture scenarios unchanged; the wave-sim arena hash unchanged. Add a `boss` capture scenario (9999 HP) so each attack can be screenshotted.
  - **Defaults (game-lead calls, logged):** the boss is a big capsule (a primitive placeholder, roughly 2x scale with a matching hurtbox); name "The Overly Enthusiastic Guardian" (placeholder; story may rename it later); 3 phases; no boss quips (story is dormant).
  - **Folded into the 3c ux step (3b playtest and qa follow-ups):**
    - offer cards show what you already hold in that slot ("Slot 1 now: A, B, C");
    - the removal-locked reason says what to do ("Own a 4th Utility card first");
    - plain-language effect lines with units ("dash 6.5" -> "Dash 6.5 m");
    - the Reject tile title doesn't wrap;
    - the 1440p panel top doesn't overlap the HP label;
    - the Continue / New run button gets the arm delay, and its hint drops "Space".
    - Gameplay side: `RunState.from_dict` rejects an unknown `pending`; the choice model carries `owned` and `next_room_type`.
  - **Owner sequence:** gameplay-dev -> ux-designer (boss bar, telegraph readability) -> qa -> playtester -> tech-writer -> close, tag `playtest-2026-10-29-3c`.
- [x] **Slice A1: Armor (director request 2026-10-29; runs right after the 3c close, ahead of P-dodge and 3d)** — **DONE 2026-10-29.** qa PASS 9292e4b + delta PASS 70a761f; playtest ff6e7f6 (no blocker); docs 28587a9 (968/968). Tag `playtest-2026-10-29-A1`. Backlog from the playtest (ux): damage-number styles blur in a clump of 4+ enemies; elite shield pip hidden behind neighbours; F3 overlay covers the arena centre; boss-bar end glyphs unlabeled; D17 card damage-type cue. Sim note: physical about 1.2x fire at the boss on 4 seeds (both inside the 70-130% band); re-measure with 10+ seeds in the T-decks sim alignment step.
  - **Progress:** Part 1 BUILT b23d7df..e141dfe (923/923; elite x2.5 -> x2.0, boss 280 -> 195 HP; fire 0.93x and physical 1.11x of standard at the boss). Part 2 BUILT 1604f6b..bcf13a5 (939/939). Part 3 qa PASS 9292e4b (965/965; fire 0.93x, physical 1.04x of standard at the boss). Small ux fix done f0cb109 (N2 1024x768 overlap, 720p elite pip_scale, N1 "all elements"); qa delta PASS 70a761f (966/966). Part 4 (playtester) next. Backlog (ux, non-blocking): add `boss_bar_gap`, `boss_bar_stack_below`, `boss_bar_stack_extra` to `UiConfig.DEFAULT_HUD` or a hud validator (qa 70a761f).
  - **Goal:** elites and bosses mitigate non-elemental damage about as much as elemental damage, so no build family is singled out at the final boss. GDD §7 "Armor" [DIRECTOR DECISION, 2026-10-29], points 1-10. This resolves D15.
  - **Today (to re-verify):** `CombatMath.apply_resistance` returns physical unchanged, and `neutral` effectively skips mitigation. At the final boss, physical and neutral take 0% while fire takes 50%.
  - **Part 1, gameplay-dev:**
    1. Armor and the formula go in `CombatMath` (pure), wired into `Health.take_damage` as the single choke point for every non-elemental hit: cards, light and heavy attacks, boss attacks on the player, status ticks, and path and zone damage.
    2. **Data:**
       - `armor` on the `run.json` elite and boss tiers, on the boss in `bosses.json`, and as an optional per-enemy override in `enemies.json`.
       - K (50) and `armor_reduction_cap` (0.5) in one shared data location (log which).
       - Validators fail loud on negative armor, a missing K or K <= 0, a cap outside [0, 1], or a tier with no armor.
    3. Tier armor is validated against the tier's resistance through `armor = K*r/(1-r)`, so a test catches any drift.
    4. **Plumbing only, no content:** an `armor_penetration` stat via StatModifiers (flat, floored at 0), and a player armor stat (default 0) that enemy non-elemental hits go through.
    5. **DoT:** Bleed ticks go through armor, Burn through resistance, and heals are untouched. Check whether tiny ticks round to zero; if they do, propose a data minimum and log it.
    6. **Re-tune:**
       - With the bot sim, measure the median time-to-kill for the standard deck against an elite and the boss, BEFORE and AFTER armor.
       - Adjust only elite `hp_multiplier` and boss `max_health`, so fight lengths stay near today's (boss about 61 s).
       - No enemy-damage or player changes. Log every number.
  - **Part 2, ux-designer:**
    - The boss bar shows armor next to resistance, in the same style.
    - Elite bars get a small armor cue.
    - Armor-reduced hits get a distinct muted damage-number style, told apart from the resisted style by more than colour.
    - The F3 overlay shows the nearest or under-cursor enemy's armor and resistance, plus the player's armor.
    - All of it stays unobtrusive in a crowd.
  - **Part 3, qa:**
    - **Formula:** armor 0 gives 0% reduction; armor = K gives exactly 50%; large armor approaches but never reaches 100%; the cap applies; bad inputs are rejected.
    - **Channels:** each one affects only its own damage types.
    - **Parity test:** for each tier (elite, boss, final boss), armor reduction and resistance agree within 2 points. The test must fail when one is changed without the other.
    - **Penetration and player armor:** flat penetration floors at 0, and a player with armor mitigates enemy physical attacks.
    - **DoT:** Bleed ticks are mitigated by armor, Burn ticks by resistance, and heals are untouched.
    - **Data validation** fails loud.
    - **Bot sim:**
      - Elite and boss time-to-kill for 4 decks (fire-only, physical/class-only, light and heavy only, standard mixed), before and after armor.
      - Headline: no family kills the final boss in under about 70% or over about 130% of the standard deck's time.
      - Say what the sim can't isolate.
    - **Gates:** full suite, 20 s headless run, reload soak, SceneSelfCheck.
  - **Part 4, playtester:**
    - Fight an elite and the boss with a fire-heavy deck and a physical-heavy deck (`--full-deck`, `--run-room`).
    - Do the fight lengths feel similar? Are the armor cues readable? Do damage numbers explain the smaller hits?
    - Screenshots of each cue.
  - **Part 5, close:**
    - OPEN_ITEMS:
      - an eyes item: element-heavy vs class-heavy deck at an elite and the boss;
      - calls: K = 50, the cap, the retuned HP and the DoT rule, each with its one-line change.
    - tech-writer: README if commands changed; ARCHITECTURE (damage and mitigation flow); CHANGELOG with `[Director decision]`.
    - Close with tag `playtest-2026-10-29-A1`.
  - **Done when:**
    - zero errors on startup and in the 20 s headless run;
    - the full suite passes, including the parity test;
    - the formula and cap live in data;
    - tier armor matches tier resistance;
    - standard-deck fight lengths are retuned, with before/after numbers logged;
    - the armor cues are readable;
    - the playtest report and OPEN_ITEMS are updated.

- [x] **T-decks, debug preset decks (director request 2026-10-29; runs right after A1 closes, ahead of P-dodge; lightweight loop: gameplay-dev -> qa -> tech-writer -> close, no playtester)** — **DONE 2026-10-29.** Build 9b6e8a6; qa PASS deb6ff1; docs cddab25 (996/996). Tag `playtest-2026-10-29-T-decks`. 12-seed parity: fire-heavy 1.02x, physical 1.07x of standard. Backlog: a notice when `--deck` is ignored (scenario/arena); a sim log of deck makeup at the boss; the soak flake moved to P-dodge.
  - **Goal:** launch a run with a named preset deck and jump to any room, to test builds against elites and the boss without playing through the rounds.
  - **Acceptance:**
    1. **Preset files:** one JSON per preset in `data/debug_decks/`; the file name is the preset name. Format:
       - `name`, plus a one-line `description`;
       - `full`: the whole intended deck (card ids, duplicates allowed);
       - `starter`: a subset of `full`, about 15 cards (3 per slot), used by default.

       Adding a preset means adding one file and nothing else.
    2. **Launch:**
       - `--deck=<name>` starts with that preset's `starter`;
       - `--deck=<name> --full-deck` starts with its `full`;
       - with no `--deck`, behaviour is unchanged (`--full-deck` still means the whole character pool);
       - `--deck` combines with `--run-room`, `--run-seed` and `--full-deck`, and applies to the whole launch (Try again keeps it).
    3. **Errors:**
       - an unknown name refuses to launch and lists the valid names;
       - `--deck` given twice is an error;
       - a bad preset refuses to launch with a message naming the preset, the problem and the shortfall: invalid card id, deck-rule failure, or `starter` not a subset of `full`.
       - No rule-bypass flag.
    4. **Shipped presets** (all Rogue; the character is in the name so Wizard presets can follow):
       - `fire-heavy-rogue`: as many Fire cards as the rules allow, the rest neutral or class;
       - `physical-rogue`: Rogue and neutral physical cards, no Fire;
       - `mixed-rogue`: the current starter plus the matching full deck.

       Report how many cards of each family each preset contains.
    5. **`--list-decks`** prints the names and descriptions, then exits.
    6. **Sim alignment (gameplay-dev builds, qa measures):** the wave sim's A1 `-Deck` families (`fire`, `physical`, `standard`, `lightheavy`) bypass the deck minimums through `RunSession.skip_deck_minimums`, and they clash in name with the new `--deck`.
       - Point the sim's deck selection at the presets (`-Deck fire-heavy-rogue` and so on) and remove the bypass.
       - Keep "light and heavy only" as a separate bot attack-policy flag, since it isn't a deck.
       - Log it. gameplay-dev makes the code change; **qa** re-runs the A1 4-family comparison with the presets in its review, using 10+ seeds (it settles the fire 0.80x vs 0.93x disagreement from A1). A family outside 70-130% of standard becomes a director item.
    7. **Tests:**
       - every shipped preset loads, both starter and full, and starter is a subset of full;
       - an unknown name gives an error listing the valid names;
       - `--deck` given twice;
       - an invalid card id;
       - a deck-rule failure gives a clear error;
       - `--full-deck` with and without a preset;
       - the `--list-decks` output;
       - a normal launch with no `--deck` is unchanged.
    8. **Docs:**
       - tech-writer: one "Launch options" table in README listing every launch option, with an example each; a CHANGELOG entry.
       - game-lead: boss-room examples in OPEN_ITEMS "How to playtest".

- [x] **W1: Fire Wizard, a ranged class** — **DONE 2026-11-02** (W1a 2026-10-30, W1b 2026-11-02; see each below). (Original header: director request 2026-10-29; runs after A1 and T-decks, ahead of P-dodge and 3d)
  - **Goal:** a second playable class whose basic attacks shoot where you aim, chosen at run start. GDD §5 "Wizard moved earlier" [DIRECTOR DECISION], §3 (cards beat basic attacks), §4 (deck rules), §7 (armor and resistance).
  - **Acceptance:**
    1. **Character data:** `data/characters.json` (validated) holds the class id, display name, element, pools, starting deck, max HP, body colour and attack set per class. It replaces the hardcoded `Player.owned_pools` and `run.json` `character_pools`. Rogue's behaviour is unchanged.
    2. **Class pick at run start:** a simple screen choosing Rogue or Wizard (the element is Fire for both, since it's the only element), shown at the start of every run including run 1, with the last pick preselected so Enter starts. Plus `--class=wizard|rogue` for launches and tools, combinable with `--run-room`, `--run-seed`, `--full-deck` and `--deck`.
    3. **Ranged light attack (Wizard):** an auto-firing magic bolt (projectile template) aimed at the reticle. Clicking speeds it up, like the Rogue's. Range is about 12 m (data). Damage type `neutral` (non-elemental magic, so it goes through armor per A1). Starting numbers: ranged safety costs damage, so light DPS is about 80% of the Rogue's (logged; tuned in the sim). It must visibly fly to the reticle.
    4. **Ranged heavy attack (Wizard):** reuse the existing `heavy.wizard` (a targeted aoe at the reticle, clamped to `max_range`, with a telegraph and wind-up). Change its damage type to `neutral`, and keep the card-beats-basic rule.
    5. **Wizard cards:** a Wizard class pool of about 6-8 cards in data (no new effect templates unless unavoidable), so Wizard + Fire + Neutral meets 3 unique cards per slot. Fire + Neutral alone give Utility 2 and Movement 2, so the Wizard pool needs at least 1 Utility and 1 Movement (aim for 2 each), plus a few attack cards with a ranged or caster feel (e.g. a bolt volley, an arcane nova, a blink, a mana-shield buff). Placeholder names (story names them in a later pass, if the director activates story again). A balance table in DECISIONS. A 15-card Wizard starter (3 per slot) and a full pool for `--full-deck`.
    6. **Rewards and pools:** offers use the chosen class's pools. Rogue cards never appear for a Wizard and vice versa (tested).
    7. **Look:** the Wizard body is a different colour or shape (a primitive placeholder), so it's obviously a different character.
    8. **HP:** the Wizard has 26 max HP vs the Rogue's 30 (game-lead call: ranged safety for a slightly squishier body; data).
    9. **Readability (ux):**
       - the class pick screen;
       - the light bolt and heavy telegraph are readable;
       - the HUD shows the right attack meters per class.
    10. **Sim:** the whole-run sim supports `--class=wizard`. Report Wizard vs Rogue win rate, elite and boss time-to-kill, and HP lost on about 8 seeds. Target: the Wizard's boss time is within about 70-130% of the Rogue's.
    11. **T-decks follow-up:** add `fire-heavy-wizard` and `mixed-wizard` presets (and an arcane-heavy one if it makes sense).
    12. **Gates:** suite green; zero errors on startup and in the 20 s headless run; reload soak (including a Wizard run); SceneSelfCheck; capture scenarios; the arena hash unchanged for the Rogue default.
  - **Quick win for the Rogue, from the same playtest (ux):** a new player can't tell the light attack is melee. Consider a short-range cue (e.g. the swing arc shown faintly at the player when nothing is in reach, or a "too far" tick when clicking at a distant reticle). Its own small item; doesn't block W1.
  - **Owner sequence:** gameplay-dev (character data, class pick logic, attacks, cards) -> ux-designer (pick screen, bolt and telegraph readability, HUD) -> qa -> playtester -> tech-writer -> close, tag `playtest-2026-10-29-W1`. If too big for one sitting, split into W1a (character data, pick, ranged attacks, minimal cards) and W1b (full card pool, presets, balance).
  - **Split (game-lead, 2026-10-29): W1 is two slices, each with the full loop.**
    - [x] **W1a, a playable Wizard.** **DONE 2026-10-30.** Gameplay 0c9704e, 39fe0c6; ux 7d93d1c..672622f; qa PASS b799153; playtest b5f2e02 (no blocker); docs 031f321 (1053/1053). Tag `playtest-2026-10-30-W1a`.
      - **gameplay-dev:**
        - items 1, 3, 4, 6, 7 and 8;
        - item 2's logic and `--class` (the pick screen itself is ux);
        - a **minimal Wizard pool**: 2 Utility and 2 Movement cards, enough for Wizard + Fire + Neutral to meet 3 unique per slot, with a 15-card Wizard starter;
        - item 10's sim plumbing (`-Class wizard` runs end to end), but no balance report yet;
        - item 12's gates.
      - **ux-designer:** item 9 (the pick screen, bolt and telegraph readability, per-class HUD meters).
      - **qa, playtester, tech-writer, close.**
    - [x] **F1, director feedback batch** — **DONE 2026-10-30.** Gameplay efb0516, cef82c5; ux a1504cc; qa PASS f305fae (1102/1102); playtest 027d65a (no blocker); docs 47fde95. Tag `playtest-2026-10-30-F1`. New arena hash 3513335656. D19 open (default A). (Original header: director checklist answers 2026-10-30; loop: gameplay-dev -> ux-designer -> qa -> playtester (short) -> tech-writer -> close; tag `playtest-2026-10-30-F1`)**
  - **Run order (game-lead, 2026-10-30):** PL2 -> **F1 -> P-dodge -> W1b** -> 3d. Wizard *tuning* must come after every change that shifts its risk (10 rooms, movement pass-through, Wall buff, per-class charges, Recovery 8 -> 12 and the Wizard's 14 s), so W1b moved after P-dodge. See DECISIONS.
  - **gameplay-dev:**
    1. **Wall of Mild Fire 1.5x size (director):** `data/cards/fire_wall.json` `length` 5.0 -> 7.5, `width` 1.2 -> 1.8. Everything else unchanged. The cast preview and the burn-down visual follow the new size.
    2. **Movement cards pass through enemies (director, GDD §3):** every card whose `slot_type` is `movement` ignores enemy bodies while it moves the player (today only Shadow Step does). Cards: Blaze and Bail, Nope Leaping Away, Reluctant Lunge, Walk Through Everyone, Ugh Fine Moving, Sideways Blink, Tactical Hover. Check each one's templates.
       - A move that ends inside a body resolves the overlap the way Shadow Step does (no stuck player).
       - A movement card that doesn't move the player is unaffected.
       - **The dodge stays blocked by bodies.**
       - **Reluctant Lunge** then hits every enemy on its line instead of stopping at the first body. That's a damage change: report its before/after on a line of 3 enemies, and the Lunge preview now matches the real path (old backlog item).
       - Prefer a template-level flag set in data over per-card code.
    3. **Dead-card swap on Shift + 1-5 (director, GDD §4):** `data/input_bindings.json` `ctrl` -> `shift`. **Check how a plain slot key ignores the modifier today:** Shift+N must swap only, with no preview or cast; plain N is unchanged; Ctrl+N does nothing. Make sure Shift isn't already bound. Tests.
    3a. **From the PL2 playtest (N1):** at 1024x600 (Rogue, seed 7) the boss's head sits about 15 px behind the RMB meter. Raise the top margin of the `bosses.json` `spawn` box so the head clears the HUD.
    4. **Runs of 10 rooms (director, GDD §9):** `data/run.json` composition 5/1/1/1 -> **7 combat, 1 elite, 1 rest, 1 boss** (game-lead call, the smallest change; harder runs come from the tiers). Update `placement.ranges` for 10 rooms (elite about [3, 8], rest about [2, 8]). Grep `src/`, `tests/`, `tools/` and `data/` for a hard-coded 8 (the boss index, `--run-room=8`, "of 8", the sim). The boss is room 10.
  - **ux-designer:**
    5a. **From the PL2 playtest:** the white focus ring on a grey reward card has a small notch at its left and top edges; fix the notch (ring contrast waits on the director's eyes).
    5. Every "Ctrl+1-5" hint (HUD, pause screen, any tooltip) now says Shift; "Room X of 10" fits at every supported size.
  - **qa:** the usual gates; the Wall preview matches its hitbox; the pass-through for each movement card, including no stuck-in-body cases and the dodge still blocked; Shift+N swap with no cast; the 10-room run end to end; a 10+ seed Rogue `-Run` report (informational; P-dodge sets the W1b baseline).
  - **Playtester (short):** a 10-room run; do movement cards feel like real escapes; does the Wall now catch walkers.
  - **Docs:** tech-writer, with the `[Director decision]` old/new values; README's `--run-room=8` examples become 10.

- [x] **W1b, Wizard content and balance.** **DONE 2026-11-02**, see the full entry below.

- [x] **PL2, small polish before W1b** — **DONE 2026-10-30.** Gameplay 3b8359e..5079a2a; ux ad77847, B1 fix cb2be67; qa FAIL b7ba7fe then delta PASS 8a99ce4 (1082/1082); playtest 4dd2eaa (no blocker); docs d175b51. Tag `playtest-2026-10-30-PL2`. Rogue boss baseline (8 rooms, 12 seeds) 66.7 s mean. Follow-ups (N1 boss head margin, focus-ring notch) in F1. (Original header: game-lead, 2026-10-30; loop: gameplay-dev -> ux-designer -> qa -> playtester (short) -> tech-writer -> close; tag `playtest-2026-10-30-PL2`)**
  - **Goal:** clear the non-Wizard fixes from the W1a qa and playtest, so W1b tunes against a stable baseline. The boss spawn fix changes the Rogue's boss fight.
  - **gameplay-dev:**
    1. **Boss spawn:** the boss starts fully on screen in room 8 (3c backlog; the W1a playtest saw only about a quarter of its body). The camera framing must not change for other rooms. **The Rogue `-Run` output and boss times are expected to change. The arena hash (2792856473) must still match**, since the arena has no boss.
    2. A bare or unknown `--class` (and `--deck`) prints only the "Launch refused" message, with no stack trace from `RunController.prepare`, and still exits 2.
    3. The scenario `character` key also sets the body look (W1a captures showed a Rogue body).
    4. Delete the tracked junk `scratch_suite.txt` (repo root, from 0c9704e).
    5. Identify the pink fan at the Wizard's feet in a room-1 capture (`--class=wizard`). Is it an enemy telegraph or the player's own cue? Fix it only if it's wrong.
    6. Check that a bolt hits only the first enemy on its line, and report it. No change unless it's a bug; the playtest and D18 decide.
    6a. **Card frame colour data (director, 2026-10-30, answers D17; GDD §4 "Card frame colours"):** a `frame_color` on every pool in `data/pools.json` (Fire `#ff6a1f`, class pools `#d9b48a` light bronze, neutral `#9a9a9a` grey; starting values, see DECISIONS). A load check fails if any pool lacks one. One accessor (card id -> pool -> frame colour) for the UI. Tests for both.
  - **ux-designer:**
    7. The pick-screen backdrop HUD no longer shows the previous class's HP (one paused frame).
    8. **Rogue melee cue** (the W1 brief's "Quick win"): a new player can tell the light attack is melee. For example, a faint swing arc at the player when nothing is in reach, or a "too far" tick when clicking at a distant reticle. Unobtrusive in a crowd, with data in ui.json.
    9. **Card frames in the family colour (director, 2026-10-30):** every surface that draws a card uses the 6a accessor for its frame: at least `CardSlotWidget` (active and next-up), `RunOptionCard` (reward offers) and the rest-room removal list; grep for any others. The reward screen's reject option isn't a card and keeps its own border.
       - **The family colour is always visible, and ready-vs-cooling stays readable at a glance** (today the slot border is the ready cue; move that cue to an inner outline, fill or brightness, your call). Hover and selected states on reward cards stay distinct too.
       - Check Fire vs bronze side by side in a mixed slot at 720p; adjust the hex values in data if they blur and log the final ones.
  - **qa:**
    - the suite, `--quit`, the 20 s headless run, SceneSelfCheck, and the reload soak (Main and Player likely change; the known flake belongs to P-dodge);
    - a boss capture showing the boss fully on screen at 1024x600 and 1280x720;
    - **re-measure the Rogue's boss time, 10+ seeds, as the new baseline for W1b.**
    - captures of the HUD and the reward screen showing all three frame colours (fire, bronze, grey) and a cooling slot.
  - **Playtester (short):** smoke check, the boss on screen, the melee cue, and whether the frame colours read as fire / class / neutral without explanation.
  - **Docs:** tech-writer, at the close.

- [x] **W1b, Wizard content and balance** — **DONE 2026-11-02.** Content aaa933a, tooling 8b1778a/45ed585, tuning 2128ae4 + 0754483 (Wizard HP net 26, D20 open); ux 245d8e3 (5e: no overlap, no fix needed); qa PASS 6f26ff9 (1156/1156); playtest d74e0df (no blocker); docs ab00c50 + red-suite correction. After the director's keybind commit 24530e4, 3 stale input tests failed; qa fixed them test-only in 0119999 (1156/1156, arena hash 2484586390). Tag `playtest-2026-11-02-W1b`. Carry-overs: the kiting Wizard's rooms 1-9 are nearly free (H1), Fan of regrets lane length/ramp and damage numbers over the boss bar (PL3). (Original header: brief, game-lead 2026-10-30; runs after F1 and P-dodge. Full loop: gameplay-dev -> qa -> playtester -> tech-writer -> close. Planned tag `playtest-2026-10-30-W1b`; closing it also ticks the parent W1 item.)**
  - **Goal:** the Wizard plays like a caster: its own attack cards, a caster starter, and test presets. It's tuned so its risk matches D18. GDD §3 (cards beat basic attacks), §4 (deck rules), §5 (Wizard), §7 (armor).
  - **Order inside the slice:** content first, tuning last, so D18 can be answered before any tuning depends on it.
  - **Acceptance, gameplay-dev:**
    1. **Wizard attack cards:** 2-4 attack cards in pool `wizard` (attack_single and/or attack_aoe) with a ranged or caster feel, e.g. a bolt volley, an arcane nova, a piercing beam. Existing effect templates only, unless one is unavoidable (log it). That brings the Wizard pool to about 6-8 cards in total. Placeholder names in the game's dry, weary tone.
       - **Every new damage card must pass `CardDamageRule` against the Rogue's 5.0 DPS light**, the existing stricter bar.
       - Optionally a ward or armor buff card, which needs `CardSummary` wording support for armor (see the W1a calls).
    2. **The Wizard starter is rebuilt** (F1 note: with 10 rooms the Wizard owns 15 of 18 available cards at the start, so most offers are duplicates; report the offer mix after the new cards). around the Wizard cards: 15 cards, 3 per slot, no melee-flavoured cards where a caster card exists (e.g. Pointy Stick out). The full deck is updated too.
    3. **Presets:** `fire-heavy-wizard` and `mixed-wizard` in `data/debug_decks/` with `"class": "wizard"` (plus an arcane-heavy one if it makes sense). Report the card counts per family.
    4. **A non-kiting Wizard bot policy** (`-WizardNoKite` or similar, the same pattern as `-LightHeavyOnly`): it holds a mid-range spot or walks in like the Rogue bot instead of kiting perfectly. qa and the playtester both said the kiting bot is a ceiling, not a typical player.
    5. **Balance table** for the Wizard cards in the hand-back, for DECISIONS.
    5a. **From the F1 playtest:** the Wizard's risk is flat, then a cliff. Rooms 1-9 cost almost nothing, then on seed 21 the boss killed a full-HP Wizard in 6.4 s; seed 22 won at 11/26 HP. Find which boss attack does it (opening charge or volley vs 26 HP), and tune so the boss is a real threat but not a sudden one-shot. Use Wizard data only, or report it as a director item.
    5c. **Bot caveat (P-dodge):** the charge-aware bot loses more HP in the 60 s arena with 3 charges than with 1 (extra rolls break its kiting). Read charge effects from whole runs, and note in the hand-back whether the non-kiting policy shows the same artefact.
    5d. **Cliff cause (P-dodge playtest, seed 3):** the Wizard died in phase 1 to four "Fan of regrets" volleys in a row (about 10 HP each; 5 pellets x 5 = 25 against 26 HP); the kiting bot stays where only volley and slam reach it, and may not dodge pellets. Check whether the bot dodges pellets at all before tuning (a bot gap would make the cliff a sim artefact). A `--boss-log` flag in `tools/wave_sim.gd` (per-attack damage taken in the boss room) is in scope.
    5e. **ux (small):** the STAGGERED banner overlaps the boss bar's "Armor / Resists" line (P-dodge playtest capture); fix the overlap.
    5b. A scenario with walking enemies crossing a Wall of Mild Fire, so the director's 1.5x buff can be checked (F1 playtest couldn't).
    6. **Tuning, last:**
       - With the kiting and non-kiting policies, 10+ seeds each, measure the Wizard's boss time against **P-dodge's** Rogue baseline (10 rooms, per-class charges, Recovery 12 s) — **set by qa 14eadd1: Rogue boss 64.3 s mean (47.8-81.3), 70-130% band = 45.0-83.6 s; per-room HP lost 2.0-6.8** (target 70-130%) and the HP lost per room.
       - Tune toward **D18 = A (director, 2026-10-30, GDD §5)**: Wizard rooms cost some HP, less than the Rogue's; the Wizard should be squishier than today (HP is a lever, 26 now). Its 2 dodge charges and longer Recovery already land in P-dodge.
       - **Tune only Wizard data:** bolt range, fire rate and damage, heavy numbers, Wizard HP, Wizard card numbers. **No enemy changes.** If the target needs enemy changes, stop and report: it's a director item.
       - Log every before and after number.
  - **qa:**
    - the suite and the usual gates; the Rogue unchanged against the P-dodge baseline (`-Run` output and arena hash);
    - the 3 presets valid;
    - `CardDamageRule` for the new cards;
    - an independent 10+ seed re-run under both bot policies.
  - **Playtester:** a Wizard run (captures plus sim). Do the caster cards make the Wizard feel distinct? Is the risk level right?
  - **Docs:** tech-writer, plus a CHANGELOG fix: the 2026-10-30 W1a entry says the docs pass "now happens per slice", but that rule dates from 2026-10-28. Correct or remove it, and note the fix.

- [x] **P-dodge, dodge charges and indicator** — **DONE 2026-10-30.** Gameplay 0209de4..1fdca8a + 4986db4, 6243785, bc976ca; ux 8566b9e, 74a972c; qa PASS 14eadd1 (1147/1147); playtest 60d86fd (no blocker); docs ee18b08. Tag `playtest-2026-10-30-P-dodge`. Arena hash 2484586390. W1b baseline: Rogue boss 64.3 s. (Original header: director request 2026-10-29; runs after F1 and before W1b (2026-10-30 run order); also carries D13, D16 and the 2026-10-30 per-class charges and Wizard Recovery)**
  - **Also carries (game-lead, from T-decks qa):** fix the reload soak flake "damage immunity leaked into a new room" (tools/reload_cycle.gd:248). It predates T-decks; reproduce it with a wave sim running alongside `run_reload_cycle.ps1 -Cycles 5`.
  - **Goal:** the dodge has charges and the player can see them. GDD §3 [DIRECTOR DECISION, 2026-10-29].
  - **Acceptance:**
    1. `data/player.json` `dodge.charges` (default 3). The effective count is read through the existing StatModifiers as a stat (e.g. `dodge_charges`) so future passives can raise or lower it, **clamped to a hard 0-4** after all modifiers (`dodge.min_charges` 0 and `dodge.max_charges` 4 in data, validated). At 0 the dodge is unavailable and the indicator shows that clearly. Tests cover the clamp at both ends and a mid-run change (the current charges clamp down). No passive or level-up content now; only the hook and `dodge.cooldown` is the per-charge recharge time. Charges recharge one at a time while below max. Each dodge spends one charge. A dodge can't start during another dodge (the roll lasts 0.25 s). Distance stays 5 m.
    2. **Cooldown default (game-lead call):** 0.8 s -> 1.2 s per charge ("slightly longer"). It's one data value.
    3. **HUD (ux-designer):** a dodge indicator near the LMB/RMB meters: one pip per charge (filled = ready) with the recharging pip filling over time, plus a "Space" label. It's readable at 720p, 1080p and 1440p and works for 0-4 charges. Charges reset each room and on Try again.
    4. Pause, death, reload and the 2-tick post-pause block still work. Tests for the charge logic and the recharge timing.
    4a. **qa N11 (from the 3c fix check):** the reload soak intermittently fails with "reward pick: damage immunity leaked into a new room" (about 1 in 5, also at 64df947). Find out whether `Health.damage_immune` really leaks into the next room after a reward pick (a real bug: the player would be invulnerable) or the soak is racing. Fix it and add a test.
    4b. **D13 = B (director):** `data/slot_types.json` recovery `base_cooldown` 8.0 -> 12.0. Check that Recovery is still the longest effective cooldown and update any test that pins 8.
    4d. **Per-class dodge charges (director, 2026-10-30, GDD §3/§5):** Rogue 3, Wizard 2, as a per-character override in `data/characters.json` (the `player.json` default stays 3). Still clamped 0-4. The pip indicator shows 2 for the Wizard. Tests.
    4e. **Wizard Recovery cooldown (director, 2026-10-30: "slightly longer" than the Rogue's):** Wizard Recovery 14 s vs the Rogue's 12 s (game-lead call), as a per-character slot cooldown override in data. Recovery stays the longest cooldown for both classes. Tests.
    4f. **From F1 qa (non-blocking):** if pass-through ends with an enemy's centre exactly on the player's position, the player is launched upward (pre-existing, also with Shadow Step). Nudge the player out on restore or clamp y; add a test. Also fix the stale "Ctrl" comment at `src/player/Player.gd:798`.
    4c. **D16 = B (director):** at each phase threshold the boss staggers briefly (`bosses.json` `transition.stagger` seconds, default 0.8, a game-lead call), which **interrupts its current attack or action**.
       - A visible reel: a stagger pose or tilt, a flash, and a "STAGGERED" cue on the boss bar (ux).
       - The stagger plays before the existing roar.
       - Design it as a reward: player damage dealt during the stagger counts (it isn't eaten by `hp_floor`). Explain how.
       - Keep the total transition within the 1.5 s cap, or raise the cap in data and log it.
    5. Rerun the seeded wave sim and the whole-run sim and report the HP lost before/after (3 charges is a big survival buff, which may feed D13 and the solid-enemies call). **qa re-measures the Rogue on 10+ seeds (`-Run`, 10 rooms): this is the baseline W1b tunes against.** Also report the Wizard (kiting bot) on the same seeds, for reference only.
  - **Owner sequence:** gameplay-dev -> ux-designer -> qa -> playtester (short) -> tech-writer (folded into the next docs pass if small) -> close.

### Run order after W1b (director, 2026-11-02)
W1b finishes as planned (tech-writer docs pass, then close). Then, in this order: **K1 -> H1 -> BD0 -> PL3 -> BD1 -> 3d.** **Updated 2026-11-02 (director's OPEN_ITEMS pass):** H1 -> **PL3 housekeeping** (D21 = B) -> **H2** (dodge-off trial; game-lead placement, logged) -> BD0 -> PL3 (rest) -> BD1 -> 3d. The branching map's place is D28. **Updated at BD0 (2026-11-02, game-lead defaults D24 = A and D28 = A):** BD0 -> MAP0 (map design doc, game-lead, docs only) -> PL3 (rest) -> BD1 -> BD2 (relics) -> first map build -> 3d -> BD3. **Updated 2026-11-02 (director answers D24 = A, D28 = A, D29 = B):** BD0 -> **H3 (dodge return; game-lead placement, logged)** -> MAP0 -> PL3 (rest) -> BD1 -> BD2 (relics) -> first map build -> 3d -> BD3. **Updated at MAP0 (2026-11-03):** the first map build is MAP1 (map, gold) + MAP2 (merchant), and MAP3 (mini-bosses, curse/buff rooms) follows 3d (D33 default): H3 -> MAP0 -> PL3 -> BD1 -> BD2 -> MAP1 -> MAP2 -> 3d -> MAP3 -> BD3. **Updated 2026-11-04 (director D32 = A with three acts, D33 = B):** PL3 -> BD1 -> BD2 -> MAP1 -> MAP2 -> MAP3 (three acts, mini-bosses, save/resume) -> MAP4 (curse/buff rooms) -> 3d -> BD3. Reason (director): cards and decks don't yet change how a run plays, and that must be settled before more screens, art or staging. game-lead's reorder note is D21 in OPEN_ITEMS (default: this order). Every build slice gets the full loop and a `playtest-YYYY-MM-DD-<slice>` tag; each role commits only its own paths.

- [x] **K1, key labels follow the bindings** — **DONE 2026-11-02.** gameplay-dev 04ac813 + 7f4b136 (`InputLabels`, validator, `bindings_changed`, Recovery on R); ux 6204f2a + 81abc85 (HUD/prompt/pause text from bindings; fixed slot keys leaking through an open reward prompt); qa PASS 8752a1c (1190/1190, soak OK, arena hashes unchanged; `docs/reviews/2026-11-02-k1-qa.md`); playtest 2c0d185 (smoke PASS; `docs/playtests/2026-11-02-k1-short.md`); docs 9e77aae. Tag `playtest-2026-11-02-K1`. Carry-overs: PL3 items 7-10. (Original header: director, 2026-11-02; small. Loop: gameplay-dev -> ux-designer -> qa -> playtester (short smoke) -> tech-writer -> close.)**
  - **Goal:** whatever is in `data/input_bindings.json` is what the UI shows. No UI text hardcodes a key. GDD §3 "Key labels follow the bindings" and "Card slots" [DIRECTOR DECISION].
  - **Today:** `data/input_bindings.json` (24530e4, the director's own change after Luke's playtest) has slot_1..slot_5 on Q, E, 1, 2, 3 and the swaps on Shift plus the same keys. `src/ui/Hud.gd:25` builds slot labels with `str(i + 1)`, so the HUD still shows 1-5. Reward screens say "Slot %d now", option cards say "Slot %d", and README, the pause screen and OPEN_ITEMS describe old keys.
  - **gameplay-dev:**
    1. **One helper** (for example `InputLabels.for_action(&"slot_1")`) turns an action name into display text by reading the live InputMap. It handles plain keys, Shift/Ctrl/Alt combos ("Shift+Q") and mouse buttons ("LMB", "RMB"). It reads the first binding and falls back to "?" when an action has none. It caches nothing that can go stale: it updates when bindings change at runtime (a signal or a refresh hook).
    2. **Data change:** Recovery on R (`slot_5` = R, `dead_card_swap_5` = Shift+R). Movement stays on 2; moving it to F later must be a one-line data change.
    3. **Binding validator:** no two actions may share the exact same key plus modifiers; the swap bindings keep the exact-match rule (`Player.gd` documents why). It fails loudly at startup on a conflict.
    4. Expose whatever ux needs (slot display name plus key text).
  - **ux-designer:**
    5. Card slot key labels use the helper.
    6. Wherever the UI says "Slot N" for a slot, show the slot's name and bound key instead (for example "Attack (Q)", "Movement (2)"). Keep the wording elsewhere.
    7. The pause/settings screen, the class pick hints and every hint (dodge, light/heavy click, dead-card swap, hold-to-preview) read from the helper. Search `src/` and `data/` for hardcoded "1-5", "Slot %d", "Shift+", "Ctrl+" and fix every hit.
    8. **Fit:** the key label box fits the longest label the helper can produce at the minimum HUD scale (the hud_layout test). "R", "Q", "Shift+Q" and "LMB" must not overflow or clip.
  - **qa:**
    - For each slot, the HUD label equals the helper's text for that slot's bound key.
    - Rebind in a test (Recovery on F, a Shift combo, a mouse button): the HUD, the reward screen text and the pause screen follow with no code change.
    - A scan test: no `.gd` or `.json` UI string holds a hardcoded digit key hint for a slot.
    - The validator rejects duplicates and accepts the shipped file.
    - Full suite, the 20 s headless run, SceneSelfCheck, and the **reload soak** (K1 touches the HUD and input).
  - **Playtester (short):** smoke check; captures of the card strip, a reward screen and the pause screen showing Q, E, 1, 2, R.
  - **Docs:** tech-writer updates README controls and any screenshots with old labels. game-lead updates the OPEN_ITEMS "How to playtest" keys line and adds the "Needs your eyes" checks (labels match Q, E, 1, 2, R; hold-to-preview and cast-on-release still work on the new keys; Shift+key still swaps without casting).

- [x] **H1, pressure pass** — **DONE 2026-11-02: gates met, goal missed.** gameplay-dev 0c834a0/4e72dda/e4f4cbe (`pressure` knobs in `data/enemies.json`, speed_scale 1.25, attack_rate_scale 1.0, boss unscaled, adds scaled; `-LightHeavyOnly` now presses no slot); qa PASS 42cdb13 (20 seeds; `docs/reviews/2026-11-02-h1-qa.md`); playtest a8123b5 (no blocker); housekeeping 642d546/c3f5ac1/98595d4 (D21 = B); docs f8238c1. Tag `playtest-2026-11-02-H1`. The standard runs and Rogue boss band held, but the director's no-card Wizard still looked winnable (his item 34), and the kiting Wizard isn't hit because shooter shots are dodged by walking (qa). Follow-up: **H2** (dodge-off trial). Flaky: `w1a_test.gd:485` failed once under full-suite load and passed alone (to qa in H2). (Original header: director, 2026-11-02; small. Loop: gameplay-dev -> qa -> playtester (short) -> tech-writer -> close.)**
  - **Goal:** a run with no cards (light, heavy, dodge, rest rooms allowed) is no longer a safe win for either class, while a normal card-using run stays winnable at today's tier (future "Easy"). Cards must clearly matter (GDD §3). GDD §9 "Pressure pass" [DIRECTOR DECISION]. This is the one deliberate exception to "don't retune the base game until the tiers exist" (ROADMAP "Later"); the director asked for it.
  - **Evidence:** the director cleared 10 rooms as the Wizard on 2026-10-31 with no cards and no healing in 5:25. The bot says the Wizard loses some HP; his hands say otherwise. **Treat the sim as a floor, not the truth.**
  - **Levers, in order (stop when the targets are met):**
    1. **Enemy movement speed**, every type including elites. Test +10%, +20% and +25%. Today: chaser 4.0, shooter 3.0, golem 2.0, boss 2.6 (phases 2.6/3.0/3.4). The player walks at 6.0 (`Player.gd` `move_speed`, not data). Ratios today: chaser 0.67, shooter 0.50, golem 0.33; at +25% the chaser is 5.0 (0.83). No normal enemy faster than the player's walk unless logged why. Chasers stay beatable by good dodging and kiting. Log the ratios.
    2. **Only if speed alone misses the targets: attack rate.** Shorter attack cooldowns first, then slightly shorter wind-ups. **Telegraph floor (game-lead default): no enemy telegraph shorter than today's shortest, 0.45 s** (chaser and shooter); boss attacks keep their 0.6 s minimum. D6 and the readability rules still hold.
  - **Knobs:** one shared data knob for enemy speed scale and one for enemy attack-rate scale, applied on top of the per-enemy values, so the future tiers (GDD §9) reuse them. Don't build tiers.
  - **Not in H1:** player stats, card numbers, boss mechanics. The boss uses the speed scale only if needed to keep its fight length; if so, say why.
  - **gameplay-dev:** the knobs and their validation; bot policy checks (the `-LightHeavyOnly` policy works for both classes, with and without Wizard kiting, on full 10-room runs and with rest-room use); run the lever sweep and hand qa the candidate values.
  - **qa (12+ seeds, before and after, report in DECISIONS):**
    - Policies: the standard card policy and `-LightHeavyOnly`, both classes, Wizard kiting and `-WizardNoKite`, full 10-room runs.
    - **Targets (game-lead may adjust with reasons; log the final ones):** the no-cards policy clears at most about 25% of runs on either class; the standard policy's clear rate stays within about 15 points of today's; the Wizard (standard, kiting) ends fight rooms with a median HP loss of at least about 10% of max HP; the Rogue's standard boss time stays in the A1 band of 45-84 s.
    - Say what the sim can't tell us.
    - Sim hashes will change: re-baseline them, and game-lead logs the new values in STATE.
    - Full suite, the 20 s headless run, SceneSelfCheck.
  - **Playtester (short):** a run per class with cards and one with no cards; does pressure feel fair and readable?
  - **Close:** OPEN_ITEMS asks the director to play the Wizard again with and without cards and say whether it bites, and to run with no cards and see whether he now loses before the boss.

- [x] **H2, dodge-off trial, Space/F keys, Wizard 22 HP** — **DONE 2026-11-02.** gameplay-dev 120bfef..dacc680 (`dodge.enabled` false; Movement Space, Utility F; Wizard 22 in its own commit 120bfef; game-over arm delay); ux e155c3e/ff3ef4f (dodge row hidden); qa PASS 4aa7141 (1220/1220; w1a flake fixed; `docs/reviews/2026-11-02-h2-qa.md`); playtest ebde769 (no blocker; `docs/playtests/2026-11-02-h2-short.md`); docs edef5c0/0e47a70. Tag `playtest-2026-11-02-H2`. **Trial result (bots, not retuned):** standard clears with the dodge off are Rogue 3/16, kiting Wizard 8/16, non-kiting Wizard 7/16 (16/16 each with it on); no-card runs die in room 1. Whether it stays off is D29. (Original header: director, 2026-11-02; small. Loop: gameplay-dev -> ux-designer -> qa -> playtester (short) -> tech-writer -> close.)**
  - **Goal:** see what a run plays like with **no dodge**. The director's no-card Wizard still looked winnable after H1 (his checklist item 34). GDD §3 "Dodge-off trial", "Card slots"; §5 "Wizard HP 22" (D20 = B). **This is a trial: report what happens and don't retune anything to compensate.** If standard runs get much harder, say so in the report.
  - **gameplay-dev:**
    1. **Data switch:** one value (for example `data/player.json` `dodge.enabled`, default **false** when shipped) turns the dodge off for both classes. Keep all the dodge code, its tests and the charge plumbing. When it's off, the dodge action does nothing, charges don't tick, and nothing else changes. Tests that cover the dodge still pass with the switch on.
    2. **Bindings (`data/input_bindings.json`):** `slot_4` (Movement) = **Space**, `dead_card_swap_4` = Shift+Space; `slot_3` (Utility) = **F**, `dead_card_swap_3` = Shift+F. The dodge action keeps no key while it's off.
       - **Turning it back on** takes two data edits: the switch, and a new dodge key that doesn't clash (the validator catches a clash). Say this in the hand-back so the README and OPEN_ITEMS can tell the director.
       - **Validator:** an action with no binding is allowed, and a disabled dodge must not trip it. Log your exact rule.
    3. **Space vs menus:** Space is now a card key. Check that Space never accepts a prompt, reward or "Try again" by accident: the reward and run prompts already swallow slot actions, so check game over and class pick too. **Pulled in from PL3 item 9:** GameOverScreen gets the same arm delay as RunPromptScreen.
    4. **Wizard HP 26 -> 22** (D20 = B) as **its own commit**, so its effect can be seen apart from the dodge.
    5. **Bots:** the wave sim and bot sim obey the switch (no dodge when it's off). Run the H1 policies (standard and `-LightHeavyOnly`, both classes, Wizard kite and `-WizardNoKite`, 10-room runs, 12+ seeds) for three columns: **H1 baseline** (dodge on, Wizard 26), **Wizard 22 with dodge on**, and **shipped** (dodge off, Wizard 22). Report clear rate, fight-room HP dip (the in-room lowest-HP metric, per qa at H1) and the Rogue boss median.
  - **ux-designer:** hide the dodge pips and their key column while the dodge is off, and bring them back with the switch. Any hint or label that names the dodge follows the switch. The Movement chip reads "Space" and Utility "F", from `InputLabels`. Check that "Space" and "Shift+Space" fit the key box at the minimum HUD scale. Captures: card strip, pause screen, a reward screen.
  - **qa:** review and tests:
    - switch off: Space casts Movement with hold-to-preview and cast-on-release; Shift+Space swaps without casting; no dodge happens; pips are hidden; Space doesn't confirm game over or class pick by accident;
    - switch on, with a test-only dodge key: the dodge works as before;
    - the validator accepts the shipped file.
    Also: full suite, the 20 s headless run, SceneSelfCheck, and the **reload soak** (input, HUD and Player change). Re-run the three-column table yourself. **The sim hashes change again:** re-baseline them, and game-lead records them in STATE.
  - **Playtester (short):** smoke check; a run per class with cards and one no-card run. Without the dodge, does danger read as fair, and does Space feel right as the Movement key?
  - **Close:** OPEN_ITEMS asks the director to play once with cards and once without, with no dodge: do you now lose a no-card run? Does Space feel right for Movement and F for Utility? Should the dodge stay off?

- [x] **BD0, build-depth design doc — DONE 2026-11-02.** game-lead 81fb65e..0ddd630 (`docs/BUILD_DEPTH.md`, GDD §4a [PROPOSED] summary, BD1 rewritten + BD2/BD3 added, DECISIONS "BD0", OPEN_ITEMS D22/D24/D25); docs 995befe. Ran on D29 default A. No tag. (Original header: director, 2026-11-02; game-lead alone, docs only, no code.)
  - **Goal:** a concrete, data-driven plan for GDD §4a's goals, in a new `docs/BUILD_DEPTH.md` plus a GDD §4a summary marked [PROPOSED].
  - **Contents:**
    1. **Diagnosis table:** why a card is interchangeable today (flat damage, no conditions, no tags, one-use effects, no cross-slot interaction), tied to real cards in `data/cards/`.
    2. **Goals as measurable checks** (future sim and qa tests): removal pain (removing a keystone drops an archetype deck's bot performance by a clear margin; removing a random off-plan card barely does); run fingerprint spread (same class and element, different picks, clearly different damage-source mixes by slot and status); archetype parity (each archetype's boss time inside 70-130% of the standard deck); no-cards run not viable (H1).
    3. **Synergy framework:** tags and keywords (Burn, Bleed, Projectile, Melee, Zone, Dash, Heal, later Summon-style), conditions and payoffs ("if the target is Burning", "after a Movement card", "per distinct tag in your deck", "while a Zone is active"), cross-slot hooks (a slot primes the next within a short window), scaling stacks. Say which are new generic effect types and which are data on existing templates.
    4. **Relics/enchants:** run-scoped, rule-changing. Sources (elite and boss drops, a reward-screen alternative to cards, a rest-room choice; pick defaults), count per run, data format, how a relic hooks the same event bus as statuses, reset between runs, HUD display. **10 relic sketches** for Fire Rogue and Fire Wizard, including the director's burn-explosion example, plus **5 that reward light and heavy attacks**.
    5. **Archetypes:** at least 4 per class on Fire, each with 4-6 cards (today's pool plus marked new ones), 2-3 relics, and a keystone card.
    6. **Slot decisions:** how timing, cooldown reading and the dead-card swap start to matter.
    7. **Readability:** tag chips on cards, a condition line, a glow when a condition is live; reuse `CardSummary`.
    8. **Content budget and slices:** BD1 (engine plus first 2 archetypes per class), BD2 (relics), BD3 (more cards and archetypes) and so on, each one sitting, with acceptance, owners and the loop. Loosely coupled to specific cards. Slices go into this ROADMAP.
    9. **Sources:** say which idea comes from which game, leaning on Erannorth Chronicles, Gwent, Slay the Spire and Monster Train. No web access: only mechanics game-lead is confident about, "unsure" otherwise. A research-digest request goes in OPEN_ITEMS if wanted.
    10. **Director questions:** at most 3, each with a default, as **D22, D24, D25** (D23 is taken by loadout availability). Don't wait for answers.
    11. **Branching map hooks (director, 2026-11-02, GDD §9):** treat future map nodes (mini-bosses, curse/buff rooms, a merchant) as relic and reward sources in the relic design, so BD1's relic framework doesn't need rework when the map lands. Don't design the map itself (D28 covers when).
    12. **Dodge-off:** if H2's trial keeps the dodge off, the Movement slot is the player's only escape. Say what that means for Movement cards in the archetypes.
  - **Done when:** `docs/BUILD_DEPTH.md` exists with all of the above, GDD §4a has the [PROPOSED] summary, BD1's brief below is rewritten from it, and OPEN_ITEMS has the questions.

- [x] **H3, the dodge returns — DONE 2026-11-03.** gameplay-dev cee653d/d22b08d/783d552/3dc74fb; ux 6f89eea; qa PASS 44eff31/f1a3f88 (`docs/reviews/2026-11-03-h3-qa.md`, 1244/1244); playtest 305b13b (no blocker; `docs/playtests/2026-11-03-h3-short.md`; findings -> PL3 items 11-13); docs 8700a4d. Tag `playtest-2026-11-03-H3`. Bots (20 seeds): Rogue 17/20, Wizard kite 15/20, no-kite 18/20; every `-LightHeavyOnly` 0/20 (no-card gate met). Ctrl verified with synthetic events only. (Original header: director, 2026-11-02, D29 = B; small. Loop: gameplay-dev -> ux-designer -> qa -> playtester (short) -> tech-writer -> close.)
  - **Goal:** the dodge-off trial ends. The dodge is back on **Space** with fewer charges (**Rogue 2, Wizard 1**), Movement cards move to **Ctrl**, and enemy attacks get a little faster, especially the telegraphs and above all the boss's "Fan of regrets". GDD §3 "Dodge roll", "Card slots"; §5 "Wizard risk". Like H1, the speed-up is a director-requested exception to "don't retune the base game before tiers exist".
  - **gameplay-dev:**
    1. **Dodge on:** `data/player.json` `dodge.enabled` false -> **true**; default `dodge.charges` 3 -> **2**; `data/characters.json` Rogue `dodge_charges` 3 -> **2**, Wizard 2 -> **1**. Clamp 0-4 unchanged.
    2. **Bindings (`data/input_bindings.json`):** `dodge` = **Space**; `slot_4` (Movement) Space -> **Ctrl**; `dead_card_swap_4` Shift+Space -> **Shift+Ctrl**. Utility stays F.
       - **Ctrl as a held key is the risk.** Acceptance: while Ctrl is held for hold-to-preview, WASD still moves, the mouse still aims, and left/right click still attack (Godot can fail to match a plain W or a click action when Ctrl is down, depending on how the events are matched). Releasing Ctrl casts. Shift+Ctrl swaps without casting, whichever key goes down first. Left and right Ctrl both work, or log which. If Ctrl can't be made reliable, stop and report; don't pick another key yourself.
       - The duplicate-binding validator still passes; the game-over and class-pick screens still ignore a mashed Space (the H2 arm delay).
    3. **Fan of regrets correctness, before any timing change (moved here from PL3 item 6):** the H2 playtest saw pellets hit a bot that wasn't in a lane at the fire moment. Check whether pellets or lanes stay dangerous after the fire moment, or whether the drawn lane doesn't match the pellet path, and fix it if so. Tooling: a boss scenario with a fixed attack (`--scenario`), so a mid-volley frame can be captured.
    4. **A bit faster (starting values, game-lead's call, logged in DECISIONS "2026-11-02 - H3"):**
       - `data/enemies.json` `pressure.attack_rate_scale` 1.0 -> **1.1** (it divides each enemy's attack cooldown, so 10% more attacks).
       - New knob `pressure.telegraph_scale` (default 1.0, shipped **0.85**) multiplying every non-boss enemy's `telegraph_duration` (0.45 -> 0.38, 0.7 -> 0.6, 0.9 -> 0.77). This is new code: the pressure validator rejects unknown keys today (`EnemyConfig.gd`). Validated range like the other knobs.
       - `data/bosses.json` "Fan of regrets" (`volley`) `windup` 0.9 -> **0.75**. With phase 3's `windup_scale` 0.85 that's 0.64, still above `min_telegraph` 0.6. Other boss attacks unchanged.
       - Land the dodge change and the speed-up in **separate commits**, so each one's effect can be measured on its own.
    5. **Bots:** they dodge again (they did before H2). Run standard and `-LightHeavyOnly`, both classes, Wizard kite and `-WizardNoKite`, 10-room runs, 12+ seeds, in three columns: **H2 shipped** (dodge off), **dodge on at 2/1 charges, no speed-up**, **H3 shipped**. Report clear rate, fight-room HP dip and the Rogue boss median. **No-card gate (GDD §3):** report the `-LightHeavyOnly` clear rate; if it is above 25%, say so in the hand-back. Don't retune further; game-lead takes it to the director.
    6. Re-baseline the arena and bot-sim hashes and give the new numbers.
  - **ux-designer:** bring the dodge pips back (2 for the Rogue, 1 for the Wizard; check that a single pip still reads as "dodge ready / recharging"). The Movement chip reads "Ctrl" and its swap "Shift+Ctrl", from `InputLabels`; check both fit the key box at the minimum HUD scale. Any hint that names the dodge follows the switch. **Fan of regrets telegraph look (from PL3 item 6):** cap lane length to what's on screen and ramp lane brightness toward the end of the wind-up, so the faster "now" moment reads. Captures: card strip (both classes), pause screen, a mid-wind-up volley frame.
  - **qa:** tests for the dodge on with 2/1 charges, the new bindings (Ctrl hold-to-preview with WASD and clicks, Shift+Ctrl swap, Space dodges, no clash), `telegraph_scale` (validation and effect), the volley windup and phase-3 floor, and the volley fix. Full suite, the 20 s headless run, SceneSelfCheck, reload soak (Player and bindings change). Check the README keys section and that the CHANGELOG has the slice.
  - **Playtester (short):** smoke check; one run per class with cards and one no-card run. Does the game feel fluid again? Is Ctrl comfortable for Movement while moving with WASD? Do the faster telegraphs and the volley read in time to react?
  - **Close:** OPEN_ITEMS asks the director to play one run per class: fluid again? Volley speed right? Ctrl OK? And a no-card run: still winnable?

- [x] **MAP0, branching map design doc — DONE 2026-11-03.** game-lead ee38ac0, e77653d, adf6468 (`docs/MAP.md`, GDD §9 [PROPOSED] summary, MAP1/MAP2/MAP3 briefs, DECISIONS "2026-11-03 - MAP0", OPEN_ITEMS D31-D33); docs 2762144. No tag. (Original header: director, 2026-11-02, D28 = A; game-lead alone, docs only. After H3.)
  - **Goal:** a concrete, data-driven plan for the branching map (GDD §9), in a new `docs/MAP.md` plus a GDD §9 summary marked [PROPOSED].
  - **Contents:** node types (combat, elite, rest, merchant, relic stage, curse/buff room, mini-boss, boss), choices per step, a layout for a 10-room run (rooms counted along any path), and how difficulty and reward rise together ("the hardest path is the most rewarding").
    - **Relics (D22 = C):** a relic-hunting route can reach **6-8 relics**, a route that ignores relics about 2-3; hard cap 10 (superseded: cap 20 over three acts, D34 = C, director 2026-11-04). The merchant sells **several relics at once** if you have the gold; prices come from rarity (`run.json`). Nodes call BD2's relic offer function (BUILD_DEPTH §4.6).
    - **Currencies:** gold (its income per node and what it buys: relics, card removal, maybe cards), and whether XP and between-run points (GDD §8 [OPEN]) start in the first map build or are only reserved.
    - **Rest node (D30 = A, director 2026-11-03):** no relic at rest. The director may remove the rest-room heal altogether (GDD §9), because Recovery already heals. Propose what a rest node offers without the heal (for example card removal only, or no rest node at all) as one of the D31+ questions, with a default.
    - Data format for map generation (seeded, like rooms today), the map screen at a sketch level (ux builds it later), and the first map build's slice brief with acceptance, owners and the loop.
  - **Director questions:** at most 3, each with a default, numbered from **D31**. Don't wait for answers.
  - **Done when:** `docs/MAP.md` exists, GDD §9 has the [PROPOSED] summary, the first map build's brief is in this ROADMAP, OPEN_ITEMS has the questions, and tech-writer has done a CHANGELOG pass.

- [x] **PL3, small polish — DONE 2026-11-04.** gameplay-dev 9a86757 (tooling), fbfd86c (knockback bug fix); ux da418aa; qa PASS 16387bf/e38bdd2 (`docs/reviews/2026-11-04-pl3-qa.md`, 1289/1289); playtest 7f21afb (no blocker; `docs/playtests/2026-11-04-pl3-short.md`); docs e03c4b8. Tag `playtest-2026-11-04-PL3`. Item 13 measured, not retuned (D36). (Original header: small polish after W1b, game-lead 2026-10-30.)
  - **From the W1b playtest (docs/playtests/2026-10-30-w1b-wizard-cards.md):**
    1. **Ward has no visible cue while it's up** (only a 0.5 s ring on cast). Add a persistent cue for player armor buffs (ring, tint or buff pip), data-driven. ux, with a gameplay hook if needed.
    2. **Three Bolts and Overqualified Bolt look like the auto bolt.** Give card projectiles a distinct look (size, colour, trail) via `look` params. Overqualified Bolt should read as heavy. ux.
    3. **The boss smash knocks an idle Wizard about 8 m to the arena edge** (void in view, boss off screen). Check the knockback against the arena bounds and clamp it if needed. gameplay-dev.
    4. **Volley hits may show as one faded "4"** (unconfirmed). Check how damage numbers merge for multi-pellet hits. ux.
    5. **Damage numbers drawing over the boss bar** (from the W1b ux backlog).
    6. **~~Fan of regrets telegraph~~ Moved to H3 (2026-11-02)**, because D29 = B speeds the volley up and its lanes must be fair first. Was (W1b playtest problem 3, added at W1b close): cap the lane length to what's on screen and ramp lane brightness toward the end of the wind-up so the "now" moment reads. Telegraph look only, no timing or damage change. ux. **Added at H2 close:** the H2 playtest saw pellets hit a bot that wasn't in a lane at the fire moment (5 of 30 pellets hit, though the bot was in a lane for only 1 of 6 volleys). Check whether pellets or lanes stay dangerous after the fire moment, or whether the lane drawn doesn't match the pellet path. If so, it's a correctness fix, not only a look fix (gameplay-dev). Tooling: a boss scenario with a fixed attack, so a mid-volley frame can be captured.
  - **From K1 (playtest docs/playtests/2026-11-02-k1-short.md, added at K1 close; all ux):**
    7. **Reward and removal screens: drop the number keys (director, 2026-11-02, call 16; replaces the old items 7-8).** Remove the number-key shortcuts that pick an option or jump to a column, and their hints ("Keys 1-4 highlight", "Keys 1-%d jump to a column") and option-number badges. Mouse selection is enough; arrows and Enter stay (he named only number keys). After H2 no slot key is a digit, so the "Key 1" chip and the "Utility (1)" header clashes go away with it. If the chips still say "Key Q", restyle them as a key cap. D26's reward/remove bullet is then moot. **D26 = A (director, 2026-11-02):** fixed menu keys (Enter, arrows, class-pick 1/2) may stay written out; nothing moves into the bindings file.
    9. **~~Game over and a mashed Space.~~ Moved to H2** (Space becomes the Movement key there). Was: GameOverScreen has no arm delay or Space guard, unlike RunPromptScreen (0.4 s), so a dodge mash on death may hit "Try again". Add the same arm delay. Build the "Enter or Space" hint from the `ui_accept` binding if InputLabels can, otherwise keep it literal (scan allowlist).
    10. **Wizard card strip is cramped** ("Next: Footwork, Allegedly" fills the width). Also, the reward "X (Key) now: A / B / C" line runs to 4 lines on some cards. Neither clips yet.
  - **From H3 (playtest docs/playtests/2026-11-03-h3-short.md, added at H3 close):**
    11. **Volley gaps are slivers (ux).** The lanes now brighten toward the fire moment, but the safe gaps between the five lanes are hard to find in 0.75 s (0.64 s in phase 3). Try a safe tint on the gaps, or boss-bar text pointing at the dodge. Look only.
    12. **Dodge pip is small and far from the action (ux).** Add a return flash (or a larger pip) when a charge comes back, and capture the EMPTY state (needs a capture-time dodge press; tooling, gameplay-dev).
    13. **Is the volley fair to the Wizard? (gameplay-dev, then qa)** In the bots' boss rooms the volley is 100% of the Wizard's damage (about 30 HP per boss visit against 22 max), and it landed in 13 of 13 volleys although the bot was in a lane at the fire moment in only 4. The likely cause is the known bot blind spot: lanes clear at the fire moment, pellets keep flying about 1.8 s, and the default bot doesn't dodge in-flight pellets (DECISIONS "2026-11-03 - H3 build"). Measure: a `boss_volley` scenario bot that stands between lanes, then in a lane, and logs HP; and Wizard boss runs with `-DodgePellets`. If a pellet-aware Wizard still can't survive the volley, game-lead takes the numbers to the director (no retune without him).
  - **Tooling (gameplay-dev):** scenarios give the Wizard its own deck (today they show the Rogue's card row); a capture trigger on a boss attack starting.
  - **Housekeeping — DONE before H2 (D21 = B):** 642d546 (`docs/.gdignore`), c3f5ac1 (`.uid` files), 98595d4 (`.gitattributes`; no renormalisation needed). Kept below for the record.
  - **Housekeeping (director, 2026-11-02, from STATE):**
    - commit the untracked `.uid` files (`tests/unit/w1b_content_test.gd.uid`: qa, **done in 0119999**; `tools/ux_capture.gd.uid`: ux-designer);
    - add `docs/.gdignore` so Godot stops importing playtest PNGs, and delete the stray `docs/playtests/img/*.import` files (game-lead);
    - (note at K1 close: a `.gitattributes` already exists since 3432239; extend it as below, and the normalisation commit is still needed, since docs in HEAD still mix CRLF and LF) add a `.gitattributes` (text=auto, LF in the repo for `.md`, `.gd`, `.json`, `.tscn`, `.tres`, `.cfg`, `.godot`; binaries marked binary) and do the one-time line-ending normalisation in a **single commit of its own with no other changes**, so later diffs stay readable. Owner: gameplay-dev (repo config; it runs the suite afterwards to prove nothing broke). tech-writer checks its docs still render.
  - **Loop:** gameplay-dev -> ux -> qa -> playtester (short) -> tech-writer -> close. Tag `playtest-YYYY-MM-DD-PL3`.
  - **Carry-overs from the PL3 qa review (docs/reviews/2026-11-04-pl3-qa.md; non-blocking; do with BD1's gameplay-dev step):** `--class=bogus` with a scenario prints its error twice and runs as the Rogue with exit 0 (the run path exits 2); a scenario with its own `character` plus a different `--class` gives a mixed player (pick one rule and log it); `-StartRoom 99` clamps silently (warn); an earlier suite leaves the `dodge` action pressed (find and release it; qa). ux: card strip about 3 px over at 1024x600 (pre-existing rounding; pinned by a test). Added at close: the `pl3_*` capture scenarios use a random deck, so `pl3_heavy_bolt` may not hold Overqualified Bolt (the playtest captured only auto bolts): give them fixed decks (gameplay-dev); stale `digit_target` comments in `RunPromptScreen.gd` lines 44 and 467 (ux); capture scenarios for the reward and removal screens and the boss smash (gameplay-dev).

- [x] **BD1, synergy core — DONE 2026-11-04.** gameplay-dev a141865..7c5a66b (BD1-A) and 3e297d5..49b117b (BD1-B), ux b61c388..1d3cbda, qa PASS with carry-overs 2796aa4, playtest 433ca0b (no blocker), docs e254881. Tag `playtest-2026-11-04-BD1`. The 8 new cards are 4 Fire, 2 Rogue and 2 Wizard by pool. Original header: **BD1, synergy core (director, 2026-11-02; brief rewritten from `docs/BUILD_DEPTH.md` at BD0's close; after PL3). Full loop. Tag `playtest-YYYY-MM-DD-BD1`.**
  - **Split (game-lead, 2026-11-04, DECISIONS "BD1 split"):** gameplay-dev runs as **BD1-A** (items 1-6, engine) then **BD1-B** (items 7-10 plus the PL3 carry-overs). ux, qa, playtest and docs run once after BD1-B.
  - **Goal:** cards start to read the board and each other, so two Fire Rogue (or Fire Wizard) runs with different plans play differently. GDD §4a, BUILD_DEPTH §3, §5 (R-A, R-B, W-A, W-C), §6, §7, §2. Relics are **BD2** (D24 = A, director 2026-11-02).
  - **gameplay-dev:**
    1. **Tags:** derive tags from effects at load (Projectile, Melee, Area, Zone, Dash, Heal, Burn, Bleed, Buff; rules in BUILD_DEPTH §3.1). New `data/keywords.json` (id, display name, rule text) with Primer, Payoff, Keystone; an optional validated `keywords` array on cards. A card's tags are exposed to the UI and conditions.
    2. **`CombatEvents` autoload (relay only, no game state):** `card_cast(slot_type, card_id, tags)` emitted next to `CardSlotController.card_cast`, plus a cast history (time, slot, tags; last few seconds) that conditions read. The other relay events are BD2's. Logged in DECISIONS.
    3. **Effect `condition`** on any card effect, with three types: `target_has_status` (per target hit, in the cone/aoe/projectile/zone hit paths), `cast_within` (`slot_type` or `tag`, `seconds`), `zone_active` (one of the caster's Zones is alive). False means that effect is skipped. Validator: known types, required params, numbers in range.
    4. **Primed buff:** `buff` gains optional `consume_on_cast` (slot type or tag) and `charges`. New buff stat `slot_cooldown_skip.<slot>` (or an equivalent the dev picks and logs): the next matching cast has no cooldown.
    5. **Stat `status_damage_mult.<status_id>`** read by damage-over-time ticks the caster applies.
    6. **`aoe` param `anchor: "caster"`** so a delayed area can lock at the caster's position (`EffectTemplates.gd:328` locks at the aim point today).
    7. **Content (8 NEW cards, numbers in BUILD_DEPTH §5):** `fire_fan_the_flames`, `fire_kindling`, `rogue_drive_by`, `rogue_momentum`, `fire_heat_sink`, `fire_slow_burn`, `wizard_parting_gift`, `wizard_well_actually`. Every Attack card passes `CardDamageRule` on unconditional damage (no `rule_exception`). The preset starting decks don't change.
    8. **Debug decks:** `rogue-kindling`, `rogue-hit-and-run`, `wizard-controlled-burn`, `wizard-departure-lounge` (the legal decks in BUILD_DEPTH §5).
    9. **Plan-aware bot policy** (`-Plan`) in the bot sim: casts a card when its condition is live or after a 1.5 s hold, uses the dead-card swap on a card that can't pay off soon, uses its dodge charges to escape and may spend Movement offensively (dodge back, D29 = B; BUILD_DEPTH §8). It reads the `condition` blocks; no per-card script.
    10. Expose for ux: per slot, the current card's tags, its condition text, whether the condition is live (target conditions: any enemy inside the card's preview area meets it), and primed state with time left.
  - **ux-designer:** tag chips (up to 3; keywords first), the condition line in `CardSummary` (strings from `run.json` `ui.effect`), the live-condition slot glow, the primed marker, and a "Keystone" chip on reward offers. Fits at the minimum HUD scale. Captures: a lit glow, a primed slot, a reward screen with a keystone.
  - **qa:**
    - unit tests for tag derivation, each condition type (true and false), primed buff consumption, `status_damage_mult`, `anchor`;
    - content validation: keywords known, conditions valid, the 4 debug decks legal, all new Attack cards pass the damage rule;
    - **sim reports (informational, not gating):** removal pain, run fingerprint spread and archetype parity for the 4 archetype decks vs the standard deck under `-Plan` (12+ seeds, 10 rooms; targets in BUILD_DEPTH §2); the no-card check still at or under 25%;
    - full suite, the 20 s headless run, SceneSelfCheck, reload soak (new autoload). **Sim hashes:** the standard policy's hashes must not change unless a new card enters a preset deck (it shouldn't); new policies get new baselines.
  - **Playtester:** one run per archetype deck (`--deck=...`). Does the glow read? Does the plan change how you press keys? Does Hit and Run's offensive dash feel like a risk?
  - **Close:** OPEN_ITEMS item 35 waits until BD2 (relics) unless the director wants to look now; game-lead adds a "what to try" note for the 4 decks.

  - **Carry-overs from the BD1 qa review** (`docs/reviews/2026-11-04-bd1-qa.md`; non-blocking):
    - **gameplay-dev:**
      - `JsonDataTable.get_entry` returns non-dictionaries despite its type; the keywords "must be an object" check is unreachable. Don't fix it by returning `{}`.
      - Root-cause the slice6 crowd flake (about 1 in 3).
      - Sim tooling: damage-by-source tally (for fingerprint spread), a card swap in a preset (for removal pain), and timed-out boss runs reported separately.
      - The no-card Rogue soft lock on seed 7 room 1 (pre-existing).
      - A validator floor on `status_damage_mult` before BD2 relics can grant it.
    - **ux:** the orphan "s" when "Cooldown 3 s" wraps on reward tiles.
    - **qa:** tighten the bd1b Fan the Flames line check and the tag-based w1b skip.
    - **Balance (BD3, BUILD_DEPTH §2):**
      - Only Controlled Burn meets the +25% removal pain.
      - Controlled Burn's boss time is 59% of standard, under the 70% floor.
      - Drive-By's unconditional 6 damage looks weak.
    - **Latent:** CastPreview ignores conditions. A buff aura outlives its spent charge. A delayed aoe without an anchor has a mismatch.
    - Suggested home: the gameplay-dev items with BD2's gameplay-dev step, the balance items with BD3.
  - **Carry-overs from the BD1 playtest** (`docs/playtests/2026-11-04-bd1-short.md`; no blocker; readability, not design). For ux, with BD2's ux step:
    - The primed marker is too small at 1024x600, and nothing marks the moment a prime is spent.
    - A conditional card that isn't live gives no reason. Consider a dim condition line on the slot, and a short "the dodge doesn't count" hint on Movement-conditional cards (D39 = A).
    - The Keystone chip carries no more weight than "Area". Consider a stronger look, and merging Keystone with Payoff on a card that has both.
    - **Director's eyes:** whether Departure Lounge ends up in melee, and whether random BD1 cards in starting slots confuse a plain run.

- [x] **BD2, relics — DONE 2026-11-05.** gameplay-dev 3b1ac07..fe051cc (BD2-A) and 673db13..1af42c5 (BD2-B), ux 4040259..92e4a31 + fix 9901776, qa PASS with carry-overs 9f9a241..1d9d3b9 + addendum 1b53f62, playtest 87116a8 (no blocker), docs 3a75162. Tag `playtest-2026-11-05-BD2`. 6 relics; Exit Strategy -> BD3. Suite 1591/1591 (130 suites); all hashes unchanged. Original header: **BD2, relics (after BD1, before 3d; D24 = A). Full loop. Tag `playtest-YYYY-MM-DD-BD2`.**
  - **Docs-pass carry-overs (tech-writer, 3a75162):** bot sim `-Swap` with a legal swap (`-Plan -Deck rogue-kindling -Swap rogue_nap_time=neutral_leech`) gives the same plan checksum. Check whether it is a no-op (gameplay-dev, with MAP1). Validate `ui.relic.swap_line_one` in `RunConfig` (qa addendum; gameplay-dev, next data-validation touch).
  - **Goal:** run-scoped relics that change rules, found during a run and reset after it (GDD §4a goal 3). BUILD_DEPTH §4.
  - **Split (game-lead, 2026-11-04, DECISIONS "BD2 split"):** gameplay-dev runs **BD2-A** first, then **BD2-B**. ux, qa, playtest and docs run once, after BD2-B.
    - **BD2-A (engine):** the relay, RelicManager, the loader and validator, the `run.json` `relics` block (with `enabled`), the RunState lists, the recursion guard and the pure offer function, with fixture relics only. Also the BD1 carry-overs `get_entry`, the `status_damage_mult` floor and the crowd flake. No hash may move.
    - **BD2-B (content and run flow):** the 7 relics, the elite and relic-room offers, the at-cap swap, the ux data exposure, bot relic picks, and the BD1 sim-tooling and seed 7 carry-overs. With relics off, the bot sim must still give 846850403; new relics-on baselines are logged.
    - **"Save round trip"** in this brief means `RunState.to_dict()`/`from_dict()`. The save file is MAP3.
  - **gameplay-dev:** rest of the `CombatEvents` relay (`hit_landed` with `origin`, `status_ended` with reason incl. `owner_died` fired before the node frees, `enemy_killed`, `attack_fired`, `dash_ended`, `player_damaged`, zone/room relays); `RelicManager`; `data/relics/*.json` loader + validator; `RunState.relics` + save round trip; relic offers from **elite rooms** (pick 1 of 3 or skip, replacing the card offer) and a new **relic room** in the straight run (1 per run, rooms 2-8, not next to the rest room or elite; pick 1 of 3 or skip) (D22 = C in the director's wording; BUILD_DEPTH §4.1). Rest rooms and card reward screens don't offer relics (D30 = A, director 2026-11-03). **Hard cap 20** (`run.json` `relics.max_owned`; D34 = C, director 2026-11-04; was 10). **At the cap, offers still appear: taking a relic first asks which owned relic to give up** (cancel keeps what you have); test with a low cap, since 20 can't be reached in 10 rooms. **No duplicates:** offers skip owned relics and relics given up this run (`RunState.relics_given_up`, in the save round trip). With fewer than 3 eligible relics the offer shows what's left; with none, the source gives its card offer. **Relic tiers (director 2026-11-04):** `rarity` values are `tier1`/`tier2`/`tier3`/`boss` (BUILD_DEPTH §4.2); give the 7 BD2 relics tiers 1-2; `run.json` `relics.tier_weights` per act (one-act runs use act 1: 80/20/0); `boss` only valid with source `mini_boss`; boss-tier relics can't be given up in a swap. **Reserved for later sources (BUILD_DEPTH §4.7):** the validator accepts the `sources` values `starter`, `event`, `altar` and an optional `sacrifice_cost` (unused in BD2). There is no starter relic in BD2, so the no-card gate is measured as before. Numbers in a `run.json` `relics` block. The merchant and more relic stages come with the map (MAP1/MAP2; on the map the relic room is a node, and BD2's interim relic room stays only in the straight run, `map.enabled` false); recursion guard (relic-origin events ignored by default, chain depth 1); sources list includes the future map nodes. 7 relics: Pyre Insurance, Smoldering Grudge, Lingering Embers, Exit Strategy (may slip to BD3), Second Wind, Spite Knuckles, Heavy Sigh. Bot sim: relic picks (first offered that matches the deck's archetype, else first).
  - **ux-designer:** HUD relic row with trigger flash; relic offer panel (relic frame, "Relic" label) on the elite and relic-room screens, plus its at-cap "give one up" step; relic list in the pause screen.
  - **qa:** event relay tests (incl. Burn ending on death), each relic's rule, the swap at a low test cap (cancel keeps your relics), offers never include owned or given-up relics, the given-up list survives a save round trip, an offer with fewer than 3 eligible relics, the recursion guard, save round trip, a corrupt relic file fails validation loudly; sim checks rerun with relics; no-card runs without relics still at or under 25%; full gates and reload soak.
  - **Close:** "Needs your eyes" item 35 (build twice with different plans; does removing a keystone hurt?) and the vision-check round 2.
  - **qa: PASS with carry-overs** (`docs/reviews/2026-11-04-bd2-qa.md`; qa commits 9f9a241..1d9d3b9). Suite 1589/1589 (130 suites), all hashes reproduce. The slice6 warm-up was kept.
    - **Carry-overs:**
      - **gameplay-dev, with MAP1:** delete the `"relic_room": []` stopgap from `data/run.json` (qa's test no longer needs it).
      - **gameplay-dev, BD3:** the chain-depth cap doesn't cover a relic-spawned projectile or zone that hits later. Nothing ships that loops today.
      - **ux, cosmetic, with MAP1's ux step:** the pause relic list draws over the 3D scene at 1024x600, and the player capsule shows through it.
      - **Pre-BD2 flake:** `c1e_cues_test` "ghost look lasts until the player is clear" (`c1e_cues_test.gd:199`) fails about 1 in 5. Routed to qa with MAP1.
      - **`RunState.from_dict` crashes on a null, array or object `offer` entry** (RunState.gd:151). 3d item 6a moves into MAP3, before the save file ships (DECISIONS "BD2 qa carry-overs").
      - **Balance, BD3:** with relics on, the Controlled Burn `-Plan` boss median drops 73.4 s -> 54.2 s (6 runs, noisy). Wizard relic damage is 1.15%, not under 1%.
  - **Playtest: no blocker** (`docs/playtests/2026-11-04-bd2-short.md`, 87116a8). Captures and scripted input only, no hand play.
    - **Fixed before close (ux):** Cancel is the default focus on give-one-up, so one Enter can't lose a relic; "1 relic" is singular.
    - **Not faults:**
      - The Wizard was offered Spite Knuckles, but only through the `--relic-offer` capture flag, which skips the pool filter on purpose. Normal offers filter by pool (qa).
      - "20 held" is right; the cap is 20 (D34 = C). The playtester read older roadmap text.
    - **Carry-overs, ux, with MAP1's ux step:**
      - a floating relic name or ring at the trigger point, since today only the top-left chip says why something exploded;
      - a counter on the Spite Knuckles chip;
      - HUD chip initials (PI, SK, HS) are hard to tell apart;
      - the pause relic list shows 2 of 3 relics in a short box (with qa's see-through note);
      - "Reject" is unexplained on the relic offer screen;
      - "After Move" is about 9 px and could name the key, e.g. "After Move (Ctrl)", from InputLabels.
    - **Kept as built (game-lead):**
      - **Relic room up to room 9.** The playtester would cap it at about room 7. MAP1 replaces it with map nodes, so MAP1's node rules take that note.
      - **Spite Knuckles counts per room** (DECISIONS "BD2-A follow-ups"). A visible counter comes first; carrying the count across rooms waits for the director's play.
    - **Not verified by the playtester:** the primed marker and USED flash at 1024x600, the dim condition line on a really unlit slot, the chip flash over time, Cancel keeping your relics (qa tested it), and Heavy Sigh or Spite Knuckles firing in play. These go to the director's "what to try".

- [ ] **BD3, depth 2: split on 2026-11-09 (director feedback, BUILD_DEPTH §9a).** The Rogue physical half (stacking, `detonate_status`, R-C Bleed Out, R-D Grudge Brawler, the Bleed and basic-attack relics) is now **BD3a**, which runs after MAP3; its brief is under MAP3b's entry. Everything else below is **BD3b**, still after 3d; **its brief is the BD3b entry below 3d (2026-11-18).** BD3's original text is kept here for reference: Stacking statuses (`stacking`, `per_stack`, `status_max_stacks.<id>`), `scale`, `detonate_status`, triggers on card buffs, conditions `self_stacks_at_least`/`deck_count_at_least`/`hp_below`; archetypes R-C Bleed Out, R-D Grudge Brawler, W-B Thesis, W-D Ward Battlemage (about 9 NEW cards, incl. a 4th Rogue Utility card); the other 8 relics plus Exit Strategy (slipped from BD2: a line of fire along the dash path needs new zone placement; DECISIONS "BD2-B"); stack counts on enemies. The sim checks become gating after tuning. Brief to be written at BD2's close.

- [x] **3d, loadouts. Full loop. Tag `playtest-2026-11-18-3d`. Done 2026-11-18** (build eea038b..4e7f104; qa PASS 0f2a0a2; playtest 5520044, no blocker; docs pass 38092f0, b061b42; DECISIONS "3d playtest triage"). Polish list goes to BD3b-0; D53 = B (director, 2026-11-18): starter relics may also drop normally, so there is no data change. Original header: **3d, loadouts (after BD1, BD2 and MAP1-MAP4, in the order above; D33 = B)**
  - **Goal:** from the second run on, you can build a starting deck, save it as a loadout and start runs with it. GDD §9 ("Starting decks and loadouts [DECIDED]", "Loadouts [DIRECTOR DECISION, 2026-11-02]"), §8 (passives linked to loadouts, free respec), §4 (deck rules).
  - **Changes from the director, 2026-11-02 (they override the items below where they conflict):**
    - **A. Slots:** at least **5 loadout slots per class** (data; replaces "3 save slots"). The player names each loadout (free text). Only Fire exists, so the element isn't enforced.
    - **B. Availability (D23 = A, director 2026-11-02):** each card gets an `availability` field in data: `starter`, `reward` or `locked` (the unlock condition is [OPEN]; `locked` cards carry a condition text or "TBD"). Validated. The editor shows a badge on each card ("Starter", "Reward", "Locked: <condition or TBD>"). **Today every existing card is tagged `starter`** (see D23 for why); BD1+ content decides per card.
    - **C. Plan list:** a loadout may hold reward-only and locked cards as a **plan** next to its starting deck. Reward screens highlight offered cards on the current loadout's plan ("On your plan"). The starting deck holds only `starter` cards and obeys the deck rules.
    - **D. Passive hook:** each loadout reserves an empty, versioned `passive_allocation` field. Don't build the tree; nothing else to build for respec.
    - **G. Starter relic (director, 2026-11-04; BUILD_DEPTH §4.7):** one starter relic slot per loadout, filled from the unlocked tier 1 relics with `sources` `["starter"]`. Run 1 and the preset have none. No random opening offer. 2 per class are unlocked by default until unlock rules exist; the rest are `locked` (TBD).
    - **E. Coupling:** loadout code stays on the deck APIs only, so BD1's tags and relics slot in without rework.
    - **F. Gates:** "sim hashes unchanged" means the latest re-baselined hashes in STATE (H2 changes them again after H1). Tag `playtest-YYYY-MM-DD-3d` (replaces the stale 2026-10-29 name).
  - **Acceptance:**
    1. **Profile:** a small persisted profile (`user://profile.json`, versioned, validated) counts finished runs (won or lost). Run 1 starts straight away with the preset (today's behaviour). The path is injectable so tests never touch the real user folder.
    2. **Start screen (from run 2):** before a run, a screen offers: Start with the preset; start with a saved loadout; edit or create a loadout. The last-used choice is preselected, so one Enter starts a run. Try again and New run go to this screen from run 2 on.
    3. **Loadout editor:** pick cards from the available collection into a deck, grouped by slot, with live deck-rule counts ("Movement 4/3") and the exact shortfall messages from the existing checker. Saving is blocked while the deck breaks a rule, with the reasons shown. Name and save it.
    4. **Rules (data, `data/loadouts.json` or a `loadouts` block in `run.json`):** collection = every card in the character's pools; at most 2 copies per card; deck size from the deck-rule minimum (15 today) to 20; ~~3 loadout save slots~~ 5 per class (change A).
    5. **Persistence:** `user://loadouts.json`, versioned. A corrupt, outdated or rule-breaking file never crashes or blocks a run: bad loadouts are flagged and skipped with a message, and the preset is always available.
    6. **Run start:** the chosen deck goes into RunState through the existing validation (the run-start block still applies). `--full-deck` and the debug args still work. Scenarios and sims are unaffected (they ignore the profile).
    6a. **Moved to MAP3 at BD2 qa (game-lead, 2026-11-04); kept here for history.** **Save robustness (from 3c qa):** `RunState.from_dict` must not crash on wrongly-typed `offer`, `deck` or `choice_log` entries (use `str()` or validate types); clear a stale `offer` when `pending` is empty; `BossConfig.validate` must not throw a script error on a non-object attack (qa repro: `attacks.smash = "hit"`); remove the unused `tiers.boss` from `run.json`.
    7. **Coupling:** loadout code handles card ids, slots and pools through the deck APIs only.
    8. **Gates:** suite green (round trips, a corrupt file, rule enforcement, run-count gating, the injectable path); zero errors on startup and in the 20 s headless run; reload soak clean; SceneSelfCheck; capture scenarios and the sim hashes unchanged.
  - **Defaults (game-lead calls, logged):**
    - Every card in the character's pools is available. Unlock rules are [OPEN] and come with meta-progression.
    - At most 2 copies per card.
    - Deck size 15-20.
    - ~~3 save slots~~ 5 per class (director, 2026-11-02).
    - A finished run counts whether it was won or lost.
  - **Owner sequence:** gameplay-dev (profile, storage, rules, placeholder screens) -> ux-designer (start screen and editor) -> qa -> playtester -> tech-writer -> close, tag `playtest-YYYY-MM-DD-3d`. ~~This closes Milestone 3~~ (out of date: BD3b and the Milestone 3 close come after it; game-lead, 2026-11-17).
  - **Detailed brief (game-lead, 2026-11-17; DECISIONS "3d brief"). Where it conflicts with the older lines above, this brief wins. The whole slice is `safe to chain`:** no sitting tunes a slice the director hasn't played. The curse swap penalty is the default from the expired eyes 58, and starter relics are a GDD §4a/§9 directive.
    - **Order:** gameplay-dev A -> B -> C -> ux D -> ux E -> qa -> playtester -> tech-writer -> close. One tag at the end, `playtest-YYYY-MM-DD-3d`. Each sitting stops at a clean point under about 150 tool calls and commits. If it isn't done, it hands back a `Remaining:` list.
    - **Sitting A done 2026-11-17** (eea038b..dc39f28; DECISIONS "3d sitting A triage"). Curse swap 1.0 -> 2.0 s, ordinary 1.0 s, both in `data/run.json` `curses`. SIM1 and hashes unchanged; suite 2499. BD3b: Filing Cabinet zeroes both penalties.
    - **gameplay-dev sitting A, DF1 carry-overs. `safe to chain`.**
      1. **The curse swap penalty goes from 1 s to 2 s, on curses only.** Today `CardSlotController.DEFAULT_SWAP_PENALTY := 1.0` applies to every dead-card swap. Move both values to data. An ordinary swap stays at 1.0, and swapping past a curse (`CardSchema.is_curse`) costs 2.0. A suggested home is `data/run.json` `curses` (`swap_penalty`), next to `max_cleanses`. The choice is yours; log it. Find and flip any test that asserts 1 s when swapping past a curse. Anything that shows the penalty must read the new value. Hand-back note for BD3b: Filing Cabinet (BUILD_DEPTH §4.8, "No dead-card swap penalty") must cover the curse value too.
      2. **Re-check SIM1 after item 1:** `-Run -Route first`, pooled seeds 1, 13, 25, both bots, both classes, against MAP.md §11.4 (floors 12 / 10 / 31 / 30, ceiling 21 / 20). **Stop rule:** if anything falls outside those limits, report the numbers and stop. Don't retune: 3d isn't a balance slice. game-lead decides.
      3. Tooling: a debug flag that puts a curse first in a slot; `--run-auto-choose` reaching the sacrifice give-up step. Add both to `RunSave.DEBUG_FLAG_PREFIXES`.
      4. A test of Try again after `run_lost`.
      5. Diagnose and fix two reports. The Wizard three-act sim shows "HP at each room end" 22.0 against a header max of 20.0: is the report wrong, or is this a real overheal? And `-BossLog` labels mini-boss hits "unknown".
      6. **End with a re-baseline:** the full suite, the four hashes and item 2's SIM1 numbers. The act 1 arena and bot hashes should move only if their runs swap past a curse. List each move and why it happened.
    - **Sitting B done 2026-11-17** (41b6b01..501dcd0; DECISIONS "3d sitting B triage"). `availability` on every non-curse card (48 starter, 17 reward; D52 = A default), 4 starter relics, `data/loadouts.json`, `src/loadouts/` (LoadoutRules, LoadoutCollection, LoadoutCheck, PlayerProfile, LoadoutStore, UserJson). Suite 2544; hashes unchanged.
    - **gameplay-dev sitting B, loadout data and storage (logic only, no screens). `safe to chain`.**
      1. **Card `availability`:** `starter`, `reward` or `locked`. A `locked` card carries `unlock` text or "TBD". Validate it in `CardSchema`. Every non-curse card must have the field, and a curse that has it fails validation. **Default (D52, game-lead):** common cards are `starter`, and rare and legendary cards are `reward`. This stops a run 2 deck from opening with legendaries, which the GDD holds back until act 3. I checked the numbers: with commons only, every slot keeps at least 3 unique cards for both classes (the Wizard's Recovery has exactly 3). Keep it so that flipping D52 is only a data change.
      2. **Collection:** every card in the character's `pools`, **minus curses** (they live in the neutral pool). The starting deck holds only `starter` cards. The plan holds `reward` and `locked` cards.
      3. **Starter relics:** add `"starter"` to `sources` on **Rogue `chasing_paper` and `spite_knuckles`, and Wizard `ergonomic_chair` and `paperwork_fire`**. These are tier 1 and in the class pool, so each class sees exactly 2. They count as the "unlocked" set. Every other relic stays a non-starter (locked, TBD) until unlock rules exist, so relics need no new field. `starter` must never feed `RelicOffer`: not elite, relic room, merchant, event or boss. Test this, and check that the hashes stay the same.
      4. **Rules data:** `data/loadouts.json`, validated, with unknown keys rejected: `version`, `slots_per_class` 5, `max_copies` 2, `deck_max` 20 (the minimum comes from the deck rules, 15 today), and `name_max_length` (your pick, about 24).
      5. **Profile:** `user://profile.json` holding `{version, runs_finished}`, with an injectable path. Existing players start at 0, so the director's first run after 3d still counts as run 1.
      6. **Loadout store:** `user://loadouts.json`, versioned, with an injectable path. Each class holds up to 5 entries of `{name, deck, plan, starter_relic, passive_allocation: {version: 1}}`, plus a `last_used` per class (the preset or a slot index). A corrupt, outdated or rule-breaking entry is flagged with a message and skipped. It never crashes, and the preset is always available. Rule checks go through `DeckCheck`/`DeckRules` and the deck APIs only (change E).
      7. Tests: round trips, a corrupt file, each rule, a curse in the deck or plan, a non-starter card in the deck, an unknown or non-starter relic, and the injectable paths. End with the full suite and the hashes, which should be unchanged.
    - **Sitting C done 2026-11-18** (221768b, 68e38d6..25b010d; DECISIONS "3d sitting C triage"). Profile counting via `LoadoutSession` (in-memory for headless, scripts and debug flags), the start screen from run 2, loadout start with starter relic through `RunState.add_relic`, `on_plan` on reward, mini-boss and merchant offers, flags `--runs-finished`, `--profile-path`, `--loadouts-path`, `--loadout`, placeholder start screen and editor. Hashes unchanged. The last full suite was 2581 with 2 failures in one h2 test; the fix was checked only on 3 suites, so ux D re-runs the full suite.
    - **gameplay-dev sitting C, wiring and placeholder screens. `safe to chain`.**
      1. **Counting finished runs:** `run_won` and `run_lost` each add 1 to `runs_finished`. Scenarios, sims, `--sim-*` and any launch with a `RunSave.DEBUG_FLAG_PREFIXES` flag never read or write the profile or the loadouts. Test this the way DF1 A item 1 tested the save guard.
      2. **Run start:** class pick, then the start screen (from run 2), then the run. The chosen deck goes through the existing run-start validation. The starter relic goes through the normal RunState relic path, so the cap, no duplicates and the save round trip all apply. Run 1 and the preset get no relic. From run 2, Try again and New run go to the start screen. **Continue skips the start screen.**
      3. **"On your plan":** RunState carries the plan. An offered card gets the flag when it's on the plan and not already in the deck. Expose the flag on card reward offers, mini-boss card offers and merchant card stock: one shared flag, which ux draws. **Save compatibility:** the plan field is optional and defaults to empty, so a DF1-era version 1 mid-run save still loads. Test it with a fixture. If you bump `SAVE_VERSION`, migrate version 1 saves rather than rejecting them.
      4. **Debug flags,** each added to `DEBUG_FLAG_PREFIXES`:
         - `--runs-finished=N` fakes the count and writes nothing, so the playtester can reach the run 2 screen.
         - `--profile-path=` and `--loadouts-path=` point at a scratch file.
         - `--loadout=<slot>` starts a run with a saved loadout.
         - `--full-deck`, `--deck` and the other debug args keep working.
      5. **Placeholder screens:** a working start screen (the preset, the saved loadouts, edit or new) and a bare editor (add and remove cards, name, save). Saving is blocked with the checker's reasons. That's enough to play the loop; ux replaces both screens.
      6. Gates: suite green; zero errors on startup and in the 20 s headless run; reload soak clean; SceneSelfCheck; capture scenarios and hashes unchanged.
    - **Sitting D done 2026-11-18** (0bc25be..a95c3ac; DECISIONS "3d sitting D triage"). Real start screen (`StartScreen.rows_for`, last-used preselected, skipped loadouts show their reasons), the "On your plan" pill on reward, mini-boss and merchant tiles. Suite 2597 (184), 0 failures; hashes unchanged. Merchant badge not seen on screen (act 1 stock is commons only): qa or the playtester checks an act 2+ shop.
    - **ux sitting D, the start screen and the plan badge. `safe to chain`.** The start screen from acceptance 2. The last-used choice is preselected, so one Enter starts a run. Flagged loadouts that were skipped show with their reason. It works with keyboard and mouse. Add the "On your plan" badge to reward, mini-boss and merchant card tiles. Check at 1280x720 and 1024x600.
    - **Sitting E done 2026-11-18** (9eef38b..4e7f104; DECISIONS "3d sitting E triage"). Loadout editor: slot tabs, collection by slot with availability badges and copies, live chips, the checker's reasons with Save blocked, name, starter relic pick, plan section, press-again guards. Suite 2614 (185) on cc13628 with 1 k1 failure, fixed in 4e7f104 (5 suites re-run); hashes unchanged.
    - **ux sitting E, the loadout editor. `safe to chain`.** Acceptance 3:
      - the collection grouped by slot, each card with an availability badge ("Starter", "Reward", "Locked: <condition or TBD>") and its copies (at most x2);
      - live counts per slot ("Movement 4/3") and for the deck size (15-20);
      - the checker's exact shortfall messages, with saving blocked and the reasons shown while a rule breaks;
      - the name field, a plan section for reward and locked cards, and the starter relic pick (2 per class, or none).
      - It must be usable by keyboard. Check at 1280x720 and 1024x600.
    - **qa:**
      - acceptance 1-8 above;
      - scenario, sim and debug launches never touch the real profile;
      - the DF1-era save fixture loads;
      - `starter` never appears in any relic offer;
      - swapping past a curse costs 2 s, an ordinary swap 1 s;
      - the SIM1 re-check against the §11.4 floors and ceiling, and the hashes;
      - the README commands and the CHANGELOG entry.
    - **qa PASS 2026-11-18** (7e22f98, 0f2a0a2; `docs/reviews/2026-11-18-3d-qa.md`). Suite 2623 (186), 0 failures; hashes unchanged; SIM1 off 34/36, 34/36, human Rogue 18/36, Wizard 16/36 (same as DF1). Real user folder untouched. A reset guard was added to 33 suites, plus a scan test. Act 2 merchant badge captured. Findings: N1 starter relics still drop in ordinary offers, against BUILD_DEPTH §4.7 row 6 "found nowhere else" (D53); N2 "Preset deck" hardcoded; N3 HUD chip shows over the start screen.
    - **Playtester:** use `--runs-finished=1` with scratch `--profile-path` and `--loadouts-path`. Build a loadout for each class, then start a run with it and a starter relic. Is the editor clear without reading the docs? Does one Enter start the run? At 2 s, does a curse feel more like a cost? Plus the smoke check.
    - **Playtest 2026-11-18, no blocker** (5520044; `docs/playtests/2026-11-18-3d.md`). One Enter starts a run with the saved deck. The "can't save" feedback is clear and the badge reads at a glance. Weak spots go to a ux polish sitting at the head of BD3b (DECISIONS "3d playtest triage").
    - **Gate F, restated:** the four hashes in STATE stay the same, except for any move sitting A explains (the curse change). SIM1 three-act may move because of A, but it must stay inside the §11.4 floors and ceiling.
    - **The director's eyes 59 (play DF1) expires at 3d's close.**
- [x] **BD3b, Wizard depth. Full loop. Tag `playtest-2026-11-20-BD3b`. Done 2026-11-20** (build bc463f5..9040ef4; qa PASS 664bfec; playtest a454d6d, no blocker; D54 = A recorded 41c0bc9; docs pass c84792b..bd45c08). Eyes 60 expired at this close, default kept. The ARCHITECTURE trim (540 lines, target about 400) was not done in this pass; it goes to the Milestone 3 close docs pass. Original header: **BD3b, Wizard depth (after 3d, before the Milestone 3 close). Full loop. Tag `playtest-YYYY-MM-DD-BD3b`.** Design: BUILD_DEPTH §14 (game-lead design pass, 2026-11-18); the older text is the BD3 entry above. Brief written 2026-11-18 (DECISIONS "BD3b brief").
  - **Goal:** a Wizard can build a deck around something other than Fire, as BD3a did for the Rogue. Today every non-Fire Wizard deck is the same deck in both Attack slots (§14.1). Two Wizard archetypes, W-B Thesis (Charge) and W-D Ward Battlemage, plus the engine they need, 7 cards and 4-5 relics. The 3d polish goes first.
  - **Playtest gate.** The director hasn't played MAP3b, MAP4, DF1 or 3d (eyes 56, 58 and 59 expired; 60 is open). **Every sitting below is `safe to chain`:** each one builds new content and sets only its own numbers. Tuning older numbers waits for his play (see "Deferred").
  - **Hashes.** Sittings 0, A and B are fixture-only, so the four STATE hashes must not move. C1 adds common cards to the Wizard pool, so the Wizard arena and bot-sim hashes may move. The Rogue ones must not (no Rogue-pool or Neutral card changes). C2 adds relics, so relic-on numbers may move; relics-off hashes must not. Every move is explained in the hand-back before qa re-baselines.
  - **BD3b-0, ux polish (ux-designer; one short session). `safe to chain`.** The 3d triage list (DECISIONS "3d playtest triage"), and nothing else (eyes 60's default):
    1. "(2 s)" on the swap hint of a slot whose next card is a curse, read from `data/run.json` `curses`;
    2. the starter relic named at run start (a toast or label), not only its two-letter chip;
    3. one line explaining "Plan" in the editor: reward cards can't start in the deck, and they're flagged when offered;
    4. editor tabs show the draft's name or state, not "1. Empty", while a draft is filled;
    5. new loadouts get a default name (for example "Rogue loadout 2"), so an empty name never blocks Save;
    6. the plan box clips at 1024x600 (blocked Wizard);
    7. the card list opens at the top;
    8. slot names aren't cut off;
    9. keywords and slot-mates in the detail strip, if they fit.
    - Captures at 1280x720 and 1024x600 for each item; list what didn't fit.
    - **Done 2026-11-18:** ux bc463f5..ddb0d1b (5ba8a58, 958fdba, ddb0d1b). All 9 items; item 9 fits. Captures in `docs/playtests/img/bd3b0/`. Suite 2629 (186), hashes unchanged. DECISIONS "BD3b-0 ux calls". qa carry-overs: the keyboard walk across the one-row relic buttons; the starter relic label with 3+ relics at 1024x600; slot names at 1152x648, 1366x768 and 1600x900 in hand play; a 24-character name in a tab.
  - **BD3b-A, engine 1 (gameplay-dev; fixtures only). `safe to chain`.**
    1. `stacking.decay_after` on statuses: all stacks drop N s after the last gain; validated.
    2. Self-status `charge` (`data/statuses.json`): no damage, `max_stacks` 10 through `status_max_stacks.charge`, `decay_after` 4. Applied with `apply_status` target `self`.
    3. The `scale` resolver (BUILD_DEPTH §3.2): `by` `self_stacks` (`status_id`, `per`, optional `max`, optional `consume`) and `by` `deck_count` (`tag`, `per`, `max`). Validator, `CardSummary` text, `CastPreview` value. Scaled damage doesn't count in `CardDamageRule`.
    4. Conditions `self_stacks_at_least`, `deck_count_at_least` and `hp_below` (caster), in `EffectCondition`, the `RunConfig` list, `SlotSynergy` (live glow), `PlanPolicy` and `ConditionCue`.
    5. Housekeeping: N2 (move the "Preset deck" text in `LoadoutChoices` to data); the stun relics' rule text says "halved on elites" (`rule_text`, data only; DECISIONS 2026-11-12).
    - **Acceptance:** fixture tests for each piece (decay timing, cap, consume, deck count with and without `max`, each condition true and false); no data card uses them yet; four hashes unchanged; suite green.
    - **Done 2026-11-18:** gameplay-dev 0436585..e9dfacf. All 5 items; 57 new cases (expected suite 2686 / 191; the last full run, 2680 / 190, was green before two old assertions were corrected and re-run alone). Hashes unchanged. DECISIONS "BD3b-A engine calls". **The C1 data shapes are pinned by `tests/unit/bd3b_c1_formats_test.gd`** (scale block, two self `apply_status` for 2 Charge, Hostile Feedback's conditional aoe, Reading List's modifier). Stun relic text now says "(halved on elites)"; "Preset deck" is `ui.start_screen.preset_title`.
  - **BD3b-B, engine 2 (gameplay-dev; fixtures only). `safe to chain`.**
    1. Buff triggers: a `buff` may carry `triggers` in the relic trigger format. Live only while the buff lasts, removed on expiry, room exit and run reset, and routed through the recursion guard.
    2. A line zone along a dash path, from `dash_ended`'s start and end points, for Exit Strategy.
    3. BD2 qa carry-over: a relic- or trigger-spawned projectile or zone that hits later keeps its chain depth, so nothing loops through a delayed hit.
    - **Acceptance:** fixture tests (a trigger fires while the buff lasts and never after; internal cooldown; a buff trigger can't set off itself or a relic beyond depth 1; the line zone follows the path); four hashes unchanged.
    - **Done 2026-11-18:** gameplay-dev 070ffd6..23370fe. All 3 items; suite 2715 / 193 green; hashes unchanged. DECISIONS "BD3b-B engine calls". C1 and C2 shapes are pinned by `tests/unit/bd3b_b_formats_test.gd`.
  - **BD3b-C1, cards and decks (gameplay-dev; data plus fixes it finds). `safe to chain`.** The 7 cards in BUILD_DEPTH §14.3, all common `starter` with keywords as listed; the `wizard-thesis` and `wizard-ward-battlemage` debug decks (at most 1 Fire card each); `CardDamageRule` passes (log any number changed to pass). Re-baseline the Wizard hashes with the reason; Rogue hashes unchanged. Report the Thesis Wizard's late-offer Fire share before and after (target: down at least 5 points).
    - **Done 2026-11-18, with one gate miss handed to D:** gameplay-dev 1865109..97acc3d. Hostile Feedback 12 -> 13, Literature Review 13 -> 14.5 (CardDamageRule). The four hashes didn't move (all four are Rogue). Thesis late Fire share 32.7% -> 25.8%. Suite 2723 / 194. **SIM1 human Wizard 27/36, over the ceiling of 20** (DECISIONS "BD3b-C1 triage"): D pulls it back with BD3b's own numbers.
  - **BD3b-C2, relics (gameplay-dev; data plus fixes it finds). `safe to chain`.** **First, Thorned Boundary's engine work** (found in B): add the attacker and a melee flag to `player_damaged`, so a relic can stun and reflect onto a melee attacker. Exit Strategy, Thorned Boundary, Reading List and Filing Cabinet (§14.4). Filing Cabinet zeroes both `swap_penalty` and `curse_swap_penalty` on Utility and Movement, with ordinary sources only (not `starter`). Then measure the Bleed Rogue's relic Burn share and late-offer Fire and Burn shares. Add Hot Streak only if they rise by at most 1 point with it; otherwise leave it out and log it. Relic tier counts per class still meet BUILD_DEPTH §12.1, and the MAP.md §4.5 relic medians still hold. Re-measure the SIM1 human Wizard (`-Route first`, seeds 1/13/25) and report it; don't tune it here.
    - **Done 2026-11-19:** gameplay-dev 65be0d9..8fe0560 (the hand-back was lost); verified in 069f3ef, which fixes three Fire tag assertions and a RelayLog that stayed connected. All 5 relics are in, Hot Streak included (relic Burn share 25.0% -> 21.1%; card shares unchanged at Bleed 12.5%, Fire 22.8%, Burn 10.0%). Suite 2745 / 195, hashes unchanged. §12.1 floors pass (6 boss relics each; tier 3 at 10). The tier 1-3 count is 29 for Rogue and 30 for Wizard, against "about 22" (DECISIONS "BD3b-C2 triage"). §4.5 medians hold, with `safe` at 5-8 and exactly 2 boss relics. **SIM1 `-Route first`: human Rogue 19/36, Wizard 20/36 (at the ceiling); off 35/36 and 31/36.** DECISIONS "BD3b-C2 engine calls".
  - **BD3b-D, bot and checks (gameplay-dev). `safe to chain`.** `PlanPolicy` plays Charge (cast primers, fire the keystone at 6+ Charge or before decay) and Spiteful Ward (cast before contact). Run the §2 checks on the plan bot for `wizard-thesis` and `wizard-ward-battlemage`. **Gating for these two:** parity 70-130% of the Wizard preset's boss time; fingerprint L1 at least 0.6 between them and against `wizard-controlled-burn`, with different top sources; keystone removal pain. **First, make the bot sim see the new rules** (BD3b-A carry-over): `tools/sim_caster.gd` needs a status manager so self-applied Charge exists, and `bot_sim.gd`'s view needs `self_stacks`, `hp_fraction` and `deck_card_ids`, so Thesis scales and `hp_below`/`deck_count_at_least` read live. Check that the four hashes don't move from this alone (no shipped card read these before C1); explain any move. Tune only BD3b's own numbers to meet them. **Also keep the SIM1 human Wizard at or under the §11.4 ceiling of 20/36.** It was 27/36 after C1 and 20/36 after C2 with the relics; making the bot play Charge may raise it again. Start with the Citation Needed A/B (remove only its `scale` block). The two decks share 11 of 16 cards; swap them apart if the fingerprint needs it. SIM1 floors and ceiling (MAP.md §11.4) hold. Report the Wizard's act 1 losses per room, without tuning them. If a gate can't be met by BD3b's numbers alone, stop and report: that's a proposal for the director, not a retune. **C2 carry-overs (DECISIONS "BD3b-C2 triage"), first:** (a) Move `CardTags.POOL_TAGS` (`fire` -> "Fire") out of code and into pool data, because content is data. (b) Check which enemy melee hits set `melee=true`. Today only `EffectTemplates._cone_hit` and `Boss._charge_sweep` do. Make every enemy and boss contact or melee hit count, so Thorned Boundary fires against them, and test it.
    - **Split into two sittings (game-lead, 2026-11-19; sitting size):** **D1** = the C2 carry-overs (a) and (b), plus making the bot sim see the new rules (status manager in `tools/sim_caster.gd`; `self_stacks`, `hp_fraction` and `deck_card_ids` in `bot_sim.gd`'s view), plus the hash check. **D2** = `PlanPolicy` plays Charge and Spiteful Ward, the §2 gating checks, the Citation Needed A/B, any tuning, and the SIM1 re-measure.
    - **D1 done 2026-11-19:** gameplay-dev b9b3687..0477a81. The pool tag lives in `data/pools.json` (`tag`), and `CardTags.POOL_TAGS` is gone. The melee audit found every enemy and boss melee hit already marked: the C2 note was wrong, and no code changed. Tests now cover Thorned Boundary on real enemies. The bot sim has a status manager and the live view fields. Suite 2758 / 197, hashes unchanged, SIM1 human Wizard 20/36 (unchanged, because SIM1 uses the wave sim and the real Player). DECISIONS "BD3b-D1 engine calls".
    - **D2 built 2026-11-19, gates not met:** gameplay-dev 7d1b197..c678b24. `PlanPolicy` plays Charge (it spends at 6+ stacks or before decay) and Spiteful Ward (cast within 8 m). SIM1's human preset does **not** use PlanPolicy: it presses slots at random, so the SIM1 ceiling and the archetype gates measure different bots. Hashes unchanged. Suite 2767 / 198, with 1 failure (`w1a_test` bolt range, 32 s in the full run, passes alone). **Parity passes** (W-B 101% / 80% with relics; W-D 109% / 111%). **L1 passes with relics** (0.63 / 0.70 / 0.78) but not without. **The top source fails W-B vs W-D** (both `slot:attack_single`). **Removal pain fails both** (Thesis -5%, Ward +1% in the boss room, +5% on full runs). Citation Needed A/B: SIM1 20/36 either way. Nothing tuned. Wizard act 1 losses: 1 (room 6); act 2: 10.
    - **D3, one tuning sitting (game-lead, 2026-11-19; DECISIONS "BD3b-D2 triage"). `safe to chain`.** D2 left two BD3b levers untried: Charge's own data (`data/statuses.json`, added in BD3b-A) and Footnotes' slot (a C1 card), plus Spiteful Ward's nova and Thorned Boundary's reflect for W-D. Try them against the same gates; SIM1 must stay within §11.4 for both classes, human and off, all re-measured. Anything still missing after D3 goes to the director as D54.
    - **D3 done 2026-11-19, W-B passes and W-D goes to the director (D54):** gameplay-dev 16b1e81..76001b1. Thesis `per` 1.5 -> 10; Footnotes and Literature Review give 2 -> 3 Charge; the cc:All Staff bolt does 6 -> 3. Suite 2767 / 198 green; hashes unchanged. SIM1 human 19/36 and 20/36, off 35/36 and 31/36, all inside §11.4. **W-B removal pain passes** (+28% without relics, +33% with). **W-D fails:** removal pain +0%, its top source is the same as W-B's, and L1 W-B vs W-D is 0.33. A nova on the player's own hits passed W-D's gates, but it pushed the SIM1 human Wizard to 24-26/36, so it was reverted. DECISIONS "BD3b-D3 triage".
  - **BD3b-ux (ux-designer, after D; runs while D54 waits, since it reads all values from data). `safe to chain`.** A Charge counter on the player (stack count and decay), a cue while Spiteful Ward's trigger is live and when it fires, scale values in the slot text ("+1.5 per Charge, now +9"), condition lines for the three new conditions, and "Swap: free" on slots Filing Cabinet covers (read it through `CardSlot.current_swap_penalty(stat_modifiers)`). Decide whether the new "Fire" pool tag shows as a chip or is filtered out (C2 carry-over). Also Liquidate Assets' current value (MAP2 carry-over).
  - **qa:** the §14.5 checks; the A, B, C1, C2, D and ux acceptance; a save round trip with Charge held and with Spiteful Ward live (Charge and buff triggers don't persist across rooms); the 3d polish at both resolutions; full suite, reload soak and SceneSelfCheck (autoloads may change); README commands and the CHANGELOG entry.
  - **playtester:** a Thesis Wizard and a Ward Battlemage run (three acts if time allows, otherwise act 1 plus `--run-room=10`). Does Charge read, does Spiteful Ward feel like a plan or an accident, and does a non-Fire Wizard feel different from a Fire one? Also the 3d polish items.
  - **tech-writer:** the slice docs, plus the pending items in STATE: D53 (CHANGELOG and ARCHITECTURE no longer call it a conflict; RESOLVED entry), the 3d polish list out of "Known issues", and **the ARCHITECTURE trim** (520 lines, target about 400; move detail to code comments or remove what's stale).
  - **Close:** eyes 60 (play 3d) expires at this close if unanswered. Next is the Milestone 3 close.
    - **Built 2026-11-19:** ux d39b156..9040ef4.
      - A `StatusReadout` under the dodge pips shows the Charge counter ("6/10" with a drain line) and the Spiteful Ward cue (live bar, a fire flash, a floating "x3").
      - Slot pills show the scale ("+10 per Charge, now +60", with a short form at 1024x600), the `has_bonus_armor` and `cast_within` count lines, and "Swap: free" read from `current_swap_penalty`.
      - The Fire pool tag is filtered off chip rows but kept in the editor's tag line. The pause relic list shows Liquidate Assets' "Now:" value.
      - Captures are in `docs/playtests/img/bd3b-ux/`. Hashes unchanged.
      - The one full run (2792 / 201) had 9 failures, all ux-caused and fixed (85 cases re-run green). **qa re-runs the full suite.** DECISIONS "BD3b-ux calls".
    - **qa PASS 2026-11-19** (664bfec; `docs/reviews/2026-11-19-bd3b-qa.md`). Suite 2796 / 202 green; hashes and SIM1 match D3; W-B gates pass, but the removal pain margin is thin (+22% with a different replacement card). Non-blocking: Swap: free shows while swaps are locked; Kindling and Hot Head show Fire by colour only (both to the next ux polish); Wizard `relic` median 14.0, at the edge.
    - **Playtest 2026-11-19, no blocker** (a454d6d; `docs/playtests/2026-11-19-bd3b.md`). The smoke check passes. Charge and the pills read well. Ward Battlemage reads as "standard Wizard with a bar" (nova: 18 damage over 6 runs); the playtester leans toward D54 = C. Open feel questions for the director: Thesis's 67/157 hit, and whether the spender should share a slot with its builders. The playtester can't hold movement or aim, so feel was not judged, and it asks for a `--press` hold-and-aim tool (game-lead: TL1, before the Milestone 3 playtest).
  - **Deferred (not in BD3b; they retune slices the director hasn't played). Home: BAL1, the first balance item after the Milestone 3 playtest, `needs your play first`:**
    - **BAL1-A2 triage (2026-11-28, 923b625..ffc15f6; DECISIONS "BAL1-A2 triage"):** Request for Quotation goes to B (act 1 share 70%). Dead fields go to B. Liquidate Assets, Paperwork Fire, Severance Package, the `safe`/`first` boss medians and the Wizard act 1 losses are dropped, as stale or noise. Controlled Burn and Kindling with relics are dropped from tuning: the comparison isn't like for like, and the no-relic forms are in band.
    - Request for Quotation in about 79% of shops; Liquidate Assets is weak.
    - Paperwork Fire rarely fires; Severance Package chains.
    - Controlled Burn's boss time with relics (54.2 s, and 59% of standard at BD1).
    - The Rogue `safe` route and the Wizard `first` boss median (MAP2 qa).
    - Human-bot Kindling parity with relics, 67%.
    - Any retune of the Wizard's act 1 losses (DF1 and act scaling).
    - Dead stat fields under `tiers.boss`.
- Later in M3 or after: shops and drops (GDD §14 item 1, [OPEN], not started).
- [x] **MAP1, the map — DONE 2026-11-05.** gameplay-dev afdf30d..ed4e2aa (MAP1-A), 2181b9b..3a2d9d8 (MAP1-B), 3841b41..0226ec9 (post-flip fixes); ux a1a4155..ac7baa2 (map on); qa PASS with carry-overs 19272da..e1c7c5d; playtest e1e31b5 (no blocker); docs c4bda37. Tag `playtest-2026-11-05-MAP1`. Suite 1737 (137 suites, 3 skipped). Original header: **MAP1, the map (after BD2; D28 = A). Full loop. Tag `playtest-YYYY-MM-DD-MAP1`.** Plan: `docs/MAP.md` (MAP0).
  - **Goal:** the run becomes a branching map of 10 rooms (GDD §9). The player picks a route; gold is earned. Merchant, mini-bosses and curse/buff rooms come later (weights 0 in data).
  - **Split (game-lead, 2026-11-05, DECISIONS "MAP1 split"):** gameplay-dev runs **MAP1-A** (engine: items 1, 2 and 4, the print helper, the 1000-seed sweep, `swap_line_one` validation) and then **MAP1-B** (items 3, 5, 5a and 6, ux data exposure, the `--map`/`--no-map` override, and the BD2 carry-overs). ux, qa, playtest and docs run once, after both.
    - `map.enabled` ships **false** until ux's map screen exists; ux turns it on.
    - **Item 6 correction:** the `-Route` policy goes in `wave_sim -Run`, not the bot sim, which builds no rooms. The bot-sim hash stays 846850403.
    - **Relic nodes:** rooms 3-8, not 3-9 (DECISIONS "MAP1 relic nodes").
    - **BD2 carry-overs folded in:**
      - gameplay-dev: the `rooms.relic_room` stopgap, and the `-Swap` no-op check;
      - ux: the BD2 playtest readability list and the pause list see-through;
      - qa: the c1e flake.
  - **gameplay-dev:**
    1. `data/map.json` loader and validator (MAP.md §6), including unknown-key rejection; `map.enabled` switch (shipped **on**). With it off, today's straight run (`RunGenerator`, BD2's relic room) is unchanged.
    2. Seeded generator (MAP.md §3): grid walks with no crossing edges, typed nodes with room windows and `no_repeat`, path rules checked on every path, deterministic redraws, loud error after `max_attempts`. Fight nodes get a `wave_id` as today. MAP1 ships `relic_route` [5, 7] (no merchant yet).
    3. Node handling: combat (card offer + gold), elite (BD2 relic offer + gold), relic_room (BD2 relic offer), rest (today's rest), boss. Gold rolls seeded from run seed and node id (`run.json` `gold`).
    4. RunState: `map`, `path`, `gold`, `xp_earned` (0, reserved); save round trip and `equals`; mid-map restore.
    5. Debug: `--run-room=N` follows the `first` route; a `--map-seed`/print helper if useful.
    5a. **Treasure chests (director 2026-11-04, BUILD_DEPTH §4.7):** `relic_room` nodes get a size (small/medium/large, weights 50/35/15, shown on the map) that shifts the tier odds.
    6. Bots: `-Route first|relic|safe|random` in the bot sim; route summary in the report (relic estimate, fights, elites, gold).
  - **ux-designer:** the map screen (MAP.md §7): left to right, node shapes from `RunIcons` plus new shapes for the new node types, taken path bright, current ring, reachable highlighted, hover/focus text from data, legend, gold, mouse + arrows/Enter; view-only from pause. Gold on the run HUD. Fits 1024x600 without scrolling. Captures: start of run, mid-run, room 9.
  - **qa:** generator tests (determinism; 1000 seeds with zero failures; every rule on every path; no crossing edges; every node reachable), validator tests, save round trip mid-map, the switch off gives today's straight run and its old bot-sim hash; full suite, headless run, SceneSelfCheck, reload soak; re-baseline the hashes with `-Route first`. Check README and CHANGELOG.
  - **Playtester:** does choosing a route feel like a decision? Is the map readable at a glance? Does the run still last about as long?
  - **Close:** OPEN_ITEMS asks the director to play a run: is the map clear, do the choices matter?
  - **qa: PASS with carry-overs** (`docs/reviews/2026-11-05-map1-qa.md`; qa 19272da..e1c7c5d).
    - **Results:** suite 1737 (0 failures, 3 skipped carry-over tests, 137 suites). Hashes unchanged. Soaks OK, including `-Map`. qa's own independent generator sweep (seeds 5000-5999) passed. The c1e flake is root-caused (a test-setup race) and fixed.
    - **Map-on baselines** (`-Run -Seed 1 -Runs 12`):

      | Route | Rogue | Wizard |
      |---|---|---|
      | first | 12/12, 66.2 s | 10/12, 60.6 s |
      | relic | 12/12, 52.1 s | 11/12, 63.2 s |
      | safe | 12/12, 58.4 s | 12/12, 65.0 s |

      With `-NoMap`: 12/12, 57.3 s / 62.5 s. The Wizard's two first-route losses are on elite-heavy routes (up to 3 elites, against 1 in the straight run). That's informational, for BD3 tuning.
    - **Carry-overs:**
      - **gameplay-dev, with MAP2:**
        - add `--no-map` to the `removal_screen`, `bd2_relic_room`, `bd2_relic_swap` and `bd2_relic_elite` capture presets, which now land on the wrong rooms;
        - `MapGenerator.gd:59` script-errors when no type is a candidate (data-only; repro in the review);
        - delete the dead `_triggers` fallback in `RelicProgress` (a ux file; tell ux, or ux does it with MAP2's ux step).
      - **gameplay-dev, with MAP3's save robustness:**
        - `from_dict` keeps `pending: "node"` after it drops a damaged map (soft lock);
        - `from_dict` accepts negative gold.

        Skipped regression tests for both exist in `map1_qa_test.gd`.
  - **Playtest: no blocker** (`docs/playtests/2026-11-05-map1-short.md`, e1e31b5). Captures, a scripted launch, and 48 bot runs on seeds 100-107; no hand play.
    - **Works:**
      - the map reads at 1024x600 and 720p;
      - the default focus is safe;
      - the relic label fixes the BD2 "what exploded?" complaint;
      - relic routes paid off (8/8 for both classes).
    - **Carry-overs, ux, with MAP2's ux step:**
      - show the chest size on the relic-room offer screen (it says "Relic room" for every size);
      - skip the forced one-option pick at room 9 -> boss, or make it read as "Face the boss";
      - small legend text, about 11 px, and the tiny small-chest dot at 1024x600;
      - the Spite Knuckles pips are tiny;
      - the Skip line "leaves your card rejects alone" reads oddly.
    - **Resolved by the next slices, not changed now:**
      - Gold has no stated use. The MAP2 merchant comes next, so ux adds the spend line then.
      - Medium and large chests are near-identical. Tier 3 relics come in MAP3.
      - Bot runs take 3-6.5 min, against the 30-45 min target. That target is for three acts (MAP3), and bot time isn't human time.
    - **Kept as built:** room 1's two start nodes are both combat. Rooms 1-2 are fixed combat in MAP.md §3, to ease the player in, and they differ by wave list.
    - **Proposal to the director: D40,** a rest on every route. Many routes have no rest at all; 3 of the 4 Rogue `first` routes the playtester saw had none. This also covers "safe" routes that equal `first`.
- [x] **MAP2, the merchant — DONE 2026-11-06. Tag `playtest-2026-11-06-MAP2`.** gameplay-dev 66ba317..9321820 (A), 5801fe7..6a3e780 (B); ux 8897701..accf46f (merchant on); qa PASS bbac2e0..38f20bd; playtest d503d36 (no blocker); docs 05b7999. (Original header: right after MAP1, full loop.) Plan: `docs/MAP.md` §4.4.
  - **Goal:** gold buys things. The merchant sells several relics at once (D22 = C), cards and card removal.
  - **gameplay-dev:** merchant node (`map.json` weight about 8, `max_merchants` 1); stock seeded from run seed and node id: 3 relics from source `merchant` (BD2 offer function; no owned or given-up relics; at the cap, buying uses BD2's give-one-up step), 3 cards at 40 (reward weights), removal 50 then +25 per removal (through `can_remove`); `run.json` `merchant` and `relics.prices` by tier (60/90/130; boss tier never sold); RunState `merchant_removals` + save; `relic_route` back to [6, 8]. Bots: the `relic` route buys relics first, `safe` buys a removal then a card.
  - **ux-designer:** merchant panel: prices, gold left, disabled items with the reason (too expensive, removal would break a slot minimum); at the relic cap a relic is buyable through the give-one-up step, buy several then leave; the removal list reuses the rest-room list. Captures.
  - **qa:** buying (gold never negative, several relics in one visit, the swap at the cap, no duplicates in stock), removal guard, prices from data, determinism, save mid-merchant; bot checks: median relics on `relic` routes 6-8 and on `safe` routes at most 3 (changed from 2-3 at MAP2-B, DECISIONS "MAP2-B calls"); no-card gate. Full gates.
  - **Playtester:** is a relic route a real alternative to a card route? Does the merchant feel worth the detour?
  - **Also (director 2026-11-04, BUILD_DEPTH §4.7):** the third relic slot holds shop-only relics (`sources` exactly `["merchant"]`, falling back to normal stock), plus about 3 shop-only relics, one of which expands the shop; curse cards (D38 = A) are removed through the normal card removal.
  - **Close:** item 35 (builds) gets the map; OPEN_ITEMS asks whether the relic route feels different.
  - **Folded in at MAP1's close (game-lead, 2026-11-05):**
    - **D40 = A (director, 2026-11-06):** a rest on every route. A `min_rest` 1 path rule, checked by the sweep.
    - **gameplay-dev, from the MAP1 qa carry-overs:**
      - add `--no-map` to the `removal_screen` and `bd2_relic_*` presets;
      - fix the `MapGenerator.gd:59` script error when no type is a candidate.
    - **ux, from the MAP1 qa and playtest carry-overs:**
      - delete the dead `_triggers` fallback in `RelicProgress`, and its stale comment;
      - show the chest size on the relic-room offer screen;
      - make the room 9 -> boss one-option pick read as "Face the boss", or skip it;
      - bigger legend text, small-chest dot and Spite pips at 1024x600;
      - reword the Skip line;
      - add a gold "spend at the merchant" line on the map.
  - **Split and scope (game-lead, 2026-11-06; DECISIONS "MAP2 split").** gameplay-dev works in two sittings, then ux, qa, playtest and docs run once each.
    - **Blocker found while scoping: the relic pool is too small.** There are 6 relics. A Rogue can be offered 6 of them, a Wizard 5 (no Wizard-pool relic). A relic hunter would empty the pool before the merchant, so the 6-8 target can't be met. MAP2 therefore adds 4 pool relics and 3 shop-only relics, which gives each class 11 eligible relics.
    - **MAP2-A, the merchant engine (gameplay-dev). Nothing changes for the player except the D40 rule.**
      1. **D40 = A (director, 2026-11-06):** a `min_rest` 1 path rule in `data/map.json` `path_rules`, validated, checked on every path, and covered by the sweep.
      2. `run.json` `merchant` block (card price 40, removal 50 + 25 per removal, relic stock 3, card stock 3) and `relics.prices` (tier1 60, tier2 90, tier3 130; boss never sold), validated.
      3. A merchant model (no UI):
         - **stock seeded from the run seed and node id:** 2 relics from source `merchant` through the BD2 offer function, plus a third slot that holds only shop-only relics (`sources` exactly `["merchant"]`) and falls back to normal stock when none is eligible; 3 cards by the reward weights; removal;
         - **no owned or given-up relics, and no duplicates** within the stock;
         - **a buy API:** gold never goes negative; buying a relic at the cap returns "needs a give-up" so the run flow can use BD2's give-one-up step; removal goes through `can_remove`, and the price rises after each removal; buy several in one visit, in any order;
         - **a reroll hook** for the shop-expanding relic (MAP2-B), seeded and deterministic.
      4. RunState: `merchant_removals`, `gold_spent_merchant`, and the open merchant visit (stock, sold items, reroll used) in `to_dict`/`from_dict`/`equals`. Restoring mid-merchant gives the same stock.
      5. Bring `map.json` `estimate` in line with the stock: 2 normal relics plus 1 shop-only, at tier prices.
      6. MAP1 carry-overs:
         - add `--no-map` to the `removal_screen` and `bd2_relic_*` capture presets;
         - fix the `MapGenerator.gd:59` script error when no type is a candidate.
      7. **The merchant stays off in shipped data:** `merchant` weight 0, and `relic_route` stays [5, 7].
      - **Gates:**
        - the full suite is green;
        - the arena hashes, bot sim 846850403 and `-NoMap` run baselines are unchanged;
        - map-on `-Route` numbers can move only through `min_rest`; report the new ones;
        - the 1000-seed sweep has 0 failures, with worst-case attempt counts reported after `min_rest` lands.
      - **MAP2-A done 2026-11-06** (66ba317, bf80b35, 9321820; DECISIONS "MAP2-A merchant engine calls").
        - **Suite:** 1770, with 2 skipped.
        - **Unchanged:** the arena, bot-sim and `-NoMap` numbers.
        - **Sweep:** 0 failures.
        - **Data changes forced by `min_rest`:** rest weight 10 -> 25, `max_attempts` 200 -> 1000, `TYPE_DRAWS_PER_GRID` 10 -> 40. They moved the map-on route numbers (interim).
    - **MAP2-B, content, run flow and bots (gameplay-dev).** Also from MAP2-A: set `free_rerolls` from owned relics for each visit, and give the removal entry a "nothing can be removed" reason.
      1. **7 relics** (BUILD_DEPTH §4.7, "MAP2 relic picks"). They use existing triggers and effects, except where noted.
         - **Pool**, sources elite, relic_room and merchant:
           - ASAP Notice [neutral, tier 1];
           - Severance Package [rogue, tier 2];
           - Paperwork Fire [wizard, tier 1];
           - Grading Curve [wizard, tier 2].
         - **Shop-only**, `sources` `["merchant"]`:
           - Liquidate Assets [neutral, tier 2]: +1% damage per 50 gold spent at the merchant this run. New code: a gold-spent stat.
           - Request for Quotation [neutral, tier 1]: 1 free reroll of the merchant's relic and card stock per visit, usable in the visit you buy it. New code: a `merchant.free_rerolls` modifier.
           - As Per the Attached Document [neutral, tier 2]: a heavy hit takes 1.5 s off the Attack: AoE cooldown, using the existing `reduce_cooldown`.
         - **If a pick needs new effect code**, swap in one of these and tell game-lead: Muscle Memory, Chronokeeper's Hourglass (elite half), Watercooler Chat, Overtime (Unpaid).
      2. The merchant node in the map run flow, using the BD2 give-one-up step at the cap, plus a data hook for ux: the stock, prices, gold, the reason a disabled item can't be bought, and the removal list.
      3. **A sim override that turns the merchant on** (`-Merchant` or a map-data override) with weight 8, `max_merchants` 1 and `relic_route` [6, 8].
      4. **Bots:** on the `relic` route, buy relics first; on the `safe` route, buy a removal, then a card. The report adds gold spent, relics bought and removals.
      5. Run `-Route relic|safe|first` for both classes with the override and report the median relic counts. The targets are 6-8 on relic routes and 2-3 on safe routes.
      6. **Get the suite ready for the switch:** run the full suite locally with the override on, and fix any test that assumes there's no merchant. Then commit with the merchant still off.
      - **Allowed data knobs if the sweep or the targets fail:** type weights, `max_attempts` (up to 1000), the rest window (down to [4, 9]) and relic prices. Report every change, and game-lead logs it.
      - **MAP2-B done 2026-11-06** (5801fe7..6a3e780; DECISIONS "MAP2-B calls").
        - **Suite:** 1800, 2 skipped, green with the merchant off and on.
        - **Hashes:** unchanged.
        - **`-NoMap`:** 57.5 s / 63.3 s.
        - **7 relics:** built. No backups were needed.
        - **With the merchant on:**
          - the relic-route median is 6 (both classes), once relic prices are 30/45/65 (D41, default A);
          - the safe-route median is 1. The safe target is now "at most 3".
    - **ux-designer (after MAP2-B):**
      - the merchant panel, as in the ux bullet above;
      - the MAP1 ux carry-overs folded in above, including the `_triggers` cleanup;
      - **turn the merchant on.** Flip all four lines together; `MerchantSwitch.shipped_problems` checks this:
        - `map.json` `types.merchant.weight` 0 -> 8;
        - `path_rules.relic_route` [5, 7] -> [6, 8];
        - `estimate.merchant_prices` [60, 60, 90] -> [30, 30, 45];
        - `run.json` `relics.prices` 60/90/130 -> 30/45/65.
      - The data hook is `RunController.merchant_view()` and its calls (MAP2-B hand-back, quoted in the ux brief).
      - Known gap at MAP2-B, fixed by ux: 8 or 9 shop items clipped the option row at 1280x720 and 1024x600. ux's two-column panel fits both.
      - captures.
      - **ux done 2026-11-06** (8897701..accf46f; DECISIONS "MAP2 ux calls").
        - **The merchant is on** (8994863).
        - **Suite:** 1821 with 2 skipped.
        - **Merchant panel:** fits 1024x600.
        - **MAP1 carry-overs:** done.
        - **Captures:** `screenshots/map2_ux/`.
        - **Left for later:**
          - merchant capture presets in `tools/capture_presets.json` (a qa/gameplay-dev tool);
          - stale "ships off" comments in `RunController.gd` (about lines 242-243), the `run_map_print.ps1` header, and the `map2b_merchant_flow_test.gd` header.
    - **qa (after ux):** the qa bullet above, plus re-baselining the map-on `-Route` numbers. The `-NoMap`, arena and bot-sim numbers must not move. gameplay-dev comes back only if switching the merchant on turns the suite red.
  - **qa: PASS with carry-overs** (`docs/reviews/2026-11-06-map2-qa.md`; qa bbac2e0..38f20bd).
    - **Suite:** 1843 tests (143 suites), 2 skipped (MAP3 save carry-overs), 0 failures.
    - **Unchanged:** the arena and bot-sim hashes.
    - **`-NoMap`:** 57.5 s Rogue, 63.3 s Wizard.
    - **D40 sweeps:** 0 failures on seeds 1-1000 (worst 479 of 1000 tries) and 9000-9999 (worst 410). Every path has at least 1 rest.
    - **No-card gate:** 0/12.
    - **Merchant-on baselines** (`-Run -Seed 1 -Runs 12`, median relics in brackets):

      | Route | Rogue | Wizard |
      |---|---|---|
      | first | 11/12, 58.1 s (3) | 11/12, 70.9 s (3) |
      | relic | 12/12, 56.4 s (6) | 12/12, 54.6 s (6) |
      | safe | 10/12, 57.6 s (1) | 12/12, 67.3 s (1) |

      The relic route sits exactly on the 6 floor.
    - **qa added:** the merchant capture presets (`merchant_shop`, `merchant_shop_poor`, `merchant_removal`) and a relic-trigger counter in the sim.
    - **Carry-overs:**
      - **gameplay-dev, MAP3 housekeeping:**
        - `--run-node` and `--run-gold` accept bad values silently, unlike every other flag (exit 2). `--merchant`, `--run-node` and `--run-gold` have no unit tests. Fix with a pure `resolve(args)` plus a test.
        - The stale "ships off" comment at `RunController.gd:242-243`.
        - Liquidate Assets' stat only refreshes on a relic buy.
        - `Merchant.items()` shows a relic as buyable at the cap when nothing can be given up. Not reachable until boss relics exist in MAP3.
      - **BD3 (balance):**
        - Request for Quotation is in about 79% of shops, because the shop-only slot is tier-weighted.
        - The Rogue `safe` route went from 12/12 to 10/12, and the Wizard `first` boss median is 70.9 s.
        - Paperwork Fire rarely fires on real runs.
        - Watch the Severance Package chains.
    - **Not checked:** nobody has hand-played the shop yet.
  - **Playtest: no blocker** (`docs/playtests/2026-11-06-map2-short.md`, d503d36). Captures and 40 bot runs (seed 200); no hand play.
    - **What works:**
      - the shop's price pills;
      - the "Need N more gold" line;
      - "Only sold here";
      - "Cancel charges nothing";
      - the map's spend line.
    - **Rests don't make runs too safe:** about 1.1-1.4 rests per run, and still 6-7 combat rooms.
    - **Triage (game-lead):**
      - **The shop opens focused on a purchase. Kept as built.** The prompt's 0.4 s arm delay already stops a carried-over Enter. Focusing Leave by default would make a reflexive Enter throw the whole shop away, which is worse. Ask the director when he plays (eyes item 51).
      - **Gold is dead on routes with no merchant** (5 of 8 `first`/`safe` routes reached one). Proposal **D42** to the director, default A: no guarantee. Gold carries between acts from MAP3, so a skipped merchant costs less then.
      - **Prices make relics too easy a pick.** Added to D41 as option D (45/65/90). qa's numbers say that drops the relic route below 6.
      - **Request for Quotation is in about 79% of shops; Liquidate Assets is weak, and its current value is hidden.** Goes to BD3, with qa's carry-over. Showing Liquidate's current value goes to ux in BD3.
      - **"No card can go: deck minimums" gives no next step.** The legend square doesn't match the coin. Both go to ux, as MAP3 polish.
      - **Run length (3-6.5 min of bot play):** MAP3's three acts address it.
- [x] **MAP3, three acts — DONE 2026-11-09. Tag `playtest-2026-11-09-MAP3`.** gameplay-dev 239c856..da739de (A), 5d85ee4..cd17992 (B); ux 5a75570..96bbdeb; qa PASS with carry-overs 890c9eb; playtest 02a8c5f (no blocker); docs 969f3b1. (Original header: right after MAP2; D33 = B, director 2026-11-04. Full loop.) Plan: `docs/MAP.md` §1, §4.5, §8. Detailed brief at MAP2's close.
  - **Goal:** a run is three acts of 10 rooms (30 rooms). Acts 1 and 2 end in a mini-boss, act 3 in the final boss. 30-45 minutes per run, and you can save and come back later (GDD §9).
  - **Scope:** acts 2-3 as their own maps; 2 act-end mini-boss encounters (`run.json` `tiers.mini_boss`, existing enemies + adds); act scaling (data multipliers per act; values from the sim, not hand-picked); new wave lists for acts 2-3 (today's 4 combat + 1 elite list would repeat badly); act transition screen ("Act 2"); "Room N of 30"; relics, cards and gold per D34 = C as revised by the director 2026-11-04 (MAP.md §4.5): cap 20, relic tier odds per act, per-act path rules, merchant 80/120/170 (D41 = B: gold income is the lever, see below); act-end mini-bosses give gold, a boss-tier relic (pick 1 of 3, no skip, the only source) and 3 rare (act 1) or 3 legendary (act 2) cards; card `rarity` (common/rare/legendary) with rare from act 2 and legendary from act 3; rejects stay 3 per run (D35 = A). **Content:** about 5+ rare and 4+ legendary cards per class pool, about 6 boss-tier relics per class (a game-lead design pass in BUILD_DEPTH first; they may need new effect code), about 22 tier 1-3 relics per class (15 sketched today). **At MAP2's close, split the rarity and boss-relic content into its own slice (MAP3b) if MAP3 is too big for one sitting.** **Save and resume:** autosave at every room boundary, one slot, `user://` with an injectable path, versioned and validated, built on RunState `to_json`/`equals`; Continue on the start screen; deleted on win or loss; quitting mid-fight restarts the room. Must ship in this slice, not later. **Restore the large chest's `min_tier` 2 in `data/map.json` once tier 3 relics exist (DECISIONS "Large chest", 2026-11-05).** **Save robustness first (moved from 3d item 6a at BD2's qa, game-lead 2026-11-04):** `from_dict` must not crash on wrongly-typed `offer`, `deck` or `choice_log` entries. It must also check that relics and given-up relics don't overlap, that relics fit the cap, and that relic ids exist.
  - **Folded in at MAP2's close (game-lead, 2026-11-06):**
    - **gameplay-dev housekeeping:**
      - `--run-node`/`--run-gold` refuse bad values with exit 2, through a pure `resolve(args)` plus tests (and tests for `--merchant`);
      - stale "merchant ships off" comments in `RunController.gd` (~242-243) and the `MerchantSwitch.gd` header;
      - the `tools/run_wave_sim.ps1` line 16 bot-policy comment (it should say a removal, then a card);
      - the Liquidate Assets stat should refresh on every purchase;
      - `Merchant.items()` should show a relic as not buyable at the cap when nothing can be given up (boss relics make this reachable).
    - **ux:**
      - "No card can go: deck minimums" needs a next step;
      - the legend's merchant icon should match the coin node.
    - **D42 = A (director, 2026-11-06): no merchant guarantee.** Nothing to build; no `min_merchant` rule.
    - **D41 = B (director, 2026-11-06): keep relic prices high, raise gold, cards priced by rarity** (GDD §4a, MAP.md §4.4/§4.5). Main still ships MAP2's 30/45/65 until this lands.
      - **gameplay-dev, first thing in MAP3:** restore the relic prices as the act 1 base (60/90/130), with MAP3's three-act values starting from 80/120/170.
      - **Tune by gold, not prices:** raise `run.json` `gold` income by sim until the relic route hits MAP.md §4.5's targets. If it overshoots, raise prices.
      - **Keep the generator in step:** update `map.json` `estimate` (`gold_mean`, `merchant_price`) to the new income and prices, so seeds still generate (MAP2-B saw 284 of 1000 fail at 60/90 with today's income). The 1000-seed sweep must stay at 0 failures.
      - **Cards by rarity, in whichever slice adds card `rarity` (MAP3 or MAP3b):** `merchant.card_prices` per rarity, replacing `card_price`. Proposed common 40, rare 65, legendary 95 at the 60/90/130 scale, scaled with the relic prices. Removal stays at 50 +25.
      - **qa:** a data-validation test that each card rarity price is below its matching relic tier price (common < tier 1, rare < tier 2, legendary < tier 3).
  - **Acceptance (headline):** median bot run time 30-45 min (both classes); `relic` route median relics 14-17 and `safe` 6-8, exactly 2 boss relics per finished run (MAP.md §4.5); no-card gate holds; save, quit, resume gives the same run (tested). **Superseded by the detailed brief below (game-lead, 2026-11-07):** relic counts and boss relics move to MAP3b, and the 30-45 min goes to the playtest.
  - **Detailed brief (game-lead, 2026-11-07; DECISIONS "MAP3 split").** MAP3 is the **structure**: three acts, mini-bosses, scaling and save/resume. **MAP3b** (below) is the **content**: card rarity, rare and legendary cards, tier 3 and boss-tier relics, and the final gold tuning. The reason: today there are 13 relics (tier 1 and 2 only; 3 of them merchant-only), no tier 3 or boss relics, and no card `rarity`. So the 14-17 relic target, "2 boss relics per run", the mini-boss reward and act 3's tier 3 odds can't be built or tested yet. One tag for MAP3, like MAP1 and MAP2: gameplay-dev sittings A and B -> ux -> qa -> playtest -> docs.
    - **gameplay-dev, sitting A (save first, still a one-act run):**
      1. **Save robustness** (the list in the scope line above, plus MAP1's two skipped tests in `map1_qa_test.gd`):
         - `from_dict` must not crash on wrongly-typed `offer`, `deck` or `choice_log` entries, or on a null, array or object `offer` entry (RunState.gd:151);
         - clear a stale `offer` when `pending` is empty;
         - drop `pending: "node"` along with a damaged map (the soft lock);
         - refuse negative gold;
         - relics and given-up relics don't overlap, relics fit the cap, and relic ids exist;
         - `BossConfig.validate` doesn't script-error on a non-object attack (`attacks.smash = "hit"`);
         - remove the unused `tiers.boss` from `run.json` if it's still unused. Check first: `tiers.boss` is used by the boss today, so this may be the old 3c key only.
      2. **The save file (MAP.md §8):**
         - one slot in `user://`, with an injectable path so tests never touch the real folder (3d's profile pattern);
         - a `version` field; validated on load, and a bad or old file is ignored with a warning, never a crash;
         - written at every room boundary (when the map screen shows) and deleted on a win or a loss;
         - resuming mid-fight restarts that room from its start;
         - built on `RunState.to_json`/`equals`.

         Expose `has_save()`, `load_save()` and `delete_save()` for ux's Continue button. Headless test: save, quit, resume gives an equal RunState and the same next room.
      3. **D41 = B:**
         - `relics.prices` back to 60/90/130;
         - `map.json` `estimate.merchant_price` 60 (no change);
         - raise `run.json` `gold` income only as far as needed for the 1000-seed sweep to pass with 0 failures and for the `relic` route to stay at or above its MAP2 median of 6.

         Record the before and after values in the hand-back. Card price stays 40 flat until MAP3b.
      4. **Housekeeping:** the MAP2 fold-ins above (`resolve(args)` with exit 2 and tests, stale comments, the `run_wave_sim.ps1` line 16 comment, Liquidate Assets refreshing on every purchase, `Merchant.items()` at the cap).

      Main must still run as a one-act game at the end of sitting A. `-NoMap`, the arena and bot-sim hashes must not move. The map-on `-Route` numbers can move because of the price change; record them.
    - **Sitting A: done 2026-11-07** (gameplay-dev 239c856..da739de).
      - **Suite:** 1878 (146 suites), 0 skipped. `-NoMap`, the arena and bot-sim hashes are unchanged; reload soak OK.
      - **D41 values:** prices 60/90/130; gold doubled (24-36 / 60-80 / 90-110); `estimate.gold_mean` 30/70/100 and `merchant_prices` [60, 60, 90]. The brief's `merchant_price` key is really `merchant_prices`. Maps are unchanged.
      - **`-Route` (seed 1, 12 runs; wins, boss median, median relics):**

        | Route | Rogue | Wizard |
        |---|---|---|
        | first | 11/12, 60.3 s, 3 | 11/12, 66.9 s, 3 |
        | relic | 12/12, 49.8 s, 6 | 12/12, 51.8 s, 6 |
        | safe | 11/12, 53.3 s, 1 | 12/12, 66.2 s, 1 |
      - **Save API for ux:** `RunSave.has_save()`, `load_save()` (then start `RunMain`), `delete_save()`.
      - **`tiers.boss` is live, so it was kept.** Cleaning up its dead stat fields goes to BD3.
      - **Carry-overs:**
        - ux: the shop overflows 4 px at 1280x720 when poor;
        - MAP3b: the bots hoard about 200 gold on the `first` and `safe` routes.
    - **gameplay-dev, sitting B (three acts):**
      1. **Acts:**
         - `map.json` gains `acts` (3; with 1 it plays as MAP2);
         - each act is its own generated map, seeded from the run seed and the act number, with MAP0's rules per act and two changes: `relic_route` per act [4, 6], and at most 2 relic stages per path per act (MAP.md §4.5);
         - RunState gains `act` and keeps every act's map and path, and both go into the save round trip;
         - rooms are counted 1-30 overall, and `--run-room=N` accepts 1-30 along the `first` route;
         - gold, HP, deck, relics and rejects carry between acts. There's no free heal between acts (DECISIONS "MAP3 split").
      2. **Act-end mini-boss:**
         - `tiers.mini_boss` (starting values: HP x3.5, armor 22, resistance floor 0.3, cap 0.5, its own marker colour);
         - `rooms.mini_boss` with 2 encounters (`mini_boss_act1`, `mini_boss_act2`), made of existing enemies plus adds; no new AI;
         - room 10 of acts 1-2 is the mini-boss and room 10 of act 3 is today's boss.
         - **Interim reward until MAP3b:**
           - gold from `run.json` `gold.mini_boss`;
           - a normal relic offer (pick 1 of 3 or skip) using the **next** act's tier odds;
           - then a normal card offer.

           MAP3b replaces the relic offer with the boss-tier offer and the cards with rare or legendary ones.
      3. **Act scaling:** `run.json` `acts` per-act multipliers (enemy HP and damage, and gold income). Starting values: act 2 HP x1.35, damage x1.15; act 3 HP x1.7, damage x1.3; gold x1.0. These are tuned by the run sim against the acceptance below, not by hand.
      4. **Wave lists for acts 2-3:** at least 4 combat lists and 2 elite lists per act, from existing enemies (larger mixes, more golems and shooters). Lists carry an `acts` field, and act 1 keeps today's lists unchanged.
      5. **Tier odds per act:** `relics.tier_weights` per act already exists; use the current act.
         - Act 3 has no tier 3 relics yet, so its offers draw tier 1 and 2 at 5:25 until MAP3b.
         - **An exhausted pool keeps the shipped BD2 fallback:** an elite or relic room with no eligible relic gives a card offer instead. MAP3b's content makes this rare again. qa tests the path, because act 2-3 elites will reach it now.
      6. **Prices:** with three acts on, `relics.prices` starts at 80/120/170 (MAP.md §4.5). `estimate` is updated so the per-act sweep stays at 0 failures.
      7. **Run sim:** `-Run` plays all 3 acts by default, and an `-Acts 1` switch keeps the old one-act numbers. Report per act: clear, time, HP at the act's end, relics and gold.
    - **Sitting B: done 2026-11-09** (gameplay-dev 5d85ee4..cd17992). Steps 1-7 all done; the only deviation from the brief is the scaling values.
      - **Suite:** 1916 (147 suites), 0 skipped, 0 failures. Arena 1897787086 / 4207041509 / `-Plan` 1160207333, bot sim 846850403 and `-NoMap` (12/12 57.5 s / 12/12 63.3 s) are all unchanged.
      - **Act scaling chosen by the sim:** act 2 HP x1.1, act 3 HP x1.2, damage x1, gold x1 (brief's starting values 1.35/1.15 and 1.7/1.3). The act 2-3 wave lists already add difficulty, and the bot ends acts at full HP on median. DECISIONS "MAP3 sitting B calls".
      - **`-Run -Seed 1 -Runs 12 -Route first` (3 acts):**

        | | Rogue | Wizard |
        |---|---|---|
        | 3-act wins | 9/12 | 10/12 |
        | Final boss median | 47.0 s | 56.9 s |
        | Act 1 / 2 / 3 time | 232 / 262 (+13%) / 263 s (+13%) | 222 / 236 (+6%) / 234 s (+5%) |
        | Won-run total | 777 s | 687 s |
        | Relics at act end 1/2/3 | 3.0 / 5.5 / 7.0 | 3.5 / 6.0 / 7.5 |
        | Gold at act end 1/2/3 | 328 / 611 / 902 | 333 / 611 / 835 |
      - **New:** `--acts=N` launch flag (debug, never saves; exit 2 on a bad value). One-act capture presets are pinned with `--acts=1`; new presets `mini_boss_act1`, `final_boss_act3`.
      - **Data for ux:** `RunController.current_act()`, `act_count()`, `act_label()`, `run_room_number()`, `run_room_total()`, `run_room_label()` (use it instead of `room_label()`: the HUD shows "Room 10 of 10" on a three-act run today), `act_summary()`, signal `act_started(act, summary)`; strings in `run.json` `ui.act`. Map node type `"mini_boss"` ("MB" in `MapGraph`, "Mini-boss" in `ui.type_names`). Continue: `RunSave.has_save()`/`load_save()` returns the RunState (character, `act`, `acts_total`, `run_room_number()`); ux added `RunSave.summary()`.
      - **Carry-overs:** qa: the per-act sweep, the exhausted-pool fallback, the save round trip across an act boundary, the reload soak, capture `final_boss_act3`, re-baseline `-Route`. MAP3b: bots hoard 835-902 gold by the end of act 3; act 3 has no tier 3 relics.
    - **ux (after sitting B; gameplay-dev exposes the data first):**
      - "Room N of 30" plus "Act N" on the HUD and the map;
      - an act transition screen ("Act 2", a one-line summary: HP, gold, relics; Enter to continue);
      - **Continue** on the start screen when a save exists (with what it resumes: class, act, room);
      - the mini-boss node icon and hover text;
      - the MAP2 polish fold-ins ("No card can go: deck minimums" gets a next step; the legend's merchant icon matches the coin).
    - **ux: done 2026-11-09** (5a75570..96bbdeb). Suite 1945 (148 suites), 0 failures; arena 1897787086 and bot sim 846850403 unchanged.
      - Built: two-line HUD plate on multi-act runs ("Act 2 of 3" / "Room 14 of 30 - Type"; one-act runs unchanged), whole-run numbers on the reward, merchant, cleared, lose and win screens; `ActScreen` on `act_started` (holds the map pick, survives pause/resume); Continue on the class-pick screen with `RunSave.summary()`; map title, act columns 11-20/21-30 and mini-boss lines; merchant coin on the legend, HUD plate and shop title; the shop's 4 px overflow (new `ui.json` `run_ui.shop_scroll_slack` 0.04); deck-minimum strings now say "Add a card first."
      - New presets `act_transition`, `map_mini_boss`, `map_act2`; `ux_capture.gd --mode=continue_pick`.
      - Carry-overs for qa: tests that open ClassPickScreen can leak a paused tree into later suites (map3_ux resets it; check the others). The HUD plate reads "Act 1 of 3" behind the Act 2 screen until the next room (accepted). Resuming at an act's first map shows no act screen.
    - **qa: PASS with carry-overs 2026-11-09** (890c9eb, `docs/reviews/2026-11-09-map3-qa.md`). Suite 1954 (149 suites), 1 skipped (the bug probe below), 0 failures. All hashes and `-NoMap` unchanged; per-act 1000-seed sweeps 0 failures (worst 79/86/126); reload soak OK x4; `-Route first` reproduced exactly; no-card gate 0/12 both classes.
      - **3-act baselines (not gated):** `relic` Rogue 10/12 43.3 s, 11 relics, 444 gold; Wizard 10/12 52.4 s, 11 relics, 458 gold. `safe` Rogue 8/12 54.4 s, 5 relics, 680 gold; Wizard 10/12 63.5 s, 5 relics, 680 gold. Act times within +7% of act 1.
      - **New suite `map3_qa_test.gd`:** act-boundary resume, 364 hostile save files, truncated files, determinism over 3 acts, exhausted pool in acts 2-3 through real nodes.
      - **Carry-overs:** BD3a sitting A housekeeping (below). MAP3b: `relic` median 11 (target 14-17), `safe` 5 (target 6-8), gold hoarding. Info: bots end every act at full HP, so "no free heal between acts" isn't tested by the bot; `Boss._begin_windup` duplicates the attack dict when `damage_scale` isn't 1 (inert today).
    - **Playtest: no blocker 2026-11-09** (02a8c5f, `docs/playtests/2026-11-09-map3-short.md`). Smoke PASS; capture and sim only, no hand play.
      - Works: the structure reads clearly (HUD, map titles, columns 11-30, mini-boss node text); the Act 2 screen's tone and single button; act times 246/288/251 s (Rogue, seed 300).
      - **Triage (game-lead):**
        1. Acts 2-3 feel like "act 1 with more", and the mini-boss doesn't look like an act-ender -> director question **D44**. The readability half (a named bar and a bigger marker for the mini-boss) is mine to schedule: BD3a ux.
        2. "No free heal between acts" is invisible, and it was my interim call, not the GDD -> director question **D45**. The act screen line ("Your HP carries over. Rests are on the map.") and low HP shown in red: BD3a ux.
        3. Gold has no job in acts 2-3 (259/629/960 median): already MAP3b's gold tuning; the playtester's ideas (rising prices, heal for gold, a merchant per act) go into MAP3b's design pass. A guaranteed merchant would reverse D42 = A, so it would go back to the director.
        4. Run length: the bot's won runs take about 13.5 min of sim time; the playtester guesses 20-30 min for a human, under the 30-45 target. The director's clock time settles it (OPEN_ITEMS 52).
        5. Win rate swings by seed (seed 300 Rogue 2/6 against seed 1's 9/12): MAP3b sim work logs the room that kills the bot in acts 2-3.
        6. The Wizard `-Run` sim gave no output after 15 min in the playtester's session (qa's Wizard runs were fine): BD3a sitting A checks it.
        7. Minor: the HUD reads "Act 1 of 3" behind the Act 2 screen (accepted at ux); `merchant_shop_poor` is a one-act preset, so the 170 price wasn't seen (qa covered prices in tests).
    - **qa:**
      - the save round trip and every robustness case;
      - a 1000-seed sweep **per act**, 0 failures;
      - the no-card gate on 3-act runs;
      - the exhausted-pool fallback;
      - determinism (the same seed gives the same 3 maps and rolls);
      - the reload soak (Main and the autoloads change);
      - re-baselines.
    - **Acceptance (MAP3):**
      - a run is 30 rooms in 3 acts; acts 1-2 end in a mini-boss and act 3 in the boss;
      - save, quit and resume gives the same run (tested, headless);
      - the per-act 1000-seed sweep has 0 failures;
      - the no-card gate holds;
      - `-NoMap`, the arena and bot-sim hashes are unchanged;
      - with `-Run -Seed 1 -Runs 12 -Route first`, both classes win at least 8/12 three-act runs, and the bot's time per act stays within about ±30% of act 1's.
      - **Run length:** a human 30-45 min (GDD §9) is checked by the playtester and the director, not the bot. Bot time isn't human time (MAP1 triage). The bot's 3-act median is reported as information.
      - Relic counts are reported but not gated until MAP3b.
### Run order from 2026-11-09 (director: non-Fire build variety is a priority)
**Updated 2026-11-09 (D44 = C; SIM1 added the same day):** MAP3 (done) -> BD3a -> **SIM1, sim re-calibration** -> **MB1, mini-boss and act identity** -> MAP3b -> MAP4 -> 3d -> BD3b. MB1's placement is a game-lead call (DECISIONS "Applying D44 = C and D45 = B").
MAP3 (done 2026-11-09) -> **BD3a, physical Rogue** -> MAP3b -> MAP4 -> 3d -> BD3b (Wizard depth). Placement and scope are game-lead calls (DECISIONS "BD3a placement and scope"). The director can move BD3a ahead of MAP3's close, or bring BD3b up straight after it.

- [x] **BD3a, physical Rogue builds — Done 2026-11-09, tag `playtest-2026-11-09-BD3a`** (qa PASS 4b97a61, playtest 2034c6e, docs 71119f8..d139723). Original brief: Plan: BUILD_DEPTH §9a (the full card and relic list), §3.4 (stacking), §5 R-C and R-D. Director feedback 2026-11-09: too few physical and Bleed cards, about half his relics were Fire/Burn and useless to his build, and he kept rejecting and pruning Fire offers.
  - **Goal:** a Fire Rogue can build a physical/Bleed deck, or a light-and-heavy deck, from what the run offers. Fire stops being the default.
  - **gameplay-dev, sitting A (engine plus 4 cards):**
    1. Stacking statuses: `stacking.max_stacks` on a status (default 1); `status_max_stacks.<id>` through `StatModifiers`; damage-over-time ticks x stacks; reapplying adds a stack up to the max and refreshes the duration. **D25 = A:** Burn and Bleed data stay at max 1, so with no keystone or relic nothing changes.
    2. `detonate_status`, a card effect: deal the target's remaining ticks of a status x `multiplier` at once (respecting stacks and mitigation: Bleed through armor, Burn through resistance), then remove it. **Order (game-lead rule):** the burst damage lands while the status is still on, and only then is the status removed. So a kill by detonate counts as a Bleeding (or Burning) enemy dying for `target_has_status` filters (Severance Package, Second Wind). Removal fires `status_ended` with a new reason, `detonated`. Pyre Insurance does **not** trigger on `detonated` (it triggers only on a natural expiry or `owner_died`), so a Burn detonate can't chain into a second explosion.
    3. `status_tick_rate.<id>` stat (the tick interval is divided by it, base 1.0).
    4. Check that a light attack speed stat and a heavy cooldown stat exist (`attack_interval.light` or whatever AttackController reads); add them if not.
    5. Cards: `rogue_open_a_vein`, `rogue_paper_cuts`, `rogue_bad_influence`, `rogue_warm_up` (BUILD_DEPTH §9a). Each new Attack card passes `CardDamageRule` on unconditional damage.
    6. Tests for every engine piece, including "Burn and Bleed don't stack without a source".
    7. **MAP3 qa carry-overs (housekeeping):** `RunSave._state_problem` refuses or clamps `hp` <= 0 or above max and negative or huge `rejects_remaining`, then un-skip `test_hp_and_reject_values_in_a_loaded_save_are_sane` (map3_qa_test). `GamePause.reset()` also unpauses the tree.
    8. **MAP3 playtest carry-over:** check why the Wizard `-Run` three-act sim gave no output for 15 min in the playtester's session (slow or stuck).
    9. **MAP3 docs-pass findings (tech-writer, by code reading):**
       - a win or loss on a `--no-map` run calls `RunSave.delete_save()`, so it would delete a saved map run. Make `--no-map` a debug flag (or only delete the save of the run that owns it), with a test;
       - `--run-room=abc` is still silently ignored, and `--acts=1 --run-room=11` exits 0 silently. Refuse both with exit 2, like the other launch flags.
    10. **D45 = B (director 2026-11-09):** at the start of acts 2 and 3, heal a fraction of max HP: `run.json` `acts` `start_heal` 0.3 (0 turns it off and gives MAP3's behaviour). Include it in `act_summary()` (HP before and after) for ux, with a test for 0 and 0.3. Re-run `-Route first` for both classes and report the change in wins and act times.
    - At the end of sitting A, main runs, and the arena and bot-sim hashes are unchanged or rebaselined with the reason logged (new pool cards fill sim slots, as at BD1-B).
    - **Done 2026-11-09:** gameplay-dev 7625eee..6f57756 (DECISIONS "BD3a sitting A"). Suite 2003 cases, 151 suites (whole suite not re-run after 6f57756's one-test fix; qa re-runs it). Hashes rebaselined (new pool cards): arena 1263206438 / 2593159768 / `-Plan` 1047806691; bot sim 846850403 -> 1440092910. Three-act `-Route first` seed 1: Rogue 7/12 (was 9/12, below the floor; random-bot dilution), Wizard 10/12 unchanged. D45 heal unmeasurable by the bot.
  - **gameplay-dev, sitting B (content and measurement):**
    0. **Carry-over from sitting A:** re-run the Rogue three-act `-Route first` (seed 1, 12 runs) at the end. If it's under 8/12, say whether the random sim bot or the cards cause it, and fix one before handing back (DECISIONS "BD3a sitting A").
    1. Cards: `rogue_cut_corners`, `rogue_knife_drawer`, `rogue_excuse_me`, `rogue_blood_money`.
    2. Relics: Serrated Excuse, Salt in the Wound, Per My Last Email, Chasing Paper, Muscle Memory, Overtime (Unpaid), with tiers as in §9a and sources elite, relic room and merchant.
    3. **Spite Knuckles retheme:** Burn -> Bleed (old: every 4th light hit sets the target Burning; new: Bleeding). Record old and new in the hand-back for the CHANGELOG. Update the tests and bot-plan relic picks that assume it applies Burn, and include it in the rebaseline reason.
    4. Debug decks `rogue-bleed-out` and `rogue-grudge-brawler`.
    5. Bot sim: the plan-aware bot picks Bleed and basic-attack relics for those plans.
    6. **Offer report:** the share of Fire cards in a Fire Rogue's card offers and the share of Burn-dependent relics in its relic offers, before and after (a tools script or a sim line; 1000 seeds).
    7. **D43 = B (director, 2026-11-09; GDD §9): offers lean toward the statuses your deck applies.** In `RewardOffer`, an unowned candidate that applies status S gets weight x (1 + `status_lean` x n_S), capped at `status_lean_max`. n_S is the number of owned cards that apply S (counted per card, the same way `requires.status_sources` reads effects). Cards with no status are unchanged. Starting values in `run.json` `rewards`: `status_lean` 0.25, `status_lean_max` 3.0. The defaults must keep old saves and offers valid; 0 turns it off.
       - The offer report shows, for a Fire Rogue that picks Bleed and prunes Burn, the Fire share and the Bleed share of card offers over the run, with and without the lean.
       - Tune `status_lean` until that bot's Bleed share clearly rises over the run, without its last offers being only Bleed.
       - The arena and bot-sim hashes may move; log the reason.
    - **Done 2026-11-09:** gameplay-dev 4afe5b9..f48e696 (DECISIONS "BD3a sitting B"). Suite 2034 / 152. Relic Burn share 62.5% -> 28.6% (met). Neutral Fire card share 30.0% at lean 0 (met), 38.2% at the shipped 0.25 (fails). Parity and fingerprint met. Rogue three-act floor missed (21/36 pooled), re-scoped to a playtest difficulty check. New `tools
un_offer_report.ps1`.
  - **gameplay-dev, lean measurement (short, before ux):** in `tools/offer_report.gd`, add a "count only cards added after the starter" variant (a `run.json` `rewards` flag, default off so behaviour is unchanged). Report for a neutral Fire Rogue and for the Bleed-picking, Burn-pruning bot: Fire and Bleed shares early/mid/late, plus Bleed cards at the end, for lean 0 / 0.1 / 0.25 x starter counted / not counted, and the "pruned never returns" row at the best setting. No shipped value changes; game-lead writes D46/D47 from the table.
    - **Done 2026-11-09:** a41dfd0 (`status_lean_skip_starter`, report `-SkipStarter`/`-Matrix`). D46 and D47 are in OPEN_ITEMS.
  - **gameplay-dev, D46 default (tiny):** set `rewards.status_lean_skip_starter: true` in `data/run.json`. Check the arena and bot-sim hashes (expected unchanged; rebaseline with a reason if not), run the RewardOffer/RunConfig suites, and run the Rogue three-act `-Route first` seed 1 once for information.
    - **Done 2026-11-09:** 49f3f3e. Hashes unchanged. Neutral Fire share 30.0/30.8/29.8. Rogue three-act seed 1: 9/12 (sitting B 7/12). **Carry-over (gameplay-dev, next touch):** `tools/offer_report.gd` line 63 overwrites the shipped flag from the CLI, so a plain report shows 38%; it should read `run.json` unless a switch is given.
  - **gameplay-dev, D47 = B (director 2026-11-09; GDD §9), after ux hands back:** a card removed from the deck (rest removal, merchant removal, any deck-clean reward) is never offered again this run, in card offers or the merchant's stock. Store the removed ids in RunState and the save (a missing key reads as empty, so old saves stay valid). If the pools run dry, BD2's card-offer fallback applies. Tests: removed at a rest -> never offered; removed at the merchant -> not in stock; save round trip; an old save loads. Fix the carry-over above too (the offer report reads the shipped `run.json` flags unless a switch is given), add the never-again rule to the report, and give the Bleed bot's late Fire share at the shipped settings (expected about 32%). Check the hashes and run the Rogue three-act seed 1 once. Also re-pin `m3b_flow_test` `test_winning_a_combat_room_opens_the_reward_with_offers_and_a_reject`, which has failed since 49f3f3e. Run the full suite at the end.
    - **Done 2026-11-09:** 7b81933..29da9bf (DECISIONS "D47 = B build"). Suite 2069 / 154, all passing. Bleed bot late Fire 39.1% -> 31.6%. Rogue seed 1 8/12.
  - **ux (after sitting A exposes the data):**
    - stack counts on enemies ("Bleed x3");
    - the detonate hit reads at a glance (a burst plus a larger damage number);
    - tag chips and the condition line for the new cards;
    - hover text for the new relics;
    - **Done 2026-11-09:** ux aa02650..cff56aa (DECISIONS "BD3a ux calls"). 24 new cases in `bd3a_ux_test`. Not verified: the real `act_summary` wiring (the captures use made-up summaries), the act screen at 1280x720, the stack label next to elite markers. For qa and the playtester.
    - **from sitting B:** cap the "In slot: A / B / ..." list (for example "+N more") so `offer_fit_test` holds as pools grow, then restore the §9a names "Cutting Corners" (`rogue_cut_corners`) and "The Knife Drawer" (`rogue_knife_drawer`); Excuse Me's preview shows the dash lane but not its 0.9 m Bleed sweep; tag chips for the 4 sitting B cards; hover text for the 6 relics (`rule_text`);
    - the MAP3 playtest carry-overs: the mini-boss gets a named bar and a bigger marker, like the boss (MB1 builds on it); the act screen shows the D45 heal ("You recover N HP. Rests are on the map.") and low HP in red. The shop's 4 px overflow was fixed in MAP3.
  - **qa:**
    - unit tests for stacking, detonate and tick rate;
    - D25 regression (no default stacking);
    - schema checks for the new cards and relics, and both debug decks legal;
    - `CardDamageRule` passes on every new card;
    - the no-card gate holds;
    - parity, fingerprint and offer-share numbers checked against acceptance;
    - the reload soak if Main or the autoloads change.
    - **from sitting B:** review the four qa-owned tests gameplay-dev edited (`f1_movement_test` 8 -> 9 dashes, `m3c_qa_test` " times" unit, `slice6_qa_test` lane yaw, `t_decks_qa_test` `needed_fire` 1 -> 0), the `RelicManager._live_target` fix, and rule on the fingerprint top-source reading (slot level vs card level). Record the Rogue floor miss (21/36) as known and re-scoped, not as a FAIL (DECISIONS "BD3a sitting B").
  - **qa FAIL 2026-11-09** (4477c95, baf31e6, 39ef43a; `docs/reviews/2026-11-09-bd3a-qa.md`; triage in DECISIONS "BD3a qa FAIL triage"). Fix batch, in order:
    1. **ux:** fix the `StatusStackLabel` orphan leak in `EnemyHpBar` (the suite must exit 0 with 0 orphans) and un-skip `bd3a_qa_test`'s orphan probe. Align `cast_preview_6a_test`'s dash branch with the code (`status_id` and `hit_radius`).
    2. **gameplay-dev:**
       - diagnose why `-Run -Plan -NoMap -NoRelics -Deck rogue-bleed-out` wins 0/12, with 9 deaths in rooms 1-2, and why the Rogue three-act pooled score fell to 17/36 (seeds 1/13/25: 8, 6, 3). Fix it if it's a bug or a clear data mistake; report first if it needs a balance change beyond §9a;
       - drop `fire_fine_burn_then` from `physical-rogue`, fix its description and `t_decks_test`, and un-skip qa's probe;
       - run the full suite (exit 0, 0 orphans).
    - **Item 1 done** (a614f76). **Item 2 done** (e4ef264..bf0d44c): the cause was the sim bot's aim bug (DECISIONS "The sim bot's aim bug and the baselines"). Suite 2080 / 156, exit 0, 0 orphans.
    3. **qa:** re-check the blockers and the suite exit. Re-measure BD3a's acceptance with the fixed bot: parity, fingerprint and the top source, the three-act `-Route first` seeds 1/13/25 per class, and the no-card gate. The floors are information only until SIM1. Note the new hashes.
  - **qa re-check FAIL 2026-11-09** (8e8c3bc; `docs/reviews/2026-11-09-bd3a-recheck-qa.md`). One blocker: a614f76's deferred-call ERROR. **ux** builds the label inside the deferred call. **qa** gives a short verdict from one isolated `slice5d_qa_test` run and one full suite run. Everything else passes.
  - **qa PASS 2026-11-09** (4b97a61, on ux e51981e). Suite 2083 / 157, exit 0, 0 orphans. Arena 3172486861. **Carry-over (non-blocking, to MB1 housekeeping):** tidy the `!is_inside_tree()` engine log in `bd3a_ux_test` and `a1_qa_test`.
  - **playtester:** play `rogue-bleed-out` and `rogue-grudge-brawler`, then a normal Fire Rogue run that tries to go physical from the starting deck. **Difficulty check (the sim floor was missed):** is a normal three-act Fire Rogue run clearly harder than at the MAP3 tag? Also note the act-start heal (D45), which the bot can't measure. Questions: does the run offer enough to build it, and do the stacks and the detonate read?
  - **Playtest 2026-11-09** (2034c6e, `docs/playtests/2026-11-09-bd3a-short.md`): no blocker; not harder than MAP3. Triage in DECISIONS "BD3a playtest triage". D48 (more Bleed cards now) and eyes 53 and 54 are for the director. D48 = A (2026-11-11): Bleed content waits for MAP3b. ux carry-overs go to MB1 ux.
  - **Acceptance:**
    - `rogue-bleed-out` and `rogue-grudge-brawler` boss times are within 70-130% of the standard Rogue deck (BUILD_DEPTH §2 parity).
    - Kindling vs Bleed Out fingerprint distance is at least 0.6, and their top damage sources differ.
    - A Fire Rogue's elite and relic-room relics are no more than about 30% Burn-dependent (from 62%).
    - The Fire share of a Fire Rogue's card offers is reported: about 29% for a neutral deck, and clearly lower over the run for a deck that picks Bleed and prunes Burn (D43 = B).
    - No-card gate holds. MAP3's run-sim floor (8/12 three-act wins, first route) holds for the Rogue.
    - Main runs. Hashes are unchanged or rebaselined with a logged reason.
- [x] **SIM1, sim re-calibration (tooling; after BD3a, before MB1). qa + gameplay-dev; no tag.** **Done 2026-11-11:** gameplay-dev d15e691, 85e7d6a, a047b9b; qa FAIL e19ecec/c5202ff, re-check PASS 95aebd7; docs 2531020. Floors in DECISIONS "SIM1 qa FAIL triage and the floors"; baselines in `docs/reviews/2026-11-11-sim1-qa.md`. Why: until a9d56fc the sim bot never turned toward its aim, so every bot-measured balance number was taken with a crippled bot. Fixed, it wins 35/36 Rogue three-act runs with about 30 s bosses (DECISIONS "The sim bot's aim bug and the baselines").
  - **gameplay-dev:**
    - add data-driven "human-like" bot settings (`reaction_delay`, `aim_error_degrees`, maybe a cast hesitation), off by default so the hashes hold;
    - a preset tuned so the Rogue three-act win rate and boss times land near what human reports say (the director: "felt good mostly"; playtester notes);
    - the Wizard checked the same way.
  - **qa:** re-run and re-record every sim baseline (the hashes, `-Run` per class for 1 act, 3 acts and `-NoMap`, routes, `-Relics`, the no-card gate, the BD3a fingerprint), and propose the new floors.
  - **game-lead:** sets the floors in DECISIONS. MB1's acceptance uses the new floor.
  - **Also:** check why headless `--run-room=30` (without `--quit`) didn't exit in tech-writer's BD3a pass; the MAP3 pass recorded exit 0.
  - **Acceptance:** each sim number has one current value with its commit; there's a bot setting whose results are argued against human reports; MB1 can gate on it.
  - **Detailed brief (game-lead, 2026-11-11; DECISIONS "SIM1 targets and method"):**
    - **Human anchors** (the only ones we have): the boss fight near 1 minute was accepted by the director (RESOLVED 39: about 66 s Rogue, "boss length is fine"; RESOLVED 10: "near 1 minute"); the 1-dodge Wizard "seemed fine" (RESOLVED 40); his three-act physical Rogue run "felt good mostly". No human win rate exists.
    - **Provisional target for the human-like preset (Rogue, standard deck):** median boss time 50-80 s (from about 30 s now), three-act `-Route first` win rate about 50-75% (pooled seeds 1/13/25). The win band is a judgment call; the director's eyes-53 run overrides it.
    - **gameplay-dev, sitting 1:**
      1. Data-driven bot settings (`reaction_delay` s, `aim_error_degrees`, optional `cast_hesitation` s), all off by default. Jitter uses the sim's seeded RNG, never global `randf`, so a seed repeats exactly.
      2. With settings off: arena 3172486861 / 916264160 / `-Plan -Seed 1 -Seconds 30` 1317880580 and bot sim 3476063471 unchanged.
      3. A flag (e.g. `-Human <preset>` / `--bot-preset=`) and presets in data (`data/` JSON, not code).
      4. **A sweep table, not one tuned value:** a small grid (about 3 x 3) of `reaction_delay` x `aim_error_degrees`, Rogue, measured on 1-act or boss-room runs (12 runs each); win rate and median boss time per cell. Three-act runs only to confirm the chosen preset (they cost 12-15 min each).
      5. **One preset for both classes:** pick the Rogue cell nearest the target, then run the Wizard on the same preset and report it. No per-class tuning (it would hide the class gap the floors exist to catch).
      6. Find out why headless `--run-room=30` without `--quit` didn't exit in tech-writer's BD3a pass; fix or report.
    - **qa, sitting 2:** re-record every sim baseline (list above) on the fixed bot and on the preset, re-measure the BD3a fingerprint and parity on the preset, propose floors.
    - **game-lead:** sets the floors in DECISIONS; OPEN_ITEMS notes that the director's own runs set the bar.
- [x] **MB1, mini-boss and act identity (after BD3a, before MAP3b; D44 = C, director 2026-11-09). Full loop. Tag `playtest-2026-11-11-MB1`.**
  - **Done 2026-11-11.**
    - design 5ecbbf9;
    - gameplay-dev 5991616..f0fbdc3 (A), a284270..8dae255 (B);
    - ux 1b3fe3a..7897d66;
    - qa PASS e3835d0;
    - playtest 73e844b (no blocker);
    - docs 46ea683.
  - The tuning default (duelist HP 120, Wet floor gaps) is MAP3b's first step, unless eyes item 55 says otherwise. Director: the mini-bosses especially need their own attacks and behaviours, for example one smaller, with less HP than the others, but quicker and hitting harder in a rogue style; plus visible changes per act (GDD §9).
  - **Design note done 2026-11-11: `docs/MAP.md` §11** (DECISIONS "MB1 design note"). It supersedes the sketch below. The brute keeps its role but drops the Guardian-like slam for a three-circle "Wet floor". The duelist's telegraphs stay at the 0.6 s floor.
    - **gameplay-dev sitting A:**
      - a `bosses.json` mini-boss marker: rank `elite`, death beat 1.0 s, never a run win;
      - `run.json` `acts.N.tint`;
      - aoe `count`/`scatter`, with sim threat functions;
      - the brute's scene and data;
      - `rooms.mini_boss` act 1 spawns the brute alone;
      - `--scenario=mini_boss_act1`;
      - tests.
    - **gameplay-dev sitting B:**
      - the `chain` field (validator: depth at most 2, no cycles, no phase weight);
      - the `blink` kind (landing marker for the whole wind-up, clamped to the arena), with sim threat functions;
      - the duelist's scene and data;
      - act 2 room data;
      - `--scenario=mini_boss_act2`;
      - tests.
    - **Before handing to ux,** gameplay-dev runs the SIM1 three-act gate once and reports it, with the room of each human-preset loss.
    - Original sketch, kept for the record:
    - **Act 1, the brute:** big, slow, high HP; a ground slam with a wide telegraph, a charge, and adds summoned at HP thresholds.
    - **Act 2, the rogue-style duelist (the director's example):** small, about half the brute's HP, fast; a dash-strike combo, a short blink behind the player, and a hard-hitting quick slash with a short but readable telegraph.
    - Per-act visuals: a floor and light tint per act (data), a mini-boss name and bar. An act 3 damage bump only if the sim says acts feel flat after D45.
  - **gameplay-dev:** a mini-boss AI built on the existing boss attack framework (`bosses.json` attacks, wind-ups, telegraphs), with attacks and stats as data; `rooms.mini_boss` points at the new mini-bosses; the per-act tint. Probably two sittings (one per mini-boss). Combat feel per CLAUDE.md: telegraphs, hit-stop, knockback.
  - **ux carry-overs from the BD3a playtest:** stack labels overlap each other, the elite marker and the "Bleed detonated" word; the mini-boss bar behind the Act 2 screen says "Act 2" (should be Act 1); the doubled "HP" on the low-HP line; a cue that Open a Vein is better on stacks. Also housekeeping: the `!is_inside_tree()` log in `bd3a_ux_test` and `a1_qa_test`.
  - **ux:** the mini-boss name and bar (building on BD3a's), attack telegraph readability, the act tint checked at 1280x720 and 1024x600.
  - **qa:** each attack's telegraph and damage, the mini-boss scenarios, the 3-act `-Route first` gate (8/12 per class), hashes.
  - **Acceptance:** each mini-boss is clearly different from any normal enemy and from the other (playtester); both classes meet SIM1's three-act floor (the old 8/12 is suspended); scenarios `--scenario=mini_boss_act1` and `mini_boss_act2` exist for the director.
- [x] **MAP3b, rarity and boss relics (after BD3a, before MAP4). Full loop. Tag `playtest-2026-11-12-MAP3b`.**
  - **Done 2026-11-12:**
    - design 093450c..81c8e76;
    - gameplay-dev A 5d5678c..472beb0, B 22a9d8f..3da6356, C 13dcb05..8157c59;
    - ux e596c5a..f59e2c6;
    - qa PASS 7ed9fc0..02ed622;
    - playtest bffaf3a (no blocker);
    - docs adff02a.
  - **Carry-overs to MAP4** (DECISIONS "MAP3b qa PASS" and "MAP3b playtest triage"):
    - gameplay-dev, first step: **the Raider is too easy (director, 2026-11-12: "died super fast"): `max_health` 120 -> 180 (act 2: 198). If the bot's Raider fight still lasts under 20 s, phase 2 `attack_gap` 0.9 -> 0.75. Telegraphs stay at 0.6 s or more. qa re-gates the SIM1 floors.** The eyes-56 default (The Non-Compete Clause's refund 0.5 -> 0.3 s); **D49 = B (director, 2026-11-12): each pruned or rejected card multiplies its type's offer weight by `rewards.prune_reject_factor` 0.8 for the run, floored at `rewards.prune_reject_floor` 0.4. "Type" means the statuses the card applies, the same key as the D43 lean, so cards with no status aren't affected. Report the late Fire and Bleed shares for a Bleed Rogue with `run_offer_report` before and after (was Fire 31.3%, Bleed 11.8%).** Knuckle Sandwich's "60 s" text; the `-RelicCap 1` bot finding (un-skip the qa test); forced `--relic-offer` skipping the boss branch.
    - ux: **the end-of-run and room-cleared "Time" label becomes "Fight time"** (`data/run.json` `ui.stat_time`; it adds up room time only, which mixed up the D50 run-length read; game-lead default, DECISIONS "Applying D50 = B"); stack labels overlapping at 2 enemies; a 4-enemy Bleed scenario to verify the dimming and the Open a Vein glow; golem and pink telegraph contrast on the act 3 sand floor.
    - BD3b: the Wizard's act 1 losses; the plan bot undervaluing rare and legendary Bleed cards; the stun relics' "halved on elites" note. Plan: MAP.md §4.5, BUILD_DEPTH §4. **Added 2026-11-09:** the tier 3 relics, boss-tier relics and rare and legendary cards must cover Bleed and basic attacks as well as Burn (BUILD_DEPTH §9a). **D48 = A (director, 2026-11-11):** no Bleed top-up before SIM1; BD3a closes as it is, and the extra Bleed and physical cards come here as rares and legendaries. Raising the late-offer Bleed share (8.5% at BD3a) is part of this slice's goal.
  - **From MB1 (2026-11-11; DECISIONS "MB1 playtest triage" and "MB1 qa PASS"):**
    - **gameplay-dev's first step, unless the director's eyes item 55 says otherwise:**
      - the duelist's `max_health` 90 -> 120;
      - Wet floor's outer discs land at least 3 m from the player;
      - qa re-gates on the SIM1 floors.
    - **The Open a Vein glow:** gameplay-dev exposes stack counts to the slot view, then ux adds the glow.
    - **ux:**
      - stack labels against a neighbour's damage numbers;
      - slot names clipping at a comma;
      - red chasers on the act 3 floor.
    - **Housekeeping:**
      - co-located solid bodies climb;
      - the O(n^2) stack-label scan;
      - an untyped loop variable in `Scenario.gd`;
      - blink visual constants in code.
  - **First, game-lead, docs only:**
    - **from BD3a's playtest:** a non-Burn heavy-attack relic; a candidate rule where pruning or rejecting a type also shrinks its offers; Bleed share in late offers (8.5%) as a target to raise;
    - a BUILD_DEPTH design pass: about 6 boss-tier relics per class, tier 3 relics, and the rare and legendary card list per pool (**done 2026-11-12: BUILD_DEPTH §12**);
    - decide whether any new effect code is needed;
    - **rare and legendary: retag or new cards?** Default: legendary cards are all new, and rare may retag up to 2 existing cards per pool. Decided and logged in the design pass.
  - **Build:**
    - card `rarity` (common by default) and `cards.rarity_weights` per act;
    - the content (about 5+ rare and 4+ legendary cards per class pool, about 6 boss-tier relics per class, enough tier 1-3 relics for about 22 eligible per class);
    - the mini-boss boss-tier offer (pick 1 of 3, no skip, can't be given up) and the rare (act 1) or legendary (act 2) card offer;
    - `merchant.card_prices` by rarity (proposed 40/65/95 at the 60/90/130 scale, scaled with the 3-act prices, always below the matching relic tier);
    - restore the large chest's `min_tier` 2;
    - the final gold tuning (D41 = B: income first, then prices).
  - **ux:** the gold frame for legendary cards, the rarity on card tiles, and the boss-relic offer screen.
  - **qa:** the price-below-tier test, "exactly 2 boss relics" on every finished 3-act run, and pool sizes.
  - **Acceptance:** the original MAP3 relic targets (MAP.md §4.5): `relic` median 14-17, `safe` 6-8, exactly 2 boss relics, and nobody at the cap in the median run.
  - **Sitting A done 2026-11-12** (5d5678c..472beb0; DECISIONS "MAP3b sitting A triage"). One-act card prices dropped: both run lengths use 55/85/125.
  - **Sittings B and C done 2026-11-12** (22a9d8f..8157c59; DECISIONS "MAP3b sittings B and C triage").
    - Suite 2244; hashes unchanged.
    - SIM1 human 27/36 and 23/36, off 33/36 and 35/36.
    - Relic medians: `relic` 15 and 15, `safe` 6.5 and 6; exactly 2 boss relics.
    - Late Bleed share 11.8%, accepted.
    - Watch: The Non-Compete Clause is strong, Corporate Buyout weak.
    - **ux next.**
  - **Detailed brief (game-lead, 2026-11-12; BUILD_DEPTH §12, DECISIONS "MAP3b design pass").** The design pass is done. All the content is new; no existing card is retagged. New effect code is limited to the §12.2 list. D49 (should pruning or rejecting shrink a type's offers) went to the director with default A, no new rule, so nothing here waits on it. Sittings:
    - **gameplay-dev sitting A, engine and carry-overs:**
      1. The MB1 tuning default, unless eyes 55 says otherwise: the duelist's `max_health` 90 -> 120; Wet floor's outer discs land at least 3 m from the player. Run the SIM1 three-act gate once and report it.
      2. Card `rarity` (`common` by default; `rare`, `legendary`) in `CardSchema`, and `run.json` `cards.rarity_weights` per act (MAP.md §4.5). Each offer slot rolls a rarity, then draws with today's weights, lean and pruning. An empty rarity falls to the next one down. Merchant card stock uses the same roll.
      3. The mini-boss reward (`mini_boss` node):
         - gold;
         - then the boss-relic offer: pick 1 of 3 `boss`-rarity relics, no skip. At the cap, Cancel in the give-up step returns to the offer;
         - then the card offer: rare after act 1, legendary after act 2, with the fall-down rule and normal rejects.
         - The pending boss offer, the cap-Cancel-returns state and the fixed-rarity card offer round-trip in the save, with `from_dict` robustness as in MAP3.
      4. `merchant.card_prices` by rarity, replacing `card_price` (§12.1): three-act common 55, rare 85, legendary 125; one-act 40/65/95. A validator check that every card price is below its relic tier price.
      5. New stats `attack_damage_mult.light` / `.heavy` (`AttackController`) and `dead_card_swap_locked` (`CardSlotController`; `PlanPolicy` must not attempt a refused swap).
      6. Check that cards may use `reduce_cooldown`, and allow it if `CardSchema` refuses.
      7. Restore the large chest's `min_tier` 2 in `data/map.json`.
      8. Expose stack counts to the slot view, for ux's Open a Vein glow.
      8a. Pool-filled decks (random starting slots, the arena Player, the bot sim) take only `common` cards. Presets and `--full-deck` keep everything.
      8b. `stacking.hard_cap` in `data/statuses.json`, 10 for Bleed and Burn.
      8c. Verify, and fix if needed: a relic-applied primed buff is consumed by a card (Sabbatical Fund), and relic-spawned projectiles follow the aim (Tenured Professor).
      9. Housekeeping:
         - co-located solid bodies climb;
         - the O(n^2) stack-label scan;
         - the untyped loop variable in `Scenario.gd`;
         - the blink visual constants move to data.
      10. Tests use fixture cards and relics, so A doesn't wait for B's content. One example card per rarity and one boss relic is enough.
    - **gameplay-dev sitting B, content (data only, plus fixes it finds):**
      - the 17 cards of §12.3;
      - the 15 tier 1-3 relics of §12.4;
      - the 8 boss relics of §12.5.
      Then the §12.6 pool-size checks and the SIM1 three-act gate, reporting the room of each human-preset loss.
    - **gameplay-dev sitting C, tuning (merge into B if B finishes early):**
      - the final gold tuning (D41 = B: income first, then prices) against MAP.md §4.5: `relic` median 14-17, `safe` 6-8, nobody at the cap;
      - the late-offer Bleed share for the Bleed Rogue in act 3;
      - the boss-relic spread report.
    - **ux:**
      - rarity on card tiles and the gold frame for legendaries;
      - the boss-relic offer screen (no Skip tile; it reads as a different tier);
      - the Open a Vein glow;
      - the MB1 nits: stack labels against a neighbour's damage numbers, slot names clipping at a comma, red chasers on the act 3 floor.
      - Check at 1280x720 and 1024x600.
    - **qa:** BUILD_DEPTH §12.6, plus:
      - the price-below-tier test;
      - "exactly 2 boss relics" on every finished three-act run;
      - pool sizes per class;
      - the fall-down rule;
      - Cancel at the cap during a boss offer;
      - save and Continue in the middle of the mini-boss reward;
      - hashes.
    - **Playtester:** fight both mini-bosses and read their rewards; is a boss relic exciting and clearly a different tier? Play one Bleed Rogue run into act 3: does it get enough Bleed?
    - **Acceptance:** MAP.md §4.5's relic targets and exactly 2 boss relics per finished run; SIM1 floors hold; late Bleed share at least 12%; every class sees at least 5 rare, 4 legendary and 6 boss relics; no rare or legendary card in any starting or pool-filled deck. Hashes: unchanged after A (the fixture content lives in tests) and after B (pool fill is common only). Any move is a finding, explained before re-baselining.
- [x] **MAP4, events — Done 2026-11-13, tag `playtest-2026-11-13-MAP4`** (gameplay-dev A-D 6cd1c44..33eff21; ux 6bc84d9..000d63b; qa PASS 35f19c2..d57b750; playtest c85b692; docs cfdb23f..2d54372). (after MAP3, before 3d; D33 = B; widened by the director 2026-11-04). Full loop. Plan: BUILD_DEPTH §4.7, `docs/MAP.md` §2.
  - **Events:** an `event` ("?") node with data-driven events (`data/events/*.json`; closed outcome list; costs shown plainly; placeholder text). The curse room, buff room and altar (sacrifice) are event kinds.
  - **Curse cards (D38 = A, director 2026-11-04):** card `curse` flag; event outcome `curse_card` shuffles one into a slot; curse cards don't count toward slot minimums, never appear in offers, and are removable at rest, the merchant or by events. Tests: deck rules ignore curses, the swap skips past them. **Build for endless mode (GDD §9a, director 2026-11-12):** don't assume curses are rare or one-off. Many can stack in one deck, and cleanse sources are counted and can be limited per run (data values).
  - **Relic rules:** `sacrifice_cost` relics; the dig relic and the rest **Dig** action, which replaces both heal and removal at that rest (D37 = A, director 2026-11-04).
  - **Content:** about 6 event-only relics, 2-3 curse cards, about 3 sacrifice relics; optional `mini_boss` nodes inside acts at low weight.
  - **Size:** probably two sittings. Split at MAP3's close; this pushes 3d later.
  - Brief detailed at MAP3's close.
  - **Run length is settled (D50 = B, director 2026-11-12):** about 15-20 min of real time, decisions included (GDD §9). His ~7 min of fight time is already about 15 min real time, so MAP4 adds no length pass; the challenge part of B is the Raider carry-over and eyes 55. Events add some decision time, which is fine inside the range.
  - **Detailed brief (game-lead, 2026-11-13). Tag: `safe to chain`.** The director has played MAP3b and MB1; the Raider change and the eyes-56 refund are his answers or expiring defaults, and nothing here tunes a slice he hasn't played. Design: BUILD_DEPTH §13 (written after sitting A's brief). **Size: about five gameplay-dev sittings, not two.** Each one is one agent session of under about 150 tool calls. Order: A -> B1 -> B2 -> C -> D -> ux -> qa -> playtest -> docs. One tag at the end, `playtest-YYYY-MM-DD-MAP4`.
    - **Sitting A done 2026-11-13** (6cd1c44..b2ae51b; DECISIONS "MAP4 sitting A triage"). Raider 180 HP and phase 2 gap 0.75; Non-Compete 0.3 s; D49 = B in. Suite 2281, 0 skipped; hashes unchanged; SIM1 human Rogue 25/36, Wizard 26/36, off 35/36, 35/36. 
    - **Sitting B1 done 2026-11-13** (6c49bd0..7fecaae; DECISIONS "MAP4 sitting B1 triage"). `src/events/` (EventSchema, EventDatabase, EventEngine), the `event` node at weight 0 replacing curse/buff rooms, six outcomes, save at the event screen and its relic offer, bot policy, `--event=<id>`. Suite 2334; hashes unchanged. Tripwire tests to flip in D are listed in the B1 hand-back (DECISIONS). 
    - **Sitting B2 done 2026-11-13** (866ac63..fc444cd; DECISIONS "MAP4 sitting B2 triage"). The eyes-57 reject change (late Bleed 12.5%, Fire 22.8%, Burn 10.0%); `start_fight`, `chance`, `stat_mod`, `merchant_discount`, `sacrifice_relic`, `owns_relic`, `sacrificed_plus_one`, `sacrifice_cost` relics from every source; saves and bot. Suite 2374; hashes unchanged; SIM1 human 24/36 and 25/36, off 36/36 and 36/36. 
    - **Sitting C done 2026-11-13** (5b85aad..eeae97c; DECISIONS "MAP4 sitting C triage"). Card `curse` flag, exclusions, deck rules, `gain_curse`/`remove_curse`/`remove_card`/`has_curse`, the cleanse counter and cap, bot handling, the Micromanager test, the Dig (`rest_dig`). Suite 2413; hashes and SIM1 unchanged. 
    - **Sitting D done 2026-11-13** (fa94a97..33eff21; DECISIONS "MAP4 sitting D triage"). 8 events, 3 curses, 6 event-only and 4 sacrifice relics; events on in the three-act run only (`multi_act.types` event 28, relic_room 18). Event visits median 2-3 per route; relic medians `relic` 14/14.5, `safe` 5/5.5 (target relaxed to 5-8), 2 boss relics, max 18 held; no curse in any offer. SIM1 human 21/36 and 20/36, off 36/36 and 35/36. Hashes unchanged. Suite 2425 (one test fixed after the last full run; qa re-runs).
    - **ux done 2026-11-13** (6bc84d9..6f8f516, follow-up 6f8f516..000d63b; DECISIONS "MAP4 ux triage"). Event screen colours and glyphs, "?" bubble icon, curse looks, sacrifice tiles and give-up step (keyboard wiring fixed), Dig, discount, pause run-mods list, "Fight time", enemy telegraph contrast, scenarios `map4ux_bleed4` and `map4ux_sand_telegraphs`. Full suite not yet run (killed for low memory).
    - **qa PASS 2026-11-13** (35f19c2..d57b750, `docs/reviews/2026-11-13-map4-qa.md`; DECISIONS "MAP4 qa PASS"). Suite 2478, hashes unchanged, SIM1 human 21/36 and 20/36, off 36/36 and 35/36. A forced-choice sweep takes every event choice to its end with saves. 
    - **Playtest 2026-11-13** (c85b692, `docs/playtests/2026-11-13-map4.md`): smoke check PASS, no blocker; triage in DECISIONS "MAP4 playtest triage".
    - **Carry-overs, next ux pass (with DF1 if it has room, else 3d's ux):** a "Shift + key swaps past it" hint on a cursed slot; event lines and removal lists describe a curse ("Gain a random curse" says what curses do); the Internal Audit's text says the discount needs a merchant ahead; drop the repeated "Give up N relics" sentence from sacrifice relic rule text and tiles (keep the cost line); "Bleed detonated" shown once per cast, or staggered; the give-up step's highlight starts on the first relic.
    - **Carry-overs, DF1's gameplay-dev sitting (tooling, from the docs pass):** add `--run-curses` and `--run-discount` to `RunSave.DEBUG_FLAG_PREFIXES` (today a launch with only those flags can read, write or delete the real save). `run_wave_sim.ps1 -BossLog` crashes at `tools/wave_sim.gd:1512` (`volley` key); `--run-room=N` with `--event=` opens a combat room; `--merchant` with `--run-gold`/`--run-discount` opens the map. **The curse swap penalty 1 s -> 2 s (curses only) after the director's eyes-58 play, unless he says leave.**
    - **Carry-overs to DF1's sitting (housekeeping, game-lead 2026-11-13):** a map-generator failure at an act change must not end the run as a win (today: loud error, then a win); raise the three-act `max_attempts` or trim the event weight so the act 3 worst case (751 of 1000 over seeds 1001-4000) has headroom, then re-sweep. Curse casts don't fire `card_cast` (today Mandatory Training satisfies Peer Review and triggers Faculty Meeting, The Ivory Tower and The Non-Compete Clause); primed buffs are still used up. Flip qa's tripwire test.
    - **gameplay-dev sitting A, carry-overs (no event code):**
      1. **The Raider (director, 2026-11-12: "died super fast"):** `max_health` 120 -> 180 (act 2: 198). Measure the bot's Raider fight time; if it's still under 20 s, phase 2 `attack_gap` 0.9 -> 0.75. Telegraphs stay at 0.6 s or more.
      2. **Eyes-56 default:** The Non-Compete Clause's cooldown refund 0.5 -> 0.3 s. (If the director answers "56 leave" before A starts, skip this.)
      3. **D49 = B (director, 2026-11-12):** each pruned or rejected card multiplies its type's offer weight by `rewards.prune_reject_factor` 0.8 for the run, floored at `rewards.prune_reject_floor` 0.4 (both in `data/run.json`). "Type" is the statuses the card applies, the same key as the D43 lean, so cards that apply no status aren't affected. The multipliers live in RunState and round-trip in the save. Report the late Fire and Bleed shares for a Bleed Rogue with `run_offer_report`, before and after (was Fire 31.3%, Bleed 11.8%).
      4. Knuckle Sandwich's "60 s" rule text.
      5. The `-RelicCap 1` bot finding; un-skip the qa test that waits on it.
      6. A forced `--relic-offer` must not skip the boss-relic branch.
      7. Run the SIM1 three-act gate and report it with the hashes. The Raider change will move the human-bot win rate and probably the hashes: list each move and why, for qa to re-baseline. DF1 does the overall difficulty bump later, so don't tune anything else to compensate.
    - **Sittings B1-D implement BUILD_DEPTH §13** (rules in §13.1, outcomes §13.2, code by sitting §13.6, checks §13.7). Read §13 first; it decides the details this list doesn't repeat. **Hashes and SIM1 must not move in B1, B2 or C:** the `event` weight stays 0 and tests use fixture events, curses and relics.
    - **gameplay-dev sitting B1, the event engine:**
      1. The `event` node type (rooms 3-9, `no_repeat`, a non-fight, weight 0). Remove the `curse_room` and `buff_room` node types from `data/map.json`, `MapConfig` and the map UI lists; keep them as relic source ids.
      2. `data/events/*.json`, a loader and an `EventSchema` validator. It checks 2-3 choices, at least one with no `requires`, outcomes from the closed set, and params.
      3. The seeded draw (acts filter, weights, no repeat until exhausted), stored in RunState.
      4. Requirements: `gold_at_least` only in B1 (the rest come in B2 and C).
      5. Outcomes `lose_hp`, `lose_max_hp`, `heal`, `gain_gold`, `lose_gold`, `gain_relic` (tier modes `act`, `next_act` and fixed; the reserved event-only slot; skip; cap 20), with the §13.1 safety floors.
      6. The generated cost lines (format strings in `data/run.json`).
      7. A working event screen on the existing `RunPromptScreen` and `RunOptionCard` (ux restyles it later).
      8. Save and resume: the drawn event and a pending relic offer.
      9. The `RouteBot` event policy (§13.1). The `-- --event=<id>` flag.
    - **gameplay-dev sitting B2, first step (director, 2026-11-13, eyes 57; GDD §9 D49):** a reject discounts only the offered cards whose id isn't in the deck at the time of the reject. Owned cards in a rejected offer keep their weight. Prunes are unchanged. Update the D49 tests and `tools/offer_report.gd`, and report the late Bleed, Fire and Burn shares for a Bleed Rogue again (after A: 12.2%, 22.8%, 9.9%).
    - **gameplay-dev sitting B2, the rest of the outcomes:** `start_fight` (elite; outcomes after it apply only after the win; an event fight gives only the event's rewards), `chance`, `stat_mod` (run modifiers in RunState, applied each room like a relic's), `merchant_discount`, `sacrifice_relic` with the `owns_relic` requirement and the `sacrificed_plus_one` tier, and `sacrifice_cost` relics from every source (§13.5: left out of offers while you can't pay, multi-give-up with one confirm, the merchant). Every new pending state round-trips in the save.
    - **gameplay-dev sitting C, curses and the Dig:** the card `curse` flag (`CardSchema` allows empty effects only on a curse); curses excluded from reward offers, mini-boss offers, merchant stock, pool-filled decks and random starting slots; deck rules ignore curses and `can_remove` always allows them; `gain_curse`, `remove_curse`, `has_curse`, `remove_card`; the cleanse counter on all removal paths and `curses.max_cleanses` (-1); `PlanPolicy` swaps a curse away, or casts it when swaps are locked; a test that The Micromanager plus a curse keeps the slot cycling; the rest's **Dig** action for the dig relic (D37 = A).
    - **gameplay-dev sitting D, content and tuning (data only, plus fixes it finds):** the 8 events (§13.3), 3 curses (§13.4), 6 event-only and 4 sacrifice relics (§13.5). Then set the `event` weight to 12 and tune it to §13.7: median 2-4 event visits per three-act run on each route; relic medians `relic` 14-17 and `safe` 6-8; exactly 2 boss relics; SIM1 floors. Report the hash moves with reasons.
    - **ux (after D; one session, or stop with `Remaining:`):**
      - the event screen: flavour text, choices with costs in one colour and gains in another, greyed choices with their reason, a `chance` shown as a percentage;
      - the "?" map icon and legend entry;
      - curse cards: a clear look in the slot widget and in the deck, removal and merchant lists;
      - a relic's sacrifice cost on offer and merchant tiles, and the multi-give-up flow;
      - the Dig option at rest; the merchant discount; run modifiers from events listed where the player can check them (for example the pause screen);
      - MAP3b carry-overs: the end-of-run and room-cleared "Time" label becomes "Fight time" (`ui.stat_time`); stack labels overlapping at 2 enemies; a 4-enemy Bleed scenario to check the dimming and the Open a Vein glow; golem and pink telegraph contrast on the act 3 sand floor.
      - Check at 1280x720 and 1024x600.
    - **qa:** BUILD_DEPTH §13.7, plus: the seed sweep with no soft-lock and no curse in any offer; every requirement greys correctly; the safety floors; save and Continue at every event step; Cancel during a multi-give-up loses nothing; sacrifice relics absent when you can't pay; the cleanse counter on all paths; the Micromanager curse test; the README commands; hashes.
    - **Playtester:** one run per class that visits at least 3 events. Are the trade-offs clear before you click? Did any choice feel like a trap you couldn't have read? Does a curse feel like a real cost, and is swapping past it clear? Was the Raider an act-ending fight this time?
    - **Acceptance:** BUILD_DEPTH §13.7; SIM1 floors as re-gated after A; the bot's Raider fight time reported, not gated (amended after A, DECISIONS "MAP4 sitting A triage"); late Bleed share reported (not gated); the D49 = B before-and-after shares reported.

- [x] **TL1, playtester movement tool. Done 2026-11-20, with TL2** (build 77e3c9d, TL1-1 fix e93ffa3; qa PASS ad617bf and d2218fb; docs pass 2c559b1..9e067f5; no tag, tooling only). Original header: **TL1, playtester movement tool (gameplay-dev; one short sitting; before the Milestone 3 playtest). `safe to chain`.** `--press` can hold a movement action for N seconds and aim at the nearest enemy, so the playtester can play a fight instead of standing still. Tests and a README line. The milestone playtest needs full three-act runs per class, and today the playtester can only capture a player who stands still (BD3b playtest; DECISIONS "BD3b playtest triage").
  - **Built 2026-11-20:** gameplay-dev 77e3c9d. `--press` gains `<t>:<action>:<hold>` and `aim_nearest`/`aim_off`; it is now a debug flag (it could touch the save before); 6 new cases in `tl1_press_test.gd`; Rogue and Wizard scripted fights ran and hit enemies. Hashes can't move (code runs only with `--press`). DECISIONS "TL1 calls". Next: qa (short review), then the docs line goes to the Milestone 3 close docs pass.
  - **qa PASS 2026-11-20** (ad617bf; `docs/reviews/2026-11-20-tl1-qa.md`), full suite 2802 / 203 green. Non-blocking TL1-1: held actions are not released when Main is swapped. Its red test is committed in `tl1_qa_test.gd`, and the fix is first in TL2's sitting. qa: TL1 alone can't drive a three-act run, so TL2 was added. TL1 closes with TL2 (DECISIONS "TL1 qa triage").
- [x] **TL2, watch-the-bot mode. Done 2026-11-20** (build dd13031..0e5875e; qa PASS d2218fb; no separate smoke check, DECISIONS "TL2 qa triage"; docs pass 2c559b1..9e067f5; no tag). Original header: **TL2, watch-the-bot mode for the milestone playtest (gameplay-dev; one sitting; before the Milestone 3 playtest). `safe to chain`.**
  1. **First, its own commit:** fix TL1-1. `ScriptedInput._exit_tree` releases every pending hold. Then `tests/unit/tl1_qa_test.gd` passes.
  2. **Goal:** the playtester can watch, and capture, a full three-act run per class without hand input.
  3. **Preferred approach** (DECISIONS "TL1 qa triage"): the wave sim's `-Run` bot, run windowed (not `--headless`), with the human-like bot preset available and screenshots auto-saved at key moments:
     - each map screen or route choice;
     - each reward, relic, shop and event choice;
     - a crowded fight (most enemies alive in a room);
     - each boss;
     - the end screen.
     Save them to a folder named on the command line. If the sim bypasses the real map, reward or event screens, say so: the screens must be the real UI if that's cheap. Otherwise, capture the room and log what the player would have seen (its choices and the deck at each step).
  4. **Also wanted:** a text log the playtester can quote: route, offers, picks, deck at each act end, fight times, HP, and the result.
  5. **Acceptance:**
     - one full three-act windowed run per class completes;
     - the screenshots exist and show the moments above;
     - the four hashes and SIM1 are unchanged, because the headless path is untouched (state how you checked);
     - tests for any new parsing;
     - the exact commands go in the hand-back, for README.
  6. **If it's clearly bigger than one sitting,** commit at a clean point with a `Remaining:` list.
  7. **Then:** qa (short) -> playtester smoke check of the mode -> one tech-writer docs pass for TL1 and TL2 -> close.
  - **Built 2026-11-20:** gameplay-dev e93ffa3 (TL1-1 fix), dd13031..0e5875e (TL2; 3e1c3b6 and 0e5875e share a message, a double commit).
    - `-Shots <dir>` runs the `-Run` bot windowed and saves real-UI shots and a `log.txt`.
    - Three-act runs: Rogue seed 3 won 30/30 (83 files); Wizard seed 3 lost at room 29 (78 files).
    - Arena hash unchanged. The first map pick of act 1 is logged only.
    - DECISIONS "TL2 calls". Next: qa.
  - **qa PASS 2026-11-20** (d2218fb; `docs/reviews/2026-11-20-tl2-qa.md`). Suite 2813, 0 failures. Hashes 916264160 / 1317880580 / 3476063471 unchanged; SIM1 human 19/36 and 20/36 unchanged. `/shots/` is now gitignored. Four non-blocking log nits (DECISIONS "TL2 qa triage"). No separate smoke check (same entry). Next: one tech-writer docs pass for TL1 and TL2, then close.
- [x] **Milestone 3 close. Done 2026-11-20** (milestone playtest c50c360; docs pass c4f14dc..e21a259; fresh-session review by game-lead, DECISIONS "Milestone 3 review"). Original header: **Milestone 3 close (after BD3b and TL1).** The tech-writer pass for this close also does the ARCHITECTURE trim (540 lines, target about 400) that BD3b's pass left. playtester runs the milestone playtest (playtester.md "Milestone playtest"): a full three-act run per class, judged against the three pillars. No earlier milestone report exists, so this one is the baseline. Then game-lead reviews the report and the screenshots itself, in a fresh session, before writing the Milestone 4 brief.
  - **Milestone playtest 2026-11-20, no blocker** (c50c360; `docs/playtests/2026-11-20-milestone-3.md`, 16 shots in `docs/playtests/img/milestone-3/`). 9 windowed watch runs: 2 wins (Rogue and Wizard seed 1, preset off), the human Wizard died by room 9 in 3 of 3 seeds. The fresh-session review turns its findings and director questions into proposals and OPEN_ITEMS. Close docs pass done (c4f14dc..e21a259). Next: the fresh-session review, then the Milestone 4 brief. The milestone is marked done after the review.
  - **Review 2026-11-20 (fresh session):** the act-3 deaths came from watch mode at `-Scale 4` (headless SIM1 wins 31-35/36 off), so they aren't a balance finding. The max HP drops were the Complacency Trap event. Director questions became D55 (HP growth), eyes 62 (time a run) and eyes 63 (gold). Map auto-advance is game-lead's call (UX1b). The Milestone 4 order is below.

## DF1, difficulty bump (D51 = C, director 2026-11-12; after MAP4, before 3d)
- [x] **DF1. Full loop. Tag `playtest-2026-11-17-DF1`. Done 2026-11-17** (qa PASS 4026720; playtest 8f0d595, no blocker; docs pass 6cdbfd3; DECISIONS "DF1 close"). Goal (GDD §9a): a modest bump toward the hard campaign, from a high bot win rate to about 40-50%. Final calibration comes with between-run upgrades in Milestone 4. **Split into two gameplay-dev sittings (game-lead, 2026-11-16; DECISIONS "DF1 brief"):** the MAP4 carry-overs are code and don't fit the "one sitting, no new code" line. A takes them, and B is the director's data-only bump. Order: A -> B -> ux -> qa -> playtest -> docs. One tag at the end.
  - **Detailed brief (game-lead, 2026-11-16).**
  - **Sitting A done 2026-11-16** (9c69a58..5da7427; DECISIONS "DF1 sitting A triage"). Hashes and SIM1 unchanged; `max_attempts` 1000 -> 2000 (act 3 worst 751); suite 2479 (+1 since).
  - **Sitting B done 2026-11-17** (57b0a83..e3e1ac1; DECISIONS "DF1 sitting B triage"). `data/run.json` acts damage 1.0/1.0/1.0 -> 1.0/1.05/1.1 (hp untouched). SIM1 human Rogue 21 -> 18/36, Wizard 20 -> 16/36; off 34/36, 34/36. Held floors pass. Hashes unchanged (act 1 untouched). Full suite not run: qa runs it.
  - **ux done 2026-11-17** (1fb09b3..6b12a6d; DECISIONS "DF1 ux triage"). All six items, plus `tests/unit/df1_ux_test.gd` (7 tests).
  - **Carry-overs to 3d's first gameplay-dev sitting (game-lead, DF1 close):** the curse swap penalty 1 s -> 2 s (eyes 58 expired with this default), with a SIM1 re-check against the MAP.md §11.4 floors and ceiling. Also, as tooling: a flag that puts a curse first in a slot, and `--run-auto-choose` reaching the sacrifice give-up step (the playtester couldn't capture 4 of the 6 DF1 ux fixes); a test of Try again after `run_lost`; check the Wizard three-act sim's "HP at each room end" 22.0 against its header's max 20.0; and the `-BossLog` "unknown" label on mini-boss hits.
  - **qa PASS 2026-11-17** after a FAIL with 3 blockers (DECISIONS "DF1 qa FAIL triage"; fixes a66b470, d67276f, f9f5c58; re-check 4026720). Suite 2490, 0 failures; hashes unchanged; soak OK. New SIM1 floors (12 / 10 / 31 / 30) and ceiling (21 / 20) are in MAP.md §11.4.
  - **gameplay-dev sitting A, MAP4 carry-overs. `safe to chain`** (fixes and tooling; no feel or balance change):
    1. Add `--run-curses` and `--run-discount` to `RunSave.DEBUG_FLAG_PREFIXES`. Test: a launch with only those flags never reads, writes or deletes the real save.
    2. A map-generator failure at an act change must not end the run as a win (today: loud error, then a win). Make it a clean failure with no win screen and no save corruption (the simplest honest outcome; log your choice). Flip or extend qa's act-change failure test.
    3. Map headroom: **raise the three-act `max_attempts`** (`data/map.json`, or a per-act override if that's how the three-act config works) so the act 3 worst case (751 of 1000 over seeds 1001-4000) has at least 2x headroom. **Don't trim the event weight:** that reopens MAP4's §13.7 targets and moves the hashes. Re-sweep seeds 1001-4000 and report the worst attempts per act.
    4. Curse casts must not fire `card_cast` (today Mandatory Training satisfies Peer Review and triggers Faculty Meeting, The Ivory Tower and The Non-Compete Clause). Primed buffs still get used up, as today. Flip qa's tripwire test.
    5. Tooling: `run_wave_sim.ps1 -BossLog` crash at `tools/wave_sim.gd:1512` (the `volley` key); `--run-room=N` with `--event=<id>` opens a combat room instead of the event; `--merchant` with `--run-gold`/`--run-discount` opens the map instead of the merchant. Verify each by running the command.
    6. **End with a re-baseline:** full suite, the four hashes, and the SIM1 three-act gate (`-Run -Route first`, pooled seeds 1, 13, 25, both bots, both classes). Item 4 can move the bot's numbers and hashes: list each move and why. B tunes against these numbers, not MAP4's.
    - Not in A: the curse swap penalty, any enemy or player number.
  - **gameplay-dev sitting B, the bump. `safe to chain`** (D51 = C is the director's own ask; data only, no new code; no player, card or relic changes; telegraph times untouched):
    - **Target:** SIM1 human bot, three acts, `-Route first`, pooled 36 runs: **14-18/36 for both classes** (about 40-50%; 36 runs carry about +-3 of noise, so land near the middle). Use the post-A numbers as the "before" (MAP4 close: Rogue 21/36, Wizard 20/36).
    - **Knob order** (stop at the first that lands the band): (1) per-act `damage` in `data/run.json` `acts` (1.0 in every act today); (2) per-act `hp`; (3) base `max_health`/damage in `data/enemies.json` and `data/bosses.json`, only for an outlier the room report points at. Change one knob family per round.
    - **At most 4 SIM1 rounds.** If the band isn't reached after 4, stop and report the closest setting with numbers; game-lead decides.
    - **Watch where losses fall:** report losses by room before and after. Today they cluster in rooms 13-15 (act 2's start and the Raider). Don't let one spot become the whole difficulty: if more than half of the losses land in one 3-room window, prefer a later-act lever.
    - **Floors re-gated (game-lead, DECISIONS "DF1 brief"):** the human-bot floors (Rogue at least 21/36, Wizard at least 9/36) are retired for DF1, because the director's target is below them. Hold: no-card clears at most 25% on the off bot; boss-room parity 70-130% on both bots; fingerprint at least 0.6 with relics on the off bot. Report the off-bot win rates (guards Rogue at least 32/36, Wizard at least 25/36) without gating them; qa sets new floors from B's numbers.
    - **Report:** every old -> new value for the changelog; SIM1 before/after for both bots and classes; losses by room; hashes (expected to move; say why).
    - **The curse swap penalty 1 s -> 2 s is `needs your play first`** (eyes 58). If the director answers before B starts, B does it ("58 leave" = skip) before its first SIM1 round. If not, it goes to 3d's first gameplay-dev sitting with a SIM1 re-check, since the bot swaps past curses.
  - **ux (after B; one short session, or stop with `Remaining:`). `safe to chain`** (readability, MAP4 playtest carry-overs): a "Shift + key swaps past it" hint on a cursed slot; event lines and removal lists say what a curse does ("Gain a random curse" explains it); the Internal Audit's text says the discount needs a merchant ahead; drop the repeated "Give up N relics" sentence from sacrifice relic rule text and tiles (keep the cost line); "Bleed detonated" once per cast, or staggered; the give-up step's highlight starts on the first relic. Check at 1280x720 and 1024x600.
  - **qa:** A's fixes each with a test (debug-flag save guard, act-change failure, `card_cast` on curses, the three tooling commands run); the map re-sweep; B's SIM1 band re-run independently, plus new floors; the held floors; hashes re-baselined; README commands; CHANGELOG entry.
  - **Playtester:** one three-act run per class. Does it feel harder in a fair way (deaths you can read), or just spongier? Where did you nearly die? Is act 2's opening a wall? Smoke check.
  - **Acceptance:** A's six items; SIM1 human 14-18/36 for both classes; held floors met; old -> new values listed. The director's own run is the real check.

## Modes and difficulty (director 2026-11-12, GDD §9a; unscheduled, after Milestone 4's meta layer)
- [ ] **MD0, design pass (game-lead, docs only).** META0 (`docs/META.md` §5, §6) owns the account layer's mechanism, the player level and the account save; MD0 scales from them and doesn't redo them. The tier ladder and per-tier multipliers (unlocks are set: start on Normal, next tier after clearing the highest unlocked one, never lower), the player-level scaling and the global power layer (with §8), endless rules (per-act growth, shuffled bosses every 10th stage, curse arrival and limited cleanses, rewards, the ~110 wall), and the account save for unlocks. Brings the GDD §14 item 14 questions to the director.
- [ ] **MD1, difficulty tiers and the hard campaign** (the tries targets in §9a). Needs between-run upgrades to measure.
- [ ] **MD2, endless mode** (unlocks after the first final-boss clear). Needs MAP4's curses, an account save and MD1.

## Milestone 4 — Second class/element, subclasses, passive tree prototype, balance sim

### What the Milestone 3 review changed (game-lead, 2026-11-20; DECISIONS "Milestone 3 review")
- **Three slices go first, ahead of BAL1:** two readability sittings (UX1a, UX1b) and a build-aware bot (SIM2a). Before the review the plan opened with BAL1 and BD3c, which both wait on the director's play.
- **SIM2's "formulated" profile is pulled forward** as SIM2a. Pillar 1 got no verdict because the bot drafts at random, and BAL1 needs a real measure of act 3, deck bloat and leftover gold.
- **Watch-mode fidelity:** watch runs at `-Scale 4` aren't evidence of difficulty. The next milestone playtest judges difficulty at `-Scale 1-2` or from headless SIM.
- **Carried into the next milestone playtest:** the hand-scripted captures of `--deck=wizard-thesis`, `--deck=wizard-ward-battlemage` and the loadout screen, 1366x768, and a run with a build-aware bot.

### Run order
UX1a -> UX1b -> HP1 -> SIM2a (all `safe to chain`) -> TL3 (`safe to chain`, while the director plays BD3b) -> TL4 and UX1c (optional, `safe to chain`, while he plays M4a) -> UX1d (director's M4b note, `safe to chain`) -> BAL1 (unblocked: the director played M4b on 2026-11-24; BD3c dropped, D56 = A) -> MER1 (room-9 merchant and money, director 2026-11-29, `safe to chain`) -> UX1e (room-9 merchant readability, `safe to chain`) -> TL5 (run-mode scripted input and capture presets, `safe to chain`) -> META0, the meta design pass (`docs/META.md`, proposed 2026-11-30; D58-D60 to the director) -> META1 (`safe to chain`) -> TL6 (tools) -> META1b (elite severance, `safe to chain`) -> META2a (tree format, caps, choice groups, `safe to chain`) -> META2b (Rogue tree data) -> META3 (HQ screen) -> META3c (HQ polish) -> META4 (Wizard and Fire trees, HQ buy feedback; done) -> META5 (Company Benefits; done) -> META6 (account sims; done) -> UX2 (HQ readability; done) -> the subclass design pass (BUILD_DEPTH §15, done; D61/D62 to the director) -> TL7 (`--run-seed` seeds the hand) -> SC1a -> UX3 (the director's 2026-12-07 playtest bugs) -> SC1b -> SC1c (the subclass engine, no content) -> STAT0 (game-lead design pass: stats, gear, combat gaps; D63 = A, 2026-12-09; written as `docs/STATS.md`, D65-D68 to the director) -> SC2-SC4 (content; D61 = as proposed and D62 = C, 2026-12-07; SC3's Assassin waits on STAT0's approval, D64 = A) -> MD1 (after STAT0's approval too: gear adds power) (difficulty; the director's 2026-12-07 win is an input) -> Water and Elementalist, SIM2.

- [x] **UX1a, combat HUD readability. Done 2026-11-20** (ux 1abef8c; qa PASS e732d2e; playtest b06a637, no blocker; docs pass d7dc951; no tag, display only). Eyes 62-64 expired at this close, defaults kept. Original header: **UX1a, combat HUD readability (ux-designer, one sitting, well under 150 calls). `safe to chain`** (it changes no feel or balance; display only).
  - **Goal:** a crowded fight reads at a glance. The evidence is the shots `rogue-s3-crowded-fight.png`, `rogue-s3-act2-miniboss.png`, `rogue-s1off-final-boss.png` and `wizard-s1off-final-boss-half-hp.png`, plus STATE Known issues "Next ux polish".
  - **Acceptance:**
    1. Relic procs show no floating name label in the play field. The proc shows on the relic's badge in the badge row instead (a pulse, plus the existing `xN`).
    2. The badge's `xN` stack counter doesn't cover the badge letters.
    3. Relic badges are legible in combat at 1152x648, and still fit 20 relics (the cap).
    4. ~~The status marks over enemies (today `[8]`, `<7>`, `<1>`) say which status they are~~ Corrected 2026-11-20: `[n]` and `<n>` are armor-reduced and resisted damage numbers, not statuses. They say what they are without a legend (built as `[Arm n]` and `<Res n>`), and don't overlap. Status pips were already shape-coded.
    5. "Swap: free" is hidden on ready cards and while swaps are locked. The curse swap line is hidden while swaps are locked.
    6. Kindling and Hot Head get a non-colour Fire mark.
  - **Checks:** captures at 1152x648, 1280x720 and 1366x768 of a crowded fight and of a boss with 2 statuses on it. Touched UI tests green, and the four state hashes unchanged (display only).
  - **Files likely touched:** the HUD relic badge row, the floating-text/Juice popups for relic procs, the enemy status label, card slot widgets, and string keys in `data/`.
  - **GDD:** §11 (presentation), and the readability rule in CLAUDE.md "Game feel".
  - **Built 2026-11-20:** ux-designer 1abef8c. All 6 items done, display only; hashes unchanged; touched UI tests green. Remaining: a capture of the `xN` strip during a burst. DECISIONS "UX1a calls". Next: qa.
  - **qa PASS 2026-11-20** (e732d2e; `docs/reviews/2026-11-20-ux1a-qa.md`). Suite 2819, 0 failures; hashes unchanged. qa captured the `xN` strip in a real run (x6, x13), and it reads cleanly. Non-blocking, to UX1b: `[Arm]`/`<Res>` overprint in the first frame after a hit, and a boss banner over a number. Next: a playtester smoke check.
  - **Playtest 2026-11-20, no blocker** (b06a637; `docs/playtests/2026-11-20-ux1a.md`). The smoke check passes. Cleaner field, readable badges, the Arm/Res words read. Confirmed: the boss banner overlaps a number (already in UX1b). "Which relic fired" -> eyes 65. Red enemy triangle and crowd digits -> UX1b. Next: docs pass, close.
- [x] **UX1b, run-screen readability. Done 2026-11-20** (ux f7d895e..57660d4 over three sittings; qa FAIL b7b102c, then PASS 6386562; playtest 2ae2d92, no blocker; docs pass 4633c02; no tag, display only). Eyes 65 expired at this close, default kept; eyes 67 added. Original header: **UX1b, run-screen readability (ux-designer, one sitting; no gameplay-dev hook needed). `safe to chain`**.
  - **Brief (game-lead, 2026-11-20):**
    - The map pick is already UI-side. `MapScreen._on_node_pressed` calls `RunController.pick_node`, and the bots call the controller directly, so the auto-advance beat goes in `MapScreen` and needs no run-flow hook.
    - Evidence: `docs/playtests/2026-11-20-ux1a.md` lines 22 and 28, `docs/reviews/2026-11-20-ux1a-qa.md`, and DECISIONS "Milestone 3 review" (single-option auto-advance; the triangle and crowd digits go to UX1b).
  - **Acceptance, in priority order.** If the sitting stops early, the `Remaining:` list holds the tail.
    1. **Arm/Res first-frame overprint:**
       - Confirm it on a real fight first. qa's guess at the cause (no current camera on the first frame) is unverified.
       - Then fix it: `[Arm n]` and `<Res n>` never overprint each other or the damage number, including in the first frame after a hit.
    2. **Boss attack banner:** confirm it on a real fight, then fix it so the banner never covers a damage number.
    3. **Red triangle over enemy bars:** find out what it is. Then name it inline, the way Arm and Res are named: a word on the mark, or a short label the first time it appears. No legend screen.
    4. **Crowd damage digits:** in a crowd of 6 or more, digits don't sit on enemy heads or HP bars, and each one reads as belonging to its enemy.
    5. **Act screen heal line:** "+N HP (act heal 30%)".
       - N is the D45 heal actually applied, clamped to max.
       - The 30% is read from data, not hard-coded.
       - At full HP the line is hidden.
    6. **Player colour:** the player capsule colour is distinct from every enemy colour, including the element tints, for both classes (a data change). The hand-back lists each class colour against the enemy colours.
    7. **Single-option map pick auto-advance:**
       - When exactly one node is reachable, the map shows for about 1 s with that node highlighted, then picks it.
       - Any key or click skips the wait.
       - The whole map stays visible during the beat (D32).
       - It applies only to the human UI path: bots, headless SIM and watch mode skip it, and it uses no RNG.
       - The timer cancels if the pick happens another way or the screen closes. Pausing during the beat holds it.
    8. **Captures,** each at 1152x648, 1280x720 and 1366x768: the 3+ starter relic label, the loadout start screen, a crowded fight (items 1-4) and the map beat.
  - **Constraint:** don't change the relic proc badge pulse. Eyes 65 judges it as built and expires at this close.
  - **Checks:**
    - The four state hashes are unchanged (3172486861 / 916264160 / 1317880580 / 3476063471), and SIM1 is unchanged.
    - Run only the touched UI tests. The full suite (2819 tests, about 23 minutes) is qa's.
    - Add tests for the beat (the single-option pick, a skip, the cancel on another pick, and the bot path left untouched) and for the heal line's value.
  - **Files likely touched:** `src/ui/MapScreen.gd`, `src/ui/ActScreen.gd`, the floating-text/Juice popups, the enemy bar marks, the boss banner, the player/class colour data in `data/`, and the UI string keys.
  - **GDD:** §11 (presentation), D32 (whole map visible), D45 (the act heal).
  - **Then:** qa, a playtester smoke check, docs, close.
  - **Built 2026-11-20:** ux-designer, two sittings: f7d895e..86eaf8c (items 1-3 and 5-8) and 820d6a4..adf2e8a (crowd digits on a ring around a 6+ pile, preset re-times, clamp tests, first-frame and recheck captures). Hashes and SIM1 (Rogue, 1 act) unchanged; touched tests green. DECISIONS "UX1b calls". Next: qa (full suite).
  - **qa FAIL 2026-11-20** (b7b102c; `docs/reviews/2026-11-20-ux1b-qa.md`). Suite 2847, 1 failure: a `w1a_test` pin on the old Rogue colour, which qa fixed in c7269ea. Hashes and SIM1 `-Route first` all match. Blockers: B2, the map beat runs in windowed watch mode (`human_session()` is true for a scene-hosted WaveSim); B3, the crowd ring numbers overprint (a second white number on each orange one; the heal number lands on bars). Captures to re-shoot: map-beat, the Bleed intro name, and the 3+ starter relic label. Next: a fresh ux fix sitting, then qa re-review.
  - **Fixed 2026-11-20:** ux 69fafd7, 57660d4. B2: an explicit `MapScreen.automated_session` opt-out set by `tools/wave_sim.gd`. B3: one lane per damage type at a crowd slot, a bump to a free lane, and the heal beside the pile. Also: `StatusStackLabel.setup()` now refreshes, which the Bleed intro needed. Ring margin 1.7 -> 2.6 and front drop 1.8 -> 2.3. Captures re-shot: map-beat, bleed-intro, crowd-pile, starter-relics (including 1024x600). Touched suites green; hashes and SIM1 unchanged. Next: qa re-review.
  - **qa PASS 2026-11-20** (re-review 6386562). Suite 2851, 0 failures; hashes and SIM1 `-Route first` (19/20/35/31 of 36) unchanged. B2 and B3 fixed, and all re-shot captures checked. Non-blocking: N7, mid-fade crowd numbers can touch (for the playtester on a live 6+ pile); N3, a stunned boss is near the ivory Wizard. Next: a playtester smoke check.
  - **Playtest 2026-11-20, no blocker** (2ae2d92; `docs/playtests/2026-11-20-ux1b.md`). The smoke check passes for both classes. Teal and ivory read well, and so do the ring digits, the first-time status names, Arm/Res and the map beat. Feel calls go to eyes 67. Tooling gaps go to STATE Known issues. Next: docs pass, close.
- [x] **HP1, max HP relics. Done 2026-11-20** (gameplay-dev dd4f802..a55dde2; qa PASS 5c516d8; docs pass 91086b1; no smoke check, no new UI). Eyes 67 expired at this close, default kept. Original header: **HP1, max HP relics (D55 = B, director 2026-11-20; GDD §9). gameplay-dev, one sitting. `safe to chain`** (new content the director asked for; its numbers go to BAL1). Placed before SIM2a so the bot measures runs with them.
  - **Goal:** two relics that raise max HP during a run.
  - **Engine:**
    - a run-scoped flat max HP modifier that raises the current HP by the same amount when gained;
    - a run event for "elite room cleared" that relic triggers can listen to, with an effect that adds max HP permanently for the run;
    - both work through the existing relic JSON format and `RelicSchema` validation, and save and resume correctly.
  - **Data (defaults, DECISIONS "D55 recorded"):**
    - a flat relic, tier 1, neutral, max HP +4;
    - a per-elite relic, tier 1, neutral, +1 max HP per elite room cleared after you own it (not retroactive; mini-bosses don't count);
    - sources for both: elite, relic_room and merchant;
    - names and flavour in the game's tone, from gameplay-dev (story is dormant).
  - **Acceptance:**
    - tests for gain, heal-on-gain, the elite count, save/resume, and losing the relic (the boost goes away, and HP is clamped to the new max);
    - the event `lose_max_hp` still respects `min_max_hp`;
    - the HUD HP bar shows the new max;
    - SIM1 and the relic medians are re-run. If a hash or SIM1 bound moves because the relic pools changed, explain it and re-baseline; don't tune it. Note: the human Wizard sits at its ceiling (20/36), so a trip there is reported to game-lead for BAL1, not tuned in HP1.
  - **Then:** qa, docs (no separate smoke check unless ux adds UI).
  - **Built 2026-11-20:** gameplay-dev dd4f802, efe7c58, a55dde2. `wellness_pack` "Mandatory Wellness Pack" (+4 max HP) and `performance_review` "Performance Review" (+1 per elite clear), with the engine in `RunMaxHp`, `RunState.relic_max_hp` and `gain_max_hp`. HP1 suite 18 cases; touched suites green; hashes unchanged. **SIM1 human Rogue 19 -> 25/36, over its 21 ceiling** (Wizard human 20 -> 19, off Rogue 35 -> 34, off Wizard 31 -> 34). Not tuned, per the brief; game-lead's call is in DECISIONS "HP1 build triage". Next: qa, with a with/without attribution run.
  - **qa PASS 2026-11-20** (5c516d8; `docs/reviews/2026-11-20-hp1-qa.md`). Full suite 2869, 0 HP1 failures; qa added 6 cases (expect 2875). Hashes unchanged; SIM1 and medians reproduced exactly; map sweep clean. **Attribution:** human Rogue with the relics removed is 19/36 (the baseline exactly), with the effects zeroed 24, and as built 25. About 5 of the +6 is the offer reshuffle, and about +1 is the max HP, which is within noise (SD about 2.9). Next: docs pass, close.
- [x] **SIM2a, build-aware "formulated" bot (gameplay-dev). `safe to chain`** (tooling).
  - **What it is:** SIM2's "formulated" profile, without "winging it" and without the gate:
    - it drafts toward the deck's emerging archetype from card `condition` and tag data, never from card ids;
    - it values relics by their synergy with the deck;
    - it routes by HP, gold and needs;
    - it spends gold at merchants;
    - it casts with `PlanPolicy`.
  - **Report only, per class, 36 runs, human and off presets:** win rate, the act and room of death, the median deck size, the dominant status share, and leftover gold at the end.
  - **Checks:** the existing hashes and SIM1 are unchanged (new flag only).
  - **This answers:** pillar 1 for the milestone report, and eyes 63 (gold).
  - **Split (game-lead, 2026-11-20, before starting; MAP3b sittings were too big):**
    - [x] **SIM2a-1, the draft brain and the report.**
      - A new opt-in profile flag, for example `-Profile formulated` on the run sim. Without the flag, every existing path is byte-identical.
      - Card rewards: score each offered card (and skip) against the deck's emerging archetype, read from card `condition`, tags and keywords (Primer, Payoff, Keystone) in data, never ids.
      - Relic offers and give-ups: score by synergy with the same archetype read.
      - Combat casts with `PlanPolicy`.
      - Routing and merchants stay as today's `first` route policy in this sitting.
      - The per-run report: win, the act and room of death, the final deck size, the dominant status share and the leftover gold, with a 36-run summary per class and preset.
      - Tests: the scorer prefers on-archetype cards in a hand-built deck, ignores ids, and is deterministic per seed; the flag-off path is unchanged.
      - Commit the untracked `tools/probe_human_session.gd.uid` (Godot metadata left from UX1b).
      - **Correction (SIM2a-2, ce0c54b):** the sim never called the drafter in SIM2a-1, so the report below is plan casts with today's random draft and the `first` route (the new `-BotProfile plan` row reproduces it exactly). The drafter was first wired in SIM2a-2.
      - **Built 2026-11-20:** gameplay-dev 89d5a4e, 2ee9665 (`src/debug/DraftPolicy.gd`, `-BotProfile formulated`, `tools/pool_formulated.ps1`; 13 tests). Flag off: hashes and SIM1 unchanged. First report (pooled 36, `-Route first`, plan casts): Rogue human 27, off 36; Wizard human 25, off 33. Deaths mostly in act 2, rooms 11-18. Median deck 23.5-25. Leftover gold median 374-576. Dominant status deck share 0.15-0.19, with Burn dominant even for the Wizard. qa runs after SIM2a-2.
    - [x] **SIM2a-2, routing and merchants.**
      - A `formulated` route: rest when HP is low, elites when strong, merchants when gold can buy something the scorer wants.
      - Merchant spending through the same scorer (cards, relics and removals).
      - The full report: per class, 36 runs, human and off presets.
      - Checks: hashes and SIM1 unchanged.
      - **From SIM2a-1's first report (game-lead):**
        - Leftover gold is large (median 374-576): merchant spending must actually spend it, and removals count, so the report can answer eyes 63.
        - Decks reach 25+ cards: the merchant removal choice uses the same scorer, so the lowest-scoring card goes.
        - Add a "plan-only" control row (PlanPolicy casts with today's random draft and `first` route), so the report separates the drafter and route from the plan casts.
        - Report the dominant self-status too (Charge, Ward), since the enemy-status share alone calls nearly every Wizard deck "Burn".
      - **Built 2026-11-20:** gameplay-dev ce0c54b, 552b116.
        - Code: `FormulatedBot` (the dispatcher), `FormulatedRoute`, `FormulatedShop`; `-BotProfile plan|report|formulated`; 13 tests.
        - Flag off: hashes and SIM1 unchanged.
        - Report, pooled 36 (wins, off / plan / formulated):
          - Rogue human 25 / 27 / 23; Rogue off 34 / 36 / 35;
          - Wizard human 19 / 25 / **14**; Wizard off 34 / 33 / 33.
        - Formulated decks are sharper (dominant status share 0.40-0.48, up from 0.15-0.20) and smaller (22, down from 25), but they don't win more.
        - Gold left: median 317-391 even with deliberate spending (an input for BAL1; eyes 63 already expired).
        - Remaining: a formulated `-Route first` row to separate the route from the drafter and shop, and a diagnostic of the human Wizard's 14/36.
    - [x] **SIM2a-3, attribution and diagnostic (report only; gameplay-dev, a small sitting).**
      - The fourth row: formulated with `-Route first`, both classes and presets, pooled 36.
      - Then two single-factor rows, human preset only: formulated draft with the shop off (today's merchant policy), and formulated with removals off. These split the drafter, the shop and the route.
      - A human Wizard diagnostic: for its act 2 deaths, the deck list, the slot coverage, and whether the run took an elite at the death or the room before.
      - Output: one table and a short "most likely cause". No tuning, no weight changes.
      - If a cause is a plain bot bug (for example the scorer starving a slot, or the route ignoring HP), fix it, and say so; otherwise leave the weights for BAL1.
      - **Built 2026-11-21:** gameplay-dev 87b944b (finished a cut-off session's uncommitted switches; `-FormulatedOff shop,removal`, an unknown part exits 2; `FORMULATED DEATH` line; the test resets `FormulatedBot.off`). Flag off: hashes and SIM1 unchanged (human `-Route first` Rogue 25, Wizard 19).
        - "Removals off" = merchant removals never bought; rest and event removal lists go to today's policy (curse first, then a duplicate). "Shop off" = the whole merchant goes to today's policy.
        - Wins of 36 (Rogue human / Wizard human / Rogue off / Wizard off): off 25 / 19 / 34 / 34; plan 27 / 25 / 36 / 33; formulated 23 / 14 / 35 / 33 (re-run, reproduced); formulated `-Route first` 25 / 18 / 36 / 34; shop off 23 / 21 / - / -; removals off 22 / 24 / - / -.
        - **Most likely cause (Wizard): the formulated removal scorer.** It is Burn-first and strips the Wizard's own starters (Arcane Nova survives in 32% of death decks, 100% with removals off). Removals cost about +10 wins, the shop about +7, the route about +4 (overlapping). No slot is starved; 6 of the 12 act 2 deaths are in an elite room, none right after one. Rogue: every factor within 2 of the control (noise).
        - Not a plain bug (a weight issue), so no fix in SIM2a-3. game-lead: a SIM2a-4 follow-up (below), not BAL1.
    - Then qa (once, SIM2a-1 to SIM2a-3), docs, close. No playtest (tooling).
    - **Closed 2026-11-21** (game-lead): qa PASS, docs pass 61ae6f6, no playtest (tooling). SIM2a-4 is a follow-up, not part of the close.
    - **qa PASS 2026-11-21** (1c5250f; `docs/reviews/2026-11-21-sim2a-qa.md`). Suite 2902 (2875 + 27), 0 failures. Hashes and SIM1 human (Rogue 25, Wizard 19) unchanged; formulated Wizard human 14, removals off 24, shop off 21 reproduced exactly. No ids or RNG in the drafter. Nits to SIM2a-4.
    - [x] **SIM2a-4, formulated removal and shop weights (gameplay-dev, a small sitting, after SIM2a closes). `safe to chain`** (bot tooling, no game data).
      - A class-core and slot-coverage guard in `FormulatedShop.removal_choice`: never remove the last card of a slot, and value the class's starting cards on their own terms, not only against the dominant status.
      - Re-check the merchant card buys against the same read.
      - Acceptance: the human Wizard formulated row is at least the removals-off row (24/36) minus noise (about 3), Rogue not below 22; flag off: hashes and SIM1 unchanged; tests for the guard.
      - Report the four formulated rows again. No game balance changes.
      - qa nits (1c5250f): the profile error text says `-Profile` (the flag is `-BotProfile`); warn when `-FormulatedOff` is given without `-BotProfile formulated`; a gdUnit case for the `--sim-formulated-off=` rejection; a route/off-switch field on the `FORMULATED RUN` line so mixed logs pool apart.
      - **Built 2026-11-21:** gameplay-dev ba86ffc, 598b26e, bbdcb09. Guard in `FormulatedShop` (starters read from `CharacterDatabase.starting_deck`, no ids): the last non-curse card of a slot never goes; a starter scores the better of the current deck and the starting deck's profile; a card can't go while the deck holds no more copies of it than the starting deck. qa nits done (`parse_off`, `off_label`, `route=` and `off=` on the run line, the pooler groups by them). 9 tests (`sim2a4_test.gd`). Flag off: hashes and SIM1 unchanged.
        - Wins of 36 (Rogue human / Wizard human / Rogue off / Wizard off): formulated 22 / **25** / 36 / 34 (was 23 / 14 / 35 / 33); `-Route first` 24 / 17 / - / 31; shop off 26 / 25; Wizard removals off 24 (reproduced). Acceptance met (Wizard 25 at least 21; Rogue 22 not below 22). Arcane Nova in 11 of 11 Wizard death decks. Leftover gold median 496-535.
      - **Closed 2026-11-21** (game-lead): qa PASS, docs pass e1788ff, no playtest (tooling).
      - **qa PASS 2026-11-21** (f6c9db1; `docs/reviews/2026-11-21-sim2a4-qa.md`). Suite 2911 measured, plus qa's 2 cases (expect 2913). No data or game code in the range; hashes, SIM1 and both acceptance rows reproduced exactly. qa strengthened the removal-pick test.
- [x] **TL3, tooling hygiene. Done 2026-11-23** (TL3a 293572a..bfeec3a, qa PASS a5201fa; TL3b d6122ba, qa PASS 5bcb17a; docs pass d4b6a97; no smoke check, DECISIONS "TL3b qa triage"; no tag, tooling only). Original header: **TL3, tooling hygiene (game-lead, 2026-11-23; DECISIONS "TL3 brief"). `safe to chain`** (tools only; no game code or data). Runs while BAL1 and BD3c wait for the director's BD3b play. Two sittings, each well under 150 tool calls.
  - **Shared acceptance (both sittings):** no file under `src/`, `scenes/` or `data/` changes, unless a capture fix needs a debug-only hook (then say why); the four hashes unchanged (3172486861 / 916264160 / 1317880580 / 3476063471); SIM1 `-Route first` (25 / 19 / 34 / 34) and the formulated rows (22 / 25 / 36 / 34) reproduce exactly; a test for each new flag or fix; suite 2913 plus the new cases, 0 failures (run the full suite in the background, about 27 minutes).
  - **TL3a, sim logs and log nits (gameplay-dev, one small sitting).**
    1. **Sim log isolation.** Headless sims and the test runner must stop writing into the shared `user://logs`, so a director's game log can't rotate out while agents run (the 2026-11-20 lost-evidence case). Confirm the mechanism against Godot 4.7.2 (`godot --help`, project settings): a per-run log file under the repo's gitignored `shots/` or a new gitignored folder, or file logging off for headless runs. Log the choice in the hand-back. Acceptance: running 4 sims in parallel adds no files to `user://logs` (count before and after); a normal `godot --path .` still logs there. **This keeps evidence; it does not fix the shared `.godot` import cache suspect.** Playing from a separate worktree stays the mitigation for that (OPEN_ITEMS "How to playtest").
    2. Header comments in `tools/run_wave_sim.ps1` and `tools/pool_formulated.ps1` cover `-FormulatedOff` and the `route=`/`off=` fields.
    3. The four TL2 watch log nits (qa d2218fb): a bare `--watch-shots` is honoured or rejected with a message; "HP at end" is current on a loss; CROWD/BOSS lines use run-wide room numbers (or show both); `crowded-fight.png` isn't overwritten (number it).
    - Then qa (short). No smoke check (no player-visible change; as TL2, DECISIONS "TL2 qa triage").
    - **Built 2026-11-23:** gameplay-dev 293572a, 1dccbc5, bfeec3a. `tools/sim_log.ps1` (`Get-ToolLogArgs`) and `tools/tool_log.gd` (`ToolLog.args`) give every runner and child-spawning test `--log-file logs/sim/...` (newest 60 kept). Four parallel sims left `user://logs` unchanged by name (it sits at Godot's 5-file cap). Watch nits in `tools/watch_text.gd`; `src/` untouched. 10 tests (`tl3a_tooling_test.gd`). Hashes, SIM1 25/19/34/34 and formulated 22/25/36/34 reproduce. Suite 2921 measured + 1 (expect 2922). Next: qa.
    - **qa PASS 2026-11-23** (a5201fa; `docs/reviews/2026-11-23-tl3a-qa.md`). Suite 2922 / 213, 0 failures; hashes unchanged; SIM1 human Rogue 25/36 reproduced; `user://logs` unchanged by name across parallel sims and the suite. Three non-blocking nits (log retention 60+1, child logs unpruned but bounded, shared child log names). Next: TL3b.
  - **TL3b, capture gaps (gameplay-dev, one small sitting, after TL3a's qa PASS).** From the UX1b playtest (2ae2d92):
    1. The `act_transition` preset no longer stalls on the boss relic screen with `relic_skip+skip`.
    2. A starting-HP flag for captures (to shoot the act heal line while hurt).
    3. A timed key press during a capture (to prove the map beat skip).
    4. `-AtBossAttack` accepts `ground_pound` (and lists the valid names on a bad one).
    - **Optional, time-boxed (stop and report, don't fix if large):** why watch mode at `-Scale 4` plays much weaker than headless. A lead to check, not a known cause: physics ticks per second vs time scale starving the bot's decision cadence. Report the cause and a cost estimate; a fix is its own slice unless it's a few lines.
    - Then qa, then a short playtester smoke of the fixed presets (they are the playtester's own tools).
    - **Built 2026-11-23:** gameplay-dev d6122ba. `act_transition` takes the boss relic (that screen has no skip); `--run-hp=N`; `--press=<t>:any_key` (raw F13); `-AtBossAttack` accepts label names via `tools/boss_attack.ps1`; presets `act_transition_hurt`, `map_beat_skip`. Debug-only hooks in `src/debug/ScriptedInput.gd`, `CaptureArgs.gd`, `src/run/MapLaunch.gd`, `RunController.gd`, `RunSave.gd` (HP lives in RunState; the map beat needs a raw key). 11 tests (`tl3b_capture_test.gd`); suite 2933; hashes and SIM1 human Rogue 25/36 unchanged. Watch fidelity: likely per-frame bot decisions at scale 4, unconfirmed, about 0.5-1 sitting to fix (STATE Known issues). Next: qa.
    - **qa PASS 2026-11-23** (5bcb17a; `docs/reviews/2026-11-23-tl3b-qa.md`). Suite 2933 / 214, plus qa's 4 cases (2937 / 215). Presets run for real; `--run-hp` edge cases refused; hashes and SIM1 human Rogue 25/36 unchanged; `user://logs` unchanged. Four non-blocking nits (STATE Known issues). No playtester smoke (DECISIONS "TL3b qa triage"). Next: docs pass.
  - **Then:** one tech-writer docs pass for TL3a and TL3b (README lines for new flags, CHANGELOG), then close. No tag (tooling only).
- [x] **TL4, watch-mode fidelity and TL3b nits. Done 2026-11-23** (gameplay-dev 0eeb22f..92e9342, then 1106a39..84d3cf3; qa PASS f072262; docs pass c7621fb; no smoke check, DECISIONS "TL4 qa triage"; no tag, tooling only). Watched off Rogue at `-Scale 4` went from 2/4 to 4/4, with about 60 decisions per game-second at any scale; headless unchanged. Original header: **TL4, watch-mode fidelity and TL3b nits (game-lead, 2026-11-23; DECISIONS "TL4 brief"). gameplay-dev, one sitting, well under 150 tool calls. `safe to chain`** (tools only; headless results must not move). Runs while BAL1 and BD3c wait for the director's play of `playtest-2026-11-23-M4a`.
  - **Goal:** a watched bot run at `-Scale 4` plays about as well as headless, so playtester difficulty evidence can be trusted. Known issue: off preset 2/4 watched vs 35/36 SIM1; TL3b (d6122ba) could not reproduce it headless at `-Scale 4`. Lead, unconfirmed: the windowed bot decides once per rendered frame (`tools/wave_sim.gd`, `await process_frame` in the room loop), so at scale 4 it reacts at about 15 Hz of game time.
  - **Part 1, confirm (do this first):** a windowed A/B. Same seeds, off preset, `-Scale 4` vs `-Scale 1`, with vsync off and on (or a capped vs uncapped frame rate). Log decisions per game-second in each. If decision cadence doesn't explain the gap, **report the real cause and a cost estimate, and stop** (commit the findings; Part 2 doesn't run).
  - **Part 2, fix (only if Part 1 confirms):** make the bot's decision cadence independent of the render rate in windowed mode. Either step decisions on physics ticks, or run a windowed-only inner tick. Headless must stay byte-identical.
  - **Part 3, the TL3b qa nits (5bcb17a), only if budget remains, otherwise a `Remaining:` list:**
    1. `press any_key` logs twice when the tap swaps the scene. Check that a bound action pressed at a scene swap doesn't double-fire.
    2. The `act_transition` test also asserts that seed 1 still offers `burnout_syndrome`.
    3. Remove or reach the `leveraged_dash` alias.
    4. `-AtBossAttack` with no boss attack fails fast instead of waiting for ANCHOR_TIMEOUT, and the wrapper doesn't orphan the Godot child when killed.
  - **Acceptance:**
    - Hashes 3172486861 / 916264160 / 1317880580 / 3476063471 and SIM1 `-Route first` 25/19/34/34 reproduce unchanged.
    - After the fix, watched off-preset runs at `-Scale 4` and `-Scale 1` (at least 4 seeds each) win at roughly the headless rate, and decisions per game-second are about the same at both scales. Report both tables.
    - New tests for whatever changed; suite 0 failures (expected 2937 / 215 plus the new cases). Run the full suite in the background (about 27 minutes).
    - `src/` untouched unless a debug-only hook is needed (say why).
  - **Files likely touched:** `tools/wave_sim.gd`, `tools/run_wave_sim.ps1`, `tools/boss_attack.ps1`, `src/debug/ScriptedInput.gd`, tests under `tests/`.
  - **GDD:** §12 "Automated QA". No design change.
  - **Machine:** windowed Godot runs on the director's machine. The director should play from a separate worktree (`git worktree add ../cr-play playtest-2026-11-23-M4a`) or while no agent runs.
  - Then qa (short). No playtester smoke unless a playtester preset changes behaviour. Then the docs pass (also fixes README's stale suite counts, 2869 / 2813 -> current). No tag.
- [x] **UX1c, display polish. Done 2026-11-23** (ux 0371dd0; qa PASS 91dfbe4, with a guard test fix; playtest smoke 76be1c5, no blocker; docs pass c3bc75a; no tag, display only). Eyes 68-70 added. The card strip is only partly fixed: camera framing is deferred as feel. Original header: **UX1c, display polish (game-lead, 2026-11-23; DECISIONS "UX1c brief"). ux-designer, one sitting, well under 150 tool calls. `safe to chain`** (display only: no camera framing, no flash timing, no gameplay numbers).
  - **Goal:** clear the four ux leftovers in STATE Known issues.
  - **Items:**
    1. **Performance Review readout.** Show its current bonus where the relic is shown (tooltip or relic strip), for example "now +2 max HP". The data is in `RunState.relic_max_hp` / `RunMaxHp` (HP1). If a getter is missing, add a read-only one and say so; no rule change.
    2. **Rogue hit flash colour.** The Rogue's pink-red hit flash briefly reads as an enemy colour. Change the colour only, keeping duration and curve. Pick a hue that reads as "you got hit" and that no enemy or element colour uses.
    3. **6+ pile overlap.** A 6+ pile's HP bars and status pips overlap each other (UX1b playtest; qa N7, mid-fade crowd numbers can touch). Lay them out so each stays readable.
    4. **Card strip vs enemy.** In `docs/playtests/img/ux1b/crowd-1152x648_0.png` an enemy overlaps the top edge of the bottom-right card strip. Fix it by layering or the strip's backing only. **If the fix needs camera framing, stop and report it** (that's feel, `needs your play first`).
  - **Acceptance:**
    - Before and after captures for each item at 1152x648 and 1366x768, in `docs/playtests/img/ux1c/`.
    - Hashes 3172486861 / 916264160 / 1317880580 / 3476063471 unchanged.
    - Tests for any new layout or readout logic. Touched suites green; qa runs the full suite (2952 / 218 baseline).
    - Any director-facing look question becomes a "Needs your eyes" item, numbered from 68, with a default.
  - **Files likely touched:** HUD and relic UI scenes and scripts under `src/ui/` and `scenes/ui/`, the Rogue's hit flash colour (data or the Juice and Player colour constant), tests.
  - **GDD:** §12 readability; §9 relics (HP1). No design change.
  - Then qa, then a playtester smoke check (player-visible), then the docs pass. No tag.
- [x] **UX1d done 2026-11-24** (ux 638b787, c41a17f; qa PASS 1c2bee7, suite 2966 / 221; docs pass 72f6478; no smoke check; no tag, rides in the next play tag). Original header: **UX1d, no auto-start on the map (director, 2026-11-24; GDD §9 "The player always starts the next room"). ux-designer, one short sitting, well under 150 tool calls. `safe to chain`** (the director's own ask; flow only, no gameplay numbers).
  - **Goal:** the run never picks or starts a room for the player. Today UX1b's single-option beat (`MapScreen` `_start_beat` / `skip_beat`, `map_screen.auto_advance_seconds` 1.0 in `data/ui.json`, the `beat_line` / `beat_hint` texts) picks the only reachable node after about 1 s.
  - **Acceptance:**
    1. With exactly one reachable node, the map waits indefinitely for a click or Enter on that node. The one node may stay highlighted and focused, so one Enter still starts it. The line and hint read as for any pick (no "picking for you" text).
    2. Remove the beat (code, the data key, its texts and `UiConfig` default) rather than leaving a 0 knob, since the GDD now says never. Update `tests/unit/ux1b_test.gd` and add a test that the single-option map is still in PICK mode, with no room started, after several seconds of idle frames.
    3. Audit every other screen between rooms (reward, rest, merchant, event, relic give-up, the act change, Continue on a saved run) for anything that starts the next room without a press, and list them in the hand-back. Fix any timer-driven one the same way; if one needs a gameplay-dev hook, stop and report it.
    4. Bot and headless paths are unchanged (the beat was human-only): the four hashes don't move.
  - **Files likely:** `src/ui/MapScreen.gd`, `src/ui/UiConfig.gd`, `data/ui.json`, `tests/unit/ux1b_test.gd`, a new `tests/unit/ux1d_test.gd`.
  - Then qa (a test plus one real-UI shot of a single-option map after 5 s idle), the docs pass, close. No playtester smoke check (DECISIONS "UX1d brief"). No tag on its own; it rides in the next play tag.
- [x] **BAL1 done 2026-11-29** (gameplay-dev b5be991..57ed3fe; qa PASS 434f492, suite 2969 / 222, SIM1 at 72 runs 41 / 35 / 65 / 67, relic medians 14.0 / 5.0; docs pass 736014e; no smoke check, nothing changed on screen; tag `playtest-2026-11-29-BAL1`, which carries UX1d). Original header: **BAL1, deferred balance (first balance item after the Milestone 3 playtest).** Was `needs your play first`; the director played M4b on 2026-11-24, so every sitting below is **`safe to chain`**. The list is BD3b's "Deferred" (game-lead, 2026-11-18; DECISIONS "BD3b brief"), plus HP1's ceiling trip. **Detailed brief (game-lead, 2026-11-24; DECISIONS "BAL1 brief").** His notes gave no balance or difficulty feel, so BAL1 fixes measured outliers only and keeps every director-set number.
  - **Standing rules for every sitting:**
    - **The DF1 ceilings are not moved** (MAP.md §11.4: human Rogue at most 21/36, Wizard at most 20/36; floors 12 / 10, off 31 / 30). They guard D51 = C, the director's difficulty ask. Bring the numbers under them, or stop and write a proposal. Swapping the gating bot (for example to `formulated`) is not a way round it.
    - **Battlemage freeze (kept after D56 = A: the deck stays as it plays now):** `wizard_spiteful_ward`, `wizard_ward`, `wizard_hostile_feedback` and the Thorned Boundary relic are not changed. Any sitting that changes shared Wizard or enemy numbers reports the `wizard-ward-battlemage` deck before and after (its §2 rows, informational).
    - **Gold income is not cut** (GDD §4a). Leftover gold is reported, not tuned. A gold sink is design and goes to the director as a proposal.
    - **Thesis Defense (67 / 157) and its slot stay as built** unless the director answers eyes 71.
    - Hashes re-baselined only with a stated reason. Relic medians (MAP.md §4.5) and BUILD_DEPTH §2 gates hold. Log every number changed, old and new.
  - **BAL1-A, measure (gameplay-dev; tunes nothing).** **Split 2026-11-28 into two sittings, both `safe to chain`** (DECISIONS "BAL1-A split"). The first session was cut off after b5be991 (`tools/shop_report.gd`) with no results committed.
    - **A1: items 1 and 2. Done 2026-11-28 (gameplay-dev 5b445bf..622e52c).** At 72 runs: human Rogue 48 (ceiling 42), human Wizard 44 (ceiling 40), off Rogue 67 (floor 62), off Wizard 67 (floor 60). Attribution: removed 44, zeroed 48, as built 48, so the Rogue trip isn't HP1's doing. Outputs are in the gitignored `logs/bal1a/`, and the 2026-11-24 logs (formulated runs) are in `logs/bal1a-old/`.
    - **A1 brief:** Item 2's "as built" variant is item 1's human Rogue row, so only the "removed" and "zeroed" variants need new runs. Reuse a complete log in `logs/sim/*20261124*` only if its header states class, preset, route, seed and run count; otherwise re-run it. Commit after each finished row or variant, with that row's numbers in the commit body. Run at most 4 sims at once.
    - **A2: items 3 and 4. Done 2026-11-28 (gameplay-dev 923b625..ffc15f6; 1b62f6b's boss medians are restated in ffc15f6).** The ranked list and baselines are in the commit bodies and STATE. Remaining: none.
    - **A2 brief:** Wizard act 1 losses per room, the `first` and `safe` boss medians and leftover gold per route come from A1's runs where those cover them. New runs are only for the rest. The same commit-per-baseline rule applies.
    1. SIM1 `-Route first`, human and off, both classes, on seeds 1/13/25 **plus three more seeds** (72 runs per row). Report each row with the loss room list.
    2. Re-run HP1's attribution on the wider seeds: human Rogue with the two max HP relics removed from the pools, zeroed, and as built. Is the ceiling trip still offer reshuffle?
    3. Baselines for the later sittings: the formulated rows; the `wizard-ward-battlemage` §2 rows; Controlled Burn's boss time with relics; human-bot Kindling boss parity with relics; Request for Quotation's shop share; how often Paperwork Fire fires and Severance Package chains (per run); Liquidate Assets' value; the Rogue `safe` route and the Wizard `first` boss medians; the Wizard's act 1 losses per room; leftover gold per profile and route.
    4. Hand back a ranked list: which outliers are real at 72 runs and which were noise at 36.
  - **BAL1-B, shop and housekeeping. Done 2026-11-28 (gameplay-dev 918f2c4, f7d6b03; Remaining: none).**
    - The dead `tiers.boss` fields are deleted, and the hashes are unchanged.
    - Request for Quotation moved from tier 1 to tier 2, so its price goes 80 -> 120. The brief's "60 -> 90" was stale.
    - Its act 1 shop share went from 70% to 35%; acts 2 and 3 went from 10-13% to 36-42%.
    - Relic medians are unchanged (14.0 / 5.0).
    - Human SIM1: Rogue 46/72, Wizard 44/72, both still over.
  - **BAL1-B brief (as written).**
    1. Delete the dead stat fields under `tiers.boss` (`hp_multiplier`, `armor`, the resistance floor and cap; A2 found that the marker fields and `rank` are still read). The four hashes must stay unchanged. Say so with the numbers.
    2. **Request for Quotation's act 1 shop share (70.1% Rogue / 69.5% Wizard, fresh state, `tools/shop_report.gd` at 1000 seeds).** Bring it to at most about 40% using data levers only (its `rarity`, its `sources`, or merchant weights in data). Verify with `shop_report` and with the MAP.md §4.5 relic medians on all three routes. Both medians start at the lower edge: `relic` 14.0, `safe` 5.0. Note that a move to tier 2 raises its price from 60 to 90.
    3. If no data change lowers the share without dropping a relic median out of band, stop and report. A fourth shop-only relic is content and goes to the director.
    - **No SIM1 pass in B.** A change that keeps the hashes and doesn't touch shop stocks can't move SIM1, and C's before row measures it anyway. If item 2 lands, run SIM1 at 72 runs for the two human rows only.
    - Liquidate Assets, Paperwork Fire and Severance Package are dropped (A2). Severance's chain depth has no tooling; that's a known gap, not proof it's fine.
  - **BAL1-C: numbers landed 2026-11-28 (gameplay-dev bd57e85..71f1a95). Its Remaining list (the Battlemage and Kindling rows) is in STATE.** Elite HP x2.0 -> x2.5. Enemy `attack_damage` up about 5% (chaser 5.25, shooter 4.25, golem 9.5). Human Rogue 46 -> 41, Wizard 44 -> 35. Off rows 65 / 67. Relic medians unchanged.
  - **BAL1-C brief:** Bring SIM1 human Rogue to at most 42/72 (MAP.md §11.4 at 72 runs; A1: 48). **39-40 is enough; don't push for 38 if it costs the off floor.** Start with a before row of the four SIM1 rows at 72 runs.
    - **The off floor binds.** The off Rogue is at 67 against a floor of 62, so it can lose only 5 clears while the human row needs to lose 6-9. A flat HP or DPS change moves both bots together and stalls. Prefer levers that punish getting hit, which widen the human-off gap: late act 3 enemy contact or projectile damage, telegraph density, or the final boss's attacks. Neither human row loses at room 30, and the Rogue loses nothing in rooms 28-30.
    - Rogue-side card, relic or pool levers first. Enemy or act scaling only if it's shared with the Wizard and both classes stay within §11.4. Check both off rows, the Battlemage §2 rows and the §4.5 relic medians on every shared change. Size changes to move about 5-6 clears; the binomial SD is about 3.7.
    - **HP1 is not the lever** (A1: removed 44, zeroed 48, built 48), so leave HP1's +4 and +1 alone. If the ceiling can't be met without touching DF1's bump, stop and write a proposal.
    - **Kindling's parity with relics is not a target.** 68.3% is measured against a relic-free standard, so it isn't like for like (DECISIONS "BD3b-D3 triage"). Without relics it's 92%. Report it before and after.
  - **BAL1-D: no work (2026-11-28).** C's shared change already brought the human Wizard to 35/72 (ceiling 40) and the off Wizard to 67 (floor 60), so qa's pass confirms it.
  - **BAL1-D brief:** Keep the human Wizard at most 40/72 (A1: 44, over by 4, about 1 SD; seeds 1/13/25 alone gave 19/36) and the off Wizard at least 60/72 (A1: 67). If C's shared change already brings the Wizard under, D only confirms it with a 72-run row and closes. Otherwise use Wizard-side levers, sized to about 5 clears, with the Battlemage before/after (frozen cards). Controlled Burn with relics (27.2 s, 64% of the relic-free standard) is informational, not a target: the no-relic form is 70.6%. Report it.
  - **Then** one qa pass (full suite, SIM1 at 72 runs, gates), no smoke check unless a sitting changes something on screen, the docs pass, and a new play tag `playtest-YYYY-MM-DD-BAL1` (it carries UX1d).
  - **Gold proposal (game-lead, after A):** from A's numbers, a director question on a gold sink (heal for gold, a price curve, or feeding the §8 between-run currency). **Answered 2026-11-29: D57 = D** (leftover money stays in the run; company shares are the between-run currency; the merchant moves to room 9; slice MER1 below).
- [x] **MER1, the room-9 merchant and "money" (director, 2026-11-29; GDD §4a D57 = D, §9 "The merchant lives in room 9"; MAP.md §3). Three sittings, each well under 150 tool calls. `safe to chain`. CLOSED 2026-11-30: qa PASS b9fc596 (2975 in 223 suites, 0 failures; all hashes unchanged), follow-up 83cb772 (`removal_detail` "Each removal costs $%d more."), playtester smoke a0971a6 (no blocker; follow-ups in UX1e), docs pass 69e6373 + fb5f574; tag `playtest-2026-11-30-MER1`.** It builds the director's own structural rule and tunes no BAL1 number. If a gate trips in B, the retune is `needs your play first` and goes to the director as a proposal. It starts after BAL1 closes, so BAL1's tag carries BAL1's measured numbers.
  - **MER1-A, the generator (gameplay-dev). Done 2026-11-29 (4692d26, 610612e; Remaining: none).**
    - `types.merchant` is `rooms [9,9]` with a new key `exactly: 1`. The weight is only the on/off switch.
    - Sweep over seeds 1001-4000: 0 failures. Worst attempts per act are 275 / 313 / 486 of 2000 (before: 421 / 341 / 751).
    - Merchant on the route, act 1/2/3: `relic` 0.47/0.47/0.68 -> 0.97/0.97/0.98; `first` 0.23/0.25/0.32 -> 0.37/0.38/0.37; `safe` 0.22/0.24/0.28 -> 0.35/0.36/0.34.
    - All four sim hashes are unchanged. `GOLDEN_HASH_MERCHANT_ON` (map1_qa_test) went 1726783216 -> 3529191576, because every map-on map is redrawn.
    - 6 tests in `mer1a_room9_merchant_test.gd`.
    1. Each act places **exactly one** merchant node, in room 9, and none in rooms 1-8. Do it in data where possible (`data/map.json` and the `merchant_on.json` fixture), with the generator change in code only if data can't express "exactly one in room 9". The merchant must be reachable from room 1 and lead to the boss. Not every room-8 node has to reach it (DECISIONS "D57 and the room-9 merchant"). Other room-9 nodes roll as before.
    2. All path rules still hold on every path: `min_fights` 6, `min_rest` 1 (D40), `max_rest` 2, `max_merchants` 1, `relic_route`, `ignore_route_max`, `min_branching`. Sweep seeds 1001-4000 and report the worst attempts per act against `max_attempts`. If the room-9 merchant makes a rule unsatisfiable, stop and report.
    3. Bots: check that `RouteBot`'s `relic` and `first` routes still reach a merchant when they used to, and that `safe` is unchanged in intent. Report merchant visit rates per route. Change no bot policy unless a route can no longer find the merchant at all.
    4. Saves: a run saved before MER1 loads its map as saved. Test it.
    5. Tests: room 9 has exactly one merchant in every act over a seed sweep; rooms 1-8 have none; reachability; the save case.
    6. Hashes: a map change may move `run_bot_sim -Rooms 20 -Seed 3` (3476063471) and any map-on hash. Re-baseline only with the stated reason. The three `-NoMap` wave hashes must not move.
  - **MER1-B, measure. Done 2026-11-29 (31bb006, 7eceaee and the results commits after them; Remaining: none). No gate trips.**
    - SIM1 at 72 runs: human 41 / 35 -> **38 / 32**; off 65 / 67 -> **63 / 61** (floors 62 / 60, margin 1 each).
    - Relic medians: `relic` 14.0 / 14.0 -> 15.0 / 14.0; `safe` 5.0 / 5.0 unchanged (lower edge); `first` 8.5 / 9.0 unchanged.
    - Leftover money, median, off bot: `relic` about 315 -> 24, `first` about 615 -> 425, `safe` about 380 -> 345.
    - Merchant reached at least once: `relic` 71 / 71, `first` 54 / 53, `safe` 53 / 53 of 72 (before 68 / 66, 42 / 41, 44 / 47).
    - Money on arrival at the merchant: about 220 in act 1 and 330-580 in acts 2-3.
    - Boss relics are 2 per won run. Hashes are unchanged.
    - `tools/wave_sim.gd` prints a new `merchant arrivals (MER1-B)` line per run (output only).
  - **MER1-B brief (as written).** These are the same forms as BAL1's qa pass:
    - Relic medians (`relic`, `safe`, `first`) for both classes at 72 runs. They gate on MAP.md §4.5, and both start on the band's lower edge.
    - SIM1 `-Route first`, four rows at 72 runs (MAP.md §11.4).
    - Leftover money per route and merchant visit rates.
    - The money on arrival at the merchant, per act.
    - Commit each row with its numbers in the commit body. If anything leaves its band, stop and report. Don't tune.
  - **MER1-C, "money" in player-facing text (ux-designer). Done 2026-11-30 (4554002 before shots, a361e76 text and tests, 04d1f16 after shots; Remaining: none).** 16 before/after pairs in `docs/playtests/img/mer1/` (hud, map_merchant, merchant, merchant_poor, merchant_remove, reward, event, act_summary at both sizes). Text in `data/run.json`, `data/relics/liquidate_assets.json` and UI fallbacks. Stale text assertions were updated in 7 test suites. Wave hashes and the map-on golden are unchanged. The bot sim pin (3476063471, `-Rooms 20 -Seed 3`) is for qa to confirm.
    - Every on-screen "gold" becomes money with a `$` (for example `$120`). That covers the HUD badge, the merchant panel and prices, reward and event texts, relic and card descriptions in data, the map legend and tooltips, and the end-of-run summary.
    - Proper names stay, for example the relic "Golden Handshake". Code identifiers and data keys keep `gold`.
    - Before and after captures at 1152x648 and 1366x768 in `docs/playtests/img/mer1/`, including a map with the room-9 merchant visible.
    - Hashes are unchanged.
  - **Files likely:** `data/map.json`, `data/merchant_on.json`, `src/run/` map generator and `RouteBot`, `src/ui/GoldBadge.gd`, `src/ui/MapScreen.gd`, the merchant and reward UI, relic and event JSON text, new tests.
  - **GDD:** §4a (D57 = D, money), §8 (company shares; not built here), §9 (room-9 merchant, D42 still holds).
  - Then qa (full suite, generator sweep, the B rows), a playtester smoke check (map, merchant, `$` text), the docs pass, close, and the tag `playtest-YYYY-MM-DD-MER1`.
- [x] **UX1e, room-9 merchant readability (game-lead, 2026-11-30, from the MER1 smoke check a0971a6, `docs/playtests/2026-11-30-mer1-smoke.md`). One ux-designer sitting, well under 100 tool calls. `safe to chain`. CLOSED 2026-11-30: qa PASS 4a00bbb, playtester smoke ab140ed (no blocker), docs pass 19f818e; tag `playtest-2026-11-30-UX1e`.** It changes readability only and tunes no feel or balance number.
  - **Built 2026-11-30 (f5656b8, 52ed117).** Subtitle: "Spend your money at the merchant (the square with the coin)." -> "The merchant is always in room 9. Spend your money there." The hover starts "Merchant: always in room 9." The merchant node is no longer dimmed and has a `#ffd23f` outline. "Gold ring" -> "Bright ring". The blocked removal price is grey (new price mode "blocked"). Remaining: the pickable-merchant capture, moved to the playtester.
  - **Goal:** a new player sees from the map alone that every act's merchant is in room 9 and can plan a route to it.
  - **Acceptance:**
    1. The map says it in words: the merchant hover line, the subtitle or the legend says the merchant is always in room 9 (for example "Merchant: always in room 9. Spend your money there.").
    2. The merchant node is easy to spot while it can't be picked yet: brighter or outlined, not the dimmest node on the map. Other node types keep their look.
    3. The legend's "Gold ring: you are here" uses a colour-neutral word (for example "Bright ring: you are here"), because "gold" now reads as money. This reverses game-lead's MER1-C call (DECISIONS 2026-11-30).
    4. At minimum deck, the "Remove a card" tile greys out its `$50` price while it shows "No card can go."
    5. Before and after captures at 1152x648 and 1366x768 in `docs/playtests/img/ux1e/` (map with the merchant, merchant at minimum deck). Hashes and the map-on golden are unchanged; `mer1_qa_test` still passes.
  - **Files likely:** `data/run.json` (map and merchant text), `src/ui/MapScreen.gd`, the map node drawing, `src/run/RunMerchant.gd` or the merchant panel, map and merchant UI tests.
  - **GDD:** §9 (room-9 merchant), §4a (money).
  - Then qa (targeted suites plus the map and merchant UI suites), a playtester smoke check, docs pass, close.
- [x] **META0, the meta design pass (game-lead, docs only). Proposed 2026-11-30: `docs/META.md`. CLOSED 2026-12-02: D58 = A, D59 = A, D60 = B, plus the director's trade-off rule (spend cap per tree, exclusive splits), applied to GDD §8 and §14 and META.md.** Shares 10 / 20 / 40 per boss, trees of 30-40 nodes (node costs 10 / 30 / 60, notables built from relic rules), Company Benefits as the account layer, `profile.json` version 2 with test isolation, and slices META1-6. Waits on the director: D58 (who can spend what), D59 (shares are the points), D60 (anything beyond bosses). Done when they're answered and the GDD §8 and §14 text (META.md §9) is applied.
- [x] **META1, shares are earned and saved (game-lead brief 2026-11-30; META.md §2, §6, §7). gameplay-dev sitting (under 120 tool calls), then ux-designer for the screen lines. `safe to chain`. CLOSED 2026-11-30: gameplay-dev 2c7c6ea, 241a002; ux 501c6e7, d66869c, follow-up 86a690a (the HQ hint); qa PASS 00f9f36 (+ map3_ux fix 155f2f1); smoke 6ce7902; docs pass 8c06c02; tag `playtest-2026-11-30-META1`.** It doesn't depend on D58-D60 and tunes nothing in a run. Nothing spends shares yet.
  - **Goal:** every real run banks company shares at each boss kill into the saved profile, and the player sees what they earned.
  - **Acceptance (gameplay-dev):**
    1. **Data:** a new `meta` block in data (for example `data/meta.json`, validated like the other data): `shares_per_boss` `{mini_boss_act1: 10, mini_boss_act2: 20, final_boss: 40}`. Values come only from data.
    2. **Profile version 2** (`user://profile.json`, `PlayerProfile`). It keeps `runs_finished` and adds:
       - `shares_wallet`;
       - `shares_earned` `{total, by_class: {}, by_element: {}}`;
       - `bosses_defeated` `{mini_boss_act1, mini_boss_act2, final_boss}`;
       - `elites_defeated` `{by_class: {}, by_element: {}}` (counted only; earns nothing now, for D60);
       - `benefit_ranks: {}` (empty, reserved).
       - A version 1 file migrates with zeros and keeps `runs_finished`. A bad file behaves as today (ignored, `.bak` on the next write).
    3. **Banking:** shares are added **at the boss kill**, once per run and boss. A save and resume, a double signal or a scene swap can't pay twice: store a per-run "paid" marker in the run save. Elites are counted at the kill the same way. The class comes from the run. The element comes from the run's element value, which is `fire` for every run today (META.md §4). Use what exists; if no element field exists, record `fire` from one named constant.
    4. **Who earns:** only launches that may write the real profile (`LoadoutSession.default_files_allowed()`, the same gate as `runs_finished`). Any debug flag (`--class=`, `--deck=`, `--run-room=`, scenarios, sims, headless, scripts) earns nothing. `--profile-path=` scratch files work for tests and captures, as today.
    5. **Exposed for the UI:** the shares earned this run (per boss) and the wallet total, readable by the game-over/victory screens and the act-transition screen.
    6. **Tests:** v1 -> v2 migration; the bad-file path; banking at each boss tier with the data values; no double pay across save and resume; elites counted; a gated launch earns nothing and writes nothing. **Must hold:** with a populated v2 `profile.json` on disk, the four hashes (3172486861 / 916264160 / 2427461800 / bot `-Rooms 20 -Seed 3` 3476063471) and the map-on golden 3529191576 are unchanged. Show it by a test or a recorded run.
  - **Acceptance (ux-designer, after gameplay-dev):**
    - The act-transition screen shows "+N shares" when a mini-boss paid.
    - The game-over and victory screens show the shares earned this run, one line per boss, and the wallet total.
    - Use the game's dry office tone (shares "redistributed back to the company employees").
    - Before and after captures at 1152x648 and 1366x768 in `docs/playtests/img/meta1/` (use `--profile-path=` scratch files so the gate allows it).
  - **Out of scope:** spending, trees, HQ screen, Benefits, loadout element field (META2+).
  - **Files likely:** `src/loadouts/PlayerProfile.gd`, `src/loadouts/LoadoutSession.gd`, the run controller's boss-kill and elite-kill points, `src/run/RunSave.gd` (paid marker), `data/meta.json`, the end and act screens, new tests.
  - **GDD:** §8 (company shares, director 2026-11-29), §9 (acts and bosses).
  - Then qa (full suite in the background, plus the isolation check), a playtester smoke check (end-screen lines, and a real windowed run banks shares), the docs pass, close, and the tag `playtest-YYYY-MM-DD-META1`.
- [x] **TL6, tools sitting: capture and test-runner fixes (game-lead, 2026-12-02, from STATE Known issues: META1 smoke, META1 ux, TL5 and the 2026-11-30 full-suite accidents). One gameplay-dev sitting, under 100 tool calls. `safe to chain`. CLOSED 2026-12-02: built a355745, 7f28284, follow-up 9db17a3 (`-?` had still started the full suite), qa PASS (no commit; 104 cases in 9 suites), docs pass 73297c8 + ea5234f; no tag (no player-visible change).** Tools only; no game rule, feel, balance or player-visible changes. It runs while D58-D60 wait.
  - **Goal:** the capture and test tools do what their names say, so agents stop working around them.
  - **Acceptance:**
    1. **`-Preset` + `-Extra` merge.** In `tools/capture_screenshot.ps1`, an explicit `-Extra` adds to the preset's own extras instead of replacing them. Where both give the same `--flag=`, the explicit value wins. Document this in the script's usage line. Add a way to get the old behaviour only if it's trivial (for example `-ReplaceExtra`); otherwise skip it.
    2. **A `game_over_shares` preset** in `tools/capture_presets.json`, from the META1 recipe (86a690a): `--run-hp=1` with the `act_transition` flags, `-Actions "6.6:ui_accept,8.0:ui_accept"`, `-After 60`, and a `--profile-path=` scratch file under `user://` or the scratchpad. It must never touch the real `user://profile.json`. If the preset format can't hold `-Actions` or `-After`, add those fields to the format and have the script read them.
    3. **`tools/run_tests.ps1 -Suite <name>`** runs one suite (`res://tests/unit/<name>_test.gd`; accept the name with or without `_test`/`.gd`). An unknown parameter, `-h` or `-?` prints usage and exits non-zero **without** starting the full suite. Plain `run_tests.ps1` still runs everything, as today.
    4. **Guard test for screen-naming presets without `node_type`.** Extend `tl5_presets_test.gd` (or a new `tl6_presets_test.gd`) so every preset whose name promises a screen is checked: the list in STATE Known issues (`map_start`, `map_mini_boss`, `map_act2`, `map_beat_skip`, `mini_boss_act*`, `final_boss_act3`, `act_transition*`, `reward_screen`, `bd2_relic_*`, `sacrifice_giveup`, `curse_hud`, and the new `game_over_shares`). Either give each a `node_type` (or `room`/`act` expectation) the test resolves headless, or, where a preset can't be resolved that way, an explicit `"unchecked_reason"` the test requires. A preset that is simply stale (README calls `map_beat_skip` stale) is fixed or removed, and you say which.
    5. Hashes are unchanged: wave 3172486861 / 916264160 / `-Plan` 2427461800, bot sim `-Rooms 20 -Seed 3` 3476063471, map-on golden 3529191576.
  - **Must hold:** no agent or test writes the director's real `user://profile.json`; use `--profile-path=` scratch files. Don't run the full suite yourself (about 21 min); run the touched suites one at a time with the new `-Suite`, and leave the full run to qa.
  - **Out of scope:** the ScreenshotCapture clock restart on a scene swap, wall-clock test waits, watch-mode `-Scale 4`, `run_tests.ps1` job-guarding (take it only if it's a few lines), and `meta1_test`'s real-profile read (that's META2's).
  - **Files likely:** `tools/capture_screenshot.ps1`, `tools/capture_presets.json`, `tools/run_tests.ps1`, `tests/unit/tl5_presets_test.gd` or a new test.
  - **Hand-back:** commits, the suites run and their counts, which presets got a type and which an `unchecked_reason`, any preset removed, new commands for the README, and a `Remaining:` list if you stop early.
  - Then qa (targeted suites, a `-Suite` check, a `game_over_shares` capture against a scratch profile, the hashes), docs pass, close. No playtester run and no tag: no player-visible change.
- [x] **META1b, elite severance (game-lead brief 2026-12-02; D60 = B; META.md §2). gameplay-dev sitting (under 80 tool calls), then ux-designer for the screen line. `safe to chain`. CLOSED 2026-12-02: gameplay-dev 934c8f6; ux 98b429b; qa PASS 5336446 (3034 in 230, 0 failures); smoke fe156c9, no blocker; docs pass ab6ad2b; tag `playtest-2026-12-02-META1b`. Eyes 72 expired at this close, default kept.** (between-run currency only; nothing in a run changes, and nothing spends shares yet).
  - **Goal:** each elite beaten in a real run banks a small severance in shares, and the player sees it.
  - **Acceptance (gameplay-dev):**
    1. **Data:** `data/meta.json` gains `shares_per_elite: 3`, validated like `shares_per_boss`. Values come only from data.
    2. **Banking at the elite kill,** once per run and elite, reusing META1's elite marker (`a<act>_r<room_index>`, `_event` for elite-tier event fights) as the paid marker. Same order as bosses: marker first, then the profile pays. Severance adds to `shares_wallet`, `shares_total`, `by_class` and `by_element`. Kills counted before this slice are not back-paid.
    3. **Same earn gate as META1** (`LoadoutSession`): debug launches, scenarios, sims, headless and scripts earn nothing; `--profile-path=` scratch files work.
    4. **Exposed for the UI:** this run's elites paid and their total, next to the per-boss lines.
    5. **Fix `meta1_test.test_a_named_scratch_profile_earns_into_that_file_only`** so it compares against a scratch file and never reads the real `user://profile.json` (STATE Known issues).
    6. **Tests:** banking at an elite with the data value; no double pay across save and resume; an elite-tier event fight pays and a normal one doesn't; a gated launch earns nothing. **Must hold:** the four hashes (3172486861 / 916264160 / 2427461800 / bot `-Rooms 20 -Seed 3` 3476063471) and the map-on golden 3529191576 are unchanged.
  - **Acceptance (ux-designer, after gameplay-dev):** the act-transition screen and the game-over and victory screens add one severance line when elites paid, for example "Severance: 2 elites, +6 shares", in the same dry office tone as the boss lines. Before and after captures at 1152x648 and 1366x768 in `docs/playtests/img/meta1b/`, using the `game_over_shares` preset or another `--profile-path=` scratch file.
  - **Must hold for every agent:** never read or write the director's real `user://profile.json`. Use `--profile-path=` scratch files. Run touched suites with `tools/run_tests.ps1 -Suite`; qa runs the full suite.
  - **Out of scope:** trees, spending, the HQ screen, Benefits.
  - **Files likely:** `data/meta.json` and its validator, `src/loadouts/MetaShares.gd`, `src/loadouts/PlayerProfile.gd`, the elite-kill point in the run controller, the act and end screens, `tests/unit/meta1_test.gd` and a new test.
  - **GDD:** §8 (how shares work, D60 = B).
  - Then qa (targeted suites and the full suite in the background), a playtester smoke check (the severance line shows, and a windowed run with a scratch profile banks it), the docs pass, close, and the tag `playtest-YYYY-MM-DD-META1b`. Eyes 72 expires at this close (the first playable slice after META1), and it covers the new line too.
- [x] **META2a, the passive tree format, with caps and choice groups (game-lead brief 2026-12-02; META.md §3, §3a, §4, §8). One gameplay-dev sitting (under 120 tool calls). `safe to chain`. CLOSED 2026-12-02: gameplay-dev 9588f5b, 615fdb5, 8502f7f, 20938ee, D1 fix c019eae; qa PASS 84b8dd2 (3078 in 234, 0 failures; +24 qa cases); docs pass 550294c; no tag (nothing player-visible).** (an empty allocation changes nothing; no UI yet).
  - **Goal:** a tree is data, an allocation is checked against the director's trade-off rules, and an allocated loadout's passives apply at run start.
  - **Acceptance:**
    1. **Tree format** (`data/trees/<id>.json`, one per class and element): nodes with `id`, `kind` (`start`, `small`, `notable`, `keystone`), `cost`, `links` (adjacent ids), an optional `choice_group`, and an effect. Smalls use `StatModifiers` entries on existing stats. Notables and keystones use the relic rule format (BUILD_DEPTH §4.2). The tree has `spend_cap_pct`. Costs default 10 / 30 / 60 (data).
    2. **Tree validator** (fails the data load like the other validators): links resolve and are two-way; every node is reachable from `start`; `spend_cap_pct` is 50-75; the cap is below the tree's full cost; a `choice_group` has 2 or more nodes; a notable or keystone doesn't copy a relic's rule exactly (META.md §8).
    3. **Allocation check** (a pure function, reused later by the HQ screen): an allocation is legal only when every node links to `start` through owned nodes, no `choice_group` has two owned nodes, each tree's spend is at most its cap, and the total is at most the loadout budget (wallet minus Benefits, META.md §4; Benefits are 0 until META5). Each rejection names the rule it broke.
    4. **Stored in the loadout's `passive_allocation`** (reserved, version 1). Bump its version and migrate if the shape changes. An old empty field loads as no nodes.
    5. **Applied at run start:** a legal allocation's smalls go into the run's stats once, and its notables and keystones become run rules. **Notables are not relics:** they don't count toward the 20-relic cap, the act summary's "relics: N", any relic-count trigger or the sim's relic medians. A saved and resumed run keeps the power it started with. An illegal allocation applies nothing and logs why.
    6. **A small test tree** (about 8 nodes: start, smalls, a 2-way choice group, a notable, a keystone) in test data, not shipped. The real Rogue tree is META2b.
    7. **Debug flag** `--passives=<tree>:<node>+<node>` for captures and tests. It counts as a debug launch, so it earns nothing.
    8. **Tests:** validator rejections (each rule); allocation rejections (cap, choice group, adjacency, budget); apply-at-start for a small, a notable and a keystone; notables leave every relic count unchanged; save and resume. **Must hold:** with no allocation, the four hashes and the map-on golden are unchanged, and sims run on an empty account.
  - **Must hold for every agent:** never touch the real `user://profile.json`. Use `-Suite` for touched suites; qa runs the full suite.
  - **Out of scope:** the Rogue, Wizard and Fire tree content (META2b, META4), the HQ screen and respec UI (META3), Benefits (META5), the loadout element field (META3).
  - **Files likely:** `data/trees/`, a new tree loader and validator next to `src/loadouts/MetaShares.gd`, `src/loadouts/LoadoutCheck.gd` (`passive_allocation`), the run-start stat path (`StatModifiers`), the relic rule hooks, new tests.
  - **GDD:** §8 (trees force trade-offs, shares are the points, passive choices belong to loadouts).
  - **Hand-back:** commits, suites run and their counts, the final `passive_allocation` shape, and a `Remaining:` list if you stop early.
  - Then qa (targeted suites, full suite in the background, the hashes), docs pass, close. No playtester run and no tag: nothing player-visible.
- [x] **META2b, the Rogue tree (game-lead brief 2026-12-02; GDD §8 "Trees force trade-offs"; META.md §3, §3a; BUILD_DEPTH §5 and §9a). One gameplay-dev sitting (under 100 tool calls). `safe to chain`. CLOSED 2026-12-02: gameplay-dev 8a3033c, fix d5edf42 (`buff` `refresh`); qa FAIL ab7be2f then PASS 9b6a6e7 (3135 in 238, 0 failures); playtest b300a72, no blocker (bot-driven); docs pass 47e9944; tag `playtest-2026-12-02-META2b`. Tuning waits on the director's play (eyes 73).** (it applies only with an allocation, and none exists outside `--passives` until META3's HQ screen).
  - **Goal:** the first real tree. A Rogue player has real choices: which archetype to push, which side of each fork, which one keystone.
  - **Shape (data, `data/trees/rogue.json`, `scope: "class"`, `owner: "rogue"`, `spend_cap_pct: 60`):**
    - **About 30 nodes:** a start node, then four branches from it, each about 6-8 nodes.
      1. **Hit and Run** (BUILD_DEPTH R-B): Movement and Attack: Single.
      2. **Bleed Out** (R-C): Bleed.
      3. **Grudge Brawler** (R-D): light and heavy attacks.
      4. **Survival:** max HP, armor and Recovery cooldown, the generic branch any build dips into.
    - Kindling (R-A) is Fire's, so it belongs in the Fire tree (META4), not here. The director wants physical Rogue builds that aren't trapped in Fire (BUILD_DEPTH §9a).
    - Each branch: 2-3 smalls, then a **fork that is a `choice_group` of 2** (two different takes on the archetype, for example Bleed "deeper stacks" against "faster ticks"), then a notable on each side.
    - **Two keystones in one `choice_group`** at the far ends of two different branches, so a build takes at most one.
    - Costs from `node_costs` (10 / 30 / 60). Full cost about 600, so the cap is about 360.
  - **Effects:**
    - **Smalls** use existing stats only (`damage_mult`, `max_hp`, `move_speed`, `armor`, `slot_cooldown.<slot>`, and `status_max_stacks.bleed` or the status damage stats where they exist).
    - **Notables and keystones** use the relic rule format with existing trigger events. Add a new hook only if a notable can't be built otherwise; keep it to at most one, and say why.
    - **Small sizes:** about +4% damage, +1-2 max HP, -3% slot cooldown, +2% move speed.
    - **Notables and keystones are worth about one tier 1-2 relic.** A keystone is a rule change with a real cost, for example "your Heavy has no cooldown meter but deals 30% less".
    - Names and rule text use the game's dry office tone. The story role is dormant, so these are placeholders.
  - **Acceptance:**
    1. The tree loads and passes the META2a validator. No node copies a relic's rule.
    2. **The trade-off holds, checked with `PassiveAllocation.check` in a test:**
       - a sensible capped build for each of the four branches is legal;
       - owning both keystones is rejected by `choice_group`;
       - owning both sides of any fork is rejected;
       - a build that tries to take the whole tree is rejected by `cap`;
       - no allocation within the cap reaches every notable.
    3. Each notable and keystone fires in a headless run via `--passives=rogue:...`. A test per kind is enough, not one per node.
    4. **Must hold:** with no allocation, the four hashes and the map-on golden are unchanged, and the SIM rows don't move (sims run on an empty account).
    5. **Readable:** `tools/` or a test prints the tree as a list (id, kind, cost, links, group, rule text), so qa and the director can read it without a UI. Commit that listing as `docs/playtests/rogue_tree_v1.txt`.
  - **Must hold for every agent:** never touch the real `user://profile.json`. Use `-Suite`; qa runs the full suite.
  - **Out of scope:** the HQ screen (META3), Wizard and Fire trees (META4), balance measurement of an upgraded account (META6).
  - **Files likely:** `data/trees/rogue.json`, perhaps one relic-rule hook in the relic trigger code, new tests.
  - **Hand-back:** commits, the node list summary (branches, forks, keystones, full cost, cap), any new hook and why, suites and counts, hashes, judgment calls, and a `Remaining:` list if you stop early.
  - Then qa (targeted suites, full suite in the background, the hashes, a read of the tree listing for overlaps and anything that breaks the run), a playtester run with a capped Bleed allocation via `--passives` (does it feel like a build?), the docs pass, close, and the tag `playtest-YYYY-MM-DD-META2b`.
- [x] **META3, the HQ screen: spend shares on the trees (game-lead brief 2026-12-03; META.md §3a, §4, §7; GDD §8). CLOSED 2026-12-03: gameplay-dev aac7782, 6b49f49, D1 fix 6b3bf20; ux 10b20a0..a3e68c8; qa PASS 31d5fee (3199 in 240, 0 failures); playtest 684011c, no blocker; docs pass d9ae1f1; tag `playtest-2026-12-03-META3`. Eyes 73 expired at this close, default kept; eyes 74 added. One slice in two sittings: META3a (gameplay-dev, under 100 tool calls), then META3b (ux-designer, under 120). One qa review, one playtest, one docs pass, one close and one tag (`playtest-YYYY-MM-DD-META3`) after 3b. `safe to chain`: it adds UI and tunes nothing.**
  - **Why one slice, not two:** eyes 73 expires "at META3's close, when you can see the tree on screen". If 3a closed on its own, eyes 73 would expire before any screen exists.
  - **Why gameplay-dev goes first** (META.md §10 says ux, then gameplay-dev): CLAUDE.md's loop has gameplay-dev expose the data and ux build on it. The HQ's rules are already pure functions (`PassiveAllocation.check`/`can_add`), so ux has nothing to lay out until 3a exposes node states.
  - **Goal:** after a run, the player opens HQ, sees the wallet and the chosen loadout's class and element trees, buys and refunds nodes within the cap and the choice groups, respecs for free, and the next run starts with those passives.
  - **Acceptance, META3a (gameplay-dev; data, wiring and tests, no screen):**
    1. **Loadout `element` field.** A loadout entry gains `element` (a pool id). An entry without it loads as its class's `element_pool` (`fire` for both classes today), and an old `loadouts.json` still passes `entry_problems`. The validator accepts only elements the class allows (only `fire` exists). Bump the loadout version if the shape needs it, and migrate.
    2. **The run records its element.** It comes from the loadout and is kept in the run save. `MetaShares.run_element` reads it instead of the `DEFAULT_ELEMENT` constant. A pre-META3 save resumes as its class's element. Shares are banked by element and passives get their scope context from this value.
    3. **An HQ model** (pure over plain data, next to `PassiveAllocation`) for one loadout and the profile. It returns:
       - the wallet, the budget (wallet minus Benefits, which are 0 until META5), the total spent and the budget left;
       - per tree: the spend, the cap, the full cost, and every node's state: `owned`, `buyable`, or `blocked` with the rule from `can_add` as the reason (`choice_group`, `cap`, `budget`, `adjacency`);
       - `buy(tree, node)`, `refund(tree, node)`, `respec_tree(tree)` and `respec_all()`, each returning the new allocation or the rule it broke.
    4. **Refund rule:** a node can be refunded only if `check` still passes with it removed. Otherwise it's not refundable, and the reason is "other picks depend on it". This reuses the existing rules and needs no new rule set.
    5. **No tree yet.** A loadout whose class or element has no tree (Wizard and Fire today; both come in META4) gets a clean "no tree yet" state per tree, not an error. A Wizard loadout is the common case here, not an edge case.
    6. **Stale allocations.** If a stored allocation no longer passes `check` (eyes 73 will probably change the Rogue tree), the model reports it as illegal, with the rules it broke, and offers a reset of that tree. Run start keeps META2a's rule: drop the passives, warn, start the loadout.
    7. **Saving.** Each change is written to that loadout's `passive_allocation` through `LoadoutStore`, so nothing is lost on a crash. Debug and headless launches use the in-memory store unless `--loadouts-path=` names a scratch file, as today.
    8. **Optional layout hint.** The tree validator accepts an optional node key `ui_pos: [x, y]`, numbers only, so ux can place nodes by hand if an automatic layout reads badly. It's optional on every node, and the shipped tree doesn't need it.
    9. **A seeded scratch profile for captures and play:** a way to start with a scratch profile and loadouts file holding about 400 shares (a fixture copied to `user://tests/...` by the capture script, or a debug flag that works only with a named `--profile-path=`). It must never write the real profile or loadouts. Add a capture preset `hq_rogue` that opens HQ for a Rogue loadout with that wallet (or, if HQ has no entry point yet, give the preset an `unchecked_reason` until 3b adds one).
    10. **Per-act elites for the act screen** (META1b nit): expose this act's elites paid and their total next to the existing run totals, so the act screen can show this act only.
    11. **Tests:** element migration and validation; run element in save and resume; each node state and its reason; buy, refund (allowed and refused), respec tree and all; no-tree state; a stale allocation reported and reset; saving to a scratch loadouts file; `ui_pos` accepted and a bad one rejected; per-act elites. **Must hold:** the four hashes (3172486861 / 916264160 / 2427461800 / bot `-Rooms 20 -Seed 3` 3476063471) and the map-on golden 3529191576 are unchanged, and sims run on an empty account.
  - **META3a built 2026-12-03** (gameplay-dev aac7782, 6b49f49; 28 new cases in `meta3a`, touched suites green, the hashes and the golden unchanged). `HqModel` in `src/loadouts/HqModel.gd`; fixtures `tests/fixtures/hq/`; `tools/seed_hq_scratch.ps1`; preset `hq_rogue` (an `unchecked_reason` until 3b adds an entry point). Next: ux META3b.
  - **Acceptance, META3b (ux-designer, after 3a; it builds on 3a's model):**
    1. **The HQ screen** for one loadout: the wallet, the budget left, and per tree a spend-against-cap bar. The class tree and element tree are shown together or as two tabs, whichever reads better. A tree with no data shows a dry "no tree yet" panel.
    2. **The tree view:** nodes drawn by kind (start, small, notable, keystone) with their links; owned, buyable and blocked look clearly different, and not by colour alone. Nodes in a lost choice group are greyed, not hidden (META.md §3a). Hover or focus shows the name, cost, rule text and, if blocked, the reason in plain words. Click to buy, click an owned node to refund. "Respec tree" and "Respec all" buttons, free and without a confirm step (respec is free). A stale allocation shows its notice and a reset button.
    3. **Layout:** about 30 nodes must fit at 1152x648 without pan or zoom. Add pan and zoom only if they don't (META.md §7). Lay out from the graph automatically, or use `ui_pos` in the data if that reads better (ux may edit `ui_pos` values in `data/trees/rogue.json`, and nothing else in it).
    4. **Entry points:**
       - from the start screen, for the focused loadout;
       - from the game-over and victory screens, for the loadout just played, then on to the start screen.
       - Replace the `ui.shares.hint` line ("spending isn't built yet") with the button or a line that points to HQ.
       - Keyboard and controller focus work like the other menus. Esc goes back.
    5. **META1b nits:** the act screen's severance line shows this act's elites only, and the end rows say "+N shares", not a bare "+N".
    6. **Tone:** the game's dry office voice ("HQ", "Budget", "Respec: HR has approved your reorganisation"). Placeholder text, since story is dormant.
    7. **Captures** at 1152x648 and 1366x768 in `docs/playtests/img/meta3/`: an empty Rogue tree with 400 shares, a capped Bleed build with a lost fork and keystone visible, a Wizard loadout's "no tree yet", the start-screen entry, and the end-screen entry. Use the `hq_rogue` preset or other scratch files only.
    8. Touched UI tests green; the hashes unchanged (no run rule changes).
  - **META3b built 2026-12-03** (ux 10b20a0, d07c925, fd529a2, f34618f, a3e68c8; `meta3b` 35 cases; touched suites green; hashes unchanged). Auto layout (31 nodes fit at both sizes, no pan or zoom); class and element tabs; shapes by kind, tick/plus/padlock/cross by state. Entries: start screen "HQ: <loadout>", game-over and victory "HQ: spend your shares"; `--open-hq=<n>`; presets `hq_rogue`, `hq_rogue_bleed`, `hq_wizard`, `hq_rogue_start`, `hq_game_over`. Open for qa: `--open-hq=` is not in `RunSave.DEBUG_FLAG_PREFIXES`; the victory button was never rendered; the game-over stack overlaps the card hand at 1152x648 (older). Next: qa.
  - **qa PASS 2026-12-03** (31d5fee; `docs/reviews/2026-12-03-meta3-qa.md`). Full suite 3199 in 240, 0 failures (3204 in 241 with `meta3_qa_test`, 1 skipped); hashes and golden unchanged; real files untouched; victory button rendered. D1 (non-blocking, fixed before the playtest): `--open-hq=` missing from `RunSave.DEBUG_FLAG_PREFIXES`. Nits N1-N5 in the review. D1 fixed 6b3bf20 (`--open-hq` is a debug flag; the regression case unskipped; meta3_qa 5, meta3a 28, meta3b 35, threed_c 31, tl5_presets 9, all green). Next: playtester.
  - **Playtest 2026-12-03, no blocker** (684011c; `docs/playtests/2026-12-03-meta3.md`). Passives bought in HQ arrive in a real windowed run (max HP +2, and +4 for the capped Bleed build); purchases persist. S2: nothing says what shares or the cap are for, and small nodes show no name (F1); "no tree yet" tabs look half-built (F2); the start-screen HQ button is thin, and focus lands on it after Esc (F3); the screen is a clean shop but not yet exciting, with no build summary, two easy-to-misread wallet lines and a jumpy focus order (F5-F7). These go to a META3c ux polish sitting. Next: docs pass.
  - **Must hold for every agent:** never read or write the director's real `user://profile.json` or `user://loadouts.json`; use `--profile-path=` and `--loadouts-path=` scratch files. Run touched suites with `tools/run_tests.ps1 -Suite`; qa runs the full suite. After a new `class_name` file, run `godot --headless --path . --import --quit` before captures.
  - **Out of scope:** Company Benefits and player level (META5), the Wizard and Fire trees (META4), any tree tuning (eyes 73, `needs your play first`), picking an element other than Fire (none exists), and the buff-stacking `refresh` fix.
  - **Files likely:** `src/loadouts/LoadoutCheck.gd`, `LoadoutStore.gd`, `LoadoutDraft.gd`, `PassiveAllocation.gd`, `PassiveTree.gd` (`ui_pos`), `MetaShares.gd`, `src/run/RunState.gd` and the run save, the run controller's per-act elites, a new HQ model in `src/loadouts/`, `tools/capture_presets.json`; for ux a new `src/ui/HqScreen.gd` (and a tree view), `StartScreen.gd`, `GameOverScreen.gd`, `ActScreen.gd`, `ShareText.gd`, and the UI strings in `data/`.
  - **Hand-back (each sitting):** commits, suites and counts, the hashes, the HQ model's API (3a), the layout choice and capture list (3b), judgment calls, and a `Remaining:` list if you stop early.
  - Then qa (targeted suites, the full suite in the background, the hashes, a check that no path touches the real profile or loadouts, a scratch-file buy-refund-respec round trip that a new run then uses), a playtester run (open HQ with 400 shares, build a Bleed Rogue, play it, and check the passives arrive; also the smoke check), the docs pass, close, and the tag. Eyes 73 expires at this close.
- [x] **META3c, HQ polish from the META3 playtest. CLOSED 2026-12-03: gameplay-dev eb98ed5; ux beb820b, D1 fixes bcff89c + 50b15a6; qa PASS 302462c (3223, 0 failures); smoke fa7c494, no blocker; docs pass 6ea6932; tag `playtest-2026-12-03-META3c`. Eyes 74 expired at this close, defaults kept (and built).** (game-lead brief 2026-12-03; `docs/playtests/2026-12-03-meta3.md` F1-F3, F5-F7; qa N2-N4). A gameplay-dev micro-sitting (under 25 tool calls), then one ux-designer sitting (under 80). `safe to chain`: display and tools only, nothing in a run changes.** Eyes 74 (its defaults are what this brief builds) expires at this close.
  - **gameplay-dev first (tools and logs only):**
    1. A run-start log line when passives apply: "Passives applied: <tree> <n> nodes (<spend> shares)", or the existing warning when they're dropped. Testers can then confirm passives without a side effect.
    2. A named `--profile-path=` or `--loadouts-path=` whose parent folder doesn't exist, or that can't be read, logs a clear warning naming the path (the playtester's bash-path trap). It still falls back as today.
    3. qa N3: `tools/ux_capture.gd` act modes also set a scratch loadouts path.
  - **gameplay-dev part built 2026-12-03** (eb98ed5; `meta3c` 4 cases, meta3a/meta2a_apply/meta3_qa green; hashes unchanged). Log line `Passives applied: <tree> <n> nodes (<spend> shares)`; `LoadoutSession.path_warning` on a missing parent folder; `ux_capture.gd` act modes use a scratch loadouts path.
  - **ux-designer:**
    1. **F1:** one short line on the screen that says what shares buy and what the cap means (eyes 74 default: say it in words). Small nodes show a short stat label (for example "+4% dmg") next to or under the cost, if it fits at 1152x648; otherwise on focus only, and say which.
    2. **F5, a build summary panel:** what this loadout's picks add up to (stat totals and the notable or keystone names), updated on each buy, refund or respec.
    3. **F6:** one clear wallet readout instead of two easy-to-misread lines (for example "400 shares, 90 spent on this loadout").
    4. **F3:** the start-screen HQ button reads as a button at a glance. After leaving HQ, focus returns to the row that opened it, not the HQ button.
    5. **F7:** keyboard and controller focus in the tree moves by layout (left/right along a branch, up/down between lanes), with no jumps.
    6. **F2:** keep "no tree yet" (eyes 74 default), but make the tab read as "coming later" rather than broken (a dimmed tab and a one-line note).
    7. Captures at 1152x648 and 1366x768 in `docs/playtests/img/meta3c/` (scratch presets only), and touched tests green.
  - **ux part built 2026-12-03** (beb820b; `meta3c_ux` 15 cases; meta3b/meta3a/meta3c/tl5_presets green). Small nodes always show a stat label; one-line cap explainer; "Your build" panel (summed modifiers, 8 lines then "and N more"); one wallet line; bigger start-screen HQ button and focus return; layout-following focus; dimmed "Coming later" tab. Captures `docs/playtests/img/meta3c/`. ux's `-Plan` run printed 1873106935 with and without its change (probably a different invocation); qa checks all hashes with the README commands. Next: qa.
  - **qa PASS 2026-12-03** (302462c; `docs/reviews/2026-12-03-meta3c-qa.md`). Full suite 3223, 0 failures, 20 min 40 s (3228 with `meta3c_qa_test`); all hashes match the README commands (ux's `-Plan` figure came from another invocation, D2). The summary totals match the run. `Passives applied: rogue 20 nodes (310 shares)` seen live. D1 (non-blocking, fixed before the playtest): "and N more stats" hid the keystone's -31% light and heavy damage. D1 fixed bcff89c, then 50b15a6 (a penalty is what's bad for the player: `ui.hq.lower_is_better` in `data/run.json`; penalties first and never folded; meta3c_ux 18, meta3c_qa 5, meta3b 35 green). Next: playtester smoke.
  - **Smoke 2026-12-03, no blocker** (fa7c494; `docs/playtests/2026-12-03-meta3c.md`). F1, F3, F5, F6 fixed; F2 fixed for the Rogue; F7 better (a full walk and a controller untested); F4 unchanged (out of scope). New S3 notes went to STATE Known issues. "Clear and promising, not yet exciting": no buy feedback, and the Wizard's HQ is empty until META4.
  - **Must hold:** never touch the real `user://profile.json` or `user://loadouts.json`; the hashes and golden unchanged; touched suites with `-Suite`; qa runs the full suite.
  - **Out of scope:** tree numbers (waits on the director's play), Benefits (META5), the game-over overlap at 1152x648 (older, qa N1; take it only if it's a few lines), the Wizard and Fire trees (META4).
  - Then qa (targeted suites, full suite in the background, the hashes), a playtester smoke check of HQ, the docs pass, close, and the tag `playtest-YYYY-MM-DD-META3c`.
- [x] **META4, the Wizard and Fire trees, plus HQ buy feedback. CLOSED 2026-12-04: gameplay-dev ba0c101, 2e28586; ux ffdba71, 7d7726c; qa FAIL 869cb64, fix d52ac0f, PASS 37832cf; smoke 00228a0, no blocker; rename 5957d1e; docs pass 3316d77; tag `playtest-2026-12-04-META4`.** (game-lead brief 2026-12-04; META.md §3, §3a, §10; GDD §8 "Trees force trade-offs"; BUILD_DEPTH §5, §14). One slice in three sittings: META4a (gameplay-dev, the Wizard tree, under 80 tool calls), META4b (a fresh gameplay-dev, the Fire tree, under 80), then META4c (ux-designer, under 60). One qa review, one smoke check, one docs pass, one close and one tag (`playtest-YYYY-MM-DD-META4`) after 4c. `safe to chain`:** new trees apply only with an allocation, so nothing the director has played changes. Tree numbers get tuned after his play, like the Rogue's.
  - **Goal:** a Wizard loadout's HQ has two real trees (Wizard and Fire), and a Rogue loadout gets the Fire tree next to its Rogue tree. Each tree has real choices: which archetype, which side of each fork, which one keystone.
  - **Already wired (checked 2026-12-04):** `PassiveStart.apply` and `HqModel` read the loadout's class tree and element tree (`scope: "element"`, context `{character_id, element}`). `--passives=<tree>:<node>+<node>;<tree>:...` takes any loaded tree id. So both trees are data plus tests, unless a notable needs a hook.
  - **Shape (both trees match the Rogue's):** about 31 nodes; full cost about 560 (`node_costs` 10 / 30 / 60); `spend_cap_pct: 60`. A start node, then 3-4 branches of 2-3 smalls, then a **fork that is a `choice_group` of 2**, then a notable on each side. **Two keystones in one `choice_group`** at the far ends of two different branches.
  - **META4a, `data/trees/wizard.json`** (`scope: "class"`, `owner: "wizard"`). Branches:
    1. **Thesis** (W-B): Charge and Attack: Single.
    2. **Departure Lounge** (W-C): Movement (blink), and area hits right after a blink.
    3. **Ward** (W-D as shipped): armor, the Utility slot, standing your ground. **No melee and no light/heavy attack replacement:** the spellblade is the Battlemage subclass (D56 = A, GDD §6), and a subclass passive isn't a tree node (META.md §1).
    4. **Tenure** (survival): max HP, armor, Recovery cooldown, the generic branch any build dips into.
    - Controlled Burn (W-A) is Fire's, so it goes in the Fire tree, as Kindling did.
  - **META4b, `data/trees/fire.json`** (`scope: "element"`, `owner: "fire"`). **Both classes use it** (every run is Fire, and Fire cards are in both pools), so no node leans on one class's attacks or cards. Branches:
    1. **Kindling** (R-A): Burn stacks, Burn ticks, damage to Burning enemies.
    2. **Controlled Burn** (W-A): Zones (duration, area hits while a Zone is up).
    3. **Open Flame** (generic Fire): fire hit damage, Attack: AoE cooldown.
    4. Optional: a small **Fire Safety** branch (max HP, armor) if 3 branches come out short of about 31 nodes.
  - **Effects:**
    - **Smalls** use stats that exist today. In data now: `damage_mult`, `max_hp`, `move_speed`, `armor`, `slot_cooldown.<slot>`, `attack_interval.light`, `attack_cooldown.heavy`, `attack_damage_mult.<light|heavy>`, `status_max_stacks.<bleed|burn|charge>`, `status_tick_rate.<id>`, `status_damage_mult.<id>`, `card_damage_mult_vs_status.<id>`, `zone_duration_mult`, `zone_status_chance`, `slot_cooldown_skip.<slot>`. Sizes as the Rogue's: about +4% damage, +1-2 max HP, -3% slot cooldown, +2% move speed.
    - **Notables and keystones** use the relic rule format with existing trigger events, worth about one tier 1-2 relic. A keystone is a rule change with a real, visible cost.
    - **No exact copy of a relic rule** (the validator rejects it). The likely collisions: Kindling Jar (Burn stacks to 3), Burnout Syndrome (Burn ticks x2, stacks to 5), Smoldering Grudge (+25% card damage to Burning), Lingering Embers and Open Plan Office (Zone duration), Reading List (Charge stacks to 15).
    - **Buff triggers use `refresh: true`**, as Combo Meal does (Known issues: buffs stack on re-cast).
    - **A new hook only if a notable can't be built otherwise:** at most one per tree. Say why in the hand-back.
    - **New lower-is-better stats** (anything where a smaller number is good) go in `data/run.json` `ui.hq.lower_is_better`, or the HQ summary misfiles the penalty. If you touch that file, unify it with `ui.event`'s list (Known issues).
    - Names and rule text in the game's dry office tone; placeholders until story is active.
  - **META4a and 4b acceptance (each sitting for its own tree):**
    1. The tree loads and passes the META2a validator.
    2. **The trade-off holds,** checked with `PassiveAllocation.check` in a test: a sensible capped build per branch is legal; both keystones are rejected by `choice_group`; both sides of any fork are rejected; the whole tree is rejected by `cap`; no allocation within the cap reaches every notable.
    3. Each notable and keystone fires in a headless run via `--passives=`. A test per kind is enough. **4b also:** one Fire node applies in a Rogue run and in a Wizard run.
    4. **Must hold:** with no allocation, the four hashes (3172486861 / 916264160 / 2427461800 / 3476063471) and the map-on golden 3529191576 are unchanged; the SIM rows don't move.
    5. A listing committed as `docs/playtests/wizard_tree_v1.txt` (4a) and `docs/playtests/fire_tree_v1.txt` (4b), from the tool that made `rogue_tree_v1.txt`.
  - **META4c, ux (after 4b; from STATE Known issues, META3c smoke S3):**
    1. **Buy feedback:** a short flash or pulse on the bought node and the wallet, and on a refund (CLAUDE.md "Game feel"). Respect any reduced-motion setting if one exists.
    2. The Wizard and Fire tabs show their real trees; check that the "click to buy" side-panel text and the "Coming later" state now appear only where they're true. (No shipped loadout lacks a tree now; Water has none, but can't be picked.)
    3. "and N more stats" can be opened (or the full list scrolls).
    4. Penalties and gains have different colours, plus a non-colour cue (a sign or a marker).
    5. The explainer says how shares are earned (bosses 10 / 20 / 40, elites 3, read from data).
    6. **Rename the Fire notable "Hot Streak"** (`data/trees/fire.json`): a relic has that name. Name and listing only (`docs/playtests/fire_tree_v1.txt`, via `tools/run_tree_print.ps1 -Tree fire`).
    7. Captures at 1152x648 and 1366x768: HQ for a Rogue loadout (Rogue and Fire tabs) and a Wizard loadout (Wizard and Fire tabs), and the flash mid-frame if a capture hook can hold it.
  - **Must hold for every agent:** never touch the real `user://profile.json` or `user://loadouts.json`. Use `-Suite`; qa runs the full suite.
  - **Out of scope:** Rogue tree tuning (`needs your play first`), Company Benefits and player level (META5), measuring an upgraded account (META6), the Battlemage subclass, the Water tree (comes with Water), and the buff-stacking `refresh` fix for shipped cards.
  - **Files likely:** `data/trees/wizard.json`, `data/trees/fire.json`, maybe one relic-trigger hook, `data/run.json` (`lower_is_better`), the HQ screen scripts, new tests.
  - **META4a built 2026-12-04** (gameplay-dev ba0c101): `data/trees/wizard.json`, "Wizard: Tenure Track", 31 nodes (20 small, 8 notable, 2 keystones on Thesis and Ward), full cost 560, cap 336. No new hook. `-Suite meta4a_wizard_tree` (15) plus the meta2a-3c suites green; the 30 s and 90 s hashes unchanged (`-Plan` and the golden left to qa). meta3a/meta3b now assert the Wizard tree exists; 4b flips their Fire assertions. Not covered by a real-effect test: Marginal Notes, Out of Office, Forwarding Address, Personal Space (trigger filters only). Next: META4b.
  - **META4b built 2026-12-04** (gameplay-dev 2e28586): `data/trees/fire.json`, "Fire: Open Flame Policy", 31 nodes (four branches: Kindling, Controlled Burn, Open Flame, Fire Safety; keystones on Kindling and Controlled Burn), full cost 560, cap 336. No new hook; `data/run.json` untouched. `-Suite meta4b_fire_tree` (16) and the meta2a-4a suites green; 30 s, 90 s and `-Plan` hashes unchanged (bot sim and golden to qa). One Kindling build applies in a Rogue and a Wizard run. meta3a, meta3b and meta3c_ux now use `water` (or an erased tree) for the "no tree" case. Not covered by a real-effect test: Accelerant, Flashover, Fire Door. **Name clash for 4c:** the notable `Hot Streak` shares its name with the relic `hot_streak`; rename the notable. Next: META4c.
  - **META4c built 2026-12-04** (ux ffdba71, 7d7726c): buy/refund ring pulse plus wallet tint (`HqScreen.motion_reduced` hook, no setting); "Show all N more stats" opens a scrolling list (summary limit 8 -> 6 to fit 648p); penalty rows `!` red-orange, gains green; the explainer reads share values from `data/meta.json`; Fire notable Hot Streak renamed **Burn Rate**, with a test that no tree node shares a relic's name; Fire smalls' raw stat ids got labels (`zone_duration_mult`, `zone_status_chance`, new `percent_stats` list) and a test that every tree stat has a label. New capture flags `--hq-tab=`, `--hq-flash=`, `--hq-summary=open`; captures in `docs/playtests/img/meta4/`. Targeted suites green (meta4c_ux 14). Hashes not re-run (qa). Not seen live: the pulse in a real window (playtester). Next: qa.
  - **qa FAIL 2026-12-04** (869cb64; `docs/reviews/2026-12-04-meta4-qa.md`). Suite 3276 in 247, 1 failure (D2, a `tl5_presets` count pinned at 4 menu presets, fixed by qa); all five hashes match. D1: Marginal Notes (`th_n_stack`) never gives Charge (`apply_status` lacks `"target": "self"`). Non-blocking: N1 Charge has no `hard_cap` (21-26 stacks), N2 Spontaneous Combustion Burn tick stacking (both for the director's tree play); N3 Hot Desking and Office Hours share card names; N4 five notables still filter-tested only; N5 fork rows tight in captures. Next: gameplay-dev micro fix (D1, N3), then qa re-review.
  - **Fixed 2026-12-04** (gameplay-dev d52ac0f): D1 `th_n_stack` targets self; N3 renames Hot Desking -> **Standing Desk** (`cb_n_dur`), Office Hours -> **Flexible Lunch** (`wd2`), and a test that no tree node shares a card's name. meta4_qa, meta4a, meta4b, meta4c_ux, tl5_presets green. Next: qa re-review.
  - **qa PASS 2026-12-04** (re-review 37832cf). D1 and N3 fixed; meta4_qa 3, meta4a 15, meta4b 16, meta4c_ux 15, tl5_presets 9, meta3c_ux 18 green; wave 30 s hash unchanged. Full suite not re-run after the data-only fix (last full run 3276, 1 failure = D2, fixed). Next: playtester smoke.
  - **Smoke 2026-12-04, no blocker** (00228a0; `docs/playtests/2026-12-04-meta4.md`). HQ shows real class and Fire trees for both classes; passives from both trees arrive in a windowed run (log lines checked); the buy pulse reads in a frozen frame; listings read well, forks and keystone costs are clear. S2: no visible Charge or Burn proof in a scripted fight, so build feel is unjudged. S3: keystones show no cost on the tree and Fire's second keystone label sits between hexagons; after a buy the side panel shows the entry node; "Standing Desk" in both Wizard and Fire trees (renamed in a micro fix); possibly-noisy Wizard Movement/Utility lanes. Next: the rename fix, then the docs pass.
  - **Rename 2026-12-04** (gameplay-dev 5957d1e): Fire notable `cb_n_dur` is now **Working Lunch**; a test keeps node names unique across trees. meta4c_ux, meta4b_fire_tree, meta4_qa green. Data and a test only, inside qa's PASS scope. Next: docs pass.
  - **Hand-back (each sitting):** commits, the node list summary (branches, forks, keystones, full cost, cap), any hook and why, suites and counts, hashes, judgment calls, director-facing questions, and a `Remaining:` list if you stop early.
  - Then qa (targeted suites, the full suite in the background, the hashes, a read of both listings for overlaps with relics and with each other, and for anything that breaks a run), a playtester smoke check (HQ for both classes; a real windowed Wizard run with a capped Thesis + Kindling allocation: does it feel like a build?), the docs pass, close, and the tag.
- [x] **META5, Company Benefits and player level. CLOSED 2026-12-04: gameplay-dev daa8dad; ux 0f2ac60; qa PASS 3345ad4 (3326 in 251, 0 failures; D1 test isolation fixed by qa); smoke 63c1701, no blocker; docs pass 5872e69, b0f332b; tag `playtest-2026-12-04-META5`.** (game-lead brief 2026-12-04; META.md §4, §5, §6, §10; GDD §8 "account-wide power layer", §9a). One slice in two sittings: META5a (gameplay-dev, under 80 tool calls), then META5b (ux-designer, under 80). One qa review, one smoke check, one docs pass, one close and one tag (`playtest-YYYY-MM-DD-META5`) after 5b. `safe to chain`:** Benefits apply only when bought, sims run on an empty account, and nothing the director has played changes.
  - **Goal:** shares can buy account-wide stat ranks that apply to every class and loadout, and the player sees a player level. HQ shows both.
  - **Already reserved (checked 2026-12-04):** `PlayerProfile.benefit_ranks` (version 2, saved and validated), and `PassiveAllocation.budget_for` = wallet minus `benefits_held(profile)`, which returns 0 today.
  - **META5a, gameplay-dev:**
    1. **Data:** a `benefits` list in `data/meta.json` with the META.md §5 defaults:

       | Benefit | Per rank | Ranks | Rank costs |
       |---|---|---|---|
       | Health plan | +2 max HP | 5 | 20 / 30 / 40 / 50 / 60 |
       | Performance bonus | +3% damage | 5 | 20 / 30 / 40 / 50 / 60 |
       | Flexible hours | +2% move speed | 3 | 20 / 30 / 40 |
       | Ergonomic chair | -2% all five slot cooldowns | 3 | 20 / 30 / 40 |

       Full cost 580. **"Ergonomic chair" is a relic's name** (`ergonomic_chair`), so the benefit gets another name, like "Lumbar support". Extend the name-clash test to benefits. Each benefit is `{id, name, rule_text, ranks: [cost...], modifiers per rank}` using existing stats only (`max_hp`, `damage_mult`, `move_speed`, `slot_cooldown.<slot>`). Validated at load, like the trees.
    2. **Budget:** `benefits_held` returns the shares spent on the owned ranks.
    3. **Buy and refund API** (pure functions, as `PassiveAllocation` is): buy the next rank if the budget covers it; refund the top rank. Respec is free and global.
       - **A buy must never push a saved loadout over its budget.** `PassiveStart.apply` drops the whole allocation when it's over budget, so a buy that did that would silently strip a loadout's passives. Refuse that buy, and name the loadout and the shortfall so ux can say "Free N shares in <loadout> first". [Default, logged in DECISIONS.]
    4. **Apply at run start,** with the passives, read once into the run's stats (META.md §6): a saved run keeps the power it started with. Max HP adds like `passive_max_hp`. One run-start log line: "Benefits applied: <id> r<n>, ...". Nothing prints when no ranks are owned.
    5. **Player level** = 1 + floor(total shares ever earned / 50), as a pure function on the profile. It's a display number for now; MD0 owns what scales from it.
    6. **Isolation must hold:** sims, scenarios, debug launches, headless runs and tests never read the real account's ranks. A test proves that a run with a populated profile on disk (ranks owned) gives the same hashes as an empty account. A debug flag, `--benefits=<id>:<rank>+...`, lets tests and the playtester apply ranks without a profile, as `--passives=` does.
    7. **Benefits are not relics or passives:** they don't count toward the relic cap, "relics: N", relic-count triggers or the sim's relic medians.
    - **Acceptance:** data validated; buy, refund and the over-budget refusal tested; ranks applied in a headless run via `--benefits=` (one test per stat kind); a save and resume keeps the run's benefits; the four hashes (3172486861 / 916264160 / 2427461800 / 3476063471) and the map-on golden 3529191576 unchanged with no ranks owned.
    - **Expose for ux:** per benefit `{id, name, rule_text, rank, max_rank, next_cost, can_buy, blocked_reason}`, the budget split (wallet, held by Benefits, left for loadouts), and the player level with shares to the next level.
  - **META5b, ux-designer:**
    1. **A Company Benefits panel in HQ:** each benefit's rank pips, the next rank's cost, buy and refund, the same pulse as tree nodes, and the blocked reason when a buy would strip a loadout.
    2. **The wallet line shows the split:** shares earned, held by Benefits, and left for this loadout. Keep it to one or two lines (META3 F6 found two wallet lines easy to misread).
    3. **Player level** on HQ and the start screen, with progress to the next level.
    4. **"Your build" lists Benefits separately** from tree passives (they apply to every loadout).
    5. **From the META4 smoke (STATE Known issues):** keystones show their cost on the tree, and each keystone's label sits by its own hexagon; after a buy, the side panel shows the bought node.
    6. Captures at 1152x648 and 1366x768: HQ with no ranks, with some ranks, and a blocked buy. Add `--hq-*` presets as needed.
  - **Must hold for every agent:** never touch the real `user://profile.json` or `user://loadouts.json`. Use `-Suite`; qa runs the full suite.
  - **Out of scope:** tree tuning (`needs your play first`), difficulty tiers and what scales from player level (MD0/MD1), the sim allocation policy (META6), starting money or relic perks as Benefits (META.md §5 rules them out).
  - **Files likely:** `data/meta.json`, `src/loadouts/PassiveAllocation.gd`, `PlayerProfile.gd`, a new `Benefits` helper, run start (`RunSession.gd`, `PassiveStart.gd`), `RelicArgs.gd` for the flag, the HQ scripts, `data/run.json` (`ui.hq`), new tests.
  - **META5a built 2026-12-04** (gameplay-dev daa8dad): `data/meta.json` `benefits` (Health plan, Performance bonus, Flexible hours, **Lumbar support** = the renamed Ergonomic chair; full cost 580) and `shares_per_level` 50; new `src/loadouts/Benefits.gd` (validation, `held`, buy/refund/respec, the over-budget refusal "Free N shares in <loadout> first", `rows`, `can_buy`, `budget_split`, `level_info`); ranks snapshot into `RunState.benefits` at run start, kept on resume; `--benefits=` flag (a debug flag, earns nothing); isolation and not-relics tests. `-Suite meta5a_benefits` (20) and 13 meta suites green; wave, `-Plan` and bot-sim hashes unchanged (golden to qa). Next: META5b ux.
  - **META5b built 2026-12-04** (ux 0f2ac60): a third HQ tab "Company Benefits" (rank pips, Buy/Refund, the pulse, the blocked line "! Free N shares in <loadout> first", "Respec benefits"); wallet split in one or two lines; "Level N: X shares to level N+1" with a bar on HQ and the start screen; a pinned Benefits block in "Your build" (which now scrolls in the side panel); keystone name and cost beside their own hexagon; the side panel keeps the bought node. Presets `hq_benefits_none`, `hq_benefits_ranks`, `hq_benefits_blocked`, `hq_rogue_ranks`; captures in `docs/playtests/img/meta5/` (several final ones not reopened by ux). `-Suite meta5b_ux` (12) and 9 targeted suites green; wave hashes unchanged. Not seen live: pulse timing, a keyboard/controller walk, a real windowed buy. Next: qa.
  - **qa PASS 2026-12-04** (3345ad4; `docs/reviews/2026-12-04-meta5-qa.md`). Suite 3326 in 251, 0 failures, 1 error (D1, test isolation: `meta4b_fire_tree` left a cached `LoadoutSession` profile that `meta4c_ux` then read; fixed by qa with resets). All five hashes match; isolation, the over-budget refusal edge cases, not-relics, Lumbar support and max HP stacking hold (`meta5_qa`, 13). Nits to Known issues: N1 isolation test can't separate the headless and debug-flag gates; N2 an over-budget loadout is silent in HQ; N3 legend wording vs Benefit rows; N4 "Show all" half hidden at 648p; N6 untracked `.uid` files; N7 "Nothing bought yet" above a Benefits block. Next: playtester smoke.
  - **Smoke 2026-12-04, no blocker** (63c1701; `docs/playtests/2026-12-04-meta5.md`). Benefits tab, wallet split, level line and blocked row render at 1152x648; `--benefits=health_plan:3+performance_bonus:2` gives +6 max HP in a windowed run. S3: the level's purpose isn't stated and its bar reads as an empty outline; qa N4 and N7 confirmed; HQ still reads as a clean shop more than the excitement GDD §8 wants (opinion from stills). Pulse timing still unseen live. Next: docs pass.
  - **Hand-back (each sitting):** commits, what each item became, suites and counts, hashes, judgment calls, director-facing questions, and a `Remaining:` list if you stop early.
  - Then qa (targeted suites, the full suite in the background, the hashes, the isolation test), a playtester smoke check (buy ranks on a scratch profile, check a real run gets them, try the blocked buy), the docs pass, close, and the tag.
- [x] **CLOSED 2026-12-04. META6, measuring an upgraded account (game-lead brief 2026-12-04; META.md §2, §3, §8, §10; GDD §9a; MAP.md §11.4). Two sittings: META6a (gameplay-dev, plumbing and account presets, under 80 tool calls), then META6b (qa, the measurement, under 100, sims in the background). One docs pass, one close. No smoke check and no tag: nothing the player sees changes. `safe to chain`:** it measures and tunes nothing.
  - **Goal:** SIM can run a three-act campaign as an account with trees and Benefits bought, so MD1 (the harder base campaign, GDD §9a) has numbers to tune against. Today the wave sim, the bot and watch mode ignore `--passives` (STATE Known issues), so every SIM row is an empty account.
  - **META6a, gameplay-dev:**
    1. **Sims honour an account.** `tools/run_wave_sim.ps1` gets `-Passives "<tree>:<node>+...;<tree>:..."`, `-Benefits "<id>:<rank>+..."` and `-Account <preset>`; `tools/run_bot_sim.ps1` gets the same if it's cheap. They pass through to the same `--passives=` / `--benefits=` handling a debug launch uses, applied at each run's start. `-Account` and `-Passives`/`-Benefits` together is refused.
    2. **Account presets as data** (`data/sim_accounts.json`, validated at load like the trees): per class, named after META.md §2's share estimates:
       - `early`: about 150 shares (an average player around their first win);
       - `mid`: about 500 (about 10 mixed runs);
       - `max`: both trees at their 60% cap plus every Benefit rank (about 1250).
       Each preset is a legal allocation by `PassiveAllocation.check` against its own share total, and a test proves it. **Picks follow an "average player" rule, not the best build:** the Survival/Tenure branch, generic smalls (damage, max HP, cooldowns), the nearest notables, Benefits bought cheapest-first, and a keystone only in `max`. The bot drafts its deck as it does today, so the allocation can't assume an archetype. The hand-back lists each preset's nodes and ranks.
    3. **Isolation holds:** an account preset never touches a profile. With no account, all four hashes (3172486861 / 916264160 / 2427461800 / 3476063471) and the map-on golden 3529191576 are unchanged. A short sim with `-Account max` prints the "Passives applied" and "Benefits applied" lines once per run, and its result differs from the empty account's.
    4. **Small fixes folded in** (STATE Known issues):
       - the `--passives` refusal exits 2 in the game but the run wrapper reports 1; make the wrapper pass the code through;
       - `RunSession.begin_new_run` caches `LoadoutSession.profile()` (META5 qa D1): stop caching a profile it only reads, or add a shared test reset, and say which;
       - commit the nine untracked `.uid` files for the META3-META4 test suites.
    - Targeted suites with `-Suite`; qa runs the full suite in 6b.
  - **META6b, qa:**
    1. Full suite (6a's changes), and all five hashes with no account.
    2. **Rows, 36 runs each (seeds 1/13/25, `-Run -Route first`), off and human presets, both classes:** `early` and `max`, so 8 rows; add `mid` if time allows. Compare with the empty-account SIM1 rows at the same seeds (re-run those 4 rows in the same sitting, so code drift can't fake a gap). Report wins, loss rooms by act, the boss-room times, and the relic medians (the medians must not move: notables and Benefits aren't relics).
    3. **Input for MD1 (informational, no gate):** a short table of win rate against account preset, set against GDD §9a's target (a pro can win run 1 on an empty account; an average player wins in about 3-5 tries). State how much harder the base campaign would need to be for the human preset on an `early` account to sit near the §9a target. Don't tune anything.
    4. Write `docs/reviews/YYYY-MM-DD-meta6-qa.md`.
  - **Must hold for every agent:** never touch the real `user://profile.json` or `user://loadouts.json`.
  - **Out of scope:** any tuning (MD1, after the director's play), difficulty tiers (MD0/MD1), a build-aware allocation (a later SIM2 profile), watch-mode support for accounts unless it falls out for free.
  - **Files likely:** `tools/run_wave_sim.ps1`, `tools/wave_sim.gd`, `tools/run_bot_sim.ps1`, `tools/bot_sim.gd`, `data/sim_accounts.json`, a loader and validator, `src/run/RunSession.gd`, new tests.
  - **META6a built 2026-12-04** (gameplay-dev c05756a): `run_wave_sim.ps1 -Passives / -Benefits / -Account early|mid|max` (needs `-Run`; refusals exit 2); `data/sim_accounts.json` + `src/loadouts/SimAccounts.gd` (validated; each preset legal by `PassiveAllocation.check`). Totals: early 150 (trees 110, Benefits 40), mid 500 (300 / 200), **max 1200** (620 / 580; a tree reaches 310 under its 336 cap with one pick per group). Keystones in max: Rogue Unmetered Grievance, Wizard Publish or Perish, Fire Spontaneous Combustion. `run_bot_sim.ps1` takes no account (its bot is a stub without RunSession). Fixes: the wrappers pass exit code 2 through; new `LoadoutSession.benefit_ranks()` never builds or caches a profile in a gated launch; the untracked `.uid` files committed. Targeted suites green (meta6a_sim_accounts 8); all five hashes unchanged. Smoke: Rogue act-1 `-Account max` boss 21.3 s vs 38.6 s empty, lowest HP 45.6 vs 21.0. Next: qa META6b.
  - **qa META6b PASS 2026-12-04** (fd5577a, `docs/reviews/2026-12-04-meta6-qa.md`): no blockers. Suite 3334 in 252, 0 failures. All five hashes unchanged with no account. Wins of 36 (`-Route first`, seeds 1/13/25), Rogue off / Rogue human / Wizard off / Wizard human: empty 33 / 17 / 30 / 19; early 36 / 34 / 36 / 30; mid 36 / 36 / 36 / 35; max 36 on all four. Boss medians fall 35-40% from empty to max; relic medians don't move. Nits N1 (`max` understates a build-aware account), N2 (bot sim takes no account), N3 (README bot-sim hash needs `-Rooms 20 -Seed 3`), N4 (off Wizard on its floor). The MD1 reading of these rows is in DECISIONS 2026-12-04 ("MD1 target"); qa's `early`-anchored logit figures are superseded by it.
  - **Docs pass 2026-12-04** (tech-writer 8bf6ad6): README account-sim commands and the bot-sim checksum flags (qa N3), CHANGELOG, ARCHITECTURE. Closed by game-lead with no smoke check and no tag (nothing player-visible).
  - **Hand-back:** commits, the preset listing, suites and counts, hashes, judgment calls, director-facing questions, and a `Remaining:` list if you stop early.
- [x] **UX2, HQ readability. CLOSED 2026-12-07: ux 2ce9722, fix 2015bbf; qa FAIL e933d48, then PASS 1bd8084 (3347 in 254, 0 failures); smoke 8f7dfdc, no blocker; docs pass a202e6e; tag `playtest-2026-12-07-UX2`.** Original header: **UX2, HQ readability (game-lead brief 2026-12-07; DECISIONS "UX2 brief calls"; from META5 qa 3345ad4 N2-N4, N7 and META5 smoke 63c1701 S3, `docs/playtests/2026-12-04-meta5.md`). One ux-designer sitting, under about 80 tool calls. `safe to chain`: display only on HQ, the start screen and the run-start HUD; nothing in a run changes.** It makes HQ clearer before the director's first play of the trees and Benefits. Then qa, a playtester smoke check, docs, close and tag `playtest-YYYY-MM-DD-UX2`.
  - **Acceptance:**
    1. **N7, "Nothing bought yet" above owned Benefits.** The "Your build" empty line speaks for the loadout only ("Nothing bought in this loadout yet...") or hides when Benefits ranks exist. The two-line wallet with Benefits shouldn't push the title and level line down about 30 px compared with `hq_benefits_none`.
    2. **N4 and the "Your build" fold, one item.** "Show all N more stats" is fully visible at 1152x648 (padding, or pin it under the list). On a long build the notables and keystones sit above the fold. Penalties stay first.
    3. **N3, a legend per tab.** The tree tabs keep the padlock and plus wording. The Benefits tab's legend describes what its rows actually draw (the tick/ring pips, orange outline, the "!" line).
    4. **N2, the UI half.** HQ flags a loadout whose allocation fails `PassiveAllocation.check` against its budget: a line on the loadout such as "! Over budget: these passives won't apply in a run". It must not say "0 left" alone. Re-validating saved loadouts after a data change is out of scope (code; noted in Known issues).
    5. **Level bar.** It has a visible fill and a contrasting track on HQ and the start screen, so "50 shares to level 10" reads as a mostly full bar.
    6. **What the level is for.** One dry line under the bar that promises nothing that isn't built, for example "Difficulty modes will scale a little with your level (coming later)." (GDD §8, §9a). Final wording is ux's, in tone; log it.
    7. **"Benefits applied" at run start.** A short HUD or run-start note listing the applied Benefits ranks and tree passives (counts are enough), read from `RunState.benefits` and `RunState.passives` (both are set at the run start). It shows nothing on an empty account. A passive allocation dropped as over budget is only a console warning today and isn't on RunState; leave that case out (item 4 covers it in HQ).
  - **Checks:** captures at 1152x648 and 1366x768: each HQ tab (Rogue, Wizard, Fire, Benefits) with ranks owned, a long full-loadout build, an over-budget loadout (a scratch fixture, never the real profile), the start screen, and the run-start note. Add a capture preset with `--benefits=` for the run-start note. Pass a capture's `-Extra` flags as ONE comma-joined string (STATE Known issues). Touched UI tests are green; all four hashes and the map-on golden 3529191576 unchanged.
  - **Out of scope:** "HQ reads like a shop" (S3 #5, a design question: proposal or milestone playtest); the live keyboard/controller walk and pulse timing (the smoke check does these); a frame-sequence capture (gameplay-dev tooling); every non-HQ nit (game-over button overlap, merchant hover, card strip, Performance Review readout: a later run-screen polish); any number in a tree, Benefit or run.
  - **qa also checks** the smoke S3 note that the Wizard's starting hand differed between two runs with the same flags: whether a run seed was fixed, then two runs with `--run-seed=`. A real determinism bug is a separate finding, not a UX2 blocker.
  - **Smoke check** (playtester) adds a live keyboard walk of HQ (tree tab, Benefits tab, buy, refund) and a look at the buy pulse in motion, if the tools allow.
  - **Files likely:** the HQ scene and script(s) under `src/ui/` / `scenes/`, the start screen, the HUD, `data/` string keys, `tools/capture_presets.json`, UI tests.
  - **Must hold:** never touch the real `user://profile.json` or `user://loadouts.json`.
  - **Hand-back:** commits, captures list, tests and counts, hashes, judgment calls (the level wording), director-facing questions, and a `Remaining:` list if you stop early.
  - **UX2 built 2026-12-07** (ux 2ce9722): all 7 items, no `Remaining:`. Header has a fixed minimum height (N7); "Show all" pinned under the list, rows ordered penalties / notables+keystones / gains (N4); `legend_benefits` (N3); `stale_kind` "budget" notice (N2); shared level bar with new `ui.json` track/edge keys; `level_purpose` line on HQ and the start screen; `RunHud` run-start note (fades after `run_note_seconds` 9, waits behind the class pick/start screen). New presets `hq_rogue_overbudget`, `hq_rogue_level`, `hq_rogue_start_level`, `run_start_note`; fixtures `profile_over.json`, `profile_445_ranks.json`. 10 touched suites green (`ux2_hq` 10 new); one `meta3c_ux` assertion updated for the row order. All five hashes unchanged. Unverified: the run-start note over a busy fight (small, a little faint), the Wizard/Fire captures, the tight over-budget layout at 1152x648. Next: qa.
  - **qa FAIL 2026-12-07** (e933d48, `docs/reviews/2026-12-07-ux2-qa.md`). Suite 3344 in 253 with 2 failures (D2: `tl5_presets` guard, fixed by qa in e933d48). D1: the Wizard HQ is clipped on the right at 1152x648 and 1366x768, because the wider level block plus the purpose line push the header's minimum width past the viewport (a regression; repro `-Preset hq_wizard`; skipped test `tests/unit/ux2_qa_test.gd` names it). Nits: N1 over-budget hides the notables at 1152x648 (fix with D1); N2 the run-start note is small and wraps "Lumbar / support 1"; N3 the note clears an event modal by only about 10 px; N4 the over-budget header still says "0 left" in green; N5 new presets must run `-Suite tl5_presets`. Hashes and isolation clean. Starting hand: `--run-seed` doesn't seed the card shuffle (`Player.default_rng_seed` stays -1 outside sims); game-lead call in DECISIONS. Next: a fresh ux-designer fix sitting (D1, N1, N2, N4).
  - **Fix sitting 2026-12-07** (ux 2015bbf): D1 (the HQ title lines stacked; `ux2_qa` Wizard cases un-skipped and passing), N1 (compact over-budget notice; `over_budget_line` shortened), N2 (note on a backing panel, wraps only between entries), N4 (the wallet in the warning colour when over budget). N3 is left as is. 9 touched suites green; the wave 30 s hash is unchanged. Next: qa re-check.
  - **qa re-check PASS 2026-12-07** (1bd8084; same review file). Suite 3347 in 254, 0 failures, 0 skipped. All five hashes unchanged; isolation clean. All 16 captures fit (D1 closed); N1, N2, N4 fixed. Nits: R1 the note's near-opaque panel can hide a top-right enemy for 9 s; R2 = N3; R3 = the run-seed shuffle (game-lead already decided: seed it, a later gameplay-dev item). Next: playtester smoke.
  - **Smoke 2026-12-07, no blocker** (8f7dfdc, `docs/playtests/2026-12-07-ux2-smoke.md`). All four META5 S3 complaints read better; the over-budget notice is clear; a keyboard buy and Back work; the run-start note is readable and covers no HUD. S3s: an empty bar at a level's start reads like a bug; the note's 9 s cover of the top-right and its fade are unconfirmed; "Click to refund" has no keyboard hint; the level line gives no reason to care yet. The two questions are game-lead calls (DECISIONS "UX2 smoke triage"). Next: docs pass.
- [x] **TL5, tools sitting: run-mode scripted input and capture presets (game-lead, 2026-11-30, from the MER1 and UX1e smoke checks). One gameplay-dev sitting, under 100 tool calls. `safe to chain`. CLOSED 2026-11-30: built 5ac0c4c (root cause: `capture_screenshot.ps1` split `-Extra` at every comma), qa PASS 89b2e49, docs pass cd0595f; no tag (no player-visible change).** Tools only; no game rule, feel or balance changes.
  - **Goal:** the playtester can check input in a real run, and the capture presets land on the screens their names promise after MER1-A moved the merchant.
  - **Acceptance:**
    1. **Run-mode `--press` stall.** With `-Scenario "" --run-room=1` (and with a map run), every scripted `--press` step fires and logs, as it does in the arena. Find the cause first (the suspect is `ScriptedInput` across scene swaps; UX1e smoke ab140ed, `docs/playtests/2026-11-30-ux1e-smoke.md`). Add a test that would have caught it. If the fix needs `src` changes beyond the tool's own hook, keep them minimal and say so.
    2. **`tools/capture_presets.json`.** Fix the stale ids: `merchant_shop` and its siblings (the acts=1 merchant for seed 54 is node 32), `map_mid` (now lands on a relic screen), and `event_screen` (seed 3's events are on nodes 21 and 30). Descriptions use `$` money, not "gold". Recipes that work are in the MER1-C hand-back (STATE Known issues) and UX1e smoke.
    3. **A new preset `merchant_pickable`:** `--run-seed=54 --run-node=30 --run-clear-after=1 --run-auto-choose=skip`, `-After 4.0`.
    4. **A guard test:** each preset that names a screen (merchant, event, map, relic) resolves its node id to a node of that type, using the map generator headless. A future map change then fails the test instead of silently capturing the wrong screen.
    5. Hashes are unchanged: wave 3172486861 / 916264160 / `-Plan` 2427461800, bot sim `-Rooms 20 -Seed 3` 3476063471, map-on golden 3529191576.
  - **Out of scope:** the ScreenshotCapture clock restart on a scene swap, wall-clock test waits, and watch-mode `-Scale 4`. These stay in Known issues.
  - **Files likely:** `src/tools/ScriptedInput*` or wherever `--press` lives, `tools/capture_presets.json`, `tools/capture_screenshot.ps1`, and new tests.
  - Then qa (targeted suites plus a scripted run-mode check), docs pass, close. No playtester run: no player-visible change. qa runs the scripted-input check itself.
- [x] **BD3c, melee Wizard: the Ward Battlemage rework. DROPPED 2026-11-28 (D56 = A).** The deck stays as it plays; the spellblade design and the split sketch below move to the Battlemage subclass in Milestone 4 (GDD §4a, §6; BUILD_DEPTH W-D). Original header: **BD3c, melee Wizard: the Ward Battlemage rework (director, 2026-11-20, D54 = A; GDD §4a; BUILD_DEPTH W-D). `needs your play first`.**
  - **Why it waits:** the director plays W-D in the Milestone 3 playtest first. **He played it on 2026-11-24: "the battlemage feels fun and working synergies so far", and Battlemage is a good Wizard subclass (GDD §6). Whether this rework still runs, or the melee spellblade becomes the Battlemage subclass instead, is D56.** The brief is written after the milestone playtest review, alongside BAL1.
  - **Goal:** an aggressive, tankier "spellblade" Wizard. It has short-range single and AoE bursts, a ward that pays off when you close in, and a key relic that makes light and heavy melee.
  - **Known risks, written down now because they decided D54:**
    - The kiting plan bot can't measure a melee build, so it needs a close-range mode first.
    - The SIM1 human Wizard sits at its 20/36 ceiling. Point-blank damage is exactly what pushed it to 24-26/36 in BD3b-D3.
  - **Split sketch (one agent sitting each, smaller than MAP3b's):**
    - (1) the bot's close-range mode and its gate, with no content;
    - (2) the engine hooks: the ward's contact or proximity trigger, and the relic's basic-attack override;
    - (3) the cards and the relic in data, plus the debug deck;
    - (4) one tuning sitting against the §2 gates and SIM1;
    - then ux, qa, playtester and docs.
Not started. Per GDD §13: Wizard + Water added, 2 subclasses each for Rogue/Wizard/Fire/Water, first passive tree prototype (30-40 nodes), headless balance simulation grown out.
- [x] **Subclass design pass (game-lead, docs only). Done 2026-12-07:** `docs/BUILD_DEPTH.md` §15 (300823e). Rules, the Battlemage as a subclass, candidates with code and bot costs, pick timing, slices. D61 (the lists and the Wizard's interim gap) and D62 (the timing) are in OPEN_ITEMS. GDD §6 changes only after his answers.
- [x] **TL7 (done 2026-12-09: qa PASS 6b89ac8, docs a097a68), `--run-seed` seeds the hand (game-lead brief 2026-12-07; DECISIONS "UX2 qa triage"). gameplay-dev micro-sitting, under 25 tool calls. `safe to chain`** (tools and debug launches only).
  - **Goal:** two launches with the same `--run-seed=N` draw the same starting hand and the same status rolls, so a smoke or qa finding can be reproduced.
  - **Acceptance:**
    1. When `--run-seed` is given and `Player.default_rng_seed` is still -1, the run seeds `Player`'s card and status RNGs (and CameraRig's) from the run seed plus the room's stream index, so each room differs but repeats.
    2. A normal launch with no `--run-seed` is unchanged (randomized). The sims, which set `default_rng_seed` themselves, are unchanged: all four hashes and the map-on golden 3529191576 hold.
    3. A test: two `RunSession` starts with the same run seed give the same first hand; different seeds may differ.
    4. A README line for tech-writer (in the hand-back): what `--run-seed` now fixes.
  - **Files likely:** `src/player/Player.gd`, the run-start or room-spawn code that reads `--run-seed`, a new test.
  - **Built 2026-12-07** (gameplay-dev e562b40): `RunSession.seeded_launch` (set only when `--run-seed` is consumed; Try again clears it); `RunController.begin` re-seeds the player's status and card RNGs and the camera from `room_rng_seed(run_seed, stream_index)` in every room; `CardSlotController.set_shuffle_rng`. `default_rng_seed` stays -1. `tl7_run_seed_hand` 3 cases green, `map1_qa` green; all hashes unchanged (the bot-sim `-Plan` checksum 1686809648 too). Not run: a two-launch windowed check. Next: qa (short).
  - **qa FAIL 2026-12-07** (b57f3d9, 285c864; `docs/reviews/2026-12-07-tl7-qa.md`). D1: a re-begin with the run's own seed (`confirm_class_pick`, `confirm_start_choice`) clears `seeded_launch`, so picking another class on the class screen loses the seeding (reproduced live). A red test is in `tl7_qa_test`. Otherwise: the two-launch check passes, Try again is random, full suite 3350 in 255 with 0 failures, all hashes unchanged. The reload soak had been broken since META3b (Try again's node path; exit 1 behind an "OK" line); qa fixed the tool, and all four forms are clean. Next: a gameplay-dev fix micro-sitting.
  - **Fix 2026-12-07** (gameplay-dev 200a2d3, `RunSession.gd` only): `seeded_launch` survives a re-begin with the live run's seed. `tl7_qa`, `tl7_run_seed_hand`, `map1_qa` green; the repro hands match on two launches; hashes unchanged. Next: qa re-check (short).
  - **qa re-check PASS 2026-12-07** (6b89ac8): `tl7_qa` green (the red test too), `tl7_run_seed_hand` and six run-flow suites green; the repro captures are byte-identical; Try again stays random; hashes unchanged. **Docs pass rides with SC1a's** (README `--run-seed` line in the gameplay-dev hand-back, e562b40); TL7 is marked done at that pass.
- [x] **SC1a (done 2026-12-09: built fd1242a; qa PASS 10db409, suite 3377 in 258, 0 failures, hashes unchanged; no playtest: debug flag only; docs a097a68), subclass data and run plumbing (game-lead brief 2026-12-07; BUILD_DEPTH §15.1). One gameplay-dev sitting, under about 90 tool calls. `safe to chain`:** it ships no subclass, so nothing in a run changes.
  - **Acceptance:**
    1. **Format and validator:** `data/subclasses/` (empty in the shipped game; a fixture under `tests/fixtures/` proves it), loaded and validated like the trees: `id`, `display_name`, `side` (`class`/`element`), `parent`, `concept`, `passive` {`rule_text`, `modifiers`, `triggers`} in the tree/relic format, `pool`. Pools of `"kind": "subclass"` with a `parent` are accepted in `data/pools.json`. A bad file fails loudly.
    2. **RunState:** `subclasses` (`{class: id, element: id}`) and a `subclass_passives` entry list, saved; an older save loads with none. The passive applies like a tree entry, in its own list: not a relic, not in `passives`, not in any cap or median.
    3. **Pool gating:** `RewardOffer` and the merchant's stock draw from a subclass pool only once that subclass is held, and subclass cards get the offer-weight multiplier `run.json` `rewards.subclass_weight` (1.5), stacking with D43 and D49.
    4. **Debug entry:** `--subclass=<id>[+<id>]` grants subclasses at the run start (a debug flag: no profile writes, refused if the id is unknown or two share a side). That's how qa and the playtester test it before the pick hook exists.
    5. **Hashes:** all four and the map-on golden unchanged.
  - **Out of scope:** the pick after a boss (SC1b), the pick screen (SC1c), any real subclass, the cheat-death, money and cross-pool hooks (SC3/SC4).
  - **Files likely:** a `SubclassDatabase` loader and validator, `RunState`, `RewardOffer`, `Merchant`, the passive-apply path (`PassiveStart` or a sibling), `data/run.json`, `data/pools.json` validation, tests, a fixture.
- [x] **UX3 (done 2026-12-09: built b02ff3e; qa PASS b1cfe7a; smoke 27fff93 no blocker; docs 6085978; tag `playtest-2026-12-09-UX3`), run-screen bugs from the director's 2026-12-07 playtest (ux-designer, one sitting, under about 60 tool calls). `safe to chain`** (display and input only; no feel or balance).
  - **Goal:** the three things the director tripped on in his first play of the UX2 build read and behave right.
  - **Acceptance:**
    1. **Slot-cooldown wording.** The Complacency Trap's "Recovery cooldown -20%" made him ask whether it meant his healing cards or all cooldowns. It means the Recovery slot (R) only. Fix it at the shared label, not in this one event: every `slot_cooldown.<slot>` name in `data/run.json` (`event.stat_names` and the `ui.hq` names next to it, plus any relic or tree text built from them) names the slot and its key, for example "Recovery slot (R) card cooldowns". All five slots. Data only, if the labels allow it.
    2. **The give-up relic modal** (`RunPromptScreen` / `RunOptionCard`):
       - the relic list gets most of the modal's height: at 1152x648 with 10 or more relics, at least two full rows show, not the top or bottom half of three cards;
       - hovering or focusing a relic never resets or jumps the scroll position (find the cause first: a rebuild or `grab_focus` on hover is the likely suspect, unconfirmed);
       - keyboard and controller focus still scroll the focused relic into view.
    3. **The merchant's "At the relic limit: you give one up first" note.** He saw it on the relic whose price is "give up 1 relic", but not on the other relics in stock. Reproduce it first, then make it consistent: below the cap, a sacrifice-cost relic says what it costs and doesn't claim you're at the limit; at the cap, every buyable relic shows the note. (The tile reads `needs_swap`; `Merchant.gd` emits `needs_giveup`. That's a lead, not a diagnosis.) Check that event and reward relic offers at the cap show the same note and keep their Cancel path.
    4. **Captures** at 1152x648 and 1366x768: the give-up modal with 10+ relics (scrolled to the middle, with a hover), the merchant below and at the cap, the Complacency Trap event.
  - **Checks:** touched UI tests green; add tests for the scroll position surviving a hover and for the note's rule. The four hashes unchanged.
  - **Files likely:** `src/ui/RunPromptScreen.gd`, `src/ui/RunOptionCard.gd`, `data/run.json`; `src/run/Merchant.gd` only if the flag itself is wrong (then it's a gameplay-dev line; say so in the hand-back).
  - **GDD:** §4a relic cap and give-up, §11 presentation.
  - **Then:** qa, a playtester smoke check, docs.
- [x] **UX3b (done 2026-12-09: built ef6c60a; qa PASS 6a43ad5; smoke 4a68be2; docs 97cd6f1; tag `playtest-2026-12-09-UX3b`), one name per slot in authored text (game-lead brief 2026-12-09; UX3 qa b1cfe7a and smoke 27fff93 S2; DECISIONS "UX3 qa triage"; eyes 76). ux-designer, one sitting, under about 50 tool calls. Data only. `safe to chain`** (wording only; no number changes).
  - **Goal:** every place a player reads a slot's name uses one form, eyes 76's default: the UX3 label form, "<Slot> slot (<key>)" (Attack Q, Area E, Utility F, Movement Ctrl, Recovery R), so "Movement cooldown +50%" never reads as "all cooldowns".
  - **Acceptance:**
    1. Sweep hand-written `rule_text` and descriptions in `data/` (relics, trees, Benefits, events, cards, statuses) for slot names ("Movement cooldown", "Attack: AoE cooldown", "Recovery base cooldown" and the like) and rewrite them in the label form. No number or effect changes; diff only text fields.
    2. The slot tile/type display names ("Attack: Single", "Attack: AoE") are **out of scope** unless eyes 76 is answered otherwise; list where they show, for the director.
    3. A test that fails if an authored text field names a slot without its key (a simple pattern list is enough), so new content keeps the rule.
    4. HQ short labels stay at 20 characters or fewer; long text wraps without clipping at 1152x648 (captures: a relic screen and an HQ tooltip with a slot cooldown).
    5. The four hashes unchanged.
  - **Also (S3s from the smoke):** "As Per the Attached Document" touching the hex icon on give-up cards; an HQ short label overlapping a tree line. Fix if cheap; otherwise list them.
  - **Then:** qa, docs (with SC1b's or alone). No playtest needed beyond qa's captures.
- [x] **SC1b (done 2026-12-09: built f86ffa3; qa FAIL cbe24de, fix ab9b00f, qa re-check PASS 8c4db64; smoke 4a68be2; docs 97cd6f1), the subclass pick hook (game-lead brief 2026-12-09; BUILD_DEPTH §15.1 rules 3-5 and 9, §15.5; GDD §6 "Final selection", D61 = as proposed, D62 = C). One gameplay-dev sitting, under about 90 tool calls. `safe to chain`:** with no subclass data no pick appears, so nothing in a run changes.
  - **Goal:** after the act 1 and act 2 bosses, a run with subclass data offers a pick, grants it through `SubclassStart.grant`, and follows it with a card offer of 3 from the new pool. Built on SC1a (fd1242a).
  - **Acceptance:**
    1. **Timing as data:** `data/run.json` `subclass_picks`, validated by `RunConfig`, encodes D62 = C: after act 1, every unpicked option of both sides (the class's and the element's subclasses); after act 2, the unpicked options of the side not yet picked. Another D62 answer must be a data change only (A: class then element; B: both after act 1).
    2. **The hook:** the pick comes after the act 1 and act 2 bosses' relic and share rows, before the act screen moves on. No pick after act 3. A side already held (for example through `--subclass=`) isn't offered again. Zero options: no screen, and the run flows exactly as today.
    3. **Skip only when the offer has one option** (BUILD_DEPTH §15.1 rule 4; D61 (a): the Wizard's lone Battlemage until Water). Two or more options: no skip.
    4. **The pick-time card offer:** right after a pick, an offer of 3 cards from the new subclass pool through the normal reward flow (pick 1 or reject; fewer than 3 cards in the pool offers what there is). Then the run continues; the pool and `rewards.subclass_weight` apply from the next room.
    5. **Save and resume:** quitting at the pick or the card offer resumes there with the same options (a pending-pick field written only when set, so saves without one stay byte-identical). An older save loads with none pending.
    6. **Bots:** the bot sims pick with a seeded draw on their **own new RNG stream** (no existing stream shifts), never skip, and take the card offer by their existing reward logic.
    7. **A placeholder screen:** a plain list of options (name, side, `rule_text`) plus a skip button only when allowed; mouse and keyboard work. SC1c (ux-designer) replaces it. Reuse `RunPromptScreen` if that's cheapest.
    8. **Tests** with the SC1a fixtures (`tests/fixtures/subclasses_valid/`): the act 1 offer under C for a Rogue and a Wizard, the act 2 other-side offer, the one-option skip, `--subclass=` pre-granting a side, the card offer from the new pool, save and resume at the pick, the bot's stream. Also qa's SC1a nit: a test that `subclass_weight` multiplies on top of D43 and D49 (10db409 checked it by reading only). If fixture data has to reach a live run, use a test-only injection, not a new launch flag, and log the choice.
    9. **Hashes:** all four and the map-on golden unchanged.
  - **Also:** commit the four untracked `.uid` files (`tests/unit/tl7_qa_test.gd.uid`, `tl7_run_seed_hand_test.gd.uid`, `ux2_hq_test.gd.uid`, `ux2_qa_test.gd.uid`).
  - **Out of scope:** the real pick screen and card peek (SC1c), any real subclass (SC2-SC4), Elementalist and Water.
  - **Files likely:** `src/run/RunController.gd` (the act-end flow), `src/run/RunState.gd`, `src/run/RunSave.gd`, `src/run/RunConfig.gd`, `src/run/SubclassStart.gd`, `src/run/RewardOffer.gd`, the bot sim's run driver, `data/run.json`, a placeholder UI scene or `RunPromptScreen`, tests.
  - **The `.uid` files:** done by qa in 6a43ad5.
  - **If it runs long:** stop after acceptance 1-5 and 9 with a `Remaining:` list (the bots and placeholder screen go to a second sitting).
  - **Then:** qa. No playtest: nothing shows without subclass data. Docs pass with SC1c's.
- [x] **SC1c (done 2026-12-09: built 3c2c875, a50b615; qa FAIL 4546eba, fix 3ef4eab, qa re-check PASS 851bdb0; smoke 4a68be2 no blocker; docs 97cd6f1), the subclass pick screen (game-lead brief 2026-12-09; BUILD_DEPTH §15.1 rule 4; GDD §6 "Final selection", §11 presentation). ux-designer, one sitting, under about 70 tool calls. `safe to chain`:** no subclass ships, so the screen only shows with test data.
  - **Goal:** the subclass pick reads as a real milestone choice, not a rest-site text list: what each option is, which side it's on, what its passive does, and what cards it brings.
  - **Data from SC1b (f86ffa3, fix ab9b00f):** `RunController.choice_requested` with `choice == "subclass"`. Each option: `id` "subclass:<id>", `kind` "subclass", `subclass_id`, `side` ("class"/"element"), `side_name`, `pool`, `detail` (the `rule_text`), `label` (it bakes in "(Side)": compose from `side_name` instead). Skip: `id`/`kind` "subclass_skip", present only when allowed. Resolve with `RunController.choose(option.id)`. Words: `data/run.json` `ui.subclass`. The card offer that follows is `choice == "reward"` with `offer_rarity == "subclass"` (its own title and line).
  - **Acceptance:**
    1. **A pick screen** (a new screen or a `RunPromptScreen` mode): one panel per option with the name, a side badge (Class or Element, using the parent's name: "Rogue", "Fire"), the `concept` line, the passive `rule_text`, and **a peek at 3 cards** from its pool (name, slot, short text, through the existing card tile or `CardSummary`). The peek is display only: a fixed, deterministic choice (for example the first 3 by rarity then id) that **draws no RNG**, so no stream moves.
    2. **Skip** shows only when the model has it, and reads as declining, not as an option panel.
    3. **Keyboard and controller:** arrows/stick move between panels, Enter/A picks, focus is always visible; mouse hover and click work; hover doesn't jump a scroll (UX3's lesson).
    4. **Layouts:** 2, 3 and 4 options (D62 = C's act 1 can offer 4) fit at 1152x648 and 1366x768 without clipping.
    5. **The subclass card offer** after a pick says it's the new subclass's cards (its title and line), with the subclass name.
    6. **Captures** (1152x648 and 1366x768): 3 options at act 1, 1 option plus skip (the Wizard), the card offer. Use the SC1a/SC1b fixtures through a temporary local data copy that is **not committed** (as qa did for cbe24de), or a test-only path; `git status` clean after.
    7. **Tests:** the screen builds from a model with 1-4 options, skip only when present, focus order, the peek draws no RNG (a stream index unchanged). The four hashes unchanged.
  - **Out of scope:** any real subclass, the reject-cost question (OPEN_ITEMS "Waiting for a later slice"), the HQ.
  - **Files likely:** `src/ui/RunPromptScreen.gd` or a new `src/ui/SubclassPickScreen.gd`, `src/ui/RunOptionCard.gd`, `data/run.json` `ui.subclass`, `data/ui.json`, tests.
  - **Then:** qa, a playtester smoke (with the temporary fixture copy), and the UX3b + SC1b + SC1c docs pass.
- [x] **STAT0, character stats, gear and combat gaps: the design pass (game-lead, docs only; D63 = A, 2026-12-09). One game-lead sitting. `safe to chain`** (docs only; nothing in the game changes).
  - **Status 2026-12-09: written, `docs/STATS.md` (4edd91d), [PROPOSED].** D65 (pace and density), D66 (dodge), D67 (gear source), D68 (Assassin passive) and the doc's approval are in OPEN_ITEMS. Done when he answers and GDD §8, §6 and §14 item 15 are updated from his answers (as META0 closed). Slice sketches: STATS.md §10 (STAT1-2, FEEL1, ENM1-2, PACE1, GEAR1-5); briefs come as each is next. Proposed order (STATS.md §10, DECISIONS "STAT0 defaults"): SC2 -> STAT1 -> SC3 -> FEEL1 -> SC4 -> ENM1 -> ENM2 -> MD1 -> STAT2 -> GEAR1-4 -> PACE1.
  - **Status 2026-12-17: D65 = B, D66 = B, D67 = A + B (extended: an HQ store, selling, a large stash), D68 = B answered;** recorded in GDD §1, §3, §6, §8, §14 item 15 and §15 ("Stash organisation"). `docs/STATS.md` revised to match (DECISIONS 2026-12-17 "STATS revision"): evade replaces the roll-recharge stat, the store and selling, a 1000-item stash, a Fodder archetype in ENM1, PACE1 as bigger waves with a performance gate, GEAR1-6 and STASH1, and PACE1 moved before MD1. **Still open: "STATS ok" on the revised doc and the MD1 ordering call (OPEN_ITEMS).** STAT0 closes on that approval.
  - **Closed 2026-12-17: the director approved it, "STATS ok with changes":** evade cap 95% with diminishing returns past 75%; armour, evasion and energy shield as three defence archetypes any class can build; player resistances capped at 75% each, mostly from gear; shares become the "investment portfolio" and a separate bank account pays for gear. Recorded GDD §3, §7 "Player defences", §8; STATS.md revised (DECISIONS 2026-12-17 "STATS approval"). New questions D70 (bank income) and D71 (armour). Docs only, so no qa or docs pass beyond the next slice's. Next: STAT1a after SC2e (STATS.md §10: STAT1 split into STAT1a and STAT1b).
  - **Goal:** a short doc like META0, `docs/STATS.md` (new, game-lead-owned; add it to CLAUDE.md's ownership list when created), that the director approves before anything is built.
  - **Acceptance:**
    1. **The stat sheet:** which stats exist (crit chance and multiplier, armour, max HP, and the rest), their caps, and how they show (a character sheet on HQ and in the run). What exists today: player armour plumbing (GDD §7 item 9), max HP sources, `damage_mult` and slot cooldown modifiers; no crits, no evade.
    2. **Dodge against Pillar 1 and the density principle:** a random evade stat, or "dodge" stats that improve the dodge roll (charges, recharge, distance, i-frames). Recommend one and ask.
    3. **Sources:** trees, Company Benefits, gear, relics, subclasses; which stat lives where, so nothing stacks past its cap.
    4. **Gear's shape** (GDD §8, Tower of Babel model): slots, rarity, affixes, where it drops (in a run, between runs), whether it modifies slot cooldowns and card behaviour, and the save format.
    5. **Subclasses:** whether the Assassin passive goes back to crits (GDD §6's first version) or stays "isolated" (BUILD_DEPTH §15.3), and how the D64 ambush mark reads beside crits.
    6. **Combat gaps (the director's answer, GDD §8):** hit weight and impact, enemy variety and behaviour, pace and density. Propose slice candidates for each (hit-stop, knockback and impact tuning; enemy archetypes and behaviours). **Density is a GDD §1 director decision ("fewer, more impactful enemies"):** don't assume his answer loosens it. Ask him whether "pace and density" means faster rooms and kills, or more bodies (a new D-number). Art stays dormant; his "art will help" note schedules nothing.
    7. **Effect on the sims and MD1:** gear and new stats add power, so MD1's tuning comes after this is approved; name what the SIM presets need.
    8. **Slices:** each one sitting, smaller than MAP3b's, tagged.
  - **Director questions** go to OPEN_ITEMS from D65 on. GDD §8 and §14 item 15 change only after his answers.

### SC2, Battlemage (game-lead brief 2026-12-09; BUILD_DEPTH §15.2, §15.6, §5 W-D "D56 = A"; GDD §4a spellblade, §6; D56 = A, D61 = as proposed, D62 = C)

Five sittings, run in order, each smaller than MAP3b's. SC2a-SC2c ship engine work first; SC2c's content is the first subclass a player can get. Split, stance trigger and tags: DECISIONS 2026-12-09 "SC2 brief".
- **Hashes by sitting:** SC2a and SC2b hold all four hashes and the map-on golden. SC2c moves the three-act SIM rows (the map-on golden was predicted to move too, but MapGenerator reads no content, so it held at 3529191576 in SC2c1; correction 2026-12-10) (the Wizard's act 1 pick offers Battlemage alone and the bots never skip, so every Wizard sim run is a Battlemage run from act 2). It must not move the 30 s and 90 s wave hashes or the `-Plan` hash, which never reach an act boss. The bot sim `-Rooms 20 -Seed 3` hash moves only if its stub passes the act 1 boss, and SC2c says which.
- **The Rogue rows stay byte-identical through SC2c.** The Rogue holds no subclass yet, and Hands-On Approach is Wizard-only. If a Rogue row or the Rogue's boss-relic draw moves, class gating leaks: that's a defect, not a balance change.

- [x] **SC2a, the bot's close stance (gameplay-dev, one sitting, under about 60 tool calls). No content. `safe to chain`** (bot tooling and two model fields; nothing a player sees changes).
  - **Status 2026-12-09: built 881ad1a, 7bdead4, be3bbfe; qa PASS 50ba4ff** (`docs/reviews/2026-12-09-sc2a-qa.md`; suite 3449 in 266, 0 failures, 3454 in 267 with `sc2a_qa`; hashes unchanged; gate 54.1% in range, close 9/12 wins vs kite 11/12, the baseline for SC2c). **Closed 2026-12-10** with the docs pass 719f42c.
  - **Goal:** the sim can measure a Wizard that fights up close, so SC2c's Battlemage rows mean something. BUILD_DEPTH W-D "Bot": the kiting bot can't measure a melee build.
  - **Starting point:** `tools/wave_sim.gd` already has `-WizardNoKite` (`--wizard-no-kite`, W1b): a ranged class uses the Rogue bot's numbers (back off inside 2.3 m, close in beyond 4.5 m, crowd radius 3 m). `PlanPolicy` already casts an attack card only when an enemy is inside its preview area (`SlotSynergy.enemy_in_area`), so short-range bursts should need no policy change: **confirm that, don't rewrite it.** `_is_ranged_class()` reads the player's light attack shape, so a melee light (SC2b's override relic) drops kiting by itself.
  - **Acceptance:**
    1. **A close stance** in `_bot_step`, selected by one function (`_stance()` or similar) that returns `kite` or `close`. Inputs: the existing ranged check, the existing `-WizardNoKite` flag (kept as an alias), a new `-Stance close|kite|auto` (`--sim-stance=`; default `auto` = today's behaviour exactly), and a stub hook for "the run holds a subclass whose data asks for close" that returns false until SC2b/SC2c add the field. The close stance closes to about 2.0 m (inside a 2.5 m burst), not 4.5 m. Write it so the Rogue path is literally untouched: Rogue runs repeat byte for byte.
    2. **Report lines** (wave sim, both arena and `-Run`): the share of fight time with the nearest enemy within 2.5 m, and the share with 2 or more enemies within 3 m (Hazard pay's condition). Print them for every run, so SC2c can compare stances.
    3. **The gate for the stance**, on the existing `wizard-ward-battlemage` deck with `-Plan -Stance close`, 12+ seeds, three-act `-Run`: no soft-locks, crashes or boss timeouts beyond the kiting bot's on the same seeds; at least 40% of fight time with an enemy within 2.5 m; Spiteful Ward nova procs above 0 (count them from the relay or the damage-by-source line). Report wins against `-Stance kite` on the same seeds; wins are **not** gated. If the 40% isn't met, say why and stop: don't tune enemies.
    4. **SC1c's model request:** `subclass_id` on the subclass card-offer model (`offer_rarity == "subclass"`), and `concept` on each pick option (`SubclassPick`). The UI keeps inferring for now; SC2d switches it.
    5. **SC1b qa's tally:** the wave sim `-Run` prints a subclass pick tally (picks per subclass id, and skips), for the "dominates or is never picked" check. With no subclass data it prints nothing or "none".
    6. **Tests:** the stance function for each input combination (Rogue always close; Wizard `auto` kites; `-Stance close` closes; a melee light closes; `-WizardNoKite` still works); the two model fields; the tally with the SC1a fixtures.
    7. **Hashes:** all four and the map-on golden unchanged; README sim flags listed in the hand-back for the docs pass.
  - **Out of scope:** the override relic, Hazard pay, any Battlemage data, dashing into packs on purpose (the existing "dash in" rule stays), the Assassin's pass-through hook (SC3).
  - **Files likely:** `tools/wave_sim.gd`, `tools/run_wave_sim.ps1`, `src/run/SubclassPick.gd`, `src/run/RunController.gd` or `RewardOffer.gd` (the offer model), tests.
  - **If it runs long:** stop after 1, 2 and 7, commit, and put 3-6 in a `Remaining:` list.
  - **Then:** qa (stance tests, hashes, the gate run). No playtest: nothing a player sees. Docs pass with SC2b's.

- [x] **SC2b1, the attack-override relic hook and the subclass relic weight (gameplay-dev, under about 60 tool calls). Fixtures only. `safe to chain`.**
  - **Status: built e353f19; qa FAIL 8e32b53 (B1, the passive manager wiped the override); fix ea6e37e (overrides keyed by source); re-check PASS 901c460. Closed 2026-12-10, docs pass 719f42c.**
  - **Acceptance:** a relic stat that replaces the class's light and/or heavy attack definition with a named entry in `data/attacks.json` (generic: any relic can use it; validated; refused if the entry is missing). Holding it flips `_is_ranged_class()` for a melee light, and that's intended: test it. A subclass data field that multiplies named relics' offer weight (Battlemage x2 on Hands-On Approach, BUILD_DEPTH §15.2), read as data, never a subclass id check in code. Save and resume keep both. Hashes unchanged (no shipped relic uses the stat yet).
- [x] **SC2b2, proximity: one `enemies_within` condition and Hazard pay's stat (gameplay-dev, under about 60 tool calls). Fixtures only. `safe to chain`.**
  - **Status: built 7467b24; qa PASS 01e8fd2 (suite 3492 in 271, 0 failures; hashes unchanged). Blinks fire `dash_ended`. Closed 2026-12-10, docs pass 719f42c.**
  - **Acceptance:** one generic condition (radius, count) usable by a passive modifier and a buff trigger, evaluated on a cheap tick (the built triggers are all event-driven; nothing fires on "2 enemies came close"). A conditional modifier on the new key **`damage_taken_mult`** (STATS.md §3's name, so STAT1 doesn't rename it), applied to the final damage after armour. No -40% cap yet (STAT1's caps file; STATS.md isn't approved). Check whether blinks fire `dash_ended` and report it (the ward's "dash or blink into enemies" trigger needs it). Hashes unchanged.
- [x] **SC2c, Battlemage content (gameplay-dev, one sitting). `safe to chain`** (new content; it tunes nothing the director has played).
  - **SC2c1 status 2026-12-10: built b5f1270, b637f6f** (battlemage.json, 6 cards, Hands-On Approach; hashes and map-on golden unchanged; Rogue byte-identical; smoke auto 10/12, kite 11/12, 0 boss timeouts). Follow-up before qa: the ward's 0.5 s internal cooldown is shared across its three triggers (DECISIONS "SC2c1 calls"), and `--subclass=` refuses a subclass whose parent isn't the run's class.
  - **SC2c1 done 2026-12-10:** follow-up b765841 (`cooldown_group`, parent check); qa FAIL 3e342e5 (three guards, `enemies_within` text), fixed 78cfd69, 95c6844, re-check PASS 176f7bd; suite 3520, 0 failures. Docs with the SC2 docs pass.
  - **SC2c2 status 2026-12-10: report 2606cfe (`docs/reviews/2026-12-10-sc2c2-sim.md`), measure only.** Wizard auto (gate row, DECISIONS "SC2c2 gate row"): human 5/72 (gate 20-40) and off 43/72 (gate >= 60), **both tripped**; kite 39 / 62 pass; Rogue 38 / 63, identical to MER1-B. Battlemage taken in every run that reached the pick; 0 boss timeouts. Wizard relic medians `relic` 13.0, `safe` 4.0 (each 1.0 under its band). Per rule 11 the trip goes to the director (D69), not tuned. **qa PASS d870600** (`docs/reviews/2026-12-10-sc2c2-qa.md`): numbers re-parsed and matching; Rogue logs identical to MER1-B line for line; the trip is mostly the bot (it barely drafts Battlemage cards, 2-5% of damage, and in close mode never backs off a pack), though off still falls 62 -> 43. **SC2c measured and reviewed; it closes with the SC2 docs pass after SC2d.**
  - **Split 2026-12-10 (game-lead, sitting size): SC2c1 = the content, the guard updates, tests, the three hashes held and the map-on golden re-pinned; SC2c2 = SIM1 at 72 runs (both Wizard stances, pick tally, proximity shares, Rogue byte-identical) as a separate gameplay-dev sitting, then qa.** SC2c1 runs only a 12-seed smoke of `-Run` per Wizard stance to show no crash or soft-lock. SC2b2 qa nits to respect: a modifier `condition` takes only `enemies_within`; `_exit_tree` doesn't strip modifiers.
  - **Acceptance:** `data/subclasses/battlemage.json` (side class, parent wizard, `concept`, Hazard pay "damage taken -15% while 2 or more enemies are within 3 m", the close-stance field, Hands-On x2), its pool, 5-6 `reward` cards per §15.2 (short-range single and AoE bursts at most 2.5 m, +15% over the comparable ranged card, `CardDamageRule` holds; a closing ward whose nova also fires on a dash or blink into enemies or with 2+ enemies within 2.5 m, 0.5 s internal cooldown; at most one legendary), and Hands-On Approach (Wizard boss-tier: light arc 2.0 m 1.8 neutral, heavy burst r2.5 6.5 neutral, the Wizard's wind-up and cooldowns). Update the "no subclass ships" guards on purpose (grep the tests and the SC1 hash notes). **SIM1 at 72 runs**, Wizard rows two ways (stance auto, which closes with Battlemage held, and `-Stance kite`), plus the pick tally, the two proximity shares and the Rogue rows proving byte-identical. A tripped gate is reported, not tuned (§15.1 rule 11).
- [x] **SC2d, pick-screen polish with real data (ux-designer, under about 50 tool calls). `safe to chain`.**
  - **Acceptance:** the one-line "what a subclass is"; Skip wording by act (act 1: "Not now: you'll be offered it again after act 2"; act 2: "Take no subclass this run"); "some of its cards" says the offers come from them (DECISIONS "SC1 smoke triage"); read `subclass_id` and `concept` from the models instead of inferring; gamepad A on `ui_accept` after checking `data/input_bindings.json` for a combat binding on A. Captures with the real Battlemage at 1152x648 and 1366x768. Then qa, a playtester smoke on real data, and the SC2 docs pass.
  - **SC2d status 2026-12-10: built f70aca0** (captures `docs/playtests/img/sc2d/`). Remaining: peek text at 1152x648 (SC2d2). qa next.
- [x] **SC2d2, pick-screen peek text at 1152x648 (ux-designer, under about 30 tool calls). `safe to chain`.**
  - **Acceptance:** a one- or two-option subclass pick no longer scales its panel to ~0.58 at 1152x648: a wider layout (`src/ui/RunPromptScreen.gd`, `src/ui/RunOptionCard.gd`) so the peek text is at least about 11 px and Point-Blank Review's slot tag doesn't crowd its name; 3-4 options still fit (sc1c_qa fit test green). Re-capture `real_act1`, `real_act2`, `real_offer` at both sizes into `docs/playtests/img/sc2d/`. Then qa (folded with SC2d's re-check if SC2d's review is still open), playtester smoke, the SC2 docs pass, playtest tag.
- [x] **SC2d3, pre-tag fixes from the SC2 smoke (gameplay-dev, under about 40 tool calls). `safe to chain`** (spec compliance and text, no tuning). Smoke: `docs/playtests/2026-12-10-sc2-smoke.md` (738831a, no blocker).
  - **Closed 2026-12-10:** built 032ad82, fix f3c0721; qa PASS c087fbb (suite 3535 in 276, 0 failures; hashes unchanged). SC2c, SC2d, SC2d2 and SC2d3 closed together with the SC2 docs pass 5f7f490; tag `playtest-2026-12-10-SC2`.
  - **Acceptance:**
    1. **The pick-time subclass card offer shows 3 cards** (BUILD_DEPTH §15 "at the pick: an immediate card offer of 3 cards from the new subclass pool"). Today it rolls the act's rarity table, and after act 1 (commons only) Battlemage has just 2 commons, so the offer shows 2. Rule (DECISIONS "SC2d3 offer fill"): roll as now; if fewer than `offer_size` cards are eligible, fill from the pool's next rarity up (rare, then legendary last), never a duplicate. Data-driven, not a Battlemage check. Test with the shipped pool after act 1 and act 2.
    2. **Short-range cards say their reach.** Generated card text (`CardSummary`) shows the range for an attack whose max range or radius is short (Battlemage's bursts at 2.5 m, e.g. "12.1 neutral damage, up to 2.5 m"); pick the threshold so the Wizard's normal ranged cards don't change (list which cards' text changed). Keep `rule_text` length guards green.
    3. **`--deck=` accepts a subclass pool's cards when `--subclass=` names that subclass** (smoke finding 4), so a deck of Battlemage cards can be launched for play and capture. Add a `wizard-battlemage` preset deck that uses them, and the README flag note goes in the hand-back.
    4. Tests; the named suites plus the guards touched; hashes and the map-on golden unchanged (the wave sim doesn't use the pick-time offer at 2 vs 3 if it does, report the hash move, don't hide it).
  - **Out of scope:** Closing Ward's nova size and number stacking, HUD bleed-through on the pick dim, the "HA" relic tile (director's play first; smoke findings 3 and 5 are Known issues).
  - **Then:** qa, then the SC2 docs pass and the playtest tag.
- [x] **SC2e, Battlemage tuning. Unblocked 2026-12-17: the director chose D69 = B, "tune now, without my play".** That answer overrides the `needs your play first` gate for SC2e only. Two sittings, run in order; SC2e2 runs only if SC2e1's rows are still out of band. Game-lead brief 2026-12-17 (DECISIONS "SC2e split").
  - **Director 2026-12-22: D73 = D.** The Battlemage is accepted as a risky pick with no further tuning; SC2e closes after SC2f, with its docs pass. Eyes 77 = keep it (no expiry needed).
  - **Closed 2026-12-22 (game-lead):** SC2e1 qa ae10f23, SC2e2 no data shipped, SC2e3 qa a50ff23 (exit missed, D73 = D), SC2f below. Docs pass 3a3b0c5.
  - **Baselines (SC2c2, `docs/reviews/2026-12-10-sc2c2-sim.md`, 72 runs, `-Route first`, seeds 1/13/25/37/49/61):** Wizard auto (close, the gate rows): human 5 (band 20-40), off 43 (floor 60). Wizard `-Stance kite`: human 39 (ceiling 40), off 62 (floor 60). Rogue 38 / 63 (byte-identical to MER1-B). Wizard relic medians `relic` 13.0, `safe` 4.0 (each 1.0 under its band).
- [x] **SC2e1, the sim drafts the subclass, then re-measure (gameplay-dev, under about 60 tool calls). No game content changes. `safe to chain`** (sim tooling; nothing a player sees changes).
  - **Status 2026-12-17: built 3ca0738, 65fdcb7 (`docs/reviews/2026-12-17-sc2e1-sim.md`); qa PASS ae10f23 (`docs/reviews/2026-12-17-sc2e1-qa.md`; full suite 3542, 0 failures; hashes unchanged; Rogue identical to SC2c2).** Wizard auto human 5, off 37 (out of band); kite 38 / 64; drafting fires (+30% pool picks) but the pool's damage share is only 3.7-5.4%, so SC2e2 runs. Back-off off by default (`-Draft full`). Closes with the SC2e docs pass.
  - **Goal:** the close rows measure a Battlemage build, not a ranged deck standing at 2 m (qa d870600).
  - **Acceptance:**
    1. **Subclass drafting in the wave sim's reward policy** (`tools/wave_sim.gd` `_policy_choose`, or `SubclassPick`/reward-policy helpers): once the run holds a subclass, the bot prefers cards from that subclass's pool. It reads the held subclass's pool and card tags from data, **never a subclass or card id**. Keep the existing skip rate and randomness otherwise, so the human preset stays human-like. Write the weight as one named constant and say its value. **Draft toward the pool only when the stance resolves to the tight close path** (the subclass asks for close and the bot isn't forced to kite), so the `-Stance kite` rows stay comparable to SC2c2. A kite-row change after this is a bot effect to report, never a reason to run SC2e2.
    2. **Close-stance pack handling:** if the close stance never backs off a pack (qa: "walks to 2 m and never backs off"), add one data-free rule: when 3 or more enemies are within 2.5 m and HP is under 50%, step back to about 4 m until a Battlemage burst is ready. Gate it on the tight close path only (`tools/wave_sim.gd` ~line 888: `not ranged and BotStance.tight(...)`, the path that closes to about 2.0 m), **not** on `_stance() == "close"`: the Rogue also resolves to close and must stay byte-identical. If it doesn't help, say so and leave it off.
    3. Optional: a sim-only "killed by" line per loss (enemy archetype or boss move), if cheap.
    4. **Re-run SIM1 at 72 runs:** Wizard auto and `-Stance kite`, human and off, plus the pick tally, the two proximity shares, and the damage share from Battlemage cards and the ward (it was 2-5%). The Rogue rows must stay byte-identical to MER1-B.
    5. **Hashes:** the 30 s and 90 s wave hashes and the `-Plan` hash unchanged (they never reach a subclass pick). The bot-sim `-Rooms 20 -Seed 3` hash: report whether it moves.
    6. Tests: the drafting preference reads the pool from data (a fixture subclass works the same way); the Rogue path untouched.
  - **Out of scope:** any change to Battlemage data, cards, relics, enemies or shared numbers. That's SC2e2.
  - **Then:** qa (numbers re-parsed, Rogue byte-identical). If both Wizard auto rows land in band (human 20-40, off >= 60) and the kite rows stay in band, SC2e2 is skipped and SC2e closes with a docs pass.
- [x] **SC2e2, Battlemage buffs to the bands (gameplay-dev, under about 60 tool calls). `needs your play first`, waived by the director (D69 = B, 2026-12-17).** Runs only if SC2e1 leaves the Wizard auto rows out of band.
  - **Status 2026-12-17: both rounds missed; no data shipped (b734517, `docs/reviews/2026-12-17-sc2e2-sim.md`).** Auto human 5 -> 11 -> 11, off 37 -> 50 -> 54; the kite human guard broke (38 -> 48 -> 52); round 1's cards broke the BUILD_DEPTH §15.2 "+15%" band (+73% to +157%). Data reverted (checked: `git diff 21724c7 b734517` touches only the report and the new `sc2e2_wave_sim_gate` test, which STAT1a's qa folds into its suite run). **Goes to the director as D72; SC2e stays open (eyes 77 doesn't expire until SC2e closes).**
  - **Goal:** the Battlemage pays for closing in: the Wizard auto rows land in band.
  - **Acceptance:**
    1. **Change only Battlemage-owned data:** `data/subclasses/battlemage.json` (Hazard pay's value or condition), its pool's cards (damage, radius up to the 2.5 m rule, cooldowns), Closing Ward and Spiteful Ward, and Hands-On Approach. No enemy, shared card, class or relic change outside that list. `CardDamageRule` still holds; a card that needs to break it is reported, not shipped.
    2. **Target rows (72 runs, as SC2c2):** Wizard auto human 20-40, off >= 60.
    3. **Guard rows:** Wizard `-Stance kite` human stays <= 40 and off >= 60. **The kite human row is 39, one under its ceiling,** so prefer buffs that only pay when close (Hazard pay, short-range card damage, the ward's close trigger) over anything a kiting Wizard also gets. Rogue rows byte-identical.
    4. **Relic medians** (`relic` 13.0, `safe` 4.0, each 1.0 under band since SC2c): reported, not gated here; they go to MD1 with the other thin margins.
    5. Say each old -> new value (the changelog needs them). At most two tuning rounds of 72 runs each. If the rows still miss after that, stop and report: it goes back to the director as a proposal.
    6. Hashes: the 30 s and 90 s wave hashes and `-Plan` unchanged. Tests and guards green.
    7. **From SC2e1 qa (ae10f23):** judge the bands on 72-run totals (per-seed swing is 3-5 wins); keep `-Draft none` as the A/B baseline; re-run one kite seed and one Rogue seed (49 or 61) on the default arm, since those SC2e1 files predate `-Draft`; add a test for the `wave_sim.gd` drafting gate wiring (`_tight_close()`), not only `BotStance`. SC2e1 found the gap is the pool's damage (3.7-5.4% share), not the bot's drafting.
  - **Then:** qa, a playtester smoke on the Battlemage (Closing Ward's nova size was flagged in the SC2 smoke; card text shows the new numbers), the SC2e docs pass, a playtest tag. **Eyes 77 expires at SC2e's close (default: keep the reject cost).**
  - **Director 2026-12-21: D72 = B, fix the bot first.** SC2e3 below replaces a third tuning round.
- [x] **SC2e3, the close bot plays the Battlemage on purpose, then re-measure (gameplay-dev, under about 60 tool calls). No game data changes. `safe to chain`** (sim tooling; nothing a player sees changes). Runs after STAT1a and its qa (DECISIONS 2026-12-21 "SC2e3 scope").
  - **Goal:** find out whether the Battlemage build or the bot is weak. Today's close bot walks to 2 m, presses slots at random (`tools/wave_sim.gd` ~line 973) and dies in act 2.
  - **Engine fact (checked 2026-12-21):** `dash_ended` fires only for a Movement-card dash (`Player.gd` ~line 570: `_forced_move_card_id != ""`). The Space dodge never fires it. So a "dash-in nova" needs the bot to cast its Movement card into a pack while the ward is up. A dodge won't do it.
  - **Acceptance:**
    1. **Tight close path only.** All new behaviour sits behind `_tight_close()`. The `-Stance kite` rows, the Rogue rows and the four hashes (30 s 3172486861, 90 s 916264160, `-Plan` 2427461800, bot-sim 3476063471) must stay byte-identical. That's a hard check, and it comes free because no data changes.
    2. **Read it from data, never ids.** The bot finds "a held-pool buff card whose effect has `triggers`" (the ward) and "a held-pool card with an `enemies_within` condition" (the crowd-bonus cards) by reading card data. A fixture card works the same way (test).
    3. **Ward on purpose:** when the ward's slot is ready and an enemy is within about 4 m, or the bot is closing in on a pack, cast it. Don't fire it at random, and don't hold it when nothing is near.
    4. **Dash in while warded:** while the ward buff is active and its Movement card is ready, cast the Movement card toward the nearest pack (aim at the densest point within the card's range) so `dash_ended` lands with 1+ enemy within 2.5 m. Crowd-bonus cards wait until their `enemies_within` condition is live, up to a short cap (about 1.5 s, one named constant), then fire anyway.
    5. **Human-like stays human-like:** the human preset keeps `_human_lag` and its usual miss and skip randomness on these presses. Name every new constant and give its value.
    6. **Report, separating "couldn't" from "didn't":** per row, the number of runs that held the ward, ward uptime %, nova procs per run, the Battlemage cards' and ward's damage share, and loss rooms by act. Optional upper-bound row: `--deck=wizard-battlemage --subclass=battlemage --full-deck`, human and off, 12 runs each, labelled informational.
    7. **Re-run at 72 runs** (seeds 1/13/25/37/49/61, `-Route first`, default `-Draft` arm): Wizard auto human and off. Kite rows: one seed per preset, to show byte-identity. Rogue: one seed (49), the same.
    8. Tests: the data read (ward and crowd cards found from data, fixture works), and the gate (none of it runs off the tight close path).
  - **Exit, decided now so this doesn't become a third open loop:** if both Wizard auto rows land in band (human 20-40, off >= 60), SC2e closes with no data change. If they miss, stop and report. The director gets one call (A play first, C widen the band, D judge only the kite rows) with the new numbers. No tuning round runs inside this slice.
  - **If it runs long:** stop after 1-5 and 8, commit, and put the 72-run re-measure under `Remaining:`.
  - **Out of scope:** any data change (cards, subclass, relics, enemies); the kite stance; PlanPolicy (`-Plan`) behaviour.
  - **Files likely:** `tools/wave_sim.gd`, a small helper beside `BotDraft` / `BotStance` (for example `tools/BotBattlemage.gd` or a function in `BotDraft`), tests, `docs/reviews/<date>-sc2e3-sim.md`.
  - **Then:** qa (numbers re-parsed, byte-identity checked). No playtest. Then the SC2e docs pass (SC2e1-SC2e3, plus STAT1a if it's closed), and eyes 77 expires (default kept) unless he answers it.
  - **Status 2026-12-21: built 9ff1c17, bef6f03, 19fb22e (`docs/reviews/2026-12-21-sc2e3-sim.md`); qa PASS a50ff23 (`docs/reviews/2026-12-21-sc2e3-qa.md`; full suite 3585, 0 failures; hashes unchanged; kite and Rogue byte-identical). The exit was missed:** Wizard auto human 5 -> 1, off 37 -> 25. Ward held in 33 and 47 of 72 runs, up about 14% of the time when held. Battlemage damage share 2.5% and 5.3%, unchanged. qa's partial A/B (seeds 1 and 13) says part of the off drop comes from the managed slots losing their random presses. Even that arm only gets back to SC2e1, which is out of band. **Goes to the director as D73.**
- [x] **SC2f, the crowd-card "live" glow (gameplay-dev, under about 30 tool calls). `safe to chain`** (a bug fix: the glow the cards were built to have). Runs before the director plays the Battlemage, or with the next gameplay-dev sitting.
  - **Bug:** `SlotSynergy.condition_live` (`src/cards/SlotSynergy.gd:106-136`) has no `enemies_within` case, so it returns false. Open Door Policy's and Mandatory Hug's slot glow never lights, and PlanPolicy never sees them live (SC2e3, confirmed by qa a50ff23).
  - **Acceptance:** add the case, reusing `EnemyProximity.condition_met`, the cast-time check, so the glow and the cast agree. Add a regression test that the glow is true with enough enemies in radius and false without. The `-Plan` hash may move. Report it, and qa re-baselines it in the same pass, because PlanPolicy now sees these cards live. The 30 s, 90 s and bot-sim hashes stay unchanged. Fold in the CardSummary `enemies_within` DEFAULT_TEXT nit (Known issues), which touches the same condition.
  - **Then:** qa. A playtester smoke screenshot of the glow lit in a crowd (`--deck=wizard-battlemage --subclass=battlemage --full-deck`). Closes with the SC2e docs pass.
  - **Closed 2026-12-22:** built 6f54e49; qa PASS 8d2cb90 (full suite 3588 in 283, 0 failures; four hashes unchanged); capture scenarios df88afd (its full suite deferred to STAT1b's qa, DECISIONS 2026-12-22); smoke 166dbca, glow re-shoot PASS 87bd331 (4/4); docs pass 3a3b0c5. Closing Ward has no glow by design (DECISIONS 2026-12-22).

### STAT1, the stat sheet plumbing (game-lead brief 2026-12-17; `docs/STATS.md` §3-§5, approved; GDD §3, §7, §8)

- [x] **STAT1a, stats file, caps, crit and evade rolls, StatSheet (gameplay-dev, under about 60 tool calls). No content. `safe to chain`** (nothing a player sees changes at 0% crit and evade).
  - **Status 2026-12-21: built 906c8dd; qa FAIL on 906c8dd, then PASS with qa's test fixes 047d8d1 (`docs/reviews/2026-12-21-stat1a-qa.md`).** Three sc2b2 cases had pinned the old behaviour, a `damage_taken_mult` stack past the new 0.6 floor, and qa rewrote them to assert the floor. The full suite ran on 160a3e7: 3568 cases, with 6 assertions red, all in those three cases. The expected total is now 3574, not re-run yet. SC2e3's qa full run confirms it. Hashes unchanged. It closes with the SC2e docs pass. **Closed 2026-12-22** (suite confirmed 3585 by SC2e3 qa a50ff23; docs pass 3a3b0c5).
  - **Goal:** the plumbing for STATS.md §3: one data file of player stats with their caps, one place that applies caps when a final value is read, the crit and evade rolls, and one `StatSheet` helper the character sheet and sims will share.
  - **Step 0, before any code (report it in the hand-back):** grep `data/` (trees, Benefits, relics, subclasses, cards) and `data/sim_accounts.json` for the highest reachable stack of each stat that gets a new cap: `move_speed` +40%, `damage_taken_mult` -40%, `money_mult` +50%, plus any other new cap in the file. **If a shipped source or the `max` sim account already exceeds a cap, don't apply that cap:** report it (capping it would be a balance change), leave that stat uncapped, and continue.
  - **Acceptance:**
    1. `data/stats.json`: every player stat in STATS.md §3's table with its base, cap or floor, display name and group. Validated at load like the other data files (schema test). Keys this slice introduces: `crit_chance`, `crit_chance.light`, `crit_chance.heavy`, `crit_mult` (base 1.5, cap 4.2; crit damage adds in points), `evade_chance` (cap 0.95, soft cap 0.75 with each point above counting half, both data), `money_mult` (cap +50%; no consumer yet beyond the stat), and the cap for the existing `damage_taken_mult` (-40%). Resistances, energy shield and `damage_type` are STAT1b, not here.
    2. **Caps in one place:** a single reader applies the cap and soft cap when a final value is read. No call site applies its own cap. Tests: a stack past each cap reads as the cap; the evade soft cap maps raw 0.75 -> 0.75, 0.95 -> 0.85 and 1.15 -> 0.95.
    3. **Crit (STATS.md §3 rules 1-6):** rolled once per card hit after the damage rules and before armour or resistance; light and heavy attacks only through `crit_chance.light` and `crit_chance.heavy`; status ticks never crit.
    4. **Evade (STATS.md §4):** direct enemy and boss hits only, not DoT ticks or standing hazards; rolled before armour; an evaded hit deals nothing and applies no on-hit effects.
    5. **RNG isolation:** `crit_rng` and `evade_rng` are seeded with their own salt, **without drawing from any existing RNG or stream**, and **draw nothing at 0%**. Test: after a scripted fight at 0% crit and 0% evade, the `status_rng` and `card_rng` states and the run stream index match a run without this code path. That test is the reason the hashes hold.
    6. **Readouts as code paths:** a crit shows a bigger yellow number with "!" and a short extra hit-stop (data); an evade shows a grey "Evaded" word over the player. Neither can show in play at 0%, so cover them with one scenario or unit test each; no playtester pass.
    7. **`StatSheet` helper:** given a player (or a loadout's modifiers), it returns each stat's final value, raw value, cap and whether it's capped. Pure read, no RNG. STAT2's screens and the sims will use it.
    8. **Hashes:** 30 s 3172486861, 90 s 916264160, `-Plan` 2427461800, bot-sim 3476063471 unchanged; the Rogue and Wizard SIM rows unchanged (a 12-seed smoke of `-Run` per class is enough, since nothing gives crit or evade).
  - **Out of scope:** resistances, energy shield, damage types and the damage order (STAT1b); any content granting crit or evade (SC3 and gear); the character sheet screens (STAT2).
  - **Files likely:** `data/stats.json` (new), `src/core/StatModifiers.gd` or a new `src/core/StatCaps.gd` / `StatSheet.gd`, `src/combat/Health.gd`, `src/player/Player.gd`, the card damage path, `data/vfx.json`, tests.
  - **If it runs long:** stop after 1, 2, 5 and 8, commit, and list the rest under `Remaining:`.
  - **Then:** qa (also runs the full suite, which covers SC2e2's untested `sc2e2_wave_sim_gate` test). No playtest. The docs pass waits for the next slice close with a player-visible change, or STAT1b.

- [x] **STAT1b, the defence layers: damage types, resistances, energy shield, the damage order (gameplay-dev, under about 60 tool calls). No content. `safe to chain`** (nothing a player sees changes at 0 ES and 0 resistance, and every enemy hit stays physical). Game-lead brief 2026-12-22; `docs/STATS.md` §3-§4 (approved 2026-12-17), GDD §3, §7 "Player defences"; D71 = A.
  - **Goal:** the rest of STATS.md §4's plumbing, so ENM1 can give enemies elemental attacks, GEAR5 can roll resistances and ES, and STAT2 can show them.
  - **Step 0, before any code (report it in the hand-back):** (a) map what already exists. `Health.take_damage` already takes a `damage_type`, splits armour from resistance through `ArmorConfig.is_non_elemental`, and has a `resistances` dictionary. Say what's there, what's missing, and where enemy and boss hits set their type today. (b) Grep `data/` and `data/sim_accounts.json` for the highest player armour reachable at once (Closing Ward and Spiteful Ward +25, Sick Day +15, Ward, Sabbatical, Second Opinion, Brawl Clause, trees, relics). Reduction is armour / (armour + K), K = 50, so the 50% cap binds only above 50 armour. If a reachable stack passes 50, raising the player cap to 75% (D71) moves the sims. That's still a director decision to apply, so apply it, and list which rows or hashes it can move.
  - **Acceptance:**
    1. **`damage_type` on every enemy and boss hit,** read from attack data with the default `physical`. No shipped attack changes type. The hashes hold because everything stays physical.
    2. **Player resistances** from `data/stats.json` (`resist.fire`, `resist.cold`, `resist.lightning`, `resist.poison`; the list is data, so a new element adds a key). Base 0, cap 75% each, applied by StatCaps, the one cap reader. An elemental hit uses the matching resistance. Physical and neutral hits use armour. Enemies keep their own resistance data and cap. Test: a fire hit at 40% `resist.fire` takes 60%, and a stack past the cap reads 75%.
    3. **Player armour cap 75% (D71 = A); enemies and the boss stay at 50%.** Both values are data in `data/armor.json` (for example `armor_reduction_cap` 0.5 plus `player_armor_reduction_cap` 0.75). Test: 150 player armour gives 75% and 150 enemy armour gives 50%. Apply it even if Step 0 shows it moves a row. Report the old and new values, and qa re-baselines.
    4. **Energy shield (STATS.md §4 rules 1-5):** stats `energy_shield` (base 0), `energy_shield_delay` (base 2.0 s, floor 0.8 s) and `energy_shield_regen` (25% of max per second), all in stats.json. ES takes damage before HP. Any hit that reaches it, a DoT tick included, restarts the delay; then it refills at the regen rate. It starts each room full. Healing restores HP only. **At 0 max ES: no timer, no state change and no draw**, so the hashes hold. Expose `energy_shield` and `energy_shield_max` with a changed signal for STAT2's bar. No HUD work here.
    5. **The damage order (STATS.md §4), in one function:** evade (direct hits only) -> armour or resistance -> `damage_taken_mult` -> ES -> HP. Unit-test the order with all five layers active on one hit.
    6. **Fold in the STAT1a qa nit:** an evaded hit, boss hits included (`Boss._charge_sweep` and the other boss attack paths), fires no screen shake, no hit-stop and no `attack_landed(true)`. Test it with a forced evade.
    7. **StatSheet** reports the new stats (resistances, ES and its delay and regen, the player armour cap) with raw, final, cap and capped, like STAT1a's.
    8. **Hashes:** 30 s 3172486861, 90 s 916264160, `-Plan` 2427461800, bot-sim 3476063471 unchanged, unless Step 0(b) shows the armour cap moves them. Then report each old -> new value and the reason. Run a 12-seed `-Run` smoke per class.
  - **Out of scope:** any content giving resistance, ES or an elemental enemy attack (ENM1, ENM2, GEAR5); the ES bar and the character sheet (STAT2); `move_speed`'s cap (MD1); `StatSheet` class bases (STAT2).
  - **Files likely:** `src/combat/Health.gd`, `src/combat/ArmorConfig.gd`, `data/armor.json`, `data/stats.json`, the StatCaps and StatSheet helpers from STAT1a, `src/player/Player.gd`, the boss and enemy attack paths (for `damage_type` and the evade-feel nit), tests.
  - **If it runs long:** stop after 1, 2, 3, 5 and 8, commit, and put ES (4), the evade nit (6) and StatSheet (7) under `Remaining:` for a second sitting.
  - **Then:** qa, which also runs the full suite and so covers df88afd's deferred run (DECISIONS 2026-12-22). No playtest, since nothing is visible. The docs pass waits for SC3 or the next player-visible close, unless STAT1b moves a sim row.

### SC3, the Rogue subclasses: Assassin and Thief (game-lead brief 2026-12-23; BUILD_DEPTH §15.1, §15.7, §15.8; STATS.md §7; GDD §5, §6; D61, D64 = A, D68 = B)

**Closed 2026-12-29: SC3a-SC3g and STAT1b, docs pass f1d6667, dedf19c, tag `playtest-2026-12-29-SC3`.**

Six sittings, run in order, all `safe to chain` (new content; nothing here tunes a slice the director hasn't played). Engine first, then content, then ux, then one measurement of the finished pair.
- **No tag and no SIM baseline between SC3b and SC3d.** With only the Assassin shipped, the Rogue's class side is a lone option with a skip, so those rows are throwaway.
- **Hashes:** the 30 s (3172486861), 90 s (916264160) and `-Plan` (2427461800) hashes hold through all of SC3, since they never reach an act boss. SC3a and SC3c also hold the bot-sim hash (3476063471) and every SIM row. SC3b and SC3d report the bot-sim hash either way. Three-act Rogue rows move from SC3b on, by design. Wizard rows stay byte-identical throughout: if one moves, class gating leaks, and that's a defect.

- [x] **SC3a, the mark engine (gameplay-dev, under about 60 tool calls). Fixtures only. `safe to chain`.**
  - **Status 2026-12-23: built 38832eb, ac79a38, aa259a5;** four hashes unchanged, 12-seed `-Run` smoke identical to its parent. Step 0: the final boss and both mini-bosses can be marked with no fix. **qa PASS 0576cf4, 48f3b42** (`docs/reviews/2026-12-23-sc3a-qa.md`; full suite 3625 in 286 with 1 failure, a missing test teardown in `sc3a_mark`, fixed by qa and re-run in the 3 affected suites only). Closes with SC3f's docs pass.
  - **Goal:** everything the Assassin's data needs, with nothing shipped that uses it.
  - **Step 0 (report it in the hand-back):** confirm that a dash card with `pass_through`, `hit_radius` and `status_id` applies a status to each enemy passed, **including the final boss and a mini-boss** (body size, hurtbox, status immunity). If a boss can't be marked, fix it here: the kit is about single targets.
  - **Acceptance:**
    1. The status effect type `damage_taken_up` with a data `bonus` (validated: above 0, at most 1.0). Several such statuses on one target add up. It multiplies the player's direct hits (cards, light and heavy attacks, relic hits) and not status or zone ticks, before the crit roll, in the one damage function in `Health.gd`. No draw and no cost when the target holds none.
    2. A trigger can act on **each enemy a Movement-card dash passed through**. Extend `dash_passed_through` or add a per-enemy event (your call, say which). Chasing Paper keeps firing once per dash. An enemy that died during the dash is skipped safely.
    3. **Relic gating by subclass pool:** a relic whose `pool` is a subclass pool is offered only while the run holds that subclass, on every offer path (elite, relic room, merchant, event, dig, boss, starter drops). Known gap: `RelicOffer.for_run` reads `CharacterDatabase.pools` and not the held pools. Test each path with a fixture.
    4. The subclass passive accepts `crit_chance` and `crit_mult`, and a buff accepts `crit_chance` with `refresh`. Prove each reaches the crit roll.
    5. Tests: the mark alone, both marks (+40%), mark x crit, refresh without stacking, ticks not boosted, the boss case, Walk Through Everyone and the dodge not marking.
    6. All four hashes unchanged, plus a 12-seed `-Run` smoke per class.
  - **Out of scope:** any shipped card, relic, status or subclass; icons and outline (SC3e); bot dash-through behaviour (none in SC3).
  - **Files likely:** `src/combat/Health.gd`, `StatusEffectManager.gd`, `StatusDatabase.gd`, `src/player/Player.gd`, `src/core/CombatEvents.gd`, `src/relics/RelicSchema.gd`, `RelicManager.gd`, `RelicOffer.gd`, tests.
  - **If it runs long:** stop after 1, 2 and 6, commit, and put 3-5 under `Remaining:`.
  - **Then:** qa. No playtest and no docs pass of its own.
- [x] **SC3b, Assassin content (gameplay-dev, under about 60 tool calls). `safe to chain`.**
  - **Status 2026-12-23: built 69d90b7, 83cdb21, 14696c2;** four hashes unchanged, Wizard 12-seed smoke identical to its parent, Rogue 9 -> 11 of 12 (too few to judge). No single clean suite run yet. Follow-up before qa (DECISIONS "SC3b triage"): detonations don't get the mark; the relic becomes "Noted, Thanks" (`noted_thanks`). **Follow-up done 19695e9** (that detonation is now 180, or 360 on a crit; hashes unchanged). **qa PASS 9ec9e7b, bb892c9** (`docs/reviews/2026-12-23-sc3b-qa.md`; full suite 3641 in 288, 0 failures). Closes with SC3f's docs pass.
  - **Acceptance:** §15.7 as data: `data/subclasses/assassin.json`, its pool, the two statuses, 6 cards, the relic. `CardDamageRule` holds for every damage card. Generated card text reads correctly for the mark, "if Marked" and crit chance. Update the "only Battlemage ships" and "a Rogue is never offered a subclass" guards on purpose. Add a `rogue-assassin` preset deck and a capture scenario that dashes through a pack and a boss, then hits a marked target. Recheck DECISIONS 2026-12-21's "a status detonation may crit" with real numbers (Exsanguinate and Open a Vein at 200%) and report the biggest hit. A detonation also gets the mark's bonus today (SC3a), so include mark x crit x detonation. Fold in the SC3a qa nit: `StatusDatabase.validate_entry` rejects a `bonus` key on any other effect type. 12-seed smoke, hashes. Then qa.
- [x] **SC3c, the Thief engine (gameplay-dev, under about 60 tool calls). Fixtures only. `safe to chain`.**
  - **Status 2026-12-23: built 894a764, 12c72ba;** four hashes unchanged, both 12-seed smokes identical to the parent. Step 0: nothing rejects a drafted off-class card. **qa PASS 2d2ba6b, ef711d3** (`docs/reviews/2026-12-23-sc3c-qa.md`; 87 named suites, 1184 cases, 0 failures; full suite at SC3d). Closes with SC3f's docs pass.
  - **Step 0:** grep for anything that rejects an off-class card in a run: deck rules, save and resume, `RunState.from_dict`, the player's slot setup, the deck screen, the merchant's removal list, sim drafting.
  - **Acceptance:** `money_mult` applied to a won fight's payout **after** the seeded roll, rounded, so the gold stream doesn't move (not to events or refunds). The `steal` field (§15.8), validated, on its **own** seeded stream, with no extra draw in a run without it. A stolen card can be drafted, cast, saved, resumed and removed. The offer model carries `stolen: true` and the source pool for SC3e. All hashes and SIM rows unchanged. Then qa.
- [x] **SC3d, Thief content (gameplay-dev, under about 60 tool calls). `safe to chain`.**
  - **Status 2026-12-23: built c2b13a3, f15ce25;** four hashes unchanged, Wizard 12-seed smoke identical to its parent. Rogue 12-seed smokes: random 8, Assassin 10, Thief 8 of 12 (too few to judge). **qa PASS 8f67438, 61a03cd** (`docs/reviews/2026-12-23-sc3d-qa.md`; full suite 3670 in 291 with 1 failure, a stale card list in `map4_qa` that qa updated and re-ran alone). Closes with SC3f's docs pass.
  - **Acceptance:** §15.8 as data: `data/subclasses/thief.json`, its pool, 6 cards. Guards updated for a two-option Rogue pick. The `RunChoices.gd:233` one-liner (`subclass_id` from the held pick, not the pool). From SC3c: the map hover's fight pay shows a Thief's real range, and the comment at `SubclassDatabase.gd:12` names code that doesn't exist (`SubclassSteal`). A `rogue-thief` preset deck (no Wizard cards: `DebugDecks` rejects off-class cards, and that stays). A way to force a subclass in the wave sim, if there isn't one, for SC3f. 12-seed smoke for each. Then qa.
- [x] **SC3e, readability (ux-designer, under about 60 tool calls). `safe to chain`.**
  - **Status 2026-12-23: built 28ac1a9..6f836cc;** four hashes unchanged, named suites pass apart from one intermittent failure in `sc3d_qa` (the 2 s payoff window test failed once, then passed twice). **qa FAIL fd4304d on one blocker** (`docs/reviews/2026-12-23-sc3e-qa.md`): B1, `mark_cue` validation accepts wrong-type values. What the player sees is fine. 39 named suites: 376 cases, 0 failures; `sc3e_qa` has one test red on purpose until B1 is fixed. **Fixed 104e6c4 (B1), 192db77 (N4: each status word keeps its own colour, stack counts too);** 12 named suites, 0 failures. **qa re-check PASS 83d5956, a570f77** (same review file; four hashes match). Closes with SC3f's docs pass.
  - **Starting point (SC3b qa):** "Marked" and "Noted" show only as a one-time intro word, once per launch, over the first enemy to get each (`src/ui/StatusStackLabel.gd`). Every later mark shows nothing.
  - **Acceptance:** the mark reads at a glance on every marked enemy, every time, in a crowd and on a boss, for as long as it lasts: an icon over the enemy plus a tinted outline (STATS.md §7), distinct from Bleed, Burn and stun. Crit numbers stay readable beside it. A stolen card is labelled in the reward offer. The Thief's passive text becomes "One card in each room reward is stolen from another class." (DECISIONS "SC3d triage"). The two-option pick at 1152x648 reaches about 11 px (8.9 today; DECISIONS "SC2d qa triage"), and the other SC2d nits in STATE. Captures at 1152x648 and 1366x768. Then qa.
- [x] **SC3f, measure and close (gameplay-dev measures, then qa, playtester, tech-writer). `safe to chain`.**
  - **Order:** SC3f1 measures (gameplay-dev), SC3f2 is qa with the full suite, then the playtester, the docs pass and the tag. SC3f1 first checks that the Rogue's 38 / 63 rows (last confirmed at SC2e3, before STAT1) still hold just before SC3 (`38832eb^`), and re-measures them in full if a seed differs.
  - **Status 2026-12-29: SC3f1 measured (dfc18ba..c6687bc, `docs/reviews/2026-12-23-sc3f-sim.md`).** Rogue human 43 (ceiling 42) and off 58 (floor 62): both trip, sent to the director as D74. Relic medians pass (15.0 / 6.0), Wizard identical over 48 runs. **SC3f2 qa PASS 4593d14, acf27fd** (`docs/reviews/2026-12-29-sc3f-qa.md`; full suite 3713 in 296 with 1 failure, a missing test reset, fixed and re-run in named suites only). **Playtester smoke dc367c3, c2f6c4e: no blocker** (`docs/playtests/2026-12-29-sc3-smoke.md`). SC3g goes in before the docs pass and tag.
  - **For the playtester:** whose icon is whose in a tight pile (N2, N5), the icons over the stun stars, and status text over the boss bar's info line (N3).
  - **Acceptance:** SIM1 at 72 runs for the Rogue, three ways: the random pick, Assassin forced, Thief forced. Plus the pick tally, relic medians, leftover money (Thief) and the Wizard rows proven identical. Force a pick with `-Subclass <id>`. Report how often Hostile Acquisition's buff is up in the decks the runs really build (a slot always holds at least 3 different cards, so it can't be the only Utility card). The gates are §11.4's (human Rogue ceiling 42, was 38; off floor 62, was 63). **A trip is reported and goes to the director, not tuned** (§15.1 rule 11). The bots don't dash through enemies on purpose, so the report says that the rows measure the crit passive and the cards, not the ambush kit. Then qa with a full suite run, a playtester smoke of both subclasses, the docs pass (which also closes STAT1b), and the tag `playtest-YYYY-MM-DD-SC3`.
- [x] **SC3g, subclass readability fixes (ux-designer, under about 60 tool calls; game-lead 2026-12-29, from the SC3 smoke). `safe to chain`.**
  - **Status 2026-12-29: built f8d62b1, acc8fb2, b59306a, 64a98b0, 1fde55c;** all six items, four hashes unchanged, 52 named suites (621 cases), 0 failures. **qa PASS 2300a4f, 261057d** (`docs/reviews/2026-12-29-sc3g-qa.md`; full suite 3730 in 298, 0 failures). Closes with the SC3 docs pass.
  - **Goal:** the director's first Assassin and Thief play isn't misled by text or missing information. Presentation only: no damage, timing, offer or AI change.
  - **Acceptance:**
    1. A conditional damage bonus reads as an addition on every card that has one: "+4 physical damage if the target is Marked", never "If the target is Marked: 4 physical damage". Check every condition type and class, and leave non-damage conditional parts reading correctly.
    2. The held subclass stays visible during a run: a small chip by the relic row in the fight HUD, with its passive text in the pause screen (and on hover, if relic tiles have that).
    3. The mark icons show that they're about to expire: they blink in the last second. A refresh stops the blink.
    4. Noted looks clearly weaker than Marked (it doesn't turn on "if Marked" cards, by design, BUILD_DEPTH §15.7). With both, Marked wins.
    5. The "Needs Marked" hint doesn't show while a marked enemy exists but is out of the card's reach; it says "Out of reach".
    6. "Take 1 s off" is lower case in mid-sentence.
  - **Out of scope:** LIVE's shared fade-out, tinted numbers, the pick panel's position, boss-bar overlap, the Thief's money label (STATE known issues).
  - **Then:** qa (named suites, four hashes, captures), then the docs pass and tag. No second playtester run: qa's captures cover it.

- [ ] **SIM2, decision-skill bots** (director 2026-11-17, GDD §12 "Automated QA"; DECISIONS "SIM2 defaults"). Schedule it with Milestone 4's balance sim, after subclasses and the passive tree give enough build depth for the gap to mean something. It can be pulled earlier if BD3b's depth is already enough.
  - **"winging it" profile:** uniform random over every out-of-combat choice: card rewards (including skip), relic offers and give-ups, merchant buys, events, rests, removals, and the `random` route. It reuses `RouteBot._random` and the seeded policy RNG.
  - **"formulated" profile:**
    - It drafts toward the deck's emerging archetype, reading card `condition` and tag data, never card ids.
    - It values relics by their synergy with the deck.
    - It plans routes by HP, gold and needs: rest when low, elites when strong, merchants with gold.
    - It casts with `PlanPolicy` (`-Plan`).
  - **The combat bot is held constant across both profiles**: the same preset, run once with `human` and once with `off`. The gap then measures decisions, not reflexes.
  - **Gate (default, tunable):** the pooled 36-run three-act win rate of `formulated` minus `winging it` is at least 10/36 on the `human` combat preset, for each class. qa reports it every balance pass. If the gap is small, the decisions don't matter enough, and that's a design flag for the director, not a bot bug.
  - Existing pieces: the `random` route; the reward policy in `tools/wave_sim.gd` `_policy_choose`, which is already mostly random (25% skip, else a random unowned card); `RelicPolicy`; `PlanPolicy`.

## Milestone 5 — Art/audio pass, friends-and-family playtest
Not started.
