extends Node
## Autoload. Central hook for combat feel: hit-stop, screen shake, and
## damage numbers, so every place that reacts to a hit (Player, Enemy,
## TrainingDummy) calls one thing instead of re-implementing feel per script.

const DAMAGE_NUMBER_SCENE_PATH := "res://scenes/effects/DamageNumber.tscn"
const HEAVY_HIT_THRESHOLD := 10.0
## The merge type of heal numbers (not a damage type: its colour is passed in).
const HEAL_TYPE := "heal"

var _hitstop_resume_msec: int = -1
## Sims set this false: hit-stop and slow-mo then never touch Engine.time_scale, because their end is
## decided by the wall clock (Time.get_ticks_msec) and so would make a seeded run differ between reruns.
var hit_stop_enabled: bool = true
## Pause support (freeze_time / thaw_time): while frozen, time runs at 1.0 for the pause
## screen and the unfinished part of a hit-stop or slow-mo is remembered, not lost.
var _frozen: bool = false
var _frozen_remaining_msec: int = 0
var _frozen_scale: float = 1.0
var _camera_rig: CameraRig = null
## Popups requested so far and the last one's text (tests; no scene needed).
var popup_count: int = 0
var last_popup_text: String = ""
## Live damage numbers, oldest first (merge and cap bookkeeping; cleared on reset).
var _live_numbers: Array[DamageNumber] = []


func _process(_delta: float) -> void:
	if _hitstop_resume_msec >= 0 and Time.get_ticks_msec() >= _hitstop_resume_msec:
		Engine.time_scale = 1.0
		_hitstop_resume_msec = -1


## Autoloads outlive scene reloads: clear timing state and the (soon freed)
## camera rig and put time back to normal. Call before changing scenes.
func reset() -> void:
	_hitstop_resume_msec = -1
	_frozen = false
	_frozen_remaining_msec = 0
	_frozen_scale = 1.0
	_camera_rig = null
	_live_numbers = []
	_last_detonate_word = ""
	_last_detonate_msec = -1
	Engine.time_scale = 1.0


## Slow-motion beat. Same wall-clock mechanism as hit_stop, so it ends on time
## despite the reduced time scale.
func slow_mo(duration_sec: float, time_scale: float) -> void:
	hit_stop(duration_sec, time_scale)


## Pausing: puts Engine.time_scale back to 1.0 (so a pause screen is not in slow-mo) and
## remembers how much of the current hit-stop or slow-mo was left, and at what scale.
## Idempotent. GamePause calls this; thaw_time() undoes it.
func freeze_time() -> void:
	if _frozen:
		return
	_frozen = true
	_frozen_remaining_msec = 0
	if _hitstop_resume_msec >= 0:
		_frozen_remaining_msec = maxi(_hitstop_resume_msec - Time.get_ticks_msec(), 0)
		_frozen_scale = Engine.time_scale
	_hitstop_resume_msec = -1
	Engine.time_scale = 1.0


## Resuming: the unfinished hit-stop or slow-mo continues for exactly the time it had
## left when time was frozen, at the scale it had. Idempotent.
func thaw_time() -> void:
	if not _frozen:
		return
	_frozen = false
	if _frozen_remaining_msec > 0:
		_hitstop_resume_msec = Time.get_ticks_msec() + _frozen_remaining_msec
		Engine.time_scale = _frozen_scale
	_frozen_remaining_msec = 0


func is_time_frozen() -> bool:
	return _frozen


func register_camera_rig(rig: CameraRig) -> void:
	_camera_rig = rig


## A longer hit-stop always wins over a shorter one already running; it
## never "resets" a longer one that's still counting down.
func hit_stop(duration_sec: float, time_scale: float = 0.05) -> void:
	if _frozen or not hit_stop_enabled:
		return  # Nothing hits while paused; never slow the pause screen.
	var resume_at := Time.get_ticks_msec() + int(duration_sec * 1000.0)
	if resume_at > _hitstop_resume_msec:
		_hitstop_resume_msec = resume_at
		Engine.time_scale = time_scale


