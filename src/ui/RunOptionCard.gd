class_name RunOptionCard
extends Button
## One option of a RunChoices model drawn as a card (Milestone 3b UX). Generic: it reads the option dict
## (see RunChoices) and never a card id. Five looks share one class so the highlight, disabled and reason
## rules are the same everywhere:
##   CARD    a reward card: number key, name, slot chip, effect line, flavor, "You own N", enter hint
##   REJECT  the reject tile: a different shape (narrow, dark, rose border, circle-slash glyph), cost and pips
##   ACTION  a rest-room choice (heal / remove a card) or any text option: title, detail, glyph
##   CELL    a compact removal-list cell: name and copy count, effect line, the deck-rule reason when greyed
##   BACK    a small footer button
##   RELIC   (BD2) a relic offer: square corners, a filled "Relic" band with a hexagon, the pool colour as the frame and an inner
##           line, so it cannot be mistaken for a card (rounded, one thick frame, a slot key chip)
##   RELIC_CELL  a compact relic for the give-one-up list: name, pool and tier, rule text
##   SKIP_FREE   the relic offer's Skip: no reject pips, a "Free" tag and an arrow, so it never reads as a cost
##   SHOP    (MAP2) a merchant tile: a band (relic: hexagon, tier, "Only sold here"; card: its slot key and slot), the name with a gold
##           price tag, the rule or effect line, and in words why it cannot be bought ("Need $15 more", "Sold"). Relics keep the square
##           double frame and cards the family frame, so a shop tile still tells its kind without colour.
##   SUBCLASS (SC1c) a subclass pick panel: a side badge (Class filled, Element outlined), the name, the concept, the passive's rule and a peek at three of its cards.
## The button's own text stays empty: children draw the content (mouse ignored) and `_get_minimum_size` takes
## the height from them. The highlight is one state: keyboard focus, and hover moves focus here too.
## Not colour alone: the focus is a thick outline plus an "Enter to ..." line, disabled cards say why in words.

const RARITY_RARE: String = "rare"
const RARITY_LEGENDARY: String = "legendary"

enum Look { CARD, REJECT, ACTION, CELL, BACK, RELIC, RELIC_CELL, SKIP_FREE, SHOP, SUBCLASS }

var option: Dictionary = {}
var look: Look = Look.CARD
var reason_label: Label = null
var title_label: Label = null
var hint_label: Label = null
var detail_label: Label = null
var flavor_label: Label = null
var owned_label: Label = null
## SC3e: the "Stolen from <class>" tag on a reward card from another class's pool; null otherwise.
var stolen_tag: PanelContainer = null
var slot_chip: PanelContainer = null
var slot_now_label: Label = null
## BD1: tag chips (keywords first). CARD shows all of them; CELL (removal grid) shows keyword chips only, so a Keystone is
## recognised before it is thrown away. The keyword rules are in the tooltip (`keyword_rules_text`).
var chip_row: ChipRow = null
## The condition lines of the effect text ("If the target has Burn: ..."), apart from the plain effects.
var condition_label: Label = null
var number_badge: PanelContainer = null
## BD2 relic looks: the filled "Relic" band, the cap warning line, and the free-tag pill of the skip tile.
var relic_band: PanelContainer = null
var cap_note_label: Label = null
## MAP3b: a boss relic's cost line ("Cost: Move speed -10%."), null on any other tile.
var cost_label: Label = null
## BD1 carry-over: the note on a Movement-conditional card that the dodge does not count (D39 = A).
var dodge_note_label: Label = null
var free_tag: PanelContainer = null
## MAP4 ux: an event choice's coloured outcome lines (null on any other tile).
var event_block: VBoxContainer = null
## MAP4 ux: the "Curse" band across the top of a curse card's tile or list cell (null on any other tile).
var curse_band: PanelContainer = null
## MAP4 ux: the "Cost - Give up N relics" line of a sacrifice relic's tile (null on any other tile).
var sacrifice_label: Label = null
## MAP4 ux: the "Picked" word of a relic cell that is toggled on in a multi-give-up step (null otherwise).
var picked_label: Label = null
## MAP2 shop tile parts (null on any other look): the price (or Sold / Free) tag, the band with the kind, and the "Only sold here" tag.
var price_tag: PanelContainer = null
var shop_band: Control = null
var shop_only_tag: PanelContainer = null
## MAP3b: the "Rare" / "Legendary" pill (a mark and the word) on a card tile; null for a common card and any non-card look.
var rarity_tag: PanelContainer = null
## 3d D: the "On your plan" pill (a check mark and the words) on a card tile or shop card whose option has `on_plan`; null otherwise.
var plan_tag: PanelContainer = null

var _inner: VBoxContainer = null
var _width: float = 0.0
var _pad: float = 0.0
var _cfg: Dictionary = {}
var _scale: float = 1.0
var _pips: Control = null
var _rejects_remaining: int = 0
var _rejects_max: int = 0


## 1-based position of a slot type in the HUD order (used to order columns); 0 when unknown. NOT the key the
## player presses: that is InputLabels.slot_key().
static func slot_key_for(slot_type: String) -> int:
	return CardSlotController.SLOT_TYPE_ORDER.find(slot_type) + 1


## "You own 2" when the player already holds copies of the offered card, else "".
static func owned_text(count: int, format: String) -> String:
	return format % count if count > 0 else ""


## MAP3b: the rarity a card tile shows: the option's own `rarity` (every card option carries one), else the card's data. "common" for anything else.
static func rarity_of_option(opt: Dictionary) -> String:
	var own: String = String(opt.get("rarity", ""))
	if CardSchema.RARITIES.has(own):
		return own
	var card_id: String = String(opt.get("card_id", ""))
	return CardSchema.rarity_of(CardDatabase.get_card(card_id)) if card_id != "" else CardSchema.RARITY_COMMON


## Splits a boss relic's rule text into its upside and its cost: `cost_text` when the relic data gives one (then the rule text is the upside), else the
## last sentence (BUILD_DEPTH 12.5 writes every boss relic upside first, cost last). A text of one sentence has no cost line: {upside: all, cost: ""}.
static func split_upside_cost(rule_text: String, cost_text: String = "") -> Dictionary:
	if cost_text != "":
		return {"upside": rule_text, "cost": cost_text}
	var cut: int = rule_text.rfind(". ")
	if cut < 0:
		return {"upside": rule_text, "cost": ""}
	return {"upside": rule_text.substr(0, cut + 1), "cost": rule_text.substr(cut + 2).strip_edges()}


## MAP4 ux: true when an option is a curse card: the option's own `curse` flag (RunChoices.card_option sets it), else the card's data, so a list built by any other
## path (the merchant's removal entries) still shows the band and the curse frame.
static func is_curse_option(opt: Dictionary) -> bool:
	if bool(opt.get("curse", false)):
		return true
	var card_id: String = String(opt.get("card_id", ""))
	return card_id != "" and CardSchema.is_curse(CardDatabase.get_card(card_id))


## True when this tile is a boss-tier relic (the relic display's `boss` flag).
func boss_tile() -> bool:
	return bool(option.get("boss", false)) and (look == Look.RELIC or look == Look.RELIC_CELL)


## True when a rarity gets a mark on the tile (common stays as it was).
static func rarity_marked(rarity: String) -> bool:
	return rarity == RARITY_RARE or rarity == RARITY_LEGENDARY


## Card names contain commas, so the list is joined with a slash.
const SLOT_NOW_SEPARATOR: String = " / "


## "Utility (1) now: A / B / C": the distinct cards already held in the offered card's slot (data/run.json
## ui.option.slot_now, first %s = the slot's name and live key). "" when the slot holds nothing yet or is unknown.
static func slot_now_text(slot_type: String, names: Array, format: String, max_names: int = 0, more_format: String = "+%d more") -> String:
	if slot_key_for(slot_type) <= 0 or names.is_empty():
		return ""
	var joined: PackedStringArray = PackedStringArray()
	for entry: Variant in names:
		joined.append(String(entry))
	# BD3a: the list is capped (data/run.json ui.option.slot_now_max), so a pool that grows never grows the card; the rest read "+N more".
	var listed: String = SLOT_NOW_SEPARATOR.join(joined)
	if max_names > 0 and joined.size() > max_names:
		listed = SLOT_NOW_SEPARATOR.join(joined.slice(0, max_names)) + " " + more_format % (joined.size() - max_names)
	# One %s: the chip above the line already names the slot and its key, so the line only lists the cards.
	if format.count("%s") < 2:
		return format % listed
	return format % [InputLabels.slot_label(slot_type), listed]


