class_name CityBuilder
extends RefCounted

## Construye Puerto Rojo de forma 100% procedural.

const BLOCK := 38.0
const ROAD := 14.0
const CELL := 52.0
const GRID := 6
const ORIGIN := -156.0
const EXTENT := 156.0

const SHADER_BUILDING := preload("res://shaders/building.gdshader")
const SHADER_GROUND := preload("res://shaders/ground.gdshader")

const NEON_NAMES := ["HOTEL", "BAR", "24H", "MOTEL", "CLUB", "TACOS", "LICORES", "NEON", "PUERTO", "GARAGE", "SUSHI", "MUSICA"]
const NEON_COLORS := [Color(1.0, 0.12, 0.35), Color(0.1, 0.8, 1.0), Color(1.0, 0.55, 0.08), Color(0.55, 1.0, 0.2), Color(0.85, 0.25, 1.0)]


static func block_center(i: int, j: int) -> Vector3:
	return Vector3(ORIGIN + (i + 0.5) * CELL, 0.0, ORIGIN + (j + 0.5) * CELL)


static func build(world: Node3D, rng: RandomNumberGenerator) -> Dictionary:
	var root := Node3D.new()
	root.name = "Ciudad"
	world.add_child(root)

	_build_ground(root)
	var sidewalk_mat := Lib.mat(Color(0.115, 0.12, 0.14), 0.0, 0.88)
	var curb_mat := Lib.mat(Color(0.19, 0.195, 0.21), 0.0, 0.75)
	var roster: Array = []
	var car_spots: Array = []
	var ped_spots: Array = []
	var pickup_spots: Array = []
	var park_blocks: Array = []
	var lieutenants: Array = []

	for i in range(GRID):
		for j in range(GRID):
			var c := block_center(i, j)
			if i == 5 and j == 5:
				continue
			var is_park := rng.randf() < 0.16 and not (i == 2 and j == 3)
			# acera
			Lib.mesh_box(root, Vector3(BLOCK, 0.12, BLOCK), Vector3(c.x, 0.06, c.z), sidewalk_mat, false)
			Lib.mesh_box(root, Vector3(BLOCK + 0.5, 0.16, 0.4), Vector3(c.x, 0.10, c.z - BLOCK * 0.5), curb_mat, false)
			Lib.mesh_box(root, Vector3(BLOCK + 0.5, 0.16, 0.4), Vector3(c.x, 0.10, c.z + BLOCK * 0.5), curb_mat, false)
			Lib.mesh_box(root, Vector3(0.4, 0.16, BLOCK + 0.5), Vector3(c.x - BLOCK * 0.5, 0.10, c.z), curb_mat, false)
			Lib.mesh_box(root, Vector3(0.4, 0.16, BLOCK + 0.5), Vector3(c.x + BLOCK * 0.5, 0.10, c.z), curb_mat, false)

			if is_park:
				_build_park(root, c, rng)
				park_blocks.append(c)
				pickup_spots.append({"pos": c + Vector3(rng.randf_range(-8, 8), 0.22, rng.randf_range(-8, 8)), "type": ["health", "armor", "ammo"][rng.randi_range(0, 2)]})
			else:
				_build_block(root, c, rng, i, j)
				if rng.randf() < 0.4:
					pickup_spots.append({"pos": _sidewalk_spot(c, rng), "type": ["health", "armor", "ammo"][rng.randi_range(0, 2)]})

			# farolas
			if rng.randf() < 0.7:
				var side := rng.randi_range(0, 3)
				var lp := _edge_point(c, side, 19.4)
				_streetlight(root, lp, side, rng.randf() < 0.78)
			if rng.randf() < 0.3:
				var side2 := rng.randi_range(0, 3)
				_streetlight(root, _edge_point(c, side2, 19.4), side2, false)

			# props y peatones
			for n in range(rng.randi_range(1, 2)):
				_prop(root, c, rng)
			for n in range(2):
				ped_spots.append(_sidewalk_spot(c, rng))

			# coches aparcados
			if rng.randf() < 0.34:
				var side3 := rng.randi_range(0, 3)
				var cp := _edge_point(c, side3, 21.6)
				var yaw := 0.0
				if side3 == 0 or side3 == 1:
					cp.z = c.z + (-1.0 if side3 == 0 else 1.0) * 21.6
					cp.x = c.x + rng.randf_range(-9, 9)
					yaw = 0.0 if rng.randf() < 0.5 else PI
				else:
					cp.x = c.x + (-1.0 if side3 == 2 else 1.0) * 21.6
					cp.z = c.z + rng.randf_range(-9, 9)
					yaw = PI * 0.5 if rng.randf() < 0.5 else -PI * 0.5
				cp.y = 0.8
				car_spots.append({"pos": cp, "yaw": yaw, "color": _car_color(rng), "kind": _car_kind(rng)})

	# coches fijos cerca del spawn para que siempre haya accion
	car_spots.append({"pos": Vector3(4.2, 0.8, 9.0), "yaw": 0.0, "color": Color(0.75, 0.03, 0.06), "kind": "sport"})
	car_spots.append({"pos": Vector3(-17.0, 0.8, 4.3), "yaw": -PI * 0.5, "color": Color(0.03, 0.08, 0.16), "kind": "sedan"})
	car_spots.append({"pos": Vector3(-4.2, 0.8, -24.0), "yaw": PI, "color": Color(0.55, 0.57, 0.6), "kind": "muscle"})
	car_spots.append({"pos": Vector3(30.0, 0.8, -4.3), "yaw": PI * 0.5, "color": Color(0.07, 0.3, 0.15), "kind": "sport"})

	# tenientes de la banda en 3 puntos del mapa
	var cells := [[1, 4], [4, 1], [2, 2]]
	for idx in range(3):
		var c: Vector3 = block_center(cells[idx][0], cells[idx][1])
		var side: int = [0, 2, 3][idx]
		var pos := _edge_point(c, side, 17.4)
		pos.y = 0.2
		lieutenants.append({"pos": pos, "cell": Vector2i(cells[idx][0], cells[idx][1])})
		_gang_camp(root, pos, rng)

	# helipuerto / extraccion
	var heli := _helipad(root, block_center(5, 5), rng)

	# skyline lejano
	_skyline(root, rng)

	# lineas de carretera
	_road_markings(root)

	# limites invisibles
	Lib.add_collider(root, Vector3(600, 40, 2), Vector3(0, 20, -230))
	var _b1 := Lib.add_collider(root, Vector3(600, 40, 2), Vector3(0, 20, 230))
	var _b2 := Lib.add_collider(root, Vector3(2, 40, 600), Vector3(-230, 20, 0))
	var _b3 := Lib.add_collider(root, Vector3(2, 40, 600), Vector3(230, 20, 0))

	return {
		"root": root,
		"spawn": Vector3(0.0, 0.2, 15.0),
		"spawn_yaw": 0.0,
		"cars": car_spots,
		"lieutenants": lieutenants,
		"peds": ped_spots,
		"pickups": pickup_spots,
		"extraction": block_center(5, 5) + Vector3(0, 0.2, 0),
		"heli_rotor": heli.get("rotor"),
		"heli": heli,
		"parks": park_blocks,
	}


