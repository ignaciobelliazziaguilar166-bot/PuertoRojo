class_name Hud
extends CanvasLayer

## Interfaz completa: HUD, minimapa, estrellas de busqueda, menus y pantallas.

var world: Node = null
var player: Player = null

var root: Control
var gameplay: Control
var title_screen: Control
var pause_screen: Control
var end_screen: Control

var minimap: Minimap
var crosshair: Crosshair
var wanted_stars: WantedStars
var damage_rect: ColorRect
var damage_mat: ShaderMaterial
var damage_intensity := 0.0

var health_fill: ColorRect
var health_value: Label
var armor_fill: ColorRect
var armor_value: Label
var health_back: ColorRect
var armor_back: ColorRect

var objective_label: Label
var progress_label: Label
var mission_panel: Panel

var weapon_name: Label
var ammo_mag: Label
var ammo_reserve: Label
var slot_labels: Array[Label] = []
var reload_bg: ColorRect
var reload_fill: ColorRect
var reload_label: Label

var speed_number: Label
var speed_panel: Control

var prompt_label: Label
var message_label: Label
var message_tween: Tween
var feed_box: VBoxContainer

var title_enter: Label
var title_mode: Label
var title_time := 0.0
var selected_mode := "story"
var update_label: Label
var touch: Node = null
var update_button: Button = null
var latest_version := ""
var update_panel: Control = null
var end_title: Label
var end_sub: Label
var end_stats: Label
var end_enter: Label
var end_time := 0.0
var paused_label: Label

var wanted_count := -1
var cached_health := -1.0
var cached_armor := -1.0
var cached_mag := -1
var cached_reserve := -1
var cached_weapon := ""
var cached_prompt := ""
var cached_speed := -1

const CYAN := Color(0.35, 0.88, 1.0)
const GOLD := Color(1.0, 0.76, 0.24)
const RED := Color(1.0, 0.24, 0.2)
const WHITE := Color(0.93, 0.96, 1.0)
const DIM := Color(0.62, 0.68, 0.76)


func _ready() -> void:
	layer = 3
	process_mode = Node.PROCESS_MODE_ALWAYS
	root = Control.new()
	root.name = "Root"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_build_gameplay()
	_build_title()
	_build_pause()
	_build_end()
	_build_touch_controls()
	_ignore_mouse(root)
	gameplay.visible = false
	title_screen.visible = true


func setup(w: Node, p: Player) -> void:
	world = w
	player = p
	minimap.world = w
	minimap.player = p
	if touch != null and touch.has_method("setup"):
		touch.setup(w)
	_apply_mobile_labels()


## El HUD procesa siempre (incluso en pausa), asi que reenvia las teclas de
## menu al mundo para que se puedan usar aunque el juego este congelado.
func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		if not event.pressed or event.echo:
			return
	elif event is InputEventMouseButton:
		if not event.pressed:
			return
	else:
		return
	if world != null and world.has_method("handle_menu_event"):
		world.handle_menu_event(event)


# ---------------------------------------------------------------- construccion

