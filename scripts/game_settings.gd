extends Node
## Choices made in the menu, kept while scenes change. This script is an
## "autoload" (Project Settings > Globals), so every scene can read
## GameSettings.mode and friends.

enum Mode { VS, TRAINING, STORY, TOURNAMENT, CAREER }

## What sits in each player slot. HUMAN reads that player's keys/gamepad.
const SLOT_TYPES := ["Human", "CPU Easy", "CPU Normal", "CPU Hard"]
## Players 3 and 4 can also be left out. They play on controllers 3 and 4
## (the keyboard only has room for two).
const EXTRA_SLOT_TYPES := ["Off", "Human", "CPU Easy", "CPU Normal", "CPU Hard"]
const CPU_TYPES := ["CPU Easy", "CPU Normal", "CPU Hard"]
const PLAYERS := 4

## The kinds of Vs match (see main.gd):
##  standard - one fall: get pinned or tap out and you're out. 2-4 players,
##             last one left wins. (Iron Man is the one with more falls.)
##  tag      - 2 on 2. One from each team in the ring, partners tag in from the apron.
##  rumble   - "Over the Top": entrants come in on a timer, over the top rope
##             and onto the floor eliminates you. Last one in the ring wins.
##  cash     - "Cash Grab": climb a ladder and pull down the briefcase over the ring.
##  cage     - "Steel Cage": the ring is caged in. Climb over the top, or crawl
##             out the door, and get both feet on the floor to win.
##  backstage - "Backstage Brawl": no ring. Fight around the back with pipes,
##             kendo sticks and fire extinguishers, and slam people through
##             crates and tables. Pins and submissions count anywhere.
##  shed     - "Satan's Shed": a roofed steel cell over the ring and ringside.
##             Out the door, up the outside, and fight on the roof: get thrown
##             off it or through it. Pins and submissions count anywhere.
## The rest are run by scripts/match_rules.gd:
##  tencount - "Ten Count": no pins or submissions. Stay down for the
##             referee's 10 and you lose a stock.
##  iron     - "Iron Man": a time limit (iron_minutes). Every pin or
##             submission is a fall, and the most falls when time runs out wins.
##  tapout   - "Tap Out": submissions only, pins don't count.
##  tlc      - "Wood & Steel": a Cash Grab with the ring full of
##             tables, ladders and chairs.
##  gauntlet - "Gauntlet": Player 1 fights one opponent after another, with
##             the damage carrying over. Beat them all to win.
##  triple   - "Triple Threat": three at once, everyone for themselves. The
##             first pin or submission wins it.
##  fatal4   - "Four Corners": the same with four.
##  tornado  - "Tornado Tag": two teams of two (like tag), but all four are
##             in the ring at once and there are no tags. First fall wins.
##  nhb      - "No Holds Barred": no rope breaks, weapons everywhere, and
##             falls count anywhere. Walk out through the gate behind the
##             ring and the fight goes backstage (and back again).
##  casket   - "Casket Match": no pins. Get them into the casket at
##             ringside and shut the lid on them.
##  chamber  - "The Chamber": a steel chamber over the ring and ringside,
##             with pods round the floor. Two start, another one's let out
##             of a pod every so often (rumble_entrants in all), and pins
##             and submissions eliminate. Last one left wins.
##  staple   - "Staple Gun": hardcore rules, staple guns about. A staple
##             freezes them in pain for a moment.
##  barbed   - "Barbed Wire": the ropes are barbed wire (they cut, no
##             bounce), with barbed wire bats and boards.
##  fca      - "Falls Count Anywhere": pins and submissions count anywhere,
##             ringside or backstage (out through the gate behind the ring).
##             No count-outs, no rope breaks.
##  hardcore - "Hardcore": the No DQ match. Weapons all over the ring and
##             ringside at the bell (and more thrown in), no rope breaks,
##             no count-outs, falls count anywhere.
## In the rest (standard, tag, Iron Man, Gauntlet) the referee
## counts you out if you stay outside the ring for his 10 (scripts/count_out.gd),
## and pins only count in the ring. Only the hardcore matches (backstage, Hell
## in a Cell, No Holds Barred, The Chamber, Staple Gun, Barbed Wire, Falls
## Count Anywhere and Hardcore) let you pin someone out on the floor.
const MATCH_TYPES := ["standard", "tag", "rumble", "cash", "cage", "backstage", "shed",
		"tencount", "iron", "tapout", "tlc", "gauntlet", "triple", "fatal4", "tornado",
		"nhb", "casket", "chamber", "staple", "barbed", "fca", "hardcore"]