static func _sidewalk_spot(c: Vector3, rng: RandomNumberGenerator) -> Vector3:
	var side := rng.randi_range(0, 3)
	var along := rng.randf_range(-15.0, 15.0)
	var off := rng.randf_range(16.9, 18.4)
	var p := c
	if side < 2:
		p += Vector3(along, 0.22, -off if side == 0 else off)
	else:
		p += Vector3(-off if side == 2 else off, 0.22, along)
	return p


static func _edge_point(c: Vector3, side: int, dist: float) -> Vector3:
	match side:
		0:
			return c + Vector3(0, 0.12, -dist)
		1:
			return c + Vector3(0, 0.12, dist)
		2:
			return c + Vector3(-dist, 0.12, 0)
		_:
			return c + Vector3(dist, 0.12, 0)


static func _car_color(rng: RandomNumberGenerator) -> Color:
	var palette := [
		Color(0.72, 0.05, 0.08), Color(0.04, 0.09, 0.18), Color(0.55, 0.57, 0.62),
		Color(0.05, 0.28, 0.15), Color(0.85, 0.55, 0.05), Color(0.1, 0.1, 0.12),
		Color(0.45, 0.05, 0.5), Color(0.8, 0.8, 0.82),
	]
	return palette[rng.randi_range(0, palette.size() - 1)]


static func _car_kind(rng: RandomNumberGenerator) -> String:
	var r := rng.randf()
	if r < 0.4:
		return "sport"
	if r < 0.75:
		return "sedan"
	return "muscle"


