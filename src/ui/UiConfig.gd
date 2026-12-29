class_name UiConfig
extends RefCounted
## data/ui.json: UI tuning values. Missing keys fall back to DEFAULT_HP_BARS so
## a partial or absent file never breaks the HUD.

## Every valid `hp_bars.visibility_mode`. Lives here (not in EnemyHpBar) so a `-s` tool that reaches
## UiConfig does not compile EnemyHpBar -> Enemy -> the Juice autoload (S5-1). EnemyHpBar.MODES points here.
const HP_BAR_MODES: Array[String] = ["always_alive", "after_damage", "hidden_at_full", "elite_boss_always"]

const DEFAULT_HP_BARS: Dictionary = {
	"visibility_mode": "always_alive",
	"width": 1.2,
	"height": 0.16,
	"pip_scale": 1.0,
	"render_priority": 10,
	"border": 0.02,
	"resist_border": 0.04,
	"y_offset": 2.35,
	"ghost_enabled": true,
	"ghost_delay": 0.35,
	"ghost_drain_per_sec": 1.5,
	"burn_status_id": "burn",
	"bleed_status_id": "bleed",
	"colors": {
		"fill": "#e2483f",
		"ghost": "#ffd7a8",
		"back": "#1c1218",
		"frame": "#0d080b",
		"burn": "#ff9a1f",
		"bleed": "#e0123f",
	},
	"armor_tint": "#c9d3da",
	"default_resistance_tint": "#cfd8dc",
	"resistance_tints": {"fire": "#ff8a3d", "water": "#4aa8ff"},
	# UX1c crowd layout (HpBarLayout): the clear gap between stacked bars (world units), the most a bar is lifted (in bar heights; 0 turns the layout off),
	# and the easing rate (1/s; 0 snaps).
	"stack_row_height": 0.3,
	"stack_gap": 0.04,
	"stack_max_rows": 5,
	"stack_smooth": 14.0,
}

## Player death beat: slow_mo_scale in (0, 1], durations in real seconds > 0.
const DEFAULT_DEATH_BEAT: Dictionary = {
	"slow_mo_scale": 0.25,
	"slow_mo_duration": 0.9,
	"collapse_duration": 0.5,
}

## Ground aim indicator (reticle at the mouse point, fading dots along the
## facing direction). Sizes in world meters. Quiet on purpose: low alpha, below
## every attack/telegraph shape (see AimIndicator).
const DEFAULT_AIM: Dictionary = {
	"enabled": true,
	"color": "#f4ece8",
	"ground_offset": 0.03,
	"reticle_radius": 0.38,
	"reticle_alpha": 0.55,
	"center_dot_radius": 0.07,
	"dot_count": 8,
	"dot_radius": 0.06,
	"dot_spacing": 0.7,
	"dot_start_gap": 0.9,
	"dot_alpha_near": 0.5,
	"dot_alpha_far": 0.12,
	"max_length": 6.0,
}

## Rogue melee cue (MeleeReachCue): a faint reach arc at the player while nothing is in reach. Meters in world units, alpha 0..1,
## times in seconds. `pulse_*`: the brief brightening on a light click that finds nothing to hit.
const DEFAULT_MELEE_CUE: Dictionary = {
	"enabled": true,
	"color": "#9fd8ff",
	"ground_offset": 0.045,
	"thickness": 0.09,
	"alpha": 0.3,
	"pulse_alpha": 0.75,
	"pulse_duration": 0.25,
	"fade_in": 0.35,
	"fade_out": 0.12,
}

## Game Over screen text and sizes. Font sizes and button_min_size are in pixels
## at `reference_height` and are scaled with the window height.
const DEFAULT_GAME_OVER: Dictionary = {
	"title": "Well. That went badly.",
	"line": "The world is still cheerful about it. You are not.",
	"button": "Try again",
	"hint": "Enter",
	"reference_height": 720,
	"title_font_size": 56,
	"line_font_size": 24,
	"button_font_size": 40,
	"hint_font_size": 18,
	"button_min_size": [360, 90],
	"backdrop_color": "#0d080bcc",
	"title_color": "#ffd7a8",
	"line_color": "#e8dfe3",
}

## The pause / settings screen (Slice 6b). Same sizing rule as Game Over.
const DEFAULT_SETTINGS_SCREEN: Dictionary = {
	"title": "Paused",
	"line": "The world will wait. It is very patient and very cheerful.",
	"resume": "Resume",
	"hint": "%s also resumes",
	"reference_height": 720,
	"title_font_size": 48,
	"line_font_size": 20,
	"label_font_size": 24,
	"option_font_size": 24,
	"button_font_size": 32,
	"hint_font_size": 18,
	"button_min_size": [320, 64],
	"option_min_size": [230, 52],
	"backdrop_color": "#0d080b99",
	"title_color": "#ffd7a8",
	"line_color": "#e8dfe3",
	"option_bg": "#1c1218",
	"option_selected_bg": "#4a3a2a",
	"option_border": "#e8dfe3",
	"selected_marker": "(x) ",
	"unselected_marker": "( ) ",
	"save_failed": "Could not save this setting. It will be forgotten when you quit.",
	"save_failed_color": "#ff9a8a",
	"relic_list_width": 640,
	"relic_list_max_height": 320,
	"relic_list_min_height": 90,
	"run_separation": 12,
	"plate_color": "#16101aff",
	"plate_padding": 14,
	"plate_margin": 8,
	"option_border_width": 2,
	"relic_scroll_step": 40,
	"relic_header_font_size": 24,
	"relic_name_font_size": 20,
	"relic_rule_font_size": 16,
	"relic_flavor_color": "#c9bcc4",
}

