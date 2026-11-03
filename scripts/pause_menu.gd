class_name PauseMenu
extends CanvasLayer
## The pause menu (Esc, P, or Start/Back on a controller), in every mode.
##  - Resume, restart, quit to the menu.
##  - Move list: every move the wrestler has, with your own buttons, and a
##    looping preview that draws the hitboxes over the move.
##  - Instant replay of the last few seconds (scripts/replay.gd).
##  - Hitboxes on/off in the match itself.
##  - Training only: drop a steel chair, table or ladder in front of you,
##    clear them away, turn the random drops off, reset the bag.
##
## main.gd makes one of these and calls setup(). It keeps running while the
## game is paused (process_mode ALWAYS); the match underneath doesn't.

const ROW_H := 34.0
const MAX_DROPPED := 6   ## Training: dropping more than this clears the oldest.

## Every move, as [name, input, preview, move, description]. In the input,
## {attack} and friends become "Strike [J]" (with that player's real buttons).
## The preview is what plays on the right (see MoveListPreview): "strike",
## "air" (a strike that starts in the air), "chair", "throw", "air_throw",
## "signature", "finisher", "pin", "submission", "ground_hold", "pull_up", or "" for none.
const MOVE_LIST := [
	["STRIKES", [
		["Jab", "{attack}", "strike", "jab", "Quick forearm. Weak, but the fastest thing you have."],
		["Combo: Hook", "{attack} again during a jab", "strike", "hook", "The second hit of the string. Lunges in after them."],
		["Combo Finisher", "{attack} a third time", "strike", "combo_ender", "Ends the string and sends them off, but it's slow to recover: miss and you're open."],
		["Big Boot", "Side + {attack}", "strike", "big_boot", "A boot to the face. More reach than the jab."],
		["Headbutt", "Up + {attack}", "strike", "headbutt", "Pops them up. Starts combos and stops jumpers."],
		["Leg Sweep", "Down + {attack}", "strike", "leg_sweep", "Kicks their legs out: they land flat on their back."],
		["Lariat", "{heavy}", "strike", "lariat", "Charge forward with a clothesline."],
		["Spear", "Side + {heavy}", "strike", "spear", "A charging tackle across the ring."],
		["Uppercut", "Up + {heavy}", "strike", "uppercut", "Launches straight up."],
		["Stomp", "Down + {heavy}", "strike", "stomp", "Hits whoever is lying at your feet."],
	]],
	["DEFENSE", [
		["Block", "Hold {shield}", "", "", "Blocks strikes (not grabs). The shield shrinks while held and when hit; if it breaks you're dizzy."],
		["Parry", "Tap {shield} just as a strike lands", "", "", "No damage, and they reel: a free hit. Tap too early and you're off balance for a moment. Finishers can't be parried."],
		["Roll", "Hold {shield}, then push a side", "", "", "Roll away, untouchable at first. The end of it is open, so don't spam it."],
		["Spot Dodge", "Hold {shield}, then push Down", "", "", "Duck it on the spot, untouchable for a moment."],
		["Air Dodge", "Knocked into the air: {shield}", "", "", "Twist out of a juggle and land on your feet. Once per trip into the air."],
		["Reverse a Grab", "Press {grab} right as they grab you", "", "", "Turn it around: you're the one holding them."],
		["Reverse a Throw", "Press the same button as their throw, right as it starts", "", "", "You throw them instead. One guess, and mashing doesn't count. Finishers and air throws can't be reversed. Pause: Reversal Prompts shows the button."],
		["Get-up Kick", "Getting up: {heavy}", "strike", "getup_kick", "Kick out from the mat as you rise to clear them off you. Slow to recover if they block it."],
		["Get-up Roll", "Getting up: hold {shield} + a side", "", "", "Roll away as you rise instead of standing up groggy in front of them."],
		["Stay Down", "Down on the mat: hold {shield}", "", "", "Lie still a little longer (up to 2 seconds) and pick your moment to get up."],
	]],
	["BODY DAMAGE", [
		["Head, Body, Legs", "Every hit lands on one", "", "", "The figure by your % shows each part: white, then yellow, then red. A worn part takes more damage."],
		["Work the Legs", "Leg sweeps, ground strikes at their legs, leg holds", "", "", "They limp: slower walking and running, lower jumps. Figure Four, Sharpshooter and Ankle Lock hurt more."],
		["Work the Body", "Suplexes, slams, spears, stomps, elbow drops", "", "", "A bad back keeps them down longer after every knockdown."],
		["Work the Head", "Strikes to the head, DDTs, piledrivers, crossfaces", "", "", "Hits stun them longer, and they get up groggy sooner."],
		["Pay It Off", "A hold or finisher on the worn part", "", "", "Harder to escape and quicker to tap; a finisher there is harder to kick out of."],
	]],
	["OFF THE ROPES", [
		["Running Spear", "Double-tap (or hold {run}) to run off the ropes, then {attack}", "strike", "running_spear", "A low tackle as you come off the ropes."],
		["Running Lariat", "Double-tap (or hold {run}) to run off the ropes, then {heavy}", "strike", "running_lariat", "Hits like a truck."],
		["Rebound", "Run into the ropes", "", "", "They sling you back faster, and a running lariat or spear off them hits harder."],
		["Springboard", "Push into the ropes + {jump}", "", "", "The ropes stretch, then fling you off them, high enough for a dive. Tap {jump} for a lower one."],
		["Springboard Crossbody", "Push into the ropes + {attack}", "", "", "Fly off the ropes and land across them: they go down."],
		["Springboard Moonsault", "Push into the ropes + {heavy}", "", "", "A backflip off the ropes onto them."],
		["450 Splash", "Push into the ropes + {heavy}, them lying down", "", "", "A flip and a half off the ropes onto someone on the mat."],
		["Springboard Cutter", "Push into the ropes + {grab}", "", "", "Catch their head in mid-air and drive them face first into the mat."],
		["Dive to the Outside", "Push into the ropes + {attack} or {heavy}, them on the floor outside", "", "", "Up on the top rope and over it, onto them."],
		["Off a Run", "Run at the ropes, away from them, + {attack}, {heavy} or {grab}", "", "", "Bounce off the ropes straight into a springboard move."],
		["Climb", "Walk into a corner, or {jump} next to a ladder", "", "", "Climb the ladder or the turnbuckle, then jump off. Higher dives hit harder."],
	]],
	["IN THE AIR", [
		["Short Hop", "Tap {jump} (hold it for a full jump)", "", "", "A quick little hop. Air attacks come out low and fast."],
		["Flying Elbow", "In the air: {attack}", "air", "flying_elbow", "Elbow first, straight ahead."],
		["Elbow Drop", "In the air: Down + {attack}", "air", "elbow_drop", "Dive down. Spikes people below and hits them while they're down."],
		["Dropkick", "In the air: {heavy}", "air", "dropkick", "Both feet forward."],
		["Rising Knee", "In the air: Up + {heavy}", "air", "rising_knee", "A big boost upward. Your way back to the ring, once per jump."],
		["Leg Drop", "In the air: Down + {heavy}", "air", "leg_drop", "A slower, harder elbow drop."],
	]],
	["GRABS AND THROWS", [
		["Grab", "{grab}", "strike", "grab", "Goes straight through a shield. Then pick a throw."],
		["Lock-up", "Both {grab} at the same time", "", "", "Collar and elbow. Mash to shove them back: win it and you've got hold of them."],
		["Roll-up", "Down + {grab} on someone open (stunned, whiffed, taunting, back turned)", "", "", "Roll them into a pin out of nowhere. Easy to kick out of unless they're hurt."],
		["Roll-up Reversal", "Hold Down as you reverse a grab or throw", "", "", "Turn it around straight into a roll-up."],
		["Drag", "Grab, then walk", "", "", "Drag them around. The more hurt (or dizzy) they are, the longer you can hang on."],
		["German Suplex", "Grab, then {attack}", "throw", "german_suplex", "Over your head: they land on their back behind you."],
		["DDT", "Grab, then {heavy}", "throw", "ddt", "Spike them head first. They stay down longest."],
		["Aim a Throw", "Grab, then hold a direction + a throw", "throw", "german_suplex", "8 ways: it lands where you point. You turn round with them first if you have to."],
		["Irish Whip", "Grab, then {grab}", "throw", "irish_whip", "Fling them into the ropes, then meet them coming back."],
		["Whip Any Way", "Grab, then a direction + {grab}", "throw", "irish_whip", "8 ways: straight, back, or up and down the ring into the far ropes."],
		["Whip Into the Corner", "Grab, then a diagonal + {grab}", "throw", "irish_whip", "They crash into that corner's turnbuckle and slump there."],
		["Back Body Drop", "As they come back off the ropes: {grab}", "throw", "back_body_drop", "Flip them up over your back."],
		["Spinebuster", "As they come back off the ropes: Down + {grab}", "throw", "spinebuster", "Catch them, spin round and slam them flat."],
		["Corner Splash", "They're in the corner: run at them, {heavy} or {attack}", "", "", "Hits harder and they crumple out of the corner."],
		["Superplex", "They're in the corner: {grab}, then {attack}", "throw", "superplex", "Climb up with them and suplex them off the top."],
		["Gorilla Press", "Grab, then {finisher}", "throw", "gorilla_press", "Lift them overhead and drop them face first."],
		["Hip Toss", "Grab, then {shield}", "throw", "hip_toss", "The throw that launches: wins ring-outs at high %."],
		["Air Suplex", "Grab, {jump}, then {attack}", "air_throw", "air_suplex", "Flip them over and spike them behind you."],
		["Falling Powerbomb", "Grab, {jump}, then {heavy} (or just land)", "air_throw", "falling_powerbomb", "The biggest slam in the game."],
		["Air Toss", "Grab, {jump}, then {grab}", "air_throw", "air_toss", "Hurl them across the ring."],
		["Sky Toss", "Grab, {jump}, then {finisher}", "air_throw", "sky_toss", "Straight up. Chase them with the rising knee."],
	]],
	["ON A DOWNED OPPONENT", [
		["Pin", "Next to them: Down + {grab} (or right stick down)", "pin", "", "Cover them for the 3-count. They mash to kick out."],
		["Ground Hold", "Next to them: {grab}", "ground_hold", "", "By the head or the legs (whichever end you're at). Walk to drag them. They mash to wriggle free."],
		["Pull Up", "In a ground hold: {grab}", "pull_up", "", "Drag them to their feet in a normal hold, ready for a throw."],
		["Ground Strike", "In a ground hold: {attack}", "", "", "Punch them while they're down. Each one sets back their escape."],
		["Your Submission", "In a ground hold: {heavy}", "submission", "", "Your own hold: hurts more and they tap sooner."],
		["Figure Four", "In a ground hold: Side + {heavy}", "submission", "figure_four", "Hurts the most, slowest to tap."],
		["Crossface", "In a ground hold: Up + {heavy}", "submission", "crossface", "Quickest to tap, easiest to escape."],
		["Rope Break", "Pinned or in a hold near the ropes", "", "", "A foot on the ropes breaks it (standard and tag matches). In a hold, push toward the ropes to crawl."],
		["Cover", "In a ground hold: Down + {grab}", "pin", "", "Go for the pin from the hold."],
	]],
	["WEAPONS", [
		["Pick Up a Chair", "{grab} next to it", "", "", "Steel chairs drop in during the match (or from this menu in Training)."],
		["Chair Shot", "Holding a chair: {attack}", "chair", "chair_shot", "The chair is the hitbox. It bends after a few shots."],
		["Chair Throw", "Holding a chair: {heavy}", "", "", "Throw it at them."],
	]],
	["METER", [
		["Signature", "Full meter: {heavy}", "signature", "", "Your signature move. Land it and it plays out, leaving them dazed in front of you: that unlocks your finisher."],
		["Finisher", "After the signature, next to them: {finisher}", "finisher", "", "Landing your signature earns it. A quick strike that has to connect: miss it or hit a shield and it's gone."],
		["Taunt", "{taunt}", "", "", "Play to the crowd with your own poses. You're wide open while you do it. Finish it for a little meter (once every 6 seconds)."],
	]],
]