static func _build_ground(root: Node3D) -> void:
	Lib.add_collider(root, Vector3(700, 1.0, 700), Vector3(0, -0.5, 0))
	var plane := PlaneMesh.new()
	plane.size = Vector2(700, 700)
	var mat := ShaderMaterial.new()
	mat.shader = SHADER_GROUND
	Lib.add_mesh(root, plane, Vector3(0, 0.005, 0), mat, false)
	# suelo base por si el shader falla
	Lib.mesh_box(root, Vector3(700, 0.1, 700), Vector3(0, -0.06, 0), Lib.mat(Color(0.025, 0.027, 0.033), 0.1, 0.75), false)


static func _build_block(root: Node3D, c: Vector3, rng: RandomNumberGenerator, i: int, j: int) -> void:
	var rects: Array = []
	var count := rng.randi_range(1, 3)
	if i == 2 and j == 2:
		count = 2
	for n in range(count):
		var placed := false
		for attempt in range(10):
			var w := rng.randf_range(10.0, 19.0)
			var d := rng.randf_range(10.0, 19.0)
			var x := rng.randf_range(-17.0 + w * 0.5, 17.0 - w * 0.5)
			var z := rng.randf_range(-17.0 + d * 0.5, 17.0 - d * 0.5)
			var rect := Rect2(x - w * 0.5 - 1.6, z - d * 0.5 - 1.6, w + 3.2, d + 3.2)
			var ok := true
			for r in rects:
				if rect.intersects(r):
					ok = false
					break
			if ok:
				rects.append(rect)
				placed = true
				var dist_center := Vector2(c.x, c.z).length() / 165.0
				var base_h := rng.randf_range(9.0, 21.0 + dist_center * 20.0)
				if rng.randf() < 0.12:
					base_h += rng.randf_range(18.0, 36.0)
				var bc := Vector3(c.x + x, 0.12, c.z + z)
				_building(root, bc, w, d, base_h, rng, c)
				break
		if not placed:
			break