## The map screen (MAP1): look and sizes (authored at `reference_height`, scaled by viewport height). Words are data/run.json `ui.map`.
const DEFAULT_MAP_SCREEN: Dictionary = {
	"reference_height": 720,
	"margin": 20,
	"title_font_size": 30,
	"line_font_size": 17,
	"gold_font_size": 24,
	"hover_font_size": 19,
	"hover_lines": 2,
	"legend_font_size": 18,
	"hint_font_size": 17,
	"node_label_font_size": 14,
	"room_font_size": 14,
	"min_font_px": 12,
	"node_radius_max": 26,
	"node_radius_cell": 0.3,
	"chest_scale": {
		"small": 0.8,
		"medium": 1.0,
		"large": 1.22,
	},
	"legend_icon_size": 22,
	"edge_width": 2,
	"path_edge_width": 6,
	"reach_edge_width": 4,
	"ring_width": 4,
	"dim_alpha": 0.5,
	"backdrop_color": "#0d080bff",
	"title_color": "#ffd7a8",
	"text_color": "#e8dfe3",
	"hint_color": "#c9bcc4",
	"room_color": "#9d8f98",
	"edge_color": "#6b5a66",
	"path_color": "#ffd7a8",
	"reach_color": "#ffffff",
	"current_color": "#ffd7a8",
	"focus_color": "#ffffff",
	"gold_color": "#ffd23f",
	"pip_color": "#1a1218",
	"button_font_size": 24,
	"button_min_size": [220, 52],
	"view_layer": 24,
	"default_focus_order": ["combat", "rest", "relic_room", "merchant", "event", "elite", "mini_boss", "boss"],
	"hud_gold_size": [200, 30],
	"hud_gold_font_size": 20,
	"hud_gold_gap": 6,
	"hud_gold_hold": 1.6,
	"hud_gold_rise": 26,
}

## The see-through-enemies cue on the player (Slice 6b): drawn only where something hides them.
const DEFAULT_PLAYER_OUTLINE: Dictionary = {
	"enabled": true,
	"color": "#8fd0ff",
	"alpha": 0.75,
	"depth_bias": 0.05,
}

## Bottom/top HUD layout. Sizes are pixels at `reference_height`, scaled by
## window height (same rule as Game Over). Heights are fixed so slots never shift.
const DEFAULT_HUD: Dictionary = {
	"reference_height": 720,
	"safe_margin": 16,
	"room_indicator_size": [304, 36],
	"room_indicator_size_acts": [304, 58],
	"boss_bar_size": [560, 104],
	"debug_overlay_gap": 16,
	"fit_padding": 12,
	"slot_size": [150, 142],
	"slot_gap": 12,
	"slot_row_separation": 2,
	"key_font_size": 13,
	"key_height": 24,
	"name_font_size": 15,
	"name_min_font_size": 11,
	"name_max_lines": 2,
	"name_height": 44,
	"bar_height": 10,
	"preview_font_size": 11,
	"preview_min_font_size": 10,
	"preview_max_lines": 2,
	"preview_height": 40,
	"flavor_min_font_size": 11,
	"flavor_max_lines": 3,
	"flavor_box_width": 260,
	"name_warn_length": 25,
	"health_size": [220, 48],
	"hp_label_font_size": 16,
	"hp_label_height": 22,
	"hp_bar_height": 22,
	"hp_fill_color": "#e2483f",
	"hp_back_color": "#1c1218",
	"hp_border_color": "#f4ece8",
	"hp_text_color": "#ffffff",
	"hp_text_outline_color": "#0d080b",
	"slot_cooling_dim": 0.7,
	"slot_frame_width": 4,
	"slot_frame_keyline_color": "#0d080b",
	"slot_frame_keyline_width": 1,
	"slot_plate_ready_color": "#0d080b50",
	"slot_plate_cooling_color": "#0d080bc0",
	"slot_next_swatch_width": 2,
	"slot_cooling_bar_color": "#8fa3b8",
	"slot_ready_bar_color": "#8fe388",
	"slot_bar_back_color": "#1c1218",
	"meter_top_gap": 8,
	"meter_row_gap": 4,
	"light_meter_size": [220, 12],
	"heavy_meter_size": [220, 22],
	"meter_label_width": 38,
	"meter_ready_word": "READY",
	"meter_windup_words": {"arc": "SWING", "targeted_aoe": "CAST", "default": "SWING"},
	"meter_font_size": 12,
	"meter_light_alpha": 0.6,
	"meter_pulse_duration": 0.4,
	"light_meter_color": "#ffe27a",
	"heavy_meter_color": "#ff5a2a",
	"meter_back_color": "#1c1218",
	"meter_border_color": "#f4ece8",
	"meter_text_color": "#ffffff",
	"meter_text_outline_color": "#0d080b",
	"dodge_size": [220, 20],
	"dodge_label_width": 44,
	"dodge_pip_width": 34,
	"dodge_pip_gap": 4,
	"dodge_ready_color": "#7fe0ff",
	"dodge_recharge_color": "#4fb0d8",
	"dodge_empty_word": "EMPTY",
	"dodge_none_word": "NO DODGE",
	"dodge_empty_color": "#ff7a7a",
	"dodge_pulse_duration": 0.6,
	"dodge_pulse_grow": 7,
	"chip_font_size": 12,
	"chip_height": 16,
	"chip_max": 3,
	"chip_pad_x": 4,
	"chip_gap": 3,
	"chip_keyword_color": "#b8dcff",
	"chip_keyword_text_color": "#1a1218",
	"chip_keystone_color": "#ffc94a",
	"chip_keystone_text_color": "#1a1218",
	"chip_keystone_border_color": "#1a1218",
	"chip_strong_keyword": "Keystone",
	"chip_merge_keywords": ["Payoff"],
	"chip_tag_border_color": "#b9aeb5",
	"chip_tag_text_color": "#e6dde2",
	"cue_font_size": 12,
	"live_color": "#ffe94a",
	"live_text_color": "#1a1218",
	"live_word": "LIVE",
	"live_ring_width": 3,
	"live_ring_count": 3,
	"live_bracket_length": 14,
	"live_attack": 0.08,
	"live_hold": 0.3,
	"live_release": 0.25,
	"live_cooling_strength": 0.55,
	"detonate_live_stacks": 2,
	"primed_color": "#5ad8ff",
	"primed_back_color": "#0d1a22",
	"primed_bar_height": 3,
	"cue_min_font_px": 12,
	"primed_spent_duration": 0.6,
	"primed_expired_below": 0.08,
	"primed_spent_word": "USED",
	"primed_expired_word": "GONE",
	"condition_font_size": 13,
	"condition_min_font_px": 12,
	"condition_color": "#d3c8cf",
	"relic_chip_size": 40,
	"relic_chip_gap": 4,
	"relic_row_gap": 8,
	"relic_font_size": 18,
	"relic_min_font_size": 14,
	"relic_count_font_size": 12,
	"relic_count_min_font_size": 12,
	"relic_frame_width": 3,
	"relic_chip_color": "#1a1218",
	"relic_text_color": "#ffffff",
	"relic_flash_color": "#fff3c4",
	"relic_flash_hold": 0.5,
	"relic_flash_release": 0.4,
	"relic_count_window": 1.5,
	"relic_name_hold": 1.6,
	"relic_start_hold": 4.0,
	"relic_cue_enabled": true,
	"relic_cue_life": 1.5,
	"relic_cue_fade": 0.4,
	"relic_cue_font_size": 16,
	"relic_cue_min_font_px": 14,
	"relic_cue_ring_radius": 36,
	"relic_cue_ring_time": 0.45,
	"relic_cue_rise": 28,
	"relic_cue_merge_window": 0.6,
	"relic_cue_merge_radius": 2.5,
	"relic_cue_max": 6,
}

