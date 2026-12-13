class_name Explosion
extends Node3D

## Explosion: onda expansiva, dano radial, luz, humo y escombros.

var radius := 8.0
var damage := 150.0
var source: Node = null
var time := 0.0
var life := 2.6
var light: OmniLight3D
var fireball: MeshInstance3D
var ring: MeshInstance3D
var fire_mat: StandardMaterial3D
var ring_mat: StandardMaterial3D


func _ready() -> void:
	add_to_group("effects")
	var y := global_position.y
	global_position.y = maxf(y, 0.15)

	# bola de fuego
	fireball = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = 16
	sm.rings = 8
	fireball.mesh = sm
	fire_mat = Lib.glow(Color(1.0, 0.45, 0.08), 9.0)
	fire_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fire_mat.albedo_color = Color(1.0, 0.5, 0.1, 0.95)
	fireball.material_override = fire_mat
	fireball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fireball.scale = Vector3.ONE * 0.2
	add_child(fireball)

	# anillo de choque
	ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.86
	tm.outer_radius = 1.0
	tm.rings = 40
	tm.ring_segments = 8
	ring.mesh = tm
	ring_mat = Lib.glow(Color(1.0, 0.7, 0.35), 4.0)
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring_mat.albedo_color = Color(1.0, 0.75, 0.4, 0.6)
	ring.material_override = ring_mat
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.scale = Vector3.ONE * 0.4
	ring.position = Vector3(0, 0.1, 0)
	add_child(ring)

	# particulas de fuego
	var fire := _particles(Color(1.0, 0.42, 0.06, 0.95), 0.8, 34, 6.0, 12.0, true)
	add_child(fire)
	fire.emitting = true
	# humo
	var smoke := _particles(Color(0.09, 0.09, 0.1, 0.6), 2.2, 26, 1.6, 5.0, false)
	smoke.direction = Vector3(0, 1, 0)
	smoke.gravity = Vector3(0, 1.2, 0)
	add_child(smoke)
	smoke.emitting = true
	# chispas
	var sparks := _particles(Color(1.0, 0.75, 0.3, 1.0), 0.9, 26, 9.0, 22.0, true)
	sparks.gravity = Vector3(0, -18, 0)
	sparks.scale_amount_min = 0.035
	sparks.scale_amount_max = 0.08
	add_child(sparks)
	sparks.emitting = true

	light = OmniLight3D.new()
	light.light_color = Color(1.0, 0.55, 0.18)
	light.light_energy = 14.0
	light.omni_range = radius * 2.4
	light.omni_attenuation = 1.6
	light.position = Vector3(0, 0.6, 0)
	add_child(light)

	# sonido
	Sfx.play_3d(self, "explosion", global_position, 6.0, randf_range(0.85, 1.05), 260.0)
	_apply_damage()
	_shake_nearby()

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(fireball, "scale", Vector3.ONE * radius * 0.72, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(fire_mat, "albedo_color:a", 0.0, 0.55)
	tw.tween_property(fire_mat, "emission_energy_multiplier", 0.0, 0.75)
	tw.tween_property(ring, "scale", Vector3.ONE * radius * 2.1, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(ring_mat, "albedo_color:a", 0.0, 0.5)
	tw.tween_property(light, "light_energy", 0.0, 0.65)


func _process(delta: float) -> void:
	time += delta
	if light != null and time < 0.5:
		light.light_energy = lerpf(14.0, 2.0, time / 0.5)
	if time > life:
		queue_free()


func _particles(color: Color, lifetime: float, amount: int, vel_min: float, vel_max: float, emissive: bool) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = lifetime
	p.one_shot = true
	p.explosiveness = 1.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.45
	p.direction = Vector3(0, 0.6, 0)
	p.spread = 70.0
	p.initial_velocity_min = vel_min
	p.initial_velocity_max = vel_max
	p.damping_min = 3.0
	p.damping_max = 7.0
	p.gravity = Vector3(0, 2.0, 0)
	p.scale_amount_min = 0.35
	p.scale_amount_max = 1.0
	p.color = color
	p.local_coords = false
	var qm := QuadMesh.new()
	qm.size = Vector2(1.1, 1.1)
	var m := Lib.transparent(Color(1, 1, 1, 1))
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.vertex_color_use_as_albedo = true
	if emissive:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = 3.5
	qm.material = m
	p.mesh = qm
	return p


func _apply_damage() -> void:
	var origin := global_position
	var hit_any := false
	for e in get_tree().get_nodes_in_group("enemies"):
		var d: float = origin.distance_to(e.global_position)
		if d < radius:
			var falloff := 1.0 - clampf(d / radius, 0.0, 1.0)
			var dmg := damage * (0.35 + falloff * 0.65)
			if e.has_method("take_damage"):
				e.take_damage(dmg, e.global_position + Vector3.UP, (e.global_position - origin).normalized(), source)
				hit_any = true
	for ped in get_tree().get_nodes_in_group("peds"):
		var d: float = origin.distance_to(ped.global_position)
		if d < radius and ped.has_method("take_damage"):
			var falloff := 1.0 - clampf(d / radius, 0.0, 1.0)
			ped.take_damage(damage * (0.5 + falloff * 0.8), ped.global_position + Vector3.UP, Vector3.UP, source)
	for v in get_tree().get_nodes_in_group("vehicles"):
		var d: float = origin.distance_to(v.global_position)
		if d < radius * 1.15 and v.has_method("take_damage"):
			var falloff := 1.0 - clampf(d / (radius * 1.15), 0.0, 1.0)
			v.take_damage(damage * (0.25 + falloff * 0.55), source)
	var player := get_tree().get_first_node_in_group("player")
	if player != null and is_instance_valid(player) and not player.dead:
		var target: Vector3 = player.global_position
		if player.driving != null:
			target = player.driving.global_position
		var d: float = origin.distance_to(target)
		if d < radius:
			var falloff := 1.0 - clampf(d / radius, 0.0, 1.0)
			player.take_damage(damage * (0.15 + falloff * 0.45), target, (target - origin).normalized(), source)
	if hit_any:
		var world := get_tree().get_first_node_in_group("world")
		if world != null and world.has_method("notify_explosion"):
			world.notify_explosion(origin)


func _shake_nearby() -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player == null:
		return
	var d: float = global_position.distance_to(player.global_position)
	if d < radius * 4.0 and player.has_method("add_shake"):
		player.add_shake(clampf(1.0 - d / (radius * 4.0), 0.0, 1.0) * 1.6)
