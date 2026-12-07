class_name HqScreen
extends CanvasLayer
## META3b: the HQ screen (docs/META.md sections 3a and 7). Opened for ONE saved loadout from the start screen or from the game-over and victory screens. It shows the wallet,
## what is left to spend, and the loadout's class tree and element tree as two tabs, each with a spend-against-cap bar. Nodes are drawn by kind (start, small, notable, keystone)
## with their links; owned, buyable and blocked differ by fill, outline and a glyph (tick, plus, padlock, cross), never colour alone. Click to buy; click an owned node to refund;
## hover or keyboard focus reads the node (name, cost, rule text, and why it is blocked, in plain words) in the side panel. "Respec tree" and "Respec all" are free and have no
## confirm. A stale allocation shows its notice and a reset button. A scope with no tree shows a dry "no tree yet" panel.
##
## All rules, costs and saving belong to HqModel (every change is saved at once); what is drawn and said is HqView (pure, unit-tested). The screen is rebuilt from `HqModel.state()`
## after every change, and the focus goes back to the same node. Words are data (run.json ui.hq). Esc, or the cancel button of a controller, goes back (`closed`).

signal closed()

const LAYER: int = 14
## The tab after the two trees: Company Benefits (account-wide ranks).
const BENEFITS_TAB: int = 2

var character_id: String = ""
var slot: int = 0
## True when it was opened from an end screen (the legend says Back returns to the run summary).
var from_end: bool = false

var model: HqModel = null
## Tests inject these; null means the session's (gated) profile and store.
var profile: PlayerProfile = null
var store: LoadoutStore = null
var _texts: Dictionary = {}
var _cfg: Dictionary = {}
var _s: float = 1.0
var _tab: int = 0
var _focus_id: String = ""
var _state: Dictionary = {}
var _message: String = ""
var _root: Control = null
var _tab_buttons: Array[Button] = []
var _node_buttons: Dictionary = {}  # node id -> NodeButton
var _tree_view: TreeView = null
var _detail_name: Label = null
var _detail_meta: Label = null
var _detail_rule: Label = null
var _detail_status: Label = null
var _message_label: Label = null
var _respec_tree: Button = null
var _respec_all: Button = null
var _reset_button: Button = null
var _back_button: Button = null
var _budget_label: Label = null  # the one wallet readout (F6)
var _summary_open: bool = false  # the build summary shows every stat (scrolls) instead of folding the small gains
var _more_button: Button = null
var _flash: Dictionary = {}  # {id, kind: "buy"|"refund"}: what the next rebuild pulses (the node, the wallet)
var _benefit_tab: Button = null
var _benefit_pips: Dictionary = {}  # benefit id -> BenefitPips
var _benefit_buttons: Dictionary = {}  # benefit id -> {"buy": Button, "refund": Button}
var _focus_part: String = "buy"
var _hold_flash: bool = false  # captures only (--hq-flash=): freeze the pulse mid-frame

## There is no reduced-motion setting yet. When one exists it sets this; the pulse then does not move (a still ring and a still wallet tint, shown briefly).
static var motion_reduced: bool = false


## Opens HQ for a saved loadout over `host` (a node); null when the slot holds no usable loadout. Uses the session's profile and store, so a scratch launch only touches scratch files.
static func open_for(host: Node, for_character: String, for_slot: int, ended: bool = false) -> HqScreen:
	var made: HqModel = HqModel.for_slot(for_character, for_slot, LoadoutSession.profile(), LoadoutSession.store())
	if made == null or host == null:
		return null
	var screen := HqScreen.new()
	screen.character_id = for_character
	screen.slot = for_slot
	screen.from_end = ended
	screen.model = made
	host.add_child(screen)
	return screen


## META3b: the loadout an end screen's HQ button opens: the loadout just played (`--loadout=` for tooling, else the last used one), or LoadoutArgs.NO_SLOT when the run
## can't earn shares (an arena, a sim), played the preset deck, or the loadout is gone. Pure over the controller's `shares_enabled` and `character_id`.
static func end_slot(controller: Object) -> int:
	if controller == null or not controller.has_method("shares_enabled") or not bool(controller.call("shares_enabled")):
		return LoadoutArgs.NO_SLOT
	var class_id: String = String(controller.call("character_id"))
	var store: LoadoutStore = LoadoutSession.store()
	var played: int = LoadoutSession.forced_slot if LoadoutSession.forced_slot != LoadoutArgs.NO_SLOT else store.last_used(class_id)
	if played < 0 or store.entry(class_id, played).is_empty():
		return LoadoutArgs.NO_SLOT
	return played


## META3b: a plain button for an end screen (they use the default theme).
static func end_button(font_px: int, min_size: Vector2) -> Button:
	var button := Button.new()
	button.text = String(RunConfig.ui().get("hq", {}).get("end_button", "HQ"))
	button.focus_mode = Control.FOCUS_ALL
	button.add_theme_font_size_override("font_size", font_px)
	button.custom_minimum_size = min_size
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.visible = false
	var cfg: Dictionary = UiConfig.run_ui()
	var look := StyleBoxFlat.new()
	look.bg_color = Color.html(String(cfg["option_card_color"]))
	look.border_color = Color.html(String(cfg["option_card_border_color"]))
	look.set_border_width_all(2)
	look.set_corner_radius_all(6)
	var focus: StyleBoxFlat = look.duplicate() as StyleBoxFlat
	focus.bg_color = Color.html(String(cfg["option_card_hover_color"]))
	focus.border_color = Color.html(String(cfg["option_focus_color"]))
	focus.set_border_width_all(4)
	for style_name: String in ["normal", "pressed"]:
		button.add_theme_stylebox_override(style_name, look)
	for style_name: String in ["hover", "focus", "hover_pressed"]:
		button.add_theme_stylebox_override(style_name, focus)
	return button


func _ready() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	_texts = RunConfig.ui().get("hq", {})
	_cfg = UiConfig.run_ui()
	if model == null:
		model = HqModel.for_slot(character_id, slot, _profile(), _store())
	var state: Dictionary = model.state() if model != null else {}
	var trees: Array = state.get("trees", [])
	_tab = 0 if trees.is_empty() or bool((trees[0] as Dictionary)["has_tree"]) or not bool((trees[1] as Dictionary)["has_tree"]) else 1
	var tab_flag: String = launch_flag(OS.get_cmdline_user_args(), "--hq-tab=")
	if tab_flag.is_valid_int() and int(tab_flag) >= 1 and trees.size() + 1 >= int(tab_flag):
		_tab = int(tab_flag) - 1  # trees.size() + 1 (3) is Company Benefits
	get_viewport().size_changed.connect(_rebuild)
	_rebuild()
	_refocus.call_deferred()
	if launch_flag(OS.get_cmdline_user_args(), "--hq-summary=") == "open":
		_summary_open = true
		_rebuild()
	var flash_flag: String = launch_flag(OS.get_cmdline_user_args(), "--hq-flash=")
	if flash_flag != "":
		_hold_flash = true
		if Benefits.has(flash_flag):  # captures: a Benefit id buys that rank on the scratch profile, on the Benefits tab
			_tab = BENEFITS_TAB
			_rebuild()
			buy_benefit(flash_flag)
		else:
			press_node(flash_flag)


## Captures and play: the value of a launch flag like `--hq-tab=2` (1-based tab) or `--hq-summary=open` (the folded stats open) or `--hq-flash=<node id>` (buy that node and freeze the pulse mid-frame). "" when absent.
static func launch_flag(args: PackedStringArray, prefix: String) -> String:
	for arg: String in args:
		if arg.begins_with(prefix):
			return arg.substr(prefix.length())
	return ""


## The tree the shown tab belongs to (the model's tree_state), {} before it is built.
func current_tree() -> Dictionary:
	var trees: Array = _state.get("trees", [])
	return trees[_tab] if _tab < trees.size() else {}


func state() -> Dictionary:
	return _state


func selected_tab() -> int:
	return _tab


func select_tab(index: int) -> void:
	_tab = clampi(index, 0, BENEFITS_TAB)
	_message = ""
	_focus_id = ""
	_rebuild()
	_focus_first()


