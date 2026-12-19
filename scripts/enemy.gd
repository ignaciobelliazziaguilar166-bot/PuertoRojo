class_name Enemy
extends CharacterBody3D

## Miembro de banda, teniente o policia. IA de combate cuerpo a cuerpo y a distancia.

var is_cop := false
var is_lieutenant := false
var lieutenant_index := -1
var display_name := "MATON"
var health := 70.0
var max_health := 70.0
var dead := false
var alerted := false
var state := "idle"
var home := Vector3.ZERO
var player: Player
var world: Node
var speed := 3.5
var detect_range := 30.0
var shoot_range := 34.0
var damage := 3.5
var weapon_sound := "pistol"
var burst_size := 2
var shoot_timer := 1.0
var burst_left := 0
var shot_interval := 0.0
var strafe_dir := 1.0
var strafe_timer := 2.0
var avoid_timer := 0.0
var avoid_dir := 1.0
var walk_phase := 0.0
var visual: Node3D
var arms: Array = []
var legs: Array = []
var muzzle: Marker3D
var col_shape: CollisionShape3D
var bar: Dictionary
var marker: Node3D
var marker_mat: StandardMaterial3D
var rng := RandomNumberGenerator.new()
var los_timer := 0.0
var can_see := false
var roam_target := Vector3.ZERO
var roam_timer := 0.0
var lose_timer := 0.0
var shoot_pose := 0.0
var drop_pickup := false


func _ready() -> void:
	add_to_group("enemies")
	rng.randomize()
	collision_layer = Lib.ENEMY
	collision_mask = Lib.WORLD | Lib.PLAYER | Lib.VEHICLE | Lib.ENEMY
	floor_snap_length = 0.35
	floor_max_angle = deg_to_rad(55.0)
	player = get_tree().get_first_node_in_group("player") as Player
	world = get_tree().get_first_node_in_group("world")
	home = global_position

	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.33
	capsule.height = 1.8
	col_shape = CollisionShape3D.new()
	col_shape.shape = capsule
	col_shape.position = Vector3(0, 0.9, 0)
	add_child(col_shape)

	var skin := Color(0.56, 0.38, 0.27)
	var shirt := Color(0.28, 0.035, 0.04)
	var pants := Color(0.035, 0.035, 0.045)
	var accent := Color(0.6, 0.05, 0.06)
	var cap := false
	var gun_kind := "pistol"
	if is_cop:
		shirt = Color(0.035, 0.07, 0.16)
		pants = Color(0.022, 0.025, 0.04)
		accent = Color(0.08, 0.18, 0.38)
		cap = true
		gun_kind = "smg"
		weapon_sound = "smg"
		damage = 3.2
		burst_size = 3
		speed = 3.7
		detect_range = 200.0
		shoot_range = 32.0
		max_health = 75.0
	elif is_lieutenant:
		shirt = Color(0.72, 0.7, 0.65)
		pants = Color(0.72, 0.7, 0.65)
		accent = Color(0.75, 0.04, 0.05)
		gun_kind = "smg"
		weapon_sound = "smg"
		damage = 6.0
		burst_size = 4
		speed = 3.0
		detect_range = 40.0
		shoot_range = 34.0
		max_health = 170.0
	health = max_health

	var h := Lib.humanoid(skin, shirt, pants, accent, cap, is_lieutenant, true, gun_kind)
	visual = h["root"]
	add_child(visual)
	arms = h["arms"]
	legs = h["legs"]
	muzzle = h["muzzle"]

	bar = Lib.add_healthbar(self, 2.25)
	bar["node"].visible = false
	if is_lieutenant:
		bar["node"].visible = true
		marker = Node3D.new()
		marker.position = Vector3(0, 3.1, 0)
		add_child(marker)
		var mat_d := Lib.glow(Color(1.0, 0.72, 0.12), 5.0)
		mat_d.no_depth_test = true
		marker_mat = mat_d
		var diamond := Lib.mesh_box(marker, Vector3(0.55, 0.55, 0.10), Vector3.ZERO, mat_d, false)
		diamond.rotation_degrees.z = 45.0

	if is_cop:
		display_name = "POLICÍA"
	elif is_lieutenant:
		display_name = "TENIENTE"
	else:
		display_name = "MATÓN"

	roam_target = global_position
	shoot_timer = rng.randf_range(1.2, 2.5)


func set_home(p: Vector3) -> void:
	home = p
	if global_position.distance_to(p) < 0.01:
		global_position = p


func set_stats() -> void:
	pass


func _physics_process(delta: float) -> void:
	if dead:
		return
	if world != null and "state" in world and str(world.state) != "playing":
		# en titulo/pausa/fin: quedarse quieto y no disparar
		velocity = Vector3.ZERO
		if not is_on_floor():
			velocity.y -= 22.0 * delta
			move_and_slide()
		return
	if player == null or not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player") as Player
		if player == null:
			return
	_update_ai(delta)
	_update_movement(delta)
	_update_shooting(delta)
	_animate(delta)