var main: Node            ## The match (main.gd).
var _slot: int = 0        ## Whose moves the move list shows.
var _dropped: Array = []  ## Training: items dropped from here, oldest first.
var _main_page: Control
var _dim: ColorRect
var _replay_button: Button
var _moves_page: Control
var _hitbox_button: Button
var _speed_button: Button
var _prompts_button: Button
var _drops_button: Button
var _status: Label
var _moves_title: Label
var _switch_button: Button
var _rows: VBoxContainer
var _scroll: ScrollContainer
var _preview: MoveListPreview
var _move_name: Label
var _move_input: Label
var _move_desc: Label
var _move_stats: Label
var _first_row: Button


func setup(match_node: Node) -> void:
	main = match_node
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build_main_page()
	_build_moves_page()
	# Phones and tablets have no Esc key: a small pause button in the corner.
	if _touch_on():
		var touch := Button.new()
		touch.text = "II"
		touch.position = Vector2(1210, 16)
		touch.size = Vector2(54, 54)
		touch.process_mode = Node.PROCESS_MODE_ALWAYS
		touch.pressed.connect(func(): open() if not visible else resume())
		var holder := CanvasLayer.new()
		holder.layer = 19
		holder.add_child(touch)
		main.add_child.call_deferred(holder)


## On-screen touch controls are in play: a touchscreen, or the setting forced on.
func _touch_on() -> bool:
	var gs := main.get_node_or_null("/root/GameSettings")
	var mode: String = gs.touch_mode if gs else "auto"
	return mode == "on" or (mode == "auto" and TouchControls.touch_screen())