func _build_gameplay() -> void:
	gameplay = Control.new()
	gameplay.name = "Gameplay"
	gameplay.set_anchors_preset(Control.PRESET_FULL_RECT)
	gameplay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(gameplay)

	# vineta de dano
	damage_rect = ColorRect.new()
	damage_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	damage_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	damage_mat = ShaderMaterial.new()
	damage_mat.shader = load("res://shaders/damage.gdshader")
	damage_mat.set_shader_parameter("intensity", 0.0)
	damage_rect.material = damage_mat
	gameplay.add_child(damage_rect)

	# panel de objetivo
	mission_panel = Panel.new()
	_set_rect(mission_panel, 0, 0, 0, 0, 28, 24, 420, 132)
	var ms := _panel_style(Color(0.015, 0.025, 0.04, 0.78), Color(CYAN.r, CYAN.g, CYAN.b, 0.5))
	mission_panel.add_theme_stylebox_override("panel", ms)
	gameplay.add_child(mission_panel)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_bottom", 10)
	mission_panel.add_child(margin)
	var mv := VBoxContainer.new()
	mv.add_theme_constant_override("separation", 2)
	margin.add_child(mv)
	var head := _label("OBJETIVO", Lib.FONT_BOLD, 15, CYAN)
	head.add_theme_constant_override("outline_size", 4)
	mv.add_child(head)
	objective_label = _label("", Lib.FONT_BOLD, 20, WHITE)
	objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	objective_label.custom_minimum_size = Vector2(340, 0)
	mv.add_child(objective_label)
	progress_label = _label("", Lib.FONT_MEDIUM, 17, GOLD)
	mv.add_child(progress_label)

	# minimapa
	minimap = Minimap.new()
	_set_rect(minimap, 1, 0, 1, 0, -240, 24, -28, 236)
	gameplay.add_child(minimap)
	var mm_head := _label("PUERTO ROJO", Lib.FONT_BOLD, 15, Color(CYAN.r, CYAN.g, CYAN.b, 0.8))
	mm_head.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_set_rect(mm_head, 1, 0, 1, 0, -240, 2, -28, 22)
	gameplay.add_child(mm_head)

	# estrellas
	wanted_stars = WantedStars.new()
	_set_rect(wanted_stars, 1, 0, 1, 0, -178, 244, -28, 276)
	gameplay.add_child(wanted_stars)

	# barras de vida / chaleco
	var stats := Control.new()
	_set_rect(stats, 0, 1, 0, 1, 28, -122, 380, -26)
	gameplay.add_child(stats)

	var hp_lab := _label("VIDA", Lib.FONT_BOLD, 15, Color(0.65, 1.0, 0.7, 0.95))
	hp_lab.position = Vector2(0, 0)
	stats.add_child(hp_lab)
	health_value = _label("100", Lib.FONT_BOLD, 17, WHITE)
	health_value.position = Vector2(300, 0)
	health_value.size = Vector2(48, 20)
	health_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	stats.add_child(health_value)
	health_back = ColorRect.new()
	health_back.color = Color(0.02, 0.03, 0.04, 0.8)
	health_back.position = Vector2(0, 20)
	health_back.size = Vector2(348, 15)
	stats.add_child(health_back)
	health_fill = ColorRect.new()
	health_fill.color = Color(0.24, 0.92, 0.42)
	health_fill.position = Vector2(0, 20)
	health_fill.size = Vector2(348, 15)
	stats.add_child(health_fill)
	var hp_border := Panel.new()
	hp_border.position = Vector2(0, 20)
	hp_border.size = Vector2(348, 15)
	var hps := _panel_style(Color(0, 0, 0, 0), Color(0.4, 0.95, 0.6, 0.45), 2, 1)
	hp_border.add_theme_stylebox_override("panel", hps)
	stats.add_child(hp_border)

	var ar_lab := _label("CHALECO", Lib.FONT_BOLD, 15, Color(0.55, 0.78, 1.0, 0.95))
	ar_lab.position = Vector2(0, 46)
	stats.add_child(ar_lab)
	armor_value = _label("40", Lib.FONT_BOLD, 17, WHITE)
	armor_value.position = Vector2(300, 46)
	armor_value.size = Vector2(48, 20)
	armor_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	stats.add_child(armor_value)
	armor_back = ColorRect.new()
	armor_back.color = Color(0.02, 0.03, 0.04, 0.8)
	armor_back.position = Vector2(0, 66)
	armor_back.size = Vector2(348, 11)
	stats.add_child(armor_back)
	armor_fill = ColorRect.new()
	armor_fill.color = Color(0.26, 0.6, 1.0)
	armor_fill.position = Vector2(0, 66)
	armor_fill.size = Vector2(348 * 0.4, 11)
	stats.add_child(armor_fill)
	var ar_border := Panel.new()
	ar_border.position = Vector2(0, 66)
	ar_border.size = Vector2(348, 11)
	ar_border.add_theme_stylebox_override("panel", _panel_style(Color(0, 0, 0, 0), Color(0.4, 0.65, 1.0, 0.4), 2, 1))
	stats.add_child(ar_border)

	# panel de arma
	var wp := Panel.new()
	_set_rect(wp, 1, 1, 1, 1, -332, -138, -28, -26)
	wp.add_theme_stylebox_override("panel", _panel_style(Color(0.015, 0.025, 0.04, 0.78), Color(CYAN.r, CYAN.g, CYAN.b, 0.4)))
	gameplay.add_child(wp)
	weapon_name = _label("PISTOLA", Lib.FONT_BOLD, 22, CYAN)
	weapon_name.position = Vector2(18, 10)
	wp.add_child(weapon_name)
	ammo_mag = _label("12", Lib.FONT_TITLE, 50, WHITE)
	ammo_mag.position = Vector2(16, 32)
	wp.add_child(ammo_mag)
	ammo_reserve = _label("/ 60", Lib.FONT_MEDIUM, 22, DIM)
	ammo_reserve.position = Vector2(88, 60)
	wp.add_child(ammo_reserve)

	for i in range(4):
		var slot := _label(str(i + 1), Lib.FONT_BOLD, 17, Color(1, 1, 1, 0.35))
		slot.position = Vector2(18 + i * 34, 92)
		slot.custom_minimum_size = Vector2(22, 22)
		slot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var box := Panel.new()
		box.position = Vector2(14 + i * 34, 89)
		box.size = Vector2(28, 26)
		box.add_theme_stylebox_override("panel", _panel_style(Color(0.06, 0.08, 0.1, 0.75), Color(1, 1, 1, 0.12), 3, 1))
		wp.add_child(box)
		wp.add_child(slot)
		slot_labels.append(slot)

	reload_bg = ColorRect.new()
	reload_bg.color = Color(0.02, 0.02, 0.03, 0.85)
	reload_bg.position = Vector2(158, 92)
	reload_bg.size = Vector2(142, 7)
	reload_bg.visible = false
	wp.add_child(reload_bg)
	reload_fill = ColorRect.new()
	reload_fill.color = GOLD
	reload_fill.position = Vector2(158, 92)
	reload_fill.size = Vector2(0, 7)
	reload_fill.visible = false
	wp.add_child(reload_fill)
	reload_label = _label("RECARGANDO", Lib.FONT_BOLD, 13, GOLD)
	reload_label.position = Vector2(158, 104)
	reload_label.visible = false
	wp.add_child(reload_label)

	# velocimetro
	speed_panel = Control.new()
	_set_rect(speed_panel, 0.5, 1, 0.5, 1, -110, -132, 110, -34)
	gameplay.add_child(speed_panel)
	speed_number = _label("0", Lib.FONT_TITLE, 62, WHITE)
	speed_number.position = Vector2(0, 0)
	speed_number.size = Vector2(170, 70)
	speed_number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	speed_number.add_theme_constant_override("outline_size", 8)
	speed_number.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	speed_panel.add_child(speed_number)
	var unit := _label("KM/H", Lib.FONT_BOLD, 17, CYAN)
	unit.position = Vector2(172, 40)
	speed_panel.add_child(unit)
	speed_panel.visible = false

	# aviso de interaccion
	prompt_label = _label("", Lib.FONT_BOLD, 21, GOLD)
	_set_rect(prompt_label, 0, 1, 1, 1, 200, -196, -200, -164)
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_label.add_theme_constant_override("outline_size", 7)
	prompt_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	gameplay.add_child(prompt_label)

	# mensaje central
	message_label = _label("", Lib.FONT_TITLE, 34, WHITE)
	_set_rect(message_label, 0, 0, 1, 0, 180, 150, -180, 202)
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message_label.add_theme_constant_override("outline_size", 10)
	message_label.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.04, 0.9))
	message_label.modulate.a = 0.0
	gameplay.add_child(message_label)

	# feed de bajas
	feed_box = VBoxContainer.new()
	_set_rect(feed_box, 0, 0, 1, 0, 380, 210, -380, 330)
	feed_box.alignment = BoxContainer.ALIGNMENT_BEGIN
	feed_box.add_theme_constant_override("separation", 2)
	gameplay.add_child(feed_box)

	# mira
	crosshair = Crosshair.new()
	crosshair.set_anchors_preset(Control.PRESET_FULL_RECT)
	gameplay.add_child(crosshair)


