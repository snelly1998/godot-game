extends SceneTree
# Create a Wrestler's move preview: picking the Signature or Finisher row
# (controller, keys, mouse or a tap) plays that move on the dummy, changing
# it plays the new one, other rows stop it, and every signature and finisher
# plays through. Run with:
#   godot --headless -s tests/move_preview_test.gd

var fails := 0
var c

func wait(frames: int) -> void:
	for i in frames:
		await process_frame

func check(cond: bool, what: String) -> void:
	print(("PASS " if cond else "FAIL ") + what)
	if not cond: fails += 1

func button(index: int) -> void:
	for pressed in [true, false]:
		var e := InputEventJoypadButton.new()
		e.device = 0
		e.button_index = index
		e.pressed = pressed
		Input.parse_input_event(e)
		await wait(2)

func row(label: String) -> Control:
	for r in c._rows.get_children():
		if r.get_child_count() > 1 and r.get_child(0) is Label and r.get_child(0).text == label:
			return r.get_child(1)
	return null

func _initialize() -> void:
	Roster.use_save_file("user://test_preview_wrestlers.json")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Roster.save_path))
	Roster.reload_saves()
	c = load("res://scenes/creator.tscn").instantiate()
	root.add_child(c)
	_run()

func _run() -> void:
	await wait(3)
	var mp: MovePreview = c._move_preview
	check(not mp.playing() and c._preview.visible, "starts posing, no move playing")
	c._show_tab(c.TABS.find("Moves"))
	await wait(2)
	check(not mp.playing(), "the Moves tab alone doesn't start one")

	# Down to the Signature row with the d-pad: it plays.
	row("Signature").grab_focus()
	await wait(2)
	check(mp.playing() and mp.show_data == Signatures.TIMELINES[c.entry["signature"]], "Signature row picked: the signature plays")
	check(mp.title.begins_with("SIGNATURE"), "titled as the signature (%s)" % mp.title)
	await wait(1)
	check(not c._preview.visible, "the posing wrestler steps aside")
	var old: String = c.entry["signature"]
	await button(JOY_BUTTON_DPAD_RIGHT)
	check(c.entry["signature"] != old and mp.show_data == Signatures.TIMELINES[c.entry["signature"]] and mp.time < 0.2,
			"Right on it: the next signature plays from the start")

	# The Finisher row.
	row("Finisher").grab_focus()
	await wait(2)
	check(mp.playing() and mp.show_data == Finishers.TIMELINES[c.entry["finisher"]], "Finisher row picked: the finisher plays")
	old = c.entry["finisher"]
	row("Finisher").pressed.emit()  # A click or a tap steps it on.
	await wait(2)
	check(c.entry["finisher"] != old and mp.show_data == Finishers.TIMELINES[c.entry["finisher"]], "a tap picks the next finisher and plays it")

	# It plays, loops, and stops on another row.
	var start: float = mp.time
	await wait(20)
	check(mp.time > start, "time moves on")
	row("Fights like").grab_focus()
	await wait(2)
	check(not mp.playing() and c._preview.visible, "another row: back to posing")
	row("Finisher").grab_focus()
	await wait(2)
	c._show_tab(0)
	await wait(2)
	check(not mp.playing(), "changing tabs stops it")

	# Every signature and finisher plays through to its end and loops.
	var bad: Array[String] = []
	for list in [Signatures.TIMELINES, Finishers.TIMELINES]:
		for id in list:
			mp.play(list[id], id)
			var loops := 0
			var last := mp.time
			for i in 600:
				mp._process(1.0 / 30.0)
				if mp.time < last:
					loops += 1
					break
				last = mp.time
			var inside: bool = mp._figures["attacker"].texture != null and mp._figures["victim"].texture != null
			if loops == 0 or not inside:
				bad.append(id)
	mp.stop()
	check(bad.is_empty(), "every signature and finisher plays and loops %s" % str(bad))

	c.queue_free()
	await wait(2)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Roster.save_path))
	print("\n%d failed" % fails if fails else "\nAll move preview tests passed")
	quit(1 if fails else 0)
