class_name CustomNames
extends RefCounted
## Your own names for the built-in wrestlers, their signatures and finishers,
## the tag teams, stables and managers. Settings > Names exports every name to
## a spreadsheet file (CSV: open it in Excel, Google Sheets, Numbers or any
## text editor), you change whatever you like, and importing it puts your
## names in the game. They're kept in SAVE_FILE, so only your copy of the
## game has them (nothing in the game's own files changes).
##
## The file has one row per thing, under a header row:
##   Type, ID, Name, Short Name, Signature, Finisher
##  Type   - Wrestler, Tag Team, Stable or Manager
##  ID     - which one it is. Leave it as it is: it's how the game finds them
##  Name   - the full name (the announcer card, the results, the menus)
##  Short Name - the name over their health bar and on the select cards
##  Signature  - wrestlers only: their signature move
##  Finisher   - wrestlers and tag teams: their finisher (a tag team's is
##               their double-team finisher)
## A blank cell keeps the game's own name. Rows starting with # are skipped.
## Excel's semicolon CSVs (some countries) are read too.
##
## The rest of the game gets the names through Roster.info(), Finishers.name_of(),
## TagTeams.group() and Managers.name_of(). Wrestlers you made in Create a
## Wrestler aren't in the file: you name them there. A name you change in
## Create a Wrestler beats the one in the file.

const SAVE_FILE := "user://names.json"
const FILE_NAME := "wrestler_names.csv"
const HEADER := ["Type", "ID", "Name", "Short Name", "Signature", "Finisher"]
const TYPES := {"wrestler": "Wrestler", "team": "Tag Team", "stable": "Stable", "manager": "Manager"}

static var save_path := SAVE_FILE      ## Tests point this somewhere else.
static var _wrestlers: Dictionary = {}  ## Roster id -> {name, tag, signature_name}
static var _finishers: Dictionary = {}  ## Finishers.TIMELINES key -> name
static var _groups: Dictionary = {}     ## TagTeams key -> {name, short}
static var _managers: Dictionary = {}   ## Managers id -> {name, tag}
static var _by_old_name: Dictionary = {}  ## A finisher's own name -> its key.
static var _loaded := false


# ------------------------------------------------------------ the names

## `d` (wrestler `id`'s entry) with your names in it. Built-ins only.
static func wrestler(id: String, d: Dictionary) -> Dictionary:
	_load()
	if not _wrestlers.has(id) or not Roster.WRESTLERS.has(id):
		return d
	var own: Dictionary = Roster.WRESTLERS[id]
	var out := d.duplicate()
	for key in _wrestlers[id]:
		# Renamed in Create a Wrestler? That name wins.
		if str(d.get(key, "")) == str(own.get(key, "")):
			out[key] = _wrestlers[id][key]
	return out


## Finisher `key`'s name (yours, or the game's own).
static func finisher(key: String) -> String:
	_load()
	if _finishers.has(key):
		return _finishers[key]
	return str(Finishers.TIMELINES.get(key, {}).get("name", ""))


## The same, from the game's own name (a finisher's show only has its name).
static func finisher_text(own_name: String) -> String:
	_load()
	if _finishers.is_empty():
		return own_name
	if _by_old_name.is_empty():
		for key in Finishers.TIMELINES:
			_by_old_name[str(Finishers.TIMELINES[key]["name"])] = key
	var key: String = _by_old_name.get(own_name, "")
	return _finishers.get(key, own_name)


## A tag team's or stable's entry (`d`) with your names in it.
static func group(key: String, d: Dictionary) -> Dictionary:
	_load()
	if not _groups.has(key) or d.is_empty():
		return d
	var out := d.duplicate()
	out.merge(_groups[key], true)
	return out


## A manager's entry (`d`) with your names in it.
static func manager(id: String, d: Dictionary) -> Dictionary:
	_load()
	if not _managers.has(id):
		return d
	var out := d.duplicate()
	out.merge(_managers[id], true)
	return out


## How many names are yours (0 = the game's own names).
static func count() -> int:
	_load()
	var n := _finishers.size()
	for list in [_wrestlers, _groups, _managers]:
		for k in list:
			n += (list[k] as Dictionary).size()
	return n


## Back to the game's own names.
static func reset() -> void:
	_load()
	_use_names({})
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))


# ------------------------------------------------------------ the file

## Every name, as the CSV file's text (with your names where you have them).
static func export_text() -> String:
	var rows: Array = [HEADER]
	rows.append(["# Change any name, then import this file in Settings > Names. Leave the ID as it is. A blank cell keeps the game's own name."])
	for id in Roster.ORDER:
		var d := Roster.info(id)
		var fin := str(Roster.WRESTLERS[id]["finisher"])
		rows.append([TYPES["wrestler"], id, d["name"], d["tag"], d["signature_name"], finisher(fin)])
	for key in TagTeams.TEAMS:
		var g := TagTeams.group(key)
		rows.append([TYPES["team"], key, g["name"], g["short"], "", finisher(str(g["finisher"]))])
	for key in TagTeams.STABLES:
		var g := TagTeams.group(key)
		rows.append([TYPES["stable"], key, g["name"], g["short"], "", ""])
	for id in Managers.MANAGERS:
		var m := Managers.info(id)
		rows.append([TYPES["manager"], id, m["name"], m["tag"], "", ""])
	var lines: PackedStringArray = []
	for row in rows:
		var cells: PackedStringArray = []
		for cell in row:
			cells.append(_csv_cell(str(cell)))
		lines.append(",".join(cells))
	return "\n".join(lines) + "\n"


