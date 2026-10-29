extends Node
## Online play: fight a friend on another computer, over the internet or
## the same Wi-Fi (an autoload, like GameSettings).
##
## One player hosts and the other joins with the host's address. The host
## runs the game as usual with their friend as Player 2: the friend's
## buttons come over the network and press Player 2's, and the host's
## screen is copied to the friend's (scripts/net_mirror.gd) on character
## select and in the match. So both see the same fight, the friend a moment
## later, and the two can never get out of step.
##
## Two ways to meet:
##  - A lobby code: both connect to a lobby server (noray,
##    github.com/foxssake/noray), the host gets a code, the friend types it in,
##    and the server relays the traffic between them. No router setup.
##  - Direct: on the same Wi-Fi, or over the internet with the host forwarding
##    PORT (UDP) on their router, the friend types the host's address.

signal changed  ## Connected, disconnected, or `status` has news (the Online screen listens).

enum Role { NONE, HOST, CLIENT }
const PORT := 7777
const VERSION := 1  ## Both have to be running the same version of the game.
const LOBBY_SCENE := "res://scenes/online.tscn"
const SELECT_SCENE := "res://scenes/character_select.tscn"
const MATCH_SCENE := "res://scenes/main.tscn"
const MIRRORED := [SELECT_SCENE, MATCH_SCENE]  ## The screens the friend sees too.
const ROSTER_FILE := "user://online_wrestlers.json"  ## The friend's copy of the host's made-up wrestlers.
## GameSettings the friend's copy of the match is built from.
const SETTINGS := ["mode", "match_type", "slots", "rumble_entrants", "rumble_cpu", "iron_minutes",
		"partners_together", "stocks", "items", "venue", "entrances", "interference", "title_match",
		"characters", "outfits", "show_hitboxes", "game_speed"]
## What the host may ask the friend's game to do.
const AUDIO_CALLS := [&"play", &"announce", &"announce_sequence", &"play_music", &"stop_music",
		&"crowd_start", &"crowd_stop", &"crowd"]
const FX_CALLS := [&"hit", &"slam", &"finisher", &"camera_flash"]
## The lobby server everyone uses unless they type in another on the Online
## screen ("name" or "name:port"). Fill this in once there's one running
## (see README "Online"), so friends don't need to type it.
const LOBBY_SERVER := ""
const NORAY_PORT := 8890            ## The lobby server's TCP port...
const NORAY_REGISTRAR_PORT := 8809  ## ...and the UDP port that learns our address.
const CONFIG_FILE := "user://online.cfg"
const TAP_TICKS := 2  ## A quick tap is held down this many physics ticks, so the game sees it.
const SEND_USEC := 16000  ## Send at most about 60 times a second (fast screens draw more often).

var role := Role.NONE
var friend_here := false  ## Host: the friend has joined. Friend: we're in the host's game.
var status := ""          ## What's going on, for the Online screen.
var busy := false         ## Getting a lobby code, or looking one up.
var lobby_code := ""      ## Host: the code the friend types in.
var lobby_server := ""    ## Where the lobby server is (saved; LOBBY_SERVER if never set).
var _friend := 0          ## Host: the friend's peer id.
var _scene: Node          ## The screen we last set up for.
var _serial := 0          ## Which screen the messages are for (the host counts them).
var _mirror: NetMirror
var _last_send := 0       ## When we last sent a frame (or our buttons), in microseconds.

# The host: the friend's buttons.
var _actions: Array[String] = []   ## "left", "attack"... (Player 1's actions without "p1_").
var _strength := PackedByteArray() ## How far each is pressed (0-255).
var _presses := PackedByteArray()  ## How many times each has been pressed (counts up and wraps).
var _seen := PackedByteArray()
var _down: Array[bool] = []        ## We're holding Player 2's action down.
var _tap_left: Array[int] = []

# The friend.
var _counts := PackedByteArray()
var _pending: Dictionary = {}      ## The host's screen, while ours loads: {serial, path, records}.
var _early: Array = []             ## Messages for it that came before it loaded.
var _own: Dictionary = {}          ## Our own GameSettings, put back when we leave.
var _leave_left := 0.0             ## Esc pressed once: press again within this long to leave.

