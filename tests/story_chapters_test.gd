extends SceneTree
# Checks Story mode chapters 2 and 3. Chapter 2: the hospital / TV / boss /
# promo cut-scenes, the Hardcore Gun Match (picking up, loading, missing,
# hitting, getting shot, the CPU going for the gun) and the coffin ending.
# Chapter 3: the vacant title match and the Gravedigger's entrance. Run with:
#   godot --headless --fixed-fps 60 -s tests/story_chapters_test.gd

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

func until(cond: Callable, seconds: float) -> float:
	var t := 0.0
	while not cond.call() and t < seconds:
		await wait(1)
		t += 1.0 / 60.0
	return t

## Hold one of Cole's buttons for `frames`, as if the player did.
func hold(action: String, frames: int) -> void:
	var b := StoryMode.ScriptBrain.new()
	story.hero.brain = b
	b._plan(1, action, frames)

func line_up(shooter: Wrestler, target: Wrestler, gap: float) -> void:
	story._place(target, Vector2(shooter.global_position.x + gap, shooter.depth), -1)
	shooter.facing = 1

func fight_ch2() -> void:
	await start_story(2)
	story.skip()
	await until(func(): return story.phase == StoryMode.Phase.FIGHT, 5.0)
	await until(func(): return story.gun.mode == Item.Mode.RESTING, 5.0)

