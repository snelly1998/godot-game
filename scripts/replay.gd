class_name Replay
extends CanvasLayer
## Instant replay: the pause menu's "Instant Replay" plays back the last few
## seconds of the match, like a TV replay. Scrub through it, slow it down,
## and watch it from another camera.
##
## It records what you SEE, not the gameplay: every frame it saves where the
## 3D views are and how they look (wrestlers, weapons, ropes, lights, the
## camera), plus the hit flashes and afterimages as they go off. Playback
## happens while the game is paused, so it puts those views back frame by
## frame, then puts everything back how it was when you return to the menu.
##
## main.gd makes one of these and calls setup(). "Save Highlight" keeps the
## clip on disk, and big moments (finishers, tables, falls off the Cell) save
## themselves; the menu's Highlights screen plays them back with
## setup_clip() (see scripts/highlight_store.gd).

const SECONDS := 12.0          ## How much of the match is kept (real seconds).
const KEEP_AFTER_END := 4.0    ## After the match ends, record this much more, then stop (keeps the winning fall).
const SPEEDS := [1.0, 0.5, 0.25]
const CAMERAS := ["TV", "Ringside", "Close-Up", "Overhead"]
const AUTO_BEFORE := 6.0       ## A saved big moment starts this long before it...
const AUTO_AFTER := 3.0        ## ...and runs on this long after.
const AUTO_PER_MATCH := 3      ## At most this many big moments save themselves each match.
const SAVE_FPS := 30.0         ## Frames kept per second in a saved clip (playback blends between them).

var main: Node                 ## The match (null when watching a saved highlight).
var arena: Node3D              ## The match's arena, or a saved highlight's copy of it.
var title: String = ""         ## A saved highlight: what it is.
var active: bool = false       ## Playing back (the pause menu hides while it is).
var playing: bool = false      ## Not stopped on a frame.
var speed_index: int = 0
var camera_index: int = 0
var on_close: Callable         ## The pause menu, to show itself again.

var _frames: Array = []        ## {"t": seconds, "n": {node id: state}, "c": camera}, oldest first.
var _events: Array = []        ## [t, "fx", [method, args]] or [t, "ghost", look], oldest first.
var _clock: float = 0.0        ## Real seconds recorded so far.
var _ended_at: float = -1.0    ## When the match ended (_clock), or -1.
var _tracked: Array[int] = []  ## Ids of every node we record.
var _view_ids: Array[int] = [] ## The wrestler views among them (the cameras follow these).
var _looks: Dictionary = {}    ## Item view id -> how to draw a stand-in once it's gone.
var _extra_ids: Array[int] = []
var _pending_ghosts: Array = []
var _ghosts: Array = []        ## The match's own afterimages (hidden while the replay plays).
var _fx: ImpactFx
var _cam: Camera3D
var _moment: Array = []        ## A big moment waiting to be saved: [save at (_clock), title], or empty.
var _auto_saved: int = 0
var _packing: Array[Node3D] = []  ## Arena copies being saved (freed if the match ends first).

# Playback.
var _t: float = 0.0
var _live: Dictionary = {}     ## The frame that was showing when the replay started.
var _hidden: Array = []        ## Afterimages and flashes that were on screen then (hidden meanwhile).
var _fx_before: Dictionary = {}
var _layer: Node3D             ## Replay-only afterimages and stand-ins.
var _standins: Dictionary = {}
var _focus := Vector3(0, 0.6, 0)
var _snap_focus: bool = true
var _sway: float = 0.0

# Screen.
var _root: Control
var _timeline: HSlider
var _time_label: Label
var _badge: Label
var _play_button: Button
var _speed_button: Button
var _camera_button: Button
var _save_button: Button
var _title_label: Label
var _setting_slider: bool = false


