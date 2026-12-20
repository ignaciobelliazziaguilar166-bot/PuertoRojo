class_name Player
extends CharacterBody3D

## Protagonista: movimiento a pie, camara, armas y conduccion.

signal damaged(amount: float)
signal hit_registered(killed: bool)
signal died

const WALK_SPEED := 5.6
const SPRINT_SPEED := 9.2
const AIM_SPEED := 3.8
const JUMP_VELOCITY := 6.3
const GRAVITY := 21.0
const MAX_HEALTH := 100.0
const MAX_ARMOR := 100.0

var health := 100.0
var armor := 40.0
var dead := false
var input_enabled := true
var following_car := false
var driving: Car = null
var hud: Node = null

var camera: Camera3D
var camera_yaw := 0.0
var camera_pitch := -0.14
var camera_distance := 3.8
var camera_shake := 0.0
var mouse_sensitivity := 0.0022
var last_mouse_ms := 0
var aim_blend := 0.0
var aiming := false
var fov_target := 68.0
var look_touch_index := -1
var look_last := Vector2.ZERO
var mobile := false

var visual: Node3D
var arms: Array = []
var legs: Array = []
var weapon_root: Node3D
var weapon_nodes: Array[Node3D] = []
var muzzle_markers: Array[Marker3D] = []
var gun_bases: Array[Vector3] = []
var current_weapon := 0
var weapon_defs: Array[Dictionary] = [
	{"name": "PISTOLA", "damage": 30.0, "rate": 0.27, "auto": false, "mag": 12, "spread": 0.012, "pellets": 1, "reload": 1.15, "recoil": 1.2, "range": 150.0, "sound": "pistol", "rocket": false, "muzzle": "pistol"},
	{"name": "SUBFUSIL", "damage": 16.0, "rate": 0.078, "auto": true, "mag": 30, "spread": 0.024, "pellets": 1, "reload": 1.55, "recoil": 0.55, "range": 120.0, "sound": "smg", "rocket": false, "muzzle": "smg"},
	{"name": "ESCOPETA", "damage": 12.0, "rate": 0.78, "auto": false, "mag": 6, "spread": 0.085, "pellets": 8, "reload": 1.8, "recoil": 3.0, "range": 55.0, "sound": "shotgun", "rocket": false, "muzzle": "shotgun"},
	{"name": "LANZACOHETES", "damage": 0.0, "rate": 1.45, "auto": false, "mag": 1, "spread": 0.004, "pellets": 1, "reload": 2.2, "recoil": 3.5, "range": 300.0, "sound": "rocket", "rocket": true, "muzzle": "rocket"},
]
var mag_ammo: Array[int] = [12, 30, 6, 1]
var reserve_ammo: Array[int] = [60, 120, 24, 2]
var fire_cooldown := 0.0
var reloading := false
var reload_time_left := 0.0
var reload_total := 1.0
var fire_pose_timer := 0.0
var crosshair_spread := 10.0
var hostile_under_crosshair := false
var crosshair_check := 0.0
var walk_phase := 0.0
var shot_kick := 0.0
var player_rng := RandomNumberGenerator.new()
var interact_cooldown := 0.0
var death_tween: Tween

var _near_car: Car = null


