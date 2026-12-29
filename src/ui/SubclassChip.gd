class_name SubclassChip
extends Control
## SC3g: the subclasses the run holds, as small named chips above the relic row, so the pick is not forgotten twenty rooms later. Names come from the run's own
## snapshot (RunState.subclass_passives, saved, so Continue keeps them); the passive's rule is on the pause screen (the HUD takes no mouse).
## A diamond mark and the word, never colour alone. Hidden with no subclass. Display only. Sizes and colours are the relic row's (data/ui.json `hud`).

signal chips_changed()

var _cfg: Dictionary = {}
var _scale: float = 1.0
var _entries: Array[Dictionary] = []
var _controller: RunController = null


## The held subclasses of `state`, class side first: [{name, rule_text, side, pool}]. [] with none or no run.
static func held(state: RunState) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if state == null:
		return out
	for side: String in SubclassDatabase.SIDES:
		for entry: Dictionary in state.subclass_passives:
			if String(entry["side"]) == side:
				out.append({"name": String(entry["name"]), "rule_text": String(entry["rule_text"]), "side": side, "pool": String(entry["pool"])})
	return out


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func bind(controller: RunController) -> void:
	_controller = controller


func entries() -> Array[Dictionary]:
	return _entries


## Shows `list` (from `held`).
func set_entries(list: Array[Dictionary]) -> void:
	if list == _entries:
		return
	_entries = list
	visible = not _entries.is_empty()
	chips_changed.emit()
	queue_redraw()


## Polled: a pick, a Continue and a debug launch all land in the state, and there are at most two entries.
func _process(_delta: float) -> void:
	if _controller != null:
		set_entries(held(_controller.state()))


func configure(cfg: Dictionary, s: float) -> void:
	_cfg = cfg
	_scale = s
	queue_redraw()


func font_px() -> int:
	return maxi(roundi(float(_cfg.get("relic_font_size", 18)) * _scale * 0.9), int(_cfg.get("relic_min_font_size", 14)))


## The height the row takes (0 with nothing held).
func row_height() -> float:
	return 0.0 if _entries.is_empty() else float(font_px()) + roundf(10.0 * _scale)


func _draw() -> void:
	if _cfg.is_empty() or _entries.is_empty():
		return
	var font: Font = get_theme_default_font()
	var px: int = font_px()
	var h: float = row_height()
	var back: Color = Color.html(String(_cfg.get("relic_chip_color", "#1a1218")))
	var text_color: Color = Color.html(String(_cfg.get("relic_text_color", "#ffffff")))
	var frame_w: float = maxf(roundf(float(_cfg.get("relic_frame_width", 3)) * _scale * 0.7), 2.0)
	var pad: float = roundf(6.0 * _scale)
	var mark: float = float(px) * 0.4
	var x: float = 0.0
	for entry: Dictionary in _entries:
		var label: String = String(entry["name"])
		var text_w: float = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1.0, px).x
		var color: Color = PoolDatabase.frame_color_for_pool(String(entry["pool"]))
		var chip := Rect2(x, 0.0, text_w + mark * 2.0 + pad * 3.0, h)
		draw_rect(chip, back)
		draw_rect(chip.grow(-frame_w * 0.5), color, false, frame_w)
		var mid := Vector2(x + pad + mark, h * 0.5)
		draw_colored_polygon(PackedVector2Array([mid + Vector2(0.0, -mark), mid + Vector2(mark, 0.0), mid + Vector2(0.0, mark), mid + Vector2(-mark, 0.0)]), color)
		var baseline: float = (h + font.get_ascent(px) - font.get_descent(px)) * 0.5
		draw_string(font, Vector2(mid.x + mark + pad, baseline), label, HORIZONTAL_ALIGNMENT_LEFT, -1.0, px, text_color)
		x = chip.end.x + pad
