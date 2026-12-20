class_name TouchControls
extends Control

## Controles táctiles para Android/celular (2 joysticks + botones).

signal action_pressed(action: String)
signal action_released(action: String)

var world: Node = null
var player: Node = null

var joystick_base: Control
var joystick_knob: Control
var joystick_radius := 95.0
var move_index := -1
var move_vec := Vector2.ZERO

var look_base: Control
var look_knob: Control
var look_radius := 95.0
var look_index := -1
var look_vec := Vector2.ZERO

var buttons := {}
var button_defs := [
	{"id":"fire", "label":"DISPARAR", "action":"fire", "x":-270, "y":-290, "w":190, "h":140, "color":Color(1.0,0.28,0.20,0.66)},
	{"id":"aim", "label":"APUNTAR", "action":"aim", "x":-450, "y":-280, "w":150, "h":100, "color":Color(0.25,0.75,1.0,0.52)},
	{"id":"jump", "label":"SALTO/\nFRENO", "action":"jump", "x":-130, "y":-430, "w":130, "h":100, "color":Color(1.0,0.78,0.22,0.52)},
	{"id":"interact", "label":"ENTRAR/\nSALIR", "action":"interact", "x":-470, "y":-410, "w":160, "h":96, "color":Color(0.40,1.0,0.55,0.48)},
	{"id":"reload", "label":"RECARGAR", "action":"reload", "x":-300, "y":-420, "w":140, "h":96, "color":Color(0.90,0.90,1.0,0.40)},
	{"id":"sprint", "label":"CORRER", "action":"sprint", "x":-300, "y":-140, "w":140, "h":76, "color":Color(0.55,1.0,0.70,0.40)},
	{"id":"next_weapon", "label":"ARMA ▶", "action":"next_weapon", "x":-130, "y":-140, "w":130, "h":76, "color":Color(0.85,0.70,1.0,0.42)},
	{"id":"pause", "label":"PAUSA", "action":"pause", "x":-150, "y":20, "w":130, "h":72, "color":Color(1.0,1.0,1.0,0.28)},
]

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_joystick()
	_build_look_joystick()
	_build_buttons()
	visible = false
	set_process(true)


func setup(w: Node) -> void:
	world = w
	player = w.get("player") if w != null else null


func _process(delta: float) -> void:
	if not visible:
		return
	# resolver player tarde (se crea antes del hud en algunos casos)
	if player == null and world != null:
		player = world.get("player")
	if player == null or not is_instance_valid(player):
		return
	# rotar cámara con joystick de mirada
	if look_vec.length() > 0.01:
		var sens := 2.6
		# si apunta, un poco más preciso
		if Input.is_action_pressed("aim"):
			sens = 1.8
		player.camera_yaw = wrapf(player.camera_yaw - look_vec.x * sens * delta, -PI, PI)
		player.camera_pitch = clampf(player.camera_pitch - look_vec.y * sens * delta, -1.15, 0.85)


func _build_joystick() -> void:
	joystick_base = Control.new()
	joystick_base.name = "JoyBase"
	joystick_base.size = Vector2(250, 250)
	joystick_base.anchor_left = 0
	joystick_base.anchor_top = 1
	joystick_base.anchor_right = 0
	joystick_base.anchor_bottom = 1
	joystick_base.offset_left = 45
	joystick_base.offset_top = -310
	joystick_base.offset_right = 295
	joystick_base.offset_bottom = -60
	joystick_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(joystick_base)

	var base_panel := Panel.new()
	base_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	var bs := StyleBoxFlat.new()
	bs.bg_color = Color(0.03, 0.06, 0.10, 0.30)
	bs.border_color = Color(0.45, 0.85, 1.0, 0.50)
	bs.set_border_width_all(3)
	bs.corner_radius_top_left = 125
	bs.corner_radius_top_right = 125
	bs.corner_radius_bottom_left = 125
	bs.corner_radius_bottom_right = 125
	base_panel.add_theme_stylebox_override("panel", bs)
	base_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	joystick_base.add_child(base_panel)

	joystick_knob = Panel.new()
	joystick_knob.size = Vector2(104, 104)
	joystick_knob.position = Vector2(73, 73)
	var ks := StyleBoxFlat.new()
	ks.bg_color = Color(0.55, 0.85, 1.0, 0.45)
	ks.border_color = Color(0.85, 0.96, 1.0, 0.85)
	ks.set_border_width_all(3)
	ks.corner_radius_top_left = 52
	ks.corner_radius_top_right = 52
	ks.corner_radius_bottom_left = 52
	ks.corner_radius_bottom_right = 52
	joystick_knob.add_theme_stylebox_override("panel", ks)
	joystick_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	joystick_base.add_child(joystick_knob)

	var lbl := Label.new()
	lbl.text = "MOVER"
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	lbl.add_theme_font_size_override("font_size", 20)
	lbl.add_theme_color_override("font_color", Color(1,1,1,0.32))
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	joystick_base.add_child(lbl)


