class_name Entrance
extends Node
## Ring entrances before a match: the house lights go down, the music hits,
## and each wrestler walks out of the tunnel, down the runway through the
## crowd, in through the gate in the barricade, up the ring steps (or up onto
## the apron) and in, and plays to the crowd while the pyro goes off and their
## name comes up on screen. A cage, or Hell in a Cell, waits up in the rafters
## and comes down once they're all in.
##
## main.gd adds one of these and awaits run() before the 3-2-1 (only when
## the match was started from character select, so a rematch or a test
## goes straight to the bell). Strike / Jump / Enter skips the wrestler who's
## coming out, Start / Esc skips the rest.
##
## The wrestler is walked about by hand (state FINISHED, like the victim of
## a finisher), so nothing in the match can touch them on the way.
##
## Champions (Wrestler.belt, see scripts/titles.gd) come out last, wearing the
## belt, and hold it up in the ring once they've posed. Before a title match
## the referee holds the belt up in the middle of the ring.

## Entrance styles. Created wrestlers pick one in Create a Wrestler.
##  walk    - walking speed (pixels a second); "run" runs instead
##  dim     - how dark the house gets (0 = normal, 1 = one spotlight)
##  pyro    - fire off every ring post when they pose
##  sparks  - sparks raining from the rafters instead
##  stomp   - the camera shakes with every step
##  glass   - a crash and a white flash when the music hits
##  flip    - flips over the top rope instead of climbing in
##  gong    - a gong, flames on the posts, and it's dark
const STYLES := {
	"pyro": {"name": "Pyro", "desc": "Walks out, poses, and fire shoots off every ring post.",
			"walk": 170.0, "dim": 0.7, "pyro": true, "poses": [["taunt", 0.9], ["flex", 1.1]]},
	"showman": {"name": "Showman", "desc": "Struts to the ring, plays to the crowd, and gold sparks rain down.",
			"walk": 150.0, "dim": 0.6, "sparks": true, "strut": true, "poses": [["point", 0.8], ["taunt", 0.8], ["point_up", 0.9]]},
	"glass": {"name": "Glass Shatter", "desc": "CRASH! A flash of white, a fast stomp to the ring, then a toast.",
			"walk": 230.0, "dim": 0.5, "glass": true, "pyro": true, "poses": [["point_up", 0.7], ["toast", 1.1]]},
	"dark": {"name": "Lights Out", "desc": "A gong, then darkness. One slow walk in the spotlight. Flames on the posts.",
			"walk": 115.0, "dim": 1.0, "gong": true, "poses": [["throat_slash", 1.0], ["point_up", 1.2]]},
	"flyer": {"name": "High Flyer", "desc": "Sprints out and flips over the top rope. Sparks everywhere.",
			"walk": 330.0, "run": true, "dim": 0.6, "flip": true, "sparks": true, "poses": [["point_up", 0.8], ["sign", 0.9]]},
	"giant": {"name": "Giant", "desc": "Every step shakes the building. Steps over the top rope like it isn't there.",
			"walk": 105.0, "dim": 0.7, "stomp": true, "pyro": true, "poses": [["hulk", 1.0], ["flex", 1.1]]},
	"boss": {"name": "The Boss", "desc": "A power walk. No pyro: who do you think pays for it?",
			"walk": 140.0, "dim": 0.35, "strut": true, "poses": [["strut", 0.6], ["point", 1.2]]},
	"sprint": {"name": "Sprint", "desc": "Flat out from the back to the ring, then shakes the ropes. Pyro on every post.",
			"walk": 380.0, "run": true, "dim": 0.6, "pyro": true, "poses": [["hulk", 1.0], ["flex", 0.9]]},
}
const STYLE_ORDER := ["pyro", "showman", "glass", "dark", "flyer", "giant", "boss", "sprint"]
const PYRO_COLORS := {
	"Fire": [255, 140, 40], "Gold": [255, 210, 70], "Red": [240, 40, 40], "Blue": [70, 140, 255],
	"Green": [70, 230, 90], "Purple": [190, 80, 255], "Pink": [255, 100, 190], "White": [235, 240, 255],
}
const PYRO_ORDER := ["Fire", "Gold", "Red", "Blue", "Green", "Purple", "Pink", "White"]
## Picked in Create a Wrestler on top of the style ("" = the style's own).
## What goes off:
const PYRO_KINDS := {
	"": "The style's own", "none": "None", "posts": "Fire on the ring posts", "sparks": "Sparks from the rafters",
	"fireworks": "Fireworks over the ring", "runway": "Flames down the runway", "all": "All of it",
}
## How the house lights go:
const LIGHTS := {"": "The style's own", "bright": "Lights up", "dim": "Dimmed", "dark": "Lights out", "strobe": "Strobe"}
## The color of the spotlight and the lights over the ring ("pyro" = the pyro's):
const LIGHT_COLORS := ["", "pyro", "Fire", "Gold", "Red", "Blue", "Green", "Purple", "Pink"]
## How they get into the ring:
const WAYS_IN := {
	"": "The style's own", "steps": "Up the steps", "slide": "Slide under the ropes",
	"flip": "Flip over the top rope", "over": "Step over the top rope",
}
## Poses to pick from for the end of the entrance (frame names, WrestlerView).
const POSES := {
	"": "The style's own", "flex": "Double biceps", "taunt": "Arms up", "point": "Point", "point_up": "Point to the sky",
	"sign": "Hand signs", "hulk": "Power up", "toast": "Toast", "throat_slash": "Throat slash", "shush": "Shhh",
	"wave": "You can't see me", "jig": "Jig", "strut": "Strut", "present": "Show off the snake", "strum": "Guitar",
	"worm_eat": "Eat worms", "spit": "Water spit", "salute": "Salute",
	"claw": "The claw", "choke_lift": "Choke", "sit_up": "Sit up",
}