static func _building(root: Node3D, center: Vector3, w: float, d: float, h: float, rng: RandomNumberGenerator, block_c: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = Lib.WORLD
	body.collision_mask = 0
	body.position = Vector3(center.x, 0.12 + h * 0.5, center.z)
	root.add_child(body)

	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(w, h, d)
	mi.mesh = bm
	var sm := ShaderMaterial.new()
	sm.shader = SHADER_BUILDING
	var tint := rng.randf_range(0.75, 1.3)
	var base := Color(0.030, 0.035, 0.052) * tint
	sm.set_shader_parameter("base_color", base)
	sm.set_shader_parameter("seed", rng.randf() * 900.0)
	sm.set_shader_parameter("lit_ratio", rng.randf_range(0.22, 0.55))
	sm.set_shader_parameter("window_energy", rng.randf_range(0.9, 1.8))
	sm.set_shader_parameter("window_size", Vector2(rng.randf_range(2.3, 3.4), rng.randf_range(2.9, 3.7)))
	mi.material_override = sm
	body.add_child(mi)

	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(w, h, d)
	cs.shape = shape
	body.add_child(cs)

	var roof_mat := Lib.mat(Color(0.045, 0.05, 0.062), 0.1, 0.9)
	var top := h * 0.5
	Lib.mesh_box(body, Vector3(w + 0.5, 0.4, d + 0.5), Vector3(0, top + 0.15, 0), roof_mat)
	# parapeto
	Lib.mesh_box(body, Vector3(w + 0.5, 0.55, 0.35), Vector3(0, top + 0.35, -d * 0.5), roof_mat)
	Lib.mesh_box(body, Vector3(w + 0.5, 0.55, 0.35), Vector3(0, top + 0.35, d * 0.5), roof_mat)
	Lib.mesh_box(body, Vector3(0.35, 0.55, d + 0.5), Vector3(-w * 0.5, top + 0.35, 0), roof_mat)
	Lib.mesh_box(body, Vector3(0.35, 0.55, d + 0.5), Vector3(w * 0.5, top + 0.35, 0), roof_mat)

	# equipos de azotea
	var ac_mat := Lib.mat(Color(0.12, 0.13, 0.15), 0.35, 0.6)
	for n in range(rng.randi_range(0, 3)):
		var ax := rng.randf_range(-w * 0.3, w * 0.3)
		var az := rng.randf_range(-d * 0.3, d * 0.3)
		Lib.mesh_box(body, Vector3(rng.randf_range(1.0, 2.2), rng.randf_range(0.5, 1.2), rng.randf_range(1.0, 1.8)), Vector3(ax, top + 0.7, az), ac_mat)
	if h > 30.0 and rng.randf() < 0.6:
		var ant := Lib.add_cylinder(body, 0.055, rng.randf_range(3.0, 7.0), Vector3(rng.randf_range(-2, 2), top + 3.5, rng.randf_range(-2, 2)), ac_mat, 6)
		var ant_h: float = (ant.mesh as CylinderMesh).height
		Lib.add_sphere(body, 0.12, ant.position + Vector3(0, ant_h * 0.5 + 0.1, 0), Lib.glow(Color(1, 0.05, 0.05), 5.0), 6)

	# lado que da a la calle
	var dx := center.x - block_c.x
	var dz := center.z - block_c.z
	var side := 0
	if abs(dx) > abs(dz):
		side = 3 if dx > 0 else 2
	else:
		side = 1 if dz > 0 else 0

	_neon_sign(body, w, d, h, side, rng)
	if rng.randf() < 0.7:
		_awning(body, w, d, side, rng)


static func _neon_sign(body: StaticBody3D, w: float, d: float, h: float, side: int, rng: RandomNumberGenerator) -> void:
	var sign_root := Node3D.new()
	body.add_child(sign_root)
	var off := 0.0
	var y := rng.randf_range(3.6, min(h - 1.5, 9.0))
	var vertical := rng.randf() < 0.28 and h > 14.0
	match side:
		0:
			off = d * 0.5 + 0.12
			sign_root.position = Vector3(rng.randf_range(-w * 0.2, w * 0.2), y, -off)
			sign_root.rotation.y = PI
		1:
			off = d * 0.5 + 0.12
			sign_root.position = Vector3(rng.randf_range(-w * 0.2, w * 0.2), y, off)
		2:
			off = w * 0.5 + 0.12
			sign_root.position = Vector3(-off, y, rng.randf_range(-d * 0.2, d * 0.2))
			sign_root.rotation.y = -PI * 0.5
		_:
			off = w * 0.5 + 0.12
			sign_root.position = Vector3(off, y, rng.randf_range(-d * 0.2, d * 0.2))
			sign_root.rotation.y = PI * 0.5

	var name: String = NEON_NAMES[rng.randi_range(0, NEON_NAMES.size() - 1)]
	var col: Color = NEON_COLORS[rng.randi_range(0, NEON_COLORS.size() - 1)]
	var text := name
	var fsize := 64
	var panel_w := 4.8
	var panel_h := 1.35
	if vertical:
		var out := ""
		for k in range(name.length()):
			out += name[k] + "\n"
		text = out.strip_edges()
		fsize = 44
		panel_w = 1.25
		panel_h = min(8.0, 0.62 * name.length() + 0.8)
		sign_root.position.y = rng.randf_range(4.0, max(4.1, h - panel_h * 0.5 - 1.0))
	Lib.mesh_box(sign_root, Vector3(panel_w, panel_h, 0.16), Vector3(0, 0, -0.08), Lib.mat(Color(0.015, 0.015, 0.02), 0.3, 0.5))
	Lib.mesh_box(sign_root, Vector3(panel_w + 0.1, panel_h + 0.1, 0.05), Vector3(0, 0, -0.15), Lib.glow(col, 1.2), false)
	var label := Label3D.new()
	label.text = text
	label.font = Lib.FONT_BOLD
	label.font_size = fsize
	label.pixel_size = 0.0105
	label.modulate = Color(col.r * 1.3, col.g * 1.3, col.b * 1.3, 1.0)
	label.outline_size = 10
	label.outline_modulate = Color(0.02, 0.01, 0.03, 1.0)
	label.shaded = false
	label.double_sided = false
	label.position = Vector3(0, 0, 0.02)
	sign_root.add_child(label)
	# luz de neon (solo algunas para mantener el rendimiento)
	var mobile := OS.has_feature("mobile") or OS.has_feature("android")
	if (not mobile) and rng.randf() < 0.18:
		var l := OmniLight3D.new()
		l.light_color = col
		l.light_energy = 1.2
		l.omni_range = 7.5
		l.omni_attenuation = 1.4
		l.position = Vector3(0, 0, 0.7)
		sign_root.add_child(l)


static func _awning(body: StaticBody3D, w: float, d: float, side: int, rng: RandomNumberGenerator) -> void:
	var col: Color = NEON_COLORS[rng.randi_range(0, NEON_COLORS.size() - 1)]
	var root := Node3D.new()
	body.add_child(root)
	var length := rng.randf_range(w * 0.45, w * 0.8)
	match side:
		0:
			root.position = Vector3(0, 3.1, -d * 0.5 - 0.55)
		1:
			root.position = Vector3(0, 3.1, d * 0.5 + 0.55)
		2:
			root.position = Vector3(-w * 0.5 - 0.55, 3.1, 0)
			root.rotation.y = PI * 0.5
			length = rng.randf_range(d * 0.45, d * 0.8)
		_:
			root.position = Vector3(w * 0.5 + 0.55, 3.1, 0)
			root.rotation.y = PI * 0.5
			length = rng.randf_range(d * 0.45, d * 0.8)
	Lib.mesh_box(root, Vector3(length, 0.2, 1.1), Vector3.ZERO, Lib.mat(Color(0.05, 0.05, 0.06), 0.2, 0.7))
	Lib.mesh_box(root, Vector3(length, 0.06, 0.12), Vector3(0, 0.13, -0.45), Lib.glow(col, 3.0), false)


static func _streetlight(root: Node3D, pos: Vector3, side: int, with_light: bool) -> void:
	var mobile := OS.has_feature("mobile") or OS.has_feature("android")
	if mobile:
		with_light = false
		# luces más simples en móvil (menos nodos)
		# 1 de cada 2
		if int(abs(pos.x + pos.z)) % 2 == 0:
			return
	var pole_mat := Lib.mat(Color(0.09, 0.095, 0.11), 0.6, 0.45)
	var g := Node3D.new()
	g.position = pos
	root.add_child(g)
	Lib.add_cylinder(g, 0.075, 5.4, Vector3(0, 2.7, 0), pole_mat, 8)
	var arm_dir := Vector3.ZERO
	match side:
		0:
			arm_dir = Vector3(0, 0, -1)
		1:
			arm_dir = Vector3(0, 0, 1)
		2:
			arm_dir = Vector3(-1, 0, 0)
		_:
			arm_dir = Vector3(1, 0, 0)
	var arm := Lib.mesh_box(g, Vector3(0.09, 0.09, 1.7), arm_dir * 0.8 + Vector3(0, 5.3, 0), pole_mat)
	arm.look_at(g.global_position + arm_dir, Vector3.UP, true)
	# el look_at anterior mantiene el brazo horizontal hacia la calle
	var lamp_pos := Vector3(arm_dir.x * 1.6, 5.22, arm_dir.z * 1.6)
	var lamp_mat := Lib.glow(Color(1.0, 0.64, 0.28), 4.0)
	Lib.mesh_box(g, Vector3(0.55, 0.16, 0.36), lamp_pos, lamp_mat, false)
	if with_light:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.63, 0.3)
		l.light_energy = 4.6
		l.omni_range = 20.0
		l.omni_attenuation = 1.35
		l.position = lamp_pos + Vector3(0, -0.2, 0)
		g.add_child(l)