func setup(match_node: Node) -> void:
	main = match_node
	arena = main.arena
	_fx = main.arena.fx
	_cam = main.arena.camera
	layer = 21
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build_screen()
	for c in arena.get_children():
		if c is WrestlerView or c is ItemView or c is TableView or c is LadderView or c is Splinters:
			_watch(c)
	arena.child_entered_tree.connect(_watch)
	_fx.played.connect(func(method: StringName, args: Array):
		if _recording():
			_events.append([_clock, "fx", [method, args]]))
	for path in ["RingSpotlight", "WarmFill", "CoolFill", "CrowdLight"]:
		_track_extra(arena.get_node_or_null(path))
	for views in main.arena._prop_views.values():
		for v in views:
			if v is Node3D:
				_track_extra_tree(v)  # (The announce table's pieces move when it caves in.)
	if main.commentators:
		for puppet in main.commentators.puppets():
			_track_extra(puppet)
	for m in main.managers:
		_track_extra(m.puppet)
	main.match_ended.connect(func(_w, _how): _ended_at = _clock)


## Something to replay yet?
func has_footage() -> bool:
	return _frames.size() >= 2


## How many seconds are saved.
func length() -> float:
	return _frames[-1]["t"] - _frames[0]["t"] if has_footage() else 0.0


func _recording() -> bool:
	return main != null and not active and not main.get_tree().paused \
			and (_ended_at < 0.0 or _clock - _ended_at < KEEP_AFTER_END)


# ------------------------------------------------------------ recording

## A new view in the arena: wrestlers and weapons get recorded every frame,
## an afterimage once (they only fade out).
func _watch(node: Node) -> void:
	if node is WrestlerView:
		_view_ids.append(node.get_instance_id())
		_track_tree(node)
		_hook_moments(node)
	elif node is ItemView:
		_tracked.append(node.get_instance_id())
	elif node is TableView or node is LadderView or node is Splinters:
		_track_tree(node)  # Every piece: they fold, snap and fly apart.
	elif node.get_class() == "Sprite3D" and node.get_script() == null and _recording():
		_pending_ghosts.append(node)  # Its place and frame are set right after it's added.


func _track_tree(node: Node) -> void:
	if node is Node3D:
		_tracked.append(node.get_instance_id())
	for c in node.get_children():
		_track_tree(c)


func _track_extra(node: Node) -> void:
	if node is Node3D:
		_tracked.append(node.get_instance_id())
		_extra_ids.append(node.get_instance_id())


func _track_extra_tree(node: Node) -> void:
	_track_extra(node)
	for c in node.get_children():
		_track_extra_tree(c)


func _exit_tree() -> void:
	for stage in _packing:
		stage.free()
	_packing.clear()


func _process(delta: float) -> void:
	if active:
		_play(delta)
	elif _recording():
		_record(delta)


func _record(delta: float) -> void:
	_clock += delta / maxf(Engine.time_scale, 0.001)  # Real time: slow motion stays slow in the replay.
	_ghosts = _ghosts.filter(func(g): return is_instance_valid(g))
	for g in _pending_ghosts:
		if is_instance_valid(g):
			_events.append([_clock, "ghost", _ghost_look(g)])
			_ghosts.append(g)
	_pending_ghosts.clear()
	var states := {}
	var gone: Array[int] = []
	for id in _tracked:
		var n := instance_from_id(id) as Node3D
		if n == null or not n.is_inside_tree():
			if not _looks.has(id):
				gone.append(id)
			continue
		states[id] = _grab(n)
		if n is ItemView and not _looks.has(id):
			_looks[id] = {"hframes": n.hframes, "pixel_size": n.pixel_size, "shaded": n.shaded}
	for id in gone:
		_tracked.erase(id)
	var cam: Camera3D = _cam
	_frames.append({"t": _clock, "n": states, "c": [cam.global_transform, cam.fov, cam.h_offset, cam.v_offset],
			"r": main.arena.rope_state()})
	if not _moment.is_empty() and _clock >= _moment[0]:
		_save_in_steps(_moment[1], AUTO_BEFORE + AUTO_AFTER)
		_moment.clear()
	while _frames.size() > 2 and _clock - _frames[1]["t"] > SECONDS:
		_frames.pop_front()
	var start: float = _frames[0]["t"]
	while not _events.is_empty() and _events[0][0] < start:
		_events.pop_front()
	# Weapons long gone from every saved frame don't need a stand-in any more.
	for id in _looks.keys():
		if instance_from_id(id) == null and not _frames[0]["n"].has(id):
			_looks.erase(id)
			_tracked.erase(id)