func _build_title() -> void:
	title_screen = Control.new()
	title_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	title_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(title_screen)

	# fondo con captura del juego (más bonito)
	var bg_tex := TextureRect.new()
	bg_tex.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var tex = load("res://assets/screenshots/screenshot_2.png")
	if tex == null:
		tex = load("res://assets/screenshots/screenshot_1.png")
	bg_tex.texture = tex
	bg_tex.modulate = Color(0.55, 0.58, 0.72, 1.0)
	title_screen.add_child(bg_tex)

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.01, 0.01, 0.03, 0.40)
	title_screen.add_child(bg)
	# degradado superior/inferior para look más bonito
	var top := ColorRect.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_bottom = 320
	top.color = Color(0.0, 0.0, 0.0, 0.62)
	title_screen.add_child(top)
	var bottom := ColorRect.new()
	bottom.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_top = -320
	bottom.color = Color(0.0, 0.0, 0.0, 0.72)
	title_screen.add_child(bottom)
	var top_line := ColorRect.new()
	top_line.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_line.offset_bottom = 3
	top_line.color = Color(CYAN.r, CYAN.g, CYAN.b, 0.35)
	title_screen.add_child(top_line)
	var bottom_line := ColorRect.new()
	bottom_line.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom_line.offset_top = -3
	bottom_line.color = Color(RED.r, RED.g, RED.b, 0.35)
	title_screen.add_child(bottom_line)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	title_screen.add_child(center)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 6)
	center.add_child(v)

	var title_row := HBoxContainer.new()
	title_row.alignment = BoxContainer.ALIGNMENT_CENTER
	title_row.add_theme_constant_override("separation", 22)
	v.add_child(title_row)
	var t1 := _label("PUERTO", Lib.FONT_TITLE, 132, WHITE)
	t1.add_theme_constant_override("outline_size", 2)
	t1.add_theme_color_override("font_outline_color", Color(0.35, 0.88, 1.0, 0.35))
	t1.add_theme_color_override("font_shadow_color", Color(0.35, 0.88, 1.0, 0.35))
	t1.add_theme_constant_override("shadow_offset_x", 0)
	t1.add_theme_constant_override("shadow_offset_y", 0)
	title_row.add_child(t1)
	var t2 := _label("ROJO", Lib.FONT_TITLE, 132, Color(1.0, 0.18, 0.2))
	t2.add_theme_constant_override("outline_size", 2)
	t2.add_theme_color_override("font_outline_color", Color(1.0, 0.1, 0.15, 0.55))
	t2.add_theme_color_override("font_shadow_color", Color(1.0, 0.1, 0.15, 0.5))
	t2.add_theme_constant_override("shadow_offset_x", 0)
	t2.add_theme_constant_override("shadow_offset_y", 0)
	title_row.add_child(t2)

	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(760, 2)
	rule.color = Color(CYAN.r, CYAN.g, CYAN.b, 0.55)
	var rule_center := CenterContainer.new()
	rule_center.add_child(rule)
	v.add_child(rule_center)

	var subtitle := _label("ACCIÓN NOCTURNA EN LA CIUDAD QUE NUNCA DUERME", Lib.FONT_BOLD, 19, Color(0.7, 0.78, 0.9))
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(subtitle)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 22)
	v.add_child(spacer)

	var controls := PanelContainer.new()
	controls.custom_minimum_size = Vector2(760, 0)
	var cs := _panel_style(Color(0.015, 0.025, 0.04, 0.82), Color(CYAN.r, CYAN.g, CYAN.b, 0.35), 10, 1)
	cs.content_margin_left = 26
	cs.content_margin_right = 26
	cs.content_margin_top = 16
	cs.content_margin_bottom = 16
	controls.add_theme_stylebox_override("panel", cs)
	v.add_child(controls)
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 3)
	controls.add_child(cv)
	_control_row(cv, "CELULAR", "Joystick izquierdo: moverte / manejar")
	_control_row(cv, "CELULAR", "Joystick derecho: mirar y apuntar")
	_control_row(cv, "CELULAR", "Botones: disparar, apuntar, saltar, entrar/salir")
	_control_row(cv, "PC", "WASD mover · Ratón mirar · Clic disparar")
	_control_row(cv, "PC", "F entrar/salir · R recargar · ESPACIO saltar/freno")

	var spacer2 := Control.new()
	spacer2.custom_minimum_size = Vector2(0, 18)
	v.add_child(spacer2)

	title_mode = _label("MODO:  HISTORIA   <   >   MODO LIBRE", Lib.FONT_BOLD, 24, WHITE)
	title_mode.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_mode.add_theme_constant_override("outline_size", 6)
	title_mode.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	v.add_child(title_mode)

	var mode_hint := _label("FLECHAS IZQ/DER para cambiar modo  ·  ENTER para empezar", Lib.FONT_MEDIUM, 15, Color(0.72,0.8,0.9))
	mode_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(mode_hint)

	title_enter = _label("PULSA  ENTER  PARA JUGAR", Lib.FONT_TITLE, 30, GOLD)
	title_enter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_enter.add_theme_constant_override("outline_size", 6)
	title_enter.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	v.add_child(title_enter)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 16)
	v.add_child(btn_row)
	var play_btn := _make_menu_button("JUGAR", Color(1.0,0.74,0.2,0.92), 280, 64)
	play_btn.pressed.connect(_on_title_play_pressed)
	btn_row.add_child(play_btn)
	var mode_btn := _make_menu_button("CAMBIAR MODO", Color(0.35,0.88,1.0,0.85), 260, 64)
	mode_btn.pressed.connect(_on_title_mode_pressed)
	btn_row.add_child(mode_btn)
	var quit_btn := _make_menu_button("SALIR", Color(1.0,0.35,0.35,0.8), 180, 64)
	quit_btn.pressed.connect(_on_title_quit_pressed)
	btn_row.add_child(quit_btn)

	update_label = _label("", Lib.FONT_BOLD, 16, Color(1.0, 0.8, 0.3))
	update_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	update_label.visible = false
	v.add_child(update_label)

	# ventana de actualización
	var upd_panel := PanelContainer.new()
	upd_panel.name = "UpdatePanel"
	upd_panel.visible = false
	var us := _panel_style(Color(0.06,0.12,0.08,0.96), Color(0.4,1.0,0.6,0.7), 10, 2)
	us.content_margin_left = 20
	us.content_margin_right = 20
	us.content_margin_top = 14
	us.content_margin_bottom = 14
	upd_panel.add_theme_stylebox_override("panel", us)
	v.add_child(upd_panel)
	var uv := VBoxContainer.new()
	uv.add_theme_constant_override("separation", 8)
	upd_panel.add_child(uv)
	update_label = _label("ACTUALIZACIÓN DISPONIBLE", Lib.FONT_BOLD, 20, Color(0.7,1.0,0.7))
	update_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	update_label.visible = true
	uv.add_child(update_label)
	var urow := HBoxContainer.new()
	urow.alignment = BoxContainer.ALIGNMENT_CENTER
	urow.add_theme_constant_override("separation", 10)
	uv.add_child(urow)
	update_button = _make_menu_button("DESCARGAR APK", Color(0.4,1.0,0.6,0.95), 260, 52)
	update_button.pressed.connect(_on_update_pressed)
	urow.add_child(update_button)
	var later := _make_menu_button("MÁS TARDE", Color(0.8,0.8,0.85,0.8), 180, 52)
	later.pressed.connect(func(): upd_panel.visible = false)
	urow.add_child(later)
	update_panel = upd_panel

	var credit := _label("GODOT 4.4  ·  CIUDAD, VEHÍCULOS Y EFECTOS 100% PROCEDURALES", Lib.FONT_MEDIUM, 13, Color(0.5, 0.56, 0.65))
	credit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(credit)


