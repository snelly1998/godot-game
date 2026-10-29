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
		if not file.ends_with(".png") or file.begins_with("item_") or file in ["crowd.png", "story_belt.png", "story_mic.png", "story_pistol.png"]:
			continue
		var tex: Texture2D = load("res://art/" + file)
		if tex.get_height() == 48 and tex.get_width() != want:
			print("FAIL %s is %d frames wide, not %d" % [file, tex.get_width() / 48, want / 48])
			fails += 1
	print("PASS every sheet has %d frames" % (want / 48) if fails == 0 else "%d sheets are the wrong size" % fails)
	quit(1 if fails else 0)