const MATCH_NAMES := {"standard": "Standard", "tag": "Tag Team", "rumble": "Over the Top", "cash": "Cash Grab",
		"cage": "Steel Cage", "backstage": "Backstage Brawl", "shed": "Satan's Shed",
		"tencount": "Ten Count", "iron": "Iron Man", "tapout": "Tap Out", "tlc": "Wood & Steel",
		"gauntlet": "Gauntlet", "triple": "Triple Threat", "fatal4": "Four Corners", "tornado": "Tornado Tag",
		"nhb": "No Holds Barred", "casket": "Casket Match", "chamber": "The Chamber",
		"staple": "Staple Gun", "barbed": "Barbed Wire",
		"fca": "Falls Count Anywhere", "hardcore": "Hardcore"}

var mode: Mode = Mode.VS
var match_type: String = "standard"
var slots: Array[String] = ["Human", "Human", "Off", "Off"]   ## Players 1 to 4.
var rumble_entrants: int = 6   ## Over the Top: how many wrestlers enter in all.
var rumble_cpu: String = "CPU Normal"  ## ...and how good the extra entrants are.
## (The Gauntlet uses both too: Player 1 plus rumble_entrants - 1 opponents.
## So does the Chamber.)
var iron_minutes: int = 5  ## Iron Man: the time limit.
const IRON_MINUTES := [3, 5, 10, 15, 20]
## Tag team: false = P1 & P3 vs P2 & P4, true = P1 & P2 vs P3 & P4.
var partners_together: bool = false
## Falls it takes to put a wrestler out. Always 1 now (the menu has no
## Stocks setting; Iron Man is the match with more than one fall), but
## tests can still set it.
var stocks: int = 1
var items: bool = true  ## Chairs, tables and ladders drop into the match.
var venue: String = "tv"  ## Vs and Tournament: a Venue id (scripts/venue.gd), or "random".
var entrances: bool = true  ## Ring entrances before the match (scripts/entrance.gd).
## How fast the fight runs, 1.0 = full speed. main.gd slows the whole match
## clock (Engine.time_scale) by this while the bell is live, so walking,
## strikes, knockback, falls and the CPUs all slow down together. Pause
## menu > Game Speed, saved in OPTIONS_FILE. Test scripts run at 1.0.
var game_speed: float = 1.0 if _under_test() else 0.8
const GAME_SPEEDS := [0.6, 0.7, 0.8, 0.9, 1.0]
const OPTIONS_FILE := "user://options.cfg"
## The chance (in %) that someone from the back runs in during a Vs or
## Tournament match (scripts/interference.gd). 0 turns it off.
var interference: int = 20
const INTERFERENCE_STEPS := [0, 10, 20, 30, 50, 75, 100]
## Vs: the title on the line ("" = none, or a Titles belt). The winner
## becomes the Vs champion (saved, see scripts/titles.gd).
var title_match: String = ""
## Character select sets this as it starts a match, so the entrances play
## then, and not on a rematch (or in a test that loads the match itself).
var entrance_pending: bool = false
## Who each player picked on the character select screen (Roster ids).
var characters: Array[String] = ["hank", "duke", "rayo", "boulder"]
## And which outfit each one wears (Roster.outfit_sheet).
var outfits: Array[int] = [0, 0, 0, 0]
## And who comes out with them (scripts/managers.gd): Managers.AUTO is their
## wrestler's own manager, if they have one; "" is nobody.
var managers: Array[String] = ["auto", "auto", "auto", "auto"]
## Managers at ringside at all (Settings > Match Defaults).
var managers_on: bool = true
## Which controller each human uses: pads[0] is the first human player's
## (usually Player 1), pads[1] the second human's, and so on. 0 means the
## first controller Godot sees, 1 the second, in the order they connected.
## So with Player 1 and Player 3 playing, Player 3 is on the second pad.
var pads: Array[int] = [0, 1, 2, 3]
## Tournament mode: the bracket being played (scripts/tournament.gd).
var tournament: Tournament = null
var tournament_size: int = 8              ## 4 or 8 entrants.
var tournament_cpu: String = "CPU Normal"  ## How good the computer's entrants are.
var tournament_match: String = "standard"  ## Every bout's match type, or "mixed".
var show_hitboxes: bool = true  ## Hitbox outlines in the match (pause menu toggle).
## Show the button to press over your head when you can reverse a grab or a
## throw (pause menu toggle, saved to OPTIONS_FILE).
var reversal_prompts: bool = false
## On-screen touch controls (scripts/touch_controls.gd): "auto" shows them
## on a touchscreen until a controller or keyboard is used, "on" always
## (a mouse works as a finger then), "off" never. Saved to OPTIONS_FILE.
var touch_mode: String = "auto"
const TOUCH_MODES := ["auto", "on", "off"]
## Settings screen (scripts/settings_menu.gd), all saved to OPTIONS_FILE:
var rumble_on: bool = true    ## Controller rumble.
## Blood (scripts/blood.gd): "off", "hardcore" (only from weapons, tables,
## barbed wire and the like) or "on" (big hits and finishers can open a cut too).
var blood: String = "on"
const BLOOD_MODES := ["on", "hardcore", "off"]
var fullscreen: bool = on_steam_deck()  ## PC only: phones are always full screen. On by default on a Steam Deck.
var vsync: bool = true
var max_fps: int = 0          ## 0 = no cap. 30 saves a phone's battery.
const MAX_FPS_STEPS := [0, 30, 60, 120]
## "high" = everything (shadows, depth of field, smoothed edges), "medium"
## drops the blur and edge smoothing, "low" drops the shadows too and draws
## the 3D at 70% size. Phones start on medium.
var graphics: String = "medium" if OS.has_feature("mobile") or on_steam_deck() else "high"
const GRAPHICS_LEVELS := ["high", "medium", "low"]
## The Settings screen's Touch Layout sets this, so the layout editor's Done
## comes back to Settings ("" = the Controls screen).
var touch_layout_return: String = ""
## Story mode (scripts/story.gd): which chapter, and whether to skip straight
## to the fight (after losing it, "try again" doesn't replay the cut-scene).
var story_chapter: int = 1
var story_retry: bool = false
## The furthest chapter unlocked: you start with chapter 1, and beating a
## chapter unlocks the next. Saved to STORY_FILE.
var story_unlocked: int = 1
const STORY_FILE := "user://story.cfg"
## Career mode: the career being played (scripts/career.gd, saved on its own).
var career: Career = null
## Where Create a Wrestler's Back goes ("" = the title menu). Career sets it
## so you come straight back after making your wrestler.
var creator_return: String = ""
## Create a Wrestler's "Watch entrance": the match plays just the entrance of
## Roster.PREVIEW_ID, then goes back to the editor, which picks up where it was
## from creator_draft (and puts back the Vs settings it borrowed).
var entrance_preview: bool = false
var creator_draft: Dictionary = {}