## Stack counts over an enemy ("Bleed x3") and the detonate cue (BD3a). Sizes follow `damage_numbers` (meters per font pixel).
const DEFAULT_STATUS_STACKS: Dictionary = {
	"font_size": 40,
	"pixel_size": 0.009,
	"outline_size": 12,
	"outline_color": "#0d080b",
	"height": 4.1,
	"min_stacks": 2,
	"intro_seconds": 3.0,
	"count_format": "%s x%d",
	"max_suffix": " MAX",
	"render_priority": 12,
	"detonate_scale": 1.9,
	"detonate_suffix": "!",
	"detonate_word": "%s detonated",
	"detonate_word_scale": 0.8,
	"detonate_word_height": 3.4,
	"detonate_word_clamp_extra": 44.0,
	"detonate_word_above_number": 0.9,
	"overlap_pad": 0.06,
	"number_dim_alpha": 0.25,
	"number_dim_speed": 8.0,
	"own_number_radius": 0.5,
	"lift_speed": 6.0,
	"burst_radius": 1.1,
	"boss_gap": 0.5,
}

## Small floating words (not damage numbers). The "IMMUNE" popup when a stun bounces.
const DEFAULT_POPUPS: Dictionary = {
	"immune_text": "IMMUNE",
	"immune_color": "#cfd8dc",
	"immune_scale": 0.9,
	"immune_height": 4.6,
	"immune_cooldown": 1.5,
}

## Floating damage numbers (and the popup words that reuse the same label). Sizes: `pixel_size` is
## meters per font pixel, so a number's on-screen size follows the ortho camera (about 51 px per
## meter at 720p). Anti-spam: a new same-type hit within `merge_radius` (m, on the ground plane) of a
## number that has been idle less than `merge_window` (s) adds into it, and at most `max_alive` live.
const DEFAULT_DAMAGE_NUMBERS: Dictionary = {
	"font_size": 48,
	"pixel_size": 0.011,
	"outline_size": 14,
	"outline_color": "#0d080b",
	"color_lighten": 0.3,
	"spawn_height": 2.9,
	"rise_distance": 0.5,
	"boss_bar_gap": 6,
	"boss_clamp_drift_px": 96,
	"crowd_min": 6,
	"crowd_radius": 3.0,
	"crowd_margin": 1.7,
	"crowd_front_drop": 1.8,
	"duration": 0.8,
	"big_scale": 1.35,
	"merge_radius": 0.8,
	"merge_window": 0.3,
	"max_alive": 16,
	"render_priority": 20,
	"armor_min_reduction": 0.10,
	"resist_min_reduction": 0.10,
	"muted_scale": 0.85,
	"resist_mute": 0.4,
	"style_spread": 1.3,
	"armor_color": "#aab6bf",
	"armor_open": "[Arm ",
	"armor_close": "]",
	"resist_open": "<Res ",
	"resist_close": ">",
}

## damage_numbers keys that hold text or colours rather than a number > 0.
const DAMAGE_NUMBER_TEXT_KEYS: Array[String] = ["outline_color", "armor_color", "armor_open", "armor_close", "resist_open", "resist_close"]