## The built-in wrestlers' entrances: style, pyro color and their own poses.
const BUILTIN := {
	"hank": {"style": "pyro", "pyro": "Gold", "poses": [["hulk", 0.8], ["taunt", 0.7], ["point", 0.9]]},
	"duke": {"style": "showman", "pyro": "Pink", "poses": [["point", 0.7], ["sign", 1.2]]},
	"rayo": {"style": "flyer", "pyro": "Blue", "poses": [["point_up", 0.8], ["flex", 0.8]]},
	"boulder": {"style": "pyro", "pyro": "Fire", "poses": [["point", 0.8], ["point_up", 1.1]]},
	"colossus": {"style": "giant", "pyro": "Fire", "poses": [["hulk", 1.0], ["choke_lift", 1.0]]},
	"jacques": {"style": "giant", "pyro": "White", "poses": [["hulk", 1.2], ["taunt", 1.0]]},
	"clover": {"style": "showman", "pyro": "Green", "poses": [["jig", 1.2], ["point", 0.8]]},
	"silas": {"style": "dark", "pyro": "Green", "poses": [["present", 1.6], ["shush", 0.8]]},
	"clint": {"style": "glass", "pyro": "Blue", "poses": [["point", 0.6], ["toast", 1.4]]},
	"digger": {"style": "dark", "pyro": "Purple", "poses": [["sit_up", 0.9], ["throat_slash", 1.2]]},
	"rex": {"style": "showman", "pyro": "Gold", "poses": [["strut", 0.8], ["taunt", 1.0]]},
	"mangler": {"style": "dark", "pyro": "Fire", "poses": [["claw", 1.2], ["taunt", 0.8]]},
	"santos": {"style": "boss", "pyro": "Gold", "poses": [["point", 0.8], ["flex", 1.0]]},
	"hayden": {"style": "pyro", "pyro": "Pink", "poses": [["point_up", 0.9], ["taunt", 0.9]]},
	"brent": {"style": "pyro", "pyro": "Pink", "poses": [["point", 0.8], ["flex", 0.9]]},
	"hustle": {"style": "showman", "pyro": "Green", "poses": [["wave", 1.0], ["point_up", 0.9]]},
	"ronan": {"style": "pyro", "pyro": "Blue", "poses": [["point_up", 0.9], ["hulk", 1.0]]},
	"mcmann": {"style": "boss", "pyro": "Gold", "poses": [["strut", 0.7], ["point", 1.3]]},
	"shay": {"style": "flyer", "pyro": "Red", "poses": [["jig", 1.0], ["point", 0.8]]},
	"johnny": {"style": "showman", "pyro": "Gold", "poses": [["strum", 1.4], ["jig", 0.8]]},
	"spike": {"style": "glass", "pyro": "White", "poses": [["point", 0.8], ["point_up", 1.0]]},
	"bjorn": {"style": "pyro", "pyro": "Red", "poses": [["hulk", 1.0], ["flex", 1.0]]},
	"creeper": {"style": "dark", "pyro": "Red", "poses": [["worm_eat", 1.4], ["hulk", 0.9]]},
	"sarge": {"style": "boss", "pyro": "Green", "poses": [["salute", 1.2], ["point", 0.8]]},
	"vance": {"style": "pyro", "pyro": "White", "poses": [["taunt", 1.4], ["point", 0.6]]},
	"wildfire": {"style": "sprint", "pyro": "Pink", "poses": [["hulk", 1.0], ["flex", 0.9], ["taunt", 0.8]]},
	"hunter": {"style": "pyro", "pyro": "Green", "poses": [["spit", 1.4], ["flex", 1.0]]},
	"glitter": {"style": "showman", "pyro": "Gold", "poses": [["present", 1.2], ["point", 0.9]]},
	"inferno": {"style": "giant", "pyro": "Red", "poses": [["taunt", 1.2], ["slam_kneel", 0.9], ["hulk", 0.8]]},
	"bastion": {"style": "pyro", "pyro": "White", "poses": [["crouch", 1.2], ["hulk", 0.9], ["point_up", 0.7]]},
	"kirk": {"style": "pyro", "pyro": "Gold", "poses": [["point_up", 1.0], ["flex", 0.9]]},
	"jace": {"style": "flyer", "pyro": "Purple", "poses": [["sign", 1.2], ["point_up", 0.8]]},
	"mack": {"style": "pyro", "pyro": "Purple", "poses": [["point", 1.0], ["point_up", 0.8]]},
	"goldbrick": {"style": "giant", "pyro": "Fire", "poses": [["hulk", 1.4], ["flex", 0.9]]},
	"stingray": {"style": "dark", "pyro": "White", "poses": [["point_up", 1.4], ["taunt", 0.8]]},
	"shin": {"style": "showman", "pyro": "Red", "poses": [["jig", 1.2], ["taunt", 0.9], ["point", 0.6]]},
	"rusty": {"style": "showman", "pyro": "Gold", "poses": [["jig", 1.2], ["point", 0.9]]},
	"ricky": {"style": "pyro", "pyro": "Fire", "poses": [["hulk", 1.0], ["point_up", 0.9]]},
	"billion": {"style": "boss", "pyro": "Gold", "poses": [["taunt", 1.2], ["point", 0.9]]},
	"flawless": {"style": "glass", "pyro": "White", "poses": [["point", 0.8], ["flex", 1.0]]},
	"yokohama": {"style": "giant", "pyro": "Red", "poses": [["hulk", 1.2], ["point_up", 0.8]]},
	"sheik": {"style": "boss", "pyro": "Red", "poses": [["flex", 1.0], ["point", 0.9]]},
	"marty": {"style": "flyer", "pyro": "Pink", "poses": [["point_up", 0.9], ["taunt", 0.8]]},
	"anvil": {"style": "pyro", "pyro": "Pink", "poses": [["hulk", 1.1], ["flex", 0.9]]},
	"owen": {"style": "pyro", "pyro": "Blue", "poses": [["point", 0.8], ["point_up", 1.0]]},
	"bulldog": {"style": "pyro", "pyro": "Red", "poses": [["flex", 1.0], ["point_up", 0.9]]},
	"kojo": {"style": "showman", "pyro": "Green", "poses": [["jig", 1.2], ["point_up", 0.8]]},
	"bigeli": {"style": "showman", "pyro": "Blue", "poses": [["flex", 1.0], ["jig", 1.0]]},
	"xander": {"style": "showman", "pyro": "Purple", "poses": [["sign", 1.0], ["jig", 1.0]]},
}

