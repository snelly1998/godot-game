extends Node
## A stand-in for the noray lobby server (github.com/foxssake/noray), with
## just enough of it for tests/online_test.gd: "register-host", the UDP
## address registrar and "connect-relay" with the relaying. On 127.0.0.1.

const TCP_PORT := 8890
const REGISTRAR_PORT := 8809
const FIRST_RELAY_PORT := 49152

var relayed := 0  ## Packets passed between the two.
var _tcp := TCPServer.new()
var _registrar := PacketPeerUDP.new()
var _hosts: Array[Dictionary] = []  ## {conn, text, oid, pid, ip, port, relay (PacketPeerUDP), relay_port}
var _next_port := FIRST_RELAY_PORT


func _ready() -> void:
	_tcp.listen(TCP_PORT, "127.0.0.1")
	_registrar.bind(REGISTRAR_PORT, "127.0.0.1")


func _process(_delta: float) -> void:
	while _tcp.is_connection_available():
		_hosts.append({"conn": _tcp.take_connection(), "text": "", "oid": "", "pid": "", "ip": "", "port": 0,
				"relay": null, "relay_port": 0})
	for h in _hosts:
		var conn: StreamPeerTCP = h["conn"]
		conn.poll()
		if conn.get_status() != StreamPeerTCP.STATUS_CONNECTED:
			continue
		var n := conn.get_available_bytes()
		if n > 0:
			h["text"] += (conn.get_data(n)[1] as PackedByteArray).get_string_from_utf8()
		while (h["text"] as String).contains("\n"):
			var at: int = h["text"].find("\n")
			var line: String = h["text"].substr(0, at)
			h["text"] = h["text"].substr(at + 1)
			_command(h, line.get_slice(" ", 0), line.substr(line.find(" ") + 1) if line.contains(" ") else "")
	while _registrar.get_available_packet_count() > 0:
		var pid := _registrar.get_packet().get_string_from_utf8()
		var ip := _registrar.get_packet_ip()
		var port := _registrar.get_packet_port()
		for h in _hosts:
			if h["pid"] == pid:
				if h["ip"] == "":
					h["ip"] = ip
					h["port"] = port
				_registrar.set_dest_address(ip, port)
				_registrar.put_packet("OK".to_utf8_buffer())
	for owner in _hosts:
		var socket: PacketPeerUDP = owner["relay"]
		while socket and socket.get_available_packet_count() > 0:
			var data := socket.get_packet()
			var ip := socket.get_packet_ip()
			var port := socket.get_packet_port()
			for sender in _hosts:
				if sender["ip"] == ip and sender["port"] == port and sender["relay"]:
					var out: PacketPeerUDP = sender["relay"]
					out.set_dest_address(owner["ip"], owner["port"])
					out.put_packet(data)
					relayed += 1


func _command(h: Dictionary, command: String, data: String) -> void:
	match command:
		"register-host":
			h["oid"] = _random_id(21)
			h["pid"] = _random_id(64)
			_send(h, "set-oid " + h["oid"])
			_send(h, "set-pid " + h["pid"])
		"connect-relay":
			for target in _hosts:
				if target["oid"] == data and target != h:
					_relay_for(target)
					_relay_for(h)
					_send(h, "connect-relay %d" % target["relay_port"])
					_send(target, "connect-relay %d" % h["relay_port"])


func _relay_for(h: Dictionary) -> void:
	if h["relay"]:
		return
	var socket := PacketPeerUDP.new()
	while socket.bind(_next_port, "127.0.0.1") != OK:
		_next_port += 1
	h["relay"] = socket
	h["relay_port"] = _next_port
	_next_port += 1


func _send(h: Dictionary, line: String) -> void:
	(h["conn"] as StreamPeerTCP).put_data((line + "\n").to_utf8_buffer())


func _random_id(length: int) -> String:
	const CHARS := "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_-"
	var s := ""
	for i in length:
		s += CHARS[randi() % CHARS.length()]
	return s
