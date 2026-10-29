extends SceneTree
# Create a Wrestler with a controller: the focus survives tab changes, a
# trigger or stick push steps once, rows that appear can be reached, the
# on-screen keyboard types names, and B asks before throwing work away. Run:
#   godot --headless -s tests/creator_pad_test.gd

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

## Push a stick or trigger smoothly to the end, then let go.
func push(axis: int, to: float) -> void:
	for v in [0.2, 0.4, 0.55, 0.7, 0.85, 1.0, 1.0, 0.6, 0.3, 0.0]:
		var e := InputEventJoypadMotion.new()
		e.device = 0
		e.axis = axis
		e.axis_value = v * to
		Input.parse_input_event(e)
		await wait(1)

func focused() -> Control:
	return root.gui_get_focus_owner()

func _initialize() -> void:
	Roster.use_save_file("user://test_pad_wrestlers.json")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Roster.save_path))
	Roster.reload_saves()
	c = load("res://scenes/creator.tscn").instantiate()
	root.add_child(c)
	_run()

func _run() -> void:
	await wait(3)
	check(focused() == c._who_button, "starts on who's being edited")

	# Down to the name box; A opens the on-screen keyboard.
	await button(JOY_BUTTON_DPAD_DOWN)
	var name_box := focused()
	check(name_box is LineEdit and name_box == c._name_edit, "down goes to the name box")
	await button(JOY_BUTTON_A)
	check(c._keyboard != null and focused() is Button and c._keyboard.is_ancestor_of(focused()), "A on it opens the keyboard")
	for i in 40:
		await button(JOY_BUTTON_X)  # Clear it.
	check(c._name_edit.text == "", "X deletes")
	# Type "Ox": O is the 9th key on the Q row, X the 2nd on the Z row.
	for i in 8:
		await button(JOY_BUTTON_DPAD_RIGHT)
	await button(JOY_BUTTON_A)
	await button(JOY_BUTTON_DPAD_DOWN)
	await button(JOY_BUTTON_DPAD_DOWN)
	for i in 7:
		await button(JOY_BUTTON_DPAD_LEFT)
	await button(JOY_BUTTON_A)
	await button(JOY_BUTTON_Y)
	check(c._name_edit.text == "Ox " and c.entry["name"] == "Ox ", "typed a name, capital first (%s)" % c._name_edit.text)
	await button(JOY_BUTTON_B)
	check(c._keyboard == null and focused() == c._name_edit and c.is_inside_tree(), "B closes the keyboard, not the editor")

	# Shoulders change the tab and the focus moves to its first row.
	await button(JOY_BUTTON_DPAD_DOWN)
	await button(JOY_BUTTON_RIGHT_SHOULDER)
	check(c._tab == 1, "RB: next tab")
	check(focused() != null and c._rows.is_ancestor_of(focused()), "the focus stays in the rows (%s)" % focused())
	await push(JOY_AXIS_TRIGGER_RIGHT, 1.0)  # RT: on a tab, LT: back one.
	check(c._tab == 2, "a trigger pull moves one tab (%d)" % c._tab)
	await push(JOY_AXIS_TRIGGER_LEFT, 1.0)
	await push(JOY_AXIS_TRIGGER_LEFT, 1.0)
	check(c._tab == 0, "LT goes back (%d)" % c._tab)
	await push(JOY_AXIS_TRIGGER_LEFT, 1.0)
	check(c._tab == 4, "another wraps round to the last (%d)" % c._tab)
	await button(JOY_BUTTON_RIGHT_SHOULDER)
	await button(JOY_BUTTON_RIGHT_SHOULDER)
	check(c._tab == 1, "RB twice: Gear (%d)" % c._tab)

	# Gear: no mask, so no mask color row; put a mask on and it's reachable.
	c._set_head("")
	c._refresh()
	var head: Control = c._row_controls()[3]  # "On the head", under the three outfit rows.
	head.grab_focus()
	await wait(1)
	var before: String = c._head()
	await push(JOY_AXIS_LEFT_X, 1.0)
	check(c._head() == "mask" and before == "", "one stick push: one step (no mask -> mask)")
	await button(JOY_BUTTON_DPAD_DOWN)
	check(focused() != null and focused().text.contains(c._color_name("head_color", c.PALETTE)), "down reaches the new mask color row (%s)" % focused().text)

	# Rows that build again (a new signature renames it) keep the focus.
	c._show_tab(3)
	await wait(1)
	var sig: Control = c._row_controls()[3]
	sig.grab_focus()
	await button(JOY_BUTTON_DPAD_RIGHT)
	check(focused() == c._row_controls()[3], "the signature row keeps the focus after it changes")

	# Switching who's edited fills the name box with their name.
	c._show_tab(0)
	c._who_button.grab_focus()
	await wait(1)
	await button(JOY_BUTTON_DPAD_LEFT)
	check(c._name_edit.text == Roster.info(c.editing)["name"], "the name box shows who's being edited (%s)" % c._name_edit.text)

	# Back with unsaved changes asks first.
	await button(JOY_BUTTON_DPAD_DOWN)
	await button(JOY_BUTTON_DPAD_DOWN)
	await button(JOY_BUTTON_DPAD_DOWN)
	await button(JOY_BUTTON_DPAD_DOWN)
	await button(JOY_BUTTON_A)  # Random name.
	check(c._unsaved, "a change is unsaved")
	await button(JOY_BUTTON_B)
	check(c.is_inside_tree() and c._confirm_back and c._status.text.begins_with("Not saved"), "B with unsaved changes asks first")
	c.save()
	check(not c._unsaved, "saved")

	DirAccess.remove_absolute(ProjectSettings.globalize_path(Roster.save_path))
	print("\n%d failed" % fails if fails else "\nAll controller tests passed")
	quit(1 if fails else 0)
