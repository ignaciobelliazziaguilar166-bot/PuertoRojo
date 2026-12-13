class_name Minimap
extends Control

## Minimapa dibujado a mano: calles, bloques, objetivos y blips.

const ORIGIN := -156.0
const CELL := 52.0
const BLOCK := 38.0
const GRID := 6
const WORLD_HALF := 198.0

var world: Node = null
var player: Player = null
var view_range := 122.0
var redraw_accum := 0.0
var blink := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	set_process(true)


func _process(delta: float) -> void:
	blink += delta
	redraw_accum += delta
	if redraw_accum >= 0.033:
		redraw_accum = 0.0
		queue_redraw()


func _draw() -> void:
	var s := size
	var c := s * 0.5
	var radius := minf(s.x, s.y) * 0.5
	draw_rect(Rect2(Vector2.ZERO, s), Color(0.012, 0.018, 0.028, 0.92))
	if player == null or not is_instance_valid(player):
		return

	var focus := player.global_position
	if player.driving != null:
		focus = player.driving.global_position
	var scale_px := radius / view_range

	# agua / borde exterior
	draw_rect(Rect2(Vector2.ZERO, s), Color(0.016, 0.035, 0.055, 0.55))
	var city_rect := Rect2(_to_map(Vector2(-WORLD_HALF, -WORLD_HALF), focus, c, scale_px), Vector2(1, 1))
	var city_a := _to_map(Vector2(-WORLD_HALF, -WORLD_HALF), focus, c, scale_px)
	var city_b := _to_map(Vector2(WORLD_HALF, WORLD_HALF), focus, c, scale_px)
	draw_rect(Rect2(city_a, city_b - city_a), Color(0.035, 0.04, 0.05, 0.9))

	# calles: relleno asfalto y luego manzanas
	var city_min := ORIGIN - 26.0
	var city_max := ORIGIN + GRID * CELL + 26.0
	var road_rect := Rect2(_to_map(Vector2(city_min, city_min), focus, c, scale_px), (Vector2(city_max, city_max) - Vector2(city_min, city_min)) * scale_px)
	draw_rect(road_rect, Color(0.085, 0.09, 0.105, 1.0))

	var parks: Array = []
	if world != null and "parks" in world:
		parks = world.parks

	for i in range(GRID):
		for j in range(GRID):
			var bc := Vector2(ORIGIN + (i + 0.5) * CELL, ORIGIN + (j + 0.5) * CELL)
			var half := BLOCK * 0.5
			var a := _to_map(bc - Vector2(half, half), focus, c, scale_px)
			var b := _to_map(bc + Vector2(half, half), focus, c, scale_px)
			var r := Rect2(a, b - a)
			var is_park := false
			for p in parks:
				if Vector2(p.x, p.z).distance_to(bc) < 1.0:
					is_park = true
					break
			var col := Color(0.055, 0.13, 0.075, 1.0) if is_park else Color(0.045, 0.05, 0.062, 1.0)
			draw_rect(r, col)
			var edge := Color(0.16, 0.18, 0.22, 0.55)
			draw_rect(r, edge, false, 1.0)
			if is_park:
				draw_circle(_to_map(bc, focus, c, scale_px), 2.0, Color(0.16, 0.4, 0.2, 0.7))

	# helipuerto
	var pad := Vector2(ORIGIN + 5.5 * CELL, ORIGIN + 5.5 * CELL)
	var pad_pos := _to_map(pad, focus, c, scale_px)
	var extraction := false
	if world != null and "extraction_active" in world:
		extraction = world.extraction_active
	var pad_col := Color(0.2, 1.0, 0.5, 0.9) if extraction else Color(0.3, 0.6, 0.35, 0.45)
	draw_circle(pad_pos, 11.0 * scale_px * 1.6, Color(pad_col.r, pad_col.g, pad_col.b, 0.10))
	draw_arc(pad_pos, 10.5 * scale_px * 1.6, 0, TAU, 28, pad_col, 1.6, true)
	if extraction:
		_draw_letter(pad_pos, "H", pad_col)

	# coches
	for v in get_tree().get_nodes_in_group("vehicles"):
		var vp := _to_map(Vector2(v.global_position.x, v.global_position.z), focus, c, scale_px)
		if _inside(vp, c, radius):
			var is_police: bool = v.get_meta("police", false)
			draw_circle(vp, 2.2, Color(0.35, 0.62, 1.0, 0.9) if is_police else Color(0.78, 0.82, 0.88, 0.55))

	# enemigos
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.dead:
			continue
		var ep := _to_map(Vector2(e.global_position.x, e.global_position.z), focus, c, scale_px)
		if not _inside(ep, c, radius):
			continue
		if e.is_lieutenant:
			var gold := Color(1.0, 0.72, 0.15, 1.0)
			_draw_diamond(ep, 5.0 + sin(blink * 3.0) * 0.8, gold)
		elif e.is_cop:
			draw_circle(ep, 3.0, Color(0.25, 0.55, 1.0, 1.0))
		else:
			draw_circle(ep, 2.4, Color(1.0, 0.24, 0.22, 1.0))

	# recogibles (solo cercanos)
	for p in get_tree().get_nodes_in_group("pickups"):
		if not p.visible:
			continue
		var pp := Vector2(p.global_position.x, p.global_position.z)
		if pp.distance_to(Vector2(focus.x, focus.z)) > view_range * 0.8:
			continue
		var mp := _to_map(pp, focus, c, scale_px)
		var col := Color(0.3, 1.0, 0.4, 0.8)
		if p.type == "armor":
			col = Color(0.3, 0.65, 1.0, 0.8)
		elif p.type == "ammo":
			col = Color(1.0, 0.78, 0.2, 0.8)
		draw_rect(Rect2(mp - Vector2(1.6, 1.6), Vector2(3.2, 3.2)), col)

	# objetivo de mision
	var target := Vector3.ZERO
	var has_target := false
	if world != null and "mission_target" in world:
		target = world.mission_target
		has_target = target != Vector3.ZERO
	if has_target:
		var tp := _to_map(Vector2(target.x, target.z), focus, c, scale_px)
		var tcol := Color(1.0, 0.72, 0.15) if not extraction else Color(0.25, 1.0, 0.5)
		if _inside(tp, c, radius - 14.0):
			var pulse := 4.5 + sin(blink * 4.0) * 1.4
			draw_circle(tp, pulse + 4.0, Color(tcol.r, tcol.g, tcol.b, 0.18))
			_draw_diamond(tp, pulse, tcol)
		else:
			var dir := (tp - c).normalized()
			var arrow := c + dir * (radius - 16.0)
			var perp := Vector2(-dir.y, dir.x)
			var pts := PackedVector2Array([
				arrow + dir * 8.0,
				arrow - dir * 4.0 + perp * 6.0,
				arrow - dir * 4.0 - perp * 6.0,
			])
			draw_colored_polygon(pts, tcol)
			draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[0]]), Color(tcol.r, tcol.g, tcol.b, 0.9), 1.0, true)

	# jugador
	var heading := 0.0
	if player.driving != null and is_instance_valid(player.driving):
		heading = player.driving.rotation.y
	elif player.visual != null:
		heading = player.visual.rotation.y
	else:
		heading = player.camera_yaw
	# en el mapa +x derecha, +z abajo; el frente del modelo es -Z
	var fwd := Vector2(-sin(heading), -cos(heading))
	var right := Vector2(-fwd.y, fwd.x)
	var tip := c + fwd * 9.0
	var left := c - fwd * 5.0 - right * 5.5
	var rightp := c - fwd * 5.0 + right * 5.5
	var tri := PackedVector2Array([tip, left, rightp])
	draw_colored_polygon(tri, Color(0.35, 0.95, 1.0, 1.0))
	draw_polyline(PackedVector2Array([tip, left, rightp, tip]), Color(0.75, 1.0, 1.0, 1.0), 1.4, true)

	# marco
	draw_arc(c, radius - 2.0, 0, TAU, 64, Color(0.3, 0.75, 0.9, 0.5), 1.5, true)
	draw_rect(Rect2(Vector2.ZERO, s), Color(0.25, 0.65, 0.8, 0.5), false, 1.5)


func _to_map(w: Vector2, focus: Vector3, c: Vector2, scale_px: float) -> Vector2:
	return (w - Vector2(focus.x, focus.z)) * scale_px + c


func _inside(p: Vector2, c: Vector2, radius: float) -> bool:
	return p.distance_to(c) < radius - 6.0


func _draw_diamond(pos: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array([
		pos + Vector2(0, -r), pos + Vector2(r, 0), pos + Vector2(0, r), pos + Vector2(-r, 0),
	])
	draw_colored_polygon(pts, Color(col.r, col.g, col.b, 0.35))
	draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), col, 1.6, true)


func _draw_letter(pos: Vector2, letter: String, col: Color) -> void:
	draw_string(Lib.FONT_BOLD, pos + Vector2(-5, 5), letter, HORIZONTAL_ALIGNMENT_CENTER, -1, 12, col)