## Builds the card. `extra`: index (0-based, -1 = no number), owned (int), rejects_remaining, rejects_max, texts (run.json ui.option).
func setup(opt: Dictionary, the_look: Look, width: float, cfg: Dictionary, s: float, extra: Dictionary) -> void:
	option = opt
	look = the_look
	_cfg = cfg
	_scale = s
	_pad = float(cfg["option_pad"]) * s * (0.7 if (the_look == Look.CELL or the_look == Look.SHOP) else 1.0)
	_width = width * s
	_rejects_remaining = int(extra.get("rejects_remaining", 0))
	_rejects_max = int(extra.get("rejects_max", 0))
	var texts: Dictionary = extra.get("texts", {})
	var relic_texts: Dictionary = extra.get("relic_texts", {})
	var enabled: bool = bool(opt.get("enabled", true))
	disabled = not enabled
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_STOP
	text = ""
	clip_text = false
	_apply_styles(enabled)
	_inner = VBoxContainer.new()
	_inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_inner.add_theme_constant_override("separation", roundi(4.0 * s))
	add_child(_inner)
	_inner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_inner.offset_left = _pad
	_inner.offset_top = _pad
	_inner.offset_right = -_pad
	_inner.offset_bottom = -_pad
	var inner_width: float = _width - 2.0 * _pad
	var index: int = int(extra.get("index", -1))
	var title_color: Color = _text_color(enabled, Color.html("#ffffff"))
	var body_color: Color = _text_color(enabled, Color.html(String(cfg["prompt_text_color"])))
	var title_size: int = roundi(float(cfg["option_title_font_size"]) * s)
	var body_size: int = roundi(float(cfg["option_body_font_size"]) * s)
	var small_size: int = roundi(float(cfg["option_small_font_size"]) * s)

	if look == Look.SHOP:
		_build_shop(opt, extra, enabled, inner_width, [title_size, body_size, small_size])
		_connect_signals()
		return

	if look == Look.SUBCLASS:
		_build_subclass(opt, extra, enabled, inner_width, [title_size, body_size, small_size])
		_connect_signals()
		return

	if look == Look.RELIC:
		relic_band = _relic_band(opt, relic_texts, small_size)
		_inner.add_child(relic_band)
	if look == Look.CARD or look == Look.CELL:
		# MAP3b: a rare or legendary card wears a band across its top (a common card has none).
		rarity_tag = _rarity_tag(opt, texts, small_size, enabled, true)
		if rarity_tag != null:
			_inner.add_child(rarity_tag)
		if is_curse_option(opt):
			curse_band = _curse_band(String(texts.get("curse_tag", "")), small_size, enabled)  # MAP4 ux: a curse says so in a band across its top
			_inner.add_child(curse_band)
		if look == Look.CARD:
			plan_tag = _plan_tag(opt, texts, small_size, enabled)
			if plan_tag != null:
				_inner.add_child(plan_tag)
			stolen_tag = _stolen_tag(opt, texts, small_size, enabled)
			if stolen_tag != null:
				_inner.add_child(stolen_tag)

	# Head row: number key (when numbered), name, copy count.
	var head := HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_theme_constant_override("separation", roundi(8.0 * s))
	_inner.add_child(head)
	var glyph_room: float = 0.0
	if look == Look.ACTION or look == Look.REJECT or look == Look.SKIP_FREE or look == Look.RELIC_CELL:
		glyph_room = float(cfg["option_title_font_size"]) * 1.4 * s
	if index >= 0 and look != Look.BACK:  # callers pass -1 now; kept for a screen that wants a numbered list again
		number_badge = _badge(str(index + 1), small_size, enabled)
		head.add_child(number_badge)
	title_label = _label(String(opt.get("label", "")), title_size if look != Look.BACK else body_size, title_color, true)
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_label.custom_minimum_size.x = inner_width - glyph_room - (float(small_size) * 2.2 if number_badge != null else 0.0) - (float(body_size) * 2.5 if look == Look.CELL else 0.0)
	if look == Look.CELL or look == Look.RELIC_CELL:
		title_label.add_theme_font_size_override("font_size", body_size)
	if look == Look.BACK:
		title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if look == Look.REJECT:
		# The reject title is one line: it shrinks to fit (down to the small size) instead of wrapping into the glyph.
		title_label.autowrap_mode = TextServer.AUTOWRAP_OFF
		var fit: Dictionary = TextFit.fit(title_label.text, title_label.get_theme_font("font"), title_label.custom_minimum_size.x, 1, title_size, small_size)
		title_label.text = String(fit["text"])
		title_label.add_theme_font_size_override("font_size", int(fit["font_size"]))
		title_label.clip_text = true
	head.add_child(title_label)
	if look == Look.CELL and int(opt.get("count", 0)) > 1:
		var copies := _label(String(texts.get("copies", "x%d")) % int(opt["count"]), body_size, _text_color(enabled, Color.html(String(cfg["option_accent_color"]))), false)
		head.add_child(copies)

	if look == Look.CARD:
		slot_chip = _slot_chip(opt, texts, small_size, enabled, body_color)
		if slot_chip != null:
			_inner.add_child(slot_chip)
	if look == Look.CARD or look == Look.CELL:
		chip_row = _chip_row(String(opt.get("card_id", "")), inner_width, enabled, small_size)
		if chip_row != null:
			_inner.add_child(chip_row)
	if look == Look.RELIC or look == Look.RELIC_CELL:
		_inner.add_child(_relic_pool_row(opt, relic_texts, small_size, body_color))
		if look == Look.RELIC_CELL and bool(opt.get("selected", false)):
			# MAP4 ux: a picked relic says so in words and a check mark (the green frame is the third cue), so the toggle is never colour alone.
			picked_label = _label(String(relic_texts.get("picked_tag", "")), small_size, Color.html(String(_cfg["option_accent_color"])), false)
			_inner.add_child(picked_label)
		if look == Look.RELIC:
			var keyword_chips: ChipRow = _relic_chips(opt, inner_width, small_size)
			if keyword_chips != null:
				chip_row = keyword_chips
				_inner.add_child(chip_row)
	var detail: String = keep_units(String(opt.get("detail", "")))
	if detail == "" and is_curse_option(opt):
		detail = String(texts.get("curse_no_effect", ""))  # a curse with no effect line must not look empty
	var event_lines: Array = opt.get("line_parts", []) if (look == Look.ACTION and String(opt.get("kind", "")) == "event_choice") else []
	var cost_line: String = ""
	if look == Look.RELIC and boss_tile():
		# MAP3b: a boss relic is a strong upside with a real cost. The cost gets its own line under a word, so both are read before the pick.
		var parts: Dictionary = split_upside_cost(String(opt.get("detail", "")), String(opt.get("cost_text", "")))
		detail = keep_units(String(parts["upside"]))
		cost_line = keep_units(String(parts["cost"]))
	var cell_blocked: bool = look == Look.CELL and not enabled and String(opt.get("reason", "")) != ""
	tooltip_text = String(opt.get("reason", ""))
	if look == Look.CELL:
		tooltip_text = detail if enabled else "%s