## How a node looks this frame.
func _grab(n: Node3D) -> Array:
	var s := [n.transform, n.visible]
	if n is Sprite3D:
		s.append_array([n.texture, n.frame, n.flip_h, n.modulate, n.offset])
	elif n is Label3D:
		s.append(n.modulate)
	elif n is SpotLight3D:
		s.append_array([n.light_energy, n.spot_angle])
	elif n is Light3D:
		s.append(n.light_energy)
	return s


func _put(n: Node3D, s: Array, next: Variant = null, f: float = 0.0) -> void:
	n.transform = s[0] if next == null else (s[0] as Transform3D).interpolate_with(next[0], f)
	n.visible = s[1]
	if n is Sprite3D:
		n.texture = s[2]
		n.frame = s[3]
		n.flip_h = s[4]
		n.modulate = s[5]
		n.offset = s[6]
	elif n is Label3D:
		n.modulate = s[2]
	elif n is SpotLight3D:
		n.light_energy = s[2]
		n.spot_angle = s[3]
	elif n is Light3D:
		n.light_energy = s[2]


func _ghost_look(g: Sprite3D) -> Dictionary:
	return {"texture": g.texture, "hframes": g.hframes, "vframes": g.vframes, "frame": g.frame, "flip_h": g.flip_h,
			"pixel_size": g.pixel_size, "modulate": g.modulate, "xform": g.global_transform}


# ----------------------------------------------------------- highlights

## Big moments save themselves: a finisher landing, going through a table,
## coming down off the Cell.
func _hook_moments(view: WrestlerView) -> void:
	var w: Wrestler = view.wrestler
	if w == null or main == null:
		return
	w.finisher_impact.connect(func(move: String): _big_moment("%s: %s" % [_name_of(w), move]))
	w.table_broken.connect(func(): _big_moment("%s goes through a table" % _name_of(w)))
	w.tacked.connect(func(): _big_moment("%s lands on the thumbtacks" % _name_of(w)))
	w.prop_broken.connect(func(_block): _big_moment("%s goes through %s" % [_name_of(w),
			"the crates" if main.arena.backstage else "the announce table"]))
	w.fell_from_shed.connect(func(_thrown, through_roof: bool): _big_moment("%s falls %s the Cell" % [_name_of(w),
			"through" if through_roof else "off"]))


func _name_of(w: Wrestler) -> String:
	if Roster.has(w.character):
		return Roster.info(w.character).get("name", w.tag)
	return w.tag


func _big_moment(what: String) -> void:
	if not _recording() or not _moment.is_empty() or _auto_saved >= AUTO_PER_MATCH \
			or not HighlightStore.auto_save():
		return  # (One already waiting to save covers this one too.)
	_auto_saved += 1
	_moment = [_clock + AUTO_AFTER, what]


## Who's in it: "Tavita vs El Rayo".
func _match_name() -> String:
	if main._training:
		return "Training"
	var names: Array[String] = []
	for w: Wrestler in main.wrestlers.slice(0, 4):
		names.append(_name_of(w))
	return " vs ".join(names)


## Keep the last `seconds` (all of it by default) on disk. Returns the
## highlight's id ("" if there was nothing to save).
func save_highlight(what: String = "", auto: bool = false, seconds: float = INF) -> String:
	var scene: PackedScene = await _pack_highlight(what, seconds, false)
	return HighlightStore.write(scene, auto) if scene else ""