static func _prop(root: Node3D, c: Vector3, rng: RandomNumberGenerator) -> void:
	var side := rng.randi_range(0, 3)
	var pos := _edge_point(c, side, 20.3)
	pos.y = 0.2
	var kind := rng.randi_range(0, 5)
	if kind <= 1:
		# contenedor de basura
		var bin := Node3D.new()
		root.add_child(bin)
		bin.position = pos
		var m := Lib.mat(Color(0.05, 0.18, 0.09), 0.3, 0.6)
		Lib.mesh_box(bin, Vector3(0.75, 1.15, 0.7), Vector3(0, 0.58, 0), m)
		Lib.mesh_box(bin, Vector3(0.82, 0.08, 0.78), Vector3(0, 1.18, 0), m)
	elif kind == 2:
		var hyd := Node3D.new()
		root.add_child(hyd)
		hyd.position = pos
		Lib.add_cylinder(hyd, 0.17, 0.7, Vector3(0, 0.35, 0), Lib.mat(Color(0.6, 0.04, 0.03), 0.2, 0.5), 8)
		Lib.add_sphere(hyd, 0.19, Vector3(0, 0.72, 0), Lib.mat(Color(0.65, 0.05, 0.03), 0.2, 0.5), 8)
	elif kind == 3:
		var bench := Node3D.new()
		root.add_child(bench)
		bench.position = pos
		bench.rotation.y = rng.randf_range(0, PI)
		var wood := Lib.mat(Color(0.17, 0.09, 0.04), 0.0, 0.75)
		Lib.mesh_box(bench, Vector3(2.0, 0.12, 0.55), Vector3(0, 0.5, 0), wood)
		Lib.mesh_box(bench, Vector3(2.0, 0.55, 0.1), Vector3(0, 0.78, -0.25), wood)
		Lib.mesh_box(bench, Vector3(0.1, 0.5, 0.5), Vector3(-0.85, 0.25, 0), Lib.mat(Color(0.05, 0.05, 0.06), 0.4, 0.5))
		Lib.mesh_box(bench, Vector3(0.1, 0.5, 0.5), Vector3(0.85, 0.25, 0), Lib.mat(Color(0.05, 0.05, 0.06), 0.4, 0.5))
	elif kind == 4:
		var dump := Node3D.new()
		root.add_child(dump)
		dump.position = pos
		dump.rotation.y = rng.randf_range(0, PI)
		Lib.mesh_box(dump, Vector3(2.2, 1.2, 1.2), Vector3(0, 0.62, 0), Lib.mat(Color(0.08, 0.14, 0.09), 0.2, 0.6))
		Lib.mesh_box(dump, Vector3(2.25, 0.12, 1.25), Vector3(0, 1.26, 0), Lib.mat(Color(0.04, 0.05, 0.05), 0.3, 0.5))
	else:
		# bolardos
		for k in range(3):
			Lib.add_cylinder(root, 0.1, 0.8, pos + Vector3(k * 0.7 - 0.7, 0.4, 0), Lib.mat(Color(0.35, 0.35, 0.38), 0.6, 0.4), 8)


