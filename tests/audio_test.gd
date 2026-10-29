extends SceneTree
# Sound: every sound the scripts ask for exists, and the Audio autoload
# (crowd, announcer, music) behaves. Run from this folder with:
#   godot --headless -s tests/audio_test.gd

var fails := 0
var audio

func wait(frames: int) -> void:
	for i in frames:
		await process_frame

func seconds(t: float) -> void:
	await create_timer(t).timeout

func check(cond: bool, what: String) -> void:
	print(("PASS " if cond else "FAIL ") + what)
	if not cond: fails += 1

func _initialize() -> void:
	audio = root.get_node_or_null("Audio")
	if audio == null:
		audio = load("res://scripts/audio.gd").new()
		audio.name = "Audio"
		root.add_child(audio)
	if root.get_node_or_null("GameSettings") == null:
		var gs = load("res://scripts/game_settings.gd").new()
		gs.name = "GameSettings"
		root.add_child(gs)
	_run()

## Every quoted name passed to play()/announce()/crowd()/play_music() in the
## scripts, so a typo or a missing file fails here instead of going silent.
func _names_in_scripts() -> Dictionary:
	var found := {"sfx": {}, "voice": {}, "crowd": {}, "music": {}}
	var calls := {"play": "sfx", "_play": "sfx", "announce": "voice", "_line": "voice", "crowd": "crowd", "play_music": "music"}
	var re := RegEx.new()
	re.compile("\\b(_?play|announce|_line|crowd|play_music)\\(\"([a-z0-9_]+)\"")
	var dir := DirAccess.open("res://scripts")
	for f in dir.get_files():
		if not f.ends_with(".gd"):
			continue
		var src := FileAccess.get_file_as_string("res://scripts/" + f)
		for m in re.search_all(src):
			if m.get_string(2).ends_with("_"):
				continue  # Built up in code ("whoosh_" + size): listed below.
			found[calls[m.get_string(1)]][m.get_string(2)] = f
	var ma = load("res://scripts/match_audio.gd")
	for line in ma.MESSAGE_LINES.values():
		found["voice"][line] = "match_audio.gd"
	for size in ["light", "medium", "heavy"]:
		found["sfx"]["whoosh_" + size] = "match_audio.gd"
	for id in Roster.ORDER:
		found["voice"]["name_" + id] = "roster"
		found["music"]["theme_" + id] = "roster"
	for line in ["game", "winner", "ko", "last_stock", "meter_full", "signature", "finisher", "finisher_hit",
			"cover", "kick_out", "submission", "tapped", "reversal", "one", "two", "three"]:
		found["voice"][line] = "match_audio.gd"
	return found