## Everything a player can rebind on the Controls screen, with the names shown.
const CONTROLS := {
	"left": "Left", "right": "Right", "up": "Up / Jump", "down": "Down",
	"jump": "Jump", "attack": "Strike", "heavy": "Heavy", "grab": "Grab",
	"shield": "Shield", "finisher": "Finisher", "taunt": "Taunt", "run": "Run",
}
const CONTROLS_FILE := "user://controls.cfg"
const PAD_NAMES := {
	JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y",
	JOY_BUTTON_BACK: "Back", JOY_BUTTON_START: "Start", JOY_BUTTON_LEFT_STICK: "L3",
	JOY_BUTTON_RIGHT_STICK: "R3", JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB",
	JOY_BUTTON_DPAD_UP: "D-pad Up", JOY_BUTTON_DPAD_DOWN: "D-pad Down",
	JOY_BUTTON_DPAD_LEFT: "D-pad Left", JOY_BUTTON_DPAD_RIGHT: "D-pad Right",
	"LT": "LT", "RT": "RT",
}
## The same buttons as a PlayStation pad labels them (Godot names buttons by
## where they sit, so "A" is always the bottom one).
const PAD_NAMES_PS := {
	JOY_BUTTON_A: "Cross", JOY_BUTTON_B: "Circle", JOY_BUTTON_X: "Square", JOY_BUTTON_Y: "Triangle",
	JOY_BUTTON_BACK: "Share", JOY_BUTTON_START: "Options", JOY_BUTTON_LEFT_STICK: "L3",
	JOY_BUTTON_RIGHT_STICK: "R3", JOY_BUTTON_LEFT_SHOULDER: "L1", JOY_BUTTON_RIGHT_SHOULDER: "R1",
	"LT": "L2", "RT": "R2",
}
## ...and a Switch pad (its letters are swapped round: the bottom one is B).
const PAD_NAMES_SWITCH := {
	JOY_BUTTON_A: "B", JOY_BUTTON_B: "A", JOY_BUTTON_X: "Y", JOY_BUTTON_Y: "X",
	JOY_BUTTON_BACK: "-", JOY_BUTTON_START: "+", JOY_BUTTON_LEFT_STICK: "L-Stick",
	JOY_BUTTON_RIGHT_STICK: "R-Stick", JOY_BUTTON_LEFT_SHOULDER: "L", JOY_BUTTON_RIGHT_SHOULDER: "R",
	"LT": "ZL", "RT": "ZR",
}
## Settings > Controls > Button Prompts: "auto" goes by the controller's name.
const PAD_STYLES := ["auto", "xbox", "playstation", "switch"]
var pad_style: String = "auto"
## Settings > Controls > Stick Dead Zone: how far the stick has to move
## before it walks you (a round zone, so diagonals are as easy as straight).
var stick_deadzone: float = 0.2
const DEADZONE_STEPS := [0.1, 0.15, 0.2, 0.25, 0.3]
## Settings > Controls > Right Stick: flick it for a strike in that direction.
var right_stick_strikes: bool = true
## Tests only: slot -> [left stick, right stick], in place of a real pad's.
var fake_sticks := {}
## Whole controller layouts for the Controls screen. Each control gets its
## buttons (Godot's JOY_BUTTON_*) and "LT" / "RT" for the triggers. The
## stick and d-pad always walk, so they aren't in here.
const PAD_LAYOUTS := {
	"Standard": {
		"jump": [JOY_BUTTON_X], "attack": [JOY_BUTTON_A], "heavy": [JOY_BUTTON_B],
		"grab": [JOY_BUTTON_RIGHT_SHOULDER], "shield": [JOY_BUTTON_LEFT_SHOULDER],
		"finisher": [JOY_BUTTON_Y], "taunt": [JOY_BUTTON_RIGHT_STICK, "RT"], "run": ["LT"],
	},
	"Wrestling": {  # Like the 2K wrestling games: strike X, heavy A, grab B, block / reverse Y, finisher RT.
		"jump": [JOY_BUTTON_RIGHT_SHOULDER], "attack": [JOY_BUTTON_X], "heavy": [JOY_BUTTON_A],
		"grab": [JOY_BUTTON_B], "shield": [JOY_BUTTON_Y], "finisher": ["RT"],
		"taunt": [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_STICK], "run": ["LT"],
	},
	"Smash Classic": {  # The old layout: shield on both triggers and LB, run with L3.
		"jump": [JOY_BUTTON_X], "attack": [JOY_BUTTON_A], "heavy": [JOY_BUTTON_B],
		"grab": [JOY_BUTTON_RIGHT_SHOULDER], "shield": [JOY_BUTTON_LEFT_SHOULDER, "LT", "RT"],
		"finisher": [JOY_BUTTON_Y], "taunt": [JOY_BUTTON_RIGHT_STICK], "run": [JOY_BUTTON_LEFT_STICK],
	},
}