static var _table := JsonDataTable.new("res://data/ui.json")


## The `hp_bars` block with defaults filled in (sub-dicts merged key by key).
static func hp_bars() -> Dictionary:
	var merged := merge_with_defaults(DEFAULT_HP_BARS, _table.get_entry("hp_bars"))
	var problems := validate_hp_bars(merged)
	if problems.is_empty():
		return merged
	push_error("data/ui.json hp_bars invalid: " + "; ".join(problems))
	merged["visibility_mode"] = DEFAULT_HP_BARS["visibility_mode"]
	return merged


## Every key of DEFAULT_HP_BARS is checked (S5-2), so a typo in data/ui.json fails loud.
static func validate_hp_bars(block: Dictionary) -> Array[String]:
	var problems: Array[String] = []
	var mode: Variant = block.get("visibility_mode")
	if typeof(mode) != TYPE_STRING or not HP_BAR_MODES.has(String(mode)):
		problems.append("visibility_mode must be one of %s" % str(HP_BAR_MODES))
	for key: String in ["width", "height", "ghost_drain_per_sec"]:
		if not _is_number(block.get(key)) or float(block[key]) <= 0.0:
			problems.append("%s must be a number > 0" % key)
	if not _is_number(block.get("pip_scale")) or float(block["pip_scale"]) < 1.0:
		problems.append("pip_scale must be a number >= 1")
	for key: String in ["border", "resist_border", "y_offset", "ghost_delay"]:
		if not _is_number(block.get(key)) or float(block[key]) < 0.0:
			problems.append("%s must be a number >= 0" % key)
	if not _is_number(block.get("stack_row_height")) or float(block["stack_row_height"]) <= 0.0:
		problems.append("stack_row_height must be a number > 0")
	if not _is_number(block.get("stack_gap")) or float(block["stack_gap"]) < 0.0:
		problems.append("stack_gap must be a number >= 0")
	if not _is_number(block.get("stack_max_rows")) or float(block["stack_max_rows"]) < 0.0 or float(block["stack_max_rows"]) != floorf(float(block["stack_max_rows"])):
		problems.append("stack_max_rows must be a whole number >= 0")
	if not _is_number(block.get("stack_smooth")) or float(block["stack_smooth"]) < 0.0:
		problems.append("stack_smooth must be a number >= 0")
	var priority: Variant = block.get("render_priority")
	if typeof(priority) != TYPE_INT and not (typeof(priority) == TYPE_FLOAT and not is_nan(float(priority)) and float(priority) == floorf(float(priority))):
		problems.append("render_priority must be a whole number")
	elif float(priority) < -127.0 or float(priority) > 126.0:
		problems.append("render_priority must be in [-127, 126] (the IMMUNE word adds 1)")
	if typeof(block.get("ghost_enabled")) != TYPE_BOOL:
		problems.append("ghost_enabled must be true or false")
	var burn_id: Variant = block.get("burn_status_id")
	if typeof(burn_id) != TYPE_STRING or String(burn_id).strip_edges().is_empty():
		problems.append("burn_status_id must be a non-empty string")
	var bleed_id: Variant = block.get("bleed_status_id")
	if typeof(bleed_id) != TYPE_STRING or String(bleed_id).strip_edges().is_empty():
		problems.append("bleed_status_id must be a non-empty string")
	var tint: Variant = block.get("default_resistance_tint")
	if typeof(tint) != TYPE_STRING or not String(tint).is_valid_html_color():
		problems.append("default_resistance_tint must be a hex color")
	var armor_tint: Variant = block.get("armor_tint")
	if typeof(armor_tint) != TYPE_STRING or not String(armor_tint).is_valid_html_color():
		problems.append("armor_tint must be a hex color")
	problems.append_array(_validate_color_map(block.get("colors"), "colors", DEFAULT_HP_BARS["colors"] as Dictionary))
	problems.append_array(_validate_color_map(block.get("resistance_tints"), "resistance_tints", {}))
	return problems


static func _is_number(value: Variant) -> bool:
	return (typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT) and not is_nan(float(value))


## A dictionary of name -> hex color; every key in `required` must be present.
static func _validate_color_map(value: Variant, label: String, required: Dictionary) -> Array[String]:
	var problems: Array[String] = []
	if typeof(value) != TYPE_DICTIONARY:
		problems.append("%s must be an object of hex colors" % label)
		return problems
	var map: Dictionary = value
	for key: Variant in required:
		if not map.has(key):
			problems.append("%s.%s is missing" % [label, str(key)])
	for key: Variant in map:
		if typeof(map[key]) != TYPE_STRING or not String(map[key]).is_valid_html_color():
			problems.append("%s.%s must be a hex color" % [label, str(key)])
	return problems


## The `death_beat` block, defaults filled in. Invalid values are reported with
## push_error and replaced by the default, so bad data fails loudly but safely.
static func death_beat() -> Dictionary:
	var merged := merge_with_defaults(DEFAULT_DEATH_BEAT, _table.get_entry("death_beat"))
	var problems := validate_death_beat(merged)
	if problems.is_empty():
		return merged
	push_error("data/ui.json death_beat invalid: " + "; ".join(problems))
	return DEFAULT_DEATH_BEAT.duplicate()


static func aim() -> Dictionary:
	var merged := merge_with_defaults(DEFAULT_AIM, _table.get_entry("aim"))
	var problems := validate_aim(merged)
	if problems.is_empty():
		return merged
	push_error("data/ui.json aim invalid: " + "; ".join(problems))
	return DEFAULT_AIM.duplicate()


