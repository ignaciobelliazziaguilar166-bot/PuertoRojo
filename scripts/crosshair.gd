class_name Crosshair
extends Control

## Mira dinamica con marca de impacto y progreso de recarga.

var spread := 10.0
var hostile := false
var hit_timer := 0.0
var kill_timer := 0.0
var reload := -1.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(true)


func _process(delta: float) -> void:
	hit_timer = maxf(0.0, hit_timer - delta)
	kill_timer = maxf(0.0, kill_timer - delta)
	queue_redraw()


func _draw() -> void:
	var c := size * 0.5
	var gap := clampf(spread, 4.0, 42.0)
	var length := 7.0
	var col := Color(1.0, 0.32, 0.26, 0.95) if hostile else Color(0.9, 0.96, 1.0, 0.9)
	var shadow := Color(0, 0, 0, 0.55)
	var dirs := [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]
	for d in dirs:
		var a: Vector2 = c + d * gap
		var b: Vector2 = c + d * (gap + length)
		draw_line(a, b, shadow, 3.4, true)
		draw_line(a, b, col, 1.7, true)
	draw_circle(c, 1.5, shadow)
	draw_circle(c, 1.0, col)

	if hit_timer > 0.0 or kill_timer > 0.0:
		var kc := Color(1.0, 0.25, 0.2, 1.0) if kill_timer > 0.0 else Color(1.0, 1.0, 1.0, 1.0)
		var r0 := 7.0
		var r1 := 14.0 + (1.0 - hit_timer / 0.22) * 3.0 if hit_timer > 0.0 else 16.0
		for d in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			var dd: Vector2 = d.normalized()
			draw_line(c + dd * r0, c + dd * r1, Color(0, 0, 0, 0.6), 3.6, true)
			draw_line(c + dd * r0, c + dd * r1, kc, 2.0, true)

	if reload >= 0.0:
		draw_arc(c, 21.0, -PI * 0.5, -PI * 0.5 + TAU * reload, 40, Color(0, 0, 0, 0.6), 4.6, true)
		draw_arc(c, 21.0, -PI * 0.5, -PI * 0.5 + TAU * reload, 40, Color(1.0, 0.76, 0.25, 1.0), 2.6, true)


func register_hit(killed: bool) -> void:
	hit_timer = 0.22
	if killed:
		kill_timer = 0.42