func _ready() -> void:
	add_to_group("player")
	mobile = OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("web_android") or OS.has_feature("web_ios") or DisplayServer.is_touchscreen_available()
	collision_layer = Lib.PLAYER
	collision_mask = Lib.WORLD | Lib.VEHICLE | Lib.ENEMY
	floor_snap_length = 0.45
	floor_max_angle = deg_to_rad(52.0)
	safe_margin = 0.02
	player_rng.randomize()

	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.34
	capsule.height = 1.8
	var cs := CollisionShape3D.new()
	cs.shape = capsule
	cs.position = Vector3(0, 0.9, 0)
	add_child(cs)

	var h := Lib.humanoid(Color(0.55, 0.38, 0.28), Color(0.024, 0.024, 0.03), Color(0.05, 0.06, 0.09), Color(0.75, 0.04, 0.07), false, true, false)
	visual = h["root"]
	add_child(visual)
	arms = h["arms"]
	legs = h["legs"]

	weapon_root = Node3D.new()
	weapon_root.name = "WeaponRoot"
	weapon_root.position = Vector3(0.28, 1.30, -0.32)
	visual.add_child(weapon_root)
	var kinds := ["pistol", "smg", "shotgun", "rocket"]
	for i in range(kinds.size()):
		var g := Lib.gun_model(kinds[i])
		g.name = "Weapon_%s" % kinds[i]
		weapon_root.add_child(g)
		weapon_nodes.append(g)
		gun_bases.append(g.position)
		var m := Marker3D.new()
		var tip := float([-0.36, -0.52, -0.74, -0.72][i])
		m.position = Vector3(0, 0.015, tip)
		g.add_child(m)
		muzzle_markers.append(m)
		g.visible = i == 0

	camera = Camera3D.new()
	camera.name = "Camara"
	camera.current = true
	camera.near = 0.05
	camera.far = 500.0
	camera.fov = 68.0
	add_child(camera)

	# el arma se ve en la cadera
	arms[1].rotation.x = -0.45
	arms[0].rotation.x = -0.15


func connect_hud(h: Node) -> void:
	hud = h


func _unhandled_input(event: InputEvent) -> void:
	if dead or not input_enabled:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		camera_yaw = wrapf(camera_yaw - event.relative.x * mouse_sensitivity, -PI, PI)
		camera_pitch = clampf(camera_pitch - event.relative.y * mouse_sensitivity, -1.15, 0.85)
		last_mouse_ms = Time.get_ticks_msec()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			switch_weapon((current_weapon + 3) % 4)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			switch_weapon((current_weapon + 1) % 4)
	elif event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if not t.pressed and t.index == look_touch_index:
			look_touch_index = -1
			return
		if t.pressed and _is_look_touch(t.position):
			look_touch_index = t.index
			look_last = t.position
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if d.index == look_touch_index:
			var rel := d.position - look_last
			look_last = d.position
			camera_yaw = wrapf(camera_yaw - rel.x * mouse_sensitivity * 1.15, -PI, PI)
			camera_pitch = clampf(camera_pitch - rel.y * mouse_sensitivity * 1.15, -1.15, 0.85)
			last_mouse_ms = Time.get_ticks_msec()


func _is_look_touch(pos: Vector2) -> bool:
	if mobile:
		return false # en móvil usa joystick de mirar
	var vp := get_viewport().get_visible_rect().size
	# lado derecho de la pantalla, sin pisar la zona del joystick inferior izquierdo
	if pos.x < vp.x * 0.38:
		return false
	if pos.x < vp.x * 0.55 and pos.y > vp.y * 0.45:
		return false
	return true


func _process(delta: float) -> void:
	interact_cooldown = maxf(0.0, interact_cooldown - delta)
	fire_cooldown = maxf(0.0, fire_cooldown - delta)
	fire_pose_timer = maxf(0.0, fire_pose_timer - delta)
	camera_shake = maxf(0.0, camera_shake - delta * 2.4)
	shot_kick = move_toward(shot_kick, 0.0, delta * 1.4)

	if not input_enabled or dead:
		aiming = false
		_update_camera(delta)
		return

	aiming = Input.is_action_pressed("aim")
	_handle_weapon_input()
	_handle_interaction()
	_update_weapons(delta)
	_update_visual(delta)
	_update_camera(delta)
	_update_prompt()
	_update_crosshair(delta)