const WALK_CYCLE_TIME := 0.9      ## Seconds per walk cycle (8 frames)...
const RUN_CYCLE_TIME := 0.5       ## ...and run cycle (6 frames).

var main: Node                    ## main.gd.
var skipped_all := false
var _skip := false                ## Skip the one coming out now.
var _arena: Arena
var _ring: StageBlock
var _floor_y := 620.0
var _audio: Node
var _ui: CanvasLayer
var _card: Control
var _name_label: Label
var _style_label: Label
var _bio_label: Label
var _bar: ColorRect
var _hint: Label
var _flash: ColorRect
var _flames: Array[CPUParticles3D] = []
var _screen_color := Color.BLACK  ## The screen over the tunnel, before we lit it up.
var _house := 1.0                 ## The arena's house lights before we started.
var _following: Wrestler = null   ## The camera keeps this one in shot.
var _belt: BeltProp = null        ## A champion's belt, held up.
var _belt_icon: TextureRect       ## The belt on a champion's name card.
var _runway_flames: Array[CPUParticles3D] = []  ## Down both sides of the runway (made when someone wants them).
var _light_colors := {}           ## The arena's lights -> their color before we started.
var _strobe := false              ## The lights are strobing (walking out with "strobe").
var _strobe_time := 0.0


## How `id` comes to the ring: {"style", "pyro", "poses"}, and what they
## picked in Create a Wrestler on top of it: "fx" (PYRO_KINDS), "lights"
## (LIGHTS), "light" (LIGHT_COLORS) and "way_in" (WAYS_IN), "" for the style's own.
static func entrance_of(id: String) -> Dictionary:
	var e: Dictionary = {}
	if id != "" and Roster.has(id):
		e = (Roster.info(id).get("entrance", BUILTIN.get(id, {})) as Dictionary).duplicate(true)
	var style: String = e.get("style", "pyro")
	if not STYLES.has(style):
		style = "pyro"
	e["style"] = style
	if not PYRO_COLORS.has(e.get("pyro", "")):
		e["pyro"] = "Fire"
	var poses: Array = e.get("poses", [])
	if e.get("pose", "") != "":  # One pose picked in the editor: theirs, then the style's last one.
		poses = [[e["pose"], 1.2], STYLES[style]["poses"][-1]]
	if poses.is_empty():
		poses = STYLES[style]["poses"]
	e["poses"] = poses
	for key in [["fx", PYRO_KINDS.keys()], ["lights", LIGHTS.keys()], ["light", LIGHT_COLORS], ["way_in", WAYS_IN.keys()]]:
		var v = e.get(key[0], "")
		e[key[0]] = v if (key[1] as Array).has(v) else ""
	return e


## The style, with their own picks laid over it. On top of STYLES' keys:
##  posts     - fire off every ring post when they pose
##  rain      - sparks raining down when they pose
##  fireworks - fireworks bursting over the ring
##  runway    - jets of flame down both sides of the runway as they come out
##  strobe    - the lights strobe while they walk out
##  slide     - slides in under the bottom rope
##  step_over - just steps over the top rope
static func style_of(e: Dictionary) -> Dictionary:
	var s: Dictionary = STYLES.get(e.get("style", "pyro"), STYLES["pyro"]).duplicate(true)
	s["posts"] = s.get("pyro", false) or s.get("gong", false)
	s["rain"] = s.get("sparks", false) or s.get("pyro", false)
	s["step_over"] = s.get("stomp", false)
	match e.get("fx", ""):
		"none":
			s["posts"] = false
			s["rain"] = false
		"posts":
			s["posts"] = true
			s["rain"] = false
		"sparks":
			s["posts"] = false
			s["rain"] = true
		"fireworks":
			s["posts"] = false
			s["rain"] = false
			s["fireworks"] = true
		"runway":
			s["runway"] = true
		"all":
			s["posts"] = true
			s["rain"] = true
			s["fireworks"] = true
			s["runway"] = true
	match e.get("lights", ""):
		"bright":
			s["dim"] = 0.15
		"dim":
			s["dim"] = 0.6
		"dark":
			s["dim"] = 1.0
		"strobe":
			s["dim"] = 0.85
			s["strobe"] = true
	match e.get("way_in", ""):
		"steps":
			s["flip"] = false
			s["step_over"] = false
		"slide":
			s["flip"] = false
			s["step_over"] = false
			s["slide"] = true
		"flip":
			s["flip"] = true
		"over":
			s["flip"] = false
			s["step_over"] = true
	return s


func _init(match_node: Node = null) -> void:
	main = match_node


func _ready() -> void:
	_arena = main.arena
	_ring = main.ring
	_floor_y = main.get_node("Gameplay/Floor").global_position.y
	_audio = get_node_or_null("/root/Audio")
	_house = _arena.house_lights
	_build_ui()
	_build_set()
	_arena.hoist(true)  # Any cage goes up out of the way...
	_arena.open_gate(true, 0.0)
	if _arena.tunnel_screen:
		_screen_color = _arena.tunnel_screen.emission
	_light_colors[_arena.spotlight] = _arena.spotlight.light_color
	for light: Light3D in _arena._fill_energy:
		_light_colors[light] = light.light_color


