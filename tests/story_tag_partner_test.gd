extends SceneTree
# Checks chapter 6's tag partner: when Cole tags the Colossus in, the
# Colossus never pins and doesn't set off the betrayal; he tags Cole back in
# a few seconds later; and the betrayal still comes when Cole goes for the
# win. Run with:
#   godot --headless --fixed-fps 60 -s tests/story_tag_partner_test.gd

var fails := 0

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

func _init() -> void:
	await process_frame
	var settings = root.get_node("GameSettings")
	settings.mode = settings.Mode.STORY
	settings.story_chapter = 6
	settings.story_retry = true
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var story = main.story
	await until(func(): return story.phase == StoryMode.Phase.FIGHT and not story._in_cutscene, 30.0)
	var hero: Wrestler = story.hero
	var big: Wrestler = story.colossus
	check(big.state == Wrestler.State.APRON, "The Colossus starts on the apron")
	check(big.brain is StoryChapter6.PartnerBrain, "He has the partner brain")

	# Tag him in, and leave the Crew beaten up for him.
	hero.tag_partner()
	await wait(30)
	check(hero.state == Wrestler.State.APRON and big.is_in_play(), "Cole tagged the Colossus in")
	for w in [story.tank, story.razor]:
		w.percent = 150.0
	var pinned := false
	var t := 0.0
	while hero.state == Wrestler.State.APRON and t < 12.0:
		await wait(1)
		t += 1.0 / 60.0
		pinned = pinned or big.state == Wrestler.State.PINNING
	check(not pinned, "The Colossus never goes for a pin")
	check(not story.turned and not story._in_cutscene, "No betrayal while he's the one in there")
	check(hero.state != Wrestler.State.APRON, "He tags Cole back in (%.1fs)" % t)
	check(t >= 4.0, "...after a few seconds in there (%.1fs)" % t)

	# Cole goes for the win: now the Colossus turns.
	await wait(60)
	await until(func(): return story.turned or story._in_cutscene, 5.0)
	check(story._in_cutscene or story.turned, "The betrayal comes once Cole's back in and they're beaten")
	print("DONE, %d failures" % fails)
	quit(1 if fails else 0)