# The lobby server.
var _noray: StreamPeerTCP
var _noray_ip := ""
var _noray_pid := ""
var _noray_text := ""
var _noray_lines: Array[String] = []
var _attempt := 0                  ## Bumped by leave(), so a lookup still going gives up.

var _overlay: CanvasLayer
var _badge: Label
var _toast: Label
var _toast_left := 0.0
var _blocker: Control


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # Keeps the friend's screen going while the host pauses.
	process_priority = 1000                  # After everything else has moved this frame.
	process_physics_priority = -1000         # Before the wrestlers read their buttons.
	for a in InputMap.get_actions():
		if String(a).begins_with("p1_"):
			_actions.append(String(a).substr(3))
	for list in [_strength, _presses, _seen, _counts]:
		list.resize(_actions.size())
	_down.resize(_actions.size())
	_tap_left.resize(_actions.size())
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(_on_failed)
	multiplayer.server_disconnected.connect(_on_server_gone)
	var audio := get_node_or_null("/root/Audio")
	if audio:
		audio.called.connect(func(method: StringName, args: Array):
			if role == Role.HOST and _mirror and friend_here:
				_mirror.queue(["audio", method, args]))
	_build_overlay()
	var cfg := ConfigFile.new()
	cfg.load(CONFIG_FILE)
	lobby_server = str(cfg.get_value("online", "server", LOBBY_SERVER))


# ------------------------------------------------------------ connecting

## Host a game on `port`. Returns OK, or why not (the port's in use, say).
func host_game(port: int = PORT) -> Error:
	leave()
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_server(port, 1)
	if err != OK:
		_set_status("Couldn't host on port %d. Is another copy of the game hosting?" % port)
		return err
	peer.host.compress(ENetConnection.COMPRESS_RANGE_CODER)
	multiplayer.multiplayer_peer = peer
	role = Role.HOST
	_set_status("Waiting for your friend to join...")
	return OK


## Join the game hosted at `address` (an IP address or a name).
func join_game(address: String, port: int = PORT) -> Error:
	leave()
	address = address.strip_edges()
	if address == "":
		_set_status("Type in the host's address first.")
		return ERR_INVALID_PARAMETER
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_client(address, port)
	if err != OK:
		_set_status("Couldn't connect to %s." % address)
		return err
	peer.host.compress(ENetConnection.COMPRESS_RANGE_CODER)
	multiplayer.multiplayer_peer = peer
	role = Role.CLIENT
	_set_status("Connecting to %s..." % address)
	return OK


## Host a game with a lobby code from the lobby server. Returns OK once
## there's a code (lobby_code), or why not (`status` says).
func host_lobby() -> Error:
	leave()
	var attempt := _attempt
	busy = true
	_set_status("Getting a lobby code...")
	var code := await _noray_register()
	if attempt != _attempt:
		return ERR_SKIP
	if code == "":
		_noray_close()
		busy = false
		changed.emit()
		return FAILED
	var port := await _noray_open_port()
	if attempt != _attempt:
		return ERR_SKIP
	var peer := ENetMultiplayerPeer.new()
	if port <= 0 or peer.create_server(port, 1) != OK:
		_noray_close()
		busy = false
		_set_status("Couldn't get through to the lobby server. Try again?")
		return FAILED
	peer.host.compress(ENetConnection.COMPRESS_RANGE_CODER)
	multiplayer.multiplayer_peer = peer
	role = Role.HOST
	lobby_code = code
	busy = false
	_set_status("Waiting for your friend to join...")
	return OK


## Join the game with this lobby code.
func join_lobby(code: String) -> Error:
	leave()
	code = code.strip_edges()
	var attempt := _attempt
	busy = true
	_set_status("Looking up the lobby...")
	var mine := await _noray_register()
	if attempt != _attempt:
		return ERR_SKIP
	var port := 0
	if mine != "":
		port = await _noray_open_port()
	if attempt != _attempt:
		return ERR_SKIP
	if port <= 0:
		_noray_close()
		busy = false
		if mine != "":
			_set_status("Couldn't get through to the lobby server. Try again?")
		return FAILED
	_noray_send("connect-relay " + code)
	var relay := await _noray_wait("connect-relay", 6.0)
	if attempt != _attempt:
		return ERR_SKIP
	busy = false
	if relay.to_int() <= 0:
		_noray_close()
		_set_status("There's no lobby with that code. Check it, and that your friend is still hosting.")
		return FAILED
	var peer := ENetMultiplayerPeer.new()
	if peer.create_client(_noray_ip, relay.to_int(), 0, 0, 0, port) != OK:
		_noray_close()
		_set_status("Couldn't connect through the lobby server.")
		return FAILED
	peer.host.compress(ENetConnection.COMPRESS_RANGE_CODER)
	multiplayer.multiplayer_peer = peer
	role = Role.CLIENT
	_set_status("Joining the lobby...")
	return OK