func _build_pause() -> void:
	pause_screen = Control.new()
	pause_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pause_screen.visible = false
	root.add_child(pause_screen)
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.006, 0.008, 0.014, 0.72)
	pause_screen.add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_screen.add_child(center)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 10)
	center.add_child(v)
	var t := _label("PAUSA", Lib.FONT_TITLE, 92, WHITE)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_color_override("font_shadow_color", Color(0.35, 0.88, 1.0, 0.3))
	t.add_theme_constant_override("shadow_offset_x", 0)
	t.add_theme_constant_override("shadow_offset_y", 0)
	v.add_child(t)
	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(420, 2)
	rule.color = Color(CYAN.r, CYAN.g, CYAN.b, 0.45)
	var rc := CenterContainer.new()
	rc.add_child(rule)
	v.add_child(rc)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 10)
	v.add_child(spacer)
	_menu_row(v, "ESC / TOQUE", "CONTINUAR")
	_menu_row(v, "R", "REINICIAR PARTIDA")
	_menu_row(v, "Q", "SALIR DEL JUEGO")
	var pbtn := HBoxContainer.new()
	pbtn.alignment = BoxContainer.ALIGNMENT_CENTER
	pbtn.add_theme_constant_override("separation", 14)
	v.add_child(pbtn)
	var resume := _make_menu_button("CONTINUAR", Color(0.35,0.88,1.0,0.85), 220, 58)
	resume.pressed.connect(_on_pause_resume_pressed)
	pbtn.add_child(resume)
	var restart := _make_menu_button("REINICIAR", Color(1.0,0.74,0.2,0.9), 220, 58)
	restart.pressed.connect(_on_pause_restart_pressed)
	pbtn.add_child(restart)


