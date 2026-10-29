extends SceneTree
# Online play (scripts/online.gd, scripts/net_mirror.gd): this hosts, starts a
# second copy of the game that joins over the network (localhost), and
# checks the friend's buttons drive Player 2 and the friend's screen copies
# the host's. Run from this folder with:
#   godot --headless -s tests/online_test.gd
# (The second copy runs this same script with "-- client".)
# With "-- lobby" the two meet with a lobby code instead, through a stand-in
# for the lobby server (tests/fake_lobby.gd) that relays everything:
#   godot --headless -s tests/online_test.gd -- lobby

const PORT := 7791
const RESULT := "user://online_test_friend.txt"

var fails := 0
var online


func check(cond: bool, what: String) -> void:
	print(("PASS " if cond else "FAIL ") + what)
	if not cond:
		fails += 1


func wait(frames: int) -> void:
	for i in frames:
		await process_frame


func wait_for(cond: Callable, seconds: float) -> bool:
	var until := Time.get_ticks_msec() + int(seconds * 1000.0)
	while not cond.call():
		if Time.get_ticks_msec() > until:
			return false
		await process_frame
	return true


func hold(action: String, seconds: float) -> void:
	Input.action_press(action)
	var until := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < until:
		await process_frame
	Input.action_release(action)
	await wait(3)


## With a window (not --headless), save what this screen shows to user://.
func shot(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://online_%s.png" % name)


func _initialize() -> void:
	online = root.get_node("Online")
	await wait(2)  # The multiplayer API is set up once the tree is running.
	if "client" in OS.get_cmdline_user_args():
		_friend()
	else:
		_host()


# ------------------------------------------------------------------ host

func _host() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(RESULT))
	var lobby := "lobby" in OS.get_cmdline_user_args()
	var args := ["--path", ProjectSettings.globalize_path("res://"), "-s", "res://tests/online_test.gd", "--", "client"]
	var fake: Node = null
	if lobby:
		fake = load("res://tests/fake_lobby.gd").new()
		root.add_child(fake)
		await wait(2)
		online.lobby_server = "127.0.0.1"
		check((await online.host_lobby()) == OK and online.lobby_code != "", "gets a lobby code (%s)" % online.lobby_code)
		args.append_array(["--code", online.lobby_code])
	else:
		check(online.host_game(PORT) == OK, "hosts on port %d" % PORT)
	if DisplayServer.get_name() == "headless":
		args.push_front("--headless")
	var pid := OS.create_process(OS.get_executable_path(), args)
	check(pid > 0, "starts a second copy of the game to join")
	check(await wait_for(func(): return online.friend_here, 30.0), "the friend joins")

	var gs = root.get_node("GameSettings")
	gs.mode = gs.Mode.VS
	gs.slots.assign(["Human", "Human", "Off", "Off"])
	gs.match_type = "standard"
	gs.items = false
	gs.interference = 0
	gs.entrances = true
	change_scene_to_file("res://scenes/character_select.tscn")
	await wait(5)
	var select = current_scene
	check(select.menu_scene == online.LOBBY_SCENE, "character select's Back goes to the Online screen")
	# Player 1 (here) picks Duke; the friend moves Player 2's cursor and picks.
	await hold("p1_right", 0.1)
	await hold("p1_jump", 0.1)
	check(select._ready_flags[0], "Player 1 picks")
	shot("host_select")
	var start_cursor: int = select._cursor[1]
	check(await wait_for(func(): return select._cursor[1] != start_cursor, 20.0),
			"the friend's controller moves Player 2's cursor (%d -> %d)" % [start_cursor, select._cursor[1]])
	check(await wait_for(func(): return not is_instance_valid(select) or select._starting, 20.0), "the friend picks, and the match starts")
	var picked: String = gs.characters[1]
	check(await wait_for(func(): return current_scene != null and current_scene.scene_file_path == online.MATCH_SCENE, 20.0), "on to the match")
	var main = current_scene
	check(main.p2.character == picked, "Player 2 is who the friend picked (%s)" % picked)
	check(await wait_for(func(): return main._started, 60.0), "entrances, then the bell")
	shot("host_bell")
	var x0: float = main.p2.global_position.x
	check(await wait_for(func(): return absf(main.p2.global_position.x - x0) > 40.0, 20.0),
			"the friend walks Player 2 around (x %.0f -> %.0f)" % [x0, main.p2.global_position.x])
	var hits := [0]
	main.p1.got_hit.connect(func(_d): hits[0] += 1)
	check(await wait_for(func(): return hits[0] > 0 or main.p2.state == Wrestler.State.ATTACK, 20.0), "and does things with the buttons")

	# The friend writes down what it saw, then leaves.
	check(await wait_for(func(): return FileAccess.file_exists(RESULT), 40.0), "the friend reports back")
	var report := FileAccess.get_file_as_string(RESULT)
	print("  friend: " + report.replace("\n", " | "))
	for line in report.split("\n", false):
		check(line.begins_with("PASS"), "friend: " + line)
	check(await wait_for(func(): return not online.friend_here, 20.0), "the friend leaves, and the host notices")
	if fake:
		check(fake.relayed > 1000, "it all went through the lobby server's relay (%d packets)" % fake.relayed)
	online.leave()
	OS.kill(pid)
	print("FAILS: %d" % fails)
	quit(1 if fails > 0 else 0)