## Use another lobby server from now on ("" for the game's own).
func set_lobby_server(server: String) -> void:
	lobby_server = server.strip_edges()
	var cfg := ConfigFile.new()
	cfg.load(CONFIG_FILE)
	cfg.set_value("online", "server", lobby_server)
	cfg.save(CONFIG_FILE)


## Stop hosting, or leave the host's game.
func leave() -> void:
	_attempt += 1
	_noray_close()
	lobby_code = ""
	if busy:
		busy = false
		_set_status("")
	if role == Role.NONE:
		return
	var was := role
	_stop_mirror()
	_release_all()
	if multiplayer.multiplayer_peer:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	role = Role.NONE
	friend_here = false
	_friend = 0
	_pending = {}
	_early.clear()
	if was == Role.CLIENT:
		_put_back_own_settings()
		if _in_mirrored_scene():
			get_tree().change_scene_to_file(LOBBY_SCENE)
	_set_status("")


func is_online() -> bool:
	return role != Role.NONE


## This screen is our frozen copy of the host's: it shows what the host
## sends and starts nothing itself (main.gd skips its 3-2-1).
func is_copy() -> bool:
	return role == Role.CLIENT and (not _pending.is_empty() or _mirror != null)


## The player slot a friend over the network is playing (character select
## won't let it back out to the menu), or -1.
func remote_slot() -> int:
	return 1 if role == Role.HOST and friend_here else -1


## This computer's addresses on the local network, to tell a friend.
func local_addresses() -> Array[String]:
	var out: Array[String] = []
	for a in IP.get_local_addresses():
		if a.contains(".") and not a.begins_with("127.") and not a.begins_with("169.254."):
			out.append(a)
	return out


## The round trip to the other computer in milliseconds, or -1.
func ping_ms() -> int:
	var peer := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if peer == null or not friend_here:
		return -1
	var other := peer.get_peer(_friend if role == Role.HOST else 1)
	return int(other.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME)) if other else -1


func _set_status(text: String) -> void:
	status = text
	changed.emit()


func _on_peer_connected(id: int) -> void:
	if role == Role.HOST and id != 1:
		_friend = id  # Says hello (_hello) next, with its version.


func _on_peer_disconnected(id: int) -> void:
	if role == Role.HOST and id == _friend:
		friend_here = false
		_friend = 0
		_stop_mirror()
		_release_all()
		_show_toast("Your friend left.")
		_set_status("Your friend left. Waiting for someone to join...")


func _on_connected() -> void:
	_hello.rpc_id(1, VERSION)


func _on_failed() -> void:
	role = Role.NONE
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	_set_status("Couldn't reach the host. Check the address, and that they're hosting.")


func _on_server_gone() -> void:
	var text := "Lost the connection to the host."
	leave()
	_show_toast(text)
	_set_status(text)


@rpc("any_peer", "call_remote", "reliable")
func _hello(version: int) -> void:
	if role != Role.HOST:
		return
	var id := multiplayer.get_remote_sender_id()
	if version != VERSION:
		_turned_away.rpc_id(id, "The host is running a different version of the game.")
		(multiplayer.multiplayer_peer as ENetMultiplayerPeer).disconnect_peer(id)
		return
	_friend = id
	friend_here = true
	_show_toast("Your friend joined!")
	_set_status("Your friend is here! Set up the match, then pick your wrestlers.")
	_welcomed.rpc_id(id)
	_scene = null  # Show them whatever's on screen now.


@rpc("authority", "call_remote", "reliable")
func _welcomed() -> void:
	friend_here = true
	_set_status("Connected! The host is setting up the match.")


@rpc("authority", "call_remote", "reliable")
func _turned_away(why: String) -> void:
	leave()
	_set_status(why)


