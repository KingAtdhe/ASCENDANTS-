extends Control
## Portrait battle screen for the milestone-1 prototype. Plays a Battle and animates its events.

signal player_acted

const W := 720.0
const H := 1280.0
const TRACK_LEN := 8

var battle: Battle
var seed_value := 1
var auto_mode := false
var hero_views: Array[UnitView] = []
var enemy_views: Array[UnitView] = []
var views := {}  # Unit -> UnitView
var current: Unit
var selected_target: Unit
var waiting_for_player := false
var busy := false

var track: Control
var sp_bar: Control
var banner: Label
var wave_label: Label
var hint_label: Label
var btn_attack: Button
var btn_skill: Button
var btn_ult: Button
var btn_surge: Button
var btn_auto: Button
var picker: PanelContainer
var end_panel: PanelContainer
var end_label: Label
var enemy_row: Control
var hero_row: Control
var fx_layer: Control
var _shake := 0.0

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	start_battle(int(Time.get_unix_time_from_system()) % 100000)

func _process(delta: float) -> void:
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - delta * 3.0)
		position = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 10.0 * _shake
	else:
		position = Vector2.ZERO
	queue_redraw()

func _draw() -> void:
	# Night-sky arena: gradient bands, a floor line between the two sides.
	var top := Color("#1d1640")
	var bottom := Color("#0b0a14")
	var bands := 24
	for i in bands:
		var t := float(i) / bands
		draw_rect(Rect2(0, H * t, W, H / bands + 1), top.lerp(bottom, t))
	draw_rect(Rect2(0, 560, W, 70), Color(1, 1, 1, 0.03))
	draw_line(Vector2(40, 595), Vector2(W - 40, 595), Color(1, 1, 1, 0.08), 2.0)

# ------------------------------------------------------------------ build

func _build_ui() -> void:
	var theme := Theme.new()
	theme.default_font_size = 24
	self.theme = theme

	track = Control.new()
	track.position = Vector2(0, 0)
	track.size = Vector2(W, 120)
	track.draw.connect(_draw_track)
	add_child(track)

	wave_label = _label(Vector2(0, 128), Vector2(W, 30), 20, Color(1, 1, 1, 0.6))
	enemy_row = Control.new()
	enemy_row.position = Vector2(0, 170)
	enemy_row.size = Vector2(W, 380)
	add_child(enemy_row)

	banner = _label(Vector2(0, 570), Vector2(W, 48), 30, Color(1, 0.92, 0.65))
	hero_row = Control.new()
	hero_row.position = Vector2(0, 640)
	hero_row.size = Vector2(W, 320)
	add_child(hero_row)

	fx_layer = Control.new()
	fx_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx_layer.size = Vector2(W, H)
	add_child(fx_layer)

	sp_bar = Control.new()
	sp_bar.position = Vector2(0, 975)
	sp_bar.size = Vector2(W, 50)
	sp_bar.draw.connect(_draw_sp)
	add_child(sp_bar)

	hint_label = _label(Vector2(0, 1030), Vector2(W, 30), 18, Color(1, 1, 1, 0.6))

	btn_attack = _button("Attack", Vector2(20, 1070), Vector2(160, 110), _on_attack)
	btn_skill = _button("Skill", Vector2(190, 1070), Vector2(160, 110), _on_skill)
	btn_ult = _button("Ultimate", Vector2(360, 1070), Vector2(160, 110), _on_ult)
	btn_surge = _button("Surge", Vector2(530, 1070), Vector2(170, 110), _on_surge)
	btn_auto = _button("Auto: OFF", Vector2(530, 1195), Vector2(170, 64), _on_auto)
	btn_auto.add_theme_font_size_override("font_size", 20)
	var restart := _button("New battle", Vector2(20, 1195), Vector2(200, 64), func(): start_battle(seed_value + 1))
	restart.add_theme_font_size_override("font_size", 20)

	picker = _panel(Vector2(60, 380), Vector2(600, 520))
	end_panel = _panel(Vector2(90, 430), Vector2(540, 340))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 24)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	end_panel.add_child(box)
	end_label = Label.new()
	end_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	end_label.add_theme_font_size_override("font_size", 44)
	box.add_child(end_label)
	var again := Button.new()
	again.text = "Play again"
	again.custom_minimum_size = Vector2(320, 90)
	again.pressed.connect(func(): start_battle(seed_value + 1))
	box.add_child(again)

