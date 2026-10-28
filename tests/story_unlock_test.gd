extends SceneTree
# Checks that story chapters unlock one at a time: only chapter 1 is open at
# first, beating a chapter opens the next, and it's remembered. Run with:
#   godot --headless --fixed-fps 60 -s tests/story_unlock_test.gd

var fails := 0

func check(cond: bool, what: String) -> void:
	print(("PASS " if cond else "FAIL ") + what)
	if not cond: fails += 1

func wait(frames: int) -> void:
	for i in frames:
		await physics_frame

## The chapter buttons on a fresh menu.
func chapter_buttons() -> Array:
	var menu = load("res://scenes/menu.tscn").instantiate()
	root.add_child(menu)
	await wait(2)
	var buttons: Array = menu._story_page.get_children().slice(0, StoryMode.CHAPTER_NAMES.size())
	var out := buttons.map(func(b: Button): return [b.disabled, b.text])
	menu.queue_free()
	await wait(1)
	return out

func _init() -> void:
	await process_frame
	var gs = root.get_node("GameSettings")
	var saved := FileAccess.get_file_as_string(gs.STORY_FILE)  # (Put back at the end.)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(gs.STORY_FILE))
	gs.story_unlocked = 1
	gs.load_story()
	check(gs.story_unlocked == 1, "A new save starts at chapter 1")

	var b: Array = await chapter_buttons()
	check(not b[0][0] and b[0][1] == "1. Ambushed", "Chapter 1 is open")
	check(b[1][0] and b[1][1] == "2. LOCKED", "Chapter 2 is locked (%s)" % b[1][1])
	check(b.slice(1).all(func(x): return x[0]), "Every chapter after 1 is locked")

	gs.unlock_chapter(2)
	gs.unlock_chapter(1)  # (Never goes backwards.)
	gs.story_unlocked = 0
	gs.load_story()
	check(gs.story_unlocked == 2, "Beating chapter 1 unlocks chapter 2, and it's saved (%d)" % gs.story_unlocked)
	b = await chapter_buttons()
	check(not b[1][0] and b[1][1] == "2. Hardcore Gun Match", "Chapter 2 is open on the menu")
	check(b[2][0], "Chapter 3 is still locked")

	# Beating a chapter in the game unlocks the next one.
	gs.mode = gs.Mode.STORY
	gs.story_chapter = 4
	gs.story_retry = true
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await wait(2)
	main.story._show_end_card("CHAPTER 4 COMPLETE", "")
	await wait(2)
	check(gs.story_unlocked == 5, "Finishing chapter 4 unlocks chapter 5 (%d)" % gs.story_unlocked)
	main.queue_free()
	await wait(2)

	if saved != "":
		var f := FileAccess.open(gs.STORY_FILE, FileAccess.WRITE)
		f.store_string(saved)
		f.close()
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(gs.STORY_FILE))
	print("DONE, %d failures" % fails)
	quit(1 if fails else 0)
