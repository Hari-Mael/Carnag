class_name SceneryCard
extends Control

var sky_top := Color("4a9be0")
var sky_bottom := Color("cfeaff")
var ground := Color("5f9e4a")
var sun_height := 0.3
var variant := 0
var vehicle: Texture2D


func _draw() -> void:
	var horizon := size.y * 0.52
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), Vector2(size.x, horizon), Vector2(0, horizon)]),
		PackedColorArray([sky_top, sky_top, sky_bottom, sky_bottom]))
	draw_circle(Vector2(size.x * 0.72, horizon * sun_height + 14.0), 18.0, Color("ffe27a"), true, -1.0, true)
	var ridge := PackedVector2Array([Vector2(0, horizon)])
	for index in range(7):
		ridge.append(Vector2(size.x * index / 6.0, horizon - 14.0 - 34.0 * absf(sin(index * 1.7 + variant * 2.1))))
	ridge.append(Vector2(size.x, horizon))
	draw_colored_polygon(ridge, ground.darkened(0.35))
	draw_rect(Rect2(0, horizon, size.x, size.y - horizon), ground)
	var vanish := Vector2(size.x * (0.35 + 0.1 * (variant % 4)), horizon)
	draw_colored_polygon(PackedVector2Array([vanish + Vector2(-5, 0), vanish + Vector2(5, 0), Vector2(size.x * 0.92, size.y), Vector2(size.x * 0.08, size.y)]), Color("3b3e45"))
	for step in range(1, 5):
		var near := pow(step / 5.0, 1.6)
		var far := pow((step - 0.45) / 5.0, 1.6)
		draw_line(vanish.lerp(Vector2(size.x * 0.5, size.y), far), vanish.lerp(Vector2(size.x * 0.5, size.y), near), Color.WHITE, 2.0 + near * 5.0, true)
	if vehicle != null:
		var side := minf(size.x, size.y * 0.75)
		draw_texture_rect(vehicle, Rect2((size.x - side) * 0.5, size.y - side - 4.0, side, side), false)