static func _build_park(root: Node3D, c: Vector3, rng: RandomNumberGenerator) -> void:
	var grass := Lib.mat(Color(0.025, 0.075, 0.042), 0.0, 0.95)
	Lib.mesh_box(root, Vector3(BLOCK - 2.0, 0.16, BLOCK - 2.0), Vector3(c.x, 0.14, c.z), grass, false)
	var path := Lib.mat(Color(0.10, 0.095, 0.09), 0.0, 0.8)
	Lib.mesh_box(root, Vector3(BLOCK - 4.0, 0.035, 3.2), Vector3(c.x, 0.235, c.z), path, false)
	Lib.mesh_box(root, Vector3(3.2, 0.035, BLOCK - 4.0), Vector3(c.x, 0.235, c.z), path, false)
	for n in range(rng.randi_range(5, 8)):
		var p := c + Vector3(rng.randf_range(-14, 14), 0.2, rng.randf_range(-14, 14))
		if abs(p.x - c.x) < 3.0 or abs(p.z - c.z) < 3.0:
			continue
		var trunk := Lib.mat(Color(0.09, 0.055, 0.03), 0.0, 0.9)
		Lib.add_cylinder(root, 0.22, 3.2, p + Vector3(0, 1.6, 0), trunk, 7)
		var leaf := Lib.mat(Color(0.035, 0.13, 0.055), 0.0, 0.9)
		Lib.add_sphere(root, rng.randf_range(1.7, 2.6), p + Vector3(0, 4.1, 0), leaf, 8)
		Lib.add_sphere(root, rng.randf_range(1.2, 1.8), p + Vector3(rng.randf_range(-0.8, 0.8), 4.9, rng.randf_range(-0.8, 0.8)), leaf, 8)
	# farola de parque
	for n in range(2):
		var lp := c + Vector3(-10 + n * 20, 0.2, 10)
		Lib.add_cylinder(root, 0.06, 3.4, lp + Vector3(0, 1.7, 0), Lib.mat(Color(0.08, 0.08, 0.09), 0.5, 0.5), 6)
		Lib.add_sphere(root, 0.22, lp + Vector3(0, 3.45, 0), Lib.glow(Color(1.0, 0.7, 0.35), 3.0), 8)
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.7, 0.4)
		l.light_energy = 2.0
		l.omni_range = 10.0
		l.position = lp + Vector3(0, 3.4, 0)
		root.add_child(l)


