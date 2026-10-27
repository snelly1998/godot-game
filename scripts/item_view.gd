class_name ItemView
extends Sprite3D
## Shows one Item (chair, table, ladder) as a pixel sprite in the 3D arena.
## Frames: tables and ladders have 0 whole and 1 broken. Chairs have 0 folded
## and lying flat, 1 folded upright (carried or thrown), then 2 and 3 are the
## same once it's dented.

const TEXTURES := {
	Item.Kind.CHAIR: preload("res://art/item_chair.png"),
	Item.Kind.TABLE: preload("res://art/item_table.png"),
	Item.Kind.LADDER: preload("res://art/item_ladder.png"),
}

var item: Item


func _ready() -> void:
	texture = TEXTURES[item.kind]
	hframes = 4 if item.kind == Item.Kind.CHAIR else 2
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
	position = Arena.to_3d(item.global_position, item.depth)
	# Chairs sit just in front of the wrestlers; tables and ladders just behind,
	# so you can see who's on them.
	position.z += 0.05 if item.kind == Item.Kind.CHAIR else -0.05
	var broken := item.mode == Item.Mode.BROKEN
	if item.kind == Item.Kind.CHAIR:
		var upright := item.mode == Item.Mode.CARRIED or item.mode == Item.Mode.THROWN or broken
		var dented := broken or item.hits_left <= 1
		frame = (2 if dented else 1) if upright else (3 if dented else 0)
	else:
		frame = 1 if broken else 0
	rotation.z = -item.spin
	if item.kind == Item.Kind.LADDER:
		# Toppling pivots on the far foot; a hit makes it wobble.
		var falling := item.mode == Item.Mode.TOPPLING or broken
		offset.x = -item.topple_dir * 20.0 if falling else 0.0
		rotation.z += sin(item.shake * 60.0) * item.shake * 0.25
	var carried := item.mode == Item.Mode.CARRIED
	if carried:
		flip_h = item.holder.facing < 0
		rotation.z = -item.hold_angle * item.holder.facing  # 2D angles flip sign in 3D.
	if item.mode == Item.Mode.BROKEN:
		modulate.a = clampf(1.0 - item._broken_time / 0.8, 0.0, 1.0)
