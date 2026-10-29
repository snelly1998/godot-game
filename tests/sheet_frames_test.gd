extends SceneTree
# Every sprite sheet a person is drawn from (wrestlers, the ref, the story
# hero and thugs, the commentators) must hold exactly WrestlerView's frames.
# A sheet with fewer frames gets cut in the wrong places, and a sliver of the
# next pose shows beside the body (a "clone"). Run with:
#   godot --headless -s tests/sheet_frames_test.gd

func _initialize() -> void:
	var want := WrestlerView.Frame.size() * 48
	var fails := 0
	for file in DirAccess.get_files_at("res://art"):
		if not file.ends_with(".png") or file.begins_with("item_") or file.begins_with("ring_") or file in ["crowd.png", "story_belt.png", "story_mic.png", "story_pistol.png"]:
			continue
		var tex: Texture2D = load("res://art/" + file)
		if tex.get_height() == 48 and tex.get_width() != want:
			print("FAIL %s is %d frames wide, not %d" % [file, tex.get_width() / 48, want / 48])
			fails += 1
		elif tex.get_height() > 48:  # The realistic art: a grid of bigger frames.
			var grid := WrestlerView.sheet_grid(tex)
			var px := WrestlerView.frame_px(tex)
			var n := grid.x * grid.y
			if tex.get_width() != px * grid.x or tex.get_height() != px * grid.y or n < want / 48 or n >= want / 48 + grid.x:
				print("FAIL %s holds %d frames of %d px, not %d" % [file, n, px, want / 48])
				fails += 1
	print("PASS every sheet has %d frames" % (want / 48) if fails == 0 else "%d sheets are the wrong size" % fails)
	quit(1 if fails else 0)