## The same, for the ones that save themselves mid-match: the work is spread
## over a few frames, so the match doesn't stutter.
func _save_in_steps(what: String, seconds: float) -> void:
	var scene: PackedScene = await _pack_highlight(what, seconds, true)
	if scene == null or not is_inside_tree():
		return
	await get_tree().process_frame
	HighlightStore.write(scene, true)


## The highlight as a scene: a copy of the whole arena with its scripts
## taken out (so it looks exactly like the match did), with the recording on
## it. Each node is named by its path in that copy instead of its id, and
## each texture by its number in a list (so the frames pack into bytes).
func _pack_highlight(what: String, seconds: float, in_steps: bool) -> PackedScene:
	if main == null or not has_footage():
		return null
	var source: Array = _frames.duplicate()  # (The frames themselves never change once saved.)
	var t0: float = maxf(source[0]["t"], source[-1]["t"] - seconds)
	var keys: Array[Node] = []  # Each recorded node (null: cleared away since, drawn as a stand-in).
	var index := {}  # node id -> its number in `keys`
	var key_of := func(id: int) -> int:
		if not index.has(id):
			var n := instance_from_id(id) as Node
			index[id] = keys.size()
			keys.append(n if n and n.is_inside_tree() and arena.is_ancestor_of(n) else null)
		return index[id]
	# Everything's name now, before anything can be cleared away.
	for id in _tracked + _looks.keys():
		key_of.call(id)
	var looks := {}
	for id in _looks:
		looks[index[id]] = _looks[id]
	var views: Array[int] = []
	for id in _view_ids:
		if index.has(id):
			views.append(index[id])
	var source_events: Array = _events.duplicate()
	var info := {"title": what if what != "" else "Instant Replay", "match": _match_name()}
	var stage := _copy_arena(keys)
	_packing.append(stage)
	var textures: Array[Texture2D] = []
	var tex_of := func(t: Texture2D) -> int:
		if t == null:
			return -1
		var i := textures.find(t)
		if i < 0:
			i = textures.size()
			textures.append(t)
		return i
	var frames: Array = []
	var last := -INF
	for i in source.size():
		if in_steps and i % 120 == 119:
			await get_tree().process_frame
		var f: Dictionary = source[i]
		if f["t"] < t0 or (f["t"] - last < 1.0 / SAVE_FPS - 0.001 and i < source.size() - 1):
			continue
		last = f["t"]
		var states := {}
		for id in f["n"]:
			var st: Array = f["n"][id]
			if st.size() > 2 and (st[2] == null or st[2] is Texture2D):  # A sprite's texture.
				st = st.duplicate()
				st[2] = tex_of.call(st[2])
			states[key_of.call(id)] = st
		frames.append({"t": f["t"] - t0, "n": states, "c": f["c"], "r": f.get("r", [])})
	var events: Array = []
	for e in source_events:
		if e[0] >= t0:
			var data: Variant = e[2]
			if e[1] == "ghost":
				data = data.duplicate()
				data["texture"] = tex_of.call(data["texture"])
			events.append([e[0] - t0, e[1], data])
	if in_steps:
		await get_tree().process_frame
	var bytes := var_to_bytes([frames, events])
	info["length"] = frames[-1]["t"]
	stage.set_meta("highlight", {
		"version": 1, "nodes": keys.size(), "textures": textures, "looks": looks, "views": views,
		"frames": bytes.compress(FileAccess.COMPRESSION_ZSTD), "size": bytes.size(),
		"title": info["title"],
	})
	if in_steps:
		await get_tree().process_frame
	var scene := PackedScene.new()
	var ok := scene.pack(stage) == OK
	_packing.erase(stage)
	stage.free()
	if not ok:
		return null
	scene.set_meta("info", info)  # For the Highlights list.
	return scene


