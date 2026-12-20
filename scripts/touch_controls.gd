class_name TouchControls
extends Control

## Controles táctiles para Android/celular (joystick + botones).

signal action_pressed(action: String)
signal action_released(action: String)

var world: Node = null
var joystick_base: Control
var joystick_knob: Control
var joystick_center := Vector2.ZERO
var joystick_radius := 95.0
var move_index := -1
var move_vec := Vector2.ZERO

var buttons := {}
var button_defs := [
	{"id":"fire", "label":"DISPARAR", "action":"fire", "x":-260, "y":-250, "w":160, "h":120, "color":Color(1.0,0.35,0.25,0.55)},
	{"id":"aim", "label":"APUNTAR", "action":"aim", "x":-420, "y":-250, "w":140, "h":90, "color":Color(0.35,0.8,1.0,0.45)},
	{"id":"jump", "label":"SALTAR", "action":"jump", "x":-120, "y":-390, "w":120, "h":90, "color":Color(1.0,0.8,0.3,0.45)},
	{"id":"interact", "label":"ENTRAR (F)", "action":"interact", "x":-120, "y":-520, "w":140, "h":84, "color":Color(0.5,1.0,0.6,0.42)},
	{"id":"reload", "label":"RECARGAR", "action":"reload", "x":-430, "y":-370, "w":130, "h":80, "color":Color(0.9,0.9,1.0,0.35)},
	{"id":"next", "label":"ARMA ▶", "action":"next_weapon", "x":-300, "y":-470, "w":120, "h":74, "color":Color(0.8,0.7,1.0,0.35)},
	{"id":"pause", "label":"PAUSA", "action":"pause", "x":-140, "y":20, "w":120, "h":64, "color":Color(1.0,1.0,1.0,0.25)},
]

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 50
	_build_joystick()
	_build_buttons()
	visible = false


func setup(w: Node) -> void:
	world = w


func _build_joystick() -> void:
	joystick_base = Control.new()
	joystick_base.name = "JoyBase"
	joystick_base.custom_minimum_size = Vector2(220, 220)
	joystick_base.size = Vector2(220, 220)
	joystick_base.position = Vector2(60, 0)
	joystick_base.anchor_left = 0
	joystick_base.anchor_top = 1
	joystick_base.anchor_right = 0
	joystick_base.anchor_bottom = 1
	joystick_base.offset_left = 60
	joystick_base.offset_top = -280
	joystick_base.offset_right = 280
	joystick_base.offset_bottom = -60
	joystick_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(joystick_base)

	var base_panel := Panel.new()
	base_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	var bs := StyleBoxFlat.new()
	bs.bg_color = Color(0.05, 0.08, 0.12, 0.25)
	bs.border_color = Color(0.5, 0.8, 1.0, 0.35)
	bs.set_border_width_all(2)
	bs.corner_radius_top_left = 110
	bs.corner_radius_top_right = 110
	bs.corner_radius_bottom_left = 110
	bs.corner_radius_bottom_right = 110
	base_panel.add_theme_stylebox_override("panel", bs)
	base_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	joystick_base.add_child(base_panel)

	joystick_knob = Panel.new()
	joystick_knob.size = Vector2(90, 90)
	joystick_knob.position = Vector2(65, 65)
	var ks := StyleBoxFlat.new()
	ks.bg_color = Color(0.7, 0.9, 1.0, 0.35)
	ks.border_color = Color(0.8, 0.95, 1.0, 0.7)
	ks.set_border_width_all(2)
	ks.corner_radius_top_left = 45
	ks.corner_radius_top_right = 45
	ks.corner_radius_bottom_left = 45
	ks.corner_radius_bottom_right = 45
	joystick_knob.add_theme_stylebox_override("panel", ks)
	joystick_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	joystick_base.add_child(joystick_knob)

	var lbl := Label.new()
	lbl.text = "MOVER"
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	lbl.add_theme_font_size_override("font_size", 16)
	lbl.add_theme_color_override("font_color", Color(1,1,1,0.35))
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	joystick_base.add_child(lbl)