func screen_shake(strength: float, duration: float) -> void:
	if is_instance_valid(_camera_rig):
		_camera_rig.shake(strength, duration)


## The one call combat code makes on a hit: shows the number, and adds
## hit-stop/shake if the hit was "heavy" (per HEAVY_HIT_THRESHOLD).
## `kind` (Health.KIND_*): only a direct "hit" gets hit-stop and shake. Follow-up hits of a
## multi-hit ("echo") and status ticks ("dot") show the number only, so a flurry or a
## Bleed cannot chain stutters.
## `channel`/`reduction` (Health.last_channel / last_reduction) pick the armor or resisted number style.
## STAT1a: a `crit` hit shows a bigger yellow number with "!" (data/stats.json readouts.crit) and a short extra hit-stop.
func on_hit_landed(world_pos: Vector3, amount: float, damage_type: String, kind: StringName = Health.KIND_HIT, channel: StringName = Health.CHANNEL_NONE, reduction: float = 0.0, crit: bool = false) -> void:
	spawn_damage_number(world_pos, amount, damage_type, null, "", channel, reduction)
	if crit:
		_show_crit(kind)
	if kind != Health.KIND_HIT:
		return
	if amount >= HEAVY_HIT_THRESHOLD:
		hit_stop(0.06, 0.04)
		screen_shake(0.25, 0.18)
	else:
		hit_stop(0.03, 0.2)


## Test and tool counters for the STAT1a readouts (display only; nothing reads them in play).
var crit_count: int = 0
var evade_count: int = 0


func _show_crit(kind: StringName) -> void:
	crit_count += 1
	var look: Dictionary = StatCaps.readout("crit")
	_prune_numbers()
	if not _live_numbers.is_empty():
		var number: DamageNumber = _live_numbers[_live_numbers.size() - 1]
		number.emphasize(float(look["scale"]), String(look["suffix"]))
		number.modulate = Color.html(String(look["color"]))
	if kind == Health.KIND_HIT:
		hit_stop(float(look["hit_stop_duration"]), float(look["hit_stop_scale"]))


## STAT1a: a short grey word over the player when an enemy hit is evaded.
func on_evaded(world_pos: Vector3) -> void:
	evade_count += 1
	var look: Dictionary = StatCaps.readout("evade")
	spawn_popup(world_pos, String(look["word"]), Color.html(String(look["color"])), float(look["scale"]), float(look["height"]))


var _last_detonate_word: String = ""
var _last_detonate_msec: int = -1