# ----------------------------------------------------------- lobby server
# noray's protocol: lines of "command data" over TCP. "register-host" gets
# us a code (set-oid, the one friends type) and a private id (set-pid),
# which we send over UDP from the port the game will use, so the server
# learns our address. "connect-relay <code>" then gives each side a port on
# the server that forwards to the other.

## Connect and register. Returns our lobby code, or "" (`status` says why).
func _noray_register() -> String:
	var server := lobby_server if lobby_server != "" else LOBBY_SERVER
	if server == "":
		_set_status("No lobby server is set up yet. Type one in below, or use Direct.")
		return ""
	var host := server
	var port := NORAY_PORT
	if server.contains(":"):
		host = server.get_slice(":", 0)
		port = server.get_slice(":", 1).to_int()
	_noray_ip = IP.resolve_hostname(host, IP.TYPE_IPV4)
	if _noray_ip == "":
		_set_status("Couldn't find the lobby server %s." % server)
		return ""
	_noray = StreamPeerTCP.new()
	_noray_text = ""
	_noray_lines.clear()
	if _noray.connect_to_host(_noray_ip, port) != OK:
		_set_status("Couldn't reach the lobby server.")
		return ""
	var until := Time.get_ticks_msec() + 5000
	while _noray and _noray.get_status() == StreamPeerTCP.STATUS_CONNECTING and Time.get_ticks_msec() < until:
		await get_tree().process_frame
		if _noray:
			_noray.poll()
	if _noray == null or _noray.get_status() != StreamPeerTCP.STATUS_CONNECTED:
		_set_status("Couldn't reach the lobby server. Is it running?")
		return ""
	_noray_send("register-host")
	var oid := await _noray_wait("set-oid", 5.0)
	_noray_pid = await _noray_wait("set-pid", 5.0)
	if oid == "" or _noray_pid == "":
		_set_status("The lobby server didn't answer.")
		return ""
	return oid


## Pick a UDP port for the game and tell the server its address from there.
## Returns the port, or 0.
func _noray_open_port() -> int:
	var udp := PacketPeerUDP.new()
	var port := 0
	for i in 20:
		port = randi_range(20000, 60000)
		if udp.bind(port) == OK:
			break
		port = 0
	if port == 0:
		return 0
	udp.set_dest_address(_noray_ip, NORAY_REGISTRAR_PORT)
	var ok := false
	var until := Time.get_ticks_msec() + 5000
	var next_send := 0
	while not ok and Time.get_ticks_msec() < until:
		if Time.get_ticks_msec() >= next_send:
			udp.put_packet(_noray_pid.to_utf8_buffer())
			next_send = Time.get_ticks_msec() + 250
		while udp.get_available_packet_count() > 0:
			ok = ok or udp.get_packet().get_string_from_utf8() == "OK"
		if not ok:
			await get_tree().process_frame
	udp.close()
	return port if ok else 0


func _noray_send(line: String) -> void:
	if _noray and _noray.get_status() == StreamPeerTCP.STATUS_CONNECTED:
		_noray.put_data((line + "\n").to_utf8_buffer())


func _noray_poll() -> void:
	if _noray == null:
		return
	_noray.poll()
	if _noray.get_status() != StreamPeerTCP.STATUS_CONNECTED:
		return
	var n := _noray.get_available_bytes()
	if n > 0:
		var got := _noray.get_data(n)
		if got[0] == OK:
			_noray_text += (got[1] as PackedByteArray).get_string_from_utf8()
	while _noray_text.contains("\n"):
		var at := _noray_text.find("\n")
		_noray_lines.append(_noray_text.substr(0, at).strip_edges())
		_noray_text = _noray_text.substr(at + 1)


## The data of the next "command data" line from the server, or "" if none comes in time.
func _noray_wait(command: String, seconds: float) -> String:
	var until := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < until:
		_noray_poll()
		for i in _noray_lines.size():
			if _noray_lines[i].get_slice(" ", 0) == command:
				var line := _noray_lines[i]
				_noray_lines.remove_at(i)
				return line.substr(command.length() + 1)
		if _noray == null:
			return ""
		await get_tree().process_frame
	return ""


## Host: a friend is coming through the relay. Send them a packet first, so
## our router lets theirs in.
func _noray_answer() -> void:
	var peer := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	while not _noray_lines.is_empty():
		var line: String = _noray_lines.pop_front()
		if line.begins_with("connect-relay ") and peer and peer.host:
			for i in 3:
				peer.host.socket_send(_noray_ip, line.get_slice(" ", 1).to_int(), "hi".to_utf8_buffer())


