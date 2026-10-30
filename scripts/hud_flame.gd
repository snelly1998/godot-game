class_name HudFlame
extends Control
## Flames licking up round a wrestler's percent on the HUD while they're
## fired up (a comeback: Wrestler.is_fired_up()). Drawn behind the label,
## flickering, and dying down over the last second of the boost.

const TONGUES := 14              ## Flames along the bottom edge of the number...
const PAD := Vector2(14, 6)      ## ...round the text, this much bigger than it.
const OUTER := Color(1.0, 0.32, 0.05, 0.85)
const MIDDLE := Color(1.0, 0.62, 0.1, 0.9)
const CORE := Color(1.0, 0.92, 0.45, 0.95)
const FADE := 1.0                ## Seconds at the end of the boost the flames die down over.
const GROW := 0.25               ## Seconds to flare up when it starts.

var wrestler: Wrestler
var label: Label
var _time := 0.0
var _heat := 0.0                 ## 0 to 1: how big the flames are right now.


func _init(w: Wrestler, percent_label: Label) -> void:
	wrestler = w
	label = percent_label
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	show_behind_parent = true


func _process(delta: float) -> void:
	_time += delta
	var want := 0.0
	if is_instance_valid(wrestler) and wrestler.is_fired_up():
		want = clampf(wrestler._fired_up_left / FADE, 0.0, 1.0)
	_heat = move_toward(_heat, want, delta / (GROW if want > _heat else FADE))
	visible = _heat > 0.01
	if visible:
		queue_redraw()


func _draw() -> void:
	if not is_instance_valid(label):
		return
	# Hug the number itself, not the whole (wide) label box.
	var font := label.get_theme_font("font")
	var size_px := label.get_theme_font_size("font_size")
	var text_size := font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px)
	var box := Rect2(Vector2((label.size.x - text_size.x) / 2.0, (label.size.y - text_size.y) / 2.0), text_size).grow_individual(
			PAD.x, PAD.y * 2.0, PAD.x, PAD.y)
	box.size.x = maxf(box.size.x, 60.0)
	for layer in 3:
		var color: Color = [OUTER, MIDDLE, CORE][layer]
		var shrink := 0.22 * layer
		color.a *= _heat * label.modulate.a
		_draw_flames(box, 1.0 - shrink, color, layer)


## One layer: a row of flickering tongues along the bottom of `box`, licking up its sides.
func _draw_flames(box: Rect2, scale_k: float, color: Color, layer: int) -> void:
	var base_y := box.end.y
	var width := box.size.x * (0.6 + 0.4 * scale_k)
	var left := box.get_center().x - width / 2.0
	var tall := box.size.y * 1.15 * scale_k * (0.55 + 0.45 * _heat)
	var points := PackedVector2Array([Vector2(left, base_y)])
	for i in TONGUES:
		var k := (i + 0.5) / TONGUES
		# Taller at the sides (round the number) than across the middle.
		var edge := 1.0 - 0.55 * sin(k * PI)
		var flicker := 0.65 + 0.35 * sin(_time * (9.0 + i * 1.3) + i * 2.1 + layer) \
				+ 0.15 * sin(_time * 23.0 + i * 5.7)
		var h := tall * edge * flicker
		var x := left + width * k
		var sway := sin(_time * 6.0 + i) * 3.0 * scale_k
		points.append(Vector2(x - width / TONGUES * 0.5, base_y - h * 0.25))
		points.append(Vector2(x + sway, base_y - h))
	points.append(Vector2(left + width, base_y))
	draw_colored_polygon(points, color)