## Bring everyone out, one at a time. Awaits until they're all in the ring.
func run(list: Array) -> void:
	var rest := {}
	for w: Wrestler in list:
		rest[w] = {"pos": w.global_position, "depth": w.depth, "facing": w.facing, "state": w.state}
		w.state = Wrestler.State.OUT  # Not out here yet: hidden.
	if main.pause_menu:
		main.pause_menu.set_process_input(false)
	main.get_node("HUD").visible = false
	for c in _arena.get_children():
		if c is WrestlerView:
			(c as WrestlerView).tag.visible = false
	# The challengers first, the champions last (each keeps their own side).
	var order: Array[int] = []
	for champs in [false, true]:
		for i in list.size():
			if ((list[i] as Wrestler).belt != "") == champs:
				order.append(i)
	# Tag teams and stablemates on the same side come out together
	# (scripts/tag_teams.gd): the legal man leads, his partner beside him.
	var buddies := {}
	var groups: Dictionary = main.get("tag_team_of") if main.get("tag_team_of") != null else {}
	for team in groups:
		var side: Array[Wrestler] = []
		for w: Wrestler in list:
			if w.team == team:
				side.append(w)
		if side.size() == 2:
			var lead := 0 if rest[side[1]]["state"] == Wrestler.State.APRON else 1
			buddies[side[lead]] = [side[1 - lead], groups[team]]
			buddies[side[1 - lead]] = [null, ""]  # (Comes out with them.)
	for i in order:
		var w: Wrestler = list[i]
		if buddies.has(w) and buddies[w][0] == null:
			continue
		w.state = Wrestler.State.FINISHED
		var buddy: Wrestler = buddies[w][0] if buddies.has(w) else null
		if buddy:
			buddy.state = Wrestler.State.FINISHED
		if not skipped_all:
			await _bring_out(w, i, rest[w], buddy, rest.get(buddy, {}), buddies[w][1] if buddy else "")
		_restore(w, rest[w])
		if buddy:
			_restore(buddy, rest[buddy])
	if main.title_belt != "" and not skipped_all:
		await _present_title()
	_finish()


func _restore(w: Wrestler, r: Dictionary) -> void:
	if _belt:
		_belt.drop()
	w.wearing_belt = false  # Handed to the ref.
	w.pose_override = ""
	w.carry_rotation = 0.0
	w.global_position = r["pos"]
	w.depth = r["depth"]
	w.facing = r["facing"]
	w.velocity = Vector2.ZERO
	w.depth_velocity = 0.0
	w.state = r["state"]


func _finish() -> void:
	_arena.lights_up()
	_arena.camera.shot = {}
	create_tween().tween_property(_arena, "house_lights", _house, 0.6)
	for f in _flames + _runway_flames:
		f.emitting = false
	_strobe = false
	_arena.spotlight.visible = true
	_color_lights(Color.WHITE, 0.0)
	if _audio:
		_audio.stop_music()
	if main.pause_menu:
		main.pause_menu.set_process_input(true)
	main.get_node("HUD").visible = true
	for c in _arena.get_children():
		if c is WrestlerView:
			(c as WrestlerView).tag.visible = true
	_ui.queue_free()
	_arena.hoist(false, 1.5)  # ...and comes back down for the bell.
	_arena.open_gate(false)
	_light_screen(_screen_color, 1.0)
	queue_free()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("menu") or event.is_action_pressed("ui_cancel"):
		_skip = true
		skipped_all = true
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_accept") or event.is_action_pressed("p1_attack") or event.is_action_pressed("p1_jump") \
			or event.is_action_pressed("p2_attack") or event.is_action_pressed("p2_jump"):
		_skip = true
		get_viewport().set_input_as_handled()


## Skip the one coming out (or, with `all`, everyone left). For tests too.
func skip(all := false) -> void:
	_skip = true
	skipped_all = skipped_all or all


# ------------------------------------------------------------ one entrance