func _ready() -> void:
	add_extra_player_actions()
	load_controls()
	load_story()
	load_options()
	# The Deck's screen is 16:10: show more of the arena above and below
	# instead of black bars (the 3D camera and the anchored menus grow to fit).
	if on_steam_deck():
		get_tree().root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	apply_display()
	# Lights and cameras made later (every match) get the graphics level too.
	get_tree().node_added.connect(_apply_graphics)
	# Plugging a controller in (or out) changes the device numbers, so re-map.
	Input.joy_connection_changed.connect(func(_id, _connected): apply_pad_mapping())
	apply_pad_mapping()


## Running on a Steam Deck: the Steam Deck export preset adds the "steamdeck"
## feature, and Steam sets SteamDeck=1 on the Deck for any Linux build.
static func on_steam_deck() -> bool:
	return OS.has_feature("steamdeck") or OS.get_environment("SteamDeck") == "1"


## A test script (`-s tests/...`) is the main loop: keep its timings at full speed.
static func _under_test() -> bool:
	var loop := Engine.get_main_loop()
	return loop != null and loop.get_script() != null


## The match options the Settings screen saves as defaults. The Vs page can
## still change them for the session; only Settings saves them.
const MATCH_DEFAULTS := ["items", "entrances", "venue", "interference", "iron_minutes", "managers_on"]


func load_options() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(OPTIONS_FILE) == OK:
		if not _under_test():
			game_speed = clampf(float(cfg.get_value("options", "game_speed", game_speed)), 0.5, 1.0)
			# Tests set up their own matches, so a saved default can't change them.
			for key in MATCH_DEFAULTS:
				if cfg.has_section_key("defaults", key):
					set(key, cfg.get_value("defaults", key))
		reversal_prompts = bool(cfg.get_value("options", "reversal_prompts", false))
		touch_mode = str(cfg.get_value("options", "touch_mode", "auto"))
		if not touch_mode in TOUCH_MODES:
			touch_mode = "auto"
		show_hitboxes = bool(cfg.get_value("options", "show_hitboxes", show_hitboxes))
		rumble_on = bool(cfg.get_value("options", "rumble", rumble_on))
		blood = str(cfg.get_value("options", "blood", blood))
		if not blood in BLOOD_MODES:
			blood = "on"
		pad_style = str(cfg.get_value("options", "pad_style", pad_style))
		if not pad_style in PAD_STYLES:
			pad_style = "auto"
		stick_deadzone = clampf(float(cfg.get_value("options", "stick_deadzone", stick_deadzone)), 0.05, 0.5)
		right_stick_strikes = bool(cfg.get_value("options", "right_stick_strikes", right_stick_strikes))
		fullscreen = bool(cfg.get_value("display", "fullscreen", fullscreen))
		vsync = bool(cfg.get_value("display", "vsync", vsync))
		max_fps = int(cfg.get_value("display", "max_fps", max_fps))
		graphics = str(cfg.get_value("display", "graphics", graphics))
		if not graphics in GRAPHICS_LEVELS:
			graphics = "high"


