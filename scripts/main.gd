extends Node3D

## PUERTO ROJO - bucle principal: mundo, mision, policia, ambiente y pantallas.

const ROAD_ORIGIN := -156.0
const ROAD_CELL := 52.0
const TOTAL_LIEUTENANTS := 3

var rng := RandomNumberGenerator.new()
var city: Dictionary
var player: Player
var hud: Hud

var state := "title"
var start_time := 0.0
var kills := 0
var lieutenants_killed := 0
var max_wanted := 0
var won := false
var game_mode := "story" # story | free
var mission_stage := 0
var mission_done := false
var story_missions: Array[Dictionary] = []
var free_spawn_cooldown := 0.0

var lieutenants: Array = []
var mission_index := 0
var mission_target := Vector3.ZERO
var extraction := Vector3.ZERO
var extraction_active := false
var parks: Array = []

var heat := 0.0
var wanted_stars := 0
var police_active := false
var heat_cooldown := 0.0
var shot_heat_cooldown := 0.0
var police_timer := 3.0
var police_clear_timer := 0.0
var police_light_data: Array = []

var heli_data: Dictionary = {}
var heli_rotor: Node3D
var heli_tail: Node3D
var beacon: Node3D
var heli_marker: Node3D
var heli_audio: AudioStreamPlayer3D

var rain_follower: Node3D
var rain_emitter: CPUParticles3D
var lightning: DirectionalLight3D
var lightning_timer := 10.0
var siren: AudioStreamPlayer
var music: AudioStreamPlayer
var moon: DirectionalLight3D


const APP_VERSION := "1.3.2"
const VERSION_URL := "https://raw.githubusercontent.com/ignaciobelliazziaguilar166-bot/PuertoRojo/main/VERSION"
const DOWNLOAD_URL := "https://github.com/ignaciobelliazziaguilar166-bot/PuertoRojo/releases/latest"

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	add_to_group("world")
	rng.randomize()
	_apply_performance_profile()

	_setup_input()
	_build_environment()
	city = CityBuilder.build(self, rng)
	parks = city.get("parks", [])
	extraction = city.extraction
	heli_data = city.get("heli", {})
	heli_rotor = heli_data.get("rotor")
	heli_tail = heli_data.get("tail")
	beacon = heli_data.get("beacon")
	heli_marker = heli_data.get("marker")
	if beacon != null:
		beacon.visible = false
	if heli_marker != null:
		heli_marker.visible = false

	_spawn_player(city.spawn, float(city.get("spawn_yaw", 0.0)))
	_spawn_cars(city.get("cars", []))
	_spawn_lieutenants(city.get("lieutenants", []))
	_spawn_peds(city.get("peds", []))
	_spawn_pickups(city.get("pickups", []))

	_build_post_fx()
	_create_hud()
	_setup_mission()
	_create_rain()
	_start_ambience()

	player.died.connect(_on_player_died)
	player.hit_registered.connect(_on_player_hit)

	state = "title"
	player.input_enabled = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.show_title(true)
	hud.set_mode_selection(game_mode)

	if OS.get_environment("PR_CAPTURE") != "":
		_auto_capture.call_deferred()
	if OS.get_environment("PR_TEST") != "":
		print("PRT boot state=", state)
		_auto_test.call_deferred()