static func _gang_camp(root: Node3D, pos: Vector3, rng: RandomNumberGenerator) -> void:
	var crate_mat := Lib.mat(Color(0.16, 0.085, 0.035), 0.0, 0.8)
	for n in range(3):
		var p := pos + Vector3(rng.randf_range(-2.2, 2.2), 0, rng.randf_range(-2.2, 2.2))
		var s := rng.randf_range(0.6, 1.0)
		Lib.mesh_box(root, Vector3(s, s, s), p + Vector3(0, s * 0.5 + 0.1, 0), crate_mat)
		# colision para las cajas
		Lib.add_collider(root, Vector3(s, s, s), p + Vector3(0, s * 0.5 + 0.1, 0))
	# barril con fuego
	var bp := pos + Vector3(2.6, 0, 1.2)
	Lib.add_cylinder(root, 0.42, 1.05, bp + Vector3(0, 0.6, 0), Lib.mat(Color(0.16, 0.07, 0.03), 0.5, 0.6), 10)
	var fire := Lib.add_sphere(root, 0.28, bp + Vector3(0, 1.25, 0), Lib.glow(Color(1.0, 0.35, 0.05), 5.0), 7)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.35, 0.08)
	l.light_energy = 2.8
	l.omni_range = 7.0
	l.position = bp + Vector3(0, 1.4, 0)
	root.add_child(l)


static func _helipad(root: Node3D, c: Vector3, rng: RandomNumberGenerator) -> Dictionary:
	var asphalt := Lib.mat(Color(0.045, 0.048, 0.055), 0.15, 0.65)
	Lib.mesh_box(root, Vector3(BLOCK + 0.5, 0.16, BLOCK + 0.5), Vector3(c.x, 0.09, c.z), asphalt, false)
	var ring := TorusMesh.new()
	ring.inner_radius = 8.2
	ring.outer_radius = 8.7
	ring.rings = 32
	ring.ring_segments = 8
	Lib.add_mesh(root, ring, Vector3(c.x, 0.20, c.z), Lib.glow(Color(0.9, 0.85, 0.2), 2.2), false)
	for lx in [-3.5, 0.0, 3.5]:
		Lib.mesh_box(root, Vector3(1.1, 0.02, 4.6), Vector3(c.x + lx, 0.205, c.z), Lib.glow(Color(0.95, 0.9, 0.55), 1.5), false)
	Lib.mesh_box(root, Vector3(9.0, 0.02, 1.1), Vector3(c.x, 0.206, c.z), Lib.glow(Color(0.95, 0.9, 0.55), 1.5), false)
	# luces de pista
	for corner in [Vector3(-12, 0, -12), Vector3(12, 0, -12), Vector3(-12, 0, 12), Vector3(12, 0, 12)]:
		Lib.add_sphere(root, 0.16, c + corner + Vector3(0, 0.3, 0), Lib.glow(Color(0.25, 1.0, 0.55), 4.0), 6)

	# helicoptero
	var heli := Node3D.new()
	heli.position = c + Vector3(-3.0, 0.5, 2.5)
	heli.rotation.y = 0.5
	root.add_child(heli)
	var body_mat := Lib.mat(Color(0.04, 0.06, 0.09), 0.7, 0.3)
	var glass := Lib.mat(Color(0.02, 0.05, 0.08), 0.9, 0.1)
	Lib.mesh_box(heli, Vector3(2.0, 1.35, 4.0), Vector3(0, 1.0, 0), body_mat)
	Lib.mesh_box(heli, Vector3(1.7, 1.0, 1.4), Vector3(0, 1.15, -1.9), glass)
	Lib.mesh_box(heli, Vector3(0.45, 0.42, 5.0), Vector3(0, 1.35, 4.2), body_mat)
	var tail := Lib.mesh_box(heli, Vector3(0.12, 1.7, 0.55), Vector3(0, 1.9, 6.5), body_mat)
	var rotor := Node3D.new()
	rotor.position = Vector3(0, 2.25, 0)
	heli.add_child(rotor)
	Lib.add_cylinder(rotor, 0.16, 0.3, Vector3.ZERO, Lib.mat(Color(0.08, 0.08, 0.09), 0.8, 0.3), 8)
	for n in range(4):
		var blade := Lib.mesh_box(rotor, Vector3(9.0, 0.06, 0.32), Vector3.ZERO, Lib.mat(Color(0.03, 0.03, 0.035), 0.5, 0.4), false)
		blade.rotation.y = n * PI * 0.5
	var trotor := Node3D.new()
	trotor.position = Vector3(0.3, 1.9, 6.6)
	heli.add_child(trotor)
	for n in range(2):
		var tb := Lib.mesh_box(trotor, Vector3(0.06, 1.6, 0.18), Vector3.ZERO, Lib.mat(Color(0.05, 0.05, 0.06), 0.5, 0.4), false)
		tb.rotation.z = n * PI * 0.5
	# patines
	for sx in [-0.9, 0.9]:
		Lib.mesh_box(heli, Vector3(0.14, 0.14, 3.4), Vector3(sx, 0.12, 0), Lib.mat(Color(0.2, 0.2, 0.22), 0.7, 0.3))
		Lib.mesh_box(heli, Vector3(0.12, 0.5, 0.12), Vector3(sx, 0.4, -1.0), body_mat)
		Lib.mesh_box(heli, Vector3(0.12, 0.5, 0.12), Vector3(sx, 0.4, 1.0), body_mat)
	# marcador de extraccion (oculto hasta completar misiones)
	var beacon := Node3D.new()
	beacon.position = c + Vector3(0, 0.3, 0)
	root.add_child(beacon)
	var beam := Lib.add_cylinder(beacon, 0.35, 55.0, Vector3(0, 27.5, 0), Lib.transparent(Color(0.2, 1.0, 0.5, 0.10)), 8)
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var marker := Node3D.new()
	marker.position = c + Vector3(0, 7.0, 0)
	root.add_child(marker)
	var diamond := Lib.mesh_box(marker, Vector3(1.2, 1.2, 0.25), Vector3.ZERO, Lib.glow(Color(0.25, 1.0, 0.5), 4.0), false)
	diamond.rotation_degrees = Vector3(0, 0, 45)
	beacon.visible = false
	marker.visible = false
	return {"rotor": rotor, "tail": trotor, "beacon": beacon, "marker": marker, "pos": c}


