class_name Car
extends VehicleBody3D

## Vehiculo arcade con fisica de ruedas, danos, explosiones y faros.

const ENGINE_SIGN := -1.0
const STEER_SIGN := 1.0

var paint := Color(0.6, 0.05, 0.06)
var kind := "sport"
var health := 260.0
var max_health := 260.0
var destroyed := false
var driver: Node = null
var wheels: Array[VehicleWheel3D] = []
var steer_nodes: Array[Node3D] = []
var spin_nodes: Array[Node3D] = []
var headlight_lights: Array[SpotLight3D] = []
var headlight_mats: Array[StandardMaterial3D] = []
var brake_mats: Array[StandardMaterial3D] = []
var headlights_on := true
var mesh_list: Array[MeshInstance3D] = []
var exhaust: CPUParticles3D
var smoke: CPUParticles3D
var tire_smoke: CPUParticles3D
var engine_audio: AudioStreamPlayer3D
var tire_audio: AudioStreamPlayer3D
var prev_speed := 0.0
var crash_cooldown := 0.0
var hit_cooldown := {}
var is_entered := false
var handbrake_was := false


func _ready() -> void:
	add_to_group("vehicles")
	mass = 1150.0
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0, -0.34, 0.05)
	angular_damp = 0.8
	linear_damp = 0.05
	collision_layer = Lib.VEHICLE
	collision_mask = Lib.WORLD | Lib.PLAYER | Lib.ENEMY | Lib.VEHICLE
	freeze = true
	contact_monitor = true
	max_contacts_reported = 6
	continuous_cd = true
	physics_material_override = PhysicsMaterial.new()
	physics_material_override.friction = 1.0
	physics_material_override.bounce = 0.05
	_build()
	body_entered.connect(_on_body_entered)