## `buddy`: their tag partner (or stablemate), coming out with them as
## `group` (a TagTeams key), to the team's music, under the team's name.
func _bring_out(w: Wrestler, i: int, r: Dictionary, buddy: Wrestler = null, buddy_r := {}, group := "") -> void:
	_skip = false
	var id := w.character
	var e := entrance_of(id)
	var info := Roster.info(id) if id != "" and Roster.has(id) else {"name": w.tag, "bio": ""}
	var pair_poses: Array = []
	var theme := Roster.theme(id) if id != "" else "theme_menu"
	if buddy and group != "":
		var g := TagTeams.group(group)
		var ge: Dictionary = g["entrance"]
		e["style"] = ge["style"]
		e["pyro"] = ge["pyro"]
		e["fx"] = ""
		e["lights"] = ""
		e["light"] = "pyro"
		e["way_in"] = ""
		var members: Array = g["members"]
		var first := members.find(id) <= members.find(buddy.character) or members.find(buddy.character) < 0
		for p in ge["poses"]:
			pair_poses.append([p[0] if first else p[1], p[1] if first else p[0], p[2]])
		e["poses"] = []
		for p in pair_poses:
			e["poses"].append([p[0], p[2]])
		info = {"name": g["name"], "bio": "%s & %s" % [Roster.info(id)["name"], Roster.info(buddy.character)["name"]]}
		theme = String(ge["theme"])
		if not ResourceLoader.exists("res://audio/music/%s.ogg" % theme):
			theme = Roster.theme(id)
	var style := style_of(e)
	var pyro := _pyro_color(e["pyro"])
	var side := -1.0 if i % 2 == 0 else 1.0   # Player 1 (and 3) from the left, 2 (and 4) from the right.
	var to_apron: bool = r["state"] == Wrestler.State.APRON
	var beside := Vector3(-side * 34.0, 0.0, -26.0)  # Where the buddy walks, next to them.

	# Where they walk: out of the tunnel, down the runway to the gate, then
	# round to the ring. The one coming in on the left goes up the steps in
	# the back left corner; the other hops up onto the back apron on the right.
	var mid_x := _ring.global_position.x
	var half := _ring.width / 2.0
	var back := -_ring.depth / 2.0
	var deck_y := _floor_y - Arena.RUNWAY_HEIGHT
	var gate_depth: float = _arena.gate_depth()
	var start := Vector3(mid_x, deck_y, Arena.TUNNEL_DEPTH + 20.0)
	var ramp := Vector3(mid_x, deck_y, gate_depth - Arena.RAMP_LENGTH)
	var gate := Vector3(mid_x, _floor_y, gate_depth + 40.0)
	var spot_depth := clampf(r["depth"], back + 40.0, -back - 40.0)
	var steps := _steps_x(side)
	var corner_x: float = steps if not is_nan(steps) else mid_x + side * (half - 80.0)
	var ringside := Vector3(corner_x, _floor_y, back - 40.0)
	if not is_nan(steps):
		ringside.z = back - 3.0 * main.STEP_TREAD - 20.0  # The foot of the steps.
	var apron := Vector3(corner_x, _ring.global_position.y, back - 4.0)
	var inside := Vector3(corner_x, _ring.global_position.y, back + 60.0)
	var spot := Vector3(r["pos"].x, _ring.global_position.y, r["depth"])
	if to_apron:  # Tag partners: round to their own corner of the ring.
		ringside = Vector3(mid_x + side * (half + 36.0), _floor_y, spot_depth)
	_place(w, start, int(side))
	w.wearing_belt = w.belt != "" and w.belt_sheet != null
	if buddy:
		_place(buddy, start + beside, int(side))
		buddy.wearing_belt = buddy.belt != "" and buddy.belt_sheet != null
	_light_screen(pyro, 2.5)

	# Lights down (in their color), music up, name on screen.
	var light := Color.WHITE
	if e["light"] == "pyro":
		light = pyro
	elif e["light"] != "":
		light = _pyro_color(e["light"])
	_color_lights(light, 0.0 if e["light"] == "" else 0.6)
	_strobe = style.get("strobe", false)
	_arena.spotlight_on(Arena.to_3d(Vector2(start.x, start.y), start.z), 1.0)
	create_tween().tween_property(_arena, "house_lights", _house * (1.0 - 0.7 * float(style["dim"])), 0.5)
	_show_card(info, e, pyro, w.belt)
	var manager: Manager = main.manager_of(w) if main.has_method("manager_of") else null
	if manager and w.belt == "":
		_style_label.text = "MAKING THEIR WAY TO THE RING, WITH %s..." % Managers.name_of(manager.id).to_upper()
	_follow(w, 4.2, true)
	if _audio:
		_audio.play_music(theme, 0.0)
		_audio.crowd("pop", -4.0)
	if style.get("gong"):
		if _audio:
			_audio.play("gong")
		for f in _flames:
			_tint_flame(f, pyro)
		await _wait(1.0)
	if style.get("glass"):
		if _audio:
			_audio.play("shield_break")
			_audio.play("table_break", null, -4.0)
		_flash.color.a = 0.9
		create_tween().tween_property(_flash, "color:a", 0.0, 0.5)
		_arena.camera.add_shake(0.5)
		await _wait(0.5)
	await _wait(0.4)
	if style.get("runway"):
		_fire_runway(pyro, mid_x, deck_y, ramp.z)

	# Out of the tunnel, down the runway, through the gate and over to the ring.
	var speed: float = style["walk"]
	await _walk_pair(w, buddy, start, ramp, beside, speed, style)
	await _walk_pair(w, buddy, ramp, Vector3(mid_x, _floor_y, gate_depth), beside, speed, style)  # Down the slope.
	await _walk_pair(w, buddy, Vector3(mid_x, _floor_y, gate_depth), gate, beside, speed, style)
	_follow(w, 6.0, false, 0.62)  # Up high, to see over the ring to the back of it.
	if buddy:
		_buddy_left = 1
		_buddy_in(buddy, gate + beside, buddy_r, speed, style)  # Off to their own spot.
	await _walk(w, gate, ringside, speed, style)
	if to_apron:
		await _wait_buddy()
		_card_out()
		return
	if style.get("flip"):
		await _arc(w, ringside, inside, 150.0, 0.7, ["crouch", "tuck", "fall"], -side)
	elif style.get("slide"):
		# Onto the floor by the apron, a dive onto the mat, under the bottom rope.
		var edge := Vector3(corner_x, _floor_y, back - 30.0)
		await _walk(w, ringside, edge, speed, style)
		await _arc(w, edge, Vector3(corner_x, _ring.global_position.y, back - 4.0), 18.0, 0.25, ["crouch", "lie_down"])
		await _arc(w, Vector3(corner_x, _ring.global_position.y, back - 4.0), inside, 0.0, 0.4, ["lie_down"])
		await _arc(w, inside, inside, 6.0, 0.3, ["kip_tuck", "getup_rise"])
	else:
		var from := ringside
		if not is_nan(steps):  # Up the steps, one tread at a time.
			for k in range(2, -1, -1):
				var tread := Vector3(corner_x, _floor_y - _ring.thickness / 4.0 * (3 - k),
						back - main.STEP_TREAD * (k + 0.5))
				await _arc(w, from, tread, 12.0, 0.22 if not style.get("stomp") else 0.3, ["walk_1", "walk_5"])
				from = tread
		await _arc(w, from, apron, 30.0 if is_nan(steps) else 15.0, 0.35 if is_nan(steps) else 0.25, ["crouch", "rise", "crouch"])
		if style.get("step_over"):
			await _arc(w, apron, inside, 40.0, 0.4, ["stomp", "stomp", "idle"])  # Just steps over.
		else:
			await _arc(w, apron, inside, 70.0, 0.45, ["rise", "apex", "crouch"])
	if _skip:
		_card_out()
		return
	if _audio:
		_audio.play("land_1", Vector2(inside.x, inside.y))
	await _walk(w, inside, spot, speed * 0.8, style)

	# Play to the crowd.
	w.facing = int(signf(mid_x - w.global_position.x)) if absf(mid_x - w.global_position.x) > 1.0 else int(-side)
	_arena.camera.shot = {"focus": (_at(w) + Arena.to_3d(_ring.global_position, 0.0)) / 2.0 + Vector3(0, 0.5, 0),
			"distance": 6.2, "tilt": 0.3, "speed": 2.5}
	_following = null  # Hold the shot: the posts are in it, for the pyro.
	_strobe = false
	_arena.spotlight.visible = true
	await _wait_buddy()
	_celebrate(w, style, pyro)
	if buddy and buddy.state == Wrestler.State.FINISHED and buddy_r.get("state") != Wrestler.State.APRON:
		buddy.facing = int(signf(mid_x - buddy.global_position.x)) if absf(mid_x - buddy.global_position.x) > 1.0 else w.facing
	for k in e["poses"].size():
		var p: Array = e["poses"][k]
		if _skip:
			break
		w.pose_override = p[0]
		if buddy and k < pair_poses.size():
			buddy.pose_override = pair_poses[k][1]
		await _wait(float(p[1]))
	if buddy:
		buddy.pose_override = "idle"
	if w.belt != "" and not _skip:
		await _hold_up_belt(w)
	w.pose_override = "idle"
	await _wait(0.35)
	_card_out()