func _auto_test() -> void:
	var mode := OS.get_environment("PR_TEST")
	await get_tree().create_timer(0.6).timeout
	print("PRT start state=", state, " title=", hud.title_screen.visible, " fps=", Engine.get_frames_per_second())
	if mode != "keys":
		start_game()
		await get_tree().create_timer(0.3).timeout
		print("PRT playing state=", state, " mouse=", Input.mouse_mode, " enemies=", get_tree().get_nodes_in_group("enemies").size(), " cars=", get_tree().get_nodes_in_group("vehicles").size(), " peds=", get_tree().get_nodes_in_group("peds").size(), " pickups=", get_tree().get_nodes_in_group("pickups").size())

	if mode == "shoot":
		player.global_position = Vector3(0, 0.25, 10)
		player.camera_yaw = 0.0
		player.camera_pitch = -0.04
		hud.set_objective("PRUEBA DE TIRO")
		await get_tree().create_timer(0.25).timeout
		player.switch_weapon(1)
		await get_tree().create_timer(0.2).timeout
		var before: int = player.get_mag()
		var heat_before := heat
		Input.action_press("fire")
		await get_tree().create_timer(0.3).timeout
		print("PRT diag input_enabled=", player.input_enabled, " pressed=", Input.is_action_pressed("fire"), " strength=", Input.get_action_strength("fire"), " mag_now=", player.get_mag(), " state=", state, " fps=", Engine.get_frames_per_second(), " cd=", player.fire_cooldown, " reload=", player.reloading)
		await get_tree().create_timer(0.5).timeout
		Input.action_release("fire")
		await get_tree().create_timer(0.45).timeout
		print("PRT shoot mag ", before, " -> ", player.get_mag(), " heat ", heat_before, " -> ", heat, " stars=", wanted_stars, " reloading=", player.reloading)
		player.start_reload()
		await get_tree().create_timer(1.8).timeout
		print("PRT reload mag=", player.get_mag(), " reserve=", player.get_reserve(), " reloading=", player.reloading)
		player.health = 50.0
		player.armor = 10.0
		player.heal(30.0)
		player.add_ammo(20)
		print("PRT heal health=", player.health, " armor=", player.armor, " smg_reserve=", player.reserve_ammo[1])
		player.switch_weapon(2)
		print("PRT weapon=", player.get_weapon_name(), " mag=", player.get_mag())
	elif mode == "combat":
		var e := Enemy.new()
		add_child(e)
		e.set_physics_process(false)
		var cam := player.camera
		var center := get_viewport().get_visible_rect().size * 0.5
		var origin := cam.project_ray_origin(center)
		var dir := cam.project_ray_normal(center)
		e.global_position = origin + dir * 9.0 - Vector3.UP * 0.9
		await get_tree().create_timer(0.25).timeout
		print("PRT combat enemy hp=", e.health, " pos=", e.global_position, " player=", player.global_position)
		player.switch_weapon(1)
		await get_tree().create_timer(0.1).timeout
		Input.action_press("fire")
		await get_tree().create_timer(1.0).timeout
		Input.action_release("fire")
		await get_tree().create_timer(0.4).timeout
		print("PRT combat enemy dead=", e.dead, " hp=", e.health, " kills=", kills, " heat=", heat)
		# explosion: dos cerca del teniente 1
		if lieutenants.size() > 1:
			var lt: Enemy = lieutenants[1]
			if is_instance_valid(lt) and not lt.dead:
				var lt_hp: float = lt.health
				spawn_explosion(lt.global_position + Vector3(2, 0.5, 0), 8.0, 120.0, player)
				await get_tree().create_timer(0.4).timeout
				print("PRT boom lt hp ", lt_hp, " -> ", lt.health, " dead=", lt.dead, " kills=", kills, " heat=", heat)
				if not lt.dead:
					spawn_explosion(lt.global_position + Vector3(2, 0.5, 0), 8.0, 120.0, player)
					await get_tree().create_timer(0.4).timeout
					print("PRT boom2 lt dead=", lt.dead, " kills=", kills, " heat=", heat)
		# ped atropello/dano
		var peds := get_tree().get_nodes_in_group("peds")
		if peds.size() > 0:
			var pd = peds[0]
			var k0 := kills
			pd.take_damage(100.0, pd.global_position + Vector3.UP, Vector3.UP, player)
			await get_tree().create_timer(0.2).timeout
			print("PRT ped dead=", not pd.alive, " kills ", k0, " -> ", kills, " heat=", heat)
	elif mode == "fight":
		var lt: Enemy = lieutenants[0]
		player.global_position = lt.global_position + Vector3(0, 0.3, -10.0)
		player.camera_yaw = PI
		player.camera_pitch = -0.1
		await get_tree().create_timer(0.5).timeout
		var alerted := 0
		for e in get_tree().get_nodes_in_group("enemies"):
			if e.alerted:
				alerted += 1
		print("PRT fight before alerted=", alerted, " hp=", player.health, " armor=", player.armor)
		await get_tree().create_timer(8.0).timeout
		alerted = 0
		for e in get_tree().get_nodes_in_group("enemies"):
			if e.alerted:
				alerted += 1
		print("PRT fight after8s hp=", player.health, " armor=", player.armor, " dead=", player.dead, " alerted=", alerted, " state=", state, " fps=", Engine.get_frames_per_second())
	elif mode == "movement":
		player.global_position = Vector3(0, 0.3, 15.0)
		player.camera_yaw = 0.0
		await get_tree().create_timer(0.4).timeout
		var p0 := player.global_position
		Input.action_press("forward")
		Input.action_press("sprint")
		await get_tree().create_timer(2.0).timeout
		var p1 := player.global_position
		Input.action_release("sprint")
		print("PRT move walked=", p0.distance_to(p1), " speed_kmh=", player.get_speed_kmh(), " airborne=", not player.is_on_floor())
		await _tap_key(KEY_SPACE)
		await get_tree().create_timer(0.18).timeout
		print("PRT jump y=", player.global_position.y, " vy=", player.velocity.y, " on_floor=", player.is_on_floor())
		await get_tree().create_timer(1.2).timeout
		Input.action_release("forward")
		print("PRT landed y=", player.global_position.y, " on_floor=", player.is_on_floor())
		player.health = 20.0
		player.armor = 0.0
		spawn_pickup(player.global_position + Vector3(0.2, 0.2, 0.0), "health")
		await get_tree().create_timer(0.6).timeout
		print("PRT pickup health=", player.health, " armor=", player.armor)
	elif mode == "rocket":
		player.global_position = Vector3(0, 0.3, 30.0)
		player.camera_yaw = 0.0
		player.camera_pitch = -0.02
		player.switch_weapon(3)
		await get_tree().create_timer(0.5).timeout
		var lt: Enemy = lieutenants[1]
		lt.global_position = Vector3(0, 0.25, 5.0)
		await get_tree().create_timer(0.3).timeout
		var hp0: float = lt.health
		print("PRT rocket mag=", player.get_mag(), " lt_hp=", hp0, " pos=", lt.global_position)
		await _tap_mouse(MOUSE_BUTTON_LEFT)
		await get_tree().create_timer(1.1).timeout
		print("PRT rocket fired mag=", player.get_mag(), " projectiles=", get_tree().get_nodes_in_group("projectiles").size(), " lt_hp=", lt.health if is_instance_valid(lt) else -1, " dead=", (not is_instance_valid(lt)) or lt.dead, " heat=", heat)
		player.start_reload()
		await get_tree().create_timer(2.4).timeout
		print("PRT rocket reloaded mag=", player.get_mag(), " reserve=", player.get_reserve())
	elif mode == "interact":
		var car: Car = null
		var best := 1e9
		for c in get_tree().get_nodes_in_group("vehicles"):
			var cc := c as Car
			if cc == null or cc.destroyed:
				continue
			var d := cc.global_position.distance_to(player.global_position)
			if d < best:
				best = d
				car = cc
		car.global_position = player.global_position + Vector3(2.2, 0.5, 0)
		car.global_rotation = Vector3.ZERO
		car.linear_velocity = Vector3.ZERO
		await get_tree().create_timer(0.4).timeout
		print("PRT interact prompt=", hud.prompt_label.text, " visible=", hud.prompt_label.visible, " driving=", player.driving)
		await _tap_key(KEY_F)
		await get_tree().create_timer(0.4).timeout
		print("PRT interact after F driving=", player.driving, " cam=", player.camera.current, " prompt=", hud.prompt_label.visible)
		await get_tree().create_timer(0.3).timeout
		await _tap_key(KEY_F)
		await get_tree().create_timer(0.5).timeout
		print("PRT interact after F2 driving=", player.driving, " pos=", player.global_position, " cam=", player.camera.current)
	elif mode == "speed":
		var car: Car = null
		for c in get_tree().get_nodes_in_group("vehicles"):
			var cc := c as Car
			if cc != null and not cc.destroyed:
				car = cc
				break
		car.global_position = Vector3(0, 1.0, 140.0)
		car.global_rotation = Vector3.ZERO
		car.linear_velocity = Vector3.ZERO
		player.global_position = car.global_position + Vector3(1.4, 0.4, 0)
		await get_tree().create_timer(0.4).timeout
		player.enter_car(car)
		await get_tree().create_timer(0.3).timeout
		Input.action_press("forward")
		for i in range(4):
			await get_tree().create_timer(3.0).timeout
			print("PRT speed t=", (i + 1) * 3, " kmh=", car.speed_kmh(), " pos=", car.global_position, " rot=", car.rotation_degrees)
		var y0 := car.rotation.y
		Input.action_press("left")
		await get_tree().create_timer(0.45).timeout
		Input.action_release("left")
		print("PRT speed steer yaw_delta=", wrapf(car.rotation.y - y0, -PI, PI), " kmh=", car.speed_kmh(), " roll=", car.rotation_degrees.z)
		Input.action_release("forward")
		Input.action_press("brake")
		await get_tree().create_timer(3.0).timeout
		Input.action_release("brake")
		print("PRT speed brake kmh=", car.speed_kmh())
	elif mode == "endkey":
		player.take_damage(9999.0, player.global_position, Vector3.UP, null)
		await get_tree().create_timer(2.2).timeout
		print("PRT endkey screen=", hud.end_screen.visible, " state=", state, " paused=", get_tree().paused)
		var down := InputEventKey.new()
		down.physical_keycode = KEY_ENTER
		down.keycode = KEY_ENTER
		down.pressed = true
		Input.parse_input_event(down)
		var up := InputEventKey.new()
		up.physical_keycode = KEY_ENTER
		up.keycode = KEY_ENTER
		up.pressed = false
		Input.parse_input_event(up)
	elif mode == "keys":
		print("PRT keys before state=", state, " title=", hud.title_screen.visible)
		await _tap_key(KEY_ENTER)
		await get_tree().create_timer(0.5).timeout
		print("PRT keys after enter state=", state, " title=", hud.title_screen.visible, " mouse=", Input.mouse_mode)
		await _tap_key(KEY_ESCAPE)
		await get_tree().create_timer(0.3).timeout
		print("PRT keys after esc state=", state, " paused=", get_tree().paused, " pause_visible=", hud.pause_screen.visible)
	elif mode == "pause":
		player.global_position = Vector3(0, 0.3, 15.0)
		await get_tree().create_timer(0.4).timeout
		var before := player.global_position
		print("PRT pause before state=", state, " paused=", get_tree().paused, " pos=", before)
		await _tap_key(KEY_ESCAPE)
		await get_tree().create_timer(0.3).timeout
		print("PRT pause on state=", state, " paused=", get_tree().paused, " visible=", hud.pause_screen.visible, " can_process player=", player.can_process(), " pm=", player.process_mode, " world_pm=", process_mode)
		Input.action_press("forward")
		await get_tree().create_timer(0.6).timeout
		Input.action_release("forward")
		print("PRT pause moved=", before.distance_to(player.global_position), " pos=", player.global_position)
		await _tap_key(KEY_ESCAPE)
		await get_tree().create_timer(0.3).timeout
		print("PRT resume state=", state, " paused=", get_tree().paused, " visible=", hud.pause_screen.visible, " can_process=", player.can_process())
	elif mode == "drive":
		var car: Car = null
		var best := 1e9
		for c in get_tree().get_nodes_in_group("vehicles"):
			var cc := c as Car
			if cc == null or cc.destroyed:
				continue
			var d := cc.global_position.distance_to(Vector3(4.2, 0.8, 9.0))
			if d < best:
				best = d
				car = cc
		if car == null:
			print("PRT FAIL no car")
			get_tree().quit()
			return
		car.global_position = Vector3(4.2, 1.0, 20.0)
		car.global_rotation = Vector3.ZERO
		car.linear_velocity = Vector3.ZERO
		player.global_position = car.global_position + Vector3(1.4, 0.4, 0.0)
		await get_tree().create_timer(0.5).timeout
		player.enter_car(car)
		await get_tree().create_timer(0.3).timeout
		var start_pos := car.global_position
		Input.action_press("forward")
		await get_tree().create_timer(3.0).timeout
		print("PRT drive 3s speed=", car.speed_kmh(), " moved=", car.global_position.distance_to(start_pos), " pos=", car.global_position, " fps=", Engine.get_frames_per_second())
		var yaw0 := car.rotation.y
		Input.action_press("left")
		await get_tree().create_timer(0.9).timeout
		Input.action_release("left")
		print("PRT steer-left yaw_delta=", wrapf(car.rotation.y - yaw0, -PI, PI), " steering=", car.steering, " speed=", car.speed_kmh())
		Input.action_release("forward")
		Input.action_press("brake")
		await get_tree().create_timer(2.0).timeout
		Input.action_release("brake")
		print("PRT braked speed=", car.speed_kmh())
		player.exit_car(false)
		await get_tree().create_timer(0.4).timeout
		print("PRT exited driving=", player.driving, " prone=", player.global_position)
	elif mode == "win":
		for idx in range(lieutenants.size()):
			var lt = lieutenants[idx]
			if is_instance_valid(lt) and not lt.dead:
				lt.take_damage(9999.0, lt.global_position + Vector3.UP, Vector3.UP, player)
				await get_tree().create_timer(0.15).timeout
		await get_tree().create_timer(0.3).timeout
		print("PRT kills=", lieutenants_killed, " extraction=", extraction_active, " beacon=", beacon.visible if beacon != null else null, " obj=", hud.objective_label.text)
		player.global_position = extraction + Vector3(0, 0.5, 0)
		await get_tree().create_timer(0.6).timeout
		print("PRT win state=", state, " won=", won, " end_screen=", hud.end_screen.visible, " title=", hud.end_title.text)
	elif mode == "death":
		player.take_damage(500.0, player.global_position, Vector3.UP, null)
		await get_tree().create_timer(0.4).timeout
		print("PRT dying state=", state, " dead=", player.dead)
		await get_tree().create_timer(2.0).timeout
		print("PRT death state=", state, " end_screen=", hud.end_screen.visible, " title=", hud.end_title.text)
	elif mode == "police":
		player.health = 9000.0
		player.armor = 9000.0
		add_heat(100.0)
		print("PRT heat=", heat, " stars=", wanted_stars, " police=", police_active)
		await get_tree().create_timer(11.0).timeout
		player.health = 9000.0
		player.armor = 9000.0
		var cops := 0
		for e in get_tree().get_nodes_in_group("enemies"):
			if e.is_cop and not e.dead:
				cops += 1
		print("PRT police after 11s cops=", cops, " cars=", police_light_data.size(), " hp=", player.health, " state=", state)
		add_heat(-100.0)
		await get_tree().create_timer(1.0).timeout
		print("PRT cleared stars=", wanted_stars, " police=", police_active, " heat=", heat)
		await get_tree().create_timer(10.0).timeout
		cops = 0
		for e in get_tree().get_nodes_in_group("enemies"):
			if e.is_cop and not e.dead:
				cops += 1
		print("PRT cleared+10s cops=", cops, " cars=", police_light_data.size(), " stars=", wanted_stars)
	await get_tree().create_timer(0.3).timeout
	get_tree().quit()