## The node buttons by node id (tests and captures).
func node_buttons() -> Dictionary:
	return _node_buttons


## The id of the node that has the focus or the last one inspected ("" when none).
func inspected_id() -> String:
	return _focus_id


## What a press on a node does (the click and Enter share it). Returns the model's result, or {} when the press did nothing (a blocked node only explains itself).
func press_node(node_id: String) -> Dictionary:
	var tree: Dictionary = current_tree()
	if not bool(tree.get("has_tree", false)):
		return {}
	var node: Dictionary = _node_of(tree, node_id)
	if node.is_empty():
		return {}
	_focus_id = node_id
	var result: Dictionary = {}
	match String(node["state"]):
		"buyable":
			result = model.buy(String(tree["tree_id"]), node_id)
			if bool(result["ok"]):
				_flash = {"id": node_id, "kind": "buy"}
			_message = (String(_texts.get("bought", "")) % [String(node["name"]), int(node["cost"])]) if bool(result["ok"]) else _refusal(result)
		"owned":
			if String(node["kind"]) == "start":
				_message = String(_texts.get("status_start", ""))
			else:
				result = model.refund(String(tree["tree_id"]), node_id)
				if bool(result["ok"]):
					_flash = {"id": node_id, "kind": "refund"}
				_message = (String(_texts.get("refunded", "")) % [String(node["name"]), int(node["cost"])]) if bool(result["ok"]) else _refusal(result)
		_:
			_message = HqView.status_line(node, tree, int(_state.get("left", 0)), HqView.lost_ids(tree["nodes"]).has(node_id), _texts)
	_rebuild()
	_refocus()
	return result


func respec_tree() -> Dictionary:
	var tree: Dictionary = current_tree()
	if not bool(tree.get("has_tree", false)) or not HqView.has_picks(tree):
		_message = String(_texts.get("nothing_to_respec", ""))
		_rebuild()
		return {}
	var back: int = HqView.picks_cost(tree)
	var result: Dictionary = model.respec_tree(String(tree["tree_id"]))
	if bool(result["ok"]):
		_flash = {"id": "", "kind": "refund"}
	_message = (String(_texts.get("respec_tree_done", "")) % back) if bool(result["ok"]) else _refusal(result)
	_focus_id = ""
	_rebuild()
	_refocus()
	return result


func respec_all() -> Dictionary:
	var back: int = 0
	for tree: Variant in (_state.get("trees", []) as Array):
		back += HqView.picks_cost(tree)
	var result: Dictionary = model.respec_all()
	if bool(result["ok"]):
		_flash = {"id": "", "kind": "refund"}
	_message = (String(_texts.get("respec_all_done", "")) % back) if bool(result["ok"]) else _refusal(result)
	_focus_id = ""
	_rebuild()
	_refocus()
	return result


func reset_stale() -> Dictionary:
	var result: Dictionary = model.reset_stale()
	_message = String(_texts.get("stale_done", "")) if bool(result["ok"]) else _refusal(result)
	_focus_id = ""
	_rebuild()
	_refocus()
	return result


func _profile() -> PlayerProfile:
	return profile if profile != null else LoadoutSession.profile()


func _store() -> LoadoutStore:
	return store if store != null else LoadoutSession.store()


func close() -> void:
	closed.emit()
	queue_free()


func _refusal(result: Dictionary) -> String:
	if String(result.get("rule", "")) == "save":
		return String(_texts.get("save_failed", "%s")) % String(result.get("message", ""))
	return String(_texts.get("refused", "%s")) % String(result.get("message", ""))


func _node_of(tree: Dictionary, node_id: String) -> Dictionary:
	for node: Variant in (tree.get("nodes", []) as Array):
		if String((node as Dictionary)["id"]) == node_id:
			return node
	return {}


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and key.keycode == KEY_SPACE:
		get_viewport().set_input_as_handled()  # Space is the Movement card key: it must never buy or refund anything
		return
	if event.is_action_pressed("ui_cancel") and not event.is_echo():
		get_viewport().set_input_as_handled()
		close()


# ---- building ----

func _rebuild() -> void:
	if not is_inside_tree() or model == null:
		return
	if _root != null:
		var old: Control = _root
		_root = null
		remove_child(old)
		old.queue_free()
	_state = model.state()
	_s = GameOverScreen.ui_scale(get_viewport().get_visible_rect().size.y, float(_cfg["reference_height"]))
	_tab_buttons.clear()
	_node_buttons.clear()
	_benefit_pips.clear()
	_benefit_buttons.clear()
	_benefit_tab = null
	_reset_button = null
	_more_button = null
	_tree_view = null
	_root = Control.new()
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var backdrop := ColorRect.new()
	backdrop.color = Color.html("#140e13")
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(backdrop)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, roundi(18.0 * _s))
	_root.add_child(margin)
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", roundi(8.0 * _s))
	margin.add_child(page)
	page.add_child(_header())
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", roundi(14.0 * _s))
	page.add_child(body)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", roundi(6.0 * _s))
	body.add_child(left)
	left.add_child(_tabs())
	left.add_child(_explainer())
	left.add_child(_tree_area())
	body.add_child(_side_panel())
	page.add_child(_footer())
	_inspect(_focus_id)
	_wire_edges()
	_play_flash()


## The pulse after a buy or a refund: a ring on the node (grows out on a buy, shrinks in on a refund, so it is not a colour change alone) and a tint on the wallet that fades.
func _play_flash() -> void:
	if _flash.is_empty():
		return
	var flash: Dictionary = _flash
	_flash = {}
	var refund: bool = String(flash["kind"]) == "refund"
	var tone: Color = Color.html(String(_texts.get("gain_color", "#a6e59a"))) if refund else _color("option_warn_color")
	var node_button: NodeButton = _node_buttons.get(String(flash["id"])) as NodeButton
	if node_button != null:
		node_button.start_flash(refund, tone, motion_reduced, _hold_flash)
	var pips: BenefitPips = _benefit_pips.get(String(flash["id"])) as BenefitPips
	if pips != null:
		pips.start_flash(refund, tone, motion_reduced, _hold_flash)
	if _budget_label == null:
		return
	var base: Color = _wallet_color()
	_budget_label.add_theme_color_override("font_color", tone)
	if _hold_flash:
		return
	var tween: Tween = _budget_label.create_tween()
	tween.tween_interval(0.25 if motion_reduced else 0.1)
	tween.tween_method(func(t: float) -> void: _budget_label.add_theme_color_override("font_color", tone.lerp(base, t)), 0.0, 1.0, 0.01 if motion_reduced else 0.5)


func _label(text: String, px: int, color: Color, wrap_width: float = 0.0) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", px)
	label.add_theme_color_override("font_color", color)
	if wrap_width > 0.0:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size.x = wrap_width
	return label


func _color(key: String) -> Color:
	return Color.html(String(_cfg[key]))


func _px(key: String, factor: float = 1.0) -> int:
	return roundi(float(_cfg[key]) * _s * factor)