func save_options() -> void:
	var cfg := ConfigFile.new()
	cfg.load(OPTIONS_FILE)
	cfg.set_value("options", "game_speed", game_speed)
	cfg.set_value("options", "reversal_prompts", reversal_prompts)
	cfg.set_value("options", "touch_mode", touch_mode)
	cfg.set_value("options", "show_hitboxes", show_hitboxes)
	cfg.set_value("options", "rumble", rumble_on)
	cfg.set_value("options", "blood", blood)
	cfg.set_value("options", "pad_style", pad_style)
	cfg.set_value("options", "stick_deadzone", stick_deadzone)
	cfg.set_value("options", "right_stick_strikes", right_stick_strikes)
	cfg.set_value("display", "fullscreen", fullscreen)
	cfg.set_value("display", "vsync", vsync)
	cfg.set_value("display", "max_fps", max_fps)
	cfg.set_value("display", "graphics", graphics)
	cfg.save(OPTIONS_FILE)


## Settings > Match Defaults: keep the current match options for next time.
func save_match_defaults() -> void:
	var cfg := ConfigFile.new()
	cfg.load(OPTIONS_FILE)
	for key in MATCH_DEFAULTS:
		cfg.set_value("defaults", key, get(key))
	cfg.save(OPTIONS_FILE)


## Settings > Reset to defaults: every option on the Settings screen back to
## how it ships (not the controls, story or career).
func reset_options() -> void:
	game_speed = 0.8
	reversal_prompts = false
	touch_mode = "auto"
	show_hitboxes = true
	rumble_on = true
	blood = "on"
	pad_style = "auto"
	stick_deadzone = 0.2
	right_stick_strikes = true
	fullscreen = on_steam_deck()
	vsync = true
	max_fps = 0
	graphics = "medium" if OS.has_feature("mobile") or on_steam_deck() else "high"
	items = true
	entrances = true
	venue = "tv"
	interference = 20
	iron_minutes = 5
	managers_on = true
	DirAccess.remove_absolute(ProjectSettings.globalize_path(OPTIONS_FILE))
	save_options()
	save_match_defaults()
	apply_display()


## Window, frame rate and graphics level, from the settings above.
func apply_display() -> void:
	Engine.max_fps = max_fps
	if DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)
	if not OS.has_feature("mobile") and not OS.has_feature("web") and not _under_test():
		var want := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		if (DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN) != fullscreen:
			DisplayServer.window_set_mode(want)
	var root := get_tree().root
	root.msaa_3d = Viewport.MSAA_2X if graphics == "high" else Viewport.MSAA_DISABLED
	root.scaling_3d_scale = 0.7 if graphics == "low" else 1.0
	_apply_graphics_to(root)


## The graphics level on one node and everything under it: low turns the
## lights' shadows off, medium and low take the depth-of-field blur away.
func _apply_graphics_to(node: Node) -> void:
	_apply_graphics(node)
	for child in node.get_children():
		_apply_graphics_to(child)


func _apply_graphics(node: Node) -> void:
	if node is Light3D and graphics == "low":
		(node as Light3D).shadow_enabled = false
	elif node is WorldEnvironment and graphics != "high":
		(node as WorldEnvironment).camera_attributes = null


## Controls screen: Touch Controls Auto -> On -> Off, saved.
func cycle_touch_mode() -> void:
	touch_mode = TOUCH_MODES[(TOUCH_MODES.find(touch_mode) + 1) % TOUCH_MODES.size()]
	save_options()


## Pause menu: the next Game Speed step (wraps round), saved.
func cycle_game_speed() -> void:
	var i := GAME_SPEEDS.find(snappedf(game_speed, 0.1))
	game_speed = GAME_SPEEDS[(i + 1) % GAME_SPEEDS.size()]
	save_options()


func load_story() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(STORY_FILE) == OK:
		story_unlocked = maxi(1, int(cfg.get_value("story", "unlocked", 1)))


## Beat a chapter: open up the next one (`chapter`), and save it.
func unlock_chapter(chapter: int) -> void:
	if chapter <= story_unlocked:
		return
	story_unlocked = chapter
	var cfg := ConfigFile.new()
	cfg.set_value("story", "unlocked", story_unlocked)
	cfg.save(STORY_FILE)


## Pass the controllers round the human players: with two playing it swaps
## them, with three or four the first human gets the second one's pad, and so on.
func swap_pads() -> void:
	var n := clampi(human_count(), 2, pads.size())
	var first: int = pads.pop_front()
	pads.insert(n - 1, first)


