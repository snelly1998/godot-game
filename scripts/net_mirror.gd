class_name NetMirror
extends RefCounted
## Online play (scripts/online.gd): copies the host's screen to the friend's.
##
## Both computers build the same scene from the same settings. The host's
## copy runs the match; the friend's is frozen and only shows what the host
## sends: every HUD control, the wrestlers' 3D views, the props, the camera,
## and anything that turns up later (weapons, afterimages, entrance belts).
## Nodes are matched by their path in the scene (auto-named ones, like
## "@Label@12", by class and by their order among their siblings). Anything
## the friend's copy hasn't got is built from a description of the host's
## (a "stand-in").
##
## The host: start_host(), then capture() once a frame (after everything has
## moved), sending take_messages() reliably and the frame itself unreliably.
## The friend: start_client(), then apply_messages() and apply_frame().

const REDUNDANCY := 3       ## A change is sent this many frames running (a frame can get lost).
const REFRESH_FRAMES := 60  ## Every node is also sent in full about once a second.
const _NO := &"__no_net__"  ## A value that can't be sent (a node, a callable...).
const SKIP_PROPS := ["script", "owner", "name", "unique_name_in_owner", "scene_file_path",
		"process_mode", "process_priority", "process_physics_priority", "process_thread_group",
		"process_thread_group_order", "process_thread_messages", "editor_description",
		"physics_interpolation_mode", "auto_translate_mode", "multiplayer", "resource_path",
		"resource_name", "resource_local_to_scene", "resource_scene_unique_id"]

var root: Node                ## The scene being copied.
var arena: Node3D             ## main.tscn's 3D arena (null on other screens).
var _fx: Node                 ## The arena's hit flashes: those are sent as calls, not nodes.
var _host := false
var _frame := 0
var _next_id := 1
var _nodes: Dictionary = {}   ## Net id -> node (the host's own, or the friend's matching one / stand-in).
var _fields: Dictionary = {}  ## Net id -> the properties sent for it each frame.
var _plain: Dictionary = {}   ## Friend: net id -> how many of those aren't the script's own NET_FIELDS.
var _ids: Dictionary = {}     ## Host: node instance id -> net id.
var _last: Dictionary = {}    ## Host: net id -> the values last seen.
var _changed: Dictionary = {} ## Host: net id -> the frame each value last changed.
var _new: Array = []          ## Host: nodes added since the last frame (some may be gone already).
var _oids: Dictionary = {}    ## Host: net id -> node instance id.
var _out: Array = []          ## Host: messages for the friend, in order.
var _rids: Dictionary = {}    ## Host: resource instance id -> resource number.
var _res: Dictionary = {}     ## Friend: resource number -> resource.
var _standins: Dictionary = {} ## Friend: net ids of nodes built from a description.
var _all_next := false        ## Host: send every node in full next frame.
var focus_id := -1            ## The control with keyboard focus.
var bound := 0                ## Friend: nodes matched with the host's.
var built := 0                ## Friend: stand-ins made.


# ------------------------------------------------------------------ host

## Start copying `scene`. Returns what the friend needs to match it up:
## [net id, path key, class] for each node, parents first.
func start_host(scene: Node) -> Array:
	_host = true
	root = scene
	_find_arena()
	var records := []
	for entry in _gather():
		var n: Node = entry[0]
		var id := _add(n)
		records.append([id, entry[1], n.get_class()])
	root.get_tree().node_added.connect(_on_node_added)
	return records


func stop() -> void:
	if _host and root and is_instance_valid(root) and root.is_inside_tree():
		if root.get_tree().node_added.is_connected(_on_node_added):
			root.get_tree().node_added.disconnect(_on_node_added)
	_nodes.clear()


func _add(n: Node) -> int:
	var id := _next_id
	_next_id += 1
	_nodes[id] = n
	_ids[n.get_instance_id()] = id
	_oids[id] = n.get_instance_id()
	var f := fields_for(n)
	_fields[id] = f
	var values := []
	for name in f:
		values.append(n.get(name))
	_last[id] = values
	var changed := PackedInt32Array()
	changed.resize(f.size())
	changed.fill(-REDUNDANCY)
	_changed[id] = changed
	return id


func _on_node_added(n: Node) -> void:
	if root and root.is_ancestor_of(n) and _wanted(n):
		_new.append(n)


## Descriptions of nodes the friend couldn't match (built as stand-ins).
func describe(ids: Array) -> Array:
	var msgs := []
	for id in ids:
		var n = _nodes.get(id)
		if n != null and is_instance_valid(n):
			msgs.append(_spawn_message(id, n))
	return _drain(msgs)