func _update_ai(delta: float) -> void:
	los_timer -= delta
	if los_timer <= 0.0:
		los_timer = 0.22
		can_see = _check_los()
	var target := _target_position()
	var dist := global_position.distance_to(target)
	if player.dead:
		alerted = false
		if is_cop:
			state = "idle"
		return
	var detection_distance := detect_range
	if is_cop:
		var police_on := true
		if world != null and "police_active" in world:
			police_on = bool(world.police_active)
		if police_on:
			alerted = true
	if dist < detection_distance and can_see:
		alerted = true
		lose_timer = 0.0
	elif alerted:
		lose_timer += delta
		if lose_timer > 9.0 and dist > 75.0:
			alerted = false
			lose_timer = 0.0
	if alerted:
		state = "attack"
	else:
		state = "idle"


func _update_movement(delta: float) -> void:
	var target := _target_position()
	var to_target := target - global_position
	to_target.y = 0.0
	var dist := to_target.length()
	var dir := to_target.normalized() if dist > 0.1 else Vector3.ZERO
	var desired := Vector3.ZERO
	var face_yaw := visual.rotation.y

	if state == "attack":
		face_yaw = atan2(-dir.x, -dir.z)
		var stop_dist := 12.0 if not is_lieutenant else 14.0
		if dist > stop_dist + 4.0:
			desired = dir * speed
		elif dist < stop_dist - 4.0:
			desired = -dir * speed * 0.8
		else:
			strafe_timer -= delta
			if strafe_timer <= 0.0:
				strafe_timer = rng.randf_range(1.4, 3.0)
				strafe_dir = -1.0 if rng.randf() < 0.5 else 1.0
			var side := dir.cross(Vector3.UP) * strafe_dir
			desired = side * speed * 0.55
			# acercarse un poco si esta muy lejos
			if dist > shoot_range * 0.75:
				desired += dir * speed * 0.25
	else:
		# deambular cerca del punto de guardia
		roam_timer -= delta
		if roam_timer <= 0.0:
			roam_timer = rng.randf_range(2.0, 5.0)
			roam_target = home + Vector3(rng.randf_range(-4, 4), 0, rng.randf_range(-4, 4))
		var to_roam := roam_target - global_position
		if to_roam.length() > 1.0:
			desired = to_roam.normalized() * speed * 0.32
			face_yaw = atan2(-desired.x, -desired.z)

	if avoid_timer > 0.0:
		avoid_timer -= delta
		desired = desired.rotated(Vector3.UP, avoid_dir * 1.15)
		face_yaw = atan2(-desired.x, -desired.z)

	# separacion de otros enemigos
	for other in get_tree().get_nodes_in_group("enemies"):
		if other == self:
			continue
		var d: float = global_position.distance_to(other.global_position)
		if d < 1.4 and d > 0.01:
			desired += (global_position - other.global_position).normalized() * (1.4 - d) * 2.2

	var accel := 9.0
	velocity.x = lerpf(velocity.x, desired.x, clampf(accel * delta, 0.0, 1.0))
	velocity.z = lerpf(velocity.z, desired.z, clampf(accel * delta, 0.0, 1.0))
	if not is_on_floor():
		velocity.y -= 22.0 * delta
	else:
		velocity.y = -0.4
	move_and_slide()
	if is_on_wall():
		avoid_timer = 0.55
		avoid_dir = -1.0 if rng.randf() < 0.5 else 1.0

	visual.rotation.y = lerp_angle(visual.rotation.y, face_yaw, clampf(delta * 9.0, 0.0, 1.0))
	walk_phase += Vector2(velocity.x, velocity.z).length() * delta * 2.4


func _update_shooting(delta: float) -> void:
	shoot_pose = move_toward(shoot_pose, 1.0 if state == "attack" and can_see else 0.0, delta * 5.0)
	if player == null or player.dead:
		return
	var target := _target_position()
	var dist := global_position.distance_to(target)
	shoot_timer -= delta
	shot_interval -= delta
	if state != "attack" or not can_see or dist > shoot_range:
		burst_left = 0
		return
	if burst_left > 0:
		if shot_interval <= 0.0:
			_fire_one()
			burst_left -= 1
			shot_interval = 0.17 if not is_lieutenant else 0.14
		return
	if shoot_timer <= 0.0:
		burst_left = burst_size + rng.randi_range(0, 1)
		shot_interval = 0.0
		shoot_timer = rng.randf_range(1.7, 2.8) if not is_cop else rng.randf_range(1.3, 2.1)
		if is_lieutenant:
			shoot_timer *= 0.9


