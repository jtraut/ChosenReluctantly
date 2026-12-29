class_name StatusMarkCue
extends Node3D
## SC3e: the mark over an enemy. Every active status with a `mark_cue` block in data/statuses.json shows its icon just under the HP bar (its own fixed slot, its own
## shape, so two marks never read as one and neither moves when the other ends), and the body gets a tinted outline while any mark is on.
## SC3g: an icon blinks in the last `blink_window` seconds of its status, read from the status's own remaining time (so a refresh stops it and a pause holds it),
## and a weaker mark ("scale" and "priority" in its `mark_cue`) has a smaller icon and a thinner outline, which the stronger one overrides.
## It reads which statuses are marks from data (never an id), reacts to the status signals and the owner's death, and only processes while something shows.
## Added next to StatusStackLabel (EnemyHpBar for enemies, BossHpBar for bosses). Display only. Sizes: data/ui.json `mark_cue`.

const NODE_NAME := "StatusMarkCue"
const TEXTURE_PIXELS := 64
const OUTLINE_SHADER := "shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
uniform vec4 tint : source_color;
uniform float width = 0.08;
uniform bool boxy = false;
void vertex() {
	VERTEX += (boxy ? sign(VERTEX) : NORMAL) * width;
}
void fragment() {
	ALBEDO = tint.rgb;
}
"

static var _textures: Dictionary = {}
static var _outlines: Dictionary = {}
static var _shader: Shader = null

var _status: StatusEffectManager = null
var _body: MeshInstance3D = null
var _cfg: Dictionary = {}
var _icons: Dictionary = {}  # status id -> Sprite3D
var _outline: Material = null
var _dead: bool = false


## Builds the cue under `host`, once. Null when the host has no status manager.
static func attach(host: Node3D, status: StatusEffectManager) -> StatusMarkCue:
	if status == null or host == null or host.get_node_or_null(NODE_NAME) != null:
		return null
	var cue := StatusMarkCue.new()
	cue.name = NODE_NAME
	host.add_child(cue)
	cue.setup(status)
	return cue


func setup(status: StatusEffectManager) -> void:
	_cfg = UiConfig.mark_cue()
	_status = status
	_body = get_parent().get_node_or_null("BodyMesh") as MeshInstance3D
	set_process(false)
	_status.status_applied.connect(_on_status_changed)
	_status.status_expired.connect(_on_status_changed)
	# Death never emits status_expired, and a boss stays on screen for its death animation.
	if _status.health != null:
		_status.health.died.connect(_on_died)
	refresh()


## The ids of the active statuses that carry a `mark_cue`, sorted so the outline colour never depends on apply order.
static func mark_ids(active_ids: Array) -> Array[String]:
	var out: Array[String] = []
	for id: Variant in active_ids:
		if not cue_of(String(id)).is_empty():
			out.append(String(id))
	out.sort()
	return out


static func cue_of(status_id: String) -> Dictionary:
	var block: Variant = StatusDatabase.get_status(status_id).get("mark_cue")
	return block if block is Dictionary else {}


## The ids showing right now.
func shown_ids() -> Array[String]:
	var out: Array[String] = []
	for id: String in _icons:
		if (_icons[id] as Sprite3D).visible:
			out.append(id)
	out.sort()
	return out


func icon_of(status_id: String) -> Sprite3D:
	return _icons.get(status_id) as Sprite3D


func is_outlined() -> bool:
	return _outline != null and _body != null and _body.material_overlay == _outline


func refresh() -> void:
	if _status == null or not is_instance_valid(_status):
		return
	var ids: Array[String] = [] as Array[String] if _dead else mark_ids(_status.active_status_ids())
	for id: String in _icons:
		(_icons[id] as Sprite3D).visible = ids.has(id)
	for id: String in ids:
		if not _icons.has(id):
			_icons[id] = _make_icon(cue_of(id))
			add_child(_icons[id])
	_set_outline(cue_of(outline_id(ids)) if not ids.is_empty() else {})
	set_process(not ids.is_empty())
	_follow()
	_blink()


func _process(_delta: float) -> void:
	_follow()
	_blink()


## The mark that colours the outline: the highest `priority` among `ids` (the first of them on a tie).
static func outline_id(ids: Array[String]) -> String:
	var best: String = ""
	for id: String in ids:
		if best == "" or int(cue_of(id).get("priority", 0)) > int(cue_of(best).get("priority", 0)):
			best = id
	return best


## Icon opacity with `time_left` seconds of the status remaining: 1.0 until the last `blink_window`, then dim and full in turn, starting dim.
static func blink_alpha(time_left: float, cfg: Dictionary) -> float:
	var window: float = float(cfg["blink_window"])
	if time_left > window:
		return 1.0
	return float(cfg["blink_alpha"]) if fposmod((window - time_left) * float(cfg["blink_hz"]), 1.0) < 0.5 else 1.0


func _blink() -> void:
	if _status == null or not is_instance_valid(_status):
		return
	for id: String in _icons:
		var icon := _icons[id] as Sprite3D
		if icon.visible:
			icon.modulate.a = blink_alpha(_status.status_time_left(id), _cfg)