## The friend has just matched up: what changed before that never reached
## them, so the next frame has everything.
func send_everything() -> void:
	_all_next = true


func sending_everything() -> bool:
	return _all_next


## Messages queued since the last call (resources first, then the nodes that use them).
func take_messages() -> Array:
	var msgs := _out
	_out = []
	return msgs


func queue(msg: Array) -> void:
	_out.append(msg)


## This frame: [frame, focused control, {net id: [field, value, field, value...]}].
func capture() -> Array:
	_frame += 1
	for n in _new:
		if is_instance_valid(n) and n.is_inside_tree() and not _ids.has(n.get_instance_id()):
			var id := _add(n)
			_out.append_array(_drain([_spawn_message(id, n)]))
	_new.clear()
	var entries := {}
	var gone := []
	var count := _nodes.size()
	var slice := maxi(1, ceili(count / float(REFRESH_FRAMES)))
	var start := (_frame * slice) % maxi(count, 1)
	var k := 0
	for id in _nodes:
		var n = _nodes[id]
		if not is_instance_valid(n) or not n.is_inside_tree():
			gone.append(id)
			continue
		var refresh := _all_next or (k >= start and k < start + slice)
		k += 1
		var f: Array = _fields[id]
		var last: Array = _last[id]
		var changed: PackedInt32Array = _changed[id]
		var out := []
		for i in f.size():
			var v = n.get(f[i])
			if typeof(v) != typeof(last[i]) or v != last[i]:
				last[i] = v
				changed[i] = _frame
			if refresh or _frame - changed[i] < REDUNDANCY:
				var e = _enc(v)
				if not _is_no(e):
					out.append(i)
					out.append(e)
		if not out.is_empty():
			entries[id] = out
	_all_next = false
	for id in gone:
		_forget(id)
		_out.append(["gone", id])
	var focus := root.get_viewport().gui_get_focus_owner()
	focus_id = _ids.get(focus.get_instance_id(), -1) if focus else -1
	return [_frame, focus_id, entries]


func _forget(id: int) -> void:
	_ids.erase(_oids.get(id, 0))
	_oids.erase(id)
	_nodes.erase(id)
	_fields.erase(id)
	_last.erase(id)
	_changed.erase(id)


## Resource descriptions made while describing a node go before it.
func _drain(msgs: Array) -> Array:
	var all := _out.duplicate()
	_out.clear()
	all.append_array(msgs)
	return all


func _spawn_message(id: int, n: Node) -> Array:
	var parent := n.get_parent()
	var parent_id := -1
	while parent and parent != root:
		if _ids.has(parent.get_instance_id()):
			parent_id = _ids[parent.get_instance_id()]
			break
		parent = parent.get_parent()
	var anchor := String(root.get_path_to(n.get_parent())) if n.get_parent() else "."
	return ["spawn", id, parent_id, anchor, n.get_class(), _snapshot(n)]


func _snapshot(n: Object) -> Dictionary:
	var props := {}
	for p in n.get_property_list():
		var usage: int = p["usage"]
		if not (usage & PROPERTY_USAGE_STORAGE) or (usage & PROPERTY_USAGE_SCRIPT_VARIABLE):
			continue
		var name: String = p["name"]
		if name in SKIP_PROPS or name.begins_with("metadata/"):
			continue
		var e = _enc(n.get(name))
		if not _is_no(e):
			props[name] = e
	return props


func _is_no(e) -> bool:
	return typeof(e) == TYPE_STRING_NAME and e == _NO


func _enc(v):
	match typeof(v):
		TYPE_OBJECT:
			if v == null or not is_instance_valid(v):
				return null
			if v is Resource:
				return {"__r": _rid(v)}
			return _NO
		TYPE_CALLABLE, TYPE_SIGNAL, TYPE_RID:
			return _NO
		TYPE_ARRAY:
			var a := []
			for x in v:
				var e = _enc(x)
				if _is_no(e):
					return _NO
				a.append(e)
			return a
		TYPE_DICTIONARY:
			var d := {}
			for key in v:
				var e = _enc(v[key])
				if _is_no(e):
					return _NO
				d[key] = e
			return d
	return v


## A number for `r`; the first time, its description goes out first.
func _rid(r: Resource) -> int:
	var oid := r.get_instance_id()
	if _rids.has(oid):
		return _rids[oid]
	var id := _rids.size() + 1
	_rids[oid] = id
	var d := _describe(r)
	_out.append(["res", id, d])
	return id


