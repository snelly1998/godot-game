extends SceneTree
# Plays Story mode chapters 4 and up from start to finish, with nobody at
# the controls: the opening, every scene in the middle of the match (the
# test wins the match with StoryBout.cheat_to_win()) and the ending. Checks
# each one ends on its end card, that a retry goes straight to the match,
# that losing ends on the lost screen, and that no cut-scene runs over a
# minute. Run with:
#   godot --headless --fixed-fps 60 -s tests/story_road_test.gd [-- 4 5 ...]
const MAX_SCENE := 60.0

var fails := 0
var settings
var main
var story: StoryBout

func wait(frames: int) -> void:
	for i in frames:
		await physics_frame

func check(cond: bool, what: String) -> void:
	print(("PASS " if cond else "FAIL ") + what)
	if not cond: fails += 1

func until(cond: Callable, seconds: float) -> float:
	var t := 0.0
	while not cond.call() and t < seconds:
		await wait(1)
		t += 1.0 / 60.0
	return t

func start_story(chapter: int, retry := false) -> void:
	for c in root.get_children():
		if c.name != "GameSettings" and c.name != "Audio": c.queue_free()
	await wait(2)
	settings.mode = settings.Mode.STORY
	settings.story_chapter = chapter
	settings.story_retry = retry
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	story = main.story
	await wait(2)

## Time each cut-scene (in or out of the match) until `done` is true.
func time_scenes(name: String, done: Callable, limit: float) -> void:
	var t := 0.0
	var scene := 0.0
	var longest := 0.0
	while not done.call() and t < limit:
		await wait(1)
		t += 1.0 / 60.0
		if story._in_cutscene:
			scene += 1.0 / 60.0
			longest = maxf(longest, scene)
		else:
			scene = 0.0
	check(longest <= MAX_SCENE, "%s: longest cut-scene %.1fs" % [name, longest])

func _init() -> void:
	await process_frame
	settings = root.get_node("GameSettings")
	var chapters: Array[int] = []
	for a in OS.get_cmdline_user_args():
		if a.is_valid_int():
			chapters.append(a.to_int())
	if chapters.is_empty():
		for c in range(4, StoryMode.CHAPTERS.size() + 1):
			chapters.append(c)

	for chapter in chapters:
		print("--- Chapter %d" % chapter)
		await start_story(chapter)
		check(story is StoryBout and story.chapter == chapter, "Chapter %d loads" % chapter)
		var t: float = await until(func(): return story.phase == StoryMode.Phase.FIGHT, 90.0)
		check(story.phase == StoryMode.Phase.FIGHT, "Opening plays through to the match (%.1fs)" % t)
		check(t <= MAX_SCENE + 1.0, "Opening under a minute (%.1fs)" % t)
		check(not story._in_cutscene and main.get_node("HUD").visible, "HUD's up for the match")
		check(story.hero.brain == null and story.hero.can_act, "Cole's yours")
		# (Chapter 16's opponent is the ref, until he shows who he is.)
		check(story._foes().size() > 0 or story.get("revealed") == false, "Someone to fight (%d)" % story._foes().size())
		await wait(60)
		check(story.phase == StoryMode.Phase.FIGHT, "Still fighting after a second")
		story.cheat_to_win()
		await time_scenes("Chapter %d" % chapter, func(): return story.phase == StoryMode.Phase.DONE, 240.0)
		check(story.phase == StoryMode.Phase.DONE, "Ends on the end card: %s" % story._title.text)
		check(story._title.text.contains("CHAPTER %d" % chapter) or story._title.text.contains("CONTINUED") or story._title.text.contains("CHAMPION"),
				"End card names the chapter")
		var next := chapter + 1 if chapter < StoryMode.CHAPTERS.size() else chapter
		check(settings.story_chapter == next, "Next up: chapter %d" % next)

		# A retry skips the opening.
		await start_story(chapter, true)
		await wait(10)
		check(story.phase == StoryMode.Phase.FIGHT and not story._in_cutscene, "Trying again goes straight to the match")
		# Losing.
		story.skip()
		story._lose()
		await wait(90)
		check(story.phase == StoryMode.Phase.LOST and story._title.text != "", "Losing: %s" % story._title.text)

	print("\n%d failures" % fails)
	quit(1 if fails > 0 else 0)
