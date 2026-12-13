class_name Rocket
extends Node3D

## Cohete del lanzacohetes: viaja, colisiona y explota.

var direction := Vector3.FORWARD
var speed := 58.0
var life := 6.0
var source: Node = null
var shooter_car: Car = null
var damage := 150.0
var radius := 8.0
var exploded := false
var trail: CPUParticles3D
var light: OmniLight3D


func _ready() -> void:
	add_to_group("projectiles")
	# cuerpo
	var metal := Lib.mat(Color(0.18, 0.19, 0.17), 0.6, 0.45)
	var red := Lib.mat(Color(0.55, 0.04, 0.03), 0.3, 0.5)
	var body := Lib.add_cylinder(self, 0.09, 0.75, Vector3.ZERO, metal, 10)
	body.rotation_degrees.x = 90.0
	var nose := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.1
	cone.height = 0.28
	cone.radial_segments = 10
	nose.mesh = cone
	nose.material_override = red
	nose.rotation_degrees.x = -90.0
	nose.position = Vector3(0, 0, -0.5)
	add_child(nose)
	var tail := Lib.add_cylinder(self, 0.1, 0.3, Vector3(0, 0, 0.5), red, 10)
	tail.rotation_degrees.x = 90.0

	trail = CPUParticles3D.new()
	trail.amount = 32
	trail.lifetime = 0.8
	trail.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	trail.emission_sphere_radius = 0.08
	trail.direction = Vector3(0, 0, 1)
	trail.spread = 12.0
	trail.initial_velocity_min = 0.5
	trail.initial_velocity_max = 1.8
	trail.gravity = Vector3(0, 0.5, 0)
	trail.scale_amount_min = 0.2
	trail.scale_amount_max = 0.55
	trail.color = Color(0.75, 0.75, 0.75, 0.55)
	trail.local_coords = false
	var qm := QuadMesh.new()
	qm.size = Vector2(0.45, 0.45)
	var tm := Lib.transparent(Color(1, 1, 1, 1))
	tm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	tm.vertex_color_use_as_albedo = true
	qm.material = tm
	trail.mesh = qm
	add_child(trail)
	trail.emitting = true

	var fire := CPUParticles3D.new()
	fire.amount = 10
	fire.lifetime = 0.18
	fire.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	fire.emission_sphere_radius = 0.06
	fire.direction = Vector3(0, 0, 1)
	fire.spread = 20.0
	fire.initial_velocity_min = 2.0
	fire.initial_velocity_max = 5.0
	fire.scale_amount_min = 0.15
	fire.scale_amount_max = 0.35
	fire.color = Color(1.0, 0.5, 0.1, 0.9)
	fire.local_coords = false
	var qm2 := QuadMesh.new()
	qm2.size = Vector2(0.32, 0.32)
	var fm := Lib.glow(Color(1.0, 0.45, 0.08), 4.0)
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	fm.vertex_color_use_as_albedo = true
	qm2.material = fm
	fire.mesh = qm2
	add_child(fire)
	fire.emitting = true

	light = OmniLight3D.new()
	light.light_color = Color(1.0, 0.45, 0.1)
	light.light_energy = 3.0
	light.omni_range = 6.0
	add_child(light)


func _physics_process(delta: float) -> void:
	if exploded:
		return
	life -= delta
	if life <= 0.0:
		_explode(global_position)
		return
	var from := global_position
	var to := from + direction * speed * delta
	var q := PhysicsRayQueryParameters3D.create(from, to, Lib.WORLD | Lib.ENEMY | Lib.VEHICLE)
	var exclude: Array[RID] = []
	if source is CollisionObject3D:
		exclude.append((source as CollisionObject3D).get_rid())
	if shooter_car != null and is_instance_valid(shooter_car):
		exclude.append(shooter_car.get_rid())
	q.exclude = exclude
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		_explode(hit["position"])
		return
	global_position = to
	var b := Basis.looking_at(direction, Vector3.UP)
	global_transform.basis = b


func _explode(pos: Vector3) -> void:
	if exploded:
		return
	exploded = true
	var world := get_tree().get_first_node_in_group("world")
	if world != null and world.has_method("spawn_explosion"):
		world.spawn_explosion(pos, radius, damage, source)
	queue_free()