func _physics_process(delta: float) -> void:
	if dead:
		velocity = Vector3.ZERO
		return
	if driving != null:
		return
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = -0.4

	if not input_enabled:
		velocity.x = move_toward(velocity.x, 0.0, 30.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 30.0 * delta)
		move_and_slide()
		return

	var input := Input.get_vector("left", "right", "forward", "back")
	var move_basis := Basis(Vector3.UP, camera_yaw)
	var dir := move_basis * Vector3(input.x, 0, input.y)
	if dir.length() > 1.0:
		dir = dir.normalized()
	var target_speed := WALK_SPEED
	if aiming or fire_pose_timer > 0.05:
		target_speed = AIM_SPEED
	elif Input.is_action_pressed("sprint"):
		target_speed = SPRINT_SPEED
	var desired := dir * target_speed
	var accel := 14.0 if is_on_floor() else 5.0
	velocity.x = lerpf(velocity.x, desired.x, clampf(accel * delta, 0.0, 1.0))
	velocity.z = lerpf(velocity.z, desired.z, clampf(accel * delta, 0.0, 1.0))

	if is_on_floor() and Input.is_action_just_pressed("jump"):
		velocity.y = JUMP_VELOCITY
		Sfx.play_3d(self, "empty", global_position, -18.0, 0.45, 12.0)

	move_and_slide()

	walk_phase += Vector2(velocity.x, velocity.z).length() * delta * 2.2
	var hs := Vector2(velocity.x, velocity.z).length()
	if hs > 0.4 and is_on_floor():
		crosshair_spread = lerpf(crosshair_spread, 13.0 + hs * 0.9, delta * 8.0)
	else:
		crosshair_spread = lerpf(crosshair_spread, 10.0, delta * 8.0)


func _update_visual(delta: float) -> void:
	if visual == null:
		return
	visual.visible = driving == null
	if driving != null:
		return
	var hs := Vector2(velocity.x, velocity.z).length()
	var target_yaw := visual.rotation.y
	if aiming or fire_pose_timer > 0.05:
		target_yaw = camera_yaw
	elif hs > 0.6:
		target_yaw = atan2(-velocity.x, -velocity.z)
	visual.rotation.y = lerp_angle(visual.rotation.y, target_yaw, clampf(delta * 12.0, 0.0, 1.0))

	aim_blend = move_toward(aim_blend, 1.0 if (aiming or fire_pose_timer > 0.02) else 0.0, delta * 9.0)
	var right_arm: Node3D = arms[1]
	var left_arm: Node3D = arms[0]
	var walk_swing := sin(walk_phase) * clampf(hs / WALK_SPEED, 0.0, 1.0) * 0.55
	legs[0].rotation.x = walk_swing
	legs[1].rotation.x = -walk_swing
	left_arm.rotation.x = lerpf(-0.18, -1.05, aim_blend) - walk_swing * 0.45
	right_arm.rotation.x = lerpf(-0.5, -1.18, aim_blend) + walk_swing * 0.12
	left_arm.rotation.z = lerpf(0.0, -0.35, aim_blend)
	right_arm.rotation.z = lerpf(0.0, 0.12, aim_blend)

	var gun_pos := Vector3(0.28, 1.30, -0.32).lerp(Vector3(0.20, 1.46, -0.50), aim_blend)
	if reloading:
		gun_pos.y -= 0.16
		gun_pos.z += 0.12
	weapon_root.position = gun_pos
	weapon_root.rotation.x = lerpf(0.0, -0.04, aim_blend) - (0.45 * (reload_time_left / maxf(0.01, reload_total)) if reloading else 0.0)

	for i in range(weapon_nodes.size()):
		if i == current_weapon:
			weapon_nodes[i].position = gun_bases[i] + Vector3(0, 0, shot_kick)
	# respiracion / paso
	visual.position.y = lerpf(visual.position.y, sin(walk_phase * 2.0) * 0.025 * clampf(hs / WALK_SPEED, 0.0, 1.0), delta * 10.0)


