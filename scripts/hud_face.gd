class_name HudFace
extends Control
## A wrestler's face beside their damage percent on the match HUD, in a
## little frame edged with their player colour, over a dark plate that keeps
## the name and percent readable over a bright ring. main.gd adds one per
## HUD panel (up to four wrestlers; Over the Top's eight are too tight).

const FACE := 52.0
const PLATE := Vector2(270, 92)   ## Behind the face, name and percent.

var color := Color.WHITE
var _face: TextureRect


## `center`: the middle of the HUD panel (its name and percent are centred on it).
func setup(sheet: Texture2D, edge: Color, center: float) -> void:
	color = edge
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = Vector2(center - 140.0, 36.0)
	size = PLATE
	if _face == null:
		_face = UiStyle.picture(null, Vector2(FACE, FACE))
		_face.position = Vector2(14, 30)
		add_child(_face)
	_face.texture = UiStyle.portrait(sheet, UiStyle.HEAD) if sheet else null
	_face.visible = sheet != null
	queue_redraw()


func _draw() -> void:
	# The plate: dark glass, slanted like the menu buttons, fading out to the right.
	var skew := 10.0
	var dark := Color(0.04, 0.02, 0.08, 0.42)
	var clear := Color(dark, 0.0)
	draw_polygon(PackedVector2Array([Vector2(skew, 0), Vector2(size.x, 0), Vector2(size.x - skew, size.y), Vector2(0, size.y)]),
			PackedColorArray([dark, clear, clear, dark]))
	if _face and _face.visible:
		var frame := Rect2(_face.position - Vector2(3, 3), Vector2(FACE + 6, FACE + 6))
		draw_rect(frame, Color(0.08, 0.06, 0.13, 0.95))
		draw_rect(frame, color, false, 2.0)