func _build() -> void:
	var paint_m := Lib.mat(paint, 0.6, 0.22)
	paint_m.clearcoat_enabled = true
	paint_m.clearcoat = 0.7
	paint_m.clearcoat_roughness = 0.15
	var trim_m := Lib.mat(Color(0.025, 0.028, 0.033), 0.55, 0.4)
	var glass_m := Lib.mat(Color(0.015, 0.025, 0.04), 0.9, 0.08)
	glass_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_m.albedo_color = Color(0.02, 0.035, 0.055, 0.72)
	var chrome_m := Lib.mat(Color(0.62, 0.64, 0.68), 0.95, 0.18)
	var tire_m := Lib.mat(Color(0.022, 0.022, 0.024), 0.0, 0.9)
	var rim_m := Lib.mat(Color(0.42, 0.45, 0.5), 0.9, 0.22)

	var is_sport := kind == "sport"
	var is_muscle := kind == "muscle"
	var body_low := 0.06 if is_sport else 0.12
	var body_h := 0.48 if not is_sport else 0.4
	var cabin_h := 0.58 if not is_sport else 0.46
	var wheel_r := 0.37 if not is_sport else 0.39

	# chasis principal (capas para silueta más suave)
	var main := Lib.mesh_box(self, Vector3(1.96, body_h, 4.22), Vector3(0, body_low, 0), paint_m)
	mesh_list.append(main)
	Lib.mesh_box(self, Vector3(1.86, body_h * 0.55, 4.05), Vector3(0, body_low - body_h * 0.18, 0), paint_m)
	Lib.mesh_box(self, Vector3(1.82, 0.16, 3.95), Vector3(0, body_low - body_h * 0.52, 0), trim_m)
	# pasos de rueda / ensanchamiento
	for sx in [-0.98, 0.98]:
		for zz in [-1.34, 1.36]:
			Lib.mesh_box(self, Vector3(0.22, 0.34, 0.95), Vector3(sx, -0.02, zz), trim_m)
			Lib.mesh_box(self, Vector3(0.16, 0.28, 0.78), Vector3(sx * 0.98, 0.04, zz), paint_m)
	# capo y maletero con inclinación simulada por capas
	Lib.mesh_box(self, Vector3(1.80, 0.18, 1.25), Vector3(0, body_low + body_h * 0.42, -1.42), paint_m)
	Lib.mesh_box(self, Vector3(1.62, 0.10, 0.95), Vector3(0, body_low + body_h * 0.52, -1.55), paint_m)
	Lib.mesh_box(self, Vector3(1.78, 0.14, 1.00), Vector3(0, body_low + body_h * 0.42, 1.52), paint_m)
	Lib.mesh_box(self, Vector3(1.58, 0.08, 0.70), Vector3(0, body_low + body_h * 0.50, 1.62), paint_m)
	# cabina
	var cabin := Lib.mesh_box(self, Vector3(1.52, cabin_h, 1.78), Vector3(0, body_low + body_h * 0.5 + cabin_h * 0.5, 0.20), paint_m)
	mesh_list.append(cabin)
	Lib.mesh_box(self, Vector3(1.44, cabin_h * 0.22, 1.62), Vector3(0, body_low + body_h * 0.5 + cabin_h * 0.86, 0.24), paint_m)
	# interior simple (asientos/oscuro)
	Lib.mesh_box(self, Vector3(1.28, cabin_h * 0.45, 1.45), Vector3(0, body_low + body_h * 0.45 + cabin_h * 0.35, 0.25), Lib.mat(Color(0.06,0.06,0.07),0.1,0.8), false)
	# cristales
	Lib.mesh_box(self, Vector3(1.44, cabin_h * 0.72, 1.62), Vector3(0, body_low + body_h * 0.5 + cabin_h * 0.54, 0.20), glass_m, false)
	Lib.mesh_box(self, Vector3(1.54, cabin_h * 0.42, 0.84), Vector3(0, body_low + body_h * 0.5 + cabin_h * 0.56, -0.62), glass_m, false)
	Lib.mesh_box(self, Vector3(1.50, cabin_h * 0.34, 0.64), Vector3(0, body_low + body_h * 0.5 + cabin_h * 0.52, 1.0), glass_m, false)
	# marcos de ventana
	for sx in [-0.76, 0.76]:
		Lib.mesh_box(self, Vector3(0.05, cabin_h * 0.75, 0.08), Vector3(sx, body_low + body_h * 0.5 + cabin_h * 0.52, -0.68), trim_m)
		Lib.mesh_box(self, Vector3(0.05, cabin_h * 0.75, 0.08), Vector3(sx, body_low + body_h * 0.5 + cabin_h * 0.52, 1.02), trim_m)
	# techo
	Lib.mesh_box(self, Vector3(1.46, 0.08, 1.45), Vector3(0, body_low + body_h * 0.5 + cabin_h, 0.22), paint_m)
	# pilares
	for sx in [-0.74, 0.74]:
		Lib.mesh_box(self, Vector3(0.09, cabin_h, 0.12), Vector3(sx, body_low + body_h * 0.5 + cabin_h * 0.5, -0.68), paint_m)
		Lib.mesh_box(self, Vector3(0.09, cabin_h, 0.12), Vector3(sx, body_low + body_h * 0.5 + cabin_h * 0.5, 1.04), paint_m)
		Lib.mesh_box(self, Vector3(0.08, cabin_h * 0.85, 0.10), Vector3(sx, body_low + body_h * 0.5 + cabin_h * 0.48, 0.18), trim_m)
	# paragolpes
	Lib.mesh_box(self, Vector3(2.02, 0.24, 0.30), Vector3(0, -0.10, -2.14), trim_m)
	Lib.mesh_box(self, Vector3(2.02, 0.24, 0.30), Vector3(0, -0.10, 2.14), trim_m)
	Lib.mesh_box(self, Vector3(1.65, 0.20, 0.08), Vector3(0, 0.14, -2.17), trim_m)
	Lib.mesh_box(self, Vector3(1.2, 0.06, 0.06), Vector3(0, -0.02, -2.20), chrome_m)
	# parrilla
	Lib.mesh_box(self, Vector3(0.96, 0.22, 0.06), Vector3(0, 0.10, -2.18), Lib.mat(Color(0.02, 0.02, 0.025), 0.8, 0.35))
	for gx in range(-3,4):
		Lib.mesh_box(self, Vector3(0.03, 0.16, 0.07), Vector3(gx * 0.12, 0.10, -2.18), chrome_m, false)
	# retrovisores
	for sx in [-0.94, 0.94]:
		Lib.mesh_box(self, Vector3(0.22, 0.10, 0.26), Vector3(sx, body_low + body_h * 0.58, -0.52), paint_m)
		Lib.mesh_box(self, Vector3(0.02, 0.08, 0.18), Vector3(sx * 1.05, body_low + body_h * 0.58, -0.52), glass_m, false)
	# faldones y líneas de carrocería
	Lib.mesh_box(self, Vector3(1.98, 0.12, 3.6), Vector3(0, -0.24, 0), trim_m)
	Lib.mesh_box(self, Vector3(1.99, 0.02, 3.0), Vector3(0, body_low + 0.02, 0), Lib.mat(paint.darkened(0.35),0.3,0.4), false)
	# faros
	var head_m := Lib.glow(Color(1.0, 0.93, 0.76), 3.0)
	for sx in [-0.62, 0.62]:
		var hm := head_m.duplicate() as StandardMaterial3D
		Lib.mesh_box(self, Vector3(0.42, 0.16, 0.05), Vector3(sx, 0.18, -2.15), hm, false)
		hm.emission_energy_multiplier = 0.15
		headlight_mats.append(hm)
	var tail_m := Lib.glow(Color(1.0, 0.06, 0.04), 2.0)
	for sx in [-0.66, 0.66]:
		var tm := tail_m.duplicate() as StandardMaterial3D
		Lib.mesh_box(self, Vector3(0.48, 0.15, 0.05), Vector3(sx, 0.2, 2.15), tm, false)
		brake_mats.append(tm)
	# matricula
	var plate := Label3D.new()
	plate.text = "PR %03d" % (randi() % 999)
	plate.font = Lib.FONT_BOLD
	plate.font_size = 28
	plate.pixel_size = 0.009
	plate.modulate = Color(0.85, 0.86, 0.88)
	plate.shaded = false
	plate.position = Vector3(0, 0.07, 2.16)
	self.add_child(plate)
	# luces
	for sx in [-0.62, 0.62]:
		var sl := SpotLight3D.new()
		sl.position = Vector3(sx, 0.22, -2.12)
		sl.rotation_degrees = Vector3(-4.0, 0, 0)
		sl.light_color = Color(1.0, 0.9, 0.72)
		sl.light_energy = 7.5
		sl.spot_range = 48.0
		sl.spot_angle = 34.0
		sl.spot_angle_attenuation = 1.2
		sl.spot_attenuation = 1.3
		sl.shadow_enabled = false
		sl.visible = false
		add_child(sl)
		headlight_lights.append(sl)

	if is_sport:
		# aleron
		Lib.mesh_box(self, Vector3(1.7, 0.06, 0.38), Vector3(0, 0.66, 1.85), trim_m)
		for sx in [-0.7, 0.7]:
			Lib.mesh_box(self, Vector3(0.07, 0.35, 0.16), Vector3(sx, 0.48, 1.85), trim_m)
		# difusor
		Lib.mesh_box(self, Vector3(1.6, 0.12, 0.3), Vector3(0, -0.26, 1.9), trim_m)
	if is_muscle:
		# franjas
		Lib.mesh_box(self, Vector3(0.22, 0.02, 3.6), Vector3(-0.28, body_low + body_h * 0.5 + 0.02, 0), trim_m, false)
		Lib.mesh_box(self, Vector3(0.22, 0.02, 3.6), Vector3(0.28, body_low + body_h * 0.5 + 0.02, 0), trim_m, false)
		# toma de aire
		Lib.mesh_box(self, Vector3(0.55, 0.18, 0.5), Vector3(0, body_low + body_h * 0.55, -1.35), trim_m)

	# tubos de escape
	var pipe_l := Lib.add_cylinder(self, 0.055, 0.35, Vector3(-0.55, -0.18, 2.12), chrome_m, 8)
	pipe_l.rotation_degrees.x = 90
	var pipe_r := Lib.add_cylinder(self, 0.055, 0.35, Vector3(0.55, -0.18, 2.12), chrome_m, 8)
	pipe_r.rotation_degrees.x = 90

	# colision del chasis
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(1.95, 0.82, 4.2)
	cs.shape = sh
	cs.position = Vector3(0, 0.05, 0)
	add_child(cs)

	# ruedas fisicas + visuales
	var positions := [
		Vector3(-0.94, -0.25, -1.34), Vector3(0.94, -0.25, -1.34),
		Vector3(-0.94, -0.25, 1.36), Vector3(0.94, -0.25, 1.36),
	]
	for i in range(4):
		var w := VehicleWheel3D.new()
		w.position = positions[i]
		w.wheel_radius = wheel_r
		w.wheel_rest_length = 0.16
		w.wheel_friction_slip = 2.9 if i < 2 else 2.6
		w.suspension_travel = 0.22
		w.suspension_stiffness = 38.0
		w.suspension_max_force = 9000.0
		w.damping_compression = 2.7
		w.damping_relaxation = 3.4
		w.use_as_steering = i < 2
		w.use_as_traction = i >= 2
		add_child(w)
		wheels.append(w)
		var steer := Node3D.new()
		w.add_child(steer)
		var spin := Node3D.new()
		steer.add_child(spin)
		var tire := Lib.add_cylinder(spin, wheel_r, 0.31, Vector3.ZERO, tire_m, 14)
		tire.rotation_degrees.z = 90
		var rim := Lib.add_cylinder(spin, wheel_r * 0.55, 0.32, Vector3.ZERO, rim_m, 10)
		rim.rotation_degrees.z = 90
		# radios
		for k in range(5):
			var spoke := Lib.mesh_box(spin, Vector3(0.04, wheel_r * 1.05, 0.05), Vector3.ZERO, rim_m, false)
			spoke.rotation.x = k * PI / 5.0
		steer_nodes.append(steer)
		spin_nodes.append(spin)

	# luces de neon bajo el coche
	var under := OmniLight3D.new()
	under.light_color = Color(0.15, 0.75, 1.0)
	under.light_energy = 0.6
	under.omni_range = 3.2
	under.position = Vector3(0, -0.45, 0)
	under.visible = false
	add_child(under)

	# humo / fuego
	smoke = _make_particles(Color(0.05, 0.05, 0.06, 0.35), 0.9, 24, 2.2)
	smoke.position = Vector3(0, 0.35, -1.7)
	add_child(smoke)
	smoke.emitting = false
	var fire := _make_particles(Color(1.0, 0.3, 0.05, 0.9), 0.5, 18, 0.7, true)
	fire.position = Vector3(0, 0.4, -1.6)
	add_child(fire)
	fire.emitting = false
	exhaust = _make_particles(Color(0.35, 0.37, 0.4, 0.35), 0.35, 10, 0.7)
	exhaust.position = Vector3(0, -0.25, 2.3)
	add_child(exhaust)
	exhaust.emitting = false
	tire_smoke = _make_particles(Color(0.4, 0.42, 0.45, 0.35), 0.8, 24, 0.9)
	tire_smoke.position = Vector3(0, -0.4, 1.5)
	add_child(tire_smoke)
	tire_smoke.emitting = false

	# barra de salud invisible en el mundo (la HUD la muestra)
	set_meta("fire_particles", fire)