## BD3a: a status detonation reads at a glance. Called right after the burst's own hit (so its damage number is the freshest
## one on screen): that number is enlarged and marked, and a short word ("Bleed detonated") rises above the enemy.
func on_detonated(world_pos: Vector3, amount: float, damage_type: String, word: String, word_color: Color) -> void:
	var cfg: Dictionary = UiConfig.status_stacks()
	_prune_numbers()
	var entries: Array = []
	for live: DamageNumber in _live_numbers:
		entries.append({"pos": live.merge_anchor(), "type": live.damage_type, "idle": live.idle_time()})
	var spot: Vector3 = crowd_spot(world_pos + Vector3(0.0, float(UiConfig.damage_numbers()["spawn_height"]), 0.0))
	var at: int = DamageNumber.find_merge_index(entries, spot, damage_type, float(UiConfig.damage_numbers()["merge_radius"]), float(UiConfig.damage_numbers()["merge_window"]))
	var number: DamageNumber = null
	if at >= 0:
		number = _live_numbers[at]
		number.emphasize(float(cfg["detonate_scale"]), String(cfg["detonate_suffix"]))
	elif amount > 0.0:
		spawn_damage_number(world_pos, amount, damage_type)  # the hit's own number was lost (cap); show the burst anyway
		if not _live_numbers.is_empty():
			number = _live_numbers[_live_numbers.size() - 1]
			number.emphasize(float(cfg["detonate_scale"]), String(cfg["detonate_suffix"]))
	# The word rides above the emphasised number: a boss's hits land as high as the word's fixed height, so the two printed over each other.
	var word_height: float = float(cfg["detonate_word_height"])
	if number != null and number.is_inside_tree():
		word_height = maxf(word_height, number.global_position.y - world_pos.y + float(cfg["detonate_word_above_number"]))
	# Under a boss bar both the number and the word are clamped to the same spot just below it (the boss's body is high on screen), so the word is
	# pushed further down by `detonate_word_clamp_extra` (pixels at 720p) and never prints over the number.
	var tree := Engine.get_main_loop() as SceneTree
	var world: Node = WorldRef.get_world(tree) if tree != null else null
	var screen_scale: float = world.get_viewport().get_visible_rect().size.y / 720.0 if world != null and world.get_viewport() != null else 1.0
	# DF1 ux: one cast can detonate several enemies in the same instant. The enlarged "!" number shows on each, but the word shows once per cast
	# (same word inside `detonate_word_window` seconds), so four enemies do not pile four labels on one another.
	var now_msec: int = Time.get_ticks_msec()
	if not should_show_detonate_word(_last_detonate_word, _last_detonate_msec, word, now_msec, float(cfg.get("detonate_word_window", 0.0))):
		return
	_last_detonate_word = word
	_last_detonate_msec = now_msec
	spawn_popup(world_pos, word, word_color, float(cfg["detonate_word_scale"]), word_height, float(cfg["detonate_word_clamp_extra"]) * screen_scale)


## UX1b: a number's spawn point, moved out of a tight pile of 6 or more enemies (see DamageNumber.crowd_spot). Display only: reads enemy positions, never writes.
func crowd_spot(spot: Vector3) -> Vector3:
	var cfg: Dictionary = UiConfig.damage_numbers()
	return DamageNumber.crowd_spot(spot, Enemy.live_positions(), float(cfg["crowd_radius"]), int(cfg["crowd_min"]), float(cfg["crowd_margin"]), float(cfg["crowd_front_drop"]))


## DF1 ux (pure): true when this detonation word should be shown: it differs from the last one shown, or `window` seconds have passed since it. A window of 0 shows every word.
static func should_show_detonate_word(last_word: String, last_msec: int, word: String, now_msec: int, window: float) -> bool:
	if window <= 0.0 or word != last_word or last_msec < 0:
		return true
	return float(now_msec - last_msec) / 1000.0 >= window


## A small floating word at `world_pos` (see UiConfig.popups). `height` is above the point.
func spawn_popup(world_pos: Vector3, words: String, color: Color, text_scale: float, height: float, clamp_extra_px: float = 0.0) -> void:
	popup_count += 1
	last_popup_text = words
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or WorldRef.get_world(tree) == null:
		return
	var scene: PackedScene = load(DAMAGE_NUMBER_SCENE_PATH)
	var instance: DamageNumber = scene.instantiate()
	instance.configure(UiConfig.damage_numbers())
	WorldRef.get_world(tree).add_child(instance)
	instance.global_position = crowd_spot(world_pos + Vector3(0.0, height, 0.0))  # UX1b: a word follows its number out of a pile
	instance.clamp_extra_px = clamp_extra_px
	instance.show_text(words, color, text_scale)


## Shows a damage number, or merges the hit into a young number of the same type right
## next to it (so 12 enemies hit in one swing do not stack a pile of digits), and never
## keeps more than `max_alive` numbers.
## A heal number: "+N" in the heal colour, kept apart from damage numbers (its own merge type "heal"), so a Flurry's
## leech heals fold into one number instead of stacking.
func spawn_heal_number(world_pos: Vector3, amount: float) -> void:
	spawn_damage_number(world_pos, amount, HEAL_TYPE, VfxConfig.heal_color().lerp(Color.WHITE, 0.25), "+")


