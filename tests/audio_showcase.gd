extends SceneTree
# A recording of the sound in action: the menu, character select (each
# wrestler's entrance theme, the announcer calling names), then a CPU vs CPU
# match with the crowd, the announcer and the winner's music. Record with:
#   godot --write-movie /full/path/audio.avi --fixed-fps 30 -s tests/audio_showcase.gd

var settings
var audio

func seconds(t: float) -> void:
	await create_timer(t).timeout

func _initialize() -> void:
	settings = root.get_node_or_null("GameSettings")
	if settings == null:
		settings = load("res://scripts/game_settings.gd").new()
		settings.name = "GameSettings"
		root.add_child(settings)
	audio = root.get_node_or_null("Audio")
	if audio == null:
		audio = load("res://scripts/audio.gd").new()
		audio.name = "Audio"
		root.add_child(audio)
	_run()

func _run() -> void:
	var menu = load("res://scenes/menu.tscn").instantiate()
	root.add_child(menu)
	await seconds(3.0)
	menu.queue_free()

	settings.mode = settings.Mode.VS
	settings.slots[0] = "Human"; settings.slots[1] = "CPU Hard"
	settings.stocks = 2
	settings.characters[0] = "hank"
	var select = load("res://scenes/character_select.tscn").instantiate()
	select.match_scene = ""
	root.add_child(select)
	await seconds(2.6)
	for i in 3:  # Hank -> Duke -> Rayo -> Boulder, a taste of each theme.
		select._move(0, 1)  # (Same as pressing right; direct, so it's reliable while recording.)
		await seconds(2.6)
	select._pick(0)
	select._pick(1)  # The CPU stays on Random.
	await seconds(2.4)
	select.queue_free()

	# Both CPUs, so the match plays itself.
	settings.slots[0] = "CPU Hard"
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var t := 0.0
	while not main._game_over and t < 80.0:
		await seconds(0.5)
		t += 0.5
	await seconds(10.0)  # The bell, the announcer and the winner's music.
	quit()