func _make_particles(color: Color, life: float, amount: int, scale: float, fire := false) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.18
	p.direction = Vector3(0, 1, 0)
	p.spread = 25.0
	p.gravity = Vector3(0, 0.6, 0) if not fire else Vector3(0, 1.6, 0)
	p.initial_velocity_min = 0.3
	p.initial_velocity_max = 1.2
	p.scale_amount_min = scale * 0.5
	p.scale_amount_max = scale
	p.color = color
	p.local_coords = false
	var qm := QuadMesh.new()
	qm.size = Vector2(0.5, 0.5)
	var m := Lib.transparent(Color(1, 1, 1, 1))
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.vertex_color_use_as_albedo = true
	m.emission_enabled = fire
	m.emission = Color(1.0, 0.35, 0.05) if fire else Color(0, 0, 0)
	m.emission_energy_multiplier = 3.0
	qm.material = m
	p.mesh = qm
	return p


func _physics_process(delta: float) -> void:
	crash_cooldown = max(0.0, crash_cooldown - delta)
	if destroyed:
		if driver != null:
			driver.force_exit(true)
		return

	var speed := linear_velocity.length()
	for i in range(4):
		if i < steer_nodes.size():
			steer_nodes[i].rotation.y = wheels[i].steering
			var spin_speed := wheels[i].get_rpm() / 60.0 * TAU * delta
			spin_nodes[i].rotation.x = wrapf(spin_nodes[i].rotation.x - spin_speed, -PI, PI)

	if driver == null:
		if not freeze:
			for w in wheels:
				w.engine_force = 0.0
				w.brake = 9.0
			if speed < 0.35:
				freeze = true
		if engine_audio != null and engine_audio.playing:
			engine_audio.stop()
		if tire_audio != null and tire_audio.playing:
			tire_audio.stop()
		if tire_smoke != null:
			tire_smoke.emitting = false
		return

	freeze = false
	# signo de marcha
	var forward_speed := -linear_velocity.dot(global_transform.basis.z)
	var throttle := Input.get_action_strength("forward") - Input.get_action_strength("back")
	var steer_input := Input.get_action_strength("left") - Input.get_action_strength("right")
	var handbrake := Input.is_action_pressed("brake")
	var speed_norm := clampf(absf(forward_speed) / 42.0, 0.0, 1.0)
	var max_steer := clampf(2.2 / maxf(absf(forward_speed), 4.0), 0.05, 0.5)
	steering = move_toward(steering, steer_input * max_steer * STEER_SIGN, delta * 2.8)

	var engine := 0.0
	var brake := 0.0
	if throttle > 0.01:
		engine = throttle * 5800.0 * ENGINE_SIGN
	elif throttle < -0.01:
		if forward_speed > 1.5:
			brake = 26.0
		else:
			engine = throttle * 1900.0 * ENGINE_SIGN
	if handbrake:
		brake = 30.0
	if brake > 0.0:
		engine = 0.0
	if Input.is_action_just_pressed("headlights"):
		toggle_headlights()

	for i in range(4):
		var w := wheels[i]
		w.steering = steering if w.use_as_steering else 0.0
		w.engine_force = engine * (0.5 if w.use_as_traction else 0.0)
		w.brake = brake

	# carga aerodinamica para no despegar a alta velocidad
	var down := -global_transform.basis.y * (absf(forward_speed) * absf(forward_speed) * 1.1 + 200.0)
	apply_central_force(down)

	# audio del motor y ruedas
	if engine_audio != null:
		engine_audio.pitch_scale = clampf(0.65 + absf(forward_speed) / 38.0 * 1.4, 0.6, 2.1)
		engine_audio.volume_db = -13.0 + clampf(absf(forward_speed) / 40.0, 0.0, 1.0) * 4.0
	if tire_audio != null:
		var sliding := (handbrake and absf(forward_speed) > 5.0) or (absf(steering) > 0.3 and absf(forward_speed) > 20.0)
		if sliding and not tire_audio.playing:
			tire_audio.play()
		elif not sliding and tire_audio.playing:
			tire_audio.stop()
	if tire_smoke != null:
		tire_smoke.emitting = handbrake and absf(forward_speed) > 7.0
	if exhaust != null:
		exhaust.emitting = throttle > 0.5 and absf(forward_speed) < 30.0
	if brake > 0.0 and absf(forward_speed) > 1.0:
		for m in brake_mats:
			m.emission_energy_multiplier = 5.0
	else:
		for m in brake_mats:
			m.emission_energy_multiplier = 1.8

	# el jugador se mantiene sentado en el coche
	if driver != null and is_instance_valid(driver):
		driver.follow_car(self, delta)

	prev_speed = speed


