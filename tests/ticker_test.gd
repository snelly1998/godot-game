extends SceneTree
# The match ticker (scripts/match_ticker.gd): small callouts bottom left,
# big text only for the big moments. Run from this folder with:
#   godot --headless --fixed-fps 60 -s tests/ticker_test.gd

var fails := 0
var settings

func wait(frames: int) -> void:
	for i in frames:
		await physics_frame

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
	settings.mode = settings.Mode.VS
	settings.match_type = "standard"
	settings.managers_on = false
	settings.interference = 0
	for i in 4:
		settings.slots[i] = ["Human", "Human", "Off", "Off"][i]
	var main = load("res://scenes/main.tscn").instantiate()
	main.items_enabled = false
	root.add_child(main)
	while not main._started:
		await wait(1)
	await wait(60)
	var p1: Wrestler = main.wrestlers[0]
	var ticker: MatchTicker = main.ticker

	# Small callouts go on the ticker, not the middle of the screen.
	p1.rope_break.emit()
	await wait(2)
	check(ticker.texts().has("ROPE BREAK!") and not main.message.visible, "a rope break goes on the ticker (%s)" % [ticker.texts()])
	check(main.last_message == "ROPE BREAK!", "last_message still says what was shown")

	# Never more than three lines; the same line twice is one line.
	for text in ["ONE THING!", "ANOTHER!", "AND ANOTHER!", "ONE MORE!", "ONE MORE!"]:
		main._show_message(text, 1.0)
	await wait(2)
	check(ticker.texts().size() == MatchTicker.MAX_LINES, "capped at %d lines (%s)" % [MatchTicker.MAX_LINES, ticker.texts()])
	check(ticker.texts().count("ONE MORE!") == 1 and ticker.texts()[-1] == "ONE MORE!", "no repeats, newest at the bottom")

	# Keyed lines replace each other.
	for n in [1, 2, 3]:
		main._show_message("%d!" % n, 0.5, "corner", "THE REF'S COUNT: %d" % n)
	await wait(2)
	var counts: Array = ticker.texts().filter(func(t: String) -> bool: return t.begins_with("THE REF'S COUNT"))
	check(counts == ["THE REF'S COUNT: 3"], "the ref's count stays on one line (%s)" % [counts])

	# Lines fade out on their own.
	await wait(60 * 4)
	check(ticker.texts().is_empty(), "the ticker empties itself (%s)" % [ticker.texts()])

	# The cover goes once the count starts; a near fall is big.
	p1.pin_started.emit()
	await wait(2)
	check(ticker.texts().has("COVER!"), "COVER! on the ticker")
	p1.pin_count.emit(2)
	await wait(2)
	check(not ticker.texts().has("COVER!") and main.message.visible and main.message.text == "2!", "the count is big, and the cover line goes")
	p1.set_meta("pin_count", 2)
	p1.kicked_out.emit()
	await wait(2)
	check(main.message.visible and main.message.text == "KICK OUT!", "a kick out at 2 is big")
	await wait(90)
	p1.set_meta("pin_count", 0)
	p1.kicked_out.emit()
	await wait(2)
	check(ticker.texts().has("KICK OUT!"), "an early kick out is just a ticker line")

	# Said during a finisher's cut-scene: it waits until the bars go.
	main.arena.camera.cinematic = true
	main._show_message("SALT IN THE EYES!", 1.0)
	await wait(2)
	check(not ticker.texts().has("SALT IN THE EYES!"), "nothing on the ticker during a cut-scene")
	main.arena.camera.cinematic = false
	await wait(2)
	check(ticker.texts().has("SALT IN THE EYES!"), "...it shows once it's over")

	# The result clears the ticker.
	main._show_message("HANK WINS!")
	await wait(2)
	check(ticker.texts().is_empty() and main.message.visible, "the result gets the screen to itself")

	print("ALL PASS" if fails == 0 else "%d FAILED" % fails)
	quit(1 if fails else 0)