func _auto_capture() -> void:
	await get_tree().create_timer(1.6).timeout
	await _capture_shot("01_title")
	start_game()
	await get_tree().create_timer(1.4).timeout
	await _capture_shot("02_spawn")
	# vista amplia de la ciudad con camara temporal
	var wide := Camera3D.new()
	wide.fov = 70.0
	add_child(wide)
	wide.global_position = Vector3(78, 48, 102)
	wide.look_at(Vector3(0, 6, 0), Vector3.UP)
	wide.current = true
	await get_tree().create_timer(0.35).timeout
	await _capture_shot("03_city")
	wide.queue_free()
	player.camera.current = true
	# combate cerca del primer teniente
	if lieutenants.size() > 0:
		var lt = lieutenants[0]
		if is_instance_valid(lt):
			player.global_position = lt.global_position + Vector3(8.0, 0.2, 8.0)
			player.camera_yaw = atan2(8.0, 8.0)
			player.camera_pitch = -0.08
	await get_tree().create_timer(1.2).timeout
	await _capture_shot("04_combat")
	spawn_explosion(player.global_position + Vector3(6, 0.5, -2), 8.0, 120.0, player)
	await get_tree().create_timer(0.28).timeout
	await _capture_shot("05_explosion")
	# coche: usar el deportivo rojo junto al spawn
	var car: Car = null
	var best_d := 1e9
	for c in get_tree().get_nodes_in_group("vehicles"):
		var cc := c as Car
		if cc == null or cc.destroyed:
			continue
		var dd := cc.global_position.distance_to(Vector3(4.2, 0.8, 9.0))
		if dd < best_d:
			best_d = dd
			car = cc
	if car != null:
		car.global_position = Vector3(4.2, 0.9, 6.0)
		car.global_rotation = Vector3.ZERO
		car.linear_velocity = Vector3.ZERO
		player.global_position = car.global_position + Vector3(1.4, 0.2, 0.0)
		player.enter_car(car)
		player.camera_yaw = 0.0
		player.camera_pitch = -0.12
		Input.action_press("forward")
		await get_tree().create_timer(1.6).timeout
		await _capture_shot("06_car")
		var yaw_before := car.rotation.y
		Input.action_press("left")
		await get_tree().create_timer(1.0).timeout
		Input.action_release("left")
		Input.action_release("forward")
		print("PR_TEST forward_speed=%.2f kmh=%.2f yaw_delta=%.3f" % [car.linear_velocity.length(), car.speed_kmh(), wrapf(car.rotation.y - yaw_before, -PI, PI)])
		await get_tree().create_timer(0.3).timeout
		await _capture_shot("07_car_turn")
		player.exit_car(false)
		await get_tree().create_timer(0.5).timeout
	# tiro con mira y fogonazo
	if lieutenants.size() > 0:
		var lt2: Enemy = lieutenants[0]
		if is_instance_valid(lt2) and not lt2.dead:
			player.global_position = lt2.global_position + Vector3(0, 0.2, -11.0)
			player.camera_yaw = PI
			player.camera_pitch = -0.06
	player.switch_weapon(1)
	await get_tree().create_timer(0.6).timeout
	Input.action_press("aim")
	await get_tree().create_timer(0.55).timeout
	Input.action_press("fire")
	await get_tree().create_timer(0.12).timeout
	await _capture_shot("08_aim_fire")
	Input.action_release("fire")
	await get_tree().create_timer(0.5).timeout
	Input.action_release("aim")
	# pantalla de pausa
	set_paused(true)
	await get_tree().create_timer(0.35).timeout
	await _capture_shot("09_pause")
	set_paused(false)
	await get_tree().create_timer(0.3).timeout
	# victoria
	for lt3 in lieutenants:
		if is_instance_valid(lt3) and not lt3.dead:
			lt3.take_damage(9999.0, lt3.global_position + Vector3.UP, Vector3.UP, player)
			await get_tree().create_timer(0.1).timeout
	await get_tree().create_timer(0.5).timeout
	player.global_position = extraction + Vector3(0, 0.4, 0)
	await get_tree().create_timer(0.9).timeout
	await _capture_shot("10_win")
	await get_tree().create_timer(0.6).timeout
	get_tree().quit()


func _capture_shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("/tmp/pr_%s.png" % shot_name)


func _tap_key(code: Key) -> void:
	var down := InputEventKey.new()
	down.physical_keycode = code
	down.keycode = code
	down.pressed = true
	Input.parse_input_event(down)
	await get_tree().process_frame
	await get_tree().process_frame
	var up := InputEventKey.new()
	up.physical_keycode = code
	up.keycode = code
	up.pressed = false
	Input.parse_input_event(up)
	await get_tree().process_frame