func _build_look_joystick() -> void:
	look_base = Control.new()
	look_base.name = "LookBase"
	look_base.size = Vector2(250, 250)
	look_base.anchor_left = 1
	look_base.anchor_top = 1
	look_base.anchor_right = 1
	look_base.anchor_bottom = 1
	look_base.offset_left = -560
	look_base.offset_top = -310
	look_base.offset_right = -310
	look_base.offset_bottom = -60
	look_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(look_base)

	var base_panel := Panel.new()
	base_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	var bs := StyleBoxFlat.new()
	bs.bg_color = Color(0.10, 0.05, 0.04, 0.24)
	bs.border_color = Color(1.0, 0.62, 0.32, 0.48)
	bs.set_border_width_all(3)
	bs.corner_radius_top_left = 125
	bs.corner_radius_top_right = 125
	bs.corner_radius_bottom_left = 125
	bs.corner_radius_bottom_right = 125
	base_panel.add_theme_stylebox_override("panel", bs)
	base_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	look_base.add_child(base_panel)

	look_knob = Panel.new()
	look_knob.size = Vector2(104, 104)
	look_knob.position = Vector2(73, 73)
	var ks := StyleBoxFlat.new()
	ks.bg_color = Color(1.0, 0.70, 0.42, 0.40)
	ks.border_color = Color(1.0, 0.90, 0.75, 0.85)
	ks.set_border_width_all(3)
	ks.corner_radius_top_left = 52
	ks.corner_radius_top_right = 52
	ks.corner_radius_bottom_left = 52
	ks.corner_radius_bottom_right = 52
	look_knob.add_theme_stylebox_override("panel", ks)
	look_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	look_base.add_child(look_knob)

	var lbl := Label.new()
	lbl.text = "MIRAR"
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	lbl.add_theme_font_size_override("font_size", 20)
	lbl.add_theme_color_override("font_color", Color(1,1,1,0.32))
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	look_base.add_child(lbl)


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
		st.border_color = Color(minf(1.0,c.r+0.25), minf(1.0,c.g+0.25), minf(1.0,c.b+0.25), minf(1.0, c.a + 0.25))
		st.set_border_width_all(2)
		st.corner_radius_top_left = 20
		st.corner_radius_top_right = 20
		st.corner_radius_bottom_left = 20
		st.corner_radius_bottom_right = 20
		b.add_theme_stylebox_override("normal", st)
		var sp := st.duplicate()
		sp.bg_color = Color(minf(1.0,c.r+0.08), minf(1.0,c.g+0.08), minf(1.0,c.b+0.08), minf(0.95, c.a + 0.2))
		b.add_theme_stylebox_override("pressed", sp)
		b.add_theme_stylebox_override("hover", st)
		b.add_theme_font_size_override("font_size", 20)
		b.add_theme_color_override("font_color", Color(1,1,1,0.96))
		var action := str(def["action"])
		b.button_down.connect(func(): _press_action(action))
		b.button_up.connect(func(): _release_action(action))
		b.button_exited.connect(func(): _release_action(action))
		add_child(b)
		buttons[action] = b

	# botón misión/aceptar pequeño
	_add_small_button("mission_next", "OK", "ui_accept", -620, -120, 110, 68, Color(1.0,0.85,0.3,0.42))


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
	sp.bg_color = Color(color.r, color.g, color.b, minf(0.95, color.a + 0.2))
	b.add_theme_stylebox_override("pressed", sp)
	b.add_theme_stylebox_override("hover", st)
	b.add_theme_font_size_override("font_size", 18)
	b.add_theme_color_override("font_color", Color(1,1,1,0.95))
	b.button_down.connect(func(): _press_action(action))
	b.button_up.connect(func(): _release_action(action))
	b.button_exited.connect(func(): _release_action(action))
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
	if not InputMap.has_action(action):
		return
	Input.action_press(action)
	# salto también activa freno de mano en auto
	if action == "jump" and InputMap.has_action("brake"):
		Input.action_press("brake")
	action_pressed.emit(action)


