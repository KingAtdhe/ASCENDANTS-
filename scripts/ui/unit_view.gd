class_name UnitView
extends Control
## Placeholder art for one unit: a flat, chibi-style creature drawn in code.
## Shape follows the role, colour follows the element, so a team reads at a glance.

signal tapped(view: UnitView)

var unit: Unit
var active := false
var targeted := false
var _flash := 0.0
var _time := 0.0
var _shown_hp := 0.0
var _body_offset := Vector2.ZERO
var _tex_cache := {}

## Character art (made in the Claude Design canvas, exported from art/make_art.py).
func _texture() -> Texture2D:
	var key := unit.id
	if unit.surged() and unit.branch != "":
		key += "_" + unit.branch.to_lower()
	if not _tex_cache.has(key):
		var p := "res://art/characters/%s.png" % key
		_tex_cache[key] = load(p) if ResourceLoader.exists(p) else null
	return _tex_cache[key]

func setup(u: Unit, box: Vector2) -> void:
	unit = u
	custom_minimum_size = box
	size = box
	_shown_hp = u.hp
	mouse_filter = Control.MOUSE_FILTER_STOP
	pivot_offset = box / 2.0

func _process(delta: float) -> void:
	_time += delta
	_flash = maxf(0.0, _flash - delta * 4.0)
	_shown_hp = lerpf(_shown_hp, float(unit.hp), minf(1.0, delta * 8.0))
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) \
			or (event is InputEventScreenTouch and event.pressed):
		tapped.emit(self)
		accept_event()

func flash() -> void:
	_flash = 1.0