func _build_end() -> void:
	end_screen = Control.new()
	end_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	end_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	end_screen.visible = false
	root.add_child(end_screen)
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.006, 0.008, 0.014, 0.8)
	end_screen.add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	end_screen.add_child(center)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 8)
	center.add_child(v)
	end_title = _label("MISIÓN COMPLETADA", Lib.FONT_TITLE, 86, GOLD)
	end_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	end_title.add_theme_constant_override("outline_size", 4)
	end_title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	v.add_child(end_title)
	end_sub = _label("", Lib.FONT_BOLD, 20, Color(0.75, 0.82, 0.9))
	end_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(end_sub)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 16)
	v.add_child(spacer)
	var stats_panel := PanelContainer.new()
	stats_panel.custom_minimum_size = Vector2(520, 0)
	var sp := _panel_style(Color(0.015, 0.025, 0.04, 0.82), Color(CYAN.r, CYAN.g, CYAN.b, 0.35), 8, 1)
	sp.content_margin_left = 30
	sp.content_margin_right = 30
	sp.content_margin_top = 18
	sp.content_margin_bottom = 18
	stats_panel.add_theme_stylebox_override("panel", sp)
	v.add_child(stats_panel)
	end_stats = _label("", Lib.FONT_BOLD, 20, WHITE)
	end_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	end_stats.add_theme_constant_override("line_spacing", 10)
	stats_panel.add_child(end_stats)
	var spacer2 := Control.new()
	spacer2.custom_minimum_size = Vector2(0, 18)
	v.add_child(spacer2)
	end_enter = _label("ENTER  PARA REINICIAR       ·       Q  PARA SALIR", Lib.FONT_BOLD, 21, GOLD)
	end_enter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	end_enter.add_theme_constant_override("outline_size", 5)
	end_enter.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	v.add_child(end_enter)
	var erow := HBoxContainer.new()
	erow.alignment = BoxContainer.ALIGNMENT_CENTER
	erow.add_theme_constant_override("separation", 14)
	v.add_child(erow)
	var rb := _make_menu_button("REINICIAR", Color(1.0,0.74,0.2,0.9), 240, 60)
	rb.pressed.connect(_on_pause_restart_pressed)
	erow.add_child(rb)
	var qb := _make_menu_button("SALIR", Color(1.0,0.35,0.35,0.8), 180, 60)
	qb.pressed.connect(_on_title_quit_pressed)
	erow.add_child(qb)


# --------------------------------------------------------------------- proceso

