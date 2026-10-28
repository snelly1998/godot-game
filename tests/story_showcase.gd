extends SceneTree
# Record it with:
#   godot --write-movie /full/path/story.avi --fixed-fps 30 -s tests/story_showcase.gd -- 2
# Story mode from the start of a chapter (1 if left out), with
# a CPU playing Cole in the fight, through to the end card.
# Add "shots=/full/path/folder" after the chapter to also save a screenshot
# every 3 seconds (for checking the scenes without watching the video), and
# "fight=seconds" to set how long chapters 4 and up fight before the win.
var settings
var main
var story: StoryMode
var shots_dir := ""
var frame := 0
var fight_frames := 20 * 30    ## Chapters 4 and up: how long the CPU Cole fights before the win.

func wait(n: int) -> void:
	for i in n:
		await physics_frame
		frame += 1
		if shots_dir != "" and frame % 90 == 0:
			root.get_texture().get_image().save_png("%s/shot_%04d.png" % [shots_dir, frame / 90])

func _init() -> void:
	var chapter := 1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("shots="):
			shots_dir = a.trim_prefix("shots=")
		elif a.begins_with("fight="):
			fight_frames = int(a.trim_prefix("fight=").to_float() * 30.0)
		elif a.is_valid_int():
			chapter = a.to_int()
	await process_frame
	settings = root.get_node("GameSettings")
	settings.mode = settings.Mode.STORY
	settings.story_chapter = chapter
	settings.story_retry = false
	settings.show_hitboxes = false
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	story = main.story
	while story.phase != StoryMode.Phase.FIGHT:
		await wait(1)
	match chapter:
		1:
			story.hero.brain = CpuBrain.new("hard")
			story.hero.brain.match_type = "street"
			# Softened up already, so the clip doesn't run all night.
			for w in story.crew:
				w.percent = 70.0
			while story.phase == StoryMode.Phase.FIGHT:
				await wait(30)
				for w in story.crew:
					w.percent = maxf(w.percent, 70.0)
		2:
			# Cole goes for the gun; Hank just brawls, so Cole gets there.
			var b := StoryChapter2.GunBrain.new("hard")
			b.gun = story.gun
			b.match_type = "standard"
			story.hero.brain = b
			story.hank.brain = CpuBrain.new("easy")
			story.hank.brain.match_type = "standard"
			# Once Cole has the gun, Hank gets dazed now and then, so Cole
			# gets a few seconds to load it (a player would back off).
			while story.phase == StoryMode.Phase.FIGHT:
				await wait(30)
				var gun: Item = story.gun
				if gun.holder == story.hero and not gun.loaded and story.hank.can_be_dazed():
					story.hank.state = Wrestler.State.DIZZY
					story.hank._stun_left = 3.6
		3:
			story.hero.brain = CpuBrain.new("hard")
			story.hero.brain.match_type = "standard"
			while story.phase == StoryMode.Phase.FIGHT:
				await wait(30)
				story.hustle.percent = maxf(story.hustle.percent, 90.0)
		_:
			# The Road to Rasslemadness: a CPU Cole brawls for a bit, then the
			# match is won for him (playing every scene in the middle on the way).
			story.hero.brain = CpuBrain.new("hard")
			story.hero.brain.match_type = story.match_type()
			story.hero.rope_break_speed = 1e9  # (The clip's Cole doesn't go over the top.)
			story.hero.percent_changed.connect(func(p: float):
				if p > 90.0:
					story.hero.percent = 60.0)  # ...or get beaten.
			await wait(fight_frames)
			if story.phase == StoryMode.Phase.FIGHT:
				story.cheat_to_win()
	while story.phase == StoryMode.Phase.FIGHT:
		await wait(1)
	while story.phase != StoryMode.Phase.DONE:
		await wait(1)
	await wait(150)
	quit()