func _noray_close() -> void:
	if _noray:
		_noray.disconnect_from_host()
	_noray = null
	_noray_lines.clear()


# --------------------------------------------------------------- frames

func _process(delta: float) -> void:
	_update_overlay(delta)
	_noray_poll()
	var scene := get_tree().current_scene
	if role == Role.HOST:
		_noray_answer()
		if scene != _scene:
			_scene = scene
			_host_new_scene(scene)
		if _mirror and friend_here and is_instance_valid(_mirror.root) and _time_to_send():
			var full := _mirror.sending_everything()
			var frame := _mirror.capture()
			var msgs := _mirror.take_messages()
			if not msgs.is_empty():
				_mirror_msgs.rpc_id(_friend, _serial, msgs)
			var audio := get_node_or_null("/root/Audio")
			var heat: float = audio.heat if audio else 0.0
			if full:  # Everything at once, so it mustn't get lost.
				_mirror_full_frame.rpc_id(_friend, _serial, frame, Engine.time_scale, heat)
			else:
				_mirror_frame.rpc_id(_friend, _serial, frame, Engine.time_scale, heat)
	elif role == Role.CLIENT:
		if scene != _scene and scene != null and not _pending.is_empty() \
				and scene.scene_file_path == _pending["path"]:
			_scene = scene
			_client_bind(scene)
		if _mirror and friend_here:
			_count_presses()
			if _time_to_send():
				_pad.rpc_id(1, _pad_strength(), _counts)


func _host_new_scene(scene: Node) -> void:
	_stop_mirror()
	_release_all()
	if scene == null:
		return
	if "menu_scene" in scene:
		scene.menu_scene = LOBBY_SCENE  # Quit (and Back on character select) goes to the Online screen.
	if not friend_here:
		return
	if not _in_mirrored_scene():
		_show_lobby.rpc_id(_friend)
		return
	_serial += 1
	_mirror = NetMirror.new()
	var records := _mirror.start_host(scene)
	if _mirror.arena and _mirror.arena.get("fx"):
		_mirror.arena.fx.played.connect(func(method: StringName, args: Array):
			if _mirror and friend_here:
				_mirror.queue(["fx", method, args]))
	_show_scene.rpc_id(_friend, _serial, scene.scene_file_path, _settings_for(scene), _roster_text(), records)


func _stop_mirror() -> void:
	if _mirror:
		_mirror.stop()
	_mirror = null


func _in_mirrored_scene() -> bool:
	var scene := get_tree().current_scene
	return scene != null and scene.scene_file_path in MIRRORED


func _settings_for(scene: Node) -> Dictionary:
	var d := {}
	for key in SETTINGS:
		if key in GameSettings:
			var v = GameSettings.get(key)
			d[key] = (v as Array).duplicate() if v is Array else v
	if "venue" in scene and scene.scene_file_path == MATCH_SCENE:
		d["venue"] = scene.venue  # "Random" picked one already.
	return d


func _roster_text() -> String:
	return FileAccess.get_file_as_string(Roster.save_path) if FileAccess.file_exists(Roster.save_path) else ""


@rpc("any_peer", "call_remote", "reliable")
func _need(serial: int, ids: Array) -> void:
	if role == Role.HOST and serial == _serial and _mirror and multiplayer.get_remote_sender_id() == _friend:
		_mirror_msgs.rpc_id(_friend, _serial, _mirror.describe(ids))
		_mirror.send_everything()


# ---------------------------------------------------------- the friend

@rpc("authority", "call_remote", "reliable")
func _show_scene(serial: int, path: String, settings: Dictionary, roster: String, records: Array) -> void:
	if role != Role.CLIENT or not (path in MIRRORED):
		return
	_stop_mirror()
	if _own.is_empty():
		for key in SETTINGS:
			if key in GameSettings:
				var v = GameSettings.get(key)
				_own[key] = (v as Array).duplicate() if v is Array else v
	_apply_settings(settings)
	GameSettings.entrance_pending = false  # The host's entrance shows up through the mirror.
	var f := FileAccess.open(ROSTER_FILE, FileAccess.WRITE)
	if f:
		f.store_string(roster if roster != "" else "{}")
		f.close()
		Roster.use_save_file(ROSTER_FILE)
	var audio := get_node_or_null("/root/Audio")
	if audio:
		audio.net_mute = true
	_pending = {"serial": serial, "path": path, "records": records}
	_early.clear()
	_scene = null
	get_tree().change_scene_to_file(path)