## Write the file to `path` (a file on the computer, or the phone's content:// link).
static func export_file(path: String) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_warning("CustomNames: couldn't write " + path)
		return false
	f.store_buffer(export_bytes())
	f.close()
	return true


## The file as bytes, starting with a UTF-8 mark so Excel shows accents right.
static func export_bytes() -> PackedByteArray:
	var bytes := PackedByteArray([0xEF, 0xBB, 0xBF])
	bytes.append_array(export_text().to_utf8_buffer())
	return bytes


## Read names from the file at `path`. See import_text() for what comes back.
static func import_file(path: String) -> Dictionary:
	if not FileAccess.file_exists(path) and not path.begins_with("content://"):
		return {"ok": false, "message": "Couldn't find that file."}
	return import_bytes(FileAccess.get_file_as_bytes(path))


static func import_bytes(bytes: PackedByteArray) -> Dictionary:
	if bytes.size() >= 3 and bytes[0] == 0xEF and bytes[1] == 0xBB and bytes[2] == 0xBF:
		bytes = bytes.slice(3)
	return import_text(bytes.get_string_from_utf8())


## Use the names in `text` (the CSV file's text). Every name not in it goes
## back to the game's own. Returns {ok, message, changed, skipped}.
static func import_text(text: String) -> Dictionary:
	var rows := _parse_csv(text)
	var found := false
	var names := {"wrestlers": {}, "finishers": {}, "groups": {}, "managers": {}}
	var skipped := 0
	for row in rows:
		if row.size() < 2 or str(row[0]).strip_edges().begins_with("#"):
			continue
		var kind := str(row[0]).strip_edges().to_lower()
		var id := str(row[1]).strip_edges()
		if kind == "type" or (kind == "" and id == ""):
			continue  # The header, or an empty row.
		found = true
		var cell := func(i: int) -> String: return str(row[i]).strip_edges() if i < row.size() else ""
		match kind:
			"wrestler":
				if not Roster.WRESTLERS.has(id):
					skipped += 1
					continue
				var own: Dictionary = Roster.WRESTLERS[id]
				var mine := {}
				_keep(mine, "name", cell.call(2), own["name"])
				_keep(mine, "tag", cell.call(3).to_upper(), own["tag"])
				_keep(mine, "signature_name", cell.call(4).to_upper(), own["signature_name"])
				if not mine.is_empty():
					names["wrestlers"][id] = mine
				_keep(names["finishers"], str(own["finisher"]), cell.call(5).to_upper(),
						Finishers.TIMELINES[own["finisher"]]["name"])
			"tag team", "team", "stable":
				var own: Dictionary = TagTeams.TEAMS.get(id, TagTeams.STABLES.get(id, {}))
				if own.is_empty():
					skipped += 1
					continue
				var mine := {}
				_keep(mine, "name", cell.call(2), own["name"])
				_keep(mine, "short", cell.call(3).to_upper(), own["short"])
				if not mine.is_empty():
					names["groups"][id] = mine
				if own.has("finisher"):
					_keep(names["finishers"], str(own["finisher"]), cell.call(5).to_upper(),
							Finishers.TIMELINES[own["finisher"]]["name"])
			"manager":
				if not Managers.MANAGERS.has(id):
					skipped += 1
					continue
				var own: Dictionary = Managers.MANAGERS[id]
				var mine := {}
				_keep(mine, "name", cell.call(2), own["name"])
				_keep(mine, "tag", cell.call(3).to_upper(), own["tag"])
				if not mine.is_empty():
					names["managers"][id] = mine
			_:
				skipped += 1
	if not found:
		return {"ok": false, "message": "That file has no names in it (is it the one you exported?).", "changed": 0, "skipped": skipped}
	_use_names(names)
	_save()
	var n := count()
	var msg := "Imported: %d name%s changed." % [n, "" if n == 1 else "s"] if n > 0 else "Imported: every name is the game's own."
	if skipped > 0:
		msg += " %d row%s didn't match anyone and were skipped." % [skipped, "" if skipped == 1 else "s"]
	return {"ok": true, "message": msg, "changed": n, "skipped": skipped}


static func _keep(into: Dictionary, key: String, value: String, own) -> void:
	if value != "" and value != str(own):
		into[key] = value


static func _csv_cell(s: String) -> String:
	if s.contains(",") or s.contains("\"") or s.contains("\n") or s.contains(";"):
		return "\"" + s.replace("\"", "\"\"") + "\""
	return s


