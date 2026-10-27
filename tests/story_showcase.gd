extends SceneTree
# Record it with:  godot --write-movie /full/path/story.avi --fixed-fps 30 -s tests/story_showcase.gd
# Story mode chapter 1 from the start: the ambush, a stretch of the street
# fight (a CPU plays Cole), and the gun at the end.
var settings
var main
var story: StoryMode

func wait(n: int) -> void:
	for i in n: await physics_frame

func _init() -> void:
	await process_frame
	settings = root.get_node("GameSettings")
	settings.mode = settings.Mode.STORY
	settings.story_retry = false
	settings.show_hitboxes = false
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	story = main.story
	while story.phase != StoryMode.Phase.FIGHT:
		await wait(1)
	story.hero.brain = CpuBrain.new("hard")
	story.hero.brain.match_type = "street"
	# Softened up already, so the clip doesn't run all night.
	for w in story.crew:
		w.percent = 70.0
	while story.phase == StoryMode.Phase.FIGHT:
		await wait(30)
		for w in story.crew:
			w.percent = maxf(w.percent, 70.0)
	while story.phase != StoryMode.Phase.DONE:
		await wait(1)
	await wait(150)
	quit()
