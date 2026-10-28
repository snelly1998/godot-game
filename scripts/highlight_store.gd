class_name HighlightStore
## Saved highlights: instant replays kept on disk, for the menu's Highlights
## screen. Each one is a file in user://highlights/ (a frozen copy of the
## arena with the recording on it, see Replay.save_highlight()), and
## index.cfg lists them with their titles so the list doesn't have to load
## every clip.

const DIR := "user://highlights"
const INDEX := "user://highlights/index.cfg"
const MAX_CLIPS := 30  ## Past this, the oldest one that saved itself goes (then the oldest one you saved).


static func path(id: String) -> String:
	return "%s/%s.scn" % [DIR, id]


## Every highlight, newest first: {id, title, match, length, date, auto}.
static func list() -> Array[Dictionary]:
	var cfg := _index()
	var out: Array[Dictionary] = []
	for id in cfg.get_sections():
		if id == "settings":
			continue
		var info := {"id": id}
		for key in cfg.get_section_keys(id):
			info[key] = cfg.get_value(id, key)
		out.append(info)
	out.sort_custom(func(a, b): return a.get("saved", 0) > b.get("saved", 0))
	return out


## Write a highlight (Replay._pack_highlight() makes them) and list it.
## Returns its id, or "" if it couldn't be written.
static func write(scene: PackedScene, auto: bool) -> String:
	DirAccess.make_dir_recursive_absolute(DIR)
	var info: Dictionary = scene.get_meta("info", {})
	var now := Time.get_unix_time_from_system()
	var id := "%d_%03d" % [int(now), randi() % 1000]
	if ResourceSaver.save(scene, path(id), ResourceSaver.FLAG_COMPRESS) != OK:
		return ""
	var cfg := _index()
	cfg.set_value(id, "title", info.get("title", "Highlight"))
	cfg.set_value(id, "match", info.get("match", ""))
	cfg.set_value(id, "length", info.get("length", 0.0))
	cfg.set_value(id, "date", Time.get_datetime_string_from_system(false, true).left(16))
	cfg.set_value(id, "saved", now)
	cfg.set_value(id, "auto", auto)
	_prune(cfg)
	cfg.save(INDEX)
	return id


static func delete(id: String) -> void:
	var cfg := _index()
	if cfg.has_section(id):
		cfg.erase_section(id)
		cfg.save(INDEX)
	DirAccess.remove_absolute(path(id))


## The highlight's scene, ready to add to the tree (null if it's missing or broken).
static func load_stage(id: String) -> Node3D:
	if not FileAccess.file_exists(path(id)):
		return null
	var scene := ResourceLoader.load(path(id), "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	if scene == null:
		return null
	var stage := scene.instantiate() as Node3D
	if stage and not stage.has_meta("highlight"):
		stage.free()
		return null
	return stage


## Do finishers and table spots save themselves? (On unless turned off.)
static func auto_save() -> bool:
	return _index().get_value("settings", "auto_save", true)


static func set_auto_save(on: bool) -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	var cfg := _index()
	cfg.set_value("settings", "auto_save", on)
	cfg.save(INDEX)


static func _index() -> ConfigFile:
	var cfg := ConfigFile.new()
	cfg.load(INDEX)  # (Nothing saved yet is fine.)
	return cfg


static func _prune(cfg: ConfigFile) -> void:
	var ids := Array(cfg.get_sections()).filter(func(s): return s != "settings")
	while ids.size() > MAX_CLIPS:
		ids.sort_custom(func(a, b):
			var auto_a: bool = cfg.get_value(a, "auto", false)
			var auto_b: bool = cfg.get_value(b, "auto", false)
			if auto_a != auto_b:
				return auto_a  # The ones that saved themselves go first...
			return cfg.get_value(a, "saved", 0) < cfg.get_value(b, "saved", 0))  # ...oldest first.
		var gone: String = ids.pop_front()
		cfg.erase_section(gone)
		DirAccess.remove_absolute(path(gone))