func _update_camera(delta: float) -> void:
	if camera == null:
		return
	var target_node: Node3D = driving if driving != null else self
	var pivot: Vector3
	var dist: float
	var shoulder: float
	var target_fov: float

	if driving != null:
		pivot = driving.global_position + Vector3.UP * 1.25
		dist = 5.8 if not aiming else 4.4
		shoulder = 0.55
		var spd := driving.speed_kmh()
		target_fov = 71.0 + clampf(spd / 160.0, 0.0, 1.0) * 9.0
		if aiming:
			target_fov = 62.0
		if Time.get_ticks_msec() - last_mouse_ms > 700:
			camera_yaw = lerp_angle(camera_yaw, driving.rotation.y, clampf(delta * 2.2, 0.0, 1.0))
			camera_pitch = lerpf(camera_pitch, -0.16, delta * 1.5)
	else:
		pivot = global_position + Vector3.UP * (1.52 if not aiming else 1.45)
		dist = 3.8 if not aiming else 1.95
		shoulder = 0.62 if not aiming else 0.78
		target_fov = 68.0 if not aiming else 53.0
		if dead:
			pivot = global_position + Vector3.UP * 0.55
			dist = 4.5
			target_fov = 62.0

	fov_target = target_fov
	camera.fov = lerpf(camera.fov, fov_target, clampf(delta * 7.0, 0.0, 1.0))

	var basis := Basis.from_euler(Vector3(camera_pitch, camera_yaw, 0.0))
	var desired := pivot + basis.z * dist + basis.x * shoulder
	if driving == null:
		var from := pivot
		var q := PhysicsRayQueryParameters3D.create(from, desired, Lib.WORLD)
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty():
			var to_pivot: Vector3 = (pivot - desired).normalized()
			desired = hit.position + to_pivot * 0.18
	desired.y = maxf(desired.y, 0.35)
	camera.global_position = desired
	var look_target := desired - basis.z * 12.0 + basis.x * shoulder * 0.15
	camera.look_at(look_target, Vector3.UP)

	if camera_shake > 0.001:
		var s := camera_shake * 0.05
		camera.rotate_object_local(Vector3(0, 0, 1), player_rng.randf_range(-s, s))
		camera.rotate_object_local(Vector3(1, 0, 0), player_rng.randf_range(-s, s) * 0.5)


func _handle_weapon_input() -> void:
	if Input.is_action_just_pressed("weapon_1"):
		switch_weapon(0)
	elif Input.is_action_just_pressed("weapon_2"):
		switch_weapon(1)
	elif Input.is_action_just_pressed("weapon_3"):
		switch_weapon(2)
	elif Input.is_action_just_pressed("weapon_4"):
		switch_weapon(3)
	if Input.is_action_just_pressed("reload"):
		start_reload()


func switch_weapon(index: int) -> void:
	if index < 0 or index >= weapon_defs.size() or index == current_weapon or dead:
		return
	reloading = false
	current_weapon = index
	for i in range(weapon_nodes.size()):
		weapon_nodes[i].visible = i == index
	shot_kick = 0.0
	Sfx.play_2d(self, "ui", -16.0, 0.9 + index * 0.06)
	if hud != null and hud.has_method("set_weapon_flash"):
		hud.set_weapon_flash()


func start_reload() -> void:
	if reloading or dead:
		return
	var def := weapon_defs[current_weapon]
	if mag_ammo[current_weapon] >= int(def["mag"]):
		return
	if reserve_ammo[current_weapon] <= 0:
		return
	reloading = true
	reload_total = float(def["reload"])
	reload_time_left = reload_total
	Sfx.play_3d(self, "reload", global_position, -4.0, 1.0, 15.0)
	if hud != null and hud.has_method("message"):
		hud.message("RECARGANDO", 0.8)


func _finish_reload() -> void:
	reloading = false
	var def := weapon_defs[current_weapon]
	var need: int = int(def["mag"]) - mag_ammo[current_weapon]
	var take: int = min(need, reserve_ammo[current_weapon])
	mag_ammo[current_weapon] += take
	reserve_ammo[current_weapon] -= take


