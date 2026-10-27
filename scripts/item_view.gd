class_name ItemView
extends Sprite3D
## Shows one Item (chair, table, ladder) as a pixel sprite in the 3D arena.
## Frames: 0 is the item in one piece. Chairs then have 1 folded flat (carried
## or thrown) and 2 folded and dented; tables and ladders have 1 broken.

const TEXTURES := {
	Item.Kind.CHAIR: preload("res://art/item_chair.png"),
	Item.Kind.TABLE: preload("res://art/item_table.png"),
	Item.Kind.LADDER: preload("res://art/item_ladder.png"),
}

var item: Item


func _ready() -> void:
	texture = TEXTURES[item.kind]
	hframes = 3 if item.kind == Item.Kind.CHAIR else 2
	pixel_size = 0.025  # Same scale as the wrestlers' pixels.
	texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	shaded = true
	# Feet at the bottom middle, like the wrestlers.
	offset = Vector2(0, texture.get_height() / 2.0)


func _process(_delta: float) -> void:
	if not is_instance_valid(item):
		queue_free()
		return
	position = Arena.to_3d(item.global_position)
	# Chairs sit just in front of the wrestlers; tables and ladders just behind,
	# so you can see who's on them.
	position.z = 0.05 if item.kind == Item.Kind.CHAIR else -0.05
	var broken := item.mode == Item.Mode.BROKEN
	if item.kind == Item.Kind.CHAIR:
		var folded := item.mode == Item.Mode.CARRIED or item.mode == Item.Mode.THROWN
		frame = 2 if broken or (folded and item.hits_left <= 1) else (1 if folded else 0)
	else:
		frame = 1 if broken else 0
	rotation.z = -item.spin
	var carried := item.mode == Item.Mode.CARRIED
	if carried:
		flip_h = item.holder.facing < 0
		rotation.z = (-0.5 if item.holder.state == Wrestler.State.ATTACK else 0.3) * item.holder.facing
	if item.mode == Item.Mode.BROKEN:
		modulate.a = 1.0 - item._broken_time / 0.8