static func validate_aim(block: Dictionary) -> Array[String]:
	var problems: Array[String] = []
	if typeof(block.get("enabled")) != TYPE_BOOL:
		problems.append("enabled must be true or false")
	var color: Variant = block.get("color")
	if typeof(color) != TYPE_STRING or not String(color).is_valid_html_color():
		problems.append("color must be a hex color")
	for key: String in DEFAULT_AIM:
		if key == "enabled" or key == "color":
			continue
		var value: Variant = block.get(key)
		if not (value is float or value is int) or is_nan(float(value)):
			problems.append("%s must be a number" % key)
		elif float(value) < 0.0:
			problems.append("%s must be >= 0" % key)
		elif key.ends_with("alpha") or key.contains("alpha_"):
			if float(value) > 1.0:
				problems.append("%s must be <= 1" % key)
	if block.get("dot_count") is float or block.get("dot_count") is int:
		if float(block["dot_count"]) > 32.0:
			problems.append("dot_count must be <= 32")
	return problems


static func melee_cue() -> Dictionary:
	var merged := merge_with_defaults(DEFAULT_MELEE_CUE, _table.get_entry("melee_cue"))
	var problems := validate_melee_cue(merged)
	if problems.is_empty():
		return merged
	push_error("data/ui.json melee_cue invalid: " + "; ".join(problems))
	return DEFAULT_MELEE_CUE.duplicate()


static func validate_melee_cue(block: Dictionary) -> Array[String]:
	var problems: Array[String] = []
	if typeof(block.get("enabled")) != TYPE_BOOL:
		problems.append("enabled must be true or false")
	var color: Variant = block.get("color")
	if typeof(color) != TYPE_STRING or not String(color).is_valid_html_color():
		problems.append("color must be a hex color")
	for key: String in DEFAULT_MELEE_CUE:
		if key == "enabled" or key == "color":
			continue
		var value: Variant = block.get(key)
		if not _is_number(value) or is_nan(float(value)):
			problems.append("%s must be a number" % key)
		elif float(value) < 0.0:
			problems.append("%s must be >= 0" % key)
		elif key.ends_with("alpha") and float(value) > 1.0:
			problems.append("%s must be <= 1" % key)
	return problems

## SC3e: the mark over an enemy (StatusMarkCue). World metres; `boss_height` is a fraction of a bar-less body's height.
const DEFAULT_MARK_CUE: Dictionary = {
	"icon_size": 0.48,
	"large_icon_size": 0.96,
	"drop": 0.34,
	"gap": 0.08,
	"boss_height": 0.75,
	"outline_width": 0.09,
	"render_priority": 9,
	"blink_window": 1.0,
	"blink_hz": 2.5,
	"blink_alpha": 0.2,
}
## SC3g: a blink faster than this is uncomfortable to watch; a dim alpha of 1 would be no blink at all.
const MARK_BLINK_MAX_HZ := 3.0


static func mark_cue() -> Dictionary:
	var merged := merge_with_defaults(DEFAULT_MARK_CUE, _table.get_entry("mark_cue"))
	var problems := validate_mark_cue(merged)
	if problems.is_empty():
		return merged
	push_error("data/ui.json mark_cue invalid: " + "; ".join(problems))
	return DEFAULT_MARK_CUE.duplicate()


static func validate_mark_cue(block: Dictionary) -> Array[String]:
	var problems: Array[String] = []
	for key: String in DEFAULT_MARK_CUE:
		var value: Variant = block.get(key)
		if (typeof(value) != TYPE_FLOAT and typeof(value) != TYPE_INT) or float(value) <= 0.0:
			problems.append("%s must be a number above 0" % key)
		elif key == "blink_hz" and float(value) > MARK_BLINK_MAX_HZ:
			problems.append("blink_hz must be at most %s" % str(MARK_BLINK_MAX_HZ))
		elif key == "blink_alpha" and float(value) >= 1.0:
			problems.append("blink_alpha must be below 1")
	return problems


static func status_stacks() -> Dictionary:
	var merged := merge_with_defaults(DEFAULT_STATUS_STACKS, _table.get_entry("status_stacks"))
	var problems := validate_status_stacks(merged)
	if problems.is_empty():
		return merged
	push_error("data/ui.json status_stacks invalid: " + "; ".join(problems))
	return DEFAULT_STATUS_STACKS.duplicate()


static func validate_status_stacks(block: Dictionary) -> Array[String]:
	var problems: Array[String] = []
	for key: String in ["font_size", "pixel_size", "outline_size", "height", "detonate_scale", "detonate_word_scale", "detonate_word_height", "burst_radius", "boss_gap", "render_priority", "number_dim_speed", "own_number_radius"]:
		if not _is_number(block.get(key)) or float(block[key]) <= 0.0:
			problems.append("%s must be a number > 0" % key)
	if not _is_number(block.get("number_dim_alpha")) or float(block["number_dim_alpha"]) < 0.0 or float(block["number_dim_alpha"]) > 1.0:
		problems.append("number_dim_alpha must be a number from 0 to 1")
	if not _is_number(block.get("min_stacks")) or float(block["min_stacks"]) < 1.0:
		problems.append("min_stacks must be a number >= 1")
	if typeof(block.get("outline_color")) != TYPE_STRING or not String(block["outline_color"]).is_valid_html_color():
		problems.append("outline_color must be a hex color")
	for key: String in ["count_format", "detonate_word"]:
		if typeof(block.get(key)) != TYPE_STRING or not String(block[key]).contains("%s"):
			problems.append("%s must be a string containing %%s" % key)
	for key: String in ["max_suffix", "detonate_suffix"]:
		if typeof(block.get(key)) != TYPE_STRING:
			problems.append("%s must be a string" % key)
	return problems