func _process(delta: float) -> void:
	title_time += delta
	end_time += delta
	if title_enter != null and title_screen.visible:
		title_enter.modulate.a = 0.55 + 0.45 * sin(title_time * 4.0)
	if end_enter != null and end_screen.visible:
		end_enter.modulate.a = 0.6 + 0.4 * sin(end_time * 4.0)

	damage_intensity = maxf(0.0, damage_intensity - delta * 1.3)
	var base_damage := 0.0
	if player != null and is_instance_valid(player) and player.health < 40.0 and not player.dead:
		base_damage = (0.13 + sin(title_time * 5.0) * 0.04) * (1.0 - player.health / 40.0)
	damage_mat.set_shader_parameter("intensity", clampf(maxf(damage_intensity, base_damage), 0.0, 1.0))

	if player == null or not is_instance_valid(player):
		return

	# vida y chaleco
	if absf(player.health - cached_health) > 0.05:
		cached_health = player.health
		var r := clampf(player.health / 100.0, 0.0, 1.0)
		health_fill.size.x = health_back.size.x * r
		health_fill.color = Color(0.24, 0.92, 0.42).lerp(Color(1.0, 0.22, 0.16), 1.0 - r)
		health_value.text = str(int(ceil(player.health)))
	if absf(player.armor - cached_armor) > 0.05:
		cached_armor = player.armor
		var r := clampf(player.armor / 100.0, 0.0, 1.0)
		armor_fill.size.x = armor_back.size.x * r
		armor_value.text = str(int(ceil(player.armor)))

	# arma
	if player.get_weapon_name() != cached_weapon:
		cached_weapon = player.get_weapon_name()
		weapon_name.text = cached_weapon
	if player.get_mag() != cached_mag or player.get_reserve() != cached_reserve:
		cached_mag = player.get_mag()
		cached_reserve = player.get_reserve()
		ammo_mag.text = str(cached_mag)
		ammo_reserve.text = "/  %d" % cached_reserve
		ammo_mag.add_theme_color_override("font_color", RED if cached_mag <= int(player.weapon_defs[player.current_weapon]["mag"]) / 4 else WHITE)
	for i in range(slot_labels.size()):
		slot_labels[i].add_theme_color_override("font_color", GOLD if i == player.current_weapon else Color(1, 1, 1, 0.32))

	var rp := player.get_reload_progress()
	if rp >= 0.0:
		reload_bg.visible = true
		reload_fill.visible = true
		reload_label.visible = true
		reload_fill.size.x = reload_bg.size.x * rp
	else:
		reload_bg.visible = false
		reload_fill.visible = false
		reload_label.visible = false

	# mira y velocidad
	crosshair.spread = player.crosshair_spread
	crosshair.hostile = player.hostile_under_crosshair
	crosshair.reload = rp
	var driving := player.driving != null
	speed_panel.visible = driving
	if driving:
		var kmh := int(round(player.get_speed_kmh()))
		if kmh != cached_speed:
			cached_speed = kmh
			speed_number.text = str(kmh)

	# estrellas de busqueda
	var stars := 0
	if world != null and "wanted_stars" in world:
		stars = int(world.wanted_stars)
	if stars != wanted_count:
		wanted_count = stars
		wanted_stars.count = stars
		wanted_stars.flash()
	if stars > 0:
		wanted_stars.visible = true


# ------------------------------------------------------------------- API HUD

func set_objective(text: String) -> void:
	if objective_label != null:
		objective_label.text = text


func set_progress(text: String) -> void:
	if progress_label != null:
		progress_label.text = text


func set_wanted(stars: int) -> void:
	wanted_count = stars
	wanted_stars.count = stars
	wanted_stars.flash()


