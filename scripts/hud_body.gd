class_name HudBody
extends Control
## A little figure by a wrestler's percent on the HUD: head, body and legs,
## each going from white to yellow to red as that part gets worked over
## (Wrestler.hurt, see BodyParts). A part that's badly worn pulses.

const SIZE := Vector2(22, 46)
const FINE := Color(1, 1, 1, 0.55)
const SORE := Color(1.0, 0.85, 0.2)
const WRECKED := Color(1.0, 0.18, 0.12)

var wrestler: Wrestler
var _shown := {}


func _init(w: Wrestler) -> void:
	wrestler = w
	custom_minimum_size = SIZE
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	name = "BodyIcon"


func _process(_delta: float) -> void:
	if wrestler == null or not is_instance_valid(wrestler):
		return
	visible = wrestler.is_in_play() or wrestler.state == Wrestler.State.APRON
	var pulse := wrestler.worst_part() != "" and BodyParts.worn(wrestler.hurt[wrestler.worst_part()]) >= 1.0
	if pulse or _shown != wrestler.hurt:
		_shown = wrestler.hurt.duplicate()
		queue_redraw()


static func part_color(wear: float) -> Color:
	var k := BodyParts.worn(wear)
	if k < 0.5:
		return FINE.lerp(SORE, k * 2.0)
	return SORE.lerp(WRECKED, (k - 0.5) * 2.0)


func _draw() -> void:
	if wrestler == null or not is_instance_valid(wrestler):
		return
	var outline := Color(0, 0, 0, 0.85)
	var glow := 0.75 + 0.25 * sin(Time.get_ticks_msec() / 120.0)
	var cols := {}
	for part in BodyParts.PARTS:
		var c := part_color(wrestler.hurt[part])
		if BodyParts.worn(wrestler.hurt[part]) >= 1.0:
			c = c * Color(glow, glow, glow, 1.0)
		cols[part] = c
	var cx := SIZE.x / 2.0
	# Head
	draw_circle(Vector2(cx, 6), 6.5, outline)
	draw_circle(Vector2(cx, 6), 5.0, cols["head"])
	# Body (and arms)
	var torso := Rect2(cx - 7, 13, 14, 15)
	draw_rect(torso.grow(1.5), outline)
	draw_rect(torso, cols["body"])
	# Legs
	for x in [cx - 6.0, cx + 1.0]:
		var leg := Rect2(x, 29.5, 5, 15)
		draw_rect(leg.grow(1.5), outline)
		draw_rect(leg, cols["legs"])