static func popups() -> Dictionary:
	var merged := merge_with_defaults(DEFAULT_POPUPS, _table.get_entry("popups"))
	var problems := validate_popups(merged)
	if problems.is_empty():
		return merged
	push_error("data/ui.json popups invalid: " + "; ".join(problems))
	return DEFAULT_POPUPS.duplicate()


static func validate_popups(block: Dictionary) -> Array[String]:
	var problems: Array[String] = []
	if typeof(block.get("immune_text")) != TYPE_STRING or String(block["immune_text"]).strip_edges().is_empty():
		problems.append("immune_text must be a non-empty string")
	if typeof(block.get("immune_color")) != TYPE_STRING or not String(block["immune_color"]).is_valid_html_color():
		problems.append("immune_color must be a hex color")
	for key: String in ["immune_scale", "immune_height", "immune_cooldown"]:
		var value: Variant = block.get(key)
		if not (value is float or value is int) or is_nan(float(value)) or float(value) < 0.0:
			problems.append("%s must be a number >= 0" % key)
	return problems


## Cached after the first call (S5-7): it is read on every hit. Treat the result as read-only.
static var _damage_numbers_cache: Dictionary = {}


static func damage_numbers() -> Dictionary:
	if not _damage_numbers_cache.is_empty():
		return _damage_numbers_cache
	var merged := merge_with_defaults(DEFAULT_DAMAGE_NUMBERS, _table.get_entry("damage_numbers"))
	var problems := validate_damage_numbers(merged)
	if problems.is_empty():
		_damage_numbers_cache = merged
		return merged
	push_error("data/ui.json damage_numbers invalid: " + "; ".join(problems))
	_damage_numbers_cache = DEFAULT_DAMAGE_NUMBERS.duplicate()
	return _damage_numbers_cache


static func validate_damage_numbers(block: Dictionary) -> Array[String]:
	var problems: Array[String] = []
	for key: String in ["outline_color", "armor_color"]:
		var color: Variant = block.get(key)
		if typeof(color) != TYPE_STRING or not String(color).is_valid_html_color():
			problems.append("%s must be a hex color" % key)
	for key: String in ["armor_open", "armor_close", "resist_open", "resist_close"]:
		var mark: Variant = block.get(key)
		if typeof(mark) != TYPE_STRING or String(mark).strip_edges().is_empty():
			problems.append("%s must be a non-empty string (the shape cue)" % key)
	for key: String in DEFAULT_DAMAGE_NUMBERS:
		if DAMAGE_NUMBER_TEXT_KEYS.has(key):
			continue
		var value: Variant = block.get(key)
		if not (value is float or value is int) or is_nan(float(value)) or float(value) <= 0.0:
			problems.append("%s must be a number > 0" % key)
		elif (key == "color_lighten" or key.ends_with("_reduction") or key == "resist_mute") and float(value) > 1.0:
			problems.append("%s must be <= 1" % key)
	return problems


static func game_over() -> Dictionary:
	return merge_with_defaults(DEFAULT_GAME_OVER, _table.get_entry("game_over"))


static func map_screen() -> Dictionary:
	return merge_with_defaults(DEFAULT_MAP_SCREEN, _table.get_entry("map_screen"))


static func settings_screen() -> Dictionary:
	return merge_with_defaults(DEFAULT_SETTINGS_SCREEN, _table.get_entry("settings_screen"))


## Validated; a bad block is reported and the defaults are used.
static func player_outline() -> Dictionary:
	var merged := merge_with_defaults(DEFAULT_PLAYER_OUTLINE, _table.get_entry("player_outline"))
	var problems := validate_player_outline(merged)
	if problems.is_empty():
		return merged
	push_error("data/ui.json player_outline invalid: " + "; ".join(problems))
	return DEFAULT_PLAYER_OUTLINE.duplicate()


static func validate_player_outline(block: Dictionary) -> Array[String]:
	var problems: Array[String] = []
	if typeof(block.get("enabled")) != TYPE_BOOL:
		problems.append("enabled must be true or false")
	var color: Variant = block.get("color")
	if typeof(color) != TYPE_STRING or not String(color).is_valid_html_color():
		problems.append("color must be a hex color")
	var alpha: Variant = block.get("alpha")
	if not (alpha is float or alpha is int) or is_nan(float(alpha)) or float(alpha) < 0.0 or float(alpha) > 1.0:
		problems.append("alpha must be a number from 0 to 1")
	var bias: Variant = block.get("depth_bias")
	if not (bias is float or bias is int) or is_nan(float(bias)) or float(bias) < 0.0:
		problems.append("depth_bias must be a number >= 0")
	return problems


