extends SceneTree
# Checks Story mode chapter 1: the intro cut-scene (played through, and
# skipped), the 1-vs-6 street fight, beaten thugs staying down, the gun
# cut-scene at the end, and trying again after losing. Run with:
#   godot --headless --fixed-fps 60 -s tests/story_test.gd

var fails := 0
var settings
var main
var story  # The chapter playing (a StoryMode).

func wait(frames: int) -> void:
	for i in frames:
		await physics_frame

func check(cond: bool, what: String) -> void:
	print(("PASS " if cond else "FAIL ") + what)
	if not cond: fails += 1

func start_story(retry := false) -> void:
	for c in root.get_children():
		if c.name != "GameSettings" and c.name != "Audio": c.queue_free()
	await wait(2)
	settings.mode = settings.Mode.STORY
	settings.story_retry = retry
	settings.story_chapter = 1
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	story = main.story
	await wait(2)

## Wait until `cond` is true, up to `seconds` of game time. Returns seconds taken.
func until(cond: Callable, seconds: float) -> float:
	var t := 0.0
	while not cond.call() and t < seconds:
		await wait(1)
		t += 1.0 / 60.0
	return t

func knock_out(w: Wrestler) -> void:
	w.percent = 100.0
	w._knock_down(true, Vector2(0, -100))

