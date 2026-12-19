class_name Pickup
extends Area3D

## Recogible de salud, chaleco o municion.

var type := "health"
var respawn_time := 24.0
var active := true
var spin_node: Node3D
var light: OmniLight3D
var time := 0.0
var base_y := 0.0


func _ready() -> void:
	add_to_group("pickups")
	collision_layer = Lib.PICKUP
	collision_mask = Lib.PLAYER
	monitoring = true
	monitorable = true
	var sphere := SphereShape3D.new()
	sphere.radius = 1.15
	var cs := CollisionShape3D.new()
	cs.shape = sphere
	cs.position = Vector3(0, 0.9, 0)
	add_child(cs)
	body_entered.connect(_on_body_entered)
	base_y = position.y

	spin_node = Node3D.new()
	spin_node.position = Vector3(0, 0.85, 0)
	add_child(spin_node)
	var col := Color(0.2, 1.0, 0.35)
	var label := "SALUD"
	if type == "armor":
		col = Color(0.2, 0.6, 1.0)
		label = "CHALECO"
	elif type == "ammo":
		col = Color(1.0, 0.75, 0.15)
		label = "MUNICIÓN"
	elif type == "rocket":
		col = Color(1.0, 0.45, 0.1)
		label = "LANZACOHETES"
	elif type == "pistol":
		col = Color(0.9, 0.9, 0.95)
		label = "PISTOLA"
	elif type == "smg":
		col = Color(0.4, 1.0, 0.8)
		label = "SUBFUSIL"
	elif type == "shotgun":
		col = Color(1.0, 0.7, 0.2)
		label = "ESCOPETA"

	var glow_mat := Lib.glow(col, 4.0)
	var dark := Lib.mat(Color(0.03, 0.03, 0.04), 0.4, 0.5)
	if type == "health":
		Lib.mesh_box(spin_node, Vector3(0.62, 0.2, 0.2), Vector3.ZERO, glow_mat, false)
		Lib.mesh_box(spin_node, Vector3(0.2, 0.62, 0.2), Vector3.ZERO, glow_mat, false)
		Lib.mesh_box(spin_node, Vector3(0.32, 0.32, 0.16), Vector3(0, 0, -0.12), dark, false)
	elif type == "armor":
		var shield := Lib.mesh_box(spin_node, Vector3(0.5, 0.58, 0.14), Vector3.ZERO, glow_mat, false)
		shield.rotation_degrees.z = 45.0
		var inner := Lib.mesh_box(spin_node, Vector3(0.24, 0.3, 0.15), Vector3.ZERO, dark, false)
		inner.rotation_degrees.z = 45.0
	elif type == "rocket":
		Lib.mesh_box(spin_node, Vector3(0.18, 0.18, 0.75), Vector3.ZERO, glow_mat, false)
		Lib.mesh_box(spin_node, Vector3(0.28, 0.28, 0.14), Vector3(0, 0, -0.38), Lib.mat(Color(0.2,0.2,0.22),0.4,0.5), false)
		for k in range(4):
			var fin := Lib.mesh_box(spin_node, Vector3(0.02, 0.18, 0.12), Vector3(0, 0.12 if k%2==0 else -0.12, 0.25), glow_mat, false)
			if k >= 2:
				fin.rotation_degrees.z = 90
	elif type in ["pistol", "smg", "shotgun"]:
		# silueta simple de arma
		Lib.mesh_box(spin_node, Vector3(0.12, 0.18, 0.55), Vector3(0, -0.05, 0.05), dark, false)
		Lib.mesh_box(spin_node, Vector3(0.1, 0.12, 0.62), Vector3(0, 0.08, -0.05), glow_mat, false)
		if type == "smg":
			Lib.mesh_box(spin_node, Vector3(0.08, 0.24, 0.18), Vector3(0, -0.12, -0.1), dark, false)
		if type == "shotgun":
			Lib.mesh_box(spin_node, Vector3(0.14, 0.1, 0.72), Vector3(0, 0.1, -0.08), glow_mat, false)
	else:
		Lib.mesh_box(spin_node, Vector3(0.55, 0.32, 0.28), Vector3.ZERO, glow_mat, false)
		Lib.mesh_box(spin_node, Vector3(0.4, 0.1, 0.3), Vector3(0, 0.2, 0), dark, false)
		for k in range(3):
			Lib.mesh_box(spin_node, Vector3(0.07, 0.22, 0.07), Vector3(-0.16 + k * 0.16, 0.33, 0), Lib.mat(Color(0.7, 0.55, 0.2), 0.8, 0.3), false)

	light = OmniLight3D.new()
	light.light_color = col
	light.light_energy = 2.0
	light.omni_range = 4.0
	light.position = Vector3(0, 0.9, 0)
	add_child(light)

	var text := Label3D.new()
	text.text = label
	text.font = Lib.FONT_BOLD
	text.font_size = 28
	text.pixel_size = 0.006
	text.modulate = col
	text.outline_size = 6
	text.outline_modulate = Color(0, 0, 0, 0.9)
	text.shaded = false
	text.position = Vector3(0, 1.55, 0)
	add_child(text)


func _process(delta: float) -> void:
	time += delta
	if spin_node != null:
		spin_node.rotation.y += delta * 2.2
		spin_node.position.y = 0.85 + sin(time * 2.5) * 0.12
	if light != null:
		light.light_energy = 1.6 + sin(time * 4.0) * 0.4


func _on_body_entered(body: Node) -> void:
	if not active:
		return
	if not body is Player:
		return
	var p := body as Player
	if p.dead:
		return
	match type:
		"health":
			p.heal(45.0)
		"armor":
			p.add_armor(55.0)
		"ammo":
			p.add_ammo(35)
		"rocket":
			p.reserve_ammo[3] += 3
			if p.mag_ammo[3] <= 0:
				p.mag_ammo[3] = 1
				p.reserve_ammo[3] = max(0, p.reserve_ammo[3]-1)
			p.switch_weapon(3)
		"pistol":
			p.reserve_ammo[0] += 24
			p.switch_weapon(0)
		"smg":
			p.reserve_ammo[1] += 60
			p.switch_weapon(1)
		"shotgun":
			p.reserve_ammo[2] += 16
			p.switch_weapon(2)
	active = false
	visible = false
	set_deferred("monitoring", false)
	Lib.flash_light(self, Vector3(0, 1.0, 0), Color(0.4, 1.0, 0.5), 2.0, 5.0, 0.15)
	var timer := get_tree().create_timer(respawn_time)
	timer.timeout.connect(_respawn)


func _respawn() -> void:
	active = true
	visible = true
	monitoring = true
	time = 0.0