## Walk `w` from `from` to `to`, and `buddy` (if any) alongside, `beside` them.
func _walk_pair(w: Wrestler, buddy: Wrestler, from: Vector3, to: Vector3, beside: Vector3, speed: float, style: Dictionary) -> void:
	if buddy:
		_walk(buddy, from + beside, to + beside, speed, style)
	await _walk(w, from, to, speed, style)


var _buddy_left := 0  ## A partner still on their way to their spot.

## A partner, from the gate to where they start the match: round to their
## corner of the apron (a Tag Team match), or up onto the apron and over the
## ropes to their spot in the ring.
func _buddy_in(b: Wrestler, from: Vector3, r: Dictionary, speed: float, style: Dictionary) -> void:
	var mid_x := _ring.global_position.x
	var half := _ring.width / 2.0
	var spot_depth := clampf(r["depth"], -_ring.depth / 2.0 + 40.0, _ring.depth / 2.0 - 40.0)
	if r["state"] == Wrestler.State.APRON:
		var side := signf(r["pos"].x - mid_x) if absf(r["pos"].x - mid_x) > 1.0 else 1.0
		await _walk(b, from, Vector3(mid_x + side * (half + 36.0), _floor_y, spot_depth), speed, style)
	else:
		var front := _ring.depth / 2.0
		var outside := Vector3(r["pos"].x, _floor_y, front + 40.0)
		await _walk(b, from, outside, speed, style)
		var apron := Vector3(r["pos"].x, _ring.global_position.y, front + 4.0)
		await _arc(b, outside, apron, 30.0, 0.35, ["crouch", "rise", "crouch"])
		var spot := Vector3(r["pos"].x, _ring.global_position.y, r["depth"])
		await _arc(b, apron, spot, 70.0, 0.5, ["rise", "apex", "crouch"])
	b.pose_override = "idle"
	_buddy_left = 0


func _wait_buddy() -> void:
	var left := 6.0
	while _buddy_left > 0 and left > 0.0 and not _skip and is_inside_tree():
		await get_tree().process_frame
		left -= get_process_delta_time()


## A champion takes the belt off and holds it up high. Flashbulbs.
func _hold_up_belt(w: Wrestler) -> void:
	w.wearing_belt = false
	if _belt == null:
		_belt = BeltProp.new(w.belt, main)
		_arena.add_child(_belt)
	_belt.texture = Titles.held_texture(w.belt)
	_belt.hold(w)
	_arena.cheer()
	_arena.spotlight_on(_at(w), 1.6)
	_arena.camera.shot = {"focus": _at(w) + Vector3(0, 0.9, 0), "distance": 4.4, "tilt": 0.2, "speed": 3.0}
	if _audio:
		_audio.crowd("cheer")
	for k in 5:
		var where := _at(w) + Vector3(randf_range(-2.5, 2.5), randf_range(1.0, 2.5), randf_range(1.0, 3.0))
		get_tree().create_timer(0.1 + k * 0.22).timeout.connect(func():
			if is_instance_valid(_arena):
				_arena.fx._flash(where, 0.6, Color.WHITE, 0.12))
	await _wait(1.6)
	_belt.drop()


## Before a title match: the ref holds the belt up between them.
func _present_title() -> void:
	var ref: Referee = main.referee
	if ref == null:
		return
	_skip = false
	_name_label.text = Titles.NAMES[main.title_belt].to_upper()
	_style_label.text = "THIS MATCH IS FOR THE"
	_style_label.add_theme_color_override("font_color", UiStyle.GOLD)
	_bio_label.text = "Champion: %s" % Titles.holder_line(main._title_holders)
	_bar.color = UiStyle.GOLD
	_set_card_belt(main.title_belt)
	create_tween().tween_property(_card, "position:x", 40.0, 0.35).from(-700.0).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	ref.present_belt(2.4)
	if _belt == null:
		_belt = BeltProp.new(main.title_belt, main)
		_arena.add_child(_belt)
	_belt.texture = Titles.held_texture(main.title_belt)
	_belt.hold(ref.puppet)
	_following = null
	var at := ref.puppet.global_position
	_arena.camera.shot = {"focus": at + Vector3(0, 0.9, 0), "distance": 6.0, "tilt": 0.24, "speed": 3.0, "cut": true}
	_arena.spotlight_on(at, 2.4)
	_arena.cheer()
	if _audio:
		_audio.crowd("pop", -4.0)
	await _wait(2.4)
	_belt.drop()
	ref.present_belt(0.0)
	_card_out()


func _place(w: Wrestler, at: Vector3, facing: int) -> void:
	w.global_position = Vector2(at.x, at.y)
	w.depth = at.z
	w.facing = facing
	w.velocity = Vector2.ZERO
	w.carry_rotation = 0.0
	w.pose_override = "idle"