## Pause > Touch Layout: hide the menu and drag the touch controls about.
func _edit_touch_layout() -> void:
	var touch: TouchControls = main.get_node("TouchControls")
	_dim.hide()
	_main_page.hide()
	touch.edit()
	await touch.editing_done
	_dim.show()
	_show_main()


func is_open() -> bool:
	return visible


func open() -> void:
	if visible:
		return
	visible = true
	get_tree().paused = true
	Engine.time_scale = 1.0  # Out of any slow motion (main.gd puts it back when we unpause).
	main.get_node("HUD").hide()
	_hitbox_button.text = "Hitboxes: " + ("On" if _settings().show_hitboxes else "Off")
	_speed_button.text = _speed_text()
	_prompts_button.text = _prompts_text()
	_status.text = ""
	_show_main()


func resume() -> void:
	if not visible:
		return
	if main.replay:
		main.replay.stop()
	visible = false
	_preview.playing = false
	main.get_node("HUD").show()
	# Wait a frame, so the button that closed the menu isn't also read as
	# a move by the wrestlers.
	await get_tree().process_frame
	for w in [main.p1, main.p2]:
		w._clear_buttons()
	get_tree().paused = false


func _input(event: InputEvent) -> void:
	if not visible:
		if event.is_action_pressed("menu"):
			get_viewport().set_input_as_handled()
			open()
		return
	if main.replay and main.replay.active:
		return  # The replay has its own buttons.
	var touch: TouchControls = main.get_node_or_null("TouchControls")
	if touch and touch.editing:
		if event.is_action_pressed("menu") or event.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
			touch.finish_editing()
		return  # The layout editor has its own buttons.
	# Esc / Start / Back steps out one page; so does B (nothing else to do with it while paused).
	if event.is_action_pressed("menu") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if _moves_page.visible:
			_show_main()
		else:
			resume()


# ------------------------------------------------------------ main page

func _build_main_page() -> void:
	_dim = ColorRect.new()
	_dim.color = Color(0.03, 0.02, 0.06, 0.72)
	_dim.size = Vector2(1280, 720)
	add_child(_dim)
	_main_page = Control.new()
	add_child(_main_page)
	var title := _label("PAUSED", 54)
	title.theme_type_variation = &"Title"
	title.position = Vector2(0, 70)
	title.size = Vector2(1280, 60)
	_main_page.add_child(title)

	var training: bool = main._training
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	col.position = Vector2(330.0 if training else 490.0, 170)
	col.size = Vector2(300, 0)
	_main_page.add_child(col)
	_button(col, "Resume", resume)
	_button(col, "Move List", _show_moves)
	_replay_button = _button(col, "Instant Replay", _show_replay)
	_hitbox_button = _button(col, "", _toggle_hitboxes)
	_speed_button = _button(col, "", _cycle_speed)
	_prompts_button = _button(col, "", _toggle_prompts)
	if _touch_on() and main.get_node_or_null("TouchControls"):
		_button(col, "Touch Layout", _edit_touch_layout)
	if not training:
		_button(col, "Restart Match", func():
			get_tree().paused = false
			LoadingScreen.restart(self))
	_button(col, "Quit to Menu", func():
		get_tree().paused = false
		LoadingScreen.go(self, main.menu_scene))

	if training:
		var col2 := VBoxContainer.new()
		col2.add_theme_constant_override("separation", 10)
		col2.position = Vector2(650, 170)
		col2.size = Vector2(300, 0)
		_main_page.add_child(col2)
		var head := _label("TRAINING", 20)
		head.add_theme_color_override("font_color", UiStyle.GOLD)
		col2.add_child(head)
		_button(col2, "Drop a Steel Chair", _drop.bind(Item.Kind.CHAIR))
		_button(col2, "Drop a Table", _drop.bind(Item.Kind.TABLE))
		_button(col2, "Drop a Ladder", _drop.bind(Item.Kind.LADDER))
		_button(col2, "Drop a Backstage Weapon", _drop_backstage_weapon)
		_button(col2, "Clear Weapons", _clear_items)
		_drops_button = _button(col2, "", _toggle_drops)
		_button(col2, "Reset Bag", func():
			main._reset_bag()
			_status.text = "Bag reset to 0%.")
		_refresh_drops()
		_link_columns.call_deferred(col, col2)

	_status = _label("", 18)
	_status.modulate = Color(1.0, 0.9, 0.5)
	_status.position = Vector2(0, 560)
	_status.size = Vector2(1280, 30)
	_main_page.add_child(_status)
	var hint := _label("Esc / Start: resume", 16)
	hint.modulate = Color(1, 1, 1, 0.6)
	hint.position = Vector2(0, 660)
	hint.size = Vector2(1280, 30)
	_main_page.add_child(hint)


## Right on the stick goes from the left column to the training one, and back.
func _link_columns(col: Control, col2: Control) -> void:
	for i in mini(col.get_child_count(), col2.get_child_count() - 1):
		var a: Control = col.get_child(i)
		var b: Control = col2.get_child(i + 1)  # (Skipping the heading.)
		a.focus_neighbor_right = b.get_path()
		b.focus_neighbor_left = a.get_path()


func _show_main() -> void:
	var from_moves := _moves_page.visible
	_moves_page.hide()
	_preview.playing = false
	_main_page.show()
	# Land back on the button you came from.
	var col: Control = _main_page.get_child(1)
	(col.get_child(1 if from_moves else 0) as Control).grab_focus()