func speed_kmh() -> float:
	return absf(-linear_velocity.dot(global_transform.basis.z)) * 3.6


func enter(p: Node) -> void:
	if destroyed:
		return
	driver = p
	is_entered = true
	freeze = false
	headlights_on = true
	_apply_headlights()
	if engine_audio == null:
		engine_audio = Sfx.make_loop_3d(self, "engine", -14.0, 45.0)
	if tire_audio == null:
		tire_audio = Sfx.make_loop_3d(self, "tire", -16.0, 35.0)
		tire_audio.stop()
	engine_audio.play()


func exit_vehicle() -> void:
	if driver != null:
		driver.following_car = false
	driver = null
	is_entered = false
	steering = 0.0
	if engine_audio != null:
		engine_audio.stop()
	if tire_audio != null:
		tire_audio.stop()
	for w in wheels:
		w.engine_force = 0.0
		w.brake = 12.0
	for m in brake_mats:
		m.emission_energy_multiplier = 1.8
	tire_smoke.emitting = false
	exhaust.emitting = false


func toggle_headlights() -> void:
	headlights_on = not headlights_on
	_apply_headlights()


func _apply_headlights() -> void:
	for l in headlight_lights:
		l.visible = headlights_on
	for m in headlight_mats:
		m.emission_energy_multiplier = 3.5 if headlights_on else 0.1


