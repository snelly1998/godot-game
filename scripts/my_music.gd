class_name MyMusic
## Your own entrance music: MP3s you import in Create a Wrestler (Entrance tab,
## "Import an MP3"). The song is copied into SONG_DIR, so it keeps working
## after the original file is moved or deleted, and a wrestler's "theme" is
## then the song's user:// path instead of a Roster id. Roster.theme() hands
## that path to Audio.play_music(), which plays it like any other track.
##
## Picking the file: Windows/Mac/Linux and Android use the system's own file
## picker (Godot's FileDialog where there isn't one). On the web build
## (iPhone/Safari) it's the browser's file picker, read through
## JavaScriptBridge; the songs are kept in the browser's storage.
##
## OGG and WAV work too, since Godot can load those at runtime as well.

const SONG_DIR := "user://music/"
const KINDS := ["mp3", "ogg", "wav"]
const MAX_BYTES := 40 * 1024 * 1024   ## Bigger than this is surely not a song.

static var _cache: Dictionary = {}    ## path -> AudioStream, loaded this session.


## True for a theme that's an imported song (not a Roster id).
static func is_song(theme: String) -> bool:
	return theme.begins_with(SONG_DIR)


## Every imported song, by name.
static func songs() -> Array:
	var list: Array = []
	var dir := DirAccess.open(SONG_DIR)
	if dir == null:
		return list
	for f in dir.get_files():
		if KINDS.has(f.get_extension().to_lower()):
			list.append(SONG_DIR + f)
	list.sort_custom(func(a, b): return song_name(a).naturalnocasecmp_to(song_name(b)) < 0)
	return list


## What to call a song on screen: its file name, tidied up.
static func song_name(path: String) -> String:
	return path.get_file().get_basename().replace("_", " ")


## Import the music file at `path` (anywhere on the computer or phone).
## Returns the copy's user:// path, or "" if it isn't a song Godot can play.
static func import_file(path: String) -> String:
	if not FileAccess.file_exists(path) and not path.begins_with("content://"):
		push_warning("MyMusic: no file at " + path)
		return ""
	var bytes := FileAccess.get_file_as_bytes(path)
	var file := path.get_file()
	if path.begins_with("content://"):
		file = path.uri_decode().get_file()  # Android hands us a content:// link.
	return import_bytes(file, bytes)


## Import a song from its bytes (the web build reads the file in the browser).
static func import_bytes(file_name: String, bytes: PackedByteArray) -> String:
	var kind := file_name.get_extension().to_lower()
	if not KINDS.has(kind):
		kind = _sniff(bytes)
	if kind == "" or bytes.is_empty() or bytes.size() > MAX_BYTES:
		return ""
	if _stream_from(bytes, kind) == null:
		return ""
	DirAccess.make_dir_recursive_absolute(SONG_DIR)
	var base := _clean_name(file_name.get_basename())
	# The same song again: use the copy we have.
	for existing in songs():
		if FileAccess.get_file_as_bytes(existing) == bytes:
			return existing
	var dest := "%s%s.%s" % [SONG_DIR, base, kind]
	var n := 2
	while FileAccess.file_exists(dest):
		dest = "%s%s_%d.%s" % [SONG_DIR, base, n, kind]
		n += 1
	var f := FileAccess.open(dest, FileAccess.WRITE)
	if f == null:
		push_warning("MyMusic: couldn't write " + dest)
		return ""
	f.store_buffer(bytes)
	f.close()
	return dest


## Delete an imported song (wrestlers using it go back to their own theme).
static func remove(path: String) -> void:
	if is_song(path):
		_cache.erase(path)
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


## The song as something to play, looping. Null if it's gone.
static func stream(path: String) -> AudioStream:
	if _cache.has(path):
		return _cache[path]
	if not FileAccess.file_exists(path):
		return null
	var s := _stream_from(FileAccess.get_file_as_bytes(path), path.get_extension().to_lower())
	if s:
		_cache[path] = s
	return s