func _box(fill: Color, border: Color, border_w: float, radius: float = 6.0, pad: float = 8.0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(maxi(roundi(border_w * _s), 1))
	style.set_corner_radius_all(roundi(radius * _s))
	style.set_content_margin_all(pad * _s)
	return style


func _styled_button(text: String, wide: bool = false) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_ALL
	button.add_theme_font_size_override("font_size", _px("option_body_font_size"))
	button.custom_minimum_size = Vector2((150.0 if wide else 120.0) * _s, 34.0 * _s)
	var normal: StyleBoxFlat = _box(_color("option_card_color"), _color("option_card_border_color"), 1.5)
	var hover: StyleBoxFlat = _box(_color("option_card_hover_color"), _color("option_card_border_color"), 1.5)
	var focus: StyleBoxFlat = _box(_color("option_card_hover_color"), _color("option_focus_color"), float(_cfg["option_focus_width"]))
	var off: StyleBoxFlat = _box(_color("option_disabled_color"), _color("option_disabled_color"), 1.0)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", focus)
	button.add_theme_stylebox_override("focus", focus)
	button.add_theme_stylebox_override("hover_pressed", focus)
	button.add_theme_stylebox_override("disabled", off)
	button.add_theme_color_override("font_disabled_color", _color("option_disabled_text_color"))
	button.mouse_entered.connect(func() -> void:
		if not button.disabled and not button.has_focus():
			button.grab_focus())
	return button


func _header() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", roundi(16.0 * _s))
	var entry: Dictionary = LoadoutSession.store().entry(character_id, slot)
	var title := _label(String(_texts.get("title", "HQ")), roundi(float(_cfg["prompt_title_font_size"]) * _s * 0.75), _color("prompt_title_color"))
	# UX2 qa D1: the title and the "Class, loadout n: Name" line are stacked, so a long loadout name costs height (the header is as tall as the level block anyway), not width.
	var names := VBoxContainer.new()
	names.add_theme_constant_override("separation", roundi(2.0 * _s))
	names.size_flags_vertical = Control.SIZE_SHRINK_END
	names.add_child(title)
	var who: String = String(_texts.get("subtitle", "%s, loadout %d: %s")) % [CharacterDatabase.display_name(character_id), slot + 1, String(entry.get("name", ""))]
	var subtitle := _label(who, _px("prompt_subtitle_font_size"), _color("prompt_text_color"))
	names.add_child(subtitle)
	row.add_child(names)
	row.add_child(_level_block())
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	_budget_label = _label("
".join(PackedStringArray(HqView.wallet_lines(_state, _texts))), _px("option_body_font_size"), _wallet_color())
	_budget_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_budget_label.size_flags_vertical = Control.SIZE_SHRINK_END
	row.add_child(_budget_label)
	# UX2 (N7): the header is always as tall as the level block, so the title and the level line sit at the same place whether the wallet is one line or two.
	row.custom_minimum_size.y = _level_block_height()
	return row


## UX2 qa N4: the wallet readout is the accent (green) colour, but the warning colour when the loadout is over budget, so "0 left to spend" never reads as healthy there.
func _wallet_color() -> Color:
	var over: bool = bool(_state.get("stale", false)) and HqView.stale_kind(_state.get("problems", [])) == "budget"
	return _color("option_warn_color") if over else _color("option_accent_color")


## UX2: the header's fixed height, the tallest of its parts (the level block: line, bar, purpose line) so it never depends on how many wallet lines there are.
func _level_block_height() -> float:
	var font: Font = ThemeDB.fallback_font
	var small: int = _px("option_small_font_size")
	var purpose: int = _px("option_small_font_size", 0.95)
	return font.get_height(small) + float(_cfg["level_bar_height"]) * _s + font.get_height(purpose) * 2.0 + 6.0 * _s


## META5b: the player level and the progress bar to the next one (a display number; the bar also shows the numbers in words, so it is not colour alone).
func _level_block() -> Control:
	var info: Dictionary = Benefits.level_info(_profile())
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", roundi(2.0 * _s))
	column.size_flags_vertical = Control.SIZE_SHRINK_END
	column.add_child(_label(HqView.level_line(info, _texts), _px("option_small_font_size"), _color("prompt_text_color")))
	column.add_child(level_bar(info, _cfg, _s))
	column.add_child(_label(String(_texts.get("level_purpose", "")), _px("option_small_font_size", 0.95), _color("option_flavor_color"), 300.0 * _s))
	column.custom_minimum_size.x = 300.0 * _s
	return column


## UX2: the level bar. A bright fill over a track that stands apart from the backdrop, with a bright edge, so "50 shares to level 10" reads as a mostly full bar. Shared with the start screen.
static func level_bar(info: Dictionary, cfg: Dictionary, s: float, width: float = 0.0) -> SpendBar:
	var bar := SpendBar.new()
	bar.fraction = HqView.level_fraction(info)
	bar.fill_color = Color.html(String(cfg["option_accent_color"]))
	bar.back_color = Color.html(String(cfg["level_bar_track_color"]))
	bar.edge_color = Color.html(String(cfg["level_bar_edge_color"]))
	bar.custom_minimum_size = Vector2(width, float(cfg["level_bar_height"]) * s)
	return bar


func _tabs() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", roundi(10.0 * _s))
	var trees: Array = _state["trees"]
	for index: int in trees.size():
		var tree: Dictionary = trees[index]
		var box := VBoxContainer.new()
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box.add_theme_constant_override("separation", roundi(2.0 * _s))
		var chosen: bool = index == _tab
		var later: bool = not bool(tree["has_tree"])
		var tab := Button.new()
		tab.text = HqView.bar_label(tree, _texts)
		tab.focus_mode = Control.FOCUS_ALL
		tab.add_theme_font_size_override("font_size", _px("option_body_font_size"))
		tab.custom_minimum_size.y = 32.0 * _s
		var normal: StyleBoxFlat = _box(_color("option_card_hover_color") if chosen else _color("option_card_color"), _color("option_focus_color") if chosen else _color("option_card_border_color"), 3.0 if chosen else 1.5, 6.0, 5.0)
		var focus: StyleBoxFlat = _box(_color("option_card_hover_color"), Color.WHITE, 4.0, 6.0, 5.0)
		for slot_name: String in ["normal", "hover", "pressed", "hover_pressed"]:
			tab.add_theme_stylebox_override(slot_name, normal)
		tab.add_theme_stylebox_override("focus", focus)
		tab.pressed.connect(select_tab.bind(index))
		if later:
			tab.modulate = Color(1.0, 1.0, 1.0, 0.55)  # dimmed: not built yet, not broken
		box.add_child(tab)
		if later:
			var note := _label(String(_texts.get("tab_none_note", "")), _px("option_small_font_size", 0.95), _color("option_flavor_color"))
			note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			note.custom_minimum_size.y = 9.0 * _s
			box.add_child(note)
			row.add_child(box)
			_tab_buttons.append(tab)
			continue
		var bar := SpendBar.new()
		bar.fraction = HqView.bar_fraction(tree)
		bar.shown = bool(tree["has_tree"])
		bar.full = bool(tree["has_tree"]) and int(tree["spend"]) >= int(tree["cap"])
		bar.fill_color = _color("option_accent_color")
		bar.back_color = _color("option_disabled_color")
		bar.edge_color = _color("option_card_border_color")
		bar.custom_minimum_size.y = 9.0 * _s
		box.add_child(bar)
		row.add_child(box)
		_tab_buttons.append(tab)
	row.add_child(_benefits_tab_button())
	return row


func _benefits_tab_button() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", roundi(2.0 * _s))
	var chosen: bool = _tab == BENEFITS_TAB
	_benefit_tab = Button.new()
	_benefit_tab.text = String(_texts.get("benefits_tab", "Company Benefits"))
	_benefit_tab.focus_mode = Control.FOCUS_ALL
	_benefit_tab.add_theme_font_size_override("font_size", _px("option_body_font_size"))
	_benefit_tab.custom_minimum_size = Vector2(150.0 * _s, 32.0 * _s)
	var normal: StyleBoxFlat = _box(_color("option_card_hover_color") if chosen else _color("option_card_color"), _color("option_focus_color") if chosen else _color("option_card_border_color"), 3.0 if chosen else 1.5, 6.0, 5.0)
	var focus: StyleBoxFlat = _box(_color("option_card_hover_color"), Color.WHITE, 4.0, 6.0, 5.0)
	for slot_name: String in ["normal", "hover", "pressed", "hover_pressed"]:
		_benefit_tab.add_theme_stylebox_override(slot_name, normal)
	_benefit_tab.add_theme_stylebox_override("focus", focus)
	_benefit_tab.pressed.connect(select_tab.bind(BENEFITS_TAB))
	box.add_child(_benefit_tab)
	return box


## F1: one line under the tabs saying what shares buy and what the cap means for the shown tree.
func _explainer() -> Control:
	var words: String = HqView.explainer(current_tree(), _texts)
	if _tab == BENEFITS_TAB:
		words = String(_texts.get("benefits_explainer", ""))
	var earn: String = HqView.earn_line(_texts)
	var line := _label(words + ("  " + earn if earn != "" else ""), _px("option_small_font_size"), _color("prompt_text_color"), 100.0)
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return line


## The tree JSON for each tab, paired with the model's state for it (what the summary and the node labels read; the model's state carries rule text, not modifiers).
func _tree_pairs() -> Array:
	var pairs: Array = []
	for tree: Variant in (_state.get("trees", []) as Array):
		if bool((tree as Dictionary).get("has_tree", false)):
			pairs.append({"state": tree, "data": TreeDatabase.get_tree(String((tree as Dictionary)["tree_id"]))})
	return pairs


## The summary rows ([{text, tone}], see HqView.summary_rows) as the screen draws them.
func summary_rows() -> Array[Dictionary]:
	return HqView.summary_rows(HqView.build_summary(_tree_pairs(), _texts), _texts, _summary_open)


## The summary panel's lines (pure over the state; tests read it). Penalties come first, so the fold can never hide one: the limit stretches to hold them all.
func summary_lines() -> Array[String]:
	var lines: Array[String] = []
	for row: Dictionary in summary_rows():
		lines.append(String(row["text"]))
	if lines.is_empty():
		lines.append(String(_texts.get("summary_empty", "")))
	return lines


## True when the build summary folds some stats while closed (so the open button exists).
func summary_foldable() -> bool:
	var made: Dictionary = HqView.build_summary(_tree_pairs(), _texts)
	return (made["stats"] as Array).size() > maxi(int(_texts.get("summary_limit", 8)), int(made.get("negatives", 0)))


func toggle_summary() -> void:
	_summary_open = not _summary_open
	_rebuild()
	if _more_button != null:
		_more_button.grab_focus()


func _tree_area() -> Control:
	if _tab == BENEFITS_TAB:
		return _benefits_area()
	var tree: Dictionary = current_tree()
	var holder := PanelContainer.new()
	holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	holder.add_theme_stylebox_override("panel", _box(Color.html("#1a1218"), _color("option_card_border_color"), 1.5, 6.0, 4.0))
	if not bool(tree.get("has_tree", false)):
		var center := CenterContainer.new()
		holder.add_child(center)
		var column := VBoxContainer.new()
		column.add_theme_constant_override("separation", roundi(10.0 * _s))
		center.add_child(column)
		var title := _label(String(_texts.get("no_tree_title", "")), _px("prompt_subtitle_font_size", 1.4), _color("prompt_title_color"))
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(title)
		var owner: String = CharacterDatabase.display_name(String(tree.get("owner", ""))) if String(tree.get("scope", "")) == "class" else String(tree.get("owner", "")).capitalize()
		var line := _label(String(_texts.get("no_tree_line", "%s")) % owner, _px("option_body_font_size"), _color("prompt_text_color"), 460.0 * _s)
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(line)
		return holder
	_tree_view = TreeView.new()
	_tree_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tree_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var labels: Dictionary = {}
	var data_nodes: Dictionary = PassiveTree.nodes_by_id(TreeDatabase.get_tree(String(tree["tree_id"])))
	for node: Variant in (tree["nodes"] as Array):
		var id: String = String((node as Dictionary)["id"])
		if String((node as Dictionary)["kind"]) == "small" and data_nodes.has(id):
			labels[id] = HqView.short_label(data_nodes[id], _texts)
	_tree_view.setup(tree, HqView.lost_ids(tree["nodes"]), _cfg, _s, labels)
	_tree_view.node_inspected.connect(_on_node_focus)
	_tree_view.node_pressed.connect(press_node)
	holder.add_child(_tree_view)
	_node_buttons = _tree_view.buttons
	return holder


func _side_panel() -> Control:
	var panel := PanelContainer.new()
	var width: float = 280.0 * _s
	panel.custom_minimum_size.x = width
	panel.add_theme_stylebox_override("panel", _box(_color("prompt_panel_color"), _color("prompt_panel_border_color"), 1.5, 6.0, 10.0))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", roundi(7.0 * _s))
	panel.add_child(column)
	var inner: float = width - 24.0 * _s
	_detail_name = _label("", _px("option_title_font_size"), Color.WHITE, inner)
	column.add_child(_detail_name)
	_detail_meta = _label("", _px("option_small_font_size"), _color("option_accent_color"), inner)
	column.add_child(_detail_meta)
	_detail_rule = _label("", _px("option_body_font_size"), _color("prompt_text_color"), inner)
	column.add_child(_detail_rule)
	_detail_status = _label("", _px("option_body_font_size"), _color("option_warn_color"), inner)
	column.add_child(_detail_status)
	# META5b: "Your build" scrolls inside the panel, so many picks plus Benefit lines can never push the page taller than the screen.
	var build_scroll := ScrollContainer.new()
	build_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	build_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	build_scroll.follow_focus = true
	build_scroll.custom_minimum_size.y = 60.0 * _s
	var build_box: Control = _summary_box(inner - 8.0 * _s)
	build_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	build_box.size_flags_vertical = Control.SIZE_SHRINK_END
	build_scroll.add_child(build_box)
	column.add_child(build_scroll)
	_more_button = _more_stats_button()
	if _more_button != null:
		column.add_child(_more_button)
	var benefit_box: Control = _benefits_summary(inner)
	if benefit_box != null:
		column.add_child(benefit_box)
	if bool(_state["stale"]):
		column.add_child(_stale_notice(inner))
	_message_label = _label(_message, _px("option_small_font_size"), _color("option_flavor_color"), inner)
	_message_label.visible = _message != "" or not bool(_state["stale"])  # UX2 qa N1: with the notice up, an empty message line gives its room to the build box
	column.add_child(_message_label)
	var on_benefits: bool = _tab == BENEFITS_TAB
	_respec_tree = _styled_button(String(_texts.get("benefit_respec", "Respec benefits")) if on_benefits else String(_texts.get("respec_tree", "Respec tree")), true)
	if on_benefits:
		_respec_tree.disabled = not Benefits.has_any(_profile().benefit_ranks)
		_respec_tree.pressed.connect(respec_benefits)
	else:
		_respec_tree.disabled = not (bool(current_tree().get("has_tree", false)) and HqView.has_picks(current_tree()))
		_respec_tree.pressed.connect(respec_tree)
	var respec_row := HBoxContainer.new()  # UX2: both respec buttons share a row, which gives the build list the height of one button
	respec_row.add_theme_constant_override("separation", roundi(6.0 * _s))
	_respec_tree.custom_minimum_size.x = 0.0
	_respec_tree.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	respec_row.add_child(_respec_tree)
	column.add_child(respec_row)
	_respec_all = _styled_button(String(_texts.get("respec_all", "Respec all")), true)
	var any_picks: bool = false
	for tree: Variant in (_state["trees"] as Array):
		any_picks = any_picks or HqView.has_picks(tree)
	_respec_all.disabled = not any_picks
	_respec_all.pressed.connect(respec_all)
	_respec_all.visible = not on_benefits  # on the Benefits tab "Respec all" would read as covering them too: the one button there is the Benefits respec
	_respec_all.custom_minimum_size.x = 0.0
	_respec_all.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	respec_row.add_child(_respec_all)
	return panel


## F5: what this loadout's picks add up to, over both trees. Rebuilt with the screen after every buy, refund and respec. A penalty row starts with the marker (data) and has its own
## colour; a gain row has another. Folded stats open with a button, and the open list scrolls.
func _summary_box(inner: float) -> Control:
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", _box(Color.html("#1a1218"), _color("option_card_border_color"), 1.5, 6.0, 7.0))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", roundi(3.0 * _s))
	box.add_child(column)
	column.add_child(_label(String(_texts.get("summary_title", "")), _px("option_body_font_size"), _color("option_accent_color"), inner - 14.0 * _s))
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", roundi(2.0 * _s))
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var marker_w: float = 14.0 * _s
	var text_w: float = inner - 14.0 * _s - marker_w - 8.0 * _s
	var foldable: bool = summary_foldable()
	var shown: Array[Dictionary] = summary_rows()
	if shown.is_empty():
		rows.add_child(_label(String(_texts.get("summary_empty", "")), _px("option_small_font_size"), _color("prompt_text_color"), inner - 14.0 * _s))
	for row: Dictionary in shown:
		var tone: String = String(row["tone"])
		if tone == "more":
			continue  # the open button below stands for the fold line
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", roundi(3.0 * _s))
		var colour: Color = _color("prompt_text_color")
		var mark: String = ""
		if tone == "bad":
			colour = Color.html(String(_texts.get("penalty_color", "#ff8f7d")))
			mark = String(_texts.get("penalty_marker", "!"))
		elif tone == "good":
			colour = Color.html(String(_texts.get("gain_color", "#a6e59a")))
		if tone != "info":  # notables and keystones run the full width: no marker column
			var marker := _label(mark, _px("option_small_font_size"), colour)
			marker.custom_minimum_size.x = marker_w
			line.add_child(marker)
		line.add_child(_label(String(row["text"]), _px("option_small_font_size"), colour, text_w if tone != "info" else inner - 22.0 * _s))
		rows.add_child(line)
	column.add_child(rows)
	_more_button = null
	return box


## UX2 (N4): the "Show all N more stats" button, pinned under the scrolling build box so it is never below the fold. Null when nothing folds.
func _more_stats_button() -> Button:
	if not summary_foldable():
		return null
	var hidden: int = 0
	for row: Dictionary in HqView.summary_rows(HqView.build_summary(_tree_pairs(), _texts), _texts, false):
		hidden += int(row.get("hidden", 0))
	var button: Button = _styled_button(String(_texts.get("more_close", "")) if _summary_open else String(_texts.get("more_open", "%d")) % hidden, true)
	button.custom_minimum_size.y = 26.0 * _s
	button.add_theme_font_size_override("font_size", _px("option_small_font_size"))
	button.pressed.connect(toggle_summary)
	return button


## META5b: "Company Benefits (every loadout)": the owned ranks and what they add, apart from the tree picks above. Pinned under the scrolling build box so it is never below the fold. Null when none owned.
func _benefits_summary(inner: float) -> Control:
	var owned: Array[Dictionary] = HqView.benefit_lines(_profile().benefit_ranks, _texts)
	if owned.is_empty():
		return null
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", _box(Color.html("#1a1218"), _color("option_card_border_color"), 1.5, 6.0, 7.0))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", roundi(3.0 * _s))
	box.add_child(column)
	column.add_child(_label(String(_texts.get("benefits_title", "")), _px("option_small_font_size"), _color("option_accent_color"), inner - 14.0 * _s))
	for entry: Dictionary in owned:
		var tone: Color = Color.html(String(_texts.get("penalty_color", "#ff8f7d"))) if bool(entry["bad"]) else Color.html(String(_texts.get("gain_color", "#a6e59a")))
		column.add_child(_label(String(entry["text"]), _px("option_small_font_size"), tone, inner - 14.0 * _s))
	return box


func _stale_notice(inner: float) -> Control:
	# UX2 qa N1: compact (small text, tight padding and gaps, a short button) so the build box above keeps room for notables and the keystone.
	var notice := PanelContainer.new()
	notice.add_theme_stylebox_override("panel", _box(_color("option_disabled_color"), _color("option_warn_color"), 2.0, 6.0, 5.0))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", roundi(2.0 * _s))
	notice.add_child(column)
	var warn: Color = _color("option_warn_color")
	var over: bool = HqView.stale_kind(_state.get("problems", [])) == "budget"
	column.add_child(_label(String(_texts.get("over_budget_title" if over else "stale_title", "")), _px("option_small_font_size"), warn, inner - 12.0 * _s))
	var line: String = String(_texts.get("over_budget_line", "%d")) % int(_state.get("budget", 0)) if over else String(_texts.get("stale_line", ""))
	column.add_child(_label(line, _px("option_small_font_size", 0.95), _color("prompt_text_color"), inner - 12.0 * _s))
	_reset_button = _styled_button(String(_texts.get("stale_button", "Reset")), true)
	_reset_button.custom_minimum_size.y = 26.0 * _s
	_reset_button.add_theme_font_size_override("font_size", _px("option_small_font_size"))
	_reset_button.pressed.connect(reset_stale)
	column.add_child(_reset_button)
	return notice


func _footer() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", roundi(12.0 * _s))
	var legend_text: String = String(_texts.get("legend_benefits" if _tab == BENEFITS_TAB else "legend", ""))
	if from_end:
		legend_text += "  " + String(_texts.get("from_end", ""))
	var legend := _label(legend_text, _px("option_small_font_size", 0.9), _color("option_flavor_color"))
	legend.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	legend.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	legend.custom_minimum_size.x = 100.0
	row.add_child(legend)
	_back_button = _styled_button(String(_texts.get("back", "Back")))
	_back_button.pressed.connect(close)
	row.add_child(_back_button)
	return row


# ---- META5b: Company Benefits ----

func _benefit_row(id: String) -> Dictionary:
	for row: Dictionary in Benefits.rows(_profile(), _store()):
		if String(row["id"]) == id:
			return row
	return {}


## The ids of the Benefits in file order, with the rows the panel and the tests read.
func benefit_rows() -> Array[Dictionary]:
	return Benefits.rows(_profile(), _store())


func benefit_buttons() -> Dictionary:
	return _benefit_buttons


func _reload_model() -> void:
	var fresh: HqModel = HqModel.for_slot(character_id, slot, _profile(), _store())
	if fresh != null:
		model = fresh


func _benefit_finish(id: String, part: String) -> void:
	_focus_id = id
	_focus_part = part
	_reload_model()
	_rebuild()
	_refocus()


## A press on a Benefit's Buy button. Returns Benefits.buy's verdict.
func buy_benefit(id: String) -> Dictionary:
	var before: Dictionary = _benefit_row(id)
	if before.is_empty():
		return {}
	var result: Dictionary = Benefits.buy(_profile(), _store(), id)
	if bool(result["ok"]):
		_flash = {"id": id, "kind": "buy"}
		_message = String(_texts.get("benefit_bought", "%s %d %d")) % [String(before["name"]), int(before["rank"]) + 1, int(before["next_cost"])]
		if not bool(result.get("written", true)) and not _profile().read_only:  # a read-only profile (a faked or in-memory launch) never writes, by design
			_message = String(_texts.get("benefit_save_failed", ""))
	else:
		_message = String(_texts.get("benefit_refused", "%s")) % String(result["message"])
	_benefit_finish(id, "buy")
	return result


func refund_benefit(id: String) -> Dictionary:
	var before: Dictionary = _benefit_row(id)
	if before.is_empty():
		return {}
	var back: int = Benefits.next_cost(id, int(before["rank"]) - 1) if int(before["rank"]) > 0 else 0
	var result: Dictionary = Benefits.refund(_profile(), id)
	if bool(result["ok"]):
		_flash = {"id": id, "kind": "refund"}
		_message = String(_texts.get("benefit_refunded", "%s %d %d")) % [String(before["name"]), int(before["rank"]), back]
	else:
		_message = String(_texts.get("benefit_refused", "%s")) % String(result["message"])
	_benefit_finish(id, "refund")
	return result


func respec_benefits() -> Dictionary:
	var back: int = Benefits.held(_profile().benefit_ranks)
	if back <= 0:
		_message = String(_texts.get("benefit_nothing_to_respec", ""))
		_rebuild()
		return {}
	var result: Dictionary = Benefits.respec_all(_profile())
	_flash = {"id": "", "kind": "refund"}
	_message = String(_texts.get("benefit_respec_done", "%d")) % back
	_benefit_finish("", "buy")
	return result


## The Company Benefits tab: one row per Benefit with rank pips (filled = owned), "Rank n of m", Buy and Refund, the rule, and a status line (the next price, or why a buy is blocked).
func _benefits_area() -> Control:
	var holder := PanelContainer.new()
	holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	holder.add_theme_stylebox_override("panel", _box(Color.html("#1a1218"), _color("option_card_border_color"), 1.5, 6.0, 6.0))
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	holder.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", roundi(8.0 * _s))
	scroll.add_child(list)
	var left: int = int(Benefits.budget_split(_profile())["left"])
	for row: Dictionary in Benefits.rows(_profile(), _store()):
		list.add_child(_benefit_row_box(row, left))
	return holder


func _benefit_row_box(row: Dictionary, left: int) -> Control:
	var id: String = String(row["id"])
	var status: Dictionary = HqView.benefit_status(row, left, _texts)
	var blocked: bool = String(status["kind"]) == "loadout"
	var box := PanelContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_stylebox_override("panel", _box(_color("option_card_color"), _color("option_warn_color") if blocked else _color("option_card_border_color"), 2.0 if blocked else 1.5, 6.0, 6.0))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", roundi(3.0 * _s))
	box.add_child(column)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", roundi(10.0 * _s))
	column.add_child(top)
	var name_label: Label = _label(String(row["name"]), _px("option_title_font_size"), Color.WHITE)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(name_label)
	var pips := BenefitPips.new()
	pips.setup(int(row["rank"]), int(row["max_rank"]), _s, _color("option_accent_color"), _color("option_card_border_color"))
	pips.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(pips)
	_benefit_pips[id] = pips
	var rank_label: Label = _label(String(_texts.get("benefit_rank", "%d %d")) % [int(row["rank"]), int(row["max_rank"])], _px("option_small_font_size"), _color("prompt_text_color"))
	rank_label.custom_minimum_size.x = 80.0 * _s
	top.add_child(rank_label)
	var buy: Button = _styled_button(String(_texts.get("benefit_buy", "Buy")))
	buy.custom_minimum_size.x = 76.0 * _s
	buy.disabled = int(row["rank"]) >= int(row["max_rank"])
	buy.pressed.connect(buy_benefit.bind(id))
	buy.focus_entered.connect(func() -> void:
		_focus_part = "buy"
		_on_node_focus(id))
	top.add_child(buy)
	var refund: Button = _styled_button(String(_texts.get("benefit_refund", "Refund")))
	refund.custom_minimum_size.x = 84.0 * _s
	refund.disabled = int(row["rank"]) <= 0
	refund.pressed.connect(refund_benefit.bind(id))
	refund.focus_entered.connect(func() -> void:
		_focus_part = "refund"
		_on_node_focus(id))
	top.add_child(refund)
	_benefit_buttons[id] = {"buy": buy, "refund": refund}
	var detail := HBoxContainer.new()
	detail.add_theme_constant_override("separation", roundi(10.0 * _s))
	column.add_child(detail)
	var rule: Label = _label(String(row["rule_text"]), _px("option_small_font_size"), _color("prompt_text_color"))
	rule.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.add_child(rule)
	var mark: String = String(_texts.get("benefit_blocked_marker", "!")) + " " if blocked else ""
	var tone: Color = _color("option_warn_color") if blocked else _color("option_flavor_color")
	detail.add_child(_label(mark + String(status["text"]), _px("option_small_font_size"), tone))
	return box


func _inspect_benefit(id: String) -> void:
	var row: Dictionary = _benefit_row(id) if id != "" else {}
	if row.is_empty():
		_detail_name.text = ""
		_detail_meta.text = ""
		_detail_rule.text = String(_texts.get("benefit_hint", ""))
		_detail_rule.visible = true
		_detail_status.text = ""
		return
	_detail_name.text = String(row["name"])
	_detail_meta.text = String(_texts.get("benefit_detail_meta", "%d %d")) % [int(row["rank"]), int(row["max_rank"])]
	_detail_rule.text = String(row["rule_text"])
	_detail_rule.visible = true
	_detail_status.text = String(HqView.benefit_status(row, int(Benefits.budget_split(_profile())["left"]), _texts)["text"])


## Rank pips: one circle per rank, filled when owned and an outline when not (a shape difference, not only colour). A buy rings the pip just filled; a refund rings the pip just emptied.
class BenefitPips extends Control:
	var rank: int = 0
	var total: int = 0
	var _s: float = 1.0
	var _fill: Color = Color.WHITE
	var _edge: Color = Color.GRAY
	var flash: float = 0.0:
		set(value):
			flash = value
			queue_redraw()
	var flash_refund: bool = false
	var flash_still: bool = false
	var flash_color: Color = Color.WHITE

	func setup(for_rank: int, for_total: int, s: float, fill: Color, edge: Color) -> void:
		rank = for_rank
		total = for_total
		_s = s
		_fill = fill
		_edge = edge
		custom_minimum_size = Vector2(float(total) * 22.0 * s + 6.0 * s, 24.0 * s)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func start_flash(refund: bool, tone: Color, still: bool, hold: bool) -> void:
		flash_refund = refund
		flash_color = tone
		flash_still = still
		if hold:
			flash = 0.6
			return
		flash = 1.0
		var tween: Tween = create_tween()
		if still:
			tween.tween_interval(0.25)
			tween.tween_property(self, "flash", 0.0, 0.01)
		else:
			tween.tween_property(self, "flash", 0.0, 0.35).set_ease(Tween.EASE_OUT)

	func _draw() -> void:
		var r: float = 7.0 * _s
		for i in range(total):
			var c := Vector2(3.0 * _s + (float(i) + 0.5) * 22.0 * _s, size.y * 0.5)
			if i < rank:
				draw_circle(c, r, _fill)
			else:
				draw_arc(c, r - 1.0 * _s, 0.0, TAU, 20, _edge, 2.0 * _s, true)
			var ringed: int = rank if flash_refund else rank - 1  # the pip just emptied sits at index `rank`; the one just filled at `rank - 1`
			if flash > 0.0 and i == ringed:
				var grow: float = 6.0 * _s if flash_still else ((flash if flash_refund else 1.0 - flash) * 9.0 * _s + 2.0 * _s)
				draw_arc(c, r + grow, 0.0, TAU, 24, Color(flash_color.r, flash_color.g, flash_color.b, 0.9 if flash_still else flash), 3.0 * _s, true)


# ---- inspecting and focus ----

func _on_node_focus(node_id: String) -> void:
	_focus_id = node_id
	_inspect(node_id)


## Fills the side panel for a node id ("" = the idle hint).
func _inspect(node_id: String) -> void:
	if _detail_name == null:
		return
	if _tab == BENEFITS_TAB:
		_inspect_benefit(node_id)
		return
	var tree: Dictionary = current_tree()
	var node: Dictionary = _node_of(tree, node_id) if node_id != "" else {}
	if node.is_empty():
		_detail_name.text = ""
		_detail_meta.text = ""
		_detail_rule.text = String(_texts.get("hint_empty", "")) if bool(tree.get("has_tree", false)) else String(_texts.get("hint_no_tree", ""))
		_detail_rule.visible = true
		_detail_status.text = ""
		return
	var lost: bool = HqView.lost_ids(tree["nodes"]).has(node_id)
	_detail_name.text = String(node["name"])
	var cost: String = "" if String(node["kind"]) == "start" else ", %d shares" % int(node["cost"])
	_detail_meta.text = "%s%s. %s" % [HqView.kind_word(node, _texts), cost, HqView.state_word(node, lost, _texts)]
	var rule: String = String(node.get("rule_text", ""))
	_detail_rule.text = rule
	_detail_rule.visible = rule != ""
	_detail_status.text = HqView.status_line(node, tree, int(_state.get("left", 0)), lost, _texts)


## F7: the tree's focus follows its layout; at its edges Up goes to the tab, Right to the side panel, and the tab's Down comes back to the start node.
func _wire_edges() -> void:
	if _tree_view == null or _tab >= _tab_buttons.size():
		return
	var side: Control = _respec_tree if _respec_tree != null and not _respec_tree.disabled else (_respec_all if _respec_all != null and not _respec_all.disabled else _back_button)
	_tree_view.set_edges({"up": _tab_buttons[_tab], "right": side})
	var start_id: String = PassiveTree.start_id({"nodes": current_tree()["nodes"]})
	if _node_buttons.has(start_id):
		_tab_buttons[_tab].focus_neighbor_bottom = _tab_buttons[_tab].get_path_to(_node_buttons[start_id] as Control)
	for button: Button in _tab_buttons:
		button.focus_neighbor_top = button.get_path_to(button)


func _focus_first() -> void:
	if _root == null:
		return
	if _tab == BENEFITS_TAB:
		var first: Button = _benefit_tab
		for id: Variant in _benefit_buttons:
			first = (_benefit_buttons[id] as Dictionary)["buy"] as Button
			break
		if first != null:
			first.grab_focus()
		return
	if _tree_view != null and not _node_buttons.is_empty():
		var tree: Dictionary = current_tree()
		var wanted: String = PassiveTree.start_id({"nodes": tree["nodes"]}) if _node_buttons.has(PassiveTree.start_id({"nodes": tree["nodes"]})) else String(_node_buttons.keys()[0])
		(_node_buttons[wanted] as Button).grab_focus()
	elif _tab < _tab_buttons.size():
		_tab_buttons[_tab].grab_focus()


## After a rebuild: the same node again, else the first node, else the tab.
func _refocus() -> void:
	if _tab == BENEFITS_TAB:
		var pair: Dictionary = _benefit_buttons.get(_focus_id, {})
		var wanted_button: Button = pair.get(_focus_part) as Button if not pair.is_empty() else null
		if wanted_button == null or wanted_button.disabled:
			wanted_button = pair.get("buy") as Button if not pair.is_empty() else null
		if wanted_button == null or wanted_button.disabled:
			wanted_button = pair.get("refund") as Button if not pair.is_empty() else null
		if wanted_button != null and not wanted_button.disabled:
			wanted_button.grab_focus()
		else:
			_focus_first()
		return
	if _focus_id != "" and _node_buttons.has(_focus_id):
		(_node_buttons[_focus_id] as Button).grab_focus()
	else:
		_focus_first()


## The bar under a tab: how much of the tree's cap is spent. A tick at the right end marks the cap; "full" doubles the outline, so a capped tree is not just a colour change.
class SpendBar extends Control:
	var fraction: float = 0.0
	var shown: bool = true
	var full: bool = false
	var fill_color: Color = Color.WHITE
	var back_color: Color = Color.BLACK
	var edge_color: Color = Color.GRAY

	func _draw() -> void:
		var area := Rect2(Vector2.ZERO, size)
		draw_rect(area, back_color)
		if shown:
			draw_rect(Rect2(Vector2.ZERO, Vector2(size.x * fraction, size.y)), fill_color)
		draw_rect(area, edge_color, false, 2.0 if full else 1.0)
		if shown:
			draw_line(Vector2(size.x - 1.0, 0.0), Vector2(size.x - 1.0, size.y), Color.WHITE, 2.0)


## The tree drawn on one Control: links first, then a focusable NodeButton per node placed from `HqView.layout`. No pan or zoom: the layout fills the area.
class TreeView extends Control:
	signal node_inspected(node_id: String)
	signal node_pressed(node_id: String)

	var buttons: Dictionary = {}  # id -> NodeButton
	var _tree: Dictionary = {}
	var _lost: Dictionary = {}
	var _cfg: Dictionary = {}
	var _s: float = 1.0
	var _fractions: Dictionary = {}
	var _centres: Dictionary = {}

	var _labels: Dictionary = {}
	var _edges: Dictionary = {}
	## {id: {left, right, up, down}} the ids focus moves to (HqView.neighbours of the placed nodes), "" = the edge.
	var reach: Dictionary = {}

	func setup(tree: Dictionary, lost: Dictionary, cfg: Dictionary, s: float, labels: Dictionary = {}) -> void:
		_labels = labels
		_tree = tree
		_lost = lost
		_cfg = cfg
		_s = s
		_fractions = HqView.layout(tree["nodes"])
		for node: Variant in (tree["nodes"] as Array):
			var entry: Dictionary = node
			var button := NodeButton.new()
			button.setup(entry, HqView.look(entry, lost.has(String(entry["id"]))), cfg, s, String(labels.get(String(entry["id"]), "")))
			var id: String = String(entry["id"])
			button.focus_entered.connect(func() -> void: node_inspected.emit(id))
			button.pressed.connect(func() -> void: node_pressed.emit(id))
			button.mouse_entered.connect(func() -> void:
				if not button.has_focus():
					button.grab_focus())
			add_child(button)
			buttons[String(entry["id"])] = button
		resized.connect(_place)
		_place()

	## The pixel centre of a node (local to this control), as placed by the last resize.
	func centre_of(node_id: String) -> Vector2:
		return _centres.get(node_id, Vector2.ZERO)

	func _place() -> void:
		var pad := Vector2(40.0, 34.0) * _s
		var pad_bottom: float = 52.0 * _s  # room for a small node's two caption lines under the last lane
		var pad_right: float = 195.0 * _s  # a keystone's name and cost are drawn to the right of it, past the last column
		var area := Rect2(pad, (size - pad - Vector2(pad_right, pad_bottom)).max(Vector2.ONE))
		_centres.clear()
		for id: Variant in _fractions:
			var frac: Vector2 = _fractions[id]
			var centre: Vector2 = area.position + area.size * frac
			_centres[String(id)] = centre
			var button: NodeButton = buttons[String(id)]
			button.position = centre - button.size * 0.5
		_wire()
		queue_redraw()

	## What Up and Right do at the tree's own edge: {"up": Control, "right": Control}.
	func set_edges(edges: Dictionary) -> void:
		_edges = edges
		_wire()

	func _wire() -> void:
		if not is_inside_tree() or _centres.is_empty():
			return
		var links: Dictionary = {}
		for node: Variant in (_tree["nodes"] as Array):
			links[String((node as Dictionary)["id"])] = (node as Dictionary)["links"]
		reach = HqView.neighbours(_centres, links)
		for id: Variant in reach:
			var button: NodeButton = buttons[String(id)]
			var ways: Dictionary = reach[id]
			var sides: Dictionary = {"left": "focus_neighbor_left", "right": "focus_neighbor_right", "up": "focus_neighbor_top", "down": "focus_neighbor_bottom"}
			for way: String in sides:
				var target: Control = buttons[String(ways[way])] if String(ways[way]) != "" else null
				if target == null and _edges.has(way) and _edges[way] != null and ((way == "up" and _is_top(String(id), ways)) or (way == "right" and _is_right(String(id), ways))):
					target = _edges[way]
				button.set(sides[way], button.get_path_to(target if target != null else button))

	## Up leaves the tree only from a node with nothing above it, Right only from one with nothing to its right.
	func _is_top(_id: String, ways: Dictionary) -> bool:
		return String(ways["up"]) == ""

	func _is_right(_id: String, ways: Dictionary) -> bool:
		return String(ways["right"]) == ""

	func _draw() -> void:
		var drawn: Dictionary = {}
		var by_id: Dictionary = {}
		for node: Variant in (_tree["nodes"] as Array):
			by_id[String((node as Dictionary)["id"])] = node
		for node: Variant in (_tree["nodes"] as Array):
			var a: Dictionary = node
			for link: Variant in (a["links"] as Array):
				var b_id: String = String(link)
				var pair: Array = [String(a["id"]), b_id]
				pair.sort()
				var key: String = "|".join(PackedStringArray(pair))
				if not by_id.has(b_id) or drawn.has(key) or not _centres.has(b_id):
					continue
				drawn[key] = true
				var b: Dictionary = by_id[b_id]
				var both: bool = String(a["state"]) == "owned" and String(b["state"]) == "owned"
				var one: bool = String(a["state"]) == "owned" or String(b["state"]) == "owned"
				var lost_link: bool = _lost.has(String(a["id"])) or _lost.has(b_id)
				var colour: Color = Color.html(String(_cfg["option_accent_color"])) if both else (Color.html(String(_cfg["option_focus_color"])) if one else Color.html(String(_cfg["option_card_border_color"])))
				var width: float = (4.0 if both else (2.0 if one else 1.5)) * _s
				if lost_link:
					colour = Color.html("#4a3f47")
					width = 1.0 * _s
				draw_line(_centres[String(a["id"])], _centres[b_id], colour, width, true)


## One node: a shape by kind, filled by state, with a glyph, the cost under it when it isn't owned, and a focus ring.
class NodeButton extends Button:
	var node_id: String = ""
	var node_kind: String = ""
	var node_name: String = ""
	var look: Dictionary = {}
	var _cfg: Dictionary = {}
	var _s: float = 1.0
	var _radius: float = 11.0
	var stat_label: String = ""  # a small node's short stat ("+4% dmg"), drawn under its cost
	var flash: float = 0.0:  # 1 to 0: the pulse after a buy or a refund
		set(value):
			flash = value
			queue_redraw()
	var flash_refund: bool = false
	var flash_still: bool = false
	var flash_color: Color = Color.WHITE

	## A ring around the node that grows out (buy) or shrinks in (refund) and fades. Still: a fixed ring, shown briefly (reduced motion). Hold: frozen mid-frame (captures).
	func start_flash(refund: bool, tone: Color, still: bool, hold: bool) -> void:
		flash_refund = refund
		flash_color = tone
		flash_still = still
		if hold:
			flash = 0.6
			return
		flash = 1.0
		var tween: Tween = create_tween()
		if still:
			tween.tween_interval(0.25)
			tween.tween_property(self, "flash", 0.0, 0.01)
		else:
			tween.tween_property(self, "flash", 0.0, 0.35).set_ease(Tween.EASE_OUT)

	func setup(node: Dictionary, shown: Dictionary, cfg: Dictionary, s: float, label: String = "") -> void:
		stat_label = label
		node_id = String(node["id"])
		node_kind = String(node["kind"])
		node_name = String(node["name"])
		look = shown
		_cfg = cfg
		_s = s
		_radius = float(shown["radius"]) * s
		focus_mode = Control.FOCUS_ALL
		flat = true
		text = ""
		var empty := StyleBoxEmpty.new()
		for slot_name: String in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
			add_theme_stylebox_override(slot_name, empty)
		custom_minimum_size = Vector2.ONE * (_radius * 2.0 + 10.0 * s)
		size = custom_minimum_size
		focus_entered.connect(queue_redraw)
		focus_exited.connect(queue_redraw)

	func _col(key: String) -> Color:
		return Color.html(String(_cfg[key]))

	func _draw() -> void:
		var c: Vector2 = size * 0.5
		var pts: PackedVector2Array = RunIcons.polygon(String(look["shape"]), _radius)
		var moved := PackedVector2Array()
		for p: Vector2 in pts:
			moved.append(p + c)
		var fill: String = String(look["fill"])
		var back: Color = _col("option_accent_color")
		var edge: Color = Color.html("#0d080b")
		var edge_w: float = 2.0 * _s
		var glyph_col: Color = Color.html("#0d080b")
		match fill:
			HqView.FILL_RING:
				back = _col("option_card_color")
				edge = _col("option_focus_color")
				edge_w = 3.5 * _s
				glyph_col = _col("option_focus_color")
			HqView.FILL_DIM:
				back = Color.html("#18121a")
				edge = Color.html("#6b5a66")
				edge_w = 1.5 * _s
				glyph_col = Color.html("#8d8089")
			HqView.FILL_LOST:
				back = Color.html("#120d13")
				edge = Color.html("#4a3f47")
				edge_w = 1.0 * _s
				glyph_col = Color.html("#c9707f")
		if has_focus():
			var ring := PackedVector2Array()
			for p: Vector2 in RunIcons.polygon(String(look["shape"]), _radius + 6.0 * _s):
				ring.append(p + c)
			ring.append(ring[0])
			draw_polyline(ring, Color.WHITE, 3.0 * _s, true)
		if flash > 0.0:
			var grow: float = 8.0 * _s if flash_still else ((flash if flash_refund else 1.0 - flash) * 18.0 * _s + 3.0 * _s)
			var halo := PackedVector2Array()
			for p: Vector2 in RunIcons.polygon(String(look["shape"]), _radius + grow):
				halo.append(p + c)
			var fade := Color(flash_color.r, flash_color.g, flash_color.b, 0.9 if flash_still else flash)
			draw_colored_polygon(halo, Color(fade.r, fade.g, fade.b, fade.a * 0.3))
			halo.append(halo[0])
			draw_polyline(halo, fade, 4.0 * _s, true)
		draw_colored_polygon(moved, back)
		var outline: PackedVector2Array = moved.duplicate()
		outline.append(moved[0])
		draw_polyline(outline, edge, edge_w, true)
		_draw_glyph(String(look["glyph"]), c, _radius * 0.5, glyph_col)
		var cost: int = int(look["cost_label"])
		var named: bool = String(node_kind) in ["notable", "keystone"]
		if cost > 0 or named:
			var font: Font = ThemeDB.fallback_font
			var px: int = roundi(12.0 * _s)
			var tone: Color = Color.WHITE if fill == HqView.FILL_RING else (Color.html("#a89ca4") if fill == HqView.FILL_DIM else Color.html("#6b5a66"))
			var caption: String = str(cost) if cost > 0 else ""
			if node_kind == "keystone":
				# META5b: a keystone's name and cost sit to the RIGHT of its own hexagon (two keystones stand close in a column, so a caption above or below ran into the next one).
				var left_x: float = c.x + _radius + 7.0 * _s
				draw_string(font, Vector2(left_x, c.y - 1.0 * _s), node_name, HORIZONTAL_ALIGNMENT_LEFT, -1.0, px, tone)
				if cost > 0:
					draw_string(font, Vector2(left_x, c.y + 13.0 * _s), str(cost), HORIZONTAL_ALIGNMENT_LEFT, -1.0, px, tone)
			else:
				if named:
					caption = ("%d  %s" % [cost, node_name]) if cost > 0 else node_name
				draw_string(font, Vector2(-50.0 * _s, c.y + _radius + 14.0 * _s), caption, HORIZONTAL_ALIGNMENT_CENTER, size.x + 100.0 * _s, px, tone)
		if stat_label != "":
			var font2: Font = ThemeDB.fallback_font
			var px2: int = roundi(12.0 * _s)
			var line: float = c.y + _radius + (28.0 if cost > 0 else 14.0) * _s
			var tone2: Color = Color.WHITE if fill == HqView.FILL_RING else (Color.html("#c9bcc6") if fill == HqView.FILL_SOLID else Color.html("#8d8089"))
			var wide: float = font2.get_string_size(stat_label, HORIZONTAL_ALIGNMENT_LEFT, -1, px2).x
			draw_rect(Rect2(c.x - wide * 0.5 - 2.0 * _s, line - float(px2) + 1.0 * _s, wide + 4.0 * _s, float(px2) + 3.0 * _s), Color(0.102, 0.071, 0.094, 0.9))  # a plate, so a link running behind never cuts the words
			draw_string(font2, Vector2(-50.0 * _s, line), stat_label, HORIZONTAL_ALIGNMENT_CENTER, size.x + 100.0 * _s, px2, tone2)

	func _draw_glyph(glyph: String, c: Vector2, g: float, colour: Color) -> void:
		var w: float = maxf(2.2 * _s, g * 0.28)
		match glyph:
			HqView.GLYPH_CHECK:
				draw_polyline(PackedVector2Array([c + Vector2(-g, g * 0.1), c + Vector2(-g * 0.3, g * 0.8), c + Vector2(g, -g * 0.7)]), colour, w, true)
			HqView.GLYPH_PLUS:
				draw_line(c + Vector2(-g, 0.0), c + Vector2(g, 0.0), colour, w)
				draw_line(c + Vector2(0.0, -g), c + Vector2(0.0, g), colour, w)
			HqView.GLYPH_LOCK:
				draw_rect(Rect2(c + Vector2(-g * 0.8, -g * 0.1), Vector2(g * 1.6, g * 1.1)), colour)
				draw_arc(c + Vector2(0.0, -g * 0.1), g * 0.5, PI, TAU, 10, colour, w * 0.8, true)
			HqView.GLYPH_CROSS:
				draw_line(c + Vector2(-g, -g), c + Vector2(g, g), colour, w)
				draw_line(c + Vector2(-g, g), c + Vector2(g, -g), colour, w)
