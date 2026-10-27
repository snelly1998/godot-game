class_name ItemView
extends Sprite3D
## Shows one Item (chair, table, ladder) as a pixel sprite in the 3D arena.
## Frame 0 is the item in one piece, frame 1 is it broken.

const TEXTURES := {
	Item.Kind.CHAIR: preload("res://art/item_chair.png"),
	Item.Kind.TABLE: preload("res://art/item_table.png"),
	Item.Kind.LADDER: preload("res://art/item_ladder.png"),
}

var item: Item


func _ready() -> void:
	texture = TEXTURES[item.kind]
	hframes = 2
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
	position.z = 0.05  # Just in front of the wrestler it's under.
	frame = 1 if item.mode == Item.Mode.BROKEN or item.hits_left <= 1 else 0
	rotation.z = -item.spin
	var carried := item.mode == Item.Mode.CARRIED
	if carried:
		flip_h = item.holder.facing < 0
		rotation.z = (-0.5 if item.holder.state == Wrestler.State.ATTACK else 0.3) * item.holder.facing
	if item.mode == Item.Mode.BROKEN:
		modulate.a = 1.0 - item._broken_time / 0.8