func _label(pos: Vector2, sz: Vector2, font_size: int, col: Color) -> Label:
	var l := Label.new()
	l.position = pos
	l.size = sz
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", col)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l

func _button(text: String, pos: Vector2, sz: Vector2, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.position = pos
	b.size = sz
	b.focus_mode = Control.FOCUS_NONE
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("#2b2350")
	normal.border_color = Color("#8f7cff")
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(18)
	var hover := normal.duplicate()
	hover.bg_color = Color("#3a2f6e")
	var disabled := normal.duplicate()
	disabled.bg_color = Color("#1a1630")
	disabled.border_color = Color("#3a3360")
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", hover)
	b.add_theme_stylebox_override("disabled", disabled)
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.3))
	b.pressed.connect(cb)
	add_child(b)
	return b

func _panel(pos: Vector2, sz: Vector2) -> PanelContainer:
	var p := PanelContainer.new()
	p.position = pos
	p.size = sz
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.06, 0.16, 0.96)
	sb.border_color = Color("#f2a53a")
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(24)
	sb.set_content_margin_all(28)
	p.add_theme_stylebox_override("panel", sb)
	p.visible = false
	add_child(p)
	return p

# ------------------------------------------------------------------ battle setup

func start_battle(s: int) -> void:
	if waiting_for_player:
		waiting_for_player = false
		battle = null
		player_acted.emit()  # releases the previous battle's loop
	seed_value = s
	battle = Battle.new(seed_value)
	battle.setup()
	end_panel.visible = false
	picker.visible = false
	for v in hero_views + enemy_views:
		v.queue_free()
	hero_views.clear()
	enemy_views.clear()
	views.clear()
	selected_target = null
	var hx := [10.0, 190.0, 370.0, 550.0]
	for i in battle.heroes.size():
		var v := _make_view(battle.heroes[i], Vector2(160, 300))
		v.position = Vector2(hx[i], 0)
		hero_row.add_child(v)
		hero_views.append(v)
	_play_events(battle.take_events())  # builds the first wave
	_run_loop()

func _make_view(u: Unit, box: Vector2) -> UnitView:
	var v := UnitView.new()
	v.setup(u, box)
	v.tapped.connect(_on_unit_tapped)
	views[u] = v
	return v

func _layout_enemies() -> void:
	for v in enemy_views:
		v.queue_free()
	enemy_views.clear()
	var n := battle.enemies.size()
	var xs := []
	var total := 0.0
	var boxes := []
	for u in battle.enemies:
		var b := Vector2(210, 360) if u.is_boss else Vector2(170, 320)
		boxes.append(b)
		total += b.x
	var gap := (W - total) / (n + 1)
	var x := gap
	for i in n:
		var v := _make_view(battle.enemies[i], boxes[i])
		v.position = Vector2(x, 360 - boxes[i].y)
		x += boxes[i].x + gap
		enemy_row.add_child(v)
		enemy_views.append(v)

# ------------------------------------------------------------------ main loop

func _run_loop() -> void:
	var my_battle := battle
	while battle == my_battle and battle.result == "":
		current = battle.next_turn()
		await _play_events_async(battle.take_events())
		if battle != my_battle:
			return
		if current == null:
			break
		_set_active(current)
		if current.side == 1 or auto_mode:
			await get_tree().create_timer(0.35).timeout
			if battle != my_battle:
				return
			battle.ai_act(current)
		else:
			_ensure_target()
			waiting_for_player = true
			_refresh_controls()
			await player_acted
			waiting_for_player = false
			if battle != my_battle:
				return
		_refresh_controls()
		await _play_events_async(battle.take_events())
		await get_tree().create_timer(0.15).timeout
	if battle == my_battle:
		_set_active(null)
		_refresh_controls()
		_show_end()