## Walk (or run) in a straight line, animating the walk cycle.
func _walk(w: Wrestler, from: Vector3, to: Vector3, speed: float, style: Dictionary) -> void:
	var run: bool = style.get("run", false)
	var cycle := RUN_CYCLE_TIME if run else WALK_CYCLE_TIME
	var frames := 6 if run else 8
	var length := Vector2(to.x - from.x, to.z - from.z).length()
	var seconds := length / maxf(speed, 1.0)
	if absf(to.x - from.x) > 1.0:
		w.facing = int(signf(to.x - from.x))
	var t := 0.0
	var last_step := -1
	while t < seconds and not _skip and is_inside_tree():
		var k := t / seconds
		w.global_position = Vector2(lerpf(from.x, to.x, k), lerpf(from.y, to.y, k))
		w.depth = lerpf(from.z, to.z, k)
		var f := int(fposmod(t / cycle, 1.0) * frames)
		if style.get("strut") and f % 4 == 1:
			w.pose_override = "strut"   # A swagger in every step.
		else:
			w.pose_override = ("run_%d" if run else "walk_%d") % f
		if f % 4 == 0 and f != last_step:   # A foot comes down.
			if style.get("stomp"):
				_arena.camera.add_shake(0.22)
				if _audio:
					_audio.play("slam_small_1", w.global_position, -6.0)
			elif _audio:
				_audio.play("step_1", w.global_position, -10.0)
		last_step = f
		_keep_spotlight(w)
		await get_tree().process_frame
		t += get_process_delta_time()
	w.global_position = Vector2(to.x, to.y)
	w.depth = to.z
	w.pose_override = "idle"


## A hop (onto the apron, over the ropes): an arc `height` pixels high.
## `spin` turns them over (a flip) that way.
func _arc(w: Wrestler, from: Vector3, to: Vector3, height: float, seconds: float, poses: Array, spin := 0.0) -> void:
	var t := 0.0
	if absf(to.x - from.x) > 1.0:
		w.facing = int(signf(to.x - from.x))
	if _audio:
		_audio.play("jump", w.global_position, -6.0)
	while t < seconds and not _skip and is_inside_tree():
		var k := t / seconds
		var y := lerpf(from.y, to.y, sqrt(k) if to.y < from.y else k) - height * 4.0 * k * (1.0 - k)  # Up fast, a little float.
		w.global_position = Vector2(lerpf(from.x, to.x, k), y)
		w.depth = lerpf(from.z, to.z, k)
		w.pose_override = poses[mini(int(k * poses.size()), poses.size() - 1)]
		w.carry_rotation = spin * TAU * smoothstep(0.15, 0.85, k) if spin != 0.0 else 0.0
		_keep_spotlight(w)
		await get_tree().process_frame
		t += get_process_delta_time()
	w.carry_rotation = 0.0
	w.global_position = Vector2(to.x, to.y)
	w.depth = to.z
	w.pose_override = "idle"


## The pyro, the sparks, the crowd.
func _celebrate(w: Wrestler, style: Dictionary, pyro: Color) -> void:
	_arena.cheer()
	_arena.spotlight_on(_at(w), 2.5)  # Camera flashes all round the arena.
	if _audio:
		_audio.crowd("cheer")
	if style.get("posts"):
		for f in _flames:
			_tint_flame(f, pyro)
			f.restart()
			f.emitting = true
			var glow: OmniLight3D = f.get_node("Glow")
			glow.light_color = pyro
			var tween := glow.create_tween()
			tween.tween_property(glow, "light_energy", 3.0, 0.1)
			tween.tween_property(glow, "light_energy", 0.0, 1.0)
		if _audio:
			_audio.play("whoosh_heavy_1", null, -2.0)
			_audio.play("slam_1", null, -8.0)
		_arena.camera.add_shake(0.35)
		get_tree().create_timer(0.9).timeout.connect(func():
			for f in _flames:
				if is_instance_valid(f):
					f.emitting = false)
	if style.get("fireworks"):
		_fireworks(pyro)
	if style.get("rain"):
		for k in 6:
			var where := _at(w) + Vector3(randf_range(-3.0, 3.0), randf_range(2.5, 3.5), randf_range(-1.5, 0.5))
			get_tree().create_timer(k * 0.12).timeout.connect(func():
				if is_instance_valid(_arena):
					_arena.fx._sparks(where, 14, 0, pyro, 3.5)
					_arena.fx._flash(where, 0.8, pyro, 0.2))


## Rockets up over the ring, bursting one after another, in their color and gold.
func _fireworks(pyro: Color) -> void:
	var over := Arena.to_3d(_ring.global_position, 0.0)
	for k in 9:
		var where := over + Vector3(randf_range(-3.5, 3.5), randf_range(4.5, 6.5), randf_range(-2.0, 0.5))
		var color := pyro if k % 3 != 2 else Color8(255, 210, 70)
		get_tree().create_timer(0.15 + k * 0.2).timeout.connect(func():
			if is_instance_valid(_arena):
				_arena.fx._sparks(where, 40, 0, color, 6.0)
				_arena.fx._flash(where, 1.8, color, 0.35)
				if _audio:
					_audio.play("slam_small_1", null, -10.0))
	if _audio:
		_audio.play("whoosh_heavy_1", null, -6.0)


## Jets of flame up both sides of the runway, from the tunnel to the ring.
func _fire_runway(pyro: Color, mid_x: float, deck_y: float, end_depth: float) -> void:
	if _runway_flames.is_empty():
		var z := Arena.TUNNEL_DEPTH + 90.0
		while z < end_depth:
			for side in [-1.0, 1.0]:
				var at := Arena.to_3d(Vector2(mid_x + side * (Arena.RUNWAY_HALF_WIDTH + 14.0), deck_y), z)
				var f := StorySets.flame(_arena, at)
				f.initial_velocity_min = 2.2  # Smaller than the posts': the camera's right by them.
				f.initial_velocity_max = 3.2
				f.scale_amount_min = 0.35
				f.scale_amount_max = 0.7
				_runway_flames.append(f)
			z += 120.0
	for k in _runway_flames.size():
		var f := _runway_flames[k]
		_tint_flame(f, pyro)
		get_tree().create_timer(floori(k / 2.0) * 0.14).timeout.connect(func():
			if is_instance_valid(f):
				f.restart()
				f.emitting = true
				if k % 4 == 0 and _audio:
					_audio.play("whoosh_heavy_1", null, -10.0))
		get_tree().create_timer(floori(k / 2.0) * 0.14 + 0.7).timeout.connect(func():
			if is_instance_valid(f):
				f.emitting = false)
	_arena.camera.add_shake(0.2)