func message(text: String, duration := 2.6) -> void:
	if message_label == null:
		return
	if message_tween != null and message_tween.is_valid():
		message_tween.kill()
	message_label.text = text
	message_label.modulate.a = 1.0
	message_label.scale = Vector2(0.94, 0.94)
	message_tween = create_tween()
	message_tween.tween_property(message_label, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	message_tween.tween_interval(duration)
	message_tween.tween_property(message_label, "modulate:a", 0.0, 0.5)


func add_feed(text: String, color := WHITE) -> void:
	if feed_box == null:
		return
	var l := _label(text, Lib.FONT_BOLD, 17, color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_constant_override("outline_size", 5)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	feed_box.add_child(l)
	while feed_box.get_child_count() > 4:
		var old := feed_box.get_child(0)
		feed_box.remove_child(old)
		old.queue_free()
	var tw := l.create_tween()
	tw.tween_interval(3.6)
	tw.tween_property(l, "modulate:a", 0.0, 0.5)
	tw.tween_callback(l.queue_free)


func show_prompt(text: String) -> void:
	if text == cached_prompt:
		return
	cached_prompt = text
	if prompt_label != null:
		prompt_label.text = text


func damage_flash(intensity: float) -> void:
	damage_intensity = maxf(damage_intensity, clampf(intensity, 0.0, 1.0))


func show_hitmarker(killed: bool) -> void:
	if crosshair != null:
		crosshair.register_hit(killed)
	if killed:
		Sfx.play_2d(self, "hit", -9.0, 0.72)
	else:
		Sfx.play_2d(self, "hit", -14.0, 1.06)


func set_weapon_flash() -> void:
	if weapon_name == null:
		return
	weapon_name.modulate = Color(1.8, 1.8, 1.8, 1.0)
	var tw := create_tween()
	tw.tween_property(weapon_name, "modulate", Color.WHITE, 0.25)


func set_driving(driving: bool) -> void:
	if speed_panel != null:
		speed_panel.visible = driving


func show_title(visible: bool) -> void:
	title_screen.visible = visible
	gameplay.visible = not visible
	if visible:
		title_time = 0.0
	if touch != null and touch.has_method("set_visible_touch"):
		touch.set_visible_touch(false)
	_apply_mobile_labels()


func set_mode_selection(mode: String) -> void:
	selected_mode = mode
	if title_mode == null:
		return
	if mode == "free":
		title_mode.text = "MODO:  HISTORIA      [ MODO LIBRE ]"
		title_mode.add_theme_color_override("font_color", CYAN)
	else:
		title_mode.text = "MODO:  [ HISTORIA ]      MODO LIBRE"
		title_mode.add_theme_color_override("font_color", GOLD)
	_apply_mobile_labels()


func show_pause(visible: bool) -> void:
	pause_screen.visible = visible
	if touch != null and touch.has_method("set_visible_touch"):
		touch.set_visible_touch(not visible and gameplay.visible and _is_mobile_runtime())


func show_end(victory: bool, stats: Dictionary) -> void:
	end_screen.visible = true
	end_time = 0.0
	gameplay.visible = false
	if touch != null and touch.has_method("set_visible_touch"):
		touch.set_visible_touch(false)
	if victory:
		end_title.text = "MISIÓN COMPLETADA"
		end_title.add_theme_color_override("font_color", GOLD)
		end_sub.text = "Lograste escapar de Puerto Rojo. La banda no olvidará tu nombre."
	else:
		end_title.text = "HAS CAÍDO"
		end_title.add_theme_color_override("font_color", RED)
		end_sub.text = "La ciudad cobró su precio. Vuelve a intentarlo."
	var mins := int(stats.get("time", 0.0)) / 60
	var secs := int(stats.get("time", 0.0)) % 60
	end_stats.text = "TIEMPO  %02d:%02d\nTENIENTES ELIMINADOS  %d / 3\nBAJAS TOTALES  %d\nNIVEL DE BÚSQUEDA MÁXIMO  %d" % [
		mins, secs, int(stats.get("lieutenants", 0)), int(stats.get("kills", 0)), int(stats.get("max_wanted", 0)),
	]


# ------------------------------------------------------------------- helpers

func _label(text: String, font: Font, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.55))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _set_rect(c: Control, al: float, at: float, ar: float, ab: float, l: float, t: float, r: float, b: float) -> void:
	c.anchor_left = al
	c.anchor_top = at
	c.anchor_right = ar
	c.anchor_bottom = ab
	c.offset_left = l
	c.offset_top = t
	c.offset_right = r
	c.offset_bottom = b


func _panel_style(bg: Color, border: Color, radius := 6, width := 1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.border_width_left = width
	s.border_width_right = width
	s.border_width_top = width
	s.border_width_bottom = width
	s.corner_radius_top_left = radius
	s.corner_radius_top_right = radius
	s.corner_radius_bottom_left = radius
	s.corner_radius_bottom_right = radius
	s.anti_aliasing = true
	return s


func _control_row(parent: VBoxContainer, key: String, action: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	parent.add_child(row)
	var k := _label(key, Lib.FONT_BOLD, 17, GOLD)
	k.custom_minimum_size = Vector2(150, 0)
	k.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(k)
	var a := _label(action, Lib.FONT_MEDIUM, 17, Color(0.82, 0.87, 0.94))
	row.add_child(a)


func _menu_row(parent: VBoxContainer, key: String, action: String) -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	parent.add_child(row)
	var k := _label(key, Lib.FONT_BOLD, 22, GOLD)
	k.custom_minimum_size = Vector2(90, 0)
	k.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(k)
	var a := _label(action, Lib.FONT_BOLD, 22, WHITE)
	row.add_child(a)


func _ignore_mouse(node: Node) -> void:
	if node is Control:
		var c := node as Control
		# no tocar botones ni paneles interactivos
		if c is Button:
			return
		if c != root:
			c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in node.get_children():
		_ignore_mouse(child)



func _make_menu_button(text: String, color: Color, w: int, h: int) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(w, h)
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	var st := StyleBoxFlat.new()
	st.bg_color = color
	st.border_color = Color(1,1,1,0.35)
	st.set_border_width_all(2)
	st.corner_radius_top_left = 12
	st.corner_radius_top_right = 12
	st.corner_radius_bottom_left = 12
	st.corner_radius_bottom_right = 12
	b.add_theme_stylebox_override("normal", st)
	var hp := st.duplicate()
	hp.bg_color = Color(color.r, color.g, color.b, minf(1.0, color.a + 0.08))
	b.add_theme_stylebox_override("hover", hp)
	b.add_theme_stylebox_override("pressed", hp)
	b.add_theme_font_override("font", Lib.FONT_BOLD)
	b.add_theme_font_size_override("font_size", 24)
	b.add_theme_color_override("font_color", Color(0.05,0.06,0.08))
	return b


func _build_touch_controls() -> void:
	var script = load("res://scripts/touch_controls.gd")
	if script == null:
		return
	touch = script.new()
	touch.name = "TouchControls"
	root.add_child(touch)
	if touch.has_method("setup"):
		touch.setup(world)
	if touch.has_method("set_visible_touch"):
		touch.set_visible_touch(false)


func set_touch_visible(v: bool) -> void:
	if touch != null and touch.has_method("set_visible_touch"):
		touch.set_visible_touch(v)


func _is_mobile_runtime() -> bool:
	return OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("web_android") or OS.has_feature("web_ios") or DisplayServer.is_touchscreen_available()


func set_mobile_mode(is_mobile: bool) -> void:
	_apply_mobile_labels(is_mobile)
	if is_mobile:
		message("CONTROLES TÁCTILES ACTIVADOS", 2.8)


func _apply_mobile_labels(force_mobile: Variant = null) -> void:
	var is_mobile := _is_mobile_runtime()
	if force_mobile != null:
		is_mobile = bool(force_mobile)
	if title_enter != null:
		title_enter.text = "TOCA  JUGAR  PARA EMPEZAR" if is_mobile else "PULSA  ENTER  PARA JUGAR"
	if end_enter != null:
		end_enter.text = "TOCA  REINICIAR  PARA VOLVER" if is_mobile else "PULSA  ENTER  PARA REINICIAR"


func _on_title_play_pressed() -> void:
	if world != null and world.has_method("request_start_game"):
		world.request_start_game()


func _on_title_mode_pressed() -> void:
	if world != null and world.has_method("request_toggle_mode"):
		world.request_toggle_mode()


func _on_title_quit_pressed() -> void:
	get_tree().quit()


func _on_pause_resume_pressed() -> void:
	if world != null and world.has_method("request_pause_toggle"):
		world.request_pause_toggle()


func _on_pause_restart_pressed() -> void:
	if world != null and world.has_method("restart"):
		world.restart()


func show_update_prompt(latest: String) -> void:
	latest_version = latest
	if update_label != null:
		update_label.visible = true
		update_label.text = "Hay una nueva versión v%s disponible. Descárgala para tener lo nuevo." % latest
	if update_button != null:
		update_button.visible = true
		update_button.text = "DESCARGAR v%s" % latest
	if update_panel != null:
		update_panel.visible = true

func _on_update_pressed() -> void:
	OS.shell_open("https://github.com/ignaciobelliazziaguilar166-bot/PuertoRojo/releases/latest")

# --------------------------------------------------------------- estrellas

class WantedStars extends Control:
	var count := 0
	var pulse := 0.0
	var flash_timer := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_process(true)

	func flash() -> void:
		flash_timer = 0.5

	func _process(delta: float) -> void:
		pulse += delta
		flash_timer = maxf(0.0, flash_timer - delta)
		queue_redraw()

	func _draw() -> void:
		var step := size.x / 5.0
		for i in range(5):
			var center := Vector2(step * (i + 0.5), size.y * 0.5 + sin(pulse * 3.0 + i * 0.4) * 1.0)
			var filled := i < count
			var col := Color(1.0, 0.78, 0.2, 1.0) if filled else Color(1.0, 1.0, 1.0, 0.13)
			var r := 10.0
			if filled:
				var glow := 0.5 + 0.5 * sin(pulse * 4.0 + i)
				draw_circle(center, r + 4.0 + glow * 2.0, Color(1.0, 0.65, 0.1, 0.08 + flash_timer * 0.12))
			var pts := _star(center, r, r * 0.44)
			draw_colored_polygon(pts, Color(col.r, col.g, col.b, 0.9 if filled else 0.25))
			var outline := PackedVector2Array()
			for p in pts:
				outline.append(p)
			outline.append(pts[0])
			draw_polyline(outline, col, 1.4, true)

	func _star(center: Vector2, outer: float, inner: float) -> PackedVector2Array:
		var pts := PackedVector2Array()
		for i in range(10):
			var ang := -PI * 0.5 + i * PI / 5.0
			var r := outer if i % 2 == 0 else inner
			pts.append(center + Vector2(cos(ang), sin(ang)) * r)
		return pts