func _run() -> void:
	await wait(1)  # Let Audio's _ready() run.
	# --- Every sound exists ---
	var names := _names_in_scripts()
	var dirs := {"sfx": [audio.SFX_DIR, ".wav"], "voice": [audio.VOICE_DIR, ".ogg"],
			"crowd": [audio.CROWD_DIR, ".ogg"], "music": [audio.MUSIC_DIR, ".ogg"]}
	var missing: Array[String] = []
	var count := 0
	for kind in names:
		for sound in names[kind]:
			count += 1
			var d: Array = dirs[kind]
			var ok: bool = audio._pick(d[0], sound, d[1]) != null if kind != "music" else ResourceLoader.exists(d[0] + sound + d[1])
			if not ok:
				missing.append("%s/%s (used in %s)" % [kind, sound, names[kind][sound]])
	check(missing.is_empty(), "all %d sounds the scripts use exist %s" % [count, missing])
	check(count > 40, "found the sound calls in the scripts (%d)" % count)
	check(audio._pick(audio.SFX_DIR, "hit_heavy", ".wav") != null and audio._streams[audio.SFX_DIR + "hit_heavy"].size() == 3,
			"variants are found (hit_heavy_1.._3)")
	for bus in ["Music", "SFX", "Crowd", "Voice"]:
		check(AudioServer.get_bus_index(bus) >= 0, "bus %s exists" % bus)

	# --- Effects ---
	audio.play("hit_light", Vector2(300, 400))
	await wait(1)
	var playing := 0
	for p in audio._sfx_players:
		if p.playing: playing += 1
	check(playing == 1, "a positioned sound effect plays (%d)" % playing)
	audio.play("hit_light", Vector2(300, 400))
	await wait(1)
	playing = 0
	for p in audio._sfx_players:
		if p.playing: playing += 1
	check(playing == 1, "the same sound twice in one frame only plays once")

	# --- Announcer (off for now; switched on here to test it) ---
	audio.announce("three")
	check(not audio._voice.playing, "the announcer is off by default")
	audio.announcer_on = true
	audio.announce("three")
	audio.announce("two")
	audio.announce("one")
	check(audio._voice.playing and audio._voice_queue.size() == 1, "announcer: one line plays, one waits, extras are dropped")
	audio.announce("go", 5)
	check(audio._voice_queue.is_empty() and audio._voice_priority == 5, "a more important line cuts in")
	audio.announce_sequence(["game", "winner", "name_hank"])
	check(audio._voice_queue.size() == 2, "a sequence queues up its lines")
	await seconds(0.4)
	check(audio._duck > 0.5, "music and crowd duck under the announcer (%.2f)" % audio._duck)

	# --- Crowd ---
	audio.crowd_start()
	audio.heat = 0.0
	await seconds(0.6)
	var bed: float = audio._crowd_loops["bed"].volume_db
	var hype: float = audio._crowd_loops["hype"].volume_db
	check(audio._crowd_loops["bed"].playing and bed > hype + 20.0, "calm crowd: murmuring, no cheering (bed %.0f dB, hype %.0f dB)" % [bed, hype])
	audio.heat = 1.0
	await seconds(1.2)
	hype = audio._crowd_loops["hype"].volume_db
	var chant: float = audio._crowd_loops["chant"].volume_db
	check(hype > -12.0 and chant > -16.0, "hot crowd: cheering and chanting (hype %.0f dB, chant %.0f dB)" % [hype, chant])
	var before: int = audio.get_child_count()
	audio.crowd("pop")
	check(audio.get_child_count() == before + 1, "a crowd pop plays")
	audio.crowd_stop()
	await seconds(2.0)
	check(not audio._crowd_on, "the crowd fades out after a match")

	# --- Music ---
	audio.play_music("theme_menu")
	await wait(2)
	audio.play_music("theme_hank")
	await wait(2)
	check(audio.music_playing() == "theme_hank" and audio._music[audio._music_on].playing, "music switches tracks")
	check(audio._music[audio._music_on].stream.loop, "music loops")
	audio.play_music("theme_hank")
	check(audio.music_playing() == "theme_hank", "asking for the same track again keeps it going")

	# --- Menu music: a shuffle of entrance themes ---
	var themes: Array = audio.menu_themes()
	check(themes.size() >= 40 and "theme_hank" in themes and not "theme_menu" in themes, "menu shuffle has every entrance theme (%d)" % themes.size())
	audio.menu_music = "themes"
	audio.play_menu_music()
	var first: String = audio.music_playing()
	check(first in themes and audio._menu_shuffle, "menus play an entrance theme (%s)" % first)
	audio.play_menu_music()
	check(audio.music_playing() == first, "another menu keeps the same theme going")
	audio._menu_left = 0.0
	await wait(2)
	check(audio.music_playing() != first and audio.music_playing() in themes, "the shuffle moves on to another theme")
	await seconds(1.0)
	check(audio._music[audio._music_on].volume_db < -2.0, "menu themes sit a bit quieter (%.1f dB)" % audio._music[audio._music_on].volume_db)
	audio.play_music("theme_duke")
	check(not audio._menu_shuffle, "a wrestler's own theme (character select) stops the shuffle")
	audio.menu_music = "menu"
	audio.play_menu_music()
	check(audio.music_playing() == "theme_menu", "Menu Music: Menu Song plays the old menu song")
	audio.menu_music = "off"
	audio.play_menu_music()
	check(audio.music_playing() == "", "Menu Music: Off is silent")
	audio.menu_music = "themes"

	# --- A match wires it all up ---
	var gs = root.get_node("GameSettings")
	gs.mode = gs.Mode.VS
	gs.slots[0] = "CPU Hard"; gs.slots[1] = "CPU Hard"
	var main = load("res://scenes/main.tscn").instantiate()
	main.items_enabled = false
	root.add_child(main)
	await wait(3)
	var ma: Node = null
	for c in main.get_children():
		if c is MatchAudio: ma = c
	check(ma != null, "the match has a MatchAudio")
	check(audio._crowd_on and audio._crowd_target_volume > 0.9, "the crowd starts with the match")
	check(audio.music_playing() == "", "menu music stops for the match")
	audio._voice.stop(); audio._voice_queue.clear()
	await seconds(2.2)  # The countdown.
	check(main.p1.can_act, "countdown done")
	var heat_before: float = ma._action_heat
	main.p2.receive_hit(main.p1.MOVES["lariat"], main.p1)
	check(ma._action_heat > heat_before, "a big hit gets the crowd going (%.2f -> %.2f)" % [heat_before, ma._action_heat])
	audio._voice.stop(); audio._voice_queue.clear()
	main.p1.pin_count.emit(2)
	check(audio._voice.playing and audio._voice.stream == load("res://audio/voice/two.ogg"), "the pin count is called out")
	main.p2.kicked_out.emit()
	check(audio._voice.stream == load("res://audio/voice/kick_out.ogg"), "a kick out cuts in")
	main.p2.stocks = 1  # Pin them on their last stock to end the match.
	main.p1.last_victim = main.p2
	main.p1.pin_won.emit()
	await seconds(2.4)
	check(ma._game_over and audio._voice.stream in [load("res://audio/voice/game.ogg"), load("res://audio/voice/winner.ogg")],
			"a 3-count gets the winner announcement")
	audio.announcer_on = false
	main.queue_free()
	await wait(2)

	print("\n%s" % ("ALL PASSED" if fails == 0 else "%d FAILED" % fails))
	quit(fails)
