class_name ItemView
extends Sprite3D
## Shows one Item (chair, table, ladder) as a pixel sprite in the 3D arena.
## Frames: tables and ladders have 0 whole and 1 broken. Chairs (and the
## other weapons) have 0 folded and lying flat, 1 folded upright (carried or
## thrown), then 3 and 2 are the same once it's dented.

const TEXTURES := {
	Item.Kind.CHAIR: preload("res://art/item_chair.png"),
	Item.Kind.TABLE: preload("res://art/item_table.png"),
	Item.Kind.LADDER: preload("res://art/item_ladder.png"),
	Item.Kind.PIPE: preload("res://art/item_pipe.png"),
	Item.Kind.KENDO: preload("res://art/item_kendo.png"),
	Item.Kind.TRASH_CAN: preload("res://art/item_trash_can.png"),
	Item.Kind.EXTINGUISHER: preload("res://art/item_extinguisher.png"),
	Item.Kind.GUN: preload("res://art/item_gun.png"),
	Item.Kind.GUITAR: preload("res://art/item_guitar.png"),
	Item.Kind.STAPLE_GUN: preload("res://art/item_staple_gun.png"),
	Item.Kind.BARBED_BAT: preload("res://art/item_barbed_bat.png"),
	Item.Kind.BARBED_BOARD: preload("res://art/item_barbed_board.png"),
	Item.Kind.URN: preload("res://art/item_urn.png"),
	Item.Kind.MEGAPHONE: preload("res://art/item_megaphone.png"),
	Item.Kind.CANE: preload("res://art/item_cane.png"),
	Item.Kind.SLEDGEHAMMER: preload("res://art/item_sledgehammer.png"),
	Item.Kind.THUMBTACKS: preload("res://art/item_thumbtacks.png"),
	Item.Kind.TACKS: preload("res://art/item_tacks.png"),
}

var item: Item


func _ready() -> void:
	texture = TEXTURES[item.kind]
	hframes = 4 if item.is_weapon() else 2
	pixel_size = 0.025  # Same scale as the wrestlers' pixels.
	texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	shaded = true
	# Feet at the bottom middle, like the wrestlers.
	offset = Vector2(0, texture.get_height() / 2.0)
	if item.kind == Item.Kind.TACKS:
		# Spilled tacks lie flat on the mat, seen from above (frame 1: fewer left).
		offset = Vector2.ZERO
		rotation.x = -PI / 2.0


func _process(_delta: float) -> void:
	if not is_instance_valid(item):
		queue_free()
		return
	position = Arena.to_3d(item.smooth_position(), item.smooth_depth())
	if item.kind == Item.Kind.TACKS:
		position.y += 0.01  # Just above the canvas.
		frame = 0 if item.tacks_left > Item.TACK_BUMPS / 2 else 1
		if item.mode == Item.Mode.BROKEN:
			modulate.a = clampf(1.0 - item._broken_time / 0.8, 0.0, 1.0)
		return
	# Chairs sit just in front of the wrestlers; tables and ladders just behind,
	# so you can see who's on them.
	position.z += 0.05 if item.is_weapon() else -0.05
	var broken := item.mode == Item.Mode.BROKEN
	if item.is_weapon():
		var upright := item.mode == Item.Mode.CARRIED or item.mode == Item.Mode.THROWN or broken
		var dented := broken or item.hits_left <= 1 or (item.kind == Item.Kind.EXTINGUISHER and item.sprays_left <= 1)
		frame = (2 if dented else 1) if upright else (3 if dented else 0)
	else:
		frame = 1 if broken else 0
	rotation.z = -item.spin
	# A weapon lying on the floor leans back a little, so the light from above
	# (and the camera, looking down) catches it.
	rotation.x = -0.6 if item.is_weapon() and item.mode == Item.Mode.RESTING else 0.0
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