func _update_weapons(delta: float) -> void:
	if reloading:
		reload_time_left -= delta
		if reload_time_left <= 0.0:
			_finish_reload()
		return
	var def := weapon_defs[current_weapon]
	var want_fire := Input.is_action_just_pressed("fire") or (bool(def["auto"]) and Input.is_action_pressed("fire"))
	if not want_fire or fire_cooldown > 0.0:
		return
	if mag_ammo[current_weapon] <= 0:
		Sfx.play_3d(self, "empty", global_position, -8.0, 1.0, 12.0)
		fire_cooldown = 0.25
		start_reload()
		return
	_shoot(def)
	mag_ammo[current_weapon] -= 1
	fire_cooldown = float(def["rate"])
	fire_pose_timer = 0.65
	shot_kick = 0.09
	if mag_ammo[current_weapon] <= 0:
		start_reload()
	if hud != null and hud.has_method("set_weapon_flash"):
		hud.set_weapon_flash()


func _shoot(def: Dictionary) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var center := get_viewport().get_visible_rect().size * 0.5
	var origin := cam.project_ray_origin(center)
	var base_dir := cam.project_ray_normal(center)
	var spread: float = float(def["spread"])
	if aiming:
		spread *= 0.35
	var muzzle_pos := _muzzle_position()
	var main_dir := base_dir
	if bool(def["rocket"]):
		var r := Rocket.new()
		r.direction = base_dir
		r.source = self
		r.shooter_car = driving
		r.damage = 150.0
		r.radius = 8.0
		get_tree().current_scene.add_child(r)
		r.global_position = muzzle_pos + base_dir * 0.6
		Lib.muzzle_flash(get_tree().current_scene, muzzle_pos, base_dir)
		Sfx.play_3d(self, "rocket", muzzle_pos, 0.0, player_rng.randf_range(0.95, 1.05), 120.0)
		add_shake(0.5)
		_notify_gunshot()
		return

	var exclude: Array[RID] = [get_rid()]
	if driving != null:
		exclude.append(driving.get_rid())
	var pellets: int = int(def["pellets"])
	var hit_any := false
	var killed := false
	for i in range(pellets):
		var dir := base_dir
		dir += cam.global_transform.basis.x * player_rng.randf_range(-spread, spread)
		dir += cam.global_transform.basis.y * player_rng.randf_range(-spread, spread)
		dir = dir.normalized()
		var end := origin + dir * float(def["range"])
		var q := PhysicsRayQueryParameters3D.create(origin, end, Lib.WORLD | Lib.ENEMY | Lib.VEHICLE)
		q.exclude = exclude
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		var hit_pos := end
		if not hit.is_empty():
			hit_pos = hit["position"]
			var collider = hit["collider"]
			if collider is Car:
				collider.take_damage(float(def["damage"]), self)
				Lib.impact(self, hit_pos, hit["normal"], Color(1.0, 0.75, 0.35))
				hit_any = true
			elif collider != null and collider.has_method("take_damage"):
				var was_killed: bool = collider.take_damage(float(def["damage"]), hit_pos, hit["normal"], self)
				Lib.blood(self, hit_pos, hit["normal"])
				hit_any = true
				if was_killed:
					killed = true
			else:
				Lib.impact(self, hit_pos, hit["normal"], Color(1.0, 0.7, 0.35))
		if i < 4:
			Lib.tracer(self, muzzle_pos, hit_pos, Color(1.0, 0.78, 0.4) if not bool(def["rocket"]) else Color(1, 0.5, 0.2))
	Lib.muzzle_flash(get_tree().current_scene, muzzle_pos, main_dir)
	Sfx.play_3d(self, str(def["sound"]), muzzle_pos, 0.0, player_rng.randf_range(0.95, 1.07), 140.0)
	add_shake(float(def["recoil"]) * 0.12)
	camera_pitch = clampf(camera_pitch + float(def["recoil"]) * 0.004, -1.15, 0.85)
	if hit_any:
		hit_registered.emit(killed)
		if hud != null and hud.has_method("show_hitmarker"):
			hud.show_hitmarker(killed)
	_notify_gunshot()