## Run UI styling (3a): the room indicator, the generic run prompt panel and the tier marker colours.
## Texts live in data/run.json `ui`; this block is sizes and colours only.
const DEFAULT_RUN_UI: Dictionary = {
	"reference_height": 720,
	"indicator_font_size": 18,
	"indicator_icon_size": 20,
	"indicator_bg_color": "#0d080bcc",
	"indicator_border_color": "#f4ece8",
	"indicator_text_color": "#ffffff",
	"type_colors": {"combat": "#f4ece8", "elite": "#ffd23f", "rest": "#8fe388", "boss": "#ff3f6c", "relic_room": "#c9a2ff", "merchant": "#ffb347", "mini_boss": "#ff7f50", "event": "#5fd6c8"},
	"prompt_title_font_size": 44,
	"prompt_subtitle_font_size": 22,
	"prompt_stat_font_size": 22,
	"prompt_hint_font_size": 16,
	"prompt_button_font_size": 36,
	"prompt_button_min_size": [320, 80],
	"prompt_panel_min_width": 520,
	"prompt_panel_padding": 22,
	"prompt_panel_color": "#1a1218f2",
	"prompt_panel_border_color": "#f4ece8",
	"prompt_backdrop_color": "#0d080bb3",
	"prompt_title_color": "#ffd7a8",
	"prompt_text_color": "#e8dfe3",
	"prompt_value_color": "#ffffff",
	"prompt_icon_size": 40,
	"prompt_option_arm_delay": 0.4,
	"option_card_width": 268,
	"stolen_tag_color": "#f0c878",
	"option_subclass_width": 256,
	"option_subclass_wide_widths": [820, 590],
	"subclass_two_column_min_inner": 540,
	"option_subclass_skip_wide_width": 460,
	"option_reject_width": 216,
	"option_action_width": 380,
	"option_cell_width": 214,
	"option_gap": 14,
	"option_pad": 12,
	"option_title_font_size": 22,
	"option_body_font_size": 17,
	"option_small_font_size": 15,
	"option_card_color": "#2a1f27",
	"option_card_hover_color": "#3a2c36",
	"option_card_border_color": "#6b5a66",
	"option_focus_color": "#ffd7a8",
	"option_focus_width": 4,
	"option_frame_width": 3,
	"option_card_focus_color": "#ffffff",
	"option_reject_color": "#1c1418",
	"option_reject_border_color": "#c9707f",
	"option_disabled_color": "#18121a",
	"option_disabled_text_color": "#8d8089",
	"option_flavor_color": "#c9bcc4",
	"option_accent_color": "#8fe388",
	"option_warn_color": "#ffb08a",
	"option_chip_color": "#0d080b",
	"option_chip_border_color": "#f4ece8",
	"rarity_rare_color": "#9fc4e8",
	"rarity_legendary_color": "#ffc94a",
	"relic_accent_color": "#c9a2ff",
	"relic_boss_color": "#ff7f50",
	"relic_band_text_color": "#1a1218",
	"relic_cell_columns": 3,
	"relic_cell_width": 290,
	"relic_cells_scroll_above": 6,
	"relic_min_rows": 2,
	"shop_tile_width": 540,
	"shop_service_width": 360,
	"shop_fit_margin": 0.975,
	"shop_scroll_slack": 0.04,
	"shop_gold_color": "#ffd23f",
	"option_fit_margin": 0.94,
	"option_min_fit_scale": 0.8,
	"offer_min_fit_scale": 0.45,
}


## Boss HP bar (3c): top centre while a boss lives. Sizes are pixels at the hud `reference_height`.
## Fill, ghost, back and frame colours come from `hp_bars.colors` so the boss bar matches the enemy bars.
## Words live here too (they are HUD labels, not run texts).
const DEFAULT_BOSS_BAR: Dictionary = {
	"name_font_size": 20,
	"name_min_font_size": 13,
	"info_font_size": 14,
	"attack_font_size": 22,
	"name_height": 24,
	"meter_height": 26,
	"notch_height": 6,
	"info_height": 18,
	"attack_height": 30,
	"row_gap": 2,
	"border": 2,
	"resist_border": 4,
	"ticks": ["#f4ece8", "#8d8089"],
	"text_color": "#ffffff",
	"text_outline_color": "#0d080b",
	"info_color": "#e8dfe3",
	"invuln_color": "#fff3c4",
	"invuln_stripe_color": "#fff3c4",
	"invuln_pulse_hz": 3.0,
	"warn_color": "#ffb08a",
	"warn_back_color": "#1c1218",
	"fade_out": 0.4,
	"phase_format": "Phase %d of %d: %s",
	"invulnerable_text": "Invulnerable",
	"resist_all_format": "Resists all elements %d%%",
	"resist_some_format": "Resists some elements (up to %d%%)",
	"armor_format": "Armor %d%%",
	"defense_joiner": "  \u00b7  ",
	"armor_tint": "#c9d3da",
	"info_min_font_size": 11,
	"phase_width_fraction": 0.42,
	"stagger_text": "STAGGERED",
	"stagger_hint_text": "Hit it now",
	"stagger_color": "#bfe6ff",
	"subtitle_height": 22,
	"subtitle_font_size": 16,
	"chain_format": "%s (%d/%d)",
	"subtitle_whiten": 0.45,
}


## Class pick screen (W1a): shown at the start of every run. Words and sizes (pixels at the run_ui `reference_height`);
## colours come from `run_ui` (the same card, focus and text colours as the reward screen) plus `swatch_border_color`.
## `attack_styles` maps a light attack's shape (data/attacks.json) to the words shown under a class, so the screen never
## names a class.
const DEFAULT_CLASS_PICK: Dictionary = {
	"title": "Pick your hero",
	"line": "Someone has to go in there. It might as well be one of these two.",
	"keys_hint": "1 / 2 or the arrow keys to choose. Enter or a click to start.",
	"start_format": "Enter: play as %s",
	"hp_format": "HP %d",
	"attack_label": "Attack",
	"attack_styles": {"arc": "Melee swing", "projectile": "Magic bolt at the reticle"},
	"attack_style_unknown": "Unknown",
	"card_width": 300,
	"swatch_size": 44,
	"glyph_size": 30,
	"title_font_size": 40,
	"line_font_size": 20,
	"name_font_size": 30,
	"body_font_size": 18,
	"small_font_size": 16,
	"card_gap": 22,
	"panel_padding": 24,
	"fit_margin": 0.94,
	"min_fit_scale": 0.4,
	"swatch_border_color": "#f4ece8",
}