func _fire_one() -> void:
	if player == null or player.dead:
		return
	var target := _target_position()
	var from := muzzle.global_position if muzzle != null else global_position + Vector3.UP * 1.3
	var dir := (target - from).normalized()
	var spread := 0.075 if not is_cop else 0.08
	if is_lieutenant:
		spread = 0.055
	dir += Vector3(rng.randf_range(-spread, spread), rng.randf_range(-spread, spread), rng.randf_range(-spread, spread))
	dir = dir.normalized()
	var end := from + dir * 60.0
	var q := PhysicsRayQueryParameters3D.create(from, end, Lib.WORLD | Lib.PLAYER | Lib.VEHICLE)
	q.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	var hit_pos := end
	if not hit.is_empty():
		hit_pos = hit["position"]
		var collider = hit["collider"]
		if collider == player:
			player.take_damage(damage, hit_pos, hit["normal"], self)
		elif collider is Car:
			collider.take_damage(damage * 0.9, self)
		else:
			Lib.impact(self, hit_pos, hit["normal"], Color(1.0, 0.7, 0.3))
	Lib.tracer(self, from, hit_pos, Color(1.0, 0.45, 0.25))
	Lib.muzzle_flash(get_tree().current_scene, from, dir)
	Sfx.play_3d(self, weapon_sound, from, -3.0, rng.randf_range(0.94, 1.06), 120.0)
	if world != null and world.has_method("notify_gunshot"):
		world.notify_gunshot(global_position)


func _target_position() -> Vector3:
	if player == null:
		return global_position
	if player.driving != null:
		return player.driving.global_position + Vector3.UP * 0.8
	return player.global_position + Vector3.UP * 1.2


func _check_los() -> bool:
	if player == null or player.dead:
		return false
	var from := global_position + Vector3.UP * 1.45
	var to := _target_position()
	var q := PhysicsRayQueryParameters3D.create(from, to, Lib.WORLD)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return hit.is_empty()


func _animate(delta: float) -> void:
	var hs := Vector2(velocity.x, velocity.z).length()
	var swing := sin(walk_phase) * clampf(hs / 4.0, 0.0, 1.0) * 0.5
	legs[0].rotation.x = swing
	legs[1].rotation.x = -swing
	arms[0].rotation.x = -swing * 0.5
	arms[1].rotation.x = -0.38
	arms[1].rotation.z = 0.12 * shoot_pose

	if bar.has("fill"):
		var ratio := clampf(health / max_health, 0.0, 1.0)
		var fill: MeshInstance3D = bar["fill"]
		fill.scale.x = maxf(0.001, ratio)
		fill.position.x = -(1.0 - ratio) * 0.5
		var m: StandardMaterial3D = bar["mat"]
		var c := Color(0.3, 0.95, 0.35).lerp(Color(1.0, 0.12, 0.08), 1.0 - ratio)
		m.albedo_color = c
		m.emission = c
		if not is_lieutenant:
			bar["node"].visible = health < max_health - 0.1
	if marker != null:
		marker.rotate_y(delta * 2.4)
		marker.position.y = 3.1 + sin(Time.get_ticks_msec() * 0.003) * 0.18


func take_damage(amount: float, hit_pos := Vector3.ZERO, normal := Vector3.UP, source: Node = null) -> bool:
	if dead:
		return false
	health -= amount
	if bar.has("node"):
		bar["node"].visible = true
	if hit_pos != Vector3.ZERO:
		Lib.blood(self, hit_pos, normal)
	if not alerted:
		alerted = true
		state = "attack"
		# alertar a companeros cercanos
		for other in get_tree().get_nodes_in_group("enemies"):
			if other == self or other.is_cop or other.dead:
				continue
			if global_position.distance_to(other.global_position) < 13.0:
				other.alerted = true
	if health <= 0.0:
		_die(source)
		return true
	Sfx.play_3d(self, "hurt", global_position + Vector3.UP, -10.0, rng.randf_range(0.9, 1.1), 15.0)
	return false


func _die(source: Node) -> void:
	if dead:
		return
	dead = true
	remove_from_group("enemies")
	collision_layer = 0
	collision_mask = 0
	col_shape.set_deferred("disabled", true)
	if bar.has("node"):
		bar["node"].visible = false
	if marker != null:
		marker.visible = false
	Lib.blood_pool(self, global_position)
	var fall_dir := -1.0 if rng.randf() < 0.5 else 1.0
	var tw := create_tween()
	tw.tween_property(visual, "rotation:z", fall_dir * PI * 0.5, 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if world != null and world.has_method("on_enemy_killed"):
		world.on_enemy_killed(self, source)
	if drop_pickup or rng.randf() < 0.28:
		if world != null and world.has_method("spawn_pickup"):
			world.spawn_pickup(global_position + Vector3.UP * 0.4, "ammo")
	var timer := get_tree().create_timer(9.0)
	timer.timeout.connect(queue_free)