# ---------------------------------------------------------------- friend

var _lines: Array[String] = []


func note(cond: bool, what: String) -> void:
	_lines.append(("PASS " if cond else "FAIL ") + what)
	print("[friend] " + _lines[-1])


func _friend() -> void:
	change_scene_to_file("res://scenes/online.tscn")
	await wait(3)
	var user_args := OS.get_cmdline_user_args()
	if "--code" in user_args:
		online.lobby_server = "127.0.0.1"
		online.join_lobby(user_args[user_args.find("--code") + 1])
	else:
		online.join_game("127.0.0.1", PORT)
	note(await wait_for(func(): return online.friend_here, 20.0), "connects to the host")
	note(await wait_for(func(): return online._mirror != null and current_scene.scene_file_path == online.SELECT_SCENE, 30.0),
			"shows the host's character select")
	var m: NetMirror = online._mirror
	await wait(20)
	shot("friend_select")
	note(m.bound > 50, "matches up the host's character select (%d nodes matched, %d built)" % [m.bound, m.built])
	note(current_scene.process_mode == Node.PROCESS_MODE_DISABLED, "its own copy is frozen")
	await wait(30)
	# Pick: right twice, then strike (Player 1's keys here press the host's Player 2).
	await hold("p1_right", 0.1)
	await hold("p1_right", 0.1)
	await wait(20)
	await hold("p1_attack", 0.1)
	note(await wait_for(func(): return online._mirror != null and online._mirror != m and current_scene.scene_file_path == online.MATCH_SCENE, 30.0),
			"follows the host into the match")
	m = online._mirror
	var main = current_scene
	note(m.bound > 50 and m.built < m.bound, "matches up the match screen (%d matched, %d built)" % [m.bound, m.built])
	var view: Node3D = main.arena.get_children().filter(func(c): return c is WrestlerView)[1]
	var cam: Camera3D = main.arena.camera
	var cam0 := cam.global_transform
	note(await wait_for(func(): return not cam.global_transform.is_equal_approx(cam0), 30.0), "the camera moves with the host's")
	# Wait for the bell (the host's message label says GO!).
	note(await wait_for(func(): return main.message.text == "GO!", 60.0), "the host's 3-2-1-GO! shows up")
	shot("friend_bell")
	var pos0 := view.global_position
	await hold("p1_left", 1.2)
	note(absf(view.global_position.x - pos0.x) > 0.3, "our Player 2 walks on our screen too (%.2f -> %.2f)" % [pos0.x, view.global_position.x])
	for i in 6:
		await hold("p1_attack", 0.1)
		await wait(10)
	var f := FileAccess.open(RESULT, FileAccess.WRITE)
	f.store_string("\n".join(_lines))
	f.close()
	await wait(30)
	online.leave()
	await wait(10)
	quit()