func _set_active(u: Unit) -> void:
	for v in hero_views + enemy_views:
		v.active = v.unit == u
	track.queue_redraw()

func _ensure_target() -> void:
	if selected_target == null or not selected_target.alive() or selected_target.side != 1:
		selected_target = null
		var foes := battle.living(1)
		# Default to the enemy this hero has the element edge on.
		for f in foes:
			if current != null and battle.element_mod(current, f) > 0.0:
				selected_target = f
				break
		if selected_target == null and not foes.is_empty():
			selected_target = foes[0]
	for v in enemy_views:
		v.targeted = v.unit == selected_target

# ------------------------------------------------------------------ input

func _on_unit_tapped(v: UnitView) -> void:
	if v.unit.side == 1 and v.unit.alive():
		selected_target = v.unit
		for ev in enemy_views:
			ev.targeted = ev.unit == selected_target

func _can_act() -> bool:
	return waiting_for_player and not busy and current != null and current.side == 0

func _on_attack() -> void:
	if not _can_act(): return
	views[current].lunge(-1.0)
	battle.basic(current, selected_target)
	player_acted.emit()

func _on_skill() -> void:
	if not _can_act() or not battle.can_skill(current): return
	views[current].lunge(-1.0)
	battle.skill(current, selected_target)
	player_acted.emit()

func _on_ult() -> void:
	if not _can_act() or not battle.can_ult(current): return
	views[current].lunge(-1.0)
	_shake = 0.6
	battle.ult(current, selected_target)
	player_acted.emit()

func _on_surge() -> void:
	if not _can_act() or not battle.can_surge(current): return
	if current.branch != "":
		_do_surge(current.branch)
		return
	_show_picker()

func _do_surge(branch: String) -> void:
	picker.visible = false
	busy = true
	battle.surge(current, branch)
	_refresh_controls()
	await _play_events_async(battle.take_events())
	busy = false
	_refresh_controls()

func _on_auto() -> void:
	auto_mode = not auto_mode
	btn_auto.text = "Auto: ON" if auto_mode else "Auto: OFF"
	if auto_mode and waiting_for_player and not busy:
		battle.ai_act(current)
		player_acted.emit()

func _show_picker() -> void:
	for c in picker.get_children():
		c.queue_free()
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	picker.add_child(box)
	var title := Label.new()
	title.text = "Surge: choose %s's path" % current.name
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 30)
	box.add_child(title)
	var note := Label.new()
	note.text = "This test drive locks in the branch\nfor this hero."
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.add_theme_font_size_override("font_size", 18)
	note.add_theme_color_override("font_color", Color(1, 1, 1, 0.6))
	box.add_child(note)
	for key in ["A", "B"]:
		var br: Dictionary = current.data["branches"][key]
		var b := Button.new()
		b.text = "%s\n%s\nSkill: %s · Ult: %s" % [br["name"], br["desc"], br["skill"]["name"], br["ult"]["name"]]
		b.custom_minimum_size = Vector2(540, 140)
		b.add_theme_font_size_override("font_size", 21)
		b.pressed.connect(_do_surge.bind(key))
		box.add_child(b)
	var cancel := Button.new()
	cancel.text = "Cancel"
	cancel.custom_minimum_size = Vector2(540, 60)
	cancel.pressed.connect(func(): picker.visible = false)
	box.add_child(cancel)
	picker.visible = true

func _refresh_controls() -> void:
	var on := _can_act()
	btn_attack.disabled = not on
	btn_skill.disabled = not (on and battle.can_skill(current))
	btn_ult.disabled = not (on and battle.can_ult(current))
	btn_surge.disabled = not (on and battle.can_surge(current))
	if on:
		var sk := current.current_skill()
		btn_skill.text = "Skill\n%s" % sk["name"]
		btn_ult.text = "Ultimate\n%d%%" % current.energy if current.energy < 100 else "Ultimate\nREADY"
		if current.surge_used:
			btn_surge.text = "Surge\nused"
		elif current.branch != "":
			btn_surge.text = "Surge\n%s" % current.data["branches"][current.branch]["name"]
		else:
			btn_surge.text = "Surge\n4 Sparks"
		hint_label.text = "%s's turn · tap an enemy to target" % current.form_name()
	else:
		btn_skill.text = "Skill"
		btn_ult.text = "Ultimate"
		btn_surge.text = "Surge"
		hint_label.text = "" if current == null else ("Auto battle" if auto_mode else "Enemy turn")
	for b in [btn_skill, btn_ult, btn_surge]:
		b.add_theme_font_size_override("font_size", 19)
	sp_bar.queue_redraw()
	track.queue_redraw()