## The arena as it is now, frozen: no scripts, no flashes or afterimages.
## The copies of the recorded nodes are marked with their number in `keys`
## (their names can change in the copy), and so are the camera and the flashes.
func _copy_arena(keys: Array[Node]) -> Node3D:
	var copy: Node3D = arena.duplicate(0)  # (0: without scripts, signals or groups.)
	var copy_of := {}
	_pair(arena, copy, copy_of)
	for i in keys.size():
		if keys[i] and copy_of.has(keys[i]):
			copy_of[keys[i]].set_meta("hl", i)
	if copy_of.has(_cam):
		copy_of[_cam].set_meta("hl_camera", true)
	var skip: Array = _fx.get_children() + _ghosts + _hidden
	if _layer and is_instance_valid(_layer):
		skip.append(_layer)
	for n in skip:
		if is_instance_valid(n) and copy_of.has(n) and is_instance_valid(copy_of[n]):
			copy_of[n].free()
	if copy_of.has(_fx):
		copy_of[_fx].set_meta("hl_fx", true)
	copy.transform = arena.global_transform
	_own(copy, copy)
	return copy


## Which node in the copy is which (duplicate() keeps the children in order).
func _pair(from: Node, to: Node, pairs: Dictionary) -> void:
	pairs[from] = to
	var a := from.get_children()
	var b := to.get_children()
	for i in mini(a.size(), b.size()):
		_pair(a[i], b[i], pairs)


func _all(node: Node, out: Array[Node] = []) -> Array[Node]:
	for c in node.get_children():
		out.append(c)
		_all(c, out)
	return out


func _own(node: Node, root: Node) -> void:
	for c in node.get_children():
		c.owner = root
		c.scene_file_path = ""  # Plain copies, not the wrestler view scene (and its script) again.
		if c is CPUParticles3D:
			c.emitting = false
		_own(c, root)


## Set up to play a saved highlight in `stage` (a highlight file's scene,
## already in the tree). Then start() it.
func setup_clip(stage: Node3D) -> void:
	var clip: Dictionary = stage.get_meta("highlight")
	arena = stage
	title = clip.get("title", "")
	layer = 21
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	var ids: Array[int] = []
	for i in clip["nodes"]:
		ids.append(-1 - i)  # Not in the copy: a stand-in.
	var old: Node = null
	for n in _all(stage):
		if n.has_meta("hl"):
			ids[n.get_meta("hl")] = n.get_instance_id()
		if n.has_meta("hl_camera"):
			_cam = n
		if n.has_meta("hl_fx"):
			old = n
	# The flashes need the real thing back (the copy's is a plain node).
	_fx = ImpactFx.new()
	if old:
		old.replace_by(_fx)
		old.free()
	else:
		stage.add_child(_fx)
	if _cam == null:
		_cam = Camera3D.new()
		stage.add_child(_cam)
	_cam.current = true
	_tracked.assign(ids)
	for i in clip["views"]:
		_view_ids.append(ids[i])
	for i in clip["looks"]:
		_looks[ids[i]] = clip["looks"][i]
	var textures: Array = clip["textures"]
	var data: Array = bytes_to_var((clip["frames"] as PackedByteArray).decompress(clip["size"], FileAccess.COMPRESSION_ZSTD))
	for f in data[0]:
		var states := {}
		for i in f["n"]:
			var st: Array = f["n"][i]
			if st.size() > 2 and st[2] is int:
				st[2] = textures[st[2]] if st[2] >= 0 else null
			states[ids[i]] = st
		_frames.append({"t": f["t"], "n": states, "c": f["c"], "r": f.get("r", [])})
	for e in data[1]:
		if e[1] == "ghost":
			e[2]["texture"] = textures[e[2]["texture"]] if e[2]["texture"] >= 0 else null
		_events.append(e)
	_clock = _frames[-1]["t"] if has_footage() else 0.0
	_build_screen()
	_badge.text = "● HIGHLIGHT"
	_title_label.text = title


# ------------------------------------------------------------- playback