func _release_action(action: String) -> void:
	if action == "pause" or action == "ui_accept" or action == "next_weapon":
		return
	if not InputMap.has_action(action):
		return
	Input.action_release(action)
	if action == "jump" and InputMap.has_action("brake") and Input.is_action_pressed("brake"):
		Input.action_release("brake")
	action_released.emit(action)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed:
			if _point_in_base(joystick_base, t.position) and move_index == -1:
				move_index = t.index
				_update_joystick(t.position)
				accept_event()
			elif _point_in_base(look_base, t.position) and look_index == -1:
				look_index = t.index
				_update_look(t.position)
				accept_event()
		else:
			if t.index == move_index:
				move_index = -1
				move_vec = Vector2.ZERO
				_reset_joystick()
				accept_event()
			elif t.index == look_index:
				look_index = -1
				look_vec = Vector2.ZERO
				_reset_look()
				accept_event()
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if d.index == move_index:
			_update_joystick(d.position)
			accept_event()
		elif d.index == look_index:
			_update_look(d.position)
			accept_event()


func _point_in_base(base: Control, pos: Vector2) -> bool:
	var r := Rect2(base.global_position, base.size)
	return r.grow(35).has_point(pos)


func _update_joystick(pos: Vector2) -> void:
	var center := joystick_base.global_position + joystick_base.size * 0.5
	var v := pos - center
	if v.length() > joystick_radius:
		v = v.normalized() * joystick_radius
	joystick_knob.position = (joystick_base.size * 0.5 - joystick_knob.size * 0.5) + v
	move_vec = v / joystick_radius
	_apply_move_actions()


func _update_look(pos: Vector2) -> void:
	var center := look_base.global_position + look_base.size * 0.5
	var v := pos - center
	if v.length() > look_radius:
		v = v.normalized() * look_radius
	look_knob.position = (look_base.size * 0.5 - look_knob.size * 0.5) + v
	look_vec = v / look_radius


func _reset_joystick() -> void:
	joystick_knob.position = joystick_base.size * 0.5 - joystick_knob.size * 0.5
	_release_move_actions()


func _reset_look() -> void:
	look_knob.position = look_base.size * 0.5 - look_knob.size * 0.5


func _apply_move_actions() -> void:
	_set_action("left", move_vec.x < -0.25)
	_set_action("right", move_vec.x > 0.25)
	_set_action("forward", move_vec.y < -0.25)
	_set_action("back", move_vec.y > 0.25)


func _release_move_actions() -> void:
	for a in ["left", "right", "forward", "back"]:
		if InputMap.has_action(a) and Input.is_action_pressed(a):
			Input.action_release(a)


func _set_action(action: String, pressed: bool) -> void:
	if not InputMap.has_action(action):
		return
	if pressed:
		if not Input.is_action_pressed(action):
			Input.action_press(action)
	else:
		if Input.is_action_pressed(action):
			Input.action_release(action)


func set_visible_touch(v: bool) -> void:
	visible = v
	set_process(v)
	if not v:
		move_index = -1
		move_vec = Vector2.ZERO
		look_index = -1
		look_vec = Vector2.ZERO
		_reset_joystick()
		_reset_look()
		# soltar acciones por seguridad
		for a in ["fire","aim","jump","brake","reload","interact","sprint","left","right","forward","back"]:
			if InputMap.has_action(a) and Input.is_action_pressed(a):
				Input.action_release(a)
