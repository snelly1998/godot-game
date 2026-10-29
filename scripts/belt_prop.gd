class_name BeltProp
extends Sprite3D
## A title belt held up high over someone's head: a champion on the way in
## (scripts/entrance.gd), the referee showing it to the crowd before a title
## match, and the winner after it. Follows its holder every frame and keeps
## their arms up (a Wrestler's pose_override, or a referee's puppet pose).

var holder: Node = null   ## A Wrestler, or a StoryPuppet (the referee).
var main: Node = null     ## main.gd, to place a Wrestler in the arena.


func _init(belt: String, match_node: Node = null) -> void:
	main = match_node
	texture = Titles.held_texture(belt)
	pixel_size = 0.025
	alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	shaded = false


## Hold it up: `who` gets their arms up and the belt goes over their head.
func hold(who: Node) -> void:
	holder = who
	visible = true
	_follow()


## Put it down (it vanishes: handed off to someone out of shot).
func drop() -> void:
	if holder is Wrestler and is_instance_valid(holder) and (holder as Wrestler).pose_override == "press_up":
		(holder as Wrestler).pose_override = ""
	elif holder is StoryPuppet and is_instance_valid(holder):
		(holder as StoryPuppet).pose("idle")
	holder = null
	visible = false


func _process(_delta: float) -> void:
	_follow()


func _follow() -> void:
	if holder == null or not is_instance_valid(holder):
		return
	var feet := Vector3.ZERO
	var size := 1.0
	if holder is Wrestler:
		var w := holder as Wrestler
		feet = Arena.to_3d(w.global_position, w.depth)
		size = w.sprite_scale
		w.pose_override = "press_up"
	elif holder is StoryPuppet:
		var p := holder as StoryPuppet
		feet = p.global_position
		size = p.pixel_size / WrestlerView.px_scale(p.texture) / 0.025
		p.pose("press_up")
	# The hands are near the top of the 48-pixel frame (0.025 m a pixel).
	global_position = feet + Vector3(0, 1.2 * size, 0.06)