## Start the replay from the beginning. `closed` is called when the player
## backs out of it.
func start(closed: Callable = Callable()) -> void:
	if active or not has_footage():
		return
	on_close = closed
	active = true
	visible = true
	_live = _snapshot()
	# Flashes and afterimages that were mid-fade when you paused stay hidden.
	_hidden.clear()
	_fx_before.clear()
	for c in _fx.get_children():
		_fx_before[c] = true
		if c is Node3D and c.visible:
			_hidden.append(c)
	for g in _ghosts:
		if is_instance_valid(g) and g.visible:
			_hidden.append(g)
	for c in _hidden:
		c.visible = false
	_layer = Node3D.new()
	_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	arena.add_child(_layer)
	_fx.process_mode = Node.PROCESS_MODE_ALWAYS  # So the replayed hit flashes animate.
	_seek(_frames[0]["t"])
	playing = true
	if _save_button:
		_save_button.text = "Save Highlight"
		_save_button.disabled = false
	_refresh_buttons()
	_play_button.grab_focus()


## Back to the pause menu, with everything as it was.
func stop() -> void:
	if not active:
		return
	active = false
	playing = false
	visible = false
	Engine.time_scale = 1.0
	_apply_frame(_live)
	_fx.process_mode = Node.PROCESS_MODE_INHERIT
	for c in _fx.get_children():
		if not _fx_before.has(c):
			c.queue_free()  # Replayed flashes.
	for c in _hidden:
		if is_instance_valid(c):
			c.visible = true
	_hidden.clear()
	_fx_before.clear()
	_layer.queue_free()
	_standins.clear()
	if on_close.is_valid():
		on_close.call()


func _snapshot() -> Dictionary:
	var states := {}
	for id in _tracked:
		var n := instance_from_id(id) as Node3D
		if n:
			states[id] = _grab(n)
	var cam: Camera3D = _cam
	# A saved highlight plays on a copy of the ring with no match behind it.
	var ropes: Array = arena.rope_state() if arena.has_method("rope_state") else []
	return {"t": _clock, "n": states, "c": [cam.global_transform, cam.fov, cam.h_offset, cam.v_offset],
			"r": ropes}


func _play(delta: float) -> void:
	var end: float = _frames[-1]["t"]
	if playing:
		var from := _t
		_t = minf(_t + delta, end)  # delta is already slowed by Engine.time_scale.
		for e in _events:
			if e[0] > from and e[0] <= _t:
				_fire(e)
		if _t >= end:
			playing = false
			_refresh_buttons()
	_show_time(_t, delta / maxf(Engine.time_scale, 0.001))
	_setting_slider = true
	_timeline.value = _t - _frames[0]["t"]
	_setting_slider = false
	_time_label.text = "-%.1fs" % (end - _t)
	_badge.modulate.a = 1.0 if playing and fmod(Time.get_ticks_msec() / 500.0, 2.0) < 1.4 else 0.75


## Jump to a moment (scrubbing): no flashes go off on the way.
func _seek(t: float) -> void:
	_t = clampf(t, _frames[0]["t"], _frames[-1]["t"])
	_snap_focus = true
	_show_time(_t, 0.0)


func _fire(e: Array) -> void:
	if e[1] == "fx":
		_fx.callv(e[2][0], e[2][1])
	else:
		var look: Dictionary = e[2]
		var ghost := Sprite3D.new()
		ghost.texture = look["texture"]
		ghost.vframes = look.get("vframes", 1)
		ghost.hframes = look["hframes"]
		ghost.frame = look["frame"]
		ghost.flip_h = look["flip_h"]
		ghost.pixel_size = look["pixel_size"]
		ghost.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		ghost.shaded = false
		ghost.modulate = look["modulate"]
		_layer.add_child(ghost)
		ghost.global_transform = look["xform"]
		var tween := ghost.create_tween()
		tween.tween_property(ghost, "modulate:a", 0.0, WrestlerView.GHOST_LIFE)
		tween.tween_callback(ghost.queue_free)