## How many people are playing (Training is always one).
func human_count() -> int:
	if mode == Mode.TRAINING:
		return 1
	return human_slots().size()


## The human players' slots, in order.
func human_slots() -> Array[int]:
	var list: Array[int] = []
	for i in slots.size():
		if slots[i] == "Human" and (i == 0 or mode != Mode.TRAINING):
			list.append(i)
	return list


## Which of pads[] a player's controller is (the first human gets pads[0]).
func pad_index(slot: int) -> int:
	var n := human_slots().find(slot)
	var k := n if n >= 0 else slot
	return pads[k] if k < pads.size() else k


## The Godot device number a player's controller has right now, or -1 for
## "any controller". With only one person playing, any controller works for
## them, so it doesn't matter which number the system gave it (some
## systems and tools like Steam or DS4Windows don't start at 0).
func pad_device(slot: int) -> int:
	if human_count() <= 1:
		return -1
	var joys := Input.get_connected_joypads()
	var pad := pad_index(slot)
	return joys[pad] if pad < joys.size() else pad


## Players 3 and 4 get the same controller buttons as Player 2 (on their
## own pads) and no keys. They're made here rather than in the Input Map,
## so they always match the default layout. Rebinding works the same.
func add_extra_player_actions() -> void:
	for slot in range(2, PLAYERS):
		for control in CONTROLS:
			var action: String = "p%d_%s" % [slot + 1, control]
			if InputMap.has_action(action):
				continue
			var from: String = "p2_" + control
			InputMap.add_action(action, InputMap.action_get_deadzone(from))
			for e in InputMap.action_get_events(from):
				if e is InputEventJoypadButton or e is InputEventJoypadMotion:
					var copy: InputEvent = e.duplicate()
					copy.device = slot
					InputMap.action_add_event(action, copy)


## Point every player's controller bindings in the Input Map at the right
## pad, so "Swap controllers" in the menu works.
func apply_pad_mapping() -> void:
	for slot in PLAYERS:
		var prefix := "p%d_" % (slot + 1)
		var device := pad_device(slot)
		for action in InputMap.get_actions():
			if not String(action).begins_with(prefix):
				continue
			for event in InputMap.action_get_events(action):
				if event is InputEventJoypadButton or event is InputEventJoypadMotion:
					event.device = device


## Short rumble on a player's controller (does nothing without one).
func rumble(slot: int, weak: float, strong: float, seconds: float) -> void:
	if not rumble_on:
		return
	var device := pad_device(slot)
	for id in Input.get_connected_joypads():
		if device == -1 or id == device:
			Input.start_joy_vibration(id, weak, strong, seconds)


## "CPU Hard" -> "hard", "Human" -> "" (not a CPU).
func cpu_difficulty(slot: int) -> String:
	var t := slot_type(slot)
	return t.trim_prefix("CPU ").to_lower() if t.begins_with("CPU") else ""


## What's in a slot for the current match type. A tag match and a Fatal
## 4-Way need all four, and a Triple Threat three, so an empty slot gets a
## Normal CPU (and a Triple Threat leaves Player 4 out). So does a Tornado Tag.
func slot_type(slot: int) -> String:
	var t := slots[slot]
	if mode != Mode.VS:
		return t
	if match_type == "triple" and slot == 3:
		return "Off"
	if t == "Off" and slot < players_needed():
		return "CPU Normal"
	return t


## How many slots the Vs match type has to fill (2 for most).
func players_needed() -> int:
	match match_type:
		"tag", "fatal4", "tornado": return 4
		"triple": return 3
	return 2


## Which of the four slots are playing in this Vs match (or tournament).
func active_slots() -> Array[int]:
	var list: Array[int] = []
	for i in slots.size():
		if match_type == "gauntlet" and i >= 2:
			break  # Gauntlet opponents after the first come from rumble_cpu.
		if match_type == "rumble" and mode == Mode.VS and i >= 2 and slots[i] != "Human":
			continue  # The other entrants come from rumble_cpu (players 3 and 4 can still join in).
		if slot_type(i) != "Off":
			list.append(i)
	return list


## Tag team and Tornado Tag: which team a slot is on (0 or 1).
func team_of(slot: int) -> int:
	if partners_together:
		return 0 if slot < 2 else 1
	return slot % 2


# --- Controls (rebinding) ---
# The defaults live in Project Settings > Input Map. Rebinding swaps an
# action's keyboard key (or its controller button) for a new one, and the
# changes are saved to user://controls.cfg so they stick.