func _tap_mouse(button: MouseButton) -> void:
	var down := InputEventMouseButton.new()
	down.button_index = button
	down.pressed = true
	Input.parse_input_event(down)
	await get_tree().process_frame
	await get_tree().process_frame
	var up := InputEventMouseButton.new()
	up.button_index = button
	up.pressed = false
	Input.parse_input_event(up)
	await get_tree().process_frame


# ---------------------------------------------------------------------- input

func _setup_input() -> void:
	_add_action("forward", [_key(KEY_W), _key(KEY_UP)])
	_add_action("back", [_key(KEY_S), _key(KEY_DOWN)])
	_add_action("left", [_key(KEY_A), _key(KEY_LEFT)])
	_add_action("right", [_key(KEY_D), _key(KEY_RIGHT)])
	_add_action("move_forward", [_key(KEY_W), _key(KEY_UP)])
	_add_action("move_back", [_key(KEY_S), _key(KEY_DOWN)])
	_add_action("move_left", [_key(KEY_A), _key(KEY_LEFT)])
	_add_action("move_right", [_key(KEY_D), _key(KEY_RIGHT)])
	_add_action("sprint", [_key(KEY_SHIFT)])
	_add_action("jump", [_key(KEY_SPACE)])
	_add_action("brake", [_key(KEY_SPACE)])
	_add_action("reload", [_key(KEY_R)])
	_add_action("interact", [_key(KEY_F)])
	_add_action("weapon_1", [_key(KEY_1)])
	_add_action("weapon_2", [_key(KEY_2)])
	_add_action("weapon_3", [_key(KEY_3)])
	_add_action("weapon_4", [_key(KEY_4)])
	_add_action("headlights", [_key(KEY_H)])
	_add_action("aim", [_mouse(MOUSE_BUTTON_RIGHT)])
	_add_action("fire", [_mouse(MOUSE_BUTTON_LEFT)])


func _add_action(name: String, events: Array) -> void:
	if InputMap.has_action(name):
		InputMap.erase_action(name)
	InputMap.add_action(name, 0.2)
	for e in events:
		InputMap.action_add_event(name, e)


func _key(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	return e


func _mouse(button: MouseButton) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = button
	return e


## Recibe las teclas de menu desde el HUD, que sigue procesando aunque el
## arbol este en pausa. Asi el mundo puede congelarse sin perder el menu.
func _is_mobile() -> bool:
	return OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("web_android") or OS.has_feature("web_ios") or DisplayServer.is_touchscreen_available()


func handle_menu_event(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match state:
			"title":
				if event.keycode == KEY_LEFT or event.keycode == KEY_RIGHT or event.keycode == KEY_A or event.keycode == KEY_D:
					_toggle_mode()
				elif event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER or event.keycode == KEY_SPACE:
					start_game()
				elif event.keycode == KEY_ESCAPE or event.keycode == KEY_Q:
					get_tree().quit()
			"playing":
				if event.keycode == KEY_ESCAPE:
					set_paused(true)
				elif game_mode == "free":
					_handle_free_mode_key(event.keycode)
			"paused":
				if event.keycode == KEY_ESCAPE:
					set_paused(false)
				elif event.keycode == KEY_R:
					restart()
				elif event.keycode == KEY_Q:
					get_tree().quit()
			"ended":
				if event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER or event.keycode == KEY_R:
					restart()
				elif event.keycode == KEY_Q:
					get_tree().quit()
	elif event is InputEventMouseButton and event.pressed and state == "playing":
		if not _is_mobile() and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _toggle_mode() -> void:
	game_mode = "free" if game_mode == "story" else "story"
	if hud != null:
		hud.set_mode_selection(game_mode)
	Sfx.play_2d(self, "ui", -12.0, 1.0)


func start_game() -> void:
	if state != "title":
		return
	state = "playing"
	start_time = Time.get_ticks_msec() / 1000.0
	player.input_enabled = true
	hud.show_title(false)
	if not _is_mobile():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	else:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if hud != null and hud.has_method("set_touch_visible"):
		hud.set_touch_visible(_is_mobile())
		if hud.has_method("set_mobile_mode"):
			hud.set_mobile_mode(_is_mobile())
	if game_mode == "free":
		_start_free_mode()
	else:
		_start_story_mode()


func set_paused(paused: bool) -> void:
	if paused and state == "playing":
		state = "paused"
		get_tree().paused = true
		hud.show_pause(true)
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		if hud != null and hud.has_method("set_touch_visible"):
			hud.set_touch_visible(false)
	elif not paused and state == "paused":
		state = "playing"
		get_tree().paused = false
		hud.show_pause(false)
		if not _is_mobile():
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		if hud != null and hud.has_method("set_touch_visible"):
			hud.set_touch_visible(_is_mobile())


func restart() -> void:
	if OS.get_environment("PR_TEST") != "":
		print("PRT restart invoked")
	get_tree().paused = false
	get_tree().reload_current_scene()


func request_start_game() -> void:
	if state == "title":
		start_game()
	elif state == "ended":
		restart()


func request_toggle_mode() -> void:
	if state == "title":
		_toggle_mode()


func request_pause_toggle() -> void:
	if state == "playing":
		set_paused(true)
	elif state == "paused":
		set_paused(false)


func request_ui_accept() -> void:
	if state == "title":
		start_game()
	elif state == "ended":
		restart()

func request_next_weapon() -> void:
	if player != null and is_instance_valid(player):
		player.switch_weapon((player.current_weapon + 1) % 4)



# ------------------------------------------------------------------- ambiente

func _build_environment() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()

	var sky := Sky.new()
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = load("res://shaders/sky.gdshader")
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.background_energy_multiplier = 1.15
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.24, 0.3, 0.52)
	env.ambient_light_energy = 0.78
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 6.0
	env.tonemap_exposure = 1.22

	env.glow_enabled = true
	env.glow_intensity = 0.92
	env.glow_strength = 1.05
	env.glow_bloom = 0.12
	env.glow_hdr_threshold = 0.82
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN

	env.fog_enabled = true
	env.fog_light_color = Color(0.12, 0.1, 0.19)
	env.fog_light_energy = 0.55
	env.fog_density = 0.003
	env.fog_sky_affect = 0.55
	env.fog_aerial_perspective = 0.25

	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.012
	env.volumetric_fog_albedo = Color(0.55, 0.6, 0.8)
	env.volumetric_fog_emission = Color(0.03, 0.025, 0.06)
	env.volumetric_fog_length = 70.0
	env.volumetric_fog_detail_spread = 1.6
	env.volumetric_fog_gi_inject = 0.7

	env.ssao_enabled = true
	env.ssao_radius = 1.3
	env.ssao_intensity = 2.0
	env.ssao_power = 1.2
	env.ssr_enabled = true
	env.ssr_max_steps = 48
	env.ssr_fade_in = 0.12
	env.ssr_fade_out = 1.4
	env.ssr_depth_tolerance = 0.22

	env.adjustment_enabled = true
	env.adjustment_brightness = 0.98
	env.adjustment_contrast = 1.12
	env.adjustment_saturation = 0.92

	var mobile := _is_mobile()
	# Modo rendimiento para móvil (celulares gama baja/media/alta)
	env.volumetric_fog_enabled = false
	env.fog_enabled = true
	env.fog_light_color = Color(0.18, 0.2, 0.3)
	env.fog_density = 0.0022 if mobile else 0.0012
	env.fog_aerial_perspective = 0.15 if mobile else 0.2
	env.glow_enabled = not mobile
	env.ssao_enabled = false
	env.ssr_enabled = false
	env.sdfgi_enabled = false
	env.ssao_enabled = false
	if mobile:
		env.tonemap_exposure = 1.15
		env.adjustment_brightness = 1.0
		env.adjustment_contrast = 1.04
		env.adjustment_saturation = 0.95

	we.environment = env
	add_child(we)

	moon = DirectionalLight3D.new()
	moon.name = "Luna"
	moon.rotation_degrees = Vector3(-42, 128, 0)
	moon.light_color = Color(0.58, 0.68, 1.0)
	moon.light_energy = 1.15
	moon.shadow_enabled = not _is_mobile()
	moon.directional_shadow_max_distance = 90.0 if _is_mobile() else 130.0
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	moon.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_AND_SKY
	moon.shadow_bias = 0.04
	moon.shadow_normal_bias = 1.2
	moon.shadow_blur = 0.6
	add_child(moon)

	lightning = DirectionalLight3D.new()
	lightning.rotation_degrees = Vector3(-70, -35, 0)
	lightning.light_color = Color(0.78, 0.86, 1.0)
	lightning.light_energy = 0.0
	lightning.shadow_enabled = false
	lightning.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	add_child(lightning)


func _create_rain() -> void:
	rain_follower = Node3D.new()
	rain_follower.name = "Lluvia"
	add_child(rain_follower)

	var p := CPUParticles3D.new()
	var mobile := _is_mobile()
	p.amount = 0 if mobile else 700
	p.lifetime = 0.72
	p.preprocess = 1.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(46, 1.5, 46)
	p.direction = Vector3(0.12, -1.0, 0.05)
	p.spread = 2.5
	p.initial_velocity_min = 33.0
	p.initial_velocity_max = 42.0
	p.gravity = Vector3(1.5, -8.0, 0.5)
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.4
	p.local_coords = false
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.014, 0.55, 0.014)
	var mat := Lib.transparent(Color(0.62, 0.74, 0.95, 0.30))
	mat.emission_enabled = true
	mat.emission = Color(0.5, 0.65, 1.0)
	mat.emission_energy_multiplier = 0.4
	mesh.material = mat
	p.mesh = mesh
	p.position = Vector3(0, 20, 0)
	rain_follower.add_child(p)
	rain_emitter = p


