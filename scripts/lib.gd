class_name Lib
extends RefCounted

## Utilidades compartidas: materiales, geometria, personajes y efectos.

const WORLD := 1
const PLAYER := 2
const ENEMY := 4
const VEHICLE := 8
const PICKUP := 16
const PROJECTILE := 32
const FX := 64

const FONT_BOLD := preload("res://ui/Rajdhani-Bold.ttf")
const FONT_MEDIUM := preload("res://ui/Rajdhani-Medium.ttf")
const FONT_TITLE := preload("res://ui/BebasNeue-Regular.ttf")

static var _mat_cache := {}


static func mat(color: Color, metallic := 0.0, roughness := 0.6, emission := Color.BLACK, energy := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metallic
	m.roughness = roughness
	if emission != Color.BLACK:
		m.emission_enabled = true
		m.emission = emission
		m.emission_energy_multiplier = energy
	return m


static func glow(color: Color, energy := 2.0, unshaded := true) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


static func transparent(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


static func add_mesh(parent: Node3D, mesh: Mesh, pos: Vector3, material: Material, shadows := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.position = pos
	if not shadows:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func mesh_box(parent: Node3D, size: Vector3, pos: Vector3, material: Material, shadows := true) -> MeshInstance3D:
	var bm := BoxMesh.new()
	bm.size = size
	return add_mesh(parent, bm, pos, material, shadows)


static func add_box(parent: Node3D, size: Vector3, pos: Vector3, material: Material, shadows := true) -> MeshInstance3D:
	return mesh_box(parent, size, pos, material, shadows)


static func add_collider(parent: Node3D, size: Vector3, pos: Vector3, yaw := 0.0, layer := WORLD) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = layer
	body.collision_mask = 0
	body.position = pos
	body.rotation.y = yaw
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	parent.add_child(body)
	return body


static func static_box(parent: Node3D, size: Vector3, pos: Vector3, material: Material, yaw := 0.0, shadows := true) -> StaticBody3D:
	var body := add_collider(parent, size, pos, yaw)
	var mi := mesh_box(body, size, Vector3.ZERO, material, shadows)
	mi.rotation.y = -yaw
	return body


static func add_cylinder(parent: Node3D, radius: float, height: float, pos: Vector3, material: Material, segments := 12) -> MeshInstance3D:
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = height
	cm.radial_segments = segments
	cm.rings = 1
	return add_mesh(parent, cm, pos, material, false)


static func add_sphere(parent: Node3D, radius: float, pos: Vector3, material: Material, segments := 12) -> MeshInstance3D:
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 2.0
	sm.radial_segments = segments
	sm.rings = max(4, segments / 2)
	return add_mesh(parent, sm, pos, material, false)


static func humanoid(skin: Color, shirt: Color, pants: Color, accent: Color, cap := false, coat := false, with_gun := true, gun_kind := "pistol") -> Dictionary:
	var root := Node3D.new()
	root.name = "Visual"
	var skin_m := mat(skin, 0.05, 0.55)
	var shirt_m := mat(shirt, 0.02, 0.72)
	var pants_m := mat(pants, 0.03, 0.78)
	var accent_m := mat(accent, 0.08, 0.45)
	var dark_m := mat(Color(0.04, 0.04, 0.05), 0.15, 0.55)
	var shoe_m := mat(Color(0.06, 0.06, 0.07), 0.12, 0.42)
	var hair_m := mat(Color(0.05, 0.035, 0.03), 0.05, 0.85)

	# piernas (más proporción y volumen)
	var legs := []
	for side in [-1.0, 1.0]:
		var hip := Node3D.new()
		hip.position = Vector3(0.17 * side, 0.96, 0.0)
		root.add_child(hip)
		# muslo
		var thigh := add_cylinder(hip, 0.115, 0.42, Vector3(0, -0.22, 0), pants_m, 10)
		thigh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# rodilla/pantorrilla
		var calf := add_cylinder(hip, 0.095, 0.40, Vector3(0, -0.60, 0.01), pants_m, 10)
		calf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# zapato
		mesh_box(hip, Vector3(0.16, 0.11, 0.34), Vector3(0, -0.84, -0.05), shoe_m, false)
		mesh_box(hip, Vector3(0.15, 0.05, 0.30), Vector3(0, -0.78, -0.02), dark_m, false)
		legs.append(hip)

	# cadera y torso
	mesh_box(root, Vector3(0.42, 0.20, 0.26), Vector3(0, 1.00, 0), pants_m)
	mesh_box(root, Vector3(0.50, 0.54, 0.30), Vector3(0, 1.35, 0), shirt_m)
	# pecho/hombros suaves
	add_sphere(root, 0.17, Vector3(-0.10, 1.50, -0.02), shirt_m, 10)
	add_sphere(root, 0.17, Vector3(0.10, 1.50, -0.02), shirt_m, 10)
	# cinturón
	mesh_box(root, Vector3(0.44, 0.07, 0.28), Vector3(0, 1.10, 0), accent_m)
	mesh_box(root, Vector3(0.06, 0.05, 0.02), Vector3(0, 1.10, -0.145), mat(Color(0.75,0.72,0.55),0.8,0.25))
	# cuello
	var neck := add_cylinder(root, 0.075, 0.12, Vector3(0, 1.70, 0), skin_m, 10)
	neck.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# cabeza
	add_sphere(root, 0.175, Vector3(0, 1.88, 0), skin_m, 14)
	# cara/detalles
	mesh_box(root, Vector3(0.18, 0.06, 0.04), Vector3(0, 1.83, -0.15), mat(skin.darkened(0.12),0.0,0.7), false) # nariz/sombra
	mesh_box(root, Vector3(0.22, 0.03, 0.02), Vector3(0, 1.77, -0.16), mat(Color(0.18,0.08,0.08),0.1,0.6), false) # boca
	mesh_box(root, Vector3(0.06, 0.02, 0.01), Vector3(-0.06, 1.92, -0.165), mat(Color(0.08,0.08,0.1),0.1,0.3), false)
	mesh_box(root, Vector3(0.06, 0.02, 0.01), Vector3(0.06, 1.92, -0.165), mat(Color(0.08,0.08,0.1),0.1,0.3), false)
	# pelo/casco
	mesh_box(root, Vector3(0.32, 0.14, 0.34), Vector3(0, 2.00, 0.01), hair_m)
	mesh_box(root, Vector3(0.30, 0.10, 0.20), Vector3(0, 1.98, 0.10), hair_m)
	if cap:
		var cap_m := mat(accent, 0.05, 0.55)
		mesh_box(root, Vector3(0.36, 0.08, 0.36), Vector3(0, 2.03, 0.0), cap_m)
		mesh_box(root, Vector3(0.34, 0.04, 0.24), Vector3(0, 2.0, -0.20), cap_m)

	# chaqueta/abrigo detalle
	if coat:
		mesh_box(root, Vector3(0.56, 0.58, 0.34), Vector3(0, 1.34, 0), accent_m)
		mesh_box(root, Vector3(0.20, 0.50, 0.02), Vector3(0, 1.36, -0.175), mat(accent.darkened(0.25),0.0,0.8), false)

	# brazos
	var arms := []
	for side in [-1.0, 1.0]:
		var shoulder := Node3D.new()
		shoulder.position = Vector3(0.36 * side, 1.58, 0.0)
		root.add_child(shoulder)
		# hombro
		add_sphere(shoulder, 0.095, Vector3(0, -0.02, 0), shirt_m, 8)
		# brazo superior
		var upper := add_cylinder(shoulder, 0.085, 0.28, Vector3(0, -0.18, 0), shirt_m, 10)
		upper.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# antebrazo
		var lower := add_cylinder(shoulder, 0.072, 0.26, Vector3(0, -0.44, 0), shirt_m if coat else skin_m, 10)
		lower.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# mano
		add_sphere(shoulder, 0.075, Vector3(0, -0.60, 0), skin_m, 8)
		if coat:
			mesh_box(shoulder, Vector3(0.18, 0.24, 0.20), Vector3(0, -0.12, 0), accent_m)
		arms.append(shoulder)

	# arma en la mano derecha (lado +X mirando hacia -Z)
	var gun: Node3D = null
	var muzzle: Marker3D = null
	if with_gun:
		gun = gun_model(gun_kind)
		gun.position = Vector3(0.0, -0.60, -0.10)
		arms[1].add_child(gun)
		muzzle = Marker3D.new()
		muzzle.name = "Muzzle"
		muzzle.position = Vector3(0, 0, -0.64)
		gun.add_child(muzzle)

	_disable_shadows(root)
	return {
		"root": root,
		"legs": legs,
		"arms": arms,
		"gun": gun,
		"muzzle": muzzle,
		"head_y": 1.9,
	}


static func _disable_shadows(node: Node) -> void:
	if node is GeometryInstance3D:
		(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in node.get_children():
		_disable_shadows(c)


static func gun_model(kind: String) -> Node3D:
	var g := Node3D.new()
	var metal := mat(Color(0.075, 0.08, 0.09), 0.85, 0.32)
	var dark := mat(Color(0.025, 0.027, 0.03), 0.6, 0.5)
	var wood := mat(Color(0.19, 0.09, 0.045), 0.1, 0.7)
	match kind:
		"pistol":
			mesh_box(g, Vector3(0.055, 0.075, 0.28), Vector3(0, 0.02, -0.06), metal)
			mesh_box(g, Vector3(0.05, 0.16, 0.075), Vector3(0, -0.08, 0.015), dark)
			mesh_box(g, Vector3(0.03, 0.035, 0.06), Vector3(0, 0.065, 0.05), metal)
		"smg":
			mesh_box(g, Vector3(0.07, 0.11, 0.46), Vector3(0, 0.01, -0.10), metal)
			mesh_box(g, Vector3(0.05, 0.20, 0.09), Vector3(0, -0.13, -0.02), dark)
			mesh_box(g, Vector3(0.04, 0.05, 0.18), Vector3(0, 0.08, -0.10), dark)
			mesh_box(g, Vector3(0.05, 0.20, 0.10), Vector3(0, -0.13, 0.12), dark)
			mesh_box(g, Vector3(0.05, 0.06, 0.22), Vector3(0, 0.02, 0.20), dark)
		"shotgun":
			mesh_box(g, Vector3(0.07, 0.09, 0.86), Vector3(0, 0.02, -0.20), metal)
			var barrel := add_cylinder(g, 0.022, 0.72, Vector3(0.03, 0.075, -0.26), dark, 8)
			barrel.rotation_degrees.x = 90
			mesh_box(g, Vector3(0.065, 0.07, 0.26), Vector3(0, -0.02, 0.20), wood)
			mesh_box(g, Vector3(0.07, 0.10, 0.18), Vector3(0, -0.02, -0.42), wood)
		"rocket":
			var tube := add_cylinder(g, 0.085, 1.0, Vector3(0, 0.04, -0.12), mat(Color(0.16, 0.18, 0.15), 0.4, 0.6), 12)
			tube.rotation_degrees.x = 90
			mesh_box(g, Vector3(0.10, 0.13, 0.22), Vector3(0, 0.16, -0.05), dark)
			mesh_box(g, Vector3(0.06, 0.25, 0.10), Vector3(0, -0.12, 0.12), dark)
			mesh_box(g, Vector3(0.14, 0.12, 0.18), Vector3(0, 0.04, 0.36), metal)
	return g


static func add_healthbar(parent: Node3D, height: float) -> Dictionary:
	var back := Node3D.new()
	parent.add_child(back)
	var bg_mat := glow(Color(0.02, 0.02, 0.03), 1.0)
	var fg_mat := glow(Color(0.3, 0.95, 0.35), 1.4)
	var bg := mesh_box(back, Vector3(1.04, 0.10, 0.01), Vector3.ZERO, bg_mat, false)
	bg_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	var fill := mesh_box(back, Vector3(1.0, 0.07, 0.012), Vector3.ZERO, fg_mat, false)
	fg_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	back.position = Vector3(0, height, 0)
	return {"node": back, "fill": fill, "mat": fg_mat}


static func flash_light(parent: Node3D, pos: Vector3, color: Color, energy: float, light_range: float, duration := 0.08) -> void:
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = energy
	light.omni_range = light_range
	light.position = pos
	parent.add_child(light)
	var tw := light.create_tween()
	tw.tween_property(light, "light_energy", 0.0, duration)
	tw.tween_callback(light.queue_free)


static func muzzle_flash(parent: Node3D, pos: Vector3, direction: Vector3) -> void:
	var flash := Node3D.new()
	parent.add_child(flash)
	flash.global_position = pos
	flash.look_at(pos + direction, Vector3.UP)
	var m := glow(Color(1.0, 0.62, 0.22), 5.0)
	var mesh := mesh_box(flash, Vector3(0.16, 0.16, 0.55), Vector3(0, 0, -0.25), m, false)
	mesh.rotation_degrees.x = 0
	add_sphere(flash, 0.12, Vector3.ZERO, m, 8)
	var tw := flash.create_tween()
	tw.tween_property(mesh, "scale", Vector3(0.1, 0.1, 0.1), 0.055)
	tw.tween_callback(flash.queue_free)
	flash_light(parent, pos, Color(1.0, 0.6, 0.2), 3.0, 6.0, 0.07)


static func tracer(parent: Node3D, from: Vector3, to: Vector3, color := Color(1.0, 0.75, 0.35)) -> void:
	var dist := from.distance_to(to)
	if dist < 0.2:
		return
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.018
	cm.bottom_radius = 0.018
	cm.height = 1.0
	cm.radial_segments = 5
	cm.rings = 1
	mi.mesh = cm
	var m := transparent(Color(color.r, color.g, color.b, 0.85))
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = 4.0
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var dir := (to - from).normalized()
	var basis := Basis(Quaternion(Vector3.UP, dir)).scaled(Vector3(1.0, dist, 1.0))
	mi.transform = Transform3D(basis, (from + to) * 0.5)
	var world := parent.get_tree().current_scene
	if world == null:
		world = parent
	world.add_child(mi)
	mi.global_transform = Transform3D(basis, (from + to) * 0.5)
	var tw := mi.create_tween()
	tw.tween_interval(0.035)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.09)
	tw.tween_callback(mi.queue_free)


static func impact(parent: Node3D, pos: Vector3, normal: Vector3, color := Color(1.0, 0.7, 0.3)) -> void:
	var root := Node3D.new()
	parent.get_tree().current_scene.add_child(root)
	root.global_position = pos

	var p := CPUParticles3D.new()
	p.amount = 12
	p.lifetime = 0.45
	p.one_shot = true
	p.explosiveness = 0.95
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.08
	p.direction = normal
	p.spread = 55.0
	p.initial_velocity_min = 2.5
	p.initial_velocity_max = 7.0
	p.gravity = Vector3(0, -12, 0)
	p.scale_amount_min = 0.035
	p.scale_amount_max = 0.09
	p.color = color
	var qm := QuadMesh.new()
	qm.size = Vector2(0.11, 0.11)
	var pm := glow(Color(1, 1, 1), 3.0)
	pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	pm.vertex_color_use_as_albedo = true
	qm.material = pm
	p.mesh = qm
	root.add_child(p)
	p.emitting = true

	flash_light(root, Vector3.ZERO, color, 1.4, 2.6, 0.06)
	var timer := root.get_tree().create_timer(0.7)
	timer.timeout.connect(root.queue_free)


static func blood(parent: Node3D, pos: Vector3, normal: Vector3) -> void:
	var root := Node3D.new()
	parent.get_tree().current_scene.add_child(root)
	root.global_position = pos
	var p := CPUParticles3D.new()
	p.amount = 14
	p.lifetime = 0.5
	p.one_shot = true
	p.explosiveness = 0.9
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.12
	p.direction = normal
	p.spread = 70.0
	p.initial_velocity_min = 1.0
	p.initial_velocity_max = 4.0
	p.gravity = Vector3(0, -14, 0)
	p.scale_amount_min = 0.04
	p.scale_amount_max = 0.09
	p.color = Color(0.42, 0.015, 0.025)
	var qm := QuadMesh.new()
	qm.size = Vector2(0.1, 0.1)
	var pm := transparent(Color(0.42, 0.01, 0.02, 0.9))
	pm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	pm.vertex_color_use_as_albedo = true
	qm.material = pm
	p.mesh = qm
	root.add_child(p)
	p.emitting = true
	var timer := root.get_tree().create_timer(0.8)
	timer.timeout.connect(root.queue_free)


static func blood_pool(parent: Node3D, pos: Vector3) -> void:
	var ground := pos
	ground.y = 0.035
	var pool := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.65
	cm.bottom_radius = 0.65
	cm.height = 0.015
	cm.radial_segments = 16
	pool.mesh = cm
	var m := transparent(Color(0.17, 0.004, 0.01, 0.65))
	pool.material_override = m
	pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.get_tree().current_scene.add_child(pool)
	pool.global_position = ground
	pool.scale = Vector3(1, 1, 0.7)


static func aim_ray(world: Node, from: Vector3, to: Vector3, mask: int, exclude: Array = []) -> Dictionary:
	var space := (world as Node3D).get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(from, to, mask)
	q.collide_with_areas = false
	q.collide_with_bodies = true
	if exclude.size() > 0:
		q.exclude = exclude
	return space.intersect_ray(q)


static func set_layer_recursive(node: Node, layer: int) -> void:
	if node is VisualInstance3D:
		node.layers = layer
	for c in node.get_children():
		set_layer_recursive(c, layer)