## Bind `event` (a key, a controller button or a trigger) to player
## `slot`'s `control` ("attack", ...). It replaces that action's key, or
## its buttons and triggers.
func rebind(slot: int, control: String, event: InputEvent) -> void:
	var action := "p%d_%s" % [slot + 1, control]
	var is_key := event is InputEventKey
	for old in InputMap.action_get_events(action):
		if (is_key and old is InputEventKey) or (not is_key and _is_pad_button(old)):
			InputMap.action_erase_event(action, old)
	var e: InputEvent
	if is_key:
		e = InputEventKey.new()
		e.physical_keycode = (event as InputEventKey).physical_keycode
	elif event is InputEventJoypadMotion:
		e = _pad_event("LT" if event.axis == JOY_AXIS_TRIGGER_LEFT else "RT")
	else:
		e = _pad_event((event as InputEventJoypadButton).button_index)
	InputMap.action_add_event(action, e)
	apply_pad_mapping()
	save_controls()


## Can this be bound to a control on the Controls screen? A button, or a
## trigger pulled most of the way.
func is_bindable_pad_input(event: InputEvent) -> bool:
	if event is InputEventJoypadButton:
		return event.pressed
	return is_trigger(event) and event.axis_value > 0.6


func is_trigger(e: InputEvent) -> bool:
	return e is InputEventJoypadMotion and e.axis in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]


## A controller button or trigger (not the stick, which always walks).
func _is_pad_button(e: InputEvent) -> bool:
	return e is InputEventJoypadButton or is_trigger(e)


## A button (JOY_BUTTON_*) or "LT" / "RT" as an Input Map event.
func _pad_event(input: Variant) -> InputEvent:
	if input is String:
		var m := InputEventJoypadMotion.new()
		m.axis = JOY_AXIS_TRIGGER_LEFT if input == "LT" else JOY_AXIS_TRIGGER_RIGHT
		m.axis_value = 1.0
		return m
	var b := InputEventJoypadButton.new()
	b.button_index = int(input)
	return b


## Put one of PAD_LAYOUTS on player `slot`'s controller (keys stay as they are).
func apply_layout(slot: int, layout: String) -> void:
	var controls: Dictionary = PAD_LAYOUTS[layout]
	for control in controls:
		var action := "p%d_%s" % [slot + 1, control]
		for old in InputMap.action_get_events(action):
			if _is_pad_button(old):
				InputMap.action_erase_event(action, old)
		for input in controls[control]:
			InputMap.action_add_event(action, _pad_event(input))
	apply_pad_mapping()
	save_controls()


## Which of PAD_LAYOUTS player `slot`'s controller is set to, or "Custom".
func layout_of(slot: int) -> String:
	for layout in PAD_LAYOUTS:
		var same := true
		for control in PAD_LAYOUTS[layout]:
			var want: Array = PAD_LAYOUTS[layout][control].map(func(i): return str(i))
			var have: Array = _pad_inputs("p%d_%s" % [slot + 1, control]).map(func(i): return str(i))
			want.sort()
			have.sort()
			if want != have:
				same = false
				break
		if same:
			return layout
	return "Custom"


## The buttons ("LT" / "RT" for the triggers) bound to an action, leaving
## out the d-pad (it always walks).
func _pad_inputs(action: String) -> Array:
	var list := []
	for e in InputMap.action_get_events(action):
		if e is InputEventJoypadButton and not e.button_index in [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT]:
			list.append(e.button_index)
		elif is_trigger(e):
			list.append("LT" if e.axis == JOY_AXIS_TRIGGER_LEFT else "RT")
	return list


func reset_controls() -> void:
	InputMap.load_from_project_settings()
	add_extra_player_actions()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CONTROLS_FILE))
	apply_pad_mapping()


func save_controls() -> void:
	var cfg := ConfigFile.new()
	for slot in PLAYERS:
		for control in CONTROLS:
			var action := "p%d_%s" % [slot + 1, control]
			var keys: Array[int] = []
			var buttons: Array[int] = []
			var triggers: Array[String] = []
			for e in InputMap.action_get_events(action):
				if e is InputEventKey:
					keys.append(e.physical_keycode)
				elif e is InputEventJoypadButton:
					buttons.append(e.button_index)
				elif is_trigger(e):
					triggers.append("LT" if e.axis == JOY_AXIS_TRIGGER_LEFT else "RT")
			cfg.set_value(action, "keys", keys)
			cfg.set_value(action, "buttons", buttons)
			cfg.set_value(action, "triggers", triggers)
	cfg.save(CONTROLS_FILE)