func _start_ambience() -> void:
	Sfx.make_loop_2d(self, "rain", -14.0)
	music = Sfx.make_loop_2d(self, "music", -23.0)
	siren = Sfx.make_loop_2d(self, "siren", -16.0)
	siren.stop()
	heli_audio = Sfx.make_loop_3d(self, "heli", -10.0, 180.0)
	heli_audio.global_position = extraction + Vector3.UP * 2.0
	heli_audio.stop()


func _build_post_fx() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 1
	add_child(layer)
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/post.gdshader")
	mat.set_shader_parameter("vignette_strength", 0.42)
	mat.set_shader_parameter("grain_amount", 0.018)
	mat.set_shader_parameter("chromatic", 0.0012)
	rect.material = mat
	layer.add_child(rect)


func _trigger_lightning() -> void:
	lightning.light_energy = 1.9
	var tw := create_tween()
	tw.tween_property(lightning, "light_energy", 0.25, 0.09)
	tw.tween_property(lightning, "light_energy", 0.0, 0.45)
	var p := player.global_position + Vector3(rng.randf_range(-80, 80), 30, rng.randf_range(-80, 80))
	Sfx.play_3d(self, "thunder", p, 2.0, rng.randf_range(0.75, 1.05), 420.0)
	lightning_timer = rng.randf_range(9.0, 22.0)


# -------------------------------------------------------------------- spawns

func _spawn_player(pos: Vector3, yaw: float) -> void:
	player = Player.new()
	player.name = "Jugador"
	player.position = pos
	player.rotation.y = yaw
	add_child(player)


func _spawn_cars(list: Array) -> void:
	var limit := list.size()
	if _is_mobile():
		limit = mini(list.size(), 8)
	for i in range(limit):
		var data = list[i]
		var car := Car.new()
		car.paint = data.color
		car.kind = str(data.kind)
		var p: Vector3 = data.pos
		p.y = 0.66
		car.position = p
		car.rotation.y = float(data.yaw)
		add_child(car)


func _spawn_lieutenants(list: Array) -> void:
	for idx in range(list.size()):
		var data: Dictionary = list[idx]
		var pos: Vector3 = data.pos
		var lt := Enemy.new()
		lt.is_lieutenant = true
		lt.lieutenant_index = idx
		lt.name = "Teniente_%d" % idx
		lt.position = pos
		add_child(lt)
		lieutenants.append(lt)
		for g in range(2):
			var guard := Enemy.new()
			var gp := pos + Vector3(rng.randf_range(-4.5, 4.5), 0.0, rng.randf_range(-4.5, 4.5))
			gp.y = 0.22
			guard.position = gp
			add_child(guard)
		# un maton extra patrullando la manzana (no siempre)
		if rng.randf() < 0.6:
			var extra := Enemy.new()
			var ep := pos + Vector3(rng.randf_range(-9.0, 9.0), 0.0, rng.randf_range(-9.0, 9.0))
			ep.y = 0.22
			extra.position = ep
			add_child(extra)


func _spawn_peds(list: Array) -> void:
	var count := 0
	var max_count := 10 if _is_mobile() else 28
	var chance := 0.25 if _is_mobile() else 0.65
	for p in list:
		if count >= max_count:
			break
		if rng.randf() > chance:
			continue
		if p.distance_to(player.global_position) < 8.0:
			continue
		var ped := Ped.new()
		ped.position = p
		add_child(ped)
		count += 1


func _spawn_pickups(list: Array) -> void:
	var spawned := 0
	var max_count := 8 if _is_mobile() else 999
	for data in list:
		if spawned >= max_count:
			break
		var pos: Vector3 = data.pos
		if pos.distance_to(player.global_position) < 6.0:
			continue
		var pk := Pickup.new()
		pk.type = str(data.type)
		pk.position = pos
		add_child(pk)
		spawned += 1


func _create_hud() -> void:
	hud = Hud.new()
	hud.name = "HUD"
	add_child(hud)
	hud.setup(self, player)
	player.connect_hud(hud)
	_check_for_update()


# -------------------------------------------------------------------- mision

func _setup_mission() -> void:
	lieutenants_killed = 0
	mission_index = 0
	mission_stage = 0
	mission_done = false
	_setup_story_missions()
	_refresh_target()
	if game_mode == "free":
		hud.set_objective("MODO LIBRE: explora, conduce y arma caos")
		hud.set_progress("C= coche  V= arma  B= enemigo  G= limpiar búsqueda")
	else:
		_apply_story_stage()


func _refresh_target() -> void:
	if extraction_active:
		mission_target = extraction
		return
	if game_mode == "free":
		mission_target = player.global_position
		return
	# en historia, respetar objetivo de la etapa cuando no es de eliminar tenientes
	if game_mode == "story" and mission_stage >= 0 and mission_stage < story_missions.size():
		var t := str(story_missions[mission_stage].get("type", ""))
		if t == "get_rocket":
			mission_target = _find_pickup_pos("rocket")
			return
		if t == "drive_km":
			mission_target = player.global_position
			return
		if t == "extract":
			mission_target = extraction
			return
	for idx in range(lieutenants.size()):
		var lt = lieutenants[idx]
		if is_instance_valid(lt) and not lt.dead:
			mission_index = idx
			mission_target = lt.global_position
			return
	mission_target = extraction


func begin_extraction() -> void:
	if extraction_active:
		return
	extraction_active = true
	mission_target = extraction
	if beacon != null:
		beacon.visible = true
	if heli_marker != null:
		heli_marker.visible = true
	if heli_audio != null and not heli_audio.playing:
		heli_audio.play()
	hud.set_objective("LLEGA AL HELIPUERTO Y ESCAPA")
	hud.set_progress("EXTRACCIÓN DISPONIBLE")
	hud.message("HELIPUERTO DESBLOQUEADO", 3.4)
	hud.add_feed("TODOS LOS TENIENTES HAN CAÍDO", Hud.GOLD)
	Sfx.play_3d(self, "ui", extraction + Vector3.UP * 3.0, -4.0, 0.7, 90.0)
	add_heat(4.0)


