extends SceneTree
# Times every Story mode cut-scene, played through without pressing a key,
# and fails any that runs over MAX_SECONDS. Run with:
#   godot --headless --fixed-fps 60 -s tests/story_timing.gd
const MAX_SECONDS := 60.0

var fails := 0
var settings
var main
var story

func wait(frames: int) -> void:
	for i in frames:
		await physics_frame

func until(cond: Callable, seconds: float) -> float:
	var t := 0.0
	while not cond.call() and t < seconds:
		await wait(1)
		t += 1.0 / 60.0
	return t

func start_story(chapter: int) -> void:
	for c in root.get_children():
		if c.name != "GameSettings" and c.name != "Audio": c.queue_free()
	await wait(2)
	settings.mode = settings.Mode.STORY
	settings.story_chapter = chapter
	settings.story_retry = false
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	story = main.story
	await wait(2)

func report(what: String, seconds: float) -> void:
	var ok := seconds <= MAX_SECONDS
	print("%s %s: %.1fs" % ["PASS" if ok else "FAIL", what, seconds])
	if not ok: fails += 1

## From the win to the end card.
func time_outro(chapter: int) -> void:
	var t: float = await until(func(): return story.phase == StoryMode.Phase.DONE, 200.0)
	report("Chapter %d ending" % chapter, t)

func _init() -> void:
	await process_frame
	settings = root.get_node("GameSettings")

	for chapter in [1, 2, 3]:
		await start_story(chapter)
		var t: float = await until(func(): return story.phase == StoryMode.Phase.FIGHT, 200.0)
		report("Chapter %d opening" % chapter, t)
		await wait(30)
		match chapter:
			1:
				for w in story.crew:
					story._beat(w)
			2:
				var gun: Item = story.gun
				await until(func(): return gun.mode == Item.Mode.RESTING, 5.0)
				story.hank.can_act = false
				gun.pick_up(story.hero)
				story.hero.item = gun
				gun.loaded = true
				story._place(story.hank, Vector2(story.hero.global_position.x + 300.0, story.hero.depth), -1)
				story.hero.facing = 1
				var b := StoryMode.ScriptBrain.new()
				story.hero.brain = b
				b._plan(1, "attack", 4)
			3:
				story.hustle._lose_stock()
				await wait(150)
				story.hustle._lose_stock()
		await until(func(): return story.phase == StoryMode.Phase.OUTRO, 10.0)
		await time_outro(chapter)

	print("\n%d failures" % fails)
	quit(1 if fails > 0 else 0)