func _build_buttons() -> void:
	for def in button_defs:
		var b := Button.new()
		b.text = str(def["label"])
		b.focus_mode = Control.FOCUS_NONE
		b.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		b.offset_left = def["x"]
		b.offset_top = def["y"]
		b.offset_right = def["x"] + def["w"]
		b.offset_bottom = def["y"] + def["h"]
		b.mouse_filter = Control.MOUSE_FILTER_STOP
		var st := StyleBoxFlat.new()
		var c: Color = def["color"]
		st.bg_color = c
		st.border_color = Color(c.r, c.g, c.b, minf(1.0, c.a + 0.25))
		st.set_border_width_all(2)
		st.corner_radius_top_left = 18
		st.corner_radius_top_right = 18
		st.corner_radius_bottom_left = 18
		st.corner_radius_bottom_right = 18
		b.add_theme_stylebox_override("normal", st)
		var sp := st.duplicate()
		sp.bg_color = Color(c.r, c.g, c.b, minf(0.9, c.a + 0.2))
		b.add_theme_stylebox_override("pressed", sp)
		b.add_theme_stylebox_override("hover", st)
		b.add_theme_font_size_override("font_size", 18)
		b.add_theme_color_override("font_color", Color(1,1,1,0.95))
		var action := str(def["action"])
		b.button_down.connect(func(): _press_action(action))
		b.button_up.connect(func(): _release_action(action))
		add_child(b)
		buttons[action] = b

	# extra buttons (mission/sprint)
	_add_small_button("mission_next", "MISION ▶", "ui_accept", -560, -120, 120, 70, Color(1.0,0.8,0.3,0.35))
	_add_small_button("sprint", "CORRER", "sprint", -260, -120, 120, 70, Color(0.5,1.0,0.7,0.35))


func _add_small_button(id: String, label: String, action: String, x: int, y: int, w: int, h: int, color: Color) -> void:
	var b := Button.new()
	b.text = label
	b.focus_mode = Control.FOCUS_NONE
	b.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	b.offset_left = x
	b.offset_top = y
	b.offset_right = x + w
	b.offset_bottom = y + h
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	var st := StyleBoxFlat.new()
	st.bg_color = color
	st.border_color = Color(color.r, color.g, color.b, minf(1.0, color.a + 0.25))
	st.set_border_width_all(2)
	st.corner_radius_top_left = 14
	st.corner_radius_top_right = 14
	st.corner_radius_bottom_left = 14
	st.corner_radius_bottom_right = 14
	b.add_theme_stylebox_override("normal", st)
	var sp := st.duplicate()
	sp.bg_color = Color(color.r, color.g, color.b, minf(0.9, color.a + 0.2))
	b.add_theme_stylebox_override("pressed", sp)
	b.add_theme_stylebox_override("hover", st)
	b.add_theme_font_size_override("font_size", 16)
	b.add_theme_color_override("font_color", Color(1,1,1,0.95))
	b.button_down.connect(func(): _press_action(action))
	b.button_up.connect(func(): _release_action(action))
	add_child(b)
	buttons[action] = b


func _press_action(action: String) -> void:
	if action == "pause":
		if world != null and world.has_method("request_pause_toggle"):
			world.request_pause_toggle()
		return
	if action == "ui_accept":
		if world != null and world.has_method("request_ui_accept"):
			world.request_ui_accept()
		return
	if action == "next_weapon":
		if world != null and world.has_method("request_next_weapon"):
			world.request_next_weapon()
		return
	Input.action_press(action)
	action_pressed.emit(action)


func _release_action(action: String) -> void:
	if action == "pause" or action == "ui_accept":
		return
	Input.action_release(action)
	action_released.emit(action)


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed:
			if _point_in_joystick(t.position) and move_index == -1:
				move_index = t.index
				_update_joystick(t.position)
		else:
			if t.index == move_index:
				move_index = -1
				move_vec = Vector2.ZERO
				_reset_joystick()
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if d.index == move_index:
			_update_joystick(d.position)


func _point_in_joystick(pos: Vector2) -> bool:
	var r := Rect2(joystick_base.global_position, joystick_base.size)
	return r.grow(30).has_point(pos)


func _update_joystick(pos: Vector2) -> void:
	var center := joystick_base.global_position + joystick_base.size * 0.5
	var v := pos - center
	if v.length() > joystick_radius:
		v = v.normalized() * joystick_radius
	joystick_knob.position = (joystick_base.size * 0.5 - joystick_knob.size * 0.5) + v
	move_vec = v / joystick_radius
	_apply_move_actions()


func _reset_joystick() -> void:
	joystick_knob.position = joystick_base.size * 0.5 - joystick_knob.size * 0.5
	_release_move_actions()


func _apply_move_actions() -> void:
	_set_action("move_left", move_vec.x < -0.25)
	_set_action("move_right", move_vec.x > 0.25)
	_set_action("move_forward", move_vec.y < -0.25)
	_set_action("move_back", move_vec.y > 0.25)


func _release_move_actions() -> void:
	for a in ["move_left", "move_right", "move_forward", "move_back"]:
		if Input.is_action_pressed(a):
			Input.action_release(a)


func _set_action(action: String, pressed: bool) -> void:
	if pressed:
		if not Input.is_action_pressed(action):
			Input.action_press(action)
	else:
		if Input.is_action_pressed(action):
			Input.action_release(action)


func set_visible_touch(v: bool) -> void:
	visible = v
	if not v:
		move_index = -1
		move_vec = Vector2.ZERO
		_reset_joystick()
