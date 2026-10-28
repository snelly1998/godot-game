extends Control
## The background behind every menu screen: a dark arena with spotlights
## sweeping over the crowd, and the top of the ring ropes along the bottom.
## Drawn in code (no image), and kept dim so the menus stay readable.

const CROWD := preload("res://art/crowd.png")
const TOP := Color(0.05, 0.03, 0.09)
const BOTTOM := Color(0.16, 0.07, 0.2)
const ROPES := [Color(0.85, 0.15, 0.2), Color(0.92, 0.9, 0.95), Color(0.2, 0.35, 0.9)]
## Each spotlight: where it hangs (0-1 across the top), how far it swings, its speed.
const LIGHTS := [[0.18, 0.12, 0.23], [0.5, 0.09, -0.17], [0.82, 0.12, 0.2]]

## Set false for screens that want a plain background (it stops the sway).
@export var animate := true
var _t := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void:
	if animate:
		_t += delta
		queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, h), Vector2(0, h)]),
			PackedColorArray([TOP, TOP, BOTTOM, BOTTOM]))
	# Spotlight beams: soft triangles from the roof, fading out downwards.
	for light in LIGHTS:
		var top := Vector2(w * float(light[0]), -20)
		var aim: float = w * (light[0] + sin(_t * light[2] * TAU / 4.0) * light[1])
		var spread := w * 0.11
		var bright := Color(1.0, 0.9, 0.7, 0.07)
		var clear := Color(1.0, 0.9, 0.7, 0.0)
		draw_polygon(PackedVector2Array([top + Vector2(-8, 0), top + Vector2(8, 0), Vector2(aim + spread, h * 0.82), Vector2(aim - spread, h * 0.82)]),
				PackedColorArray([bright, bright, clear, clear]))
	# The crowd: the arena's crowd strip, dark, along the bottom.
	var crowd_h := 64.0
	var tile_w := crowd_h * CROWD.get_width() / CROWD.get_height()
	var x := -fmod(_t * 4.0, tile_w)
	while x < w:
		draw_texture_rect(CROWD, Rect2(x, h - crowd_h - 26, tile_w, crowd_h), false, Color(0.32, 0.22, 0.4, 0.55))
		x += tile_w
	# The crowd fades up into the dark.
	var fade := Color(BOTTOM, 0.0)
	draw_polygon(PackedVector2Array([Vector2(0, h - 92), Vector2(w, h - 92), Vector2(w, h - 50), Vector2(0, h - 50)]),
			PackedColorArray([BOTTOM, BOTTOM, fade, fade]))
	# Ring ropes across the bottom edge.
	draw_rect(Rect2(0, h - 26, w, 26), Color(0.04, 0.03, 0.07))
	for i in ROPES.size():
		draw_rect(Rect2(0, h - 24 + i * 8, w, 4), Color(ROPES[i], 0.75))