func _show_end() -> void:
	end_label.text = "VICTORY" if battle.result == "win" else "DEFEAT"
	end_label.add_theme_color_override("font_color", Color("#ffd23f") if battle.result == "win" else Color("#ff6b6b"))
	end_panel.visible = true

# ------------------------------------------------------------------ events

func _play_events(evts: Array) -> void:
	for e in evts:
		_apply_event(e)

func _play_events_async(evts: Array) -> void:
	busy = true
	for e in evts:
		var wait := _apply_event(e)
		if wait > 0.0:
			await get_tree().create_timer(wait).timeout
	busy = false
	track.queue_redraw()
	sp_bar.queue_redraw()

## Shows one event and returns how long to wait before the next.
func _apply_event(e: Dictionary) -> float:
	match e["t"]:
		"wave":
			_layout_enemies()
			wave_label.text = "Wave %d / %d" % [e["index"] + 1, e["total"]]
			if e["index"] > 0:
				_banner("Wave %d" % (e["index"] + 1), Color(1, 0.85, 0.5))
				return 0.8
		"turn":
			_set_active(e["unit"])
		"action":
			var u: Unit = e["unit"]
			var col := Color(1, 0.92, 0.65) if u.side == 0 else Color(1, 0.6, 0.6)
			if e["kind"] == "ult":
				col = Color("#ffd23f")
				_shake = maxf(_shake, 0.5)
			if e["kind"] != "basic":
				_banner("%s · %s" % [u.form_name(), e["name"]], col)
			if u.side == 1:
				views[u].lunge(1.0)
			elif auto_mode:
				views[u].lunge(-1.0)
			return 0.3
		"damage":
			var u: Unit = e["unit"]
			var v: UnitView = views[u]
			v.flash()
			v.shake()
			var txt := str(e["amount"])
			var col := Color.WHITE
			var fsize := 34
			if e["burn"]:
				col = Color("#ff9a3d")
				txt = "%s burn" % txt
				fsize = 26
			elif e["crit"]:
				col = Color("#ffd23f")
				txt = "CRIT %s" % txt
				fsize = 42
				_shake = maxf(_shake, 0.35)
			elif e["adv"] > 0:
				col = Color("#ff7b5c")
				txt += "!"
			elif e["adv"] < 0:
				col = Color(0.7, 0.75, 0.85)
			_pop(v, txt, col, fsize)
			if e["adv"] > 0 and not e["burn"]:
				_pop(v, "Weak!", Color("#ff7b5c"), 20, Vector2(0, 40))
			return 0.22
		"heal":
			_pop(views[e["unit"]], "+%d" % e["amount"], Color("#5ee36a"), 32)
			return 0.12
		"shield":
			_pop(views[e["unit"]], "Shield", Color("#bfe6ff"), 24)
			return 0.1
		"status":
			_pop(views[e["unit"]], e["text"], Color(1, 0.9, 0.6), 22, Vector2(0, -30))
			return 0.1
		"death":
			var v: UnitView = views[e["unit"]]
			v.flash()
			if e["unit"] == selected_target:
				selected_target = null
			return 0.25
		"surge":
			var u: Unit = e["unit"]
			var v: UnitView = views[u]
			_banner("SURGE · %s" % e["form"], GameData.ELEMENT_COLORS[u.element])
			sp_bar.queue_redraw()
			_shake = 0.6
			v.flash()
			var tw := create_tween()
			tw.tween_property(v, "scale", Vector2(1.25, 1.25), 0.15)
			tw.tween_property(v, "scale", Vector2.ONE, 0.25)
			_burst(v)
			return 0.7
		"sp", "energy":
			sp_bar.queue_redraw()
		"surge_end":
			_pop(views[e["unit"]], "Form fades", Color(1, 1, 1, 0.7), 20, Vector2(0, -30))
		"end":
			pass
	return 0.0