func on_enemy_killed(enemy: Node, source: Node) -> void:
	kills += 1
	if enemy.is_lieutenant:
		lieutenants_killed += 1
		hud.add_feed("TENIENTE ELIMINADO  (%d/%d)" % [lieutenants_killed, TOTAL_LIEUTENANTS], Hud.GOLD)
		hud.message("TENIENTE ELIMINADO", 2.4)
		if game_mode == "story":
			_update_story_progress()
		else:
			hud.set_progress("TENIENTES  %d / %d" % [lieutenants_killed, TOTAL_LIEUTENANTS])
		add_heat(9.0)
		Sfx.play_2d(self, "hit", -5.0, 0.6)
		if game_mode != "free" and lieutenants_killed >= TOTAL_LIEUTENANTS and mission_stage >= 3:
			begin_extraction()
		else:
			_refresh_target()
		_check_story_progress()
	elif enemy.is_cop:
		hud.add_feed("POLICÍA ABATIDO", Color(0.55, 0.75, 1.0))
		add_heat(26.0)
	else:
		hud.add_feed("MIEMBRO DE BANDA ELIMINADO", Color(0.9, 0.9, 0.95))
		add_heat(5.0)
	if source == player:
		pass


func on_ped_killed(pos: Vector3, source: Node) -> void:
	kills += 1
	hud.add_feed("CIVIL MUERTO", Color(1.0, 0.42, 0.35))
	add_heat(24.0)
	if source == player:
		hud.message("LA CIUDAD ESTÁ EN ALERTA", 2.0)


func notify_gunshot(pos: Vector3, from_player := false) -> void:
	if state != "playing":
		return
	if from_player and shot_heat_cooldown <= 0.0:
		shot_heat_cooldown = 0.45
		add_heat(3.2)
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.global_position.distance_to(pos) < 46.0:
			e.alerted = true
	for p in get_tree().get_nodes_in_group("peds"):
		if p.global_position.distance_to(pos) < 34.0:
			p.panic(pos)


func notify_explosion(pos: Vector3) -> void:
	if state != "playing":
		return
	add_heat(14.0)
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.global_position.distance_to(pos) < 65.0:
			e.alerted = true
	for p in get_tree().get_nodes_in_group("peds"):
		if p.global_position.distance_to(pos) < 70.0:
			p.panic(pos)


func spawn_explosion(pos: Vector3, radius: float, damage: float, source: Node) -> void:
	var e := Explosion.new()
	e.radius = radius
	e.damage = damage
	e.source = source
	e.position = pos
	add_child(e)


func spawn_pickup(pos: Vector3, type: String) -> void:
	var pk := Pickup.new()
	pk.type = type
	pk.position = pos
	pk.respawn_time = 9999.0
	add_child(pk)


# -------------------------------------------------------------------- modos

func _setup_story_missions() -> void:
	story_missions = [
		{"title": "CONTACTO", "objective": "Encuentra un coche y recorre la ciudad.", "type": "drive_km", "target": 0.6},
		{"title": "PRIMER GOLPE", "objective": "Elimina al primer teniente de la banda.", "type": "kill_lieutenant", "target": 1},
		{"title": "ARMAMENTO", "objective": "Consigue el lanzacohetes y munición.", "type": "get_rocket", "target": 1},
		{"title": "GUERRA DE BANDAS", "objective": "Elimina a los dos tenientes restantes.", "type": "kill_lieutenant", "target": 3},
		{"title": "EXTRACCIÓN", "objective": "Llega al helipuerto y escapa de Puerto Rojo.", "type": "extract", "target": 1},
	]


func _start_story_mode() -> void:
	game_mode = "story"
	mission_stage = 0
	mission_done = false
	_drive_distance = 0.0
	_last_drive_pos = Vector3.ZERO
	extraction_active = false
	if beacon != null:
		beacon.visible = false
	if heli_marker != null:
		heli_marker.visible = false
	heat = 0.0
	_set_wanted(0)
	_apply_story_stage()
	hud.message("MODO HISTORIA  ·  " + str(story_missions[0]["title"]), 3.2)
	hud.add_feed("MISIÓN 1/5: " + str(story_missions[0]["title"]), Hud.CYAN)
	Sfx.play_2d(self, "ui", -10.0, 0.9)


func _start_free_mode() -> void:
	game_mode = "free"
	mission_stage = -1
	mission_done = false
	extraction_active = false
	if beacon != null:
		beacon.visible = false
	if heli_marker != null:
		heli_marker.visible = false
	heat = 0.0
	_set_wanted(0)
	# dar arsenal completo
	player.reserve_ammo = [120, 240, 60, 8]
	player.mag_ammo = [12, 30, 6, 1]
	player.health = 100.0
	player.armor = 100.0
	hud.set_objective("MODO LIBRE: causa caos o explora la ciudad")
	hud.set_progress("C coche  ·  V arma/munición  ·  B enemigo  ·  N policía  ·  G limpiar búsqueda  ·  T curar")
	hud.message("MODO LIBRE ACTIVADO", 3.0)
	hud.add_feed("SPAWN: C coche  V arma  B enemigo  N poli  G limpiar  T curar", Hud.GOLD)
	Sfx.play_2d(self, "ui", -10.0, 0.8)


func _apply_story_stage() -> void:
	if mission_stage < 0 or mission_stage >= story_missions.size():
		return
	var m: Dictionary = story_missions[mission_stage]
	hud.set_objective(str(m["objective"]))
	_update_story_progress()
	# marcar objetivo segun etapa
	match str(m["type"]):
		"drive_km":
			mission_target = player.global_position
		"kill_lieutenant":
			_refresh_target()
		"get_rocket":
			_ensure_rocket_pickup()
			mission_target = _find_pickup_pos("rocket")
		"extract":
			begin_extraction()


func _update_story_progress() -> void:
	if game_mode != "story" or mission_stage < 0 or mission_stage >= story_missions.size():
		return
	var m: Dictionary = story_missions[mission_stage]
	match str(m["type"]):
		"drive_km":
			var km := _player_distance_km()
			hud.set_progress("DISTANCIA  %.2f / %.2f km" % [km, float(m["target"])])
		"kill_lieutenant":
			hud.set_progress("TENIENTES  %d / %d" % [lieutenants_killed, int(m["target"])])
		"get_rocket":
			var has := player.reserve_ammo[3] > 0 or player.mag_ammo[3] > 0 or player.current_weapon == 3
			hud.set_progress("LANZACOHETES: %s" % ("CONSEGUIDO" if has else "BUSCA EL RECOGIBLE DORADO"))
		"extract":
			hud.set_progress("HELIPUERTO MARCADO EN EL MAPA")


var _drive_distance := 0.0
var _last_drive_pos := Vector3.ZERO

func _player_distance_km() -> float:
	return _drive_distance / 1000.0


func _track_drive_distance(delta: float) -> void:
	if state != "playing":
		return
	var p := player.global_position
	if _last_drive_pos == Vector3.ZERO:
		_last_drive_pos = p
		return
	var d := p.distance_to(_last_drive_pos)
	if d > 0.2 and d < 50.0:
		# contar sobre todo en coche
		if player.driving != null:
			_drive_distance += d
		else:
			_drive_distance += d * 0.15
	_last_drive_pos = p


func _ensure_rocket_pickup() -> void:
	# asegurar que exista un recogible de rocket visible
	var found := false
	for n in get_tree().get_nodes_in_group("pickups"):
		if n is Pickup and str(n.type) == "rocket":
			found = true
			break
	if not found:
		var pos := player.global_position + Vector3(8, 0.2, -6)
		var pk := Pickup.new()
		pk.type = "rocket"
		pk.position = pos
		pk.respawn_time = 9999.0
		add_child(pk)
		hud.add_feed("HA APARECIDO UN LANZACOHETES CERCA", Hud.GOLD)