## Put every view where it was at `t`, between the two saved frames around it.
func _show_time(t: float, real_delta: float) -> void:
	var i := _frame_at(t)
	var a: Dictionary = _frames[i]
	var b: Dictionary = _frames[mini(i + 1, _frames.size() - 1)]
	var span: float = b["t"] - a["t"]
	var f := clampf((t - a["t"]) / span, 0.0, 1.0) if span > 0.0 else 0.0
	_apply_frame(a, b, f)
	_aim_camera(a, b, f, real_delta)


## The last saved frame at or before `t`.
func _frame_at(t: float) -> int:
	var lo := 0
	var hi := _frames.size() - 1
	while lo < hi:
		var mid := (lo + hi + 1) / 2
		if _frames[mid]["t"] <= t:
			lo = mid
		else:
			hi = mid - 1
	return lo


func _apply_frame(a: Dictionary, b: Variant = null, f: float = 0.0) -> void:
	if arena.has_method("show_rope_state"):  # (Not a saved highlight's script-less copy.)
		arena.show_rope_state(a.get("r", []))  # The ropes bend as they did.
	var states: Dictionary = a["n"]
	var next: Dictionary = b["n"] if b != null else {}
	for id in states:
		var n := instance_from_id(id) as Node3D
		if n == null or not n.is_inside_tree():
			n = _standin(id)
			if n == null:
				continue
		_put(n, states[id], next.get(id), f)
	# Anything that wasn't there yet (a weapon that dropped in later) is hidden.
	for id in _tracked:
		if not states.has(id):
			var n := instance_from_id(id) as Node3D
			if n:
				n.visible = false
	for id in _standins:
		if not states.has(id):
			_standins[id].visible = false
	if b == null:
		var cam: Camera3D = _cam
		cam.global_transform = a["c"][0]
		cam.fov = a["c"][1]
		cam.h_offset = a["c"][2]
		cam.v_offset = a["c"][3]


## A chair or table that has since been cleared away: draw a copy.
func _standin(id: int) -> Sprite3D:
	if _standins.has(id):
		return _standins[id]
	if not _looks.has(id) or not active:
		return null
	var look: Dictionary = _looks[id]
	var s := Sprite3D.new()
	s.hframes = look["hframes"]
	s.pixel_size = look["pixel_size"]
	s.shaded = look["shaded"]
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_layer.add_child(s)
	_standins[id] = s
	return s


func _aim_camera(a: Dictionary, b: Dictionary, f: float, real_delta: float) -> void:
	var cam: Camera3D = _cam
	if camera_index == 0:  # The match camera, as it was.
		cam.global_transform = (a["c"][0] as Transform3D).interpolate_with(b["c"][0], f)
		cam.fov = lerpf(a["c"][1], b["c"][1], f)
		cam.h_offset = a["c"][2]
		cam.v_offset = a["c"][3]
		return
	# The others follow the wrestlers: the middle of everyone in the shot.
	var sum := Vector3.ZERO
	var count := 0
	for id in _view_ids:
		var s: Array = a["n"].get(id, [])
		if not s.is_empty() and s[1]:
			sum += (s[0] as Transform3D).origin
			count += 1
	var target: Vector3 = (sum / count if count > 0 else Vector3.ZERO) + Vector3(0, 0.7, 0)
	_focus = target if _snap_focus else _focus.lerp(target, 1.0 - exp(-5.0 * real_delta))
	_snap_focus = false
	_sway += real_delta
	var eye: Vector3
	match CAMERAS[camera_index]:
		"Ringside":  # From the floor at the corner, just over the top rope.
			eye = _focus + Vector3(-2.8 + sin(_sway * 0.2) * 0.4, 0.0, 4.0)
			eye.y = maxf(_focus.y + 0.7, 1.5)
			cam.fov = 46.0
		"Close-Up":  # Tight, slowly swinging round the action.
			var yaw := sin(_sway * 0.35) * 0.8
			eye = _focus + Vector3(sin(yaw) * 3.0, 0.5, cos(yaw) * 3.0)
			cam.fov = 40.0
		_:  # Overhead: the wide shot from up in the rafters.
			eye = _focus + Vector3(0, 6.5, 5.0)
			cam.fov = 42.0
	cam.global_position = eye
	cam.look_at(_focus)
	cam.h_offset = 0.0
	cam.v_offset = 0.0