func load_controls() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(CONTROLS_FILE) != OK:
		return
	for action in cfg.get_sections():
		if not InputMap.has_action(action):
			continue
		# Keep the stick bindings; swap keys, buttons and triggers for the
		# saved ones. (A file saved before the triggers could be rebound has
		# no "triggers": the default ones stay, minus the shield's old ones.)
		var triggers_saved := cfg.has_section_key(action, "triggers")
		for e in InputMap.action_get_events(action):
			if e is InputEventKey or e is InputEventJoypadButton or (triggers_saved and is_trigger(e)):
				InputMap.action_erase_event(action, e)
		for code in cfg.get_value(action, "keys", []):
			var k := InputEventKey.new()
			k.physical_keycode = code
			InputMap.action_add_event(action, k)
		for index in cfg.get_value(action, "buttons", []):
			InputMap.action_add_event(action, _pad_event(int(index)))
		for t in cfg.get_value(action, "triggers", []):
			InputMap.action_add_event(action, _pad_event(str(t)))


## "F", "Space / M": the keys bound to player `slot`'s `control`.
func key_names(slot: int, control: String) -> String:
	var names: Array[String] = []
	for e in InputMap.action_get_events("p%d_%s" % [slot + 1, control]):
		if e is InputEventKey:
			names.append(OS.get_keycode_string(e.physical_keycode).replace("Kp ", "Num"))
	return " / ".join(names) if names else "-"


## "A", "LB / RT": the controller buttons (and triggers) for `control`,
## named the way player `slot`'s controller labels them.
func pad_names(slot: int, control: String) -> String:
	var names: Array[String] = []
	for e in InputMap.action_get_events("p%d_%s" % [slot + 1, control]):
		if e is InputEventJoypadButton:
			names.append(button_name(e.button_index, slot))
		elif is_trigger(e):
			names.append(button_name("LT" if e.axis == JOY_AXIS_TRIGGER_LEFT else "RT", slot))
	return " / ".join(names) if names else "-"


## What player `slot`'s controller calls a button: "A" on an Xbox pad,
## "Cross" on a PlayStation one, "B" on a Switch one. `input` is a
## JOY_BUTTON_* or "LT" / "RT".
func button_name(input: Variant, slot := 0) -> String:
	var names: Dictionary = PAD_NAMES
	match pad_kind(slot):
		"playstation": names = PAD_NAMES_PS
		"switch": names = PAD_NAMES_SWITCH
	if names.has(input):
		return names[input]
	return PAD_NAMES.get(input, "Button %s" % input)


## "xbox", "playstation" or "switch": the Button Prompts setting, or with it
## on Auto, what kind of controller player `slot` has (by its name).
func pad_kind(slot := 0) -> String:
	if pad_style != "auto":
		return pad_style
	var joys := Input.get_connected_joypads()
	if joys.is_empty():
		return "xbox"
	var device := pad_device(slot)
	var id: int = device if device in joys else joys[0]
	return pad_kind_for_name(Input.get_joy_name(id))


static func pad_kind_for_name(joy_name: String) -> String:
	var n := joy_name.to_lower()
	for word in ["playstation", "dualsense", "dualshock", "ps3", "ps4", "ps5", "sony"]:
		if word in n:
			return "playstation"
	for word in ["nintendo", "switch", "pro controller", "joy-con", "joycon"]:
		if word in n:
			return "switch"
	return "xbox"


## Player `slot`'s stick (the left one, or the right) with a round dead
## zone taken out: nothing inside stick_deadzone, then 0 to 1 beyond it.
## With one person playing it reads whichever pad's stick is pushed furthest.
func stick(slot: int, right := false) -> Vector2:
	if fake_sticks.has(slot):
		return apply_deadzone(fake_sticks[slot][1 if right else 0], stick_deadzone)
	var device := pad_device(slot)
	var x_axis := JOY_AXIS_RIGHT_X if right else JOY_AXIS_LEFT_X
	var y_axis := JOY_AXIS_RIGHT_Y if right else JOY_AXIS_LEFT_Y
	var best := Vector2.ZERO
	for id in Input.get_connected_joypads():
		if device != -1 and id != device:
			continue
		var v := Vector2(Input.get_joy_axis(id, x_axis), Input.get_joy_axis(id, y_axis))
		if v.length() > best.length():
			best = v
	return apply_deadzone(best, stick_deadzone)


static func apply_deadzone(v: Vector2, zone: float) -> Vector2:
	var length := v.length()
	if length <= zone:
		return Vector2.ZERO
	return v / length * minf((length - zone) / (1.0 - zone), 1.0)


## A stick direction snapped to the nearest of 8 (each part -1, 0 or 1),
## or zero if it isn't pushed `past` far. Every direction gets the same
## 45 degree slice, so diagonals don't slip to straight (or back).
static func dir8(v: Vector2, past := 0.5) -> Vector2i:
	if v.length() < past:
		return Vector2i.ZERO
	var step := roundi(v.angle() / (PI / 4.0))
	var snapped := Vector2.from_angle(step * PI / 4.0)
	return Vector2i(roundi(snapped.x), roundi(snapped.y))