func _banner(text: String, col: Color) -> void:
	banner.text = text
	banner.add_theme_color_override("font_color", col)
	banner.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_interval(1.0)
	tw.tween_property(banner, "modulate:a", 0.0, 0.4)

func _pop(v: UnitView, text: String, col: Color, fsize: int, offset := Vector2.ZERO) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", fsize)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	l.add_theme_constant_override("outline_size", 6)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(240, 50)
	var origin := v.global_position + v.body_center() - Vector2(120, 60) + offset + Vector2(randf_range(-14, 14), 0)
	l.position = origin
	fx_layer.add_child(l)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "position:y", origin.y - 70, 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, 0.8).set_delay(0.35)
	tw.chain().tween_callback(l.queue_free)

func _burst(v: UnitView) -> void:
	var col: Color = GameData.ELEMENT_COLORS[v.unit.element]
	var center := v.global_position + v.body_center()
	for k in 14:
		var dot := ColorRect.new()
		dot.color = col.lightened(0.3)
		dot.size = Vector2(10, 10)
		dot.position = center - Vector2(5, 5)
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fx_layer.add_child(dot)
		var dir := Vector2.from_angle(k * TAU / 14.0)
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(dot, "position", dot.position + dir * 140.0, 0.5).set_ease(Tween.EASE_OUT)
		tw.tween_property(dot, "modulate:a", 0.0, 0.5)
		tw.chain().tween_callback(dot.queue_free)

# ------------------------------------------------------------------ HUD drawing

func _draw_track() -> void:
	var font := ThemeDB.fallback_font
	track.draw_rect(Rect2(0, 0, W, 120), Color(0, 0, 0, 0.35))
	track.draw_string(font, Vector2(20, 26), "TEMPO", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 1, 1, 0.5))
	if battle == null:
		return
	var order := battle.forecast(TRACK_LEN)
	var x := 50.0
	for i in order.size():
		var u: Unit = order[i]
		var r := 34.0 if i == 0 else 26.0
		var c := Vector2(x, 72)
		var col: Color = GameData.ELEMENT_COLORS[u.element]
		track.draw_circle(c, r + 4, Color("#5ec8ff") if u.side == 0 else Color("#ff5a5a"))
		track.draw_circle(c, r, col.darkened(0.25))
		var initial := u.name.substr(0, 2)
		track.draw_string(font, c + Vector2(-r, 8), initial, HORIZONTAL_ALIGNMENT_CENTER, r * 2, 22 if i == 0 else 18, Color.WHITE)
		if u.surged():
			track.draw_arc(c, r + 8, 0, TAU, 32, Color(1, 0.9, 0.4), 3.0)
		x += r * 2 + 22
	track.draw_string(font, Vector2(16, 116), "NOW", HORIZONTAL_ALIGNMENT_CENTER, 68, 14, Color(1, 0.95, 0.6))

func _draw_sp() -> void:
	var font := ThemeDB.fallback_font
	if battle == null:
		return
	sp_bar.draw_string(font, Vector2(20, 34), "SPARK", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1, 1, 1, 0.6))
	for i in Battle.MAX_SP:
		var c := Vector2(130 + i * 52, 26)
		var pts := PackedVector2Array([c + Vector2(0, -18), c + Vector2(14, 0), c + Vector2(0, 18), c + Vector2(-14, 0)])
		if i < battle.sp:
			sp_bar.draw_colored_polygon(pts, Color("#7fd6ff"))
		else:
			pts.append(pts[0])
			sp_bar.draw_polyline(pts, Color(1, 1, 1, 0.25), 2.0)
	sp_bar.draw_string(font, Vector2(400, 34), "Skill 1 · Surge 4", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 1, 1, 0.45))