# --------------------------------------------------------------- screen

func _build_screen() -> void:
	_root = Control.new()
	_root.size = Vector2(1280, 720)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	# TV letterbox.
	for r in [Rect2(0, 0, 1280, 52), Rect2(0, 600, 1280, 120)]:
		var bar := ColorRect.new()
		bar.color = Color(0, 0, 0, 0.85)
		bar.position = r.position
		bar.size = r.size
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_root.add_child(bar)
	_badge = _label("● INSTANT REPLAY", 26)
	_badge.position = Vector2(30, 8)
	_badge.add_theme_color_override("font_color", Color(1.0, 0.3, 0.25))
	_root.add_child(_badge)
	_time_label = _label("", 22)
	_time_label.position = Vector2(1100, 12)
	_time_label.size = Vector2(150, 30)
	_time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_root.add_child(_time_label)
	_title_label = _label("", 22)
	_title_label.position = Vector2(340, 12)
	_title_label.size = Vector2(600, 30)
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_color_override("font_color", UiStyle.GOLD)
	_root.add_child(_title_label)

	_timeline = HSlider.new()
	_timeline.position = Vector2(100, 610)
	_timeline.size = Vector2(1080, 24)
	_timeline.step = 0.01
	_timeline.value_changed.connect(func(v: float):
		if _setting_slider or not active:
			return
		playing = false
		_refresh_buttons()
		_seek(_frames[0]["t"] + v))
	_root.add_child(_timeline)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.position = Vector2(100, 648)
	row.size = Vector2(1080, 44)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	_root.add_child(row)
	_button(row, "From the Start", func():
		_seek(_frames[0]["t"])
		playing = true
		_refresh_buttons())
	_play_button = _button(row, "", toggle_play)
	_speed_button = _button(row, "", func():
		speed_index = (speed_index + 1) % SPEEDS.size()
		_refresh_buttons())
	_camera_button = _button(row, "", func():
		camera_index = (camera_index + 1) % CAMERAS.size()
		_snap_focus = true
		_refresh_buttons())
	if main:
		_save_button = _button(row, "Save Highlight", func():
			var id: String = await save_highlight()
			_save_button.text = "Saved!" if id != "" else "Couldn't Save"
			_save_button.disabled = id != "")
	_button(row, "Back", stop)
	# Up from the buttons goes to the timeline (Left / Right on it scrubs).
	_link_focus.call_deferred(row)


func _link_focus(row: Control) -> void:
	for b in row.get_children():
		(b as Control).focus_neighbor_top = _timeline.get_path()
	_timeline.focus_neighbor_bottom = _play_button.get_path()


func toggle_play() -> void:
	if not active:
		return
	if not playing and _t >= _frames[-1]["t"]:
		_seek(_frames[0]["t"])  # At the end: play it again.
	playing = not playing
	_refresh_buttons()


func _refresh_buttons() -> void:
	_play_button.text = "Pause" if playing else "Play"
	_speed_button.text = "Speed: " + ("1x" if speed_index == 0 else ("1/2x" if speed_index == 1 else "1/4x"))
	_camera_button.text = "Camera: " + CAMERAS[camera_index]
	if active:
		Engine.time_scale = SPEEDS[speed_index]
		_timeline.max_value = length()


func _input(event: InputEvent) -> void:
	if not active:
		return
	# Esc / Start / B: back to the pause menu.
	if event.is_action_pressed("menu") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		stop()


func _button(parent: Control, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(165, 40)
	b.add_theme_font_size_override("font_size", 18)
	b.pressed.connect(action)
	parent.add_child(b)
	return b


func _label(text: String, font_size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	return l