func _describe(r: Resource) -> Array:
	var path := r.resource_path
	if path != "" and not path.contains("::"):
		return ["path", path]
	if r.has_meta("net_look"):
		return ["look", r.get_meta("net_look")]  # A wrestler's sheet: the friend draws it (Roster.look_texture).
	if r is Image:
		return ["img", (r as Image).save_png_to_buffer()]
	if r is ImageTexture or r is PortableCompressedTexture2D or r is CompressedTexture2D:
		var img := (r as Texture2D).get_image()
		return ["png", img.save_png_to_buffer() if img else PackedByteArray()]
	if r is Script or r is PackedScene or r is ViewportTexture:
		return ["none"]
	return ["new", r.get_class(), _snapshot(r)]


# ---------------------------------------------------------------- friend

## Match the host's nodes up with ours. Returns the net ids we haven't got
## (ask the host to describe them).
func start_client(scene: Node, records: Array) -> Array:
	root = scene
	_find_arena()
	var mine := {}
	for entry in _gather():
		mine[entry[1]] = entry[0]
	var taken := {}
	var need := []
	for r in records:
		var id: int = r[0]
		var n: Node = mine.get(r[1])
		if n and n.get_class() == r[2]:
			_bind(id, n)
			taken[n] = true
			bound += 1
		else:
			need.append(id)
	# Ours that the host hasn't got stay out of sight.
	for key in mine:
		var n: Node = mine[key]
		if not taken.has(n) and "visible" in n:
			n.visible = false
	return need


func _bind(id: int, n: Node) -> void:
	_nodes[id] = n
	_fields[id] = fields_for(n)
	_plain[id] = _base_fields(n).size()


func apply_messages(msgs: Array) -> void:
	for m in msgs:
		match m[0]:
			"res":
				_res[m[1]] = _make_res(m[2])
			"spawn":
				_spawn(m)
			"gone":
				var n = _nodes.get(m[1])
				if n != null and is_instance_valid(n):
					if _standins.has(m[1]):
						n.queue_free()
					elif "visible" in n:
						n.visible = false
				_nodes.erase(m[1])
				_standins.erase(m[1])


func apply_frame(frame: Array) -> void:
	var entries: Dictionary = frame[2]
	for id in entries:
		var n = _nodes.get(id)
		if n == null or not is_instance_valid(n):
			continue
		var f: Array = _fields[id]
		var out: Array = entries[id]
		var plain: int = _plain[id]
		var redraw := false
		for j in range(0, out.size(), 2):
			var i: int = out[j]
			if i >= f.size():
				continue  # One of the script's own NET_FIELDS (a stand-in hasn't got them).
			_put(n, f[i], _dec(out[j + 1]))
			redraw = redraw or i >= plain
		if redraw and n is CanvasItem and n.get_script() != null:
			n.queue_redraw()
	if frame[1] != focus_id:
		focus_id = frame[1]
		var c = _nodes.get(focus_id)
		if c is Control and is_instance_valid(c) and c.is_inside_tree() and c.focus_mode != Control.FOCUS_NONE:
			c.grab_focus()


func _put(n: Node, field: StringName, v) -> void:
	if v == null and String(field).begins_with("theme_override_"):
		var name := String(field).get_slice("/", 1)
		match String(field).get_slice("/", 0):
			"theme_override_colors": n.remove_theme_color_override(name)
			"theme_override_font_sizes": n.remove_theme_font_size_override(name)
			"theme_override_styles": n.remove_theme_stylebox_override(name)
		return
	n.set(field, v)


func _spawn(m: Array) -> void:
	var id: int = m[1]
	var cls: String = m[4]
	if not ClassDB.can_instantiate(cls):
		return
	var n = ClassDB.instantiate(cls)
	if not (n is Node):
		return
	var props: Dictionary = m[5]
	for name in props:
		_put(n, name, _dec(props[name]))
	var parent = _nodes.get(m[2])
	if parent == null or not is_instance_valid(parent):
		parent = root.get_node_or_null(NodePath(m[3]))
	if parent == null:
		parent = arena if n is Node3D and arena else root
	var old = _nodes.get(id)
	if old != null and is_instance_valid(old) and not _standins.has(id) and "visible" in old:
		old.visible = false
	parent.add_child(n)
	_bind(id, n)
	_standins[id] = true
	built += 1


func _make_res(d: Array) -> Resource:
	match d[0]:
		"path":
			return load(d[1]) if ResourceLoader.exists(d[1]) else null
		"look":
			return Roster.look_texture(d[1])
		"img":
			var img := Image.new()
			return img if img.load_png_from_buffer(d[1]) == OK else null
		"png":
			var img := Image.new()
			if (d[1] as PackedByteArray).is_empty() or img.load_png_from_buffer(d[1]) != OK:
				return null
			return ImageTexture.create_from_image(img)
		"new":
			if not ClassDB.can_instantiate(d[1]):
				return null
			var r = ClassDB.instantiate(d[1])
			if not (r is Resource):
				return null
			for name in d[2]:
				r.set(name, _dec(d[2][name]))
			return r
	return null