## Play back the last few seconds; Back (or Esc) comes back here.
func _show_replay() -> void:
	if main.replay == null or not main.replay.has_footage():
		_status.text = "Nothing to replay yet."
		return
	_main_page.hide()
	_dim.hide()
	main.replay.start(func():
		_dim.show()
		_main_page.show()
		_replay_button.grab_focus())


func _toggle_hitboxes() -> void:
	_settings().show_hitboxes = not _settings().show_hitboxes
	_settings().save_options()
	main.apply_hitbox_setting()
	_hitbox_button.text = "Hitboxes: " + ("On" if _settings().show_hitboxes else "Off")


## Game Speed: slower or faster fights (takes hold when you resume).
func _cycle_speed() -> void:
	_settings().cycle_game_speed()
	_speed_button.text = _speed_text()


func _speed_text() -> String:
	return "Game Speed: %d%%" % roundi(_settings().game_speed * 100.0)


func _prompts_text() -> String:
	return "Reversal Prompts: " + ("On" if _settings().reversal_prompts else "Off")


func _toggle_prompts() -> void:
	_settings().reversal_prompts = not _settings().reversal_prompts
	_settings().save_options()
	_prompts_button.text = _prompts_text()


## Training: drop an item in front of Player 1. It falls in when you resume.
func _drop(kind: Item.Kind) -> void:
	_dropped = _dropped.filter(func(it): return is_instance_valid(it))
	while _dropped.size() >= MAX_DROPPED:
		_free_item(_dropped.pop_front())
	var p1: Wrestler = main.p1
	var x := p1.global_position.x + p1.facing * 110.0
	var ring: StageBlock = main.ring
	if absf(p1.global_position.y - ring.global_position.y) < 10.0:
		x = clampf(x, ring.rope_left() + 70.0, ring.rope_right() - 70.0)  # Keep it in the ring.
	else:
		x = clampf(x, 100.0, 1180.0)
	_dropped.append(main.spawn_item(kind, Vector2(x, -80.0), p1.depth, true))
	var names := {Item.Kind.TABLE: "A table", Item.Kind.LADDER: "A ladder"}
	var what: String = names[kind] if names.has(kind) else "A " + String(Item.WEAPONS[kind]["name"]).to_lower()
	_status.text = "%s dropped in. Resume to use it." % what
	if kind == Item.Kind.TABLE or kind == Item.Kind.LADDER:
		_status.text = "%s dropped in, folded up. Grab it, then grab again to set it up." % what


var _next_backstage := 0

## The lead pipe, kendo stick, trash can, fire extinguisher, staple gun,
## barbed wire bat and board, and the bag of thumbtacks, in turn.
func _drop_backstage_weapon() -> void:
	var kinds := [Item.Kind.PIPE, Item.Kind.KENDO, Item.Kind.TRASH_CAN, Item.Kind.EXTINGUISHER,
			Item.Kind.STAPLE_GUN, Item.Kind.BARBED_BAT, Item.Kind.BARBED_BOARD, Item.Kind.THUMBTACKS]
	_drop(kinds[_next_backstage % kinds.size()])
	_next_backstage += 1


func _clear_items() -> void:
	for it in get_tree().get_nodes_in_group("items") + get_tree().get_nodes_in_group("tacks"):
		_free_item(it)
	_dropped.clear()
	_status.text = "Weapons cleared."


func _free_item(it: Item) -> void:
	if not is_instance_valid(it):
		return
	for w in [main.p1, main.p2]:
		if w.item == it:
			w.item = null
		if w.ladder == it:
			w.ladder = null
	it.queue_free()


func _toggle_drops() -> void:
	main.items_enabled = not main.items_enabled
	_refresh_drops()


func _refresh_drops() -> void:
	_drops_button.text = "Random Drops: " + ("On" if main.items_enabled else "Off")


# ------------------------------------------------------------- move list

func _build_moves_page() -> void:
	_moves_page = Control.new()
	_moves_page.hide()
	add_child(_moves_page)
	_moves_title = _label("", 30)
	_moves_title.position = Vector2(0, 18)
	_moves_title.size = Vector2(1280, 40)
	_moves_page.add_child(_moves_title)
	_switch_button = Button.new()
	_switch_button.add_theme_font_size_override("font_size", 16)
	_switch_button.position = Vector2(1040, 22)
	_switch_button.size = Vector2(200, 34)
	_switch_button.pressed.connect(func():
		_slot = 1 - _slot
		_show_moves())
	_moves_page.add_child(_switch_button)

	_scroll = ScrollContainer.new()
	_scroll.position = Vector2(40, 72)
	_scroll.size = Vector2(540, 595)
	_scroll.follow_focus = true
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_moves_page.add_child(_scroll)
	_rows = VBoxContainer.new()
	_rows.custom_minimum_size = Vector2(520, 0)
	_rows.add_theme_constant_override("separation", 2)
	_scroll.add_child(_rows)

	var panel := ColorRect.new()
	panel.color = Color(0.08, 0.08, 0.12, 0.95)
	panel.position = Vector2(610, 72)
	panel.size = Vector2(630, 390)
	_moves_page.add_child(panel)
	_preview = MoveListPreview.new()
	_preview.position = panel.position
	_preview.size = panel.size
	_moves_page.add_child(_preview)

	_move_name = _label("", 26)
	_move_input = _label("", 19)
	_move_input.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35))
	_move_desc = _label("", 17)
	_move_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_move_stats = _label("", 16)
	_move_stats.modulate = Color(1, 1, 1, 0.8)
	var y := 470.0
	for l in [_move_name, _move_input, _move_desc, _move_stats]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		l.position = Vector2(614, y)
		l.size = Vector2(626, 30)
		_moves_page.add_child(l)
		y += 34.0 if l != _move_desc else 50.0
	var hint := _label("Up / Down: pick a move     Esc / B: back     " +
			"Red: hitbox     Purple: grab     Green: hurtbox     Yellow: range", 15)
	hint.modulate = Color(1, 1, 1, 0.6)
	hint.position = Vector2(0, 680)
	hint.size = Vector2(1280, 26)
	_moves_page.add_child(hint)


