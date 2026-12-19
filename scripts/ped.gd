class_name Ped
extends CharacterBody3D

## Peaton: deambula por la ciudad y entra en panico cuando hay disparos.

var alive := true
var health := 30.0
var home := Vector3.ZERO
var target := Vector3.ZERO
var state := "walk"
var panic_timer := 0.0
var wait_timer := 0.0
var threat := Vector3.ZERO
var speed := 1.4
var walk_phase := 0.0
var visual: Node3D
var arms: Array = []
var legs: Array = []
var col_shape: CollisionShape3D
var rng := RandomNumberGenerator.new()
var world: Node


func _ready() -> void:
	add_to_group("peds")
	rng.randomize()
	collision_layer = Lib.ENEMY
	collision_mask = Lib.WORLD | Lib.PLAYER | Lib.VEHICLE | Lib.ENEMY
	floor_snap_length = 0.35
	world = get_tree().get_first_node_in_group("world")

	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.31
	capsule.height = 1.78
	col_shape = CollisionShape3D.new()
	col_shape.shape = capsule
	col_shape.position = Vector3(0, 0.89, 0)
	add_child(col_shape)

	var skins := [Color(0.57, 0.39, 0.28), Color(0.35, 0.22, 0.14), Color(0.72, 0.52, 0.38), Color(0.23, 0.14, 0.09)]
	var shirts := [Color(0.12, 0.16, 0.28), Color(0.35, 0.08, 0.1), Color(0.2, 0.3, 0.18), Color(0.5, 0.4, 0.15), Color(0.3, 0.3, 0.32), Color(0.55, 0.2, 0.35)]
	var pants := [Color(0.06, 0.07, 0.1), Color(0.15, 0.12, 0.1), Color(0.1, 0.13, 0.18)]
	var shirt: Color = shirts[rng.randi_range(0, shirts.size() - 1)]
	var skin: Color = skins[rng.randi_range(0, skins.size() - 1)]
	var pant: Color = pants[rng.randi_range(0, pants.size() - 1)]
	var h := Lib.humanoid(skin, shirt, pant, Color(0.25, 0.27, 0.3), false, false, false)
	visual = h["root"]
	add_child(visual)
	arms = h["arms"]
	legs = h["legs"]
	# bolsa / detalles
	if rng.randf() < 0.4:
		Lib.mesh_box(visual, Vector3(0.32, 0.32, 0.16), Vector3(0.36, 1.17, 0.02), Lib.mat(Color(0.06, 0.05, 0.04), 0.0, 0.9))
	if rng.randf() < 0.4:
		var hair := Lib.mat(Color(0.05, 0.03, 0.02), 0.0, 0.9)
		Lib.mesh_box(visual, Vector3(0.36, 0.14, 0.22), Vector3(0, 2.02, 0.06), hair)

	home = global_position
	target = home + Vector3(rng.randf_range(-10, 10), 0, rng.randf_range(-10, 10))


func _physics_process(delta: float) -> void:
	if not alive:
		return
	var w := get_tree().get_first_node_in_group("world")
	if w != null and "state" in w and str(w.state) != "playing":
		velocity = Vector3.ZERO
		return
	panic_timer = maxf(0.0, panic_timer - delta)
	if panic_timer > 0.0:
		state = "flee"
	else:
		state = "walk"
	var dir := Vector3.ZERO
	if state == "flee":
		dir = global_position - threat
		dir.y = 0
		if dir.length() < 0.5:
			dir = Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1))
		dir = dir.normalized()
		speed = 5.4
	elif state == "walk":
		var to_t := target - global_position
		to_t.y = 0
		if to_t.length() < 1.2:
			wait_timer -= delta
			if wait_timer <= 0.0:
				wait_timer = rng.randf_range(0.8, 3.5)
				target = home + Vector3(rng.randf_range(-11, 11), 0, rng.randf_range(-11, 11))
			dir = Vector3.ZERO
			speed = 0.0
		else:
			dir = to_t.normalized()
			speed = 1.35

	velocity.x = lerpf(velocity.x, dir.x * speed, clampf(delta * 8.0, 0.0, 1.0))
	velocity.z = lerpf(velocity.z, dir.z * speed, clampf(delta * 8.0, 0.0, 1.0))
	if not is_on_floor():
		velocity.y -= 22.0 * delta
	else:
		velocity.y = -0.4
	move_and_slide()
	if is_on_wall() and state == "walk":
		target = home + Vector3(rng.randf_range(-9, 9), 0, rng.randf_range(-9, 9))
	walk_phase += Vector2(velocity.x, velocity.z).length() * delta * 3.0

	var face := visual.rotation.y
	if dir.length() > 0.1:
		face = atan2(-dir.x, -dir.z)
	visual.rotation.y = lerp_angle(visual.rotation.y, face, clampf(delta * 8.0, 0.0, 1.0))
	var swing := sin(walk_phase) * clampf(Vector2(velocity.x, velocity.z).length() / 2.0, 0.0, 1.0) * 0.55
	legs[0].rotation.x = swing
	legs[1].rotation.x = -swing
	if state == "flee":
		arms[0].rotation.x = -2.4 + swing * 0.3
		arms[1].rotation.x = -2.4 - swing * 0.3
	else:
		arms[0].rotation.x = -swing * 0.55
		arms[1].rotation.x = swing * 0.55


func panic(from: Vector3) -> void:
	if not alive:
		return
	threat = from
	panic_timer = rng.randf_range(3.0, 5.0)
	state = "flee"


func take_damage(amount: float, hit_pos := Vector3.ZERO, normal := Vector3.UP, source: Node = null) -> bool:
	if not alive:
		return false
	health -= amount
	if hit_pos != Vector3.ZERO:
		Lib.blood(self, hit_pos, normal)
	panic(global_position + Vector3(1, 0, 1))
	Sfx.play_3d(self, "hurt", global_position + Vector3.UP, -8.0, rng.randf_range(1.2, 1.45), 18.0)
	if health <= 0.0:
		_die(source)
		return true
	return false


func _die(source: Node) -> void:
	if not alive:
		return
	alive = false
	remove_from_group("peds")
	collision_layer = 0
	collision_mask = 0
	col_shape.set_deferred("disabled", true)
	Lib.blood_pool(self, global_position)
	var fall := -1.0 if rng.randf() < 0.5 else 1.0
	var tw := create_tween()
	tw.tween_property(visual, "rotation:z", fall * PI * 0.5, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if world != null and world.has_method("on_ped_killed"):
		world.on_ped_killed(global_position, source)
	var timer := get_tree().create_timer(8.0)
	timer.timeout.connect(queue_free)