func lunge(dir: float) -> void:
	var tw := create_tween()
	tw.tween_property(self, "_body_offset", Vector2(0, 46.0 * dir), 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "_body_offset", Vector2.ZERO, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

func shake() -> void:
	var tw := create_tween()
	for i in 4:
		tw.tween_property(self, "_body_offset", Vector2(8 if i % 2 == 0 else -8, 0), 0.04)
	tw.tween_property(self, "_body_offset", Vector2.ZERO, 0.04)

func body_center() -> Vector2:
	return Vector2(size.x / 2.0, size.y * 0.42) + _body_offset

func _draw() -> void:
	if unit == null:
		return
	var font := ThemeDB.fallback_font
	var col: Color = GameData.ELEMENT_COLORS[unit.element]
	var c := body_center()
	var s := (size.x / 128.0) * (1.12 if unit.surged() else 1.0)
	var bob := sin(_time * 2.4 + unit.uid) * 3.0 * s
	if not unit.alive():
		# Faded marker where a defeated unit stood.
		draw_circle(Vector2(size.x / 2.0, size.y * 0.62), 26 * s, Color(1, 1, 1, 0.06))
		draw_string(font, Vector2(0, size.y * 0.64), "KO", HORIZONTAL_ALIGNMENT_CENTER, size.x, 22, Color(1, 1, 1, 0.25))
		return
	c.y += bob

	# Ground shadow and turn / target markers.
	var foot := Vector2(size.x / 2.0, size.y * 0.66)
	_draw_ellipse(foot, Vector2(52, 12) * s, Color(0, 0, 0, 0.35))
	if active:
		_draw_ellipse(foot, Vector2(62, 16) * s, Color(1, 1, 1, 0.0), Color(1, 0.95, 0.6, 0.9), 3.0)
		var ay := c.y - 92 * s + sin(_time * 6.0) * 4.0
		draw_colored_polygon(PackedVector2Array([Vector2(c.x - 10, ay - 14), Vector2(c.x + 10, ay - 14), Vector2(c.x, ay)]), Color(1, 0.95, 0.6))
	if targeted:
		var r := 64 * s + sin(_time * 5.0) * 3.0
		draw_arc(c, r, 0, TAU, 48, Color(1, 0.35, 0.35, 0.9), 3.0)
		for k in 4:
			var a := k * PI / 2.0 + _time
			draw_line(c + Vector2.from_angle(a) * (r - 10), c + Vector2.from_angle(a) * (r + 8), Color(1, 0.35, 0.35), 3.0)

	# Surge aura.
	if unit.surged():
		for k in 3:
			var rr := (58.0 + k * 8.0 + sin(_time * 4.0 + k) * 4.0) * s
			draw_arc(c, rr, 0, TAU, 48, Color(col.r, col.g, col.b, 0.45 - k * 0.12), 4.0)

	var tex := _texture()
	if tex != null:
		var th := size.y * (0.72 if unit.is_boss else 0.68) * (1.08 if unit.surged() else 1.0)
		var tw := th * tex.get_width() / tex.get_height()
		var rect := Rect2(Vector2(size.x / 2.0 - tw / 2.0 + _body_offset.x, foot.y - th + 6 + _body_offset.y + bob * 0.5), Vector2(tw, th))
		var m := Color(1, 1, 1).lerp(Color(2.4, 2.4, 2.4), _flash)
		draw_texture_rect(tex, rect, false, m)
	else:
		_draw_placeholder(c, s, col)

	# Name, bars and status.
	var y := size.y * 0.72
	var label := unit.form_name()
	draw_string(font, Vector2(0, y), label, HORIZONTAL_ALIGNMENT_CENTER, size.x, 19, Color(1, 1, 1))
	y += 8
	var bw := size.x - 20
	var bx := 10.0
	draw_rect(Rect2(bx, y, bw, 11), Color(0, 0, 0, 0.55))
	var hpc := Color("#5ee36a") if unit.side == 0 else Color("#ff5a5a")
	draw_rect(Rect2(bx, y, bw * clampf(_shown_hp / unit.max_hp, 0, 1), 11), hpc)
	if unit.shield > 0:
		draw_rect(Rect2(bx, y, bw * clampf(float(unit.shield) / unit.max_hp, 0, 1), 11), Color(0.75, 0.9, 1.0, 0.75))
	draw_rect(Rect2(bx, y, bw, 11), Color(1, 1, 1, 0.4), false, 1.0)
	y += 14
	if unit.side == 0:
		draw_rect(Rect2(bx, y, bw, 6), Color(0, 0, 0, 0.55))
		var ec := Color("#ffd23f") if unit.energy >= 100 else Color("#b89a3a")
		draw_rect(Rect2(bx, y, bw * unit.energy / 100.0, 6), ec)
		y += 8
	var tags: Array[String] = []
	if unit.burn_turns > 0: tags.append("BURN %d" % unit.burn_turns)
	if unit.taunt_turns > 0: tags.append("TAUNT")
	if unit.atk_up_turns > 0: tags.append("ATK+")
	if unit.shield > 0: tags.append("SHIELD")
	if unit.surged(): tags.append("SURGE %d" % unit.surge_turns_left)
	if not tags.is_empty():
		draw_string(font, Vector2(0, y + 15), " ".join(tags), HORIZONTAL_ALIGNMENT_CENTER, size.x, 13, Color(1, 0.9, 0.6))

func _role_shape(role: String, c: Vector2, s: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	match role:
		"Vanguard":  # wide, sturdy block with rounded corners
			var w := 52.0 * s
			var h := 50.0 * s
			var r := 16.0 * s
			for corner in [Vector2(w, h), Vector2(-w, h), Vector2(-w, -h), Vector2(w, -h)]:
				var cc: Vector2 = c + corner - Vector2(signf(corner.x), signf(corner.y)) * r
				var start := atan2(signf(corner.y), signf(corner.x)) - PI / 4.0
				for k in 7:
					var a := start + k * (PI / 2.0) / 6.0
					p.append(cc + Vector2.from_angle(a) * r)
		"Striker":  # lean body with a pointed crest
			p = PackedVector2Array([c + Vector2(0, -66) * s, c + Vector2(20, -38) * s, c + Vector2(40, -10) * s,
				c + Vector2(38, 30) * s, c + Vector2(22, 52) * s, c + Vector2(-22, 52) * s, c + Vector2(-38, 30) * s,
				c + Vector2(-40, -10) * s, c + Vector2(-20, -38) * s])
		"Mender":  # soft, flowing round body
			for k in 32:
				var a := k * TAU / 32.0
				var r2 := 50.0 + sin(a * 5.0 + _time * 2.0) * 3.0
				p.append(c + Vector2(cos(a) * r2, sin(a) * r2 * 1.05) * s)
		_:  # Weaver: small diamond
			p = PackedVector2Array([c + Vector2(0, -52) * s, c + Vector2(40, 0) * s, c + Vector2(0, 50) * s, c + Vector2(-40, 0) * s])
	return p

func _draw_ellipse(center: Vector2, radii: Vector2, fill: Color, outline: Color = Color(0, 0, 0, 0), width: float = 0.0) -> void:
	var pts := PackedVector2Array()
	for k in 32:
		var a := k * TAU / 32.0
		pts.append(center + Vector2(cos(a) * radii.x, sin(a) * radii.y))
	if fill.a > 0.0:
		draw_colored_polygon(pts, fill)
	if outline.a > 0.0:
		pts.append(pts[0])
		draw_polyline(pts, outline, width, true)

func _draw_placeholder(c: Vector2, s: float, col: Color) -> void:
	var fill := col.darkened(0.15)
	var edge := col.lightened(0.45)
	if _flash > 0.0:
		fill = fill.lerp(Color.WHITE, _flash)
	var pts := _role_shape(unit.role, c, s * (1.3 if unit.is_boss else 1.0))
	draw_colored_polygon(pts, fill)
	var closed := pts.duplicate()
	closed.append(pts[0])
	draw_polyline(closed, edge, 3.0, true)