func _init() -> void:
	await process_frame
	settings = root.get_node("GameSettings")

	# --- Chapter 2's opening, played through.
	await start_story(2)
	check(story is StoryChapter2 and main.match_type == "standard", "Chapter 2 is a match in the ring")
	check(main.wrestlers.size() == 2 and story.hank.character == "hank", "Cole vs. Hurricane Hank")
	check(story.hero.sprite_sheet.resource_path.ends_with("story_hero_ring.png"), "Cole's in his ring gear")
	check(story._in_cutscene and story.hero.state == Wrestler.State.OUT, "Opens in the hospital (Cole's in bed, not in the ring)")
	var took: float = await until(func(): return story._tv != null and story._tv.visible, 60.0)
	check(story._tv != null and story._tv.visible, "Cut to the TV (%.1fs)" % took)
	await until(func(): return story._belt != null and story._belt.visible, 60.0)
	check(story._belt != null and story._belt.visible and story._tv_lower.text.contains("NEW CHAMPION"), "Hank wins the belt on TV")
	await until(func(): return story._line.text.begins_with("Carter! You look"), 60.0)
	check(not story._tv.visible, "Back in the hospital, the boss walks in")
	check(story._bpm > 100.0, "The heart monitor's racing (%d)" % story._bpm)
	await until(func(): return story._line.text.contains("HARDCORE. GUN. MATCH"), 60.0)
	check(story.hero.state == Wrestler.State.NORMAL and story._mic.visible, "Cole's promo, mic in hand")
	took = await until(func(): return story.phase == StoryMode.Phase.FIGHT, 120.0)
	check(story.phase == StoryMode.Phase.FIGHT, "Plays through to the match (%.1fs)" % took)
	check(main.get_node("HUD").visible and story.gun != null, "HUD back, and the pistol drops in")
	check(story.hank.brain is StoryChapter2.GunBrain and story.hero.brain == null, "Hank's on the CPU, Cole's yours")

	# --- The gun: pick it up, loading, dropping it resets the load.
	await fight_ch2()
	story.hank.can_act = false
	var gun: Item = story.gun
	check(gun.mode == Item.Mode.RESTING and absf(gun.global_position.x - 640.0) < 40.0, "The pistol lands in the middle of the ring")
	story._place(story.hero, Vector2(gun.global_position.x - 25.0, gun.depth), 1)
	hold("grab", 80)
	await wait(70)
	check(gun.holder == story.hero, "Grab picks it up")
	check(gun.load_time > 0.6 and not gun.loaded and story.hero.loading_gun, "Holding grab loads it (%.2fs)" % gun.load_time)
	check(story._counter.text.begins_with("COLE LOADING"), "The HUD shows the loading: %s" % story._counter.text)
	story.hero.lose_item()
	await wait(2)
	check(gun.load_time == 0.0 and gun.holder == null, "Drop it half-loaded and it's empty again")
	await until(func(): return gun.mode == Item.Mode.RESTING, 3.0)
	story._place(story.hero, Vector2(gun.global_position.x - 25.0, gun.depth), 1)
	hold("grab", 240)
	took = await until(func(): return gun.loaded, 6.0)
	check(gun.loaded and absf(took - Item.GUN_LOAD_TIME) < 0.4, "Loaded after %.1fs of holding grab" % took)
	await wait(30)
	# A miss: Hank's not lined up with him (way off in depth).
	story._place(story.hank, Vector2(story.hero.global_position.x + 250.0, story.hero.depth + 220.0), -1)
	story.hero.facing = 1
	hold("attack", 4)
	await wait(10)
	check(story.phase == StoryMode.Phase.FIGHT and not gun.loaded and gun.holder == story.hero, "Shooting at nothing: a miss, and it needs loading again")
	# A hit.
	hold("grab", 240)
	await until(func(): return gun.loaded, 6.0)
	await wait(20)
	line_up(story.hero, story.hank, 300.0)
	hold("attack", 4)
	await wait(10)
	check(story.phase == StoryMode.Phase.OUTRO, "Shoot Hank lined up: you win")
	await wait(20)
	check(story.hank.state == Wrestler.State.KNOCKDOWN, "...and he goes down")
	took = await until(func(): return story.coffin.visible, 30.0)
	check(story.coffin.visible, "The coffin's out at ringside (%.1fs)" % took)
	took = await until(func(): return story.phase == StoryMode.Phase.DONE, 60.0)
	check(story.phase == StoryMode.Phase.DONE and story._title.text == "CHAPTER 2 COMPLETE", "Ends on CHAPTER 2 COMPLETE")
	check(absf((story.coffin.get_node("Lid") as Node3D).rotation.x) < 0.01, "Hank's in the box, lid shut")
	check(settings.story_chapter == 3 and story._subtitle.text.contains("chapter 3"), "Next up: chapter 3")

	# --- Getting shot: you're fired. Then a retry skips the opening.
	await fight_ch2()
	gun = story.gun
	gun.pick_up(story.hank)
	story.hank.item = gun
	gun.loaded = true
	story._place(story.hank, Vector2(500, 0), 1)
	story._place(story.hero, Vector2(800, 0), -1)
	took = await until(func(): return story.phase == StoryMode.Phase.LOST, 10.0)
	check(story.phase == StoryMode.Phase.LOST, "Hank shoots you with it (%.1fs)" % took)
	await wait(90)
	check(story._title.text == "YOU'RE FIRED!", "...and you're FIRED")
	await start_story(2, true)
	check(story.phase == StoryMode.Phase.FIGHT and not story._in_cutscene, "Trying again goes straight to the match")

	# --- The CPU goes for the gun and loads it.
	await fight_ch2()
	gun = story.gun
	story.hero.can_act = false
	took = await until(func(): return gun.holder != null, 10.0)
	check(gun.holder == story.hank, "Hank goes and gets the pistol (%.1fs)" % took)
	took = await until(func(): return gun.loaded, 10.0)
	check(gun.loaded and gun.holder == story.hank, "...and loads it (%.1fs)" % took)
	await until(func(): return story.phase == StoryMode.Phase.LOST, 18.0)
	check(story.phase == StoryMode.Phase.LOST, "...and shoots you if you just stand there")

	# --- Hank's on the floor and the gun's in the ring: he climbs back in for it.
	await fight_ch2()
	gun = story.gun
	story.hero.can_act = false
	story._place(story.hero, Vector2(300, -200), 1)
	story._place(story.hank, Vector2(1150, 100), -1, StoryChapter2.FLOOR_Y)
	took = await until(func(): return gun.holder != null, 15.0)
	check(gun.holder == story.hank, "From the floor, Hank climbs back in and gets the gun (%.1fs)" % took)

	# --- Chapter 3: the vacant title.
	await start_story(3)
	check(story is StoryChapter3 and story.coffin != null, "Chapter 3: the coffin's still ringside")
	check(story.hustle.tag == "HUSTLE" and story.hustle.stocks == 2 and story.hero.stocks == 2, "Cole vs. Big Jon Hustle, two falls")
	await until(func(): return story._line.text.begins_with("YOU CAN'T SEE ME"), 60.0)
	check(story.hustle.is_in_play(), "Hustle comes out")
	took = await until(func(): return story.phase == StoryMode.Phase.FIGHT, 120.0)
	check(story.phase == StoryMode.Phase.FIGHT and story.hustle.pins_allowed, "Plays through to a title match with pins (%.1fs)" % took)
	story.hustle._lose_stock()
	await wait(10)
	check(story.phase == StoryMode.Phase.FIGHT, "One fall isn't enough")
	await wait(150)
	story.hustle._lose_stock()
	await wait(5)
	check(story.phase == StoryMode.Phase.OUTRO, "Two falls: Cole wins the title")
	await until(func(): return story._belt != null and story._belt.visible, 10.0)
	check(story._belt.visible, "Cole holds the belt up")
	took = await until(func(): return story._flames.size() == 4, 60.0)
	check(story._flames.size() == 4 and story._flames.all(func(f): return f.emitting), "Lights out, fire off all four turnbuckles (%.1fs)" % took)
	check(main.arena.get_node("RingSpotlight").light_energy < 1.0, "The lights are down")
	await until(func(): return story._line.text.begins_with("Carter... you put a man"), 60.0)
	check(absf((story.coffin.get_node("Lid") as Node3D).rotation.x) > 1.5, "The Gravedigger bursts out of the coffin")
	took = await until(func(): return story.phase == StoryMode.Phase.DONE, 60.0)
	check(story.phase == StoryMode.Phase.DONE and story._title.text == "TO BE CONTINUED...", "Ends on TO BE CONTINUED")
	check(story._subtitle.text.contains("menu"), "Last chapter: back to the menu")

	# --- Chapter 3: skipping, and losing.
	await start_story(3)
	story.skip()
	await until(func(): return story.phase == StoryMode.Phase.FIGHT, 5.0)
	check(story.phase == StoryMode.Phase.FIGHT, "Skipping chapter 3's opening")
	story.hero._lose_stock()
	await wait(150)
	story.hero._lose_stock()
	await wait(90)
	check(story.phase == StoryMode.Phase.LOST and story._title.text == "YOU'RE FIRED!", "Lose the title match: fired")

	print("\n%d failures" % fails)
	quit(1 if fails > 0 else 0)
