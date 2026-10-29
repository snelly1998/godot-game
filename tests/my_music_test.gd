extends SceneTree
# Your own entrance music (MyMusic): importing an MP3, picking it in Create a
# Wrestler for a built-in and a made-up wrestler, saving it, and the entrance
# playing it. Run with:
#   godot --headless -s tests/my_music_test.gd

var fails := 0
var settings

func wait(frames: int) -> void:
	for i in frames:
		await process_frame

func check(cond: bool, what: String) -> void:
	print(("PASS " if cond else "FAIL ") + what)
	if not cond: fails += 1

func _initialize() -> void:
	settings = root.get_node_or_null("GameSettings")
	if settings == null:
		settings = load("res://scripts/game_settings.gd").new()
		settings.name = "GameSettings"
		root.add_child(settings)
	_run()

func _run() -> void:
	Roster.use_save_file("user://test_music_wrestlers.json")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Roster.save_path))
	Roster.reload_saves()
	var had: Array = MyMusic.songs()
	var audio = root.get_node_or_null("Audio")

	# Import an MP3 from anywhere on disk: it's copied into the game.
	var source := ProjectSettings.globalize_path("res://tests/data/test_song.mp3")
	var song := MyMusic.import_file(source)
	check(song.begins_with(MyMusic.SONG_DIR) and song.ends_with(".mp3") and FileAccess.file_exists(song), "the MP3 is copied in (%s)" % song)
	var s := MyMusic.stream(song)
	check(s is AudioStreamMP3 and s.get_length() > 3.0 and s.loop, "it plays, looping (%.1f s)" % (s.get_length() if s else 0.0))
	check(MyMusic.import_file(source) == song, "importing the same song again reuses the copy")
	check(MyMusic.songs().has(song) and MyMusic.song_name(song) == "test song", "it's on the list as \"test song\"")
	check(MyMusic.import_file(ProjectSettings.globalize_path("res://README.md")) == "", "a file that isn't music is turned down")
	check(MyMusic.import_file("/no/such/file.mp3") == "", "a missing file is turned down")
	var odd := MyMusic.import_bytes("no extension", FileAccess.get_file_as_bytes(source))
	check(odd == song, "a song with no .mp3 on the end is still found to be an MP3")

	# Give it to a built-in in Create a Wrestler.
	var maker = load("res://scenes/creator.tscn").instantiate()
	root.add_child(maker)
	await wait(2)
	maker.open("hank")
	maker._show_tab(4)
	var steps := 0
	while maker.entry["theme"] != song and steps < 200:
		maker._step_theme(1)
		steps += 1
	check(maker.entry["theme"] == song, "the Music row goes on to your songs")
	check(maker._theme_label() == "Your song: test song", "and says so")
	if audio:
		check(audio.music_playing() == song, "and plays it")
	maker._changed()
	maker.save()
	check(Roster.theme("hank") == song, "Hank's music is the song")
	Roster.reload_saves()
	check(Roster.theme("hank") == song, "still, after loading the saves again")
	check(Roster.theme("duke") == "theme_duke", "nobody else's music changes")

	# And to a made-up wrestler.
	maker.open("")
	maker.entry["name"] = "Test Jukebox"
	maker.entry["theme"] = song
	var id: String = maker.save()
	maker.queue_free()
	await wait(2)
	check(Roster.theme(id) == song, "a made-up wrestler can have it too")

	# The entrance plays it.
	settings.mode = settings.Mode.VS
	settings.slots = ["Human", "CPU Normal", "Off", "Off"] as Array[String]
	settings.characters[0] = id
	settings.characters[1] = "digger"
	settings.entrances = true
	settings.match_type = "standard"
	settings.entrance_pending = true
	var main = load("res://scenes/main.tscn").instantiate()
	main.items_enabled = false
	root.add_child(main)
	await wait(3)
	check(main.entrance != null, "the entrance plays")
	var heard := false
	var t := 0.0
	while t < 12.0 and not heard:
		await process_frame
		t += root.get_process_delta_time()
		heard = audio != null and audio.music_playing() == song
	check(heard, "to the imported song")
	if main.entrance:
		main.entrance.skip(true)
	main.queue_free()
	await wait(3)

	# Delete the song: they go back to a theme that's there.
	MyMusic.remove(song)
	check(not FileAccess.file_exists(song), "the song can be deleted")
	check(Roster.theme("hank") == "theme_hank" and Roster.theme(id) == "theme_hank", "then they get a built-in theme back")
	for f in MyMusic.songs():
		if not had.has(f):
			MyMusic.remove(f)

	DirAccess.remove_absolute(ProjectSettings.globalize_path(Roster.save_path))
	print("All my music tests passed" if fails == 0 else "%d FAILED" % fails)
	quit(1 if fails else 0)