func _find_pickup_pos(t: String) -> Vector3:
	var best := extraction
	var best_d := 99999.0
	for n in get_tree().get_nodes_in_group("pickups"):
		if n is Pickup and str(n.type) == t:
			var d := player.global_position.distance_to(n.global_position)
			if d < best_d:
				best_d = d
				best = n.global_position
	return best


func _check_story_progress() -> void:
	if game_mode != "story" or state != "playing" or mission_done:
		return
	if mission_stage < 0 or mission_stage >= story_missions.size():
		return
	var m: Dictionary = story_missions[mission_stage]
	var done := false
	match str(m["type"]):
		"drive_km":
			done = _player_distance_km() >= float(m["target"])
		"kill_lieutenant":
			done = lieutenants_killed >= int(m["target"])
		"get_rocket":
			done = (player.reserve_ammo[3] > 0 or player.mag_ammo[3] > 0 or player.current_weapon == 3)
		"extract":
			done = won
	_update_story_progress()
	if done:
		_advance_story()


func _advance_story() -> void:
	if mission_stage >= story_missions.size() - 1:
		mission_done = true
		return
	mission_stage += 1
	var m: Dictionary = story_missions[mission_stage]
	hud.message("MISIÓN %d/5: %s" % [mission_stage + 1, str(m["title"])], 3.0)
	hud.add_feed("NUEVA MISIÓN: " + str(m["title"]), Hud.CYAN)
	Sfx.play_2d(self, "ui", -8.0, 0.75)
	_apply_story_stage()


func _handle_free_mode_key(keycode: int) -> void:
	if state != "playing" or game_mode != "free":
		return
	if free_spawn_cooldown > 0.0:
		return
	match keycode:
		KEY_C:
			_spawn_free_car()
			free_spawn_cooldown = 0.5
		KEY_V:
			_spawn_free_weapon()
			free_spawn_cooldown = 0.3
		KEY_B:
			_spawn_free_enemy()
			free_spawn_cooldown = 0.5
		KEY_N:
			_spawn_free_cop()
			free_spawn_cooldown = 0.5
		KEY_G:
			heat = 0.0
			_set_wanted(0)
			_clear_police()
			hud.message("BÚSQUEDA LIMPIA", 1.8)
			free_spawn_cooldown = 0.3
		KEY_T:
			player.health = 100.0
			player.armor = 100.0
			player.reserve_ammo = [120, 240, 60, 8]
			hud.message("SALUD Y MUNICIÓN RESTAURADAS", 1.8)
			free_spawn_cooldown = 0.3


func _spawn_free_car() -> void:
	var car := Car.new()
	var colors := [Color(0.75,0.03,0.06), Color(0.03,0.08,0.16), Color(0.85,0.55,0.05), Color(0.05,0.28,0.15), Color(0.8,0.8,0.82), Color(0.1,0.1,0.12)]
	car.paint = colors[rng.randi_range(0, colors.size()-1)]
	car.kind = ["sport","sedan","muscle"][rng.randi_range(0,2)]
	var forward := -player.global_transform.basis.z
	forward.y = 0
	if forward.length() < 0.1:
		forward = Vector3(0,0,-1)
	forward = forward.normalized()
	car.position = player.global_position + forward * 7.0 + Vector3.UP * 0.8
	car.rotation.y = player.camera_yaw
	add_child(car)
	hud.add_feed("COCHE SPAWNEADO", Hud.CYAN)


func _spawn_free_weapon() -> void:
	var types := ["pistol","smg","shotgun","rocket","health","armor","ammo"]
	var t := str(types[rng.randi_range(0, types.size()-1)])
	var pos := player.global_position + -player.global_transform.basis.z.normalized() * 2.5 + Vector3.UP * 0.3
	var pk := Pickup.new()
	pk.type = t
	pk.position = pos
	pk.respawn_time = 9999.0
	add_child(pk)
	hud.add_feed("RECOGIBLE: " + t.to_upper(), Hud.GOLD)


func _spawn_free_enemy() -> void:
	var e := Enemy.new()
	var forward := -player.global_transform.basis.z
	forward.y = 0
	if forward.length() < 0.1:
		forward = Vector3(0,0,-1)
	e.position = player.global_position + forward.normalized() * 18.0 + Vector3.UP * 0.2
	add_child(e)
	e.alerted = true
	hud.add_feed("ENEMIGO SPAWNEADO", Color(1.0,0.5,0.4))


func _spawn_free_cop() -> void:
	var e := Enemy.new()
	e.is_cop = true
	var forward := -player.global_transform.basis.z
	forward.y = 0
	if forward.length() < 0.1:
		forward = Vector3(0,0,-1)
	e.position = player.global_position + forward.normalized() * 20.0 + Vector3.UP * 0.2
	add_child(e)
	e.alerted = true
	add_heat(20.0)
	hud.add_feed("POLICÍA SPAWNEADA", Color(0.6,0.8,1.0))


# -------------------------------------------------------------------- policia

func add_heat(amount: float) -> void:
	if state != "playing":
		return
	# en modo libre la búsqueda sube más lento (el jugador la controla)
	var mult := 0.65 if game_mode == "free" else 1.0
	heat = clampf(heat + amount * mult, 0.0, 100.0)
	heat_cooldown = 8.5
	var s := 0
	if heat >= 8.0:
		s = clampi(int(ceil((heat - 8.0) / 18.4)), 1, 5)
	_set_wanted(s)


func _set_wanted(stars: int) -> void:
	if stars == wanted_stars:
		return
	var increased := stars > wanted_stars
	wanted_stars = stars
	max_wanted = maxi(max_wanted, stars)
	police_active = stars > 0
	if hud != null:
		hud.set_wanted(stars)
	if siren != null:
		if stars > 0 and not siren.playing:
			siren.play()
		elif stars == 0 and siren.playing:
			siren.stop()
	if increased and stars > 0 and hud != null:
		if stars >= 4:
			hud.message("ALERTA MÁXIMA  ·  LA CIUDAD TE BUSCA", 2.6)
		elif stars >= 2:
			hud.message("LA POLICÍA TE BUSCA", 2.2)
		hud.add_feed("NIVEL DE BÚSQUEDA  %d / 5" % stars, Hud.RED)
		Sfx.play_2d(self, "ui", -12.0, 0.6)


func _spawn_police_wave() -> void:
	if player == null or not is_instance_valid(player) or player.dead:
		return
	var cops := 0
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.is_cop and not e.dead:
			cops += 1
	var want := 1 + wanted_stars
	var spawn_count := mini(maxi(want - cops, 0), 3)
	for i in range(spawn_count):
		var p := _road_point(player.global_position, 40.0, 70.0)
		var cop := Enemy.new()
		cop.is_cop = true
		cop.position = p
		add_child(cop)
	if wanted_stars >= 2 and police_light_data.size() < 2 and rng.randf() < 0.6:
		_spawn_police_car()


func _spawn_police_car() -> void:
	var p := _road_point(player.global_position, 26.0, 46.0)
	var car := Car.new()
	car.paint = Color(0.045, 0.065, 0.12)
	car.kind = "sedan"
	car.position = p
	car.rotation.y = rng.randf_range(0, TAU)
	car.set_meta("police", true)
	add_child(car)
	# barra de luces
	var bar := Node3D.new()
	bar.position = Vector3(0, 1.12, 0.2)
	car.add_child(bar)
	var red_m := Lib.glow(Color(1.0, 0.05, 0.05), 2.0)
	var blue_m := Lib.glow(Color(0.1, 0.35, 1.0), 2.0)
	Lib.mesh_box(bar, Vector3(0.46, 0.10, 0.18), Vector3(-0.34, 0, 0), red_m, false)
	Lib.mesh_box(bar, Vector3(0.46, 0.10, 0.18), Vector3(0.34, 0, 0), blue_m, false)
	Lib.mesh_box(bar, Vector3(1.18, 0.05, 0.24), Vector3(0, -0.06, 0), Lib.mat(Color(0.03, 0.03, 0.04), 0.5, 0.5), false)
	var red_l := OmniLight3D.new()
	red_l.light_color = Color(1.0, 0.08, 0.06)
	red_l.light_energy = 0.0
	red_l.omni_range = 9.0
	red_l.position = Vector3(-0.34, 0.25, 0)
	bar.add_child(red_l)
	var blue_l := OmniLight3D.new()
	blue_l.light_color = Color(0.12, 0.4, 1.0)
	blue_l.light_energy = 0.0
	blue_l.omni_range = 9.0
	blue_l.position = Vector3(0.34, 0.25, 0)
	bar.add_child(blue_l)
	police_light_data.append({"car": car, "red": red_m, "blue": blue_m, "red_light": red_l, "blue_light": blue_l, "bar": bar})