@rpc("authority", "call_remote", "reliable")
func _show_lobby() -> void:
	if role != Role.CLIENT:
		return
	_stop_mirror()
	_pending = {}
	Engine.time_scale = 1.0
	var audio := get_node_or_null("/root/Audio")
	if audio:
		audio.net_mute = false
	_set_status("The host is setting up the next match.")
	if get_tree().current_scene == null or get_tree().current_scene.scene_file_path != LOBBY_SCENE:
		get_tree().change_scene_to_file(LOBBY_SCENE)


## Our copy of the host's screen has loaded: freeze it and match it up.
func _client_bind(scene: Node) -> void:
	scene.process_mode = Node.PROCESS_MODE_DISABLED
	_mirror = NetMirror.new()
	var need := _mirror.start_client(scene, _pending["records"])
	_serial = _pending["serial"]
	_pending = {}
	# The bits that only look nice keep moving on their own.
	if _mirror.arena:
		if _mirror.arena.get("fx"):
			_mirror.arena.fx.process_mode = Node.PROCESS_MODE_ALWAYS
		for n in _mirror.arena.find_children("*", "Node3D", true, false):
			if n is Venue or n is CrowdSigns:
				n.process_mode = Node.PROCESS_MODE_ALWAYS
	_need.rpc_id(1, _serial, need)  # (Even with nothing missing: it says we're ready for everything.)
	for m in _early:
		_apply_messages(m)
	_early.clear()


@rpc("authority", "call_remote", "reliable")
func _mirror_msgs(serial: int, msgs: Array) -> void:
	if role != Role.CLIENT:
		return
	if _mirror and serial == _serial:
		_apply_messages(msgs)
	elif not _pending.is_empty() and serial == _pending["serial"]:
		_early.append(msgs)


func _apply_messages(msgs: Array) -> void:
	for m in msgs:
		match m[0]:
			"audio":
				var audio := get_node_or_null("/root/Audio")
				if audio and m[1] in AUDIO_CALLS:
					audio.relay(m[1], m[2])
			"fx":
				if _mirror.arena and _mirror.arena.get("fx") and m[1] in FX_CALLS:
					_mirror.arena.fx.callv(m[1], m[2])
			_:
				_mirror.apply_messages([m])


@rpc("authority", "call_remote", "reliable")
func _mirror_full_frame(serial: int, frame: Array, time_scale: float, heat: float) -> void:
	_mirror_frame(serial, frame, time_scale, heat)


@rpc("authority", "call_remote", "unreliable_ordered", 1)
func _mirror_frame(serial: int, frame: Array, time_scale: float, heat: float) -> void:
	if role != Role.CLIENT or _mirror == null or serial != _serial:
		return
	_mirror.apply_frame(frame)
	Engine.time_scale = clampf(time_scale, 0.05, 4.0)  # Slow motion: the flashes slow down too.
	var audio := get_node_or_null("/root/Audio")
	if audio:
		audio.heat = heat


func _apply_settings(d: Dictionary) -> void:
	for key in d:
		if not (key in SETTINGS) or not (key in GameSettings):
			continue
		var cur = GameSettings.get(key)
		if cur is Array:
			(cur as Array).assign(d[key])
		else:
			GameSettings.set(key, d[key])


func _put_back_own_settings() -> void:
	if not _own.is_empty():
		_apply_settings(_own)
		_own = {}
	Roster.use_save_file(Roster.SAVE_FILE)
	var audio := get_node_or_null("/root/Audio")
	if audio:
		audio.net_mute = false
	Engine.time_scale = 1.0


# ------------------------------------------------------------- buttons

## The friend plays with Player 1's keys or controller; they press the
## host's Player 2.
func _count_presses() -> void:
	for i in _actions.size():
		if Input.is_action_just_pressed("p1_" + _actions[i]):
			_counts[i] = (_counts[i] + 1) % 256