func _dec(v):
	match typeof(v):
		TYPE_DICTIONARY:
			if v.size() == 1 and v.has("__r"):
				return _res.get(v["__r"])
			var d := {}
			for key in v:
				d[key] = _dec(v[key])
			return d
		TYPE_ARRAY:
			var a := []
			for x in v:
				a.append(_dec(x))
			return a
	return v


# ---------------------------------------------------------------- shared

func _find_arena() -> void:
	arena = root.get("arena") as Node3D if "arena" in root else null
	_fx = arena.get("fx") if arena and "fx" in arena else null


## The nodes copied from the start, parents first: [node, path key].
## Every control and canvas layer, and in a match the views the instant
## replay records (wrestlers, weapons, ropes, lights, props) and the camera.
func _gather() -> Array:
	var views := {}
	var replay = root.get("replay") if "replay" in root else null
	if replay:
		for id in replay._tracked:
			views[id] = true
	if arena and arena.get("camera"):
		views[arena.camera.get_instance_id()] = true
	var out := []
	_walk(root, "", views, out)
	return out


func _walk(node: Node, key: String, views: Dictionary, out: Array) -> void:
	var counts := {}
	for c in node.get_children():
		var part := String(c.name)
		if part.begins_with("@"):
			var cls := c.get_class()
			counts[cls] = int(counts.get(cls, 0)) + 1
			part = "%s#%d" % [cls, counts[cls] - 1]
		var k := key + "/" + part
		if c == _fx:
			continue
		if c is Control or c is CanvasLayer or views.has(c.get_instance_id()):
			out.append([c, k])
		_walk(c, k, views, out)


## Nodes added during the match that get copied too.
func _wanted(n: Node) -> bool:
	if n is Control or n is CanvasLayer:
		return true
	if n is Node3D and arena and arena.is_ancestor_of(n):
		return _fx == null or not (_fx == n or _fx.is_ancestor_of(n))
	return false


## The properties that change while the game runs, sent each frame.
## A script can add its own with a NET_FIELDS constant (they come last).
static func fields_for(n: Node) -> Array:
	var f := _base_fields(n)
	var s: Script = n.get_script()
	if s and s.get_script_constant_map().has("NET_FIELDS"):
		for name in s.get_script_constant_map()["NET_FIELDS"]:
			f.append(StringName(name))
	return f


static func _base_fields(n: Node) -> Array:
	var f: Array = []
	if n is CanvasLayer:
		f.append_array([&"visible", &"layer", &"offset"])
	elif n is Control:
		f.append_array([&"visible", &"position", &"size", &"scale", &"rotation", &"pivot_offset",
				&"modulate", &"self_modulate"])
		if n is Label:
			f.append_array([&"text", &"visible_ratio", &"theme_override_colors/font_color",
					&"theme_override_font_sizes/font_size"])
		elif n is BaseButton:
			f.append_array([&"disabled", &"button_pressed"])
			if n is Button:
				f.append_array([&"text", &"icon"])
		elif n is RichTextLabel:
			f.append_array([&"text", &"visible_ratio"])
		elif n is LineEdit:
			f.append(&"text")
		elif n is ColorRect:
			f.append(&"color")
		elif n is TextureRect:
			f.append_array([&"texture", &"flip_h"])
		elif n is NinePatchRect:
			f.append(&"texture")
		elif n is Range:
			f.append_array([&"min_value", &"max_value", &"value"])
		if n is Panel or n is PanelContainer:
			f.append(&"theme_override_styles/panel")
	elif n is Node3D:
		f.append_array([&"transform", &"visible"])
		if n is SpriteBase3D:
			f.append_array([&"modulate", &"offset", &"flip_h", &"flip_v", &"pixel_size"])
		if n is Sprite3D:
			f.append_array([&"texture", &"hframes", &"vframes", &"frame", &"region_rect"])
		elif n is Label3D:
			f.append_array([&"text", &"modulate", &"outline_modulate", &"font_size"])
		if n is GeometryInstance3D:
			f.append(&"transparency")
		if n is Light3D:
			f.append_array([&"light_energy", &"light_color"])
		if n is SpotLight3D:
			f.append_array([&"spot_angle", &"spot_range"])
		elif n is OmniLight3D:
			f.append(&"omni_range")
		if n is CPUParticles3D:
			f.append(&"emitting")
		if n is Camera3D:
			f.append_array([&"fov", &"h_offset", &"v_offset"])
	return f
