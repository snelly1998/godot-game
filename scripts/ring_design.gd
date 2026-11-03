class_name RingDesign
extends RefCounted
## Your own ring (title menu > Ring & Belts): the mat, the apron, each of
## the three ropes, the ring posts, the turnbuckle pads and the apron's trim,
## each picked from PALETTE, and your own writing on the front of the apron.
## Turned on, it's the ring in every match (Arena._build_ring) instead of the
## venue's own; the writing goes on the apron in Vs and Tournament matches
## (Career and Story keep their show's name). Saved in FILE.
##
## The belts' looks are designed on the same screen, see Titles.design().

const FILE := "user://ring_design.cfg"
## Colors to pick from: [name, color].
const PALETTE := [
	["White", Color(0.95, 0.95, 0.95)], ["Light Grey", Color(0.7, 0.7, 0.75)], ["Grey", Color(0.42, 0.43, 0.47)],
	["Black", Color(0.08, 0.08, 0.1)], ["Red", Color(0.85, 0.15, 0.2)], ["Maroon", Color(0.45, 0.12, 0.18)],
	["Orange", Color(0.95, 0.5, 0.12)], ["Gold", Color(0.95, 0.75, 0.2)], ["Yellow", Color(0.98, 0.9, 0.25)],
	["Lime", Color(0.55, 0.9, 0.25)], ["Green", Color(0.15, 0.55, 0.25)], ["Teal", Color(0.1, 0.6, 0.6)],
	["Sky Blue", Color(0.4, 0.7, 1.0)], ["Blue", Color(0.2, 0.3, 0.85)], ["Navy", Color(0.08, 0.1, 0.35)],
	["Purple", Color(0.5, 0.2, 0.75)], ["Pink", Color(0.95, 0.45, 0.7)], ["Brown", Color(0.45, 0.28, 0.15)],
	["Cream", Color(0.95, 0.9, 0.75)], ["Silver", Color(0.78, 0.8, 0.85)],
]
## Each part you can color: key -> [name shown, the game's own color's PALETTE name].
const PARTS := {
	"mat": ["Mat", "Light Grey"], "apron": ["Apron", "Maroon"], "trim": ["Apron Trim", "Gold"],
	"writing": ["Apron Writing", "Cream"], "rope_top": ["Top Rope", "Blue"], "rope_middle": ["Middle Rope", "White"],
	"rope_bottom": ["Bottom Rope", "Red"], "posts": ["Ring Posts", "Grey"], "pads": ["Turnbuckle Pads", "Gold"],
}
const PART_ORDER := ["mat", "apron", "trim", "writing", "rope_top", "rope_middle", "rope_bottom", "posts", "pads"]
const ROPES := ["rope_bottom", "rope_middle", "rope_top"]  ## Bottom up, like StageBlock.ROPE_HEIGHTS.
const MAX_TEXT := 24

static var on: bool = false            ## Use it (off: each venue's own ring).
static var text: String = ""           ## On the front of the apron ("" for the show's name).
static var picks: Dictionary = {}      ## Part -> PALETTE name (missing: the game's own).
static var _loaded := false
static var _file := FILE


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	var cfg := ConfigFile.new()
	if cfg.load(_file) != OK:
		return
	on = bool(cfg.get_value("ring", "on", false))
	text = str(cfg.get_value("ring", "text", "")).substr(0, MAX_TEXT)
	var saved: Dictionary = cfg.get_value("ring", "colors", {})
	picks = {}
	for part in saved:
		if PARTS.has(part) and index_of(str(saved[part])) >= 0:
			picks[part] = str(saved[part])


static func save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("ring", "on", on)
	cfg.set_value("ring", "text", text)
	cfg.set_value("ring", "colors", picks)
	cfg.save(_file)


## For tests: another file, starting from the game's own ring.
static func use_file(path: String) -> void:
	_file = path
	_loaded = false
	on = false
	text = ""
	picks = {}
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


static func is_on() -> bool:
	_load()
	return on


static func set_on(value: bool) -> void:
	_load()
	on = value
	save()


static func apron_text() -> String:
	_load()
	return text if on else ""


static func set_text(value: String) -> void:
	_load()
	text = value.strip_edges().substr(0, MAX_TEXT)
	save()


## The PALETTE name picked for `part` (the game's own if nothing is).
static func pick(part: String) -> String:
	_load()
	return picks.get(part, PARTS[part][1])


static func index_of(color_name: String) -> int:
	for i in PALETTE.size():
		if PALETTE[i][0] == color_name:
			return i
	return -1


static func color_named(color_name: String) -> Color:
	var i := index_of(color_name)
	return PALETTE[i][1] if i >= 0 else Color.WHITE


## The color of `part` in a match: yours when it's on, else `fallback`.
static func color(part: String, fallback: Color) -> Color:
	return color_named(pick(part)) if is_on() else fallback


## Step `part`'s color along the palette (`step` +1 or -1).
static func cycle(part: String, step: int = 1) -> void:
	_load()
	var i := index_of(pick(part))
	picks[part] = PALETTE[posmod(i + step, PALETTE.size())][0]
	save()


## Back to the game's own colors and the show's name.
static func reset() -> void:
	_load()
	picks = {}
	text = ""
	save()