## Rows of cells. Commas or (Excel in some countries) semicolons, and quotes.
static func _parse_csv(text: String) -> Array:
	text = text.replace("\r\n", "\n").replace("\r", "\n")
	var first := text.get_slice("\n", 0)
	var sep := ";" if first.count(";") > first.count(",") else ","
	var rows: Array = []
	var row: Array = []
	var cell := ""
	var quoted := false
	var i := 0
	while i < text.length():
		var c := text[i]
		if quoted:
			if c == "\"":
				if i + 1 < text.length() and text[i + 1] == "\"":
					cell += "\""
					i += 1
				else:
					quoted = false
			else:
				cell += c
		elif c == "\"":
			quoted = true
		elif c == sep:
			row.append(cell)
			cell = ""
		elif c == "\n":
			row.append(cell)
			rows.append(row)
			row = []
			cell = ""
		else:
			cell += c
		i += 1
	if cell != "" or not row.is_empty():
		row.append(cell)
		rows.append(row)
	return rows


# ------------------------------------------------------------ saving

## Save to (and load from) another file: tests use their own.
static func use_save_file(path: String) -> void:
	save_path = path
	_loaded = false
	_load()


static func _use_names(names: Dictionary) -> void:
	_wrestlers = names.get("wrestlers", {})
	_finishers = names.get("finishers", {})
	_groups = names.get("groups", {})
	_managers = names.get("managers", {})


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	_use_names({})
	if not FileAccess.file_exists(save_path):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	if data is Dictionary:
		_use_names(data)
	else:
		push_warning("CustomNames: couldn't read " + save_path)


static func _save() -> void:
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if f == null:
		push_warning("CustomNames: couldn't save " + save_path)
		return
	f.store_string(JSON.stringify({"wrestlers": _wrestlers, "finishers": _finishers,
			"groups": _groups, "managers": _managers}, "\t"))


# ------------------------------------------------------------ picking a file

## Save the names file somewhere the player picks. `done` gets a message to show.
## Computers and Android: the system's save box (Godot's own where there isn't
## one). Web (iPhone/Safari): the browser downloads it.
static func pick_export(parent: Node, done: Callable) -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.download_buffer(export_bytes(), FILE_NAME, "text/csv")
		done.call("Downloaded %s. Change the names, then Import it." % FILE_NAME)
		return
	var dlg := _dialog(FileDialog.FILE_MODE_SAVE_FILE, "Export the names")
	dlg.current_file = FILE_NAME
	_run_dialog(parent, dlg, func(path: String):
		if path == "":
			done.call("")
		elif export_file(path):
			done.call("Saved %s. Change the names, then Import it." % path.get_file().uri_decode())
		else:
			done.call("Couldn't save the file there. Try another folder."))


## Pick a names file and import it. `done` gets a message to show.
static func pick_import(parent: Node, done: Callable) -> void:
	if OS.has_feature("web"):
		_pick_web(done)
		return
	var dlg := _dialog(FileDialog.FILE_MODE_OPEN_FILE, "Import names")
	_run_dialog(parent, dlg, func(path: String):
		done.call("" if path == "" else str(import_file(path)["message"])))


static func _dialog(mode: FileDialog.FileMode, title: String) -> FileDialog:
	var dlg := FileDialog.new()
	dlg.file_mode = mode
	dlg.mode_overrides_title = false
	dlg.title = title
	dlg.access = FileDialog.ACCESS_FILESYSTEM
	if not OS.has_feature("android"):  # Android's picker wants MIME types: show everything.
		dlg.filters = PackedStringArray(["*.csv ; Spreadsheet (CSV)", "*.txt ; Text"])
	dlg.use_native_dialog = DisplayServer.has_feature(DisplayServer.FEATURE_NATIVE_DIALOG_FILE)
	if not dlg.use_native_dialog:
		dlg.size = Vector2i(900, 600)
	dlg.current_dir = OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)
	return dlg


static func _run_dialog(parent: Node, dlg: FileDialog, picked: Callable) -> void:
	var finished := [false]
	dlg.file_selected.connect(func(path: String):
		finished[0] = true
		dlg.queue_free()
		picked.call(path))
	dlg.canceled.connect(func():
		if not finished[0]:
			finished[0] = true
			dlg.queue_free()
			picked.call(""))
	parent.add_child(dlg)
	dlg.popup_centered()


static var _web_callback  ## Kept alive while the browser's picker is open.

static func _pick_web(done: Callable) -> void:
	var window = JavaScriptBridge.get_interface("window")
	_web_callback = JavaScriptBridge.create_callback(func(args: Array):
		_web_callback = null
		var data := str(args[1]) if args.size() > 1 else ""
		done.call("" if data == "" else str(import_bytes(Marshalls.base64_to_raw(data))["message"])))
	window.godotNamesPicked = _web_callback
	JavaScriptBridge.eval("""
		(function () {
			var input = document.createElement('input');
			input.type = 'file';
			input.accept = '.csv,text/csv,text/plain';
			input.onchange = function () {
				var f = input.files && input.files[0];
				if (!f) { window.godotNamesPicked('', ''); return; }
				var r = new FileReader();
				r.onload = function () { window.godotNamesPicked(f.name, String(r.result).split(',')[1] || ''); };
				r.onerror = function () { window.godotNamesPicked('', ''); };
				r.readAsDataURL(f);
			};
			input.click();
		})();
	""", true)