func _init() -> void:
	await process_frame
	settings = root.get_node("GameSettings")

	# --- The intro, played all the way through.
	await start_story()
	check(story != null and main.match_type == "street", "Story mode runs the street match")
	check(main.wrestlers.size() == 7, "Cole and six thugs (%d)" % main.wrestlers.size())
	check(story.crew.all(func(w): return w.team == 1) and story.hero.team == 0, "The Crew are all on one team")
	check(main.p1.tag == "COLE" and story.crew[0].tag == "HANK", "The cast is dressed and named")
	check(main.props.size() == 3, "Dumpster and two crates on the street")
	check(not main.get_node("HUD").visible, "HUD hidden during the cut-scene")
	check(story._in_cutscene and story.phase == StoryMode.Phase.INTRO, "Intro cut-scene playing")
	await until(func(): return story._line.text.begins_with("Shame"), 60.0)
	check(story.hero.global_position.x > 400.0, "Cole walked down the street (x %d)" % story.hero.global_position.x)
	await until(func(): return story._line.text.begins_with("That title"), 60.0)
	await until(func(): return story._line.text.begins_with("...Alright"), 60.0)
	var around: int = story.crew.filter(func(w): return story._dist(w, story.hero) < 420.0).size()
	check(around == 6, "The Crew surround him (%d close)" % around)
	check(story.hero.percent > 0.0, "Hank's cheap shot lands (%d%%)" % story.hero.percent)
	var took := await until(func(): return story.phase == StoryMode.Phase.FIGHT, 120.0)
	check(story.phase == StoryMode.Phase.FIGHT, "Intro plays through to the fight (%.1fs)" % took)
	check(main.get_node("HUD").visible and main.arena.camera.shot.is_empty(), "HUD back, camera back to following the action")
	check(story.hero.brain == null and story.hero.percent == 0.0, "Cole is the player's, at 0%")
	for w in main.wrestlers:
		if not main.walls.has_point(Vector2(w.global_position.x, w.depth)):
			check(false, "%s starts inside the street's walls" % w.tag)

	# --- Skipping it.
	await start_story()
	await wait(60)
	story.skip()
	await wait(5)
	check(story.phase == StoryMode.Phase.FIGHT, "Skipping the intro goes straight to the fight")
	check(not story._in_cutscene and main.pause_menu.is_processing_input(), "Pause menu works again in the fight")

	# --- The gang: only two come at you.
	await wait(120)
	var attacking: int = story.crew.filter(func(w): return (w.brain as StoryChapter1.ThugBrain).attacking).size()
	check(attacking == StoryChapter1.MAX_ATTACKERS, "Two thugs attack at a time (%d)" % attacking)
	var near: int = story.crew.filter(func(w): return story._dist(w, story.hero) < 130.0).size()
	check(near <= 3, "The rest hang back (%d close)" % near)
	# A low-damage knockdown doesn't count; a high-damage one does.
	var spider: Wrestler = story.crew[2]
	spider.percent = 5.0
	spider._knock_down(true, Vector2(0, -100))
	await wait(40)
	check(not story.beaten.has(spider), "Knocked down at 5%: he gets back up")
	knock_out(spider)
	await until(func(): return story.beaten.has(spider), 3.0)
	check(story.beaten.has(spider) and spider.state == Wrestler.State.OUT, "Knocked down at 100%: beaten")
	check(story._bodies.has(spider), "...and left lying in the street")
	check(story._counter.text.ends_with("5"), "Counter: %s" % story._counter.text)
	# Knocked out into a wall counts too.
	var mouse: Wrestler = story.crew[3]
	mouse._lose_stock()
	await wait(3)
	check(story.beaten.has(mouse), "Knocked out (lost his stock): beaten")

	# --- Beat the rest: the gun scene.
	for w in story.crew:
		if not story.beaten.has(w):
			knock_out(w)
	took = await until(func(): return story.phase == StoryMode.Phase.OUTRO, 5.0)
	check(story.phase == StoryMode.Phase.OUTRO, "All six down: the last scene starts")
	took = await until(func(): return story._gun != null and story._gun.visible, 60.0)
	check(story._gun != null and story._gun.visible, "Hank gets up and pulls the gun (%.1fs)" % took)
	check(story.crew[0].is_in_play() and not story._bodies.has(story.crew[0]), "Hank is back on his feet")
	took = await until(func(): return story.hero.state == Wrestler.State.KNOCKDOWN, 30.0)
	check(story.hero.state == Wrestler.State.KNOCKDOWN, "Bang: Cole goes down")
	await wait(240)
	check(story.hero.state == Wrestler.State.KNOCKDOWN, "...and stays down")
	took = await until(func(): return story.phase == StoryMode.Phase.DONE, 60.0)
	check(story.phase == StoryMode.Phase.DONE and story._title.text == "TO BE CONTINUED...", "Ends on TO BE CONTINUED")
	await wait(60)
	check(story._fade.color.a > 0.99 and not main.get_node("HUD").visible, "The end card stays on a black screen")

	# --- Skipping the last scene.
	await start_story()
	story.skip()
	await until(func(): return story.phase == StoryMode.Phase.FIGHT, 5.0)
	for w in story.crew:
		knock_out(w)
	await until(func(): return story._in_cutscene, 10.0)
	story.skip()
	await wait(5)
	check(story.phase == StoryMode.Phase.DONE, "Skipping the last scene goes to the end card")

	# --- Losing, then trying again without the intro.
	await start_story()
	story.skip()
	await until(func(): return story.phase == StoryMode.Phase.FIGHT, 5.0)
	check(story.hero.stocks == 1, "Story fights are one stock (%d)" % story.hero.stocks)
	story.hero.stocks = 3  # one stock by default; give a spare to test losing one
	knock_out(story.hero)
	story.hero.percent = 160.0
	await until(func(): return story.hero.stocks == 2, 3.0)
	check(story.hero.stocks == 2 and story.phase == StoryMode.Phase.FIGHT, "Cole beaten down at 160%: loses a stock, fight goes on")
	await until(func(): return story.hero.state == Wrestler.State.NORMAL, 4.0)
	check(story.hero.percent == 0.0, "...and comes back fresh")
	story.hero.stocks = 1
	story.hero._lose_stock()
	await wait(80)
	check(story.phase == StoryMode.Phase.LOST and story._title.text == "THE CREW GOT YOU", "Lose all stocks: try-again screen")
	await start_story(true)
	check(story.phase == StoryMode.Phase.FIGHT and not story._in_cutscene, "Trying again skips the intro")

	print("\n%d failures" % fails)
	quit(1 if fails > 0 else 0)