func _show_moves() -> void:
	_main_page.hide()
	_moves_page.show()
	var w := _wrestler()
	var who: String = Roster.info(w.character)["name"] if w.character != "" else w.tag
	_moves_title.text = "MOVE LIST: " + who.to_upper()
	if w.archetype != "":
		_moves_title.text += " (%s)" % Archetypes.display_name(w.archetype).to_upper()
	_switch_button.visible = not main._training
	_switch_button.text = "Player %d's moves" % (2 - _slot)
	for c in _rows.get_children():
		c.queue_free()
	_first_row = null
	for section in MOVE_LIST:
		var head := _label(section[0], 16)
		head.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		head.modulate = Color(0.7, 0.8, 1.0)
		head.custom_minimum_size = Vector2(0, 30)
		head.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		_rows.add_child(head)
		for entry in section[1]:
			var e: Array = entry.duplicate()
			var own := Archetypes.version(w.archetype, e[3])
			if own != e[3] and Archetypes.MOVE_NAMES.has(own):
				e[3] = own  # Their archetype's own version of it.
				e[0] = Archetypes.MOVE_NAMES[own][0]
				e[4] = Archetypes.MOVE_NAMES[own][1]
			if e[3] == "combo_ender":
				e[3] = w.combo_chain()[2]  # A kick, uppercut or hammer, by fighting style.
				e[0] = "Combo: " + e[3].trim_prefix("combo_").capitalize()
			if e[2] == "signature":
				e[0] = "Signature: " + w.signature_name.capitalize()
			elif e[2] == "finisher":
				e[0] = "Finisher: " + Finishers.name_of(w.finisher).capitalize()
			var row := Button.new()
			row.text = "  " + e[0]
			row.alignment = HORIZONTAL_ALIGNMENT_LEFT
			row.custom_minimum_size = Vector2(0, ROW_H)
			row.add_theme_font_size_override("font_size", 17)
			var keys := _label(_short_input(e[1]), 16)
			keys.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			keys.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35))
			keys.set_anchors_preset(Control.PRESET_FULL_RECT)
			keys.offset_right = -10
			keys.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			keys.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(keys)
			row.focus_entered.connect(_select.bind(e))
			row.mouse_entered.connect(row.grab_focus)
			_rows.add_child(row)
			if _first_row == null:
				_first_row = row
	_scroll.scroll_vertical = 0
	_first_row.grab_focus.call_deferred()


func _select(e: Array) -> void:
	var w := _wrestler()
	_move_name.text = e[0]
	_move_input.text = _fill_buttons(e[1])
	_move_desc.text = e[4]
	_move_stats.text = _stats(e, w)
	_preview.show_move(e[2], e[3], w, _partner())


## Who the move list is about: Player 1, or Player 2 after "switch".
func _wrestler() -> Wrestler:
	return main.p1 if _slot == 0 else main.p2


func _partner() -> Wrestler:
	return main.p2 if _slot == 0 else main.p1


## "Side + {attack}" -> "Side + Strike [J]", with the controller's buttons
## instead when one is plugged in.
func _fill_buttons(text: String) -> String:
	var pad := not Input.get_connected_joypads().is_empty()
	var gs := _settings()
	for c in gs.CONTROLS:
		var b: String = gs.pad_names(_slot, c) if pad else gs.key_names(_slot, c)
		text = text.replace("{%s}" % c, "%s [%s]" % [gs.CONTROLS[c], b])
	return text


## The short version for the list: just the buttons, "Side + J".
func _short_input(text: String) -> String:
	var pad := not Input.get_connected_joypads().is_empty()
	var gs := _settings()
	text = text.replace("Double-tap (or hold {run}) to run off the ropes, then ", "Run: ")
	for c in gs.CONTROLS:
		var b: String = gs.pad_names(_slot, c) if pad else gs.key_names(_slot, c)
		text = text.replace("{%s}" % c, b.get_slice(" / ", 0))
	return text.replace("In the air: ", "Air: ") \
			.replace("Holding a chair: ", "Chair: ").replace("Next to them: ", "").replace("After the signature, next to them: ", "") \
			.replace("Push into the ropes + ", "Ropes + ").replace(" next to a ladder or in a corner", " in a corner")


## "Startup 13f   Active 8f   Recovery 21f   Damage 12%" (frames at 60 fps).
func _stats(e: Array, w: Wrestler) -> String:
	var f := func(s: float) -> int: return roundi(s * 60.0)
	match e[2]:
		"strike", "air", "chair", "signature":
			var id: String = w.signature if e[2] == "signature" else e[3]
			var m := Wrestler.move_data(id)
			var parts := ["Startup %df" % f.call(m["startup"]), "Active %df" % f.call(m["active"]),
					"Recovery %df" % f.call(m["recovery"])]
			if m.has("damage"):
				var mult: float = w.power * float(w.favorites.get(id, 1.0))
				parts.append("Damage %d%%" % roundi(float(m["damage"]) * mult))
				if w.favorites.has(id):
					parts.append("A favorite!")
			return "     ".join(parts)
		"throw", "air_throw":
			var t: Dictionary = Wrestler.THROWS[e[3]]
			var mult: float = w.power * float(w.favorites.get(e[3], w.favorites.get("throws", 1.0)))
			var how := "Knockdown" if t.has("knockdown") else ("Into the ropes" if t.has("whip") else "Launches")
			return "Damage %d%%     %s     Recovery %df" % [roundi(float(t["damage"]) * mult), how,
					f.call(float(t.get("recovery", Wrestler.THROW_RECOVERY)))]
		"finisher":
			var fin: Dictionary = Finishers.TIMELINES[w.finisher]
			return "Damage %d%%     Has to connect (blockable)     Reach %d" % [roundi(float(fin["damage"]) * w.power), Wrestler.FINISHER_RANGE]
		"pin":
			return "Range %d     They need %d+ presses to kick out (more at high %%)" % [Wrestler.PIN_RANGE, Wrestler.PIN_ESCAPE]
		"submission":
			var id: String = e[3] if e[3] != "" else w.signature_hold
			var h: Dictionary = Wrestler.SUBMISSIONS[id]
			var mine := id == w.signature_hold
			var bonus := Wrestler.SIGNATURE_HOLD_BONUS if mine else 1.0
			return "%s     Taps after %.1fs     %.1f%% a second%s" % [h["name"], float(h["time"]) / bonus,
					float(h["damage"]) * bonus * w.power, "     Your hold!" if mine else ""]
		"ground_hold", "pull_up":
			return "Range %d     Lasts %.0fs (longer at high %%)     They need %d+ presses to escape" % [Wrestler.PIN_RANGE,
					Wrestler.GROUND_HOLD_TIME, Wrestler.GROUND_ESCAPE]
	return ""


# --------------------------------------------------------------- helpers

## The GameSettings autoload (looked up by path, so tests can add their own).
func _settings() -> Node:
	return get_node("/root/GameSettings")