static func class_pick() -> Dictionary:
	var merged := merge_with_defaults(DEFAULT_CLASS_PICK, _table.get_entry("class_pick"))
	var problems := validate_class_pick(merged)
	if problems.is_empty():
		return merged
	push_error("data/ui.json class_pick invalid: " + "; ".join(problems))
	return DEFAULT_CLASS_PICK.duplicate(true)


static func validate_class_pick(block: Dictionary) -> Array[String]:
	var problems: Array[String] = []
	for key: String in ["title", "line", "keys_hint", "start_format", "hp_format", "attack_label", "attack_style_unknown"]:
		if typeof(block.get(key)) != TYPE_STRING or String(block[key]).strip_edges().is_empty():
			problems.append("%s must be a non-empty string" % key)
	if typeof(block.get("start_format")) == TYPE_STRING and not String(block["start_format"]).contains("%s"):
		problems.append("start_format must contain %s")
	if typeof(block.get("hp_format")) == TYPE_STRING and not String(block["hp_format"]).contains("%d"):
		problems.append("hp_format must contain %d")
	var styles: Variant = block.get("attack_styles")
	if typeof(styles) != TYPE_DICTIONARY or (styles as Dictionary).is_empty():
		problems.append("attack_styles must be an object of shape -> words")
	else:
		for shape: Variant in (styles as Dictionary).keys():
			if typeof((styles as Dictionary)[shape]) != TYPE_STRING or String((styles as Dictionary)[shape]).strip_edges().is_empty():
				problems.append("attack_styles.%s must be a non-empty string" % str(shape))
	if typeof(block.get("swatch_border_color")) != TYPE_STRING or not String(block["swatch_border_color"]).is_valid_html_color():
		problems.append("swatch_border_color must be a hex color")
	for key: String in ["card_width", "swatch_size", "glyph_size", "title_font_size", "line_font_size", "name_font_size", "body_font_size",
			"small_font_size", "card_gap", "panel_padding", "fit_margin", "min_fit_scale"]:
		var value: Variant = block.get(key)
		if not (value is float or value is int) or is_nan(float(value)) or float(value) <= 0.0:
			problems.append("%s must be a number > 0" % key)
		elif (key == "fit_margin" or key == "min_fit_scale") and float(value) > 1.0:
			problems.append("%s must be <= 1" % key)
	return problems


static func boss_bar() -> Dictionary:
	return merge_with_defaults(DEFAULT_BOSS_BAR, _table.get_entry("boss_bar"))


static func run_ui() -> Dictionary:
	var merged := merge_with_defaults(DEFAULT_RUN_UI, _table.get_entry("run_ui"))
	var problems := validate_subclass_layout(merged)
	if problems.is_empty():
		return merged
	push_error("data/ui.json run_ui invalid: " + "; ".join(problems))
	for key: String in ["option_subclass_width", "option_subclass_wide_widths", "subclass_two_column_min_inner", "option_subclass_skip_wide_width"]:
		merged[key] = DEFAULT_RUN_UI[key]
	return merged


## SC3e: the subclass pick's layout keys. Widths are pixels at the 720p reference; a two-column minimum of 0 means never.
static func validate_subclass_layout(block: Dictionary) -> Array[String]:
	var problems: Array[String] = []
	for key: String in ["option_subclass_width", "option_subclass_skip_wide_width", "subclass_two_column_min_inner"]:
		var value: Variant = block.get(key)
		var floor_value: float = 0.0 if key == "subclass_two_column_min_inner" else 1.0
		if (typeof(value) != TYPE_FLOAT and typeof(value) != TYPE_INT) or float(value) < floor_value:
			problems.append("%s must be a number >= %d" % [key, int(floor_value)])
	var widths: Variant = block.get("option_subclass_wide_widths")
	if typeof(widths) != TYPE_ARRAY or (widths as Array).any(func(w: Variant) -> bool: return (typeof(w) != TYPE_FLOAT and typeof(w) != TYPE_INT) or float(w) <= 0.0):
		problems.append("option_subclass_wide_widths must be a list of numbers above 0")
	return problems


static func hud() -> Dictionary:
	return merge_with_defaults(DEFAULT_HUD, _table.get_entry("hud"))


static func validate_death_beat(block: Dictionary) -> Array[String]:
	var problems: Array[String] = []
	for key: String in DEFAULT_DEATH_BEAT:
		var value: Variant = block.get(key)
		if not (value is float or value is int):
			problems.append("%s must be a number" % key)
			continue
		var number: float = value
		if is_nan(number) or number <= 0.0:
			problems.append("%s must be > 0" % key)
		elif key == "slow_mo_scale" and number > 1.0:
			problems.append("slow_mo_scale must be <= 1")
	return problems


static func merge_with_defaults(defaults: Dictionary, overrides: Dictionary) -> Dictionary:
	var result: Dictionary = defaults.duplicate(true)
	for key: Variant in overrides:
		if result.get(key) is Dictionary and overrides[key] is Dictionary:
			(result[key] as Dictionary).merge(overrides[key] as Dictionary, true)
		else:
			result[key] = overrides[key]
	return result