func _pad_strength() -> PackedByteArray:
	var strength := PackedByteArray()
	strength.resize(_actions.size())
	for i in _actions.size():
		strength[i] = int(roundf(Input.get_action_strength("p1_" + _actions[i]) * 255.0))
	return strength


func _time_to_send() -> bool:
	var now := Time.get_ticks_usec()
	if now - _last_send < SEND_USEC:
		return false
	_last_send = now
	return true


@rpc("any_peer", "call_remote", "unreliable_ordered", 2)
func _pad(strength: PackedByteArray, presses: PackedByteArray) -> void:
	if role != Role.HOST or multiplayer.get_remote_sender_id() != _friend:
		return
	if strength.size() == _actions.size() and presses.size() == _actions.size():
		_strength = strength
		_presses = presses


func _physics_process(_delta: float) -> void:
	if role != Role.HOST or not friend_here or _mirror == null:
		return
	for i in _actions.size():
		var a := "p2_" + _actions[i]
		if not InputMap.has_action(a):
			continue
		var s := _strength[i] / 255.0
		var tapped := _presses[i] != _seen[i]
		_seen[i] = _presses[i]
		if tapped:
			if _down[i]:
				Input.action_release(a)  # Let go and press again: a new press.
			Input.action_press(a, maxf(s, 1.0) if s <= 0.0 else s)
			_down[i] = true
			_tap_left[i] = TAP_TICKS
		elif s > 0.0:
			Input.action_press(a, s)  # (Already down: just how far.)
			_down[i] = true
		elif _down[i]:
			_tap_left[i] -= 1
			if _tap_left[i] <= 0:
				Input.action_release(a)
				_down[i] = false


func _release_all() -> void:
	for i in _actions.size():
		if _down[i]:
			Input.action_release("p2_" + _actions[i])
		_down[i] = false
		_strength[i] = 0
	_seen = _presses.duplicate()


# -------------------------------------------------------------- overlay

func _build_overlay() -> void:
	_overlay = CanvasLayer.new()
	_overlay.layer = 120
	add_child(_overlay)
	_blocker = Control.new()  # The friend can't click the host's buttons.
	_blocker.set_anchors_preset(Control.PRESET_FULL_RECT)
	_blocker.mouse_filter = Control.MOUSE_FILTER_STOP
	_blocker.hide()
	_overlay.add_child(_blocker)
	_badge = Label.new()
	_badge.position = Vector2(8, 694)
	_badge.add_theme_font_size_override("font_size", 16)
	_badge.add_theme_color_override("font_outline_color", Color.BLACK)
	_badge.add_theme_constant_override("outline_size", 6)
	_badge.hide()
	_overlay.add_child(_badge)
	_toast = Label.new()
	_toast.position = Vector2(0, 180)
	_toast.size = Vector2(1280, 50)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.add_theme_font_size_override("font_size", 30)
	_toast.add_theme_color_override("font_outline_color", Color.BLACK)
	_toast.add_theme_constant_override("outline_size", 10)
	_toast.hide()
	_overlay.add_child(_toast)


func _show_toast(text: String, seconds: float = 3.0) -> void:
	_toast.text = text
	_toast.show()
	_toast_left = seconds


func _update_overlay(delta: float) -> void:
	var real := delta / maxf(Engine.time_scale, 0.001)
	if _toast_left > 0.0:
		_toast_left -= real
		if _toast_left <= 0.0:
			_toast.hide()
	_leave_left = maxf(_leave_left - real, 0.0)
	var mirroring := friend_here and _in_mirrored_scene()
	_blocker.visible = role == Role.CLIENT and _mirror != null
	_badge.visible = mirroring
	if mirroring:
		var ping := ping_ms()
		var who := "Online: you're Player 1" if role == Role.HOST else "Online: you're Player 2 (Esc twice to leave)"
		_badge.text = who + ("   %d ms" % ping if ping >= 0 else "")


func _input(event: InputEvent) -> void:
	if role != Role.CLIENT or _mirror == null:
		return
	# The friend's copy of the screen is only for looking at.
	get_viewport().set_input_as_handled()
	if event.is_action_pressed("menu") or event.is_action_pressed("ui_cancel"):
		if _leave_left > 0.0:
			leave()
		else:
			_leave_left = 2.0
			_show_toast("Press Esc again to leave the online match.", 2.0)