## The icons hang from the HP bar (which the crowd layout may have lifted), or part way up a body that has none (a boss).
func _follow() -> void:
	var host := get_parent() as Node3D
	if host == null or not is_inside_tree() or not is_processing():
		return
	var bar := host.get_node_or_null("EnemyHpBar") as Node3D
	global_position = bar.global_position if bar != null else host.global_position + Vector3(0.0, TemplateVfx.body_top(host) * float(_cfg["boss_height"]), 0.0)


func _make_icon(cue: Dictionary) -> Sprite3D:
	var host := get_parent() as Node3D
	var half_body: float = 0.0
	if _body != null and _body.mesh != null:
		half_body = _body.mesh.get_aabb().size.x * 0.5 * absf(_body.scale.x)
	var large: bool = host.get_node_or_null("EnemyHpBar") == null
	var size: float = float(_cfg["large_icon_size"] if large else _cfg["icon_size"]) * float(cue.get("scale", 1.0))
	var icon := Sprite3D.new()
	icon.texture = icon_texture(String(cue["shape"]), Color.html(String(cue["color"])))
	icon.pixel_size = size / float(TEXTURE_PIXELS)
	icon.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	icon.no_depth_test = true
	icon.shaded = false
	icon.render_priority = int(_cfg["render_priority"])
	# An enemy with a bar wears a tight row just under it, over its own head: damage numbers start above the bar, and the Bleed and Burn pips sit at its ends.
	# A boss has no bar over it and is wide: the icons flank its body.
	var side: float = -1.0 if String(cue["side"]) == "left" else 1.0
	var across: float = (half_body if large else 0.0) + float(_cfg["gap"]) * (1.0 if large else 0.5) + size * 0.5
	var up: float = 0.0 if large else -float(_cfg["drop"])
	icon.offset = Vector2(side * across, up) / icon.pixel_size
	return icon


func _set_outline(cue: Dictionary) -> void:
	if _body == null or not is_instance_valid(_body):
		return
	if cue.is_empty():
		if _outline != null and _body.material_overlay == _outline:
			_body.material_overlay = null
		return
	_outline = outline_material(Color.html(String(cue["outline_color"])), _body.mesh is BoxMesh, float(_cfg["outline_width"]) * float(cue.get("scale", 1.0)))
	_body.material_overlay = _outline  # material_override is left alone: the hit flash and the stun tint own it


func _on_status_changed(_status_id: String) -> void:
	refresh()


func _on_died() -> void:
	_dead = true
	refresh()


## One shared inverted-hull material per colour and body shape, however many enemies are marked.
static func outline_material(color: Color, boxy: bool, width: float) -> ShaderMaterial:
	var key: String = "%s|%s|%f" % [color.to_html(), boxy, width]
	if not _outlines.has(key):
		if _shader == null:
			_shader = Shader.new()
			_shader.code = OUTLINE_SHADER
		var material := ShaderMaterial.new()
		material.shader = _shader
		material.set_shader_parameter("tint", color)
		material.set_shader_parameter("width", width)
		material.set_shader_parameter("boxy", boxy)
		_outlines[key] = material
	return _outlines[key]


static func icon_texture(shape: String, color: Color) -> ImageTexture:
	var key: String = shape + color.to_html()
	if not _textures.has(key):
		_textures[key] = ImageTexture.create_from_image(icon_image(shape, color))
	return _textures[key]


## The icon drawn from primitives: a dark backing inside a coloured edge. "reticle" is round (ring, cross ticks, dot); "note" is a square sheet with a
## folded corner and lines. The silhouettes differ, so the two read apart without colour.
static func icon_image(shape: String, color: Color) -> Image:
	var image := Image.create(TEXTURE_PIXELS, TEXTURE_PIXELS, false, Image.FORMAT_RGBA8)
	var dark := Color(0.05, 0.03, 0.04, 1.0)
	for y in range(TEXTURE_PIXELS):
		for x in range(TEXTURE_PIXELS):
			var p := Vector2(x + 0.5, y + 0.5) / float(TEXTURE_PIXELS) * 2.0 - Vector2.ONE
			var pixel := Color(0, 0, 0, 0)
			if shape == "reticle":
				var r: float = p.length()
				if r <= 1.0:
					var tick: bool = minf(absf(p.x), absf(p.y)) <= 0.13 and r >= 0.36
					pixel = color if (r >= 0.60 and r <= 0.84) or tick or r <= 0.19 else dark
			else:
				var fold: float = p.x - p.y  # above this line at the top right is the cut corner
				if maxf(absf(p.x), absf(p.y)) <= 0.92 and fold <= 1.30:
					var edge: bool = maxf(absf(p.x), absf(p.y)) >= 0.72 or fold >= 1.02
					var line: bool = absf(p.x) <= 0.46 and (absf(p.y + 0.22) <= 0.09 or absf(p.y - 0.12) <= 0.09 or absf(p.y - 0.46) <= 0.09)
					pixel = color if edge or line else dark
			image.set_pixel(x, y, pixel)
	return image