func _on_body_entered(body: Node) -> void:
	if crash_cooldown > 0.0 or destroyed:
		return
	var spd := prev_speed
	if body is Car:
		if spd > 13.0:
			take_damage((spd - 10.0) * 3.0, driver)
	if spd < 7.0:
		return
	crash_cooldown = 0.35
	if body.has_method("take_damage") and (body.is_in_group("enemies") or body.is_in_group("peds")):
		var dmg := 45.0 + spd * 5.0
		body.take_damage(dmg, global_position + Vector3.UP * 0.5, Vector3.UP, driver)
		Sfx.play_3d(self, "crash", global_position, 2.0, randf_range(0.8, 1.2))
	if spd > 14.0:
		take_damage((spd - 12.0) * 4.0, driver)
		Sfx.play_3d(self, "crash", global_position, -2.0, randf_range(0.7, 1.1))
		if driver != null and driver.has_method("add_shake"):
			driver.add_shake(clampf(spd / 40.0, 0.1, 0.8))


func take_damage(amount: float, source: Node = null) -> void:
	if destroyed:
		return
	health = maxf(0.0, health - amount)
	if health < max_health * 0.55:
		smoke.emitting = true
	if health < max_health * 0.25:
		var fire: CPUParticles3D = get_meta("fire_particles")
		if fire != null:
			fire.emitting = true
	if health <= 0.0:
		explode(source)


func explode(source: Node = null) -> void:
	if destroyed:
		return
	destroyed = true
	var pos := global_position
	if driver != null:
		var d := driver
		driver = null
		is_entered = false
		d.force_exit(true)
		d.take_damage(70.0, source)
	var world := get_tree().get_first_node_in_group("world")
	if world != null and world.has_method("spawn_explosion"):
		world.spawn_explosion(pos + Vector3.UP * 0.3, 9.0, 150.0, source)
	for m in mesh_list:
		if is_instance_valid(m):
			var charred := Lib.mat(Color(0.025, 0.023, 0.022), 0.25, 0.85)
			m.material_override = charred
	for l in headlight_lights:
		l.visible = false
	for m in headlight_mats:
		m.emission_energy_multiplier = 0.0
	for m in brake_mats:
		m.emission_energy_multiplier = 0.0
	var fire: CPUParticles3D = get_meta("fire_particles")
	if fire != null:
		fire.emitting = true
	if engine_audio != null:
		engine_audio.stop()
	if tire_audio != null:
		tire_audio.stop()
	freeze = true