func _road_point(center: Vector3, min_dist: float, max_dist: float) -> Vector3:
	var best := center + Vector3(0, 0.25, min_dist)
	for attempt in range(16):
		var ang := rng.randf_range(0, TAU)
		var dist := rng.randf_range(min_dist, max_dist)
		var p := Vector3(center.x + cos(ang) * dist, 0.25, center.z + sin(ang) * dist)
		var nx: float = ROAD_ORIGIN + round((p.x - ROAD_ORIGIN) / ROAD_CELL) * ROAD_CELL
		var nz: float = ROAD_ORIGIN + round((p.z - ROAD_ORIGIN) / ROAD_CELL) * ROAD_CELL
		if absf(p.x - nx) < absf(p.z - nz):
			p.x = nx
		else:
			p.z = nz
		p.x = clampf(p.x, -188.0, 188.0)
		p.z = clampf(p.z, -188.0, 188.0)
		var d := p.distance_to(center)
		if d > min_dist * 0.75 and d < max_dist * 1.25:
			return p
		best = p
	return best


func _clear_police() -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.is_cop and not e.dead:
			e.queue_free()
	for d in police_light_data:
		var car = d.get("car")
		if is_instance_valid(car) and (player == null or player.driving != car):
			car.queue_free()
	police_light_data.clear()


func _update_police_lights() -> void:
	var t := Time.get_ticks_msec() / 1000.0
	var phase := int(t * 6.0) % 4
	var red_on := phase == 0 or phase == 1
	var blue_on := phase == 2 or phase == 3
	for d in police_light_data:
		var car = d.get("car")
		if not is_instance_valid(car) or car.destroyed:
			continue
		var red_m: StandardMaterial3D = d["red"]
		var blue_m: StandardMaterial3D = d["blue"]
		var rl: OmniLight3D = d["red_light"]
		var bl: OmniLight3D = d["blue_light"]
		red_m.emission_energy_multiplier = 6.0 if red_on else 0.35
		blue_m.emission_energy_multiplier = 6.0 if blue_on else 0.35
		rl.light_energy = 2.6 if red_on else 0.0
		bl.light_energy = 2.6 if blue_on else 0.0


# ------------------------------------------------------------------- bucle

func _process(delta: float) -> void:
	if get_tree().paused:
		return

	# ambiente siempre vivo
	if rain_follower != null and player != null:
		rain_follower.global_position = Vector3(player.global_position.x, 0, player.global_position.z)
	lightning_timer -= delta
	if lightning_timer <= 0.0:
		_trigger_lightning()
	if heli_rotor != null:
		var spin := 34.0 if extraction_active else 4.0
		heli_rotor.rotation.y += delta * spin
	if heli_tail != null:
		heli_tail.rotation.z += delta * (46.0 if extraction_active else 5.0)
	if heli_marker != null and heli_marker.visible:
		heli_marker.rotation.y += delta * 2.2
		heli_marker.position.y = 7.0 + sin(Time.get_ticks_msec() * 0.0022) * 0.35
	_update_police_lights()

	if state != "playing":
		return

	shot_heat_cooldown = maxf(0.0, shot_heat_cooldown - delta)

	# decadencia del nivel de busqueda
	if heat > 0.0:
		heat_cooldown -= delta
		if heat_cooldown <= 0.0:
			heat = maxf(0.0, heat - delta * 2.4)
			if heat <= 0.0:
				heat = 0.0
				_set_wanted(0)
				police_active = false
	elif police_active:
		police_active = false

	# policia
	if wanted_stars > 0:
		police_timer -= delta
		if police_timer <= 0.0:
			_spawn_police_wave()
			police_timer = maxf(2.4, 7.5 - wanted_stars * 0.9)
		police_clear_timer = 0.0
	else:
		police_timer = 3.0
		police_clear_timer += delta
		if police_clear_timer > 9.0 and police_light_data.size() > 0:
			_clear_police()
			police_clear_timer = 0.0

	# objetivo movil
	if not extraction_active:
		if mission_index >= 0 and mission_index < lieutenants.size():
			var lt = lieutenants[mission_index]
			if is_instance_valid(lt) and not lt.dead:
				mission_target = lt.global_position
	# extraccion
	if extraction_active and not won:
		var d := player.global_position.distance_to(extraction)
		if d < 9.5 and not player.dead:
			_win()

	# modos
	free_spawn_cooldown = maxf(0.0, free_spawn_cooldown - delta)
	_track_drive_distance(delta)
	_check_story_progress()


func _win() -> void:
	if won or state != "playing":
		return
	won = true
	state = "ended"
	player.input_enabled = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.message("ESCAPE CONFIRMADO", 2.0)
	hud.show_end(true, _stats())
	get_tree().paused = true
	Sfx.play_2d(self, "pickup", -2.0, 0.7)


func _on_player_died() -> void:
	if state != "playing":
		return
	state = "dying"
	player.input_enabled = false
	await get_tree().create_timer(1.7).timeout
	if state != "dying":
		return
	state = "ended"
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.show_end(false, _stats())
	get_tree().paused = true


func _on_player_hit(killed: bool) -> void:
	if killed:
		pass


func _stats() -> Dictionary:
	var elapsed := Time.get_ticks_msec() / 1000.0 - start_time
	return {
		"time": maxf(0.0, elapsed),
		"kills": kills,
		"lieutenants": lieutenants_killed,
		"max_wanted": max_wanted,
	}


func _check_for_update() -> void:
	# Aviso de actualización (solo online). No bloquea el juego.
	if OS.has_feature("editor"):
		return
	var req := HTTPRequest.new()
	req.name = "UpdateCheck"
	req.timeout = 6.0
	add_child(req)
	req.request_completed.connect(_on_update_check_completed.bind(req))
	var err := req.request(VERSION_URL)
	if err != OK:
		req.queue_free()


func _on_update_check_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray, req: HTTPRequest) -> void:
	if is_instance_valid(req):
		req.queue_free()
	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
		return
	var latest := body.get_string_from_utf8().strip_edges()
	if latest == "":
		return
	if _is_newer_version(latest, APP_VERSION):
		if hud != null and hud.has_method("show_update_prompt"):
			hud.show_update_prompt(latest)
		if hud != null and hud.has_method("message"):
			hud.message("Hay actualización v%s disponible. Toca DESCARGAR ACTUALIZACIÓN." % latest, 5.0)


func _is_newer_version(latest: String, current: String) -> bool:
	var a := latest.split(".")
	var b := current.split(".")
	for i in range(maxi(a.size(), b.size())):
		var ai := int(a[i]) if i < a.size() and a[i].is_valid_int() else 0
		var bi := int(b[i]) if i < b.size() and b[i].is_valid_int() else 0
		if ai > bi:
			return true
		if ai < bi:
			return false
	return false


func _apply_performance_profile() -> void:
	var mobile := _is_mobile()
	# Ajustes de rendimiento agresivos para móvil
	if mobile:
		Engine.max_fps = 40
		# bajar resolución interna para que corra en gama media/baja
		var vp := get_viewport()
		if vp:
			vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
			vp.scaling_3d_scale = 0.65
			vp.msaa_3d = Viewport.MSAA_DISABLED
			vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
			vp.use_debanding = false
		# calidad de sombras baja
		RenderingServer.directional_shadow_atlas_set_size(1024, true)
		RenderingServer.positional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW)
		RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW)
	else:
		Engine.max_fps = 60