func _button(parent: Control, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(300, 42)
	b.add_theme_font_size_override("font_size", 20)
	b.pressed.connect(action)
	parent.add_child(b)
	return b


func _label(text: String, font_size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	return l


## The animated preview on the right of the move list: the wrestler's own
## sprite doing the move on a loop, with the hitbox drawn while it's out,
## against a training dummy so you can see the reach. Everything comes from
## the move data in wrestler.gd, so it stays right when the numbers change.
class MoveListPreview extends Control:
	const SPRITE_PX := 2.5       ## Gameplay pixels per sprite pixel (see wrestler_view.tscn).
	const DUMMY_GAP := 120.0     ## How far away the dummy stands.
	const REST := 0.6            ## Pause at the end of each loop.
	const AIR_HEIGHT := 70.0     ## Air moves start this high up.
	const STRIKE := Color(1, 0.2, 0.2)
	const GRAB := Color(0.8, 0.3, 1.0)
	const HURT := Color(0.2, 1, 0.3, 0.7)
	const RANGE := Color(1, 0.85, 0.2)

	var playing: bool = false
	var _kind: String = ""
	var _move: String = ""
	var _w: Wrestler
	var _other: Wrestler
	var _t: float = 0.0
	var _hit_flash: float = 0.0
	var _scale: float = 1.4      ## Screen pixels per gameplay pixel (finishers zoom out to fit).

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip_contents = true

	func show_move(kind: String, move: String, w: Wrestler, other: Wrestler) -> void:
		_kind = kind
		_move = w.signature if kind == "signature" else move
		_w = w
		_other = other
		_t = 0.0
		_scale = {"finisher": 0.85, "air": 1.2, "air_throw": 1.2}.get(kind, 1.4)
		playing = true
		queue_redraw()

	func _process(delta: float) -> void:
		if not playing or not is_visible_in_tree():
			return
		_t += delta
		if _t > _length() + REST:
			_t = 0.0
		_hit_flash = maxf(_hit_flash - delta, 0.0)
		queue_redraw()

	func _length() -> float:
		match _kind:
			"strike", "air", "chair", "signature":
				var m := Wrestler.move_data(_move)
				return float(m["startup"]) + float(m["active"]) + float(m["recovery"])
			"throw", "air_throw":
				var t: Dictionary = Wrestler.THROWS[_move]
				return _grab_time() + 0.25 + float(t["duration"]) + float(t.get("recovery", 0.15)) + 0.4
			"finisher":
				return float(Finishers.TIMELINES[_w.finisher]["duration"])
			"pin", "submission", "ground_hold", "pull_up":
				return 1.6
		return 0.0

	## Where the attacker's feet are on screen when they're at x = 0 on the mat.
	func _origin() -> Vector2:
		return Vector2(260.0 if _kind == "finisher" else 200.0, size.y - 50.0)

	func _to_screen(p: Vector2) -> Vector2:
		return _origin() + p * _scale

	func _draw() -> void:
		var floor_y := _origin().y
		draw_rect(Rect2(0, floor_y, size.x, size.y - floor_y), Color(0.25, 0.22, 0.3))
		draw_line(Vector2(0, floor_y), Vector2(size.x, floor_y), Color(0.6, 0.55, 0.7), 2.0)
		if _w == null:
			return
		match _kind:
			"strike", "air", "chair", "signature":
				_draw_strike()
			"throw", "air_throw":
				_draw_throw()
			"finisher":
				_draw_finisher()
			"pin", "submission", "ground_hold", "pull_up":
				_draw_hold()
			_:
				_draw_sprite(_w, Vector2.ZERO, WrestlerView.Frame.IDLE, 1)
				_draw_text("No hitbox for this one")
		_draw_timeline()

	# --- strikes ---

	func _draw_strike() -> void:
		var m := Wrestler.move_data(_move)
		var startup := float(m["startup"])
		var active_end := startup + float(m["active"])
		var t := minf(_t, _length())
		var air := _kind == "air"
		var feet := _motion(m, t, air)
		var lying := Wrestler.base_move(_move) in ["stomp", "elbow_drop", "leg_drop"]
		var dummy_at := Vector2(DUMMY_GAP * (0.8 if lying else 1.0), 0)
		var hurt := Wrestler.LYING_HURTBOX if lying else Wrestler.STAND_HURTBOX
		var dummy_box := Rect2(hurt.position + dummy_at, hurt.size)

		var hitbox := Rect2()
		var active := t >= startup and t < active_end
		if active:
			var offset: Vector2 = m["hitbox_offset"]
			if _kind == "chair":
				offset = Wrestler.chair_middle(Wrestler.chair_swing_hold(t, 1), 1)
			var s: Vector2 = m["hitbox_size"]
			hitbox = Rect2(feet + offset - s / 2.0, s)
			if hitbox.intersects(dummy_box) and m["type"] == "strike":
				_hit_flash = 0.12
		var dummy_frame := WrestlerView.Frame.LIE_UP if lying else (WrestlerView.Frame.HURT if _hit_flash > 0.0 else WrestlerView.Frame.IDLE)
		_draw_sprite(_other, dummy_at, dummy_frame, -1, Color(1, 1, 1, 0.55) if _hit_flash <= 0.0 else Color(2, 2, 2, 0.9))
		_draw_box(dummy_box, HURT, false, 1.5)

		var frame: int
		if _kind == "chair":
			frame = WrestlerView.Frame.CHAIR_WINDUP if t < 0.12 else (WrestlerView.Frame.CHAIR_SWING if t < 0.24 else WrestlerView.Frame.CHAIR_FOLLOW)
		elif t < startup:
			frame = WrestlerView.WINDUP_FRAMES.get(_move, WrestlerView.MOVE_FRAMES.get(_move, WrestlerView.Frame.JAB))
		elif t < _length():
			frame = WrestlerView.MOVE_FRAMES.get(_move, WrestlerView.Frame.JAB)
		else:
			frame = WrestlerView.Frame.IDLE if feet.y >= 0.0 else WrestlerView.Frame.FALL
		_draw_sprite(_w, feet, frame, 1)
		if _kind == "chair":
			var hold := Wrestler.chair_swing_hold(t, 1)
			var a: float = hold[1]
			var grip: Vector2 = feet + hold[0]
			draw_line(_to_screen(grip), _to_screen(grip + Vector2(sin(a), -cos(a)) * Wrestler.CHAIR_LENGTH),
					Color(0.75, 0.78, 0.85), 6.0)
		_draw_box(Rect2(Wrestler.STAND_HURTBOX.position + feet, Wrestler.STAND_HURTBOX.size), HURT, false, 1.5)
		if active:
			var c := GRAB if m["type"] == "grab" else STRIKE
			_draw_box(hitbox, Color(c, 0.3), true)
			_draw_box(hitbox, c, false, 2.5)
		if _hit_flash > 0.0:
			_draw_text("HIT!", _to_screen(dummy_at + Vector2(0, -150)), 28, Color(1, 0.9, 0.3))

	## Where the attacker's feet are `t` seconds into a strike: the lunge
	## slides them forward, and a vertical boost jumps or dives.
	func _motion(m: Dictionary, t: float, air: bool) -> Vector2:
		var lunge := float(m.get("lunge", 0.0))
		var x := 0.0
		var boost := float(m.get("vertical_boost", 0.0))
		var y := -AIR_HEIGHT if air else 0.0
		var grounded := not air and boost == 0.0
		if grounded:
			var decel := _w.ground_accel * 0.5   # How _state_attack slows a lunge.
			var stop := lunge / decel
			var s := minf(t, stop)
			x = lunge * s - 0.5 * decel * s * s
		else:
			x = lunge * t * 0.6  # Air drift (a little less than the real thing, to fit).
			if boost != 0.0:
				y += boost * t + 0.5 * _w.gravity * t * t
			elif air:
				y += 0.5 * 300.0 * t * t  # A gentle fall.
			y = clampf(y, -150.0, 0.0)  # (The rising knee goes higher than this.)
		return Vector2(minf(x, 250.0), y)

	# --- throws ---

	func _grab_time() -> float:
		var g := Wrestler.move_data("grab")
		return float(g["startup"]) + 0.04

	func _draw_throw() -> void:
		var throw: Dictionary = Wrestler.THROWS[_move]
		var air := _kind == "air_throw"
		var grab_end := _grab_time()
		var hold_end := grab_end + 0.25
		var duration := float(throw["duration"])
		var throw_end := hold_end + duration
		var t := _t
		var lift := 0.0
		if air:  # Jump with them, then throw at the top.
			lift = -110.0 * clampf((t - grab_end) / 0.25, 0.0, 1.0)
			if t > hold_end:
				var down := clampf((t - hold_end) / (duration if throw.has("until_landing") else duration + 0.3), 0.0, 1.0)
				lift = -110.0 * (1.0 - down * down)
		var feet := Vector2(0, lift)
		var victim_at := Vector2(Wrestler.HOLD_DISTANCE + 4.0, 0)

		if t < grab_end:
			# The grab: reach out with the purple box.
			var g := Wrestler.move_data("grab")
			var startup := float(g["startup"])
			var frame := WrestlerView.Frame.GRAB_WIND if t < startup else WrestlerView.Frame.GRAB
			_draw_sprite(_other, Vector2(70, 0), WrestlerView.Frame.IDLE, -1, Color(1, 1, 1, 0.8))
			_draw_box(Rect2(Wrestler.STAND_HURTBOX.position + Vector2(70, 0), Wrestler.STAND_HURTBOX.size), HURT, false, 1.5)
			_draw_sprite(_w, feet, frame, 1)
			if t >= startup:
				var off: Vector2 = g["hitbox_offset"]
				var s: Vector2 = g["hitbox_size"]
				var box := Rect2(off - s / 2.0, s)
				_draw_box(box, Color(GRAB, 0.3), true)
				_draw_box(box, GRAB, false, 2.5)
			return
		if t < hold_end:
			_draw_sprite(_other, feet + Vector2(Wrestler.HOLD_DISTANCE, -8.0 if air else 0.0), WrestlerView.Frame.HURT, -1)
			_draw_sprite(_w, feet, WrestlerView.Frame.CLINCH, 1)
			return
		var p := (t - hold_end) / duration  # 0..1 through the throw, then past 1.
		var pose_frame: int = WrestlerView.Frame.GRAB
		for step in WrestlerView.THROW_POSES.get(_move, [[WrestlerView.Frame.GRAB, 99.0]]):
			if p < step[1]:
				pose_frame = step[0]
				break
		if p < 1.0:
			var pose := WrestlerView.grip_pose(_move, p, 1, -1, _w.sprite_scale, _other.sprite_scale)
			if pose.is_empty():
				pose = Wrestler.carry_pose(throw["arc"], p, 1)
			_draw_sprite(_other, feet + pose[0], WrestlerView.Frame.CARRIED, -1, Color.WHITE, pose[1])
		else:
			_draw_thrown(throw, t - throw_end, feet)
		_draw_sprite(_w, feet, pose_frame, 1)

	## Where the opponent goes once the throw lets go, `after` seconds later.
	func _draw_thrown(throw: Dictionary, after: float, feet: Vector2) -> void:
		var end: Vector2 = feet + Wrestler.carry_pose(throw["arc"], 1.0, 1)[0]
		if throw.has("knockdown"):
			var bounce := maxf(0.0, sin(clampf(after / 0.3, 0.0, 1.0) * PI)) * 30.0
			var frame := WrestlerView.Frame.LIE_UP if throw["knockdown"] == "face_up" else WrestlerView.Frame.LIE_DOWN
			_draw_sprite(_other, Vector2(end.x, -bounce), WrestlerView.Frame.BOUNCE if bounce > 1.0 else frame, -1)
		elif throw.has("whip"):
			_draw_sprite(_other, Vector2(end.x + after * Wrestler.ROPE_RUN_SPEED * 0.6, 0), WrestlerView.Frame.RUN_2, 1)
		else:
			var a := deg_to_rad(float(throw["angle"]))
			var v := Vector2(cos(a), -sin(a)) * float(throw["base_knockback"]) * 0.8
			var pos := end + v * after + Vector2(0, 0.5 * 900.0 * after * after)
			pos.y = minf(pos.y, 0.0)
			_draw_sprite(_other, pos, WrestlerView.Frame.HURT, -1)

	# --- finisher, pins ---

	func _draw_finisher() -> void:
		var fin: Dictionary = Finishers.TIMELINES[_w.finisher]
		var t := minf(_t, float(fin["duration"]))
		for pair in [["victim", _other, -1], ["attacker", _w, 1]]:
			var k := Finishers.sample(fin[pair[0]], t)
			var faces: int = pair[2]
			if k[3]:
				faces = -faces
			var frame: int = WrestlerView.Frame.get(String(k[1]).to_upper(), WrestlerView.Frame.IDLE)
			_draw_sprite(pair[1], k[0], frame, faces, Color.WHITE, float(k[2]) * TAU)
		# The finisher strike that has to connect to start it.
		var strike: Dictionary = Wrestler.FINISHER_STRIKE
		var off: Vector2 = strike["hitbox_offset"]
		var size: Vector2 = strike["hitbox_size"]
		if t < 0.4:
			_draw_box(Rect2(off - size / 2.0, size), Color(RANGE, 0.5), true)
		if absf(t - float(fin["impact"])) < 0.12:
			_draw_text("IMPACT!", _to_screen(Vector2(100, -200)), 26, Color(1, 0.9, 0.3))

	func _draw_hold() -> void:
		var target := Vector2(70, 0)
		_draw_box(Rect2(-Wrestler.PIN_RANGE, -20, Wrestler.PIN_RANGE * 2.0, 20), Color(RANGE, 0.25), true)
		_draw_box(Rect2(-Wrestler.PIN_RANGE, -20, Wrestler.PIN_RANGE * 2.0, 20), RANGE, false, 1.5)
		if _t < 0.6:
			_draw_sprite(_other, target, WrestlerView.Frame.LIE_UP, -1)
			_draw_sprite(_w, Vector2.ZERO, WrestlerView.Frame.IDLE, 1)
		elif _kind == "ground_hold":
			_draw_sprite(_other, target, WrestlerView.Frame.LIE_UP, -1)
			_draw_sprite(_w, target + Vector2(-34, 0), WrestlerView.Frame.KNEEL_OVER, 1)
		elif _kind == "pull_up":
			if _t < 1.0:
				_draw_sprite(_other, target, WrestlerView.Frame.LIE_UP, -1)
				_draw_sprite(_w, target + Vector2(-34, 0), WrestlerView.Frame.KNEEL_OVER, 1)
			else:
				_draw_sprite(_other, Vector2(Wrestler.HOLD_DISTANCE, 0), WrestlerView.Frame.HURT, -1)
				_draw_sprite(_w, Vector2.ZERO, WrestlerView.Frame.CLINCH, 1)
		elif _kind == "pin":
			_draw_sprite(_other, target, WrestlerView.Frame.LIE_UP, -1)
			_draw_sprite(_w, target + Vector2(0, -10), WrestlerView.Frame.LIE_DOWN, 1)
			var count := clampi(int((_t - 0.6) / 0.33) + 1, 1, 3)
			_draw_text("%d!" % count, _to_screen(target + Vector2(0, -130)), 30, Color.WHITE)
		else:
			var h: Dictionary = Wrestler.SUBMISSIONS[_move if Wrestler.SUBMISSIONS.has(_move) else _w.signature_hold]
			var at: Vector2 = h["at"]
			_draw_sprite(_other, target, WrestlerView.Frame.get(String(h["victim"]).to_upper(), WrestlerView.Frame.LIE_DOWN), -1)
			_draw_sprite(_w, target + at, WrestlerView.Frame.get(String(h["pose"]).to_upper(), WrestlerView.Frame.HEADLOCK), 1)

	# --- drawing helpers ---

	## A wrestler's sprite frame with its feet at `feet` (mat coordinates).
	## `rot` turns it around the middle of the body, like carry_rotation.
	func _draw_sprite(w: Wrestler, feet: Vector2, frame: int, facing: int,
			tint: Color = Color.WHITE, rot: float = 0.0) -> void:
		if w == null or w.sprite_sheet == null:
			return
		var px := SPRITE_PX * w.sprite_scale * _scale * WrestlerView.px_scale(w.sprite_sheet)
		var size := WrestlerView.frame_px(w.sprite_sheet)
		var center := _to_screen(feet + Vector2(0, -Wrestler.BODY_SIZE.y / 2.0))
		var feet_screen := _to_screen(feet)
		var dest := Rect2(feet_screen.x - size * px / 2.0, feet_screen.y - size * px, size * px, size * px)
		# Turn around the middle of the body, and mirror there when facing left.
		var mirror := Transform2D(0.0, Vector2(facing, 1), 0.0, Vector2.ZERO)
		draw_set_transform_matrix(Transform2D(rot, center) * mirror * Transform2D(0.0, -center))
		draw_texture_rect_region(w.sprite_sheet, dest, WrestlerView.frame_region(w.sprite_sheet, frame), tint)
		draw_set_transform_matrix(Transform2D.IDENTITY)

	func _draw_box(r: Rect2, color: Color, filled: bool, width: float = -1.0) -> void:
		var screen := Rect2(_to_screen(r.position), r.size * _scale)
		if filled:
			draw_rect(screen, color, true)
		else:
			draw_rect(screen, color, false, width)

	## Text centered on `at`, or across the middle of the preview by default.
	func _draw_text(text: String, at: Vector2 = Vector2(-1, -1), font_size: int = 20, color: Color = Color(1, 1, 1, 0.7)) -> void:
		var font := ThemeDB.fallback_font
		var width := 300.0
		if at.x < 0.0:
			at = Vector2(0, size.y / 2.0)
			width = size.x
		else:
			at.x -= width / 2.0
		draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, width, font_size, 6, Color.BLACK)
		draw_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, width, font_size, color)

	## A bar along the top: startup, active (the hitbox is out) and
	## recovery, with a marker for where the preview is.
	func _draw_timeline() -> void:
		if not _kind in ["strike", "air", "chair", "signature"]:
			return
		var m := Wrestler.move_data(_move)
		var total := _length()
		var bar := Rect2(20, 16, size.x - 40, 12)
		var x := bar.position.x
		for part in [["startup", Color(0.9, 0.8, 0.3)], ["active", STRIKE if m["type"] == "strike" else GRAB], ["recovery", Color(0.35, 0.55, 1.0)]]:
			var w := bar.size.x * float(m[part[0]]) / total
			draw_rect(Rect2(x, bar.position.y, w, bar.size.y), part[1])
			draw_string(ThemeDB.fallback_font, Vector2(x + 2, bar.position.y + 28), String(part[0]).capitalize(),
					HORIZONTAL_ALIGNMENT_LEFT, maxf(w, 1.0), 13, Color(1, 1, 1, 0.75))
			x += w
		var cursor := bar.position.x + bar.size.x * minf(_t / total, 1.0)
		draw_rect(Rect2(cursor - 1.5, bar.position.y - 4, 3, bar.size.y + 8), Color.WHITE)