## Tint the spotlight and the lights over the ring toward `color` (0 = as they were).
func _color_lights(color: Color, amount: float) -> void:
	for light: Light3D in _light_colors:
		if is_instance_valid(light):
			var was: Color = _light_colors[light]
			light.light_color = was.lerp(color, amount if light != _arena.spotlight else minf(amount * 1.4, 1.0))


func _keep_spotlight(w: Wrestler) -> void:
	var p := _at(w)
	_arena.spotlight.position = Vector3(p.x, 7.0, p.z + 1.5)
	_arena._flash_left = maxf(_arena._flash_left, 0.3)


func _follow(w: Wrestler, distance: float, cut: bool, tilt := 0.28) -> void:
	var shot := {"focus": _at(w) + Vector3(0, 0.3, 0), "distance": distance, "tilt": tilt, "speed": 3.0}
	if cut:
		shot["cut"] = true
	_arena.camera.shot = shot
	_following = w


func _process(delta: float) -> void:
	if _strobe:
		_strobe_time += delta
		var on := fmod(_strobe_time, 0.16) < 0.07
		_arena.spotlight.visible = on
		_flash.color.a = 0.1 if on else 0.0
	if _following and is_instance_valid(_following) and not _arena.camera.shot.is_empty():
		_arena.camera.shot["focus"] = _at(_following) + Vector3(0, 0.3, 0)


func _at(w: Wrestler) -> Vector3:
	return Arena.to_3d(w.global_position, w.depth)


func _wait(seconds: float) -> void:
	var left := seconds
	while left > 0.0 and not _skip and is_inside_tree():
		await get_tree().process_frame
		left -= get_process_delta_time()


## Where the ring steps on `side` (-1 left) of the back of the ring are (their
## x), or NAN when there are none there. See main._add_ring_steps().
func _steps_x(side: float) -> float:
	for block in main.props:
		if block.kind == "steps" and block.depth_center < 0.0 \
				and signf(block.global_position.x - _ring.global_position.x) == side:
			return block.global_position.x
	return NAN


## The big screen over the tunnel, in their color.
func _light_screen(color: Color, energy: float) -> void:
	var m: StandardMaterial3D = _arena.tunnel_screen
	if m:
		m.emission = color
		m.emission_energy_multiplier = energy
		m.albedo_color = color.darkened(0.5)


func _pyro_color(name: String) -> Color:
	var c: Array = PYRO_COLORS.get(name, PYRO_COLORS["Fire"])
	return Color8(c[0], c[1], c[2])


func _tint_flame(f: CPUParticles3D, c: Color) -> void:
	var ramp := Gradient.new()
	ramp.set_color(0, c.lerp(Color.WHITE, 0.6))
	ramp.set_color(1, Color(c.r * 0.8, c.g * 0.3, c.b * 0.3, 0.0))
	ramp.add_point(0.4, c)
	f.color_ramp = ramp


# ------------------------------------------------------------ the set and the screen

## A jet of fire on every ring post.
func _build_set() -> void:
	if _ring:
		var top := _ring.global_position.y - 120.0
		for x in [_ring.rope_left(), _ring.rope_right()]:
			for z in [_ring.rope_back(), _ring.rope_front()]:
				_flames.append(StorySets.flame(_arena, Arena.to_3d(Vector2(x, top), z)))


func _build_ui() -> void:
	_ui = CanvasLayer.new()
	_ui.layer = 5
	add_child(_ui)
	_flash = ColorRect.new()
	_flash.color = Color(1, 1, 1, 0)
	_flash.size = Vector2(1280, 720)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_flash)
	_card = Control.new()
	_card.position = Vector2(-700, 520)
	_ui.add_child(_card)
	var back := ColorRect.new()
	back.color = Color(0, 0, 0, 0.72)
	back.size = Vector2(640, 130)
	_card.add_child(back)
	_bar = ColorRect.new()
	_bar.size = Vector2(10, 130)
	_card.add_child(_bar)
	_style_label = _label(18, Vector2(28, 10))
	_name_label = _label(48, Vector2(28, 30))
	_bio_label = _label(17, Vector2(28, 92))
	_bio_label.modulate = Color(1, 1, 1, 0.8)
	_bio_label.size = Vector2(600, 30)
	_bio_label.clip_text = true
	_belt_icon = TextureRect.new()
	_belt_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_belt_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_belt_icon.size = Vector2(152, 60)
	_belt_icon.position = Vector2(20, -66)  # Sat on top of the card.
	_belt_icon.visible = false
	_card.add_child(_belt_icon)
	_hint = Label.new()
	_hint.text = "Strike / Jump: skip    Start: skip all"
	_hint.add_theme_font_size_override("font_size", 16)
	_hint.modulate = Color(1, 1, 1, 0.55)
	_hint.position = Vector2(960, 20)
	_ui.add_child(_hint)


func _label(font_size: int, pos: Vector2) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 8)
	_card.add_child(l)
	return l


func _show_card(info: Dictionary, e: Dictionary, color: Color, belt := "") -> void:
	_name_label.text = str(info.get("name", "")).to_upper()
	_bio_label.text = str(info.get("bio", ""))
	_style_label.text = "MAKING THEIR WAY TO THE RING..."
	_style_label.add_theme_color_override("font_color", color)
	if belt != "":  # "...THE WORLD HEAVYWEIGHT CHAMPION!"
		_style_label.text = "ONE HALF OF THE TAG TEAM CHAMPIONS!" if belt == "tag" \
				else "THE %s!" % Titles.NAMES[belt].to_upper().trim_suffix("SHIP")
		_style_label.add_theme_color_override("font_color", UiStyle.GOLD)
	_set_card_belt(belt)
	_bar.color = color
	var tween := create_tween()
	tween.tween_property(_card, "position:x", 40.0, 0.35).from(-700.0).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _set_card_belt(belt: String) -> void:
	_belt_icon.visible = belt != ""
	if belt != "":
		_belt_icon.texture = Titles.held_texture(belt)


func _card_out() -> void:
	create_tween().tween_property(_card, "position:x", -700.0, 0.25)