func _muzzle_position() -> Vector3:
	if driving != null:
		return driving.to_global(Vector3(0.82, 1.15, -0.5))
	if muzzle_markers.size() > current_weapon:
		return muzzle_markers[current_weapon].global_position
	return camera.global_position - camera.global_transform.basis.z * 0.6


func _notify_gunshot() -> void:
	var world := get_tree().get_first_node_in_group("world")
	if world != null and world.has_method("notify_gunshot"):
		world.notify_gunshot(global_position, true)


func _handle_interaction() -> void:
	if interact_cooldown > 0.0:
		return
	if Input.is_action_just_pressed("interact"):
		if driving != null:
			exit_car(false)
			interact_cooldown = 0.35
			return
		var car := _nearest_car()
		if car != null:
			enter_car(car)
			interact_cooldown = 0.35


func _nearest_car() -> Car:
	var best: Car = null
	var best_d := 4.4
	for node in get_tree().get_nodes_in_group("vehicles"):
		var c := node as Car
		if c == null or c.destroyed:
			continue
		var d := c.global_position.distance_to(global_position)
		if d < best_d:
			best_d = d
			best = c
	return best


func _update_prompt() -> void:
	if hud == null or not hud.has_method("show_prompt"):
		return
	if driving != null:
		hud.show_prompt("F   SALIR DEL VEHÍCULO")
		return
	_near_car = _nearest_car()
	if _near_car != null:
		hud.show_prompt("F   ENTRAR AL VEHÍCULO")
	else:
		hud.show_prompt("")


func enter_car(car: Car) -> void:
	if car == null or car.destroyed or driving != null:
		return
	driving = car
	following_car = true
	car.enter(self)
	visual.visible = false
	collision_layer = 0
	collision_mask = 0
	global_position = car.global_position + Vector3.UP * 0.4
	velocity = Vector3.ZERO
	camera_yaw = car.rotation.y
	camera_pitch = -0.14
	aiming = false
	Sfx.play_2d(self, "ui", -12.0, 0.8)
	if hud != null and hud.has_method("set_driving"):
		hud.set_driving(true)


func exit_car(exploded: bool) -> void:
	if driving == null:
		return
	var car := driving
	driving = null
	following_car = false
	if car != null and is_instance_valid(car):
		if car.driver == self:
			car.driver = null
		car.exit_vehicle()
	visual.visible = true
	collision_layer = Lib.PLAYER
	collision_mask = Lib.WORLD | Lib.VEHICLE | Lib.ENEMY
	var pos := _exit_position(car)
	global_position = pos
	velocity = Vector3(0, 0.5, 0)
	camera_pitch = -0.16
	if car != null:
		camera_yaw = car.rotation.y
	if not exploded:
		Sfx.play_2d(self, "ui", -12.0, 0.7)
	if hud != null and hud.has_method("set_driving"):
		hud.set_driving(false)


func force_exit(exploded: bool) -> void:
	if driving == null:
		return
	var car := driving
	driving = null
	following_car = false
	if car != null and is_instance_valid(car) and car.driver == self:
		car.driver = null
	visual.visible = true
	collision_layer = Lib.PLAYER
	collision_mask = Lib.WORLD | Lib.VEHICLE | Lib.ENEMY
	global_position = _exit_position(car) + Vector3.UP * 0.4
	velocity = Vector3(0, 4.0, 0)
	add_shake(1.2)
	if hud != null and hud.has_method("set_driving"):
		hud.set_driving(false)


func _exit_position(car: Car) -> Vector3:
	if car == null or not is_instance_valid(car):
		return global_position
	var base := car.global_position + Vector3.UP * 1.0
	var space := get_world_3d().direct_space_state
	var candidates := [Vector3(2.5, 0, 0), Vector3(-2.5, 0, 0), Vector3(0, 0, 3.0), Vector3(0, 0, -3.0)]
	for off in candidates:
		var world_off: Vector3 = car.global_transform.basis * off
		var q := PhysicsRayQueryParameters3D.create(base, base + world_off, Lib.WORLD | Lib.VEHICLE)
		q.exclude = [car.get_rid()]
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			var out := base + world_off
			out.y = maxf(car.global_position.y + 0.2, 0.3)
			return out
	return base + Vector3.UP * 1.2