func spawn_damage_number(world_pos: Vector3, amount: float, damage_type: String, color_override: Variant = null, prefix: String = "", channel: StringName = Health.CHANNEL_NONE, reduction: float = 0.0) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or WorldRef.get_world(tree) == null:
		return
	var cfg: Dictionary = UiConfig.damage_numbers()
	var is_big: bool = amount >= HEAVY_HIT_THRESHOLD
	var style: StringName = DamageNumber.style_for(channel, reduction, cfg)
	var raw_spot: Vector3 = world_pos + Vector3(0.0, float(cfg["spawn_height"]), 0.0)
	var spot: Vector3 = crowd_spot(raw_spot)
	if damage_type == HEAL_TYPE:
		spot = DamageNumber.heal_spot(raw_spot, Enemy.live_positions(), float(cfg["crowd_radius"]), int(cfg["crowd_min"]), float(cfg["crowd_margin"]), float(cfg["crowd_front_drop"]))
	if not spot.is_equal_approx(raw_spot) and damage_type != HEAL_TYPE:
		spot.y += DamageNumber.crowd_lane_lift(damage_type, cfg["crowd_type_order"], float(cfg["crowd_lane_lift"]))  # UX1b: one lane per type at a ring slot
	# UX1a: an armored "[Arm 4]" and a resisted "<Res 4>" from the same hit spawn at one point and printed over each other; they now start to either side of it
	# (display only: the amount, the merge and the timing are unchanged).
	var camera: Camera3D = tree.root.get_viewport().get_camera_3d() if tree.root != null else null
	if camera == null:
		var world_view: Viewport = WorldRef.get_world(tree).get_viewport()  # UX1b: a world hosted in a SubViewport (TrueSize captures) has no camera on the root viewport
		camera = world_view.get_camera_3d() if world_view != null else null
	if camera != null:
		spot += camera.global_transform.basis.x * DamageNumber.style_shift(style, float(cfg["style_spread"]))
	_prune_numbers()
	var entries: Array = []
	for live: DamageNumber in _live_numbers:
		entries.append({"pos": live.merge_anchor(), "type": live.merge_key(), "idle": live.idle_time()})
	var merge_at: int = DamageNumber.find_merge_index(entries, spot, DamageNumber.key_for(damage_type, style), float(cfg["merge_radius"]), float(cfg["merge_window"]))
	if merge_at >= 0:
		var merged: DamageNumber = _live_numbers[merge_at]
		merged.merge_hit(amount, is_big)
		# A merged number is the freshest news on screen: send it to the back of the eviction order so
		# a killing blow that just landed in it is never the first one freed at the cap (S5-5).
		_live_numbers.remove_at(merge_at)
		_live_numbers.append(merged)
		return
	for _i in range(DamageNumber.evict_count(_live_numbers.size(), int(cfg["max_alive"]))):
		_live_numbers.pop_front().queue_free()
	var scene: PackedScene = load(DAMAGE_NUMBER_SCENE_PATH)
	var instance: DamageNumber = scene.instantiate()
	instance.configure(cfg)
	WorldRef.get_world(tree).add_child(instance)
	if not raw_spot.is_equal_approx(crowd_spot(raw_spot)) and damage_type != HEAL_TYPE:
		var anchors: Array[Vector3] = []
		for live: DamageNumber in _live_numbers:
			anchors.append(live.merge_anchor())
		spot.y = DamageNumber.free_lane_y(spot, anchors, float(cfg["crowd_lane_lift"]), float(cfg["merge_radius"]) * 0.5)  # UX1b: an older number at the slot pushes this one up a lane
	instance.global_position = spot
	var color: Color = color_override if color_override is Color else DamageNumber.styled_color(style, damage_type, cfg)
	instance.show_amount(amount, damage_type, color, is_big, prefix, style, DamageNumber.brackets_for(style, cfg))
	_live_numbers.append(instance)


func _prune_numbers() -> void:
	var kept: Array[DamageNumber] = []
	for live: DamageNumber in _live_numbers:
		if is_instance_valid(live) and not live.is_queued_for_deletion():
			kept.append(live)
	_live_numbers = kept