static func _stream_from(bytes: PackedByteArray, kind: String) -> AudioStream:
	var s: AudioStream = null
	match kind:
		"mp3":
			var mp3 := AudioStreamMP3.new()
			mp3.data = bytes
			if mp3.get_length() > 0.5:
				s = mp3
		"ogg":
			s = AudioStreamOggVorbis.load_from_buffer(bytes)
		"wav":
			s = AudioStreamWAV.load_from_buffer(bytes)
	if s == null:
		return null
	if "loop" in s:
		s.loop = true
	elif s is AudioStreamWAV:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_end = int(s.get_length() * s.mix_rate)
	return s


## Guess the kind from the first bytes (a file picked with no extension).
static func _sniff(bytes: PackedByteArray) -> String:
	if bytes.size() < 4:
		return ""
	var head := bytes.slice(0, 4).get_string_from_ascii()
	if head.begins_with("ID3") or (bytes[0] == 0xFF and (bytes[1] & 0xE0) == 0xE0):
		return "mp3"
	if head == "OggS":
		return "ogg"
	if head == "RIFF":
		return "wav"
	return ""


static func _clean_name(s: String) -> String:
	var out := ""
	for c in s.strip_edges():
		out += c if (c.is_valid_identifier() or c.is_valid_int() or c in "-' ") else "_"
	out = out.strip_edges().replace(" ", "_").left(48)
	return out if out != "" else "song"


# ------------------------------------------------------------ picking a file

## Open a file picker; `done` is called with the imported song's path ("" if
## nothing was picked or it couldn't be read). `parent` holds the dialog.
static func pick(parent: Node, done: Callable) -> void:
	if OS.has_feature("web"):
		_pick_web(done)
		return
	var dlg := FileDialog.new()
	dlg.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	dlg.mode_overrides_title = false
	dlg.title = "Pick your entrance music (MP3)"
	dlg.access = FileDialog.ACCESS_FILESYSTEM
	dlg.filters = PackedStringArray(["*.mp3 ; MP3 songs", "*.ogg, *.wav ; Other music"])
	dlg.use_native_dialog = DisplayServer.has_feature(DisplayServer.FEATURE_NATIVE_DIALOG_FILE)
	if not dlg.use_native_dialog:
		dlg.current_dir = OS.get_system_dir(OS.SYSTEM_DIR_MUSIC)
		dlg.size = Vector2i(900, 600)
	var finished := [false]
	dlg.file_selected.connect(func(path: String):
		finished[0] = true
		dlg.queue_free()
		done.call(import_file(path)))
	dlg.canceled.connect(func():
		if not finished[0]:
			finished[0] = true
			dlg.queue_free()
			done.call(""))
	parent.add_child(dlg)
	dlg.popup_centered()


static var _web_callback  ## Kept alive while the browser's picker is open.

static func _pick_web(done: Callable) -> void:
	var window = JavaScriptBridge.get_interface("window")
	_web_callback = JavaScriptBridge.create_callback(func(args: Array):
		_web_callback = null
		var name := str(args[0]) if args.size() > 0 else ""
		var data := str(args[1]) if args.size() > 1 else ""
		if name == "" or data == "":
			done.call("")
			return
		done.call(import_bytes(name, Marshalls.base64_to_raw(data))))
	window.godotSongPicked = _web_callback
	JavaScriptBridge.eval("""
		(function () {
			var input = document.createElement('input');
			input.type = 'file';
			input.accept = 'audio/mpeg,.mp3,.ogg,.wav';
			input.onchange = function () {
				var f = input.files && input.files[0];
				if (!f) { window.godotSongPicked('', ''); return; }
				var r = new FileReader();
				r.onload = function () { window.godotSongPicked(f.name, String(r.result).split(',')[1] || ''); };
				r.onerror = function () { window.godotSongPicked('', ''); };
				r.readAsDataURL(f);
			};
			input.click();
		})();
	""", true)