func follow_car(car: Car, _delta: float) -> void:
	if driving != car:
		return
	global_position = car.global_position + Vector3.UP * 0.45


func _update_crosshair(delta: float) -> void:
	crosshair_check -= delta
	if crosshair_check > 0.0:
		return
	crosshair_check = 0.08
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var center := get_viewport().get_visible_rect().size * 0.5
	var from := cam.project_ray_origin(center)
	var to := from + cam.project_ray_normal(center) * 200.0
	var q := PhysicsRayQueryParameters3D.create(from, to, Lib.ENEMY | Lib.VEHICLE)
	q.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	hostile_under_crosshair = false
	if not hit.is_empty():
		var c = hit["collider"]
		if c != null and (c.is_in_group("enemies") or c.is_in_group("peds")):
			hostile_under_crosshair = true


func take_damage(amount: float, _hit_pos := Vector3.ZERO, _normal := Vector3.UP, _source: Node = null) -> void:
	if dead or amount <= 0.0:
		return
	var w := get_tree().get_first_node_in_group("world")
	if w != null and "state" in w and str(w.state) != "playing":
		return
	var dmg := amount
	if armor > 0.0:
		var absorbed := minf(armor, dmg * 0.7)
		armor -= absorbed
		dmg -= absorbed
	health = maxf(0.0, health - dmg)
	damaged.emit(amount)
	add_shake(clampf(amount / 35.0, 0.15, 0.9))
	Sfx.play_3d(self, "hurt", global_position + Vector3.UP, -4.0, player_rng.randf_range(0.9, 1.05), 20.0)
	if hud != null and hud.has_method("damage_flash"):
		hud.damage_flash(clampf(amount / 40.0, 0.2, 1.0))
	if health <= 0.0:
		_die()


func _die() -> void:
	if dead:
		return
	dead = true
	input_enabled = false
	aiming = false
	if driving != null:
		force_exit(false)
	reloading = false
	hit_registered.emit(false)
	if visual != null:
		death_tween = create_tween()
		death_tween.tween_property(visual, "rotation:z", PI * 0.5, 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		death_tween.parallel().tween_property(visual, "position:y", 0.05, 0.55)
	if hud != null and hud.has_method("show_prompt"):
		hud.show_prompt("")
	died.emit()


func add_shake(amount: float) -> void:
	camera_shake = clampf(camera_shake + amount, 0.0, 2.5)


func heal(amount: float) -> void:
	health = minf(MAX_HEALTH, health + amount)
	Sfx.play_2d(self, "pickup", -8.0, 1.0)


func add_armor(amount: float) -> void:
	armor = minf(MAX_ARMOR, armor + amount)
	Sfx.play_2d(self, "pickup", -8.0, 0.85)


func add_ammo(total: int) -> void:
	for i in range(reserve_ammo.size()):
		reserve_ammo[i] += int(total * (1.2 if i == 0 else 0.8))
	Sfx.play_2d(self, "pickup", -8.0, 1.1)


func get_speed_kmh() -> float:
	if driving != null:
		return driving.speed_kmh()
	return Vector2(velocity.x, velocity.z).length() * 3.6


func get_weapon_name() -> String:
	return str(weapon_defs[current_weapon]["name"])


func get_mag() -> int:
	return mag_ammo[current_weapon]


func get_reserve() -> int:
	return reserve_ammo[current_weapon]


func get_reload_progress() -> float:
	if not reloading:
		return -1.0
	return 1.0 - clampf(reload_time_left / maxf(0.01, reload_total), 0.0, 1.0)


func add_heat(amount: float) -> void:
	var world := get_tree().get_first_node_in_group("world")
	if world != null and world.has_method("add_heat"):
		world.add_heat(amount)