%s" % [detail, String(opt.get("reason", ""))]
	var rules: String = keyword_rules_text(String(opt.get("card_id", "")))
	if look == Look.RELIC_CELL:
		tooltip_text = detail + "\n" + String(opt.get("flavor", ""))
	if not event_lines.is_empty():
		# MAP4 ux: an event choice colours each line by what it does (cost, gain, risk) and puts a glyph in front, so colour is never the only cue.
		event_block = _event_block(event_lines, extra.get("event_texts", {}), inner_width, body_size, small_size, enabled)
		_inner.add_child(event_block)
	elif detail != "" and look != Look.BACK and not cell_blocked:  # a greyed list cell gives the room to its reason
		# BD1: CardSummary puts each condition on its own line after the plain effects; those lines wear the accent colour.
		var detail_lines: PackedStringArray = detail.split("
") if look in [Look.CARD, Look.CELL] else PackedStringArray([detail])
		detail_label = _label(detail_lines[0], small_size if (look == Look.CELL or look == Look.RELIC_CELL) else body_size, body_color, true)
		detail_label.custom_minimum_size.x = inner_width
		_inner.add_child(detail_label)
		if detail_lines.size() > 1:
			condition_label = _label("
".join(detail_lines.slice(1)), small_size if (look == Look.CELL or look == Look.RELIC_CELL) else body_size, _text_color(enabled, Color.html(String(cfg["option_accent_color"]))), true)
			condition_label.custom_minimum_size.x = inner_width
			_inner.add_child(condition_label)
	if cost_line != "":
		cost_label = _label(String(relic_texts.get("cost_format", "%s")) % cost_line, body_size, Color.html(String(cfg["option_warn_color"])) if enabled else _text_color(false, Color.WHITE), true)
		cost_label.custom_minimum_size.x = inner_width
		_inner.add_child(cost_label)
	if look == Look.RELIC and sacrifice_cost_of(opt) > 0:
		_inner.add_child(_sacrifice_line(sacrifice_cost_of(opt), relic_texts, body_size, inner_width, enabled))
	if look == Look.SKIP_FREE:
		free_tag = _free_tag(String(relic_texts.get("free_tag", "")), small_size)
		_inner.add_child(free_tag)
	if look == Look.REJECT:
		_pips = Control.new()
		_pips.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_pips.custom_minimum_size = Vector2(inner_width, 14.0 * s)
		_pips.draw.connect(_draw_pips)
		_inner.add_child(_pips)
	if look == Look.CARD:
		var now_text: String = slot_now_text(String(opt.get("slot_type", "")), opt.get("slot_contents", []), String(texts.get("slot_now", "%s now: %s")), int(texts.get("slot_now_max", 0)), String(texts.get("slot_now_more", "+%d more")))
		if now_text != "":
			slot_now_label = _label(now_text, small_size, body_color, true)
			slot_now_label.custom_minimum_size.x = inner_width
			_inner.add_child(slot_now_label)
	if rules != "":  # The rule of each keyword is in the tooltip: a line per keyword made the reward cards too tall to fit at 1024x600.
		tooltip_text += ("
" if tooltip_text != "" else "") + rules
	var flavor: String = String(opt.get("flavor", ""))
	if flavor != "" and (look == Look.CARD or look == Look.RELIC):
		flavor_label = _label(flavor, small_size, _text_color(enabled, Color.html(String(cfg["option_flavor_color"]))), true)
		flavor_label.custom_minimum_size.x = inner_width
		_inner.add_child(flavor_label)
	if look == Look.RELIC and bool(opt.get("needs_swap", false)) and String(relic_texts.get("cap_note", "")) != "" and (enabled or String(opt.get("reason", "")) == ""):  # a greyed tile gives its reason instead (the note would contradict it)
		cap_note_label = _label(String(relic_texts["cap_note"]), small_size, Color.html(String(cfg["option_warn_color"])), true)
		cap_note_label.custom_minimum_size.x = inner_width
		_inner.add_child(cap_note_label)
	if look == Look.CARD and ConditionCue.needs_dodge_note(CardDatabase.get_card(String(opt.get("card_id", ""))), texts.get("dodge_slots", []), PlayerConfig.dodge_counts_as_movement_cast()) and String(texts.get("dodge_hint", "")) != "":
		dodge_note_label = _label(String(texts["dodge_hint"]), small_size, _text_color(enabled, Color.html(String(cfg["option_flavor_color"]))), true)
		dodge_note_label.custom_minimum_size.x = inner_width
		_inner.add_child(dodge_note_label)
	if look == Look.CARD and int(extra.get("owned", 0)) > 0:
		owned_label = _label(owned_text(int(extra["owned"]), String(texts.get("owned", "You own %d"))), small_size, _text_color(enabled, Color.html(String(cfg["option_accent_color"]))), false)
		_inner.add_child(owned_label)
	var reason: String = String(opt.get("reason", ""))
	if not enabled and reason != "":
		reason_label = _label(String(texts.get("unavailable", "Unavailable: %s")) % reason, small_size, Color.html(String(cfg["option_warn_color"])), true)
		reason_label.custom_minimum_size.x = inner_width
		_inner.add_child(reason_label)
	if enabled and look in [Look.CARD, Look.ACTION, Look.REJECT, Look.RELIC, Look.RELIC_CELL, Look.SKIP_FREE]:
		var key: String = "pick_hint" if (look == Look.CARD) else ("remove_hint" if String(opt.get("kind", "")) == "remove" else "act_hint")
		var hint_text: String = String(texts.get(key, "Enter"))
		if look == Look.RELIC:
			hint_text = String(relic_texts.get("pick_hint", hint_text))
		elif look == Look.RELIC_CELL:
			hint_text = String(relic_texts.get("giveup_hint", hint_text))
			if opt.has("selected"):  # a multi-give-up step toggles picks, nothing is given up until the confirm
				hint_text = String(relic_texts.get("unpick_hint" if bool(opt["selected"]) else "pick_one_hint", hint_text))
		elif look == Look.SKIP_FREE:
			hint_text = String(relic_texts.get("skip_hint", hint_text))
		hint_label = _label(hint_text, small_size, Color.html(String(cfg["option_focus_color"])), false)
		hint_label.modulate.a = 0.0
		_inner.add_child(hint_label)
	_connect_signals()


# --- SC1c: the subclass pick panel ----------------------------------------------------------------------------

## Subclass panel parts (null on any other tile).
var side_tag: PanelContainer = null
var concept_label: Label = null
var peek_rows: Array[Control] = []


func _build_subclass(opt: Dictionary, extra: Dictionary, enabled: bool, inner_width: float, sizes: Array) -> void:
	var texts: Dictionary = extra.get("subclass_texts", {})
	var title_size: int = int(sizes[0])
	var body_size: int = int(sizes[1])
	var small_size: int = int(sizes[2])
	var body_color: Color = _text_color(enabled, Color.html(String(_cfg["prompt_text_color"])))
	var title_color: Color = Color.html(String(_cfg["prompt_title_color"]))
	# SC2d2: a wide panel (a lone pick) is two columns, the passive on the left and the card peek on the right, so it is half as tall and the screen does not
	# have to shrink it. A narrow one (2 to 4 panels) stays a single column.
	var two_columns: bool = is_two_column(inner_width / maxf(_scale, 0.01), _cfg)
	var gap: float = 14.0 * _scale
	var left_width: float = inner_width
	var right_width: float = inner_width
	var left: VBoxContainer = _inner
	var right: VBoxContainer = _inner
	if two_columns:
		left_width = (inner_width - gap) * 0.5
		right_width = left_width
		var columns := HBoxContainer.new()
		columns.mouse_filter = Control.MOUSE_FILTER_IGNORE
		columns.add_theme_constant_override("separation", roundi(gap))
		_inner.add_child(columns)
		left = _column_box(left_width, 4.0 * _scale)
		right = _column_box(right_width, 4.0 * _scale)
		columns.add_child(left)
		columns.add_child(right)
	var side_name: String = String(opt.get("side_name", ""))
	side_tag = _badge(side_name, small_size, enabled) if String(opt.get("side", "")) == "class" else _outlined_tag(side_name, small_size, enabled)
	side_tag.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	left.add_child(side_tag)
	title_label = _label(String(opt.get("name", opt.get("label", ""))), title_size, _text_color(enabled, Color.html("#ffffff")), true)
	title_label.custom_minimum_size.x = left_width
	left.add_child(title_label)
	var concept: String = String(opt.get("concept", ""))
	if concept != "":
		concept_label = _label(concept, small_size, _text_color(enabled, Color.html(String(_cfg["option_flavor_color"]))), true)
		concept_label.custom_minimum_size.x = left_width
		left.add_child(concept_label)
	var passive_head: Label = _label(String(texts.get("passive_label", "")), small_size, title_color, false)
	left.add_child(passive_head)
	detail_label = _label(keep_units(String(opt.get("detail", ""))), body_size, body_color, true)
	detail_label.custom_minimum_size.x = left_width
	left.add_child(detail_label)
	var peek: Array = opt.get("peek", [])
	if not peek.is_empty():
		var peek_head: Label = _label(String(texts.get("peek_label", "")), small_size, title_color, true)  # SC2d: wraps (the wording is a sentence now)
		peek_head.custom_minimum_size.x = right_width
		right.add_child(peek_head)
		for entry: Variant in peek:
			var card_opt: Dictionary = entry
			var row := VBoxContainer.new()
			row.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_theme_constant_override("separation", 0)
			var head := HBoxContainer.new()
			head.mouse_filter = Control.MOUSE_FILTER_IGNORE
			head.add_theme_constant_override("separation", roundi(6.0 * _scale))
			var name_label: Label = _label(String(card_opt.get("label", "")), small_size, body_color, true)
			name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			name_label.custom_minimum_size.x = right_width * 0.5
			head.add_child(name_label)
			var slot_label: Label = _label(String(card_opt.get("slot_name", "")), small_size - 2, title_color, false)
			slot_label.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			head.add_child(slot_label)
			row.add_child(head)
			var line: Label = _label(keep_units(String(card_opt.get("detail", ""))), small_size - 1, _text_color(enabled, Color.html(String(_cfg["option_flavor_color"]))), true)
			line.custom_minimum_size.x = right_width
			row.add_child(line)
			right.add_child(row)
			peek_rows.append(row)
	if enabled:
		hint_label = _label(String(texts.get("pick_hint", "Enter")), small_size, Color.html(String(_cfg["option_focus_color"])), false)
		hint_label.modulate.a = 0.0
		left.add_child(hint_label)


## SC2d2 (pure): true when a subclass panel's inner width (at the 720p reference, before the UI scale) is wide enough for two columns
## (data run_ui.subclass_two_column_min_inner). 0 or no key means never.
static func is_two_column(inner_width_ref: float, cfg: Dictionary) -> bool:
	var min_inner: float = float(cfg.get("subclass_two_column_min_inner", 0.0))
	return min_inner > 0.0 and inner_width_ref >= min_inner


func _column_box(width: float, separation: float) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.custom_minimum_size.x = width
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", roundi(separation))
	return box


# --- MAP4 ux: the event choice's outcome lines --------------------------------------------------------------

## The colour of an outcome kind (data/ui.json run_ui `event_<kind>_color`); a kind with no colour (neutral) takes the body text colour.
static func event_kind_color(kind: String, cfg: Dictionary, body: Color) -> Color:
	var key: String = "event_%s_color" % kind
	return Color.html(String(cfg[key])) if cfg.has(key) else body


## One line of an event choice as BBCode: the glyph of its kind (data: run.json ui.event.glyphs) and then its segments, each wearing its own kind's colour
## (a `chance` line holds a gain and a cost side by side). Pure, unit-tested. `enabled` false paints the whole line in the disabled grey (the words stay).
static func event_line_bbcode(line: Dictionary, glyphs: Dictionary, cfg: Dictionary, body: Color, enabled: bool) -> String:
	var grey: String = String(cfg["option_disabled_text_color"])
	var out: String = ""
	var kind: String = String(line.get("kind", "neutral"))
	var glyph: String = String(glyphs.get(kind, ""))
	if glyph != "":
		out += "[color=%s][b]%s[/b][/color] " % [event_kind_color(kind, cfg, body).to_html(false) if enabled else grey, glyph]
	for segment: Variant in (line.get("segments", []) as Array):
		var seg: Dictionary = segment
		var color: String = event_kind_color(String(seg.get("kind", "neutral")), cfg, body).to_html(false) if enabled else grey
		out += "[color=%s]%s[/color]" % [color, String(seg.get("text", "")).replace("[", "[lb]")]
	return out


## The outcome lines of an event choice. Lines that only happen if the fight is won sit under one "If you win:" header, indented, so the condition is read once
## and clearly. `event_texts` is run.json ui.event.
func _event_block(lines: Array, event_texts: Dictionary, inner_width: float, body_size: int, small_size: int, enabled: bool) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", roundi(3.0 * _scale))
	var glyphs: Dictionary = event_texts.get("glyphs", {})
	var body: Color = Color.html(String(_cfg["prompt_text_color"]))
	var indent: float = float(body_size) * 1.1
	var conditional_open: bool = false
	for line_value: Variant in lines:
		var line: Dictionary = line_value
		var conditional: bool = bool(line.get("conditional", false))
		if conditional and not conditional_open:
			conditional_open = true
			var header: Label = _label(String(event_texts.get("after_fight_header", "")), small_size, _text_color(enabled, Color.html(String(_cfg["event_risk_color"]))), true)
			header.custom_minimum_size.x = inner_width
			box.add_child(header)
		var width: float = inner_width - (indent if conditional else 0.0)
		var rich := RichTextLabel.new()
		rich.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rich.bbcode_enabled = true
		rich.fit_content = true
		rich.scroll_active = false
		rich.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rich.add_theme_font_size_override("normal_font_size", body_size)
		rich.add_theme_font_size_override("bold_font_size", body_size)
		rich.text = event_line_bbcode(line, glyphs, _cfg, body, enabled)
		rich.custom_minimum_size.x = width
		if conditional:
			var row := HBoxContainer.new()
			row.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var gap := Control.new()
			gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
			gap.custom_minimum_size.x = indent
			row.add_child(gap)
			row.add_child(rich)
			box.add_child(row)
		else:
			box.add_child(rich)
	return box


func _connect_signals() -> void:
	_inner.minimum_size_changed.connect(_sync_min_size)  # wrapped labels settle after the first layout pass
	focus_entered.connect(_on_focus_changed.bind(true))
	focus_exited.connect(_on_focus_changed.bind(false))
	mouse_entered.connect(_on_hover)
	_sync_min_size()


# --- MAP2: the merchant tile ------------------------------------------------------------------------------

## True for the shop's relic tiles (they wear the relic frame).
func _is_shop_relic() -> bool:
	return look == Look.SHOP and String(option.get("kind", "")) == "buy_relic"


## What a shop tile says about its price, as {text, mode}: mode "price" (buyable), "short" (too expensive), "blocked" (the rule forbids it: greyed), "sold" or "free". Pure, unit-tested.
## `gold` is what the player holds; `texts` is run.json ui.merchant.
static func shop_price_state(opt: Dictionary, gold: int, texts: Dictionary) -> Dictionary:
	var price: int = int(opt.get("price", 0))
	if bool(opt.get("sold", false)):
		return {"text": String(texts.get("sold_tag", "Sold")), "mode": "sold"}
	if String(opt.get("kind", "")) == "reroll":
		return {"text": String(texts.get("free_tag", "Free")), "mode": "free" if bool(opt.get("enabled", true)) else "sold"}  # used up: the tag goes grey
	var text: String = String(texts.get("price_format", "%d")) % price
	# MAP4 ux: an event's discount made the price lower than the base price: the old one comes back as `was_text` (struck through on the tile).
	var was_text: String = String(texts.get("price_format", "%d")) % int(opt.get("base_price", price)) if int(opt.get("base_price", price)) > price else ""
	var mode: String = "price"
	match String(opt.get("reason_code", "")):
		"too_expensive":
			mode = "short"
		"none_removable", "removal_blocked":
			mode = "blocked"  # UX1e: nothing to buy here, so the price greys out (the reason line says why)
	var state: Dictionary = {"text": text, "mode": mode}
	if was_text != "":
		state["was_text"] = was_text  # only a discounted tile carries the key
	return state


## The line under a shop tile's rule that says why it cannot be bought, "" when it can. "Need 15 more gold" beats "Not enough gold"; a sold tile
## needs no line (its tag says Sold); anything else is the reason from data.
static func shop_reason_line(opt: Dictionary, gold: int, texts: Dictionary) -> String:
	if bool(opt.get("enabled", true)) or bool(opt.get("sold", false)):
		return ""
	var code: String = String(opt.get("reason_code", ""))
	if code == "too_expensive":
		return String(texts.get("need_more", "%d")) % maxi(int(opt.get("price", 0)) - gold, 1)
	return String((texts.get("tile_reasons", {}) as Dictionary).get(code, opt.get("reason", "")))  # a short form for the tile; the tooltip has the full text


func _build_shop(opt: Dictionary, extra: Dictionary, enabled: bool, inner_width: float, sizes: Array) -> void:
	var title_size: int = int(sizes[0])
	var body_size: int = int(sizes[1])
	var small_size: int = int(sizes[2])
	var texts: Dictionary = extra.get("shop_texts", {})
	var gold: int = int(extra.get("gold", 0))
	var kind: String = String(opt.get("kind", ""))
	var sold: bool = bool(opt.get("sold", false))
	var state: Dictionary = shop_price_state(opt, gold, texts)
	var body_color: Color = _text_color(enabled, Color.html(String(_cfg["prompt_text_color"])))
	var name_text: String = String(extra.get("shop_name", opt.get("label", "")))
	tooltip_text = _shop_tooltip(opt, name_text)
	var tag: PanelContainer = _price_tag(String(state["text"]), String(state["mode"]), small_size, String(state.get("was_text", "")))
	price_tag = tag
	# The kind chips: a relic's hexagon, tier and "Only sold here"; a card's slot key and slot. A service has none.
	var band := HBoxContainer.new()
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	band.add_theme_constant_override("separation", roundi(6.0 * _scale))
	if kind == "buy_relic":
		var relic_texts: Dictionary = extra.get("relic_texts", {})
		var fill := PanelContainer.new()
		fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var style := StyleBoxFlat.new()
		style.bg_color = _relic_accent() if enabled else Color.html(String(_cfg["option_disabled_text_color"]))
		style.content_margin_left = 6.0 * _scale
		style.content_margin_right = 6.0 * _scale
		style.content_margin_top = 1.0 * _scale
		style.content_margin_bottom = 1.0 * _scale
		fill.add_theme_stylebox_override("panel", style)
		var inside := HBoxContainer.new()
		inside.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inside.add_theme_constant_override("separation", roundi(5.0 * _scale))
		fill.add_child(inside)
		var dark: Color = Color.html(String(_cfg.get("relic_band_text_color", "#1a1218")))
		var hex := RunTypeIcon.new()
		hex.shape = RunIcons.SHAPE_HEX
		hex.color = dark
		hex.custom_minimum_size = Vector2.ONE * float(small_size) * 1.0
		hex.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		inside.add_child(hex)
		inside.add_child(_label(String(texts.get("relic_band", "%s, %s")) % [String(relic_texts.get("label", "Relic")), String(opt.get("tier_name", ""))], small_size, dark, false))
		shop_band = fill
		fill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		band.add_child(fill)
		if bool(extra.get("shop_only", false)):
			shop_only_tag = _outlined_tag(String(texts.get("shop_only_tag", "")), small_size, enabled)
			band.add_child(shop_only_tag)
	elif kind == "buy_card":
		var chip: Control = _slot_chip(opt, extra.get("texts", {}), small_size, enabled, body_color)
		if chip != null:
			shop_band = chip
			chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			band.add_child(chip)
		rarity_tag = _rarity_tag(opt, extra.get("texts", {}), small_size, enabled, false)
		if rarity_tag != null:
			band.add_child(rarity_tag)
		plan_tag = _plan_tag(opt, extra.get("texts", {}), small_size, enabled)
		if plan_tag != null:
			band.add_child(plan_tag)
	# One header row: the kind chips, the name (it takes what is left and wraps if it must), the price tag on the right.
	title_label = _label(name_text, roundi(float(title_size) * 0.86), _text_color(enabled, Color.html("#ffffff")), true)
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var separation: float = 6.0 * _scale
	# The chips are measured before they are in the tree and come out a fifth short, so the estimate gets that slack. It only decides whether the name
	# gets its own row; an inline name takes whatever width the row leaves (it is not given a fixed one, so the price tag can never be pushed out).
	var left_w: float = band.get_combined_minimum_size().x * 1.2 + tag.get_combined_minimum_size().x + separation * float(band.get_child_count() + 1)
	var name_px: int = roundi(float(title_size) * 0.86)
	var name_w: float = title_label.get_theme_font("font").get_string_size(name_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, name_px).x
	var room: float = inner_width - left_w
	if (kind == "buy_relic" or kind == "buy_card") and name_w + 4.0 > room:
		# A long name (with the chips and the price beside it) would wrap into three short lines: it gets a row of its own under them.
		var spacer := Control.new()
		spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		band.add_child(spacer)
		band.add_child(tag)
		_inner.add_child(band)
		title_label.size_flags_horizontal = Control.SIZE_FILL
		title_label.custom_minimum_size.x = inner_width
		_inner.add_child(title_label)
	else:
		title_label.custom_minimum_size.x = float(small_size) * 4.0
		band.add_child(title_label)
		band.add_child(tag)
		_inner.add_child(band)
	var detail: String = keep_units(String(opt.get("detail", "")))
	var reason_text: String = shop_reason_line(opt, gold, texts)
	if reason_text != "" and kind != "buy_relic" and kind != "buy_card":
		detail = ""  # a service that cannot be used says why instead of what it does: a line less in the footer (the tooltip keeps both)
	if detail != "":
		var lines: PackedStringArray = detail.split("\n")
		detail_label = _label(lines[0], body_size, body_color, true)
		detail_label.custom_minimum_size.x = inner_width
		_inner.add_child(detail_label)
		if lines.size() > 1:
			condition_label = _label("\n".join(lines.slice(1)), body_size, _text_color(enabled, Color.html(String(_cfg["option_accent_color"]))), true)
			condition_label.custom_minimum_size.x = inner_width
			_inner.add_child(condition_label)
	if kind == "buy_relic" and sacrifice_cost_of(opt) > 0:
		_inner.add_child(_sacrifice_line(sacrifice_cost_of(opt), extra.get("relic_texts", {}), small_size, inner_width, enabled))
	if reason_text == "" and enabled and bool(opt.get("needs_swap", false)):
		cap_note_label = _label(String(texts.get("swap_note", "")), small_size, Color.html(String(_cfg["option_warn_color"])), true)
		cap_note_label.custom_minimum_size.x = inner_width
		_inner.add_child(cap_note_label)
	if reason_text != "":
		reason_label = _label(reason_text, small_size, Color.html(String(_cfg["option_warn_color"])), true)
		reason_label.custom_minimum_size.x = inner_width
		_inner.add_child(reason_label)
	if sold:
		modulate.a = 0.75


## The tooltip: the name, rule, keyword rules and flavor the tile has no room for, and the reason.
func _shop_tooltip(opt: Dictionary, name_text: String) -> String:
	var parts: PackedStringArray = PackedStringArray([name_text])
	var detail: String = String(opt.get("detail", ""))
	if detail != "":
		parts.append(detail)
	var rules: String = keyword_rules_text(String(opt.get("card_id", "")))
	if rules != "":
		parts.append(rules)
	var flavor: String = String(opt.get("flavor", ""))
	if flavor != "":
		parts.append(flavor)
	var reason: String = String(opt.get("reason", ""))
	if reason != "" and not bool(opt.get("enabled", true)):
		parts.append(reason)
	return "\n".join(parts)


## A small pill: gold with the price, green "Free", a red-brown outline when it costs too much, a grey outline "Sold". The word or number is always
## there, so the colour is never the only signal.
func _price_tag(word: String, mode: String, font_px: int, was_word: String = "") -> PanelContainer:
	var pill := PanelContainer.new()
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.set_corner_radius_all(roundi(10.0 * _scale))
	style.content_margin_left = 8.0 * _scale
	style.content_margin_right = 8.0 * _scale
	style.content_margin_top = 1.0 * _scale
	style.content_margin_bottom = 1.0 * _scale
	var text_color: Color = Color.html("#1a1218")
	match mode:
		"price":
			style.bg_color = Color.html(String(_cfg.get("shop_gold_color", "#ffd23f")))
		"free":
			style.bg_color = Color.html(String(_cfg["option_accent_color"]))
		"short":
			style.bg_color = Color.html(String(_cfg["option_disabled_color"]))
			style.border_color = Color.html(String(_cfg["option_warn_color"]))
			style.set_border_width_all(maxi(roundi(2.0 * _scale), 1))
			text_color = Color.html(String(_cfg["option_warn_color"]))
		_:
			style.bg_color = Color(0.0, 0.0, 0.0, 0.0)
			style.border_color = Color.html(String(_cfg["option_disabled_text_color"]))
			style.set_border_width_all(maxi(roundi(2.0 * _scale), 1))
			text_color = Color.html(String(_cfg["option_disabled_text_color"]))
	pill.add_theme_stylebox_override("panel", style)
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", roundi(4.0 * _scale))
	pill.add_child(row)
	if mode == "price" or mode == "short":
		var coin := RunTypeIcon.new()  # a round coin, the shape the gold badge uses, so the number reads as gold
		coin.shape = RunIcons.SHAPE_CIRCLE
		coin.color = text_color if mode == "short" else Color.html("#8a5a00")
		coin.custom_minimum_size = Vector2.ONE * float(font_px) * 0.75
		coin.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(coin)
	if was_word != "" and (mode == "price" or mode == "short"):
		# MAP4 ux: a discounted price shows the old one struck through beside the new one (a line, not only a colour).
		var was_color := Color(text_color, 0.7)
		var was: Label = _label(was_word, roundi(float(font_px) * 0.85), was_color, false)
		was.draw.connect(func() -> void: was.draw_line(Vector2(0.0, was.size.y * 0.55), Vector2(was.size.x, was.size.y * 0.55), was_color, maxf(2.0 * _scale, 1.5), true))
		row.add_child(was)
	row.add_child(_label(word, font_px, text_color, false))
	return pill


## An outlined pill (no fill): the "Only sold here" tag.
func _outlined_tag(word: String, font_px: int, enabled: bool) -> PanelContainer:
	var pill := PanelContainer.new()
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	style.border_color = _relic_accent() if enabled else Color.html(String(_cfg["option_disabled_text_color"]))
	style.set_border_width_all(maxi(roundi(2.0 * _scale), 1))
	style.set_corner_radius_all(roundi(3.0 * _scale))
	style.content_margin_left = 5.0 * _scale
	style.content_margin_right = 5.0 * _scale
	style.content_margin_top = 0.0
	style.content_margin_bottom = 0.0
	pill.add_theme_stylebox_override("panel", style)
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pill.add_child(_label(word, font_px, style.border_color, false))
	return pill


## Glues a number to its unit ("3 s" -> "3<no-break space>s") so a wrapped effect line never leaves a lone "s" at the start of the
## next line. Display only: the data text, the tooltip rules and the tests keep the plain space.
static func keep_units(text: String) -> String:
	var unit := RegEx.new()
	unit.compile("(\\d) (s|m)\\b")
	return unit.sub(text, "$1\u00a0$2", true)


## Relic accent (data run_ui.relic_accent_color): the "Relic" band, the inner line and the hexagon. Not the keyword chip colour.
func _relic_accent() -> Color:
	return Color.html(String(_cfg.get("relic_accent_color", "#c9a2ff")))


## The filled "Relic" band across the top of a relic offer: a hexagon, the word, and the tier on the right (shape and word, not colour alone).
func _relic_band(opt: Dictionary, relic_texts: Dictionary, font_size: int) -> PanelContainer:
	var band := PanelContainer.new()
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = _relic_accent()
	if boss_tile():
		style.bg_color = boss_color()
	style.content_margin_left = 6.0 * _scale
	style.content_margin_right = 6.0 * _scale
	style.content_margin_top = 2.0 * _scale
	style.content_margin_bottom = 2.0 * _scale
	band.add_theme_stylebox_override("panel", style)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", roundi(6.0 * _scale))
	band.add_child(row)
	var dark: Color = Color.html(String(_cfg.get("relic_band_text_color", "#1a1218")))
	var hex := RunTypeIcon.new()
	hex.shape = RunIcons.SHAPE_STAR if boss_tile() else RunIcons.SHAPE_HEX  # the star is the boss rank's shape (the tier marker, the map)
	hex.color = dark
	hex.custom_minimum_size = Vector2.ONE * float(font_size) * 1.1
	hex.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(hex)
	var word := _label(String(relic_texts.get("label", "Relic")), font_size, dark, false)
	word.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(word)
	row.add_child(_label(String(opt.get("tier_name", "")), font_size, dark, false))
	return band


## "[swatch] Fire": the relic's pool, a colour square in the pool's frame colour plus its name.
func _relic_pool_row(opt: Dictionary, relic_texts: Dictionary, font_size: int, body_color: Color) -> Control:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", roundi(6.0 * _scale))
	var swatch := ColorRect.new()
	swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	swatch.color = PoolDatabase.frame_color_for_pool(String(opt.get("pool", "")))
	swatch.custom_minimum_size = Vector2.ONE * float(font_size) * 0.8
	swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(swatch)
	var text_value: String = String(opt.get("pool_name", ""))
	if look == Look.RELIC_CELL:
		text_value = String(relic_texts.get("cell_format", "%s, %s")) % [String(opt.get("pool_name", "")), String(opt.get("tier_name", ""))]
	row.add_child(_label(text_value, font_size, body_color, false))
	return row


## A relic's keywords as outlined chips (they are tags like Burn, never card keywords), or null.
func _relic_chips(opt: Dictionary, width: float, font_px: int) -> ChipRow:
	var tags: Array = opt.get("keywords", [])
	if tags.is_empty():
		return null
	var hud_cfg: Dictionary = UiConfig.hud()
	var row := ChipRow.new()
	row.configure(hud_cfg, font_px, roundf(float(font_px) * 1.45), 6.0 * _scale, 5.0 * _scale, width, int(hud_cfg["chip_max"]), false, 0.0, false)
	row.show_chips(tags)
	return row


## MAP3b: the rarity mark. Rare: a silver outline, "Rare" and one diamond. Legendary: a gold fill, "Legendary" and two diamonds. The word and the shapes are
## always there, so the colour is never the only signal. The diamonds, not a star: a star is the Keystone chip's. `full_width` is a band across the top of a
## card tile (its shape also differs from the keyword chips); false is a small pill for the shop's header row. null for a common card, a non-card tile or a
## rarity with no word in data.
func _rarity_tag(opt: Dictionary, texts: Dictionary, font_px: int, enabled: bool, full_width: bool) -> PanelContainer:
	if frame_card_id() == "":
		return null
	var rarity: String = rarity_of_option(opt)
	var word: String = String((texts.get("rarity_names", {}) as Dictionary).get(rarity, ""))
	if not rarity_marked(rarity) or word == "":
		return null
	var legendary: bool = rarity == RARITY_LEGENDARY
	var tint: Color = rarity_color(rarity) if enabled else Color.html(String(_cfg["option_disabled_text_color"]))
	var pill := PanelContainer.new()
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.set_corner_radius_all(0)  # square: the keyword chips are rounded
	style.content_margin_left = 6.0 * _scale
	style.content_margin_right = 6.0 * _scale
	style.content_margin_top = 1.0 * _scale
	style.content_margin_bottom = 1.0 * _scale
	var text_color: Color = tint
	if legendary:
		style.bg_color = tint
		text_color = Color.html("#1a1218")
	else:
		style.bg_color = Color(0.0, 0.0, 0.0, 0.0)
		style.border_color = tint
		style.set_border_width_all(maxi(roundi(1.5 * _scale), 1))
	pill.add_theme_stylebox_override("panel", style)
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pill.size_flags_horizontal = Control.SIZE_FILL if full_width else Control.SIZE_SHRINK_BEGIN
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", roundi(4.0 * _scale))
	pill.add_child(row)
	var word_label: Label = _label(word, font_px, text_color, false)
	word_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(word_label)
	for _i in range(2 if legendary else 1):
		var mark := RunTypeIcon.new()
		mark.shape = RunIcons.SHAPE_DIAMOND
		mark.color = text_color
		mark.custom_minimum_size = Vector2.ONE * float(font_px) * 0.8
		mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(mark)
	return pill


## MAP4 ux: how many relics taking this relic asks you to give up: the option's own `sacrifice_cost` (an offer tile), else the relic's data (a shop tile). 0 for none.
static func sacrifice_cost_of(opt: Dictionary) -> int:
	if opt.has("sacrifice_cost"):
		return int(opt["sacrifice_cost"])
	var relic_id: String = String(opt.get("relic_id", ""))
	return int(RelicDatabase.get_relic(relic_id).get("sacrifice_cost", 0)) if relic_id != "" else 0


## "Give up 2 relics" (data ui.relic.sacrifice_cost_one / sacrifice_cost_many); "" when the relic asks for nothing.
static func sacrifice_cost_text(count: int, relic_texts: Dictionary) -> String:
	if count <= 0:
		return ""
	if count == 1:
		return String(relic_texts.get("sacrifice_cost_one", ""))
	return String(relic_texts.get("sacrifice_cost_many", "")) % count


## The cost line of a sacrifice relic, drawn as a warning line with an X in front ("Cost - Give up 2 relics"), so it is read before the pick.
func _sacrifice_line(count: int, relic_texts: Dictionary, font_px: int, width: float, enabled: bool) -> Control:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", roundi(5.0 * _scale))
	var color: Color = Color.html(String(_cfg["option_warn_color"])) if enabled else _text_color(false, Color.WHITE)
	var mark := RunTypeIcon.new()
	mark.shape = RunIcons.SHAPE_X
	mark.color = color
	mark.custom_minimum_size = Vector2.ONE * float(font_px) * 1.0
	mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(mark)
	var label: Label = _label(String(relic_texts.get("cost_format", "%s")) % sacrifice_cost_text(count, relic_texts), font_px, color, true)
	label.custom_minimum_size.x = width - float(font_px) * 1.4
	row.add_child(label)
	sacrifice_label = label
	return row


## MAP4 ux: the band of a curse card: a filled bar in the curse colour with an X and the word (data run_ui.curse_color; words ui.option.curse_tag).
func _curse_band(word: String, font_px: int, enabled: bool) -> PanelContainer:
	var tint: Color = Color.html(String(_cfg.get("curse_color", "#7a2f8f"))) if enabled else Color.html(String(_cfg["option_disabled_color"]))
	var text_color: Color = Color.html("#ffffff") if enabled else Color.html(String(_cfg["option_disabled_text_color"]))
	var pill := PanelContainer.new()
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.set_corner_radius_all(0)
	style.bg_color = tint
	style.border_color = Color.html(String(_cfg.get("curse_border_color", "#f0d7ff")))
	style.set_border_width_all(maxi(roundi(1.5 * _scale), 1))
	style.content_margin_left = 6.0 * _scale
	style.content_margin_right = 6.0 * _scale
	style.content_margin_top = 1.0 * _scale
	style.content_margin_bottom = 1.0 * _scale
	pill.add_theme_stylebox_override("panel", style)
	pill.size_flags_horizontal = Control.SIZE_FILL
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", roundi(5.0 * _scale))
	pill.add_child(row)
	var mark := RunTypeIcon.new()
	mark.shape = RunIcons.SHAPE_X
	mark.color = text_color
	mark.custom_minimum_size = Vector2.ONE * float(font_px) * 0.85
	mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(mark)
	row.add_child(_label(word, font_px, text_color, false))
	return pill


## 3d D: true when a card option is on the loadout's plan and not in the deck yet (the option's `on_plan`, set by RunChoices and RunMerchant).
static func is_on_plan(opt: Dictionary) -> bool:
	return bool(opt.get("on_plan", false))


## 3d D: the "On your plan" badge: a filled pill in the accent green with a check mark and the words (data ui.option.on_plan_tag), so it is never colour alone. It is a
## solid rounded pill: the rarity band is square and outlined, the keyword chips are small and dark, so the three cannot be mixed up. null when the option is not on
## the plan, is not a card, or the words are missing from data.
func _plan_tag(opt: Dictionary, texts: Dictionary, font_px: int, enabled: bool) -> PanelContainer:
	var word: String = String(texts.get("on_plan_tag", ""))
	if not is_on_plan(opt) or word == "" or frame_card_id() == "":
		return null
	var fill: Color = Color.html(String(_cfg["option_accent_color"])) if enabled else Color.html(String(_cfg["option_disabled_text_color"]))
	var dark: Color = Color.html("#1a1218")
	var pill := PanelContainer.new()
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.set_corner_radius_all(roundi(9.0 * _scale))
	style.content_margin_left = 7.0 * _scale
	style.content_margin_right = 8.0 * _scale
	style.content_margin_top = 1.0 * _scale
	style.content_margin_bottom = 1.0 * _scale
	pill.add_theme_stylebox_override("panel", style)
	pill.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", roundi(4.0 * _scale))
	pill.add_child(row)
	var mark := RunTypeIcon.new()
	mark.shape = RunIcons.SHAPE_CHECK
	mark.color = dark
	mark.custom_minimum_size = Vector2.ONE * float(font_px) * 0.9
	mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(mark)
	row.add_child(_label(word, font_px, dark, false))
	return pill


## SC3e: what the stolen tag says for a card option, or "" when the card is not stolen. The class is the source pool's `display_name` (data).
static func stolen_text(opt: Dictionary, format: String) -> String:
	var pool: String = String(opt.get("source_pool", ""))
	if not bool(opt.get("stolen", false)) or pool == "" or format == "":
		return ""
	return format % String(PoolDatabase.get_definition(pool).get("display_name", pool))


## SC3e: a square-cornered filled tag with an arrow and the words, always on the tile (not a tooltip), so mouse and gamepad read the same thing.
func _stolen_tag(opt: Dictionary, texts: Dictionary, font_px: int, enabled: bool) -> PanelContainer:
	var word: String = stolen_text(opt, String(texts.get("stolen_tag", "")))
	if word == "":
		return null
	var fill: Color = Color.html(String(_cfg["stolen_tag_color"])) if enabled else Color.html(String(_cfg["option_disabled_text_color"]))
	var dark: Color = Color.html("#1a1218")
	var tag := PanelContainer.new()
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.content_margin_left = 7.0 * _scale
	style.content_margin_right = 8.0 * _scale
	style.content_margin_top = 1.0 * _scale
	style.content_margin_bottom = 1.0 * _scale
	tag.add_theme_stylebox_override("panel", style)
	tag.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", roundi(4.0 * _scale))
	tag.add_child(row)
	var mark := RunTypeIcon.new()
	mark.shape = RunIcons.SHAPE_ARROW
	mark.color = dark
	mark.custom_minimum_size = Vector2.ONE * float(font_px) * 0.9
	mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(mark)
	row.add_child(_label(word, font_px, dark, false))
	return tag


## The tint of a rarity mark (data run_ui.rarity_rare_color / rarity_legendary_color).
func rarity_color(rarity: String) -> Color:
	var key: String = "rarity_legendary_color" if rarity == RARITY_LEGENDARY else "rarity_rare_color"
	return Color.html(String(_cfg.get(key, "#ffc94a" if rarity == RARITY_LEGENDARY else "#9fc4e8")))


## The colour of the boss relic tier (data run_ui.relic_boss_color): its band and inner line.
func boss_color() -> Color:
	return Color.html(String(_cfg.get("relic_boss_color", "#ff7f50")))


## The "Free" pill on the skip tile.
func _free_tag(word: String, font_px: int) -> PanelContainer:
	var pill := PanelContainer.new()
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color.html(String(_cfg["option_accent_color"]))
	style.set_corner_radius_all(roundi(4.0 * _scale))
	style.content_margin_left = 7.0 * _scale
	style.content_margin_right = 7.0 * _scale
	style.content_margin_top = 1.0 * _scale
	style.content_margin_bottom = 1.0 * _scale
	pill.add_theme_stylebox_override("panel", style)
	pill.add_child(_label(word, font_px, Color.html("#1a1218"), false))
	pill.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	return pill


## "Keystone: The card a plan is built around." for each keyword the card carries (data/keywords.json), one per line; "" for none.
static func keyword_rules_text(card_id: String) -> String:
	if card_id == "":
		return ""
	var lines: PackedStringArray = PackedStringArray()
	for keyword: String in CardTags.keywords_of(CardDatabase.get_card(card_id)):
		lines.append("%s: %s" % [KeywordDatabase.display_name(keyword), KeywordDatabase.rule_text(keyword)])
	return "
".join(lines)


## The chip row of a card: all chips for a reward offer, keywords only for a removal cell. Null when there is nothing to show.
func _chip_row(card_id: String, width: float, enabled: bool, font_px: int) -> ChipRow:
	if card_id == "":
		return null
	var hud_cfg: Dictionary = UiConfig.hud()
	var keywords_only: bool = look == Look.CELL
	var parts: Dictionary = ChipRow.texts_for(SlotSynergy.chips(card_id), keywords_only)
	if (parts["texts"] as Array).is_empty():
		return null
	var row := ChipRow.new()
	row.configure(hud_cfg, font_px, roundf(float(font_px) * 1.45), 6.0 * _scale, 5.0 * _scale, width, int(hud_cfg["chip_max"]), keywords_only, 0.0, false)
	row.show_chips(SlotSynergy.chips(card_id))
	if not enabled:
		row.modulate = Color(1.0, 1.0, 1.0, 0.55)
	return row


## A Button ignores its children when it sizes itself, so the height of the content becomes its custom minimum.
func _sync_min_size() -> void:
	if _inner == null:
		return
	custom_minimum_size = Vector2(_width, _inner.get_combined_minimum_size().y + 2.0 * _pad)


func _on_focus_changed(focused: bool) -> void:
	if hint_label != null:
		hint_label.modulate.a = 1.0 if focused else 0.0


## Hover moves the one highlight (the keyboard focus) here, so mouse and keys never show two selections.
func _on_hover() -> void:
	if disabled or not is_visible_in_tree():
		return
	# UX3: the ScrollContainer's follow_focus scrolls a newly focused control fully into view. For the mouse that is a jump (hover a half-visible relic and the
	# list moves under the pointer), so the hover takes the focus with follow_focus off. Keyboard and controller focus keep following.
	var scroller: ScrollContainer = enclosing_scroll()
	var was_following: bool = scroller != null and scroller.follow_focus
	if was_following:
		scroller.follow_focus = false
	grab_focus()
	if was_following:
		scroller.follow_focus = true


## The ScrollContainer this card sits in, or null.
func enclosing_scroll() -> ScrollContainer:
	var node: Node = get_parent()
	while node != null:
		if node is ScrollContainer:
			return node as ScrollContainer
		node = node.get_parent()
	return null


func _text_color(enabled: bool, color: Color) -> Color:
	return color if enabled else Color.html(String(_cfg["option_disabled_text_color"]))


func _label(label_text: String, font_size: int, color: Color, wrap: bool) -> Label:
	var label := Label.new()
	label.text = label_text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	if wrap:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


func _badge(badge_text: String, font_size: int, enabled: bool) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color.html(String(_cfg["prompt_title_color"])) if enabled else Color.html(String(_cfg["option_disabled_text_color"]))
	style.set_corner_radius_all(roundi(4.0 * _scale))
	style.content_margin_left = 7.0 * _scale
	style.content_margin_right = 7.0 * _scale
	style.content_margin_top = 1.0 * _scale
	style.content_margin_bottom = 1.0 * _scale
	panel.add_theme_stylebox_override("panel", style)
	var label := _label(badge_text, font_size, Color.html("#1a1218"), false)
	panel.add_child(label)
	panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	return panel


## The slot's live key ("Key Q") in a dark outlined pill (the HUD's key hint for that slot) and the slot's name beside it.
func _slot_chip(opt: Dictionary, texts: Dictionary, font_size: int, enabled: bool, body_color: Color) -> PanelContainer:
	var slot_name: String = String(opt.get("slot_name", ""))
	var key: int = slot_key_for(String(opt.get("slot_type", "")))
	if slot_name == "" and key == 0:
		return null
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", roundi(8.0 * _scale))
	var holder := PanelContainer.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	holder.add_child(row)
	if key > 0:
		var pill := PanelContainer.new()
		pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var style := StyleBoxFlat.new()
		style.bg_color = Color.html(String(_cfg["option_chip_color"]))
		style.border_color = Color.html(String(_cfg["option_chip_border_color"])) if enabled else Color.html(String(_cfg["option_disabled_text_color"]))
		# A key cap, not a pill: square corners, a thick bottom edge like a raised key.
		style.set_border_width_all(maxi(roundi(2.0 * _scale), 1))
		style.border_width_bottom = maxi(roundi(4.0 * _scale), 2)
		style.set_corner_radius_all(roundi(4.0 * _scale))
		style.content_margin_left = 8.0 * _scale
		style.content_margin_right = 8.0 * _scale
		style.content_margin_top = 1.0 * _scale
		style.content_margin_bottom = 0.0
		pill.custom_minimum_size.x = font_size * 1.6
		pill.add_theme_stylebox_override("panel", style)
		pill.add_child(_label(String(texts.get("slot_key", "%s")) % InputLabels.slot_key(String(opt.get("slot_type", ""))), font_size, _text_color(enabled, Color.html(String(_cfg["prompt_value_color"]))), false))
		row.add_child(pill)
	var name_label := _label(slot_name, font_size, body_color, false)
	name_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(name_label)
	return holder


## The card this option draws (a reward offer or a removal-list cell), else "": the id the frame colour comes from.
func frame_card_id() -> String:
	if look != Look.CARD and look != Look.CELL and not (look == Look.SHOP and String(option.get("kind", "")) == "buy_card"):
		return ""
	return String(option.get("card_id", ""))


## The rarity of the card this tile draws; "common" for a relic or any other tile.
func _card_rarity() -> String:
	if frame_card_id() == "":
		return CardSchema.RARITY_COMMON
	return rarity_of_option(option)


## The frame colour this option's card wears (tests).
func frame_color() -> Color:
	if look == Look.RELIC or look == Look.RELIC_CELL or look == Look.SUBCLASS or _is_shop_relic():
		return PoolDatabase.frame_color_for_pool(String(option.get("pool", "")))
	if frame_card_id() != "" and is_curse_option(option):
		return Color.html(String(_cfg.get("curse_frame_color", "#b04fd0")))
	return PoolDatabase.frame_color_for_card(frame_card_id()) if frame_card_id() != "" else Color.html(String(_cfg["option_card_border_color"]))


## Pixel width of the focus ring at `scale` (data: option_focus_width). The family-card ring is drawn this far outside the
## card, so whatever clips the cards (the prompt's ScrollContainer) must leave this much room on every side.
static func focus_ring_width(cfg: Dictionary, scale: float) -> int:
	return maxi(roundi(float(cfg["option_focus_width"]) * scale), 2)


func _apply_styles(enabled: bool) -> void:
	var border_w: int = maxi(roundi(2.0 * _scale), 1)
	var radius: int = roundi(8.0 * _scale)
	var base := StyleBoxFlat.new()
	base.set_corner_radius_all(radius)
	base.set_border_width_all(border_w)
	base.bg_color = Color.html(String(_cfg["option_card_color"]))
	base.border_color = Color.html(String(_cfg["option_card_border_color"]))
	if look == Look.REJECT:
		base.bg_color = Color.html(String(_cfg["option_reject_color"]))
		base.border_color = Color.html(String(_cfg["option_reject_border_color"]))
		base.set_corner_radius_all(roundi(2.0 * _scale))  # square-cornered: a different shape from the cards
	elif look == Look.BACK:
		base.set_corner_radius_all(roundi(20.0 * _scale))
	# A card (reward offer, removal cell) wears its family colour as a thicker frame (GDD section 4, card frame colours).
	var relic: bool = look == Look.RELIC or look == Look.RELIC_CELL or _is_shop_relic()
	var family: bool = frame_card_id() != "" or relic or look == Look.SUBCLASS
	if relic:
		base.set_corner_radius_all(0)  # square: a card is rounded
	if look == Look.ACTION and String(option.get("kind", "")) == "dig":
		base.border_color = _relic_accent()
		base.set_border_width_all(maxi(roundi(3.0 * _scale), 2))
	if look == Look.RELIC_CELL and bool(option.get("selected", false)):
		base.border_color = Color.html(String(_cfg["option_accent_color"]))
		base.set_border_width_all(maxi(roundi(4.0 * _scale), 3))
		base.bg_color = Color.html(String(_cfg.get("relic_picked_color", "#1f3a26")))
	if look == Look.SKIP_FREE:
		base.set_corner_radius_all(roundi(2.0 * _scale))
		base.border_color = Color.html(String(_cfg["option_accent_color"]))
	if family:
		base.set_border_width_all(maxi(roundi(float(_cfg["option_frame_width"]) * _scale), 2))
		base.border_color = frame_color()
		if _card_rarity() == RARITY_LEGENDARY and not relic:
			base.border_color = rarity_color(RARITY_LEGENDARY)  # a gold frame; the family colour moves to the inner line (_draw)
	var hover := base.duplicate() as StyleBoxFlat
	hover.bg_color = Color.html(String(_cfg["option_card_hover_color"]))
	var off := base.duplicate() as StyleBoxFlat
	off.bg_color = Color.html(String(_cfg["option_disabled_color"]))
	off.border_color = Color(off.border_color, 0.5)
	var focus := StyleBoxFlat.new()
	focus.draw_center = false
	focus.set_corner_radius_all(0 if relic else radius)
	var focus_w: int = focus_ring_width(_cfg, _scale)
	focus.set_border_width_all(focus_w)
	focus.border_color = Color.html(String(_cfg["option_focus_color"]))
	if family:
		# The ring sits just outside the card, in white, so it never covers or blends into the family colour (bronze is
		# close to the shared peach focus colour).
		focus.border_color = Color.html(String(_cfg["option_card_focus_color"]))
		focus.set_expand_margin_all(float(focus_w))
	add_theme_stylebox_override("normal", base)
	add_theme_stylebox_override("hover", hover)
	add_theme_stylebox_override("pressed", hover)
	add_theme_stylebox_override("hover_pressed", hover)
	add_theme_stylebox_override("disabled", off)
	add_theme_stylebox_override("focus", focus)


func _draw() -> void:
	var kind: String = String(option.get("kind", ""))
	var size_px: float = float(_cfg.get("option_title_font_size", 22)) * 0.9 * _scale
	var center := Vector2(size.x - _pad - size_px * 0.6, _pad + size_px * 0.75)
	var color: Color = Color.html(String(_cfg["option_disabled_text_color"])) if disabled else Color.html(String(_cfg["option_accent_color"]))
	var outline: Color = Color(0.05, 0.03, 0.04, 1.0)
	var w: float = maxf(2.5 * _scale, 2.0)
	if look == Look.REJECT:
		var rose: Color = Color.html(String(_cfg["option_reject_border_color"])) if not disabled else color
		draw_arc(center, size_px * 0.5, 0.0, TAU, 24, rose, w)
		draw_line(center + Vector2(-0.35, 0.35) * size_px, center + Vector2(0.35, -0.35) * size_px, rose, w)
	elif look == Look.ACTION and kind == "heal":
		var pts := RunIcons.polygon(RunIcons.SHAPE_PLUS, size_px * 0.6)
		var moved := PackedVector2Array()
		for p in pts:
			moved.append(p + center)
		draw_colored_polygon(moved, color)
		moved.append(moved[0])
		draw_polyline(moved, outline, maxf(1.0, _scale), true)
	elif look == Look.ACTION and kind == "dig":
		# MAP4 ux: the Dig gives a relic, so it wears the relic's hexagon and violet frame (see _apply_styles), never the plain action look.
		var dig_hex := PackedVector2Array()
		for p in RunIcons.polygon(RunIcons.SHAPE_HEX, size_px * 0.6):
			dig_hex.append(p + center)
		draw_colored_polygon(dig_hex, color if disabled else _relic_accent())
		dig_hex.append(dig_hex[0])
		draw_polyline(dig_hex, outline, maxf(1.0, _scale), true)
	elif look == Look.ACTION and kind == "remove":
		var warn: Color = Color.html(String(_cfg["option_warn_color"])) if not disabled else color
		draw_rect(Rect2(center + Vector2(-0.5, -0.12) * size_px, Vector2(size_px, size_px * 0.24)), warn)
	elif look == Look.SKIP_FREE:
		var green: Color = Color.html(String(_cfg["option_accent_color"]))
		var tip: Vector2 = center + Vector2(0.5, 0.0) * size_px
		draw_line(center + Vector2(-0.5, 0.0) * size_px, tip, green, w)
		draw_line(tip, tip + Vector2(-0.3, -0.3) * size_px, green, w)
		draw_line(tip, tip + Vector2(-0.3, 0.3) * size_px, green, w)
	elif look == Look.RELIC_CELL:
		var pts_hex := RunIcons.polygon(RunIcons.SHAPE_HEX, size_px * 0.5)
		var hex_moved := PackedVector2Array()
		for p in pts_hex:
			hex_moved.append(p + center)
		if bool(option.get("selected", false)):
			# Picked: a green disc with a dark check where the hexagon sits.
			draw_circle(center, size_px * 0.62, Color.html(String(_cfg["option_accent_color"])))
			var check := PackedVector2Array()
			for p in RunIcons.polygon(RunIcons.SHAPE_CHECK, size_px * 0.42):
				check.append(p + center)
			draw_colored_polygon(check, Color(0.05, 0.03, 0.04, 1.0))
		else:
			draw_colored_polygon(hex_moved, _relic_accent())
	elif look == Look.RELIC or _is_shop_relic():
		# The inner line of the double frame: a card has one thick frame, a relic has a second thin one inside it.
		var inset: float = float(maxi(roundi(float(_cfg["option_frame_width"]) * _scale), 2)) + maxf(2.0 * _scale, 2.0)
		var line_color: Color = boss_color() if boss_tile() else _relic_accent()
		draw_rect(Rect2(Vector2.ONE * inset, size - Vector2.ONE * inset * 2.0), line_color, false, maxf((2.5 if boss_tile() else 1.0) * _scale, 1.0))
	elif rarity_marked(_card_rarity()):
		# MAP3b: an inner line inside the family frame. Legendary: the family colour inside a gold frame, thick. Rare: a thin silver line.
		var frame_w: float = float(maxi(roundi(float(_cfg["option_frame_width"]) * _scale), 2))
		var inset_rarity: float = frame_w + maxf(1.0 * _scale, 1.0)
		var legendary_tile: bool = _card_rarity() == RARITY_LEGENDARY
		var line_color: Color = frame_color() if legendary_tile else rarity_color(RARITY_RARE)
		if disabled:
			line_color = Color(line_color, 0.5)
		draw_rect(Rect2(Vector2.ONE * inset_rarity, size - Vector2.ONE * inset_rarity * 2.0), line_color, false, maxf((2.0 if legendary_tile else 1.0) * _scale, 1.0))
	elif look == Look.BACK:
		return


func _draw_pips() -> void:
	if _pips == null or _rejects_max <= 0:
		return
	var r: float = 5.0 * _scale
	var rose: Color = Color.html(String(_cfg["option_reject_border_color"]))
	for i in range(_rejects_max):
		var c := Vector2(r + float(i) * r * 3.0, _pips.size.y * 0.5)
		if i < _rejects_remaining:
			_pips.draw_circle(c, r, rose)
		else:
			_pips.draw_arc(c, r - 1.0, 0.0, TAU, 16, rose, maxf(1.5 * _scale, 1.0))