static func _skyline(root: Node3D, rng: RandomNumberGenerator) -> void:
	var m := Lib.mat(Color(0.018, 0.022, 0.035), 0.0, 1.0)
	for n in range(85):
		var ang := rng.randf_range(0, TAU)
		var rad := rng.randf_range(225, 340)
		var p := Vector3(cos(ang) * rad, 0, sin(ang) * rad)
		var w := rng.randf_range(10, 28)
		var d := rng.randf_range(10, 28)
		var h := rng.randf_range(20, 90)
		Lib.mesh_box(root, Vector3(w, h, d), p + Vector3(0, h * 0.5, 0), m, false)


static func _road_markings(root: Node3D) -> void:
	var dash_mesh := BoxMesh.new()
	dash_mesh.size = Vector3(2.6, 0.02, 0.15)
	var lane_mesh := BoxMesh.new()
	lane_mesh.size = Vector3(3.2, 0.015, 0.07)
	var center_tf: Array = []
	var lane_tf: Array = []
	var vertical := Basis(Vector3.UP, PI * 0.5)
	var lo := -EXTENT
	var hi := EXTENT
	for k in range(GRID + 1):
		var line := ORIGIN + k * CELL
		var z := lo
		while z <= hi:
			if not _near_cross(z):
				center_tf.append(Transform3D(vertical, Vector3(line, 0.032, z)))
				for off in [-5.4, 5.4]:
					lane_tf.append(Transform3D(vertical, Vector3(line + off, 0.028, z)))
			z += 6.5
		var x := lo
		while x <= hi:
			if not _near_cross(x):
				center_tf.append(Transform3D(Basis(), Vector3(x, 0.032, line)))
				for off in [-5.4, 5.4]:
					lane_tf.append(Transform3D(Basis(), Vector3(x, 0.028, line + off)))
			x += 6.5

	_add_multimesh(root, dash_mesh, center_tf, Lib.glow(Color(0.95, 0.74, 0.22), 1.15))
	_add_multimesh(root, lane_mesh, lane_tf, Lib.glow(Color(0.62, 0.66, 0.72), 0.42))


static func _near_cross(v: float) -> bool:
	var nearest: float = round((v - ORIGIN) / CELL) * CELL + ORIGIN
	return absf(v - nearest) < 8.5


static func _add_multimesh(root: Node3D, mesh: Mesh, transforms: Array, mat: Material) -> void:
	if transforms.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	for i in range(transforms.size()):
		mm.set_instance_transform(i, transforms[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mmi)
