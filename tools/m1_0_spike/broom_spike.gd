extends Node
## M1.0 probe: a host flies the production broom straight and every client logs
## where it displays it. Arguments after "--": role=host|client
## method=manual|netfox|raw seconds=N out=FILE [speech=WAV] [ip=ADDRESS]
## [throttle=default].

const SnapshotBuffer: GDScript = preload("res://tools/m1_0_spike/snapshot_buffer.gd")
const EnetThrottle: GDScript = preload("res://tools/m1_0_spike/enet_throttle.gd")
const BROOM: PackedScene = preload("res://scenes/vehicles/broom.tscn")
const PORT: int = 7777
const CLIENTS: int = 3
## Outlasts netfox's clock sync.
const SETTLE_S: float = 4.0
const START: Vector3 = Vector3(0.0, 40.0, 0.0)
const PASSENGER_SEAT: int = 2

var _args: Dictionary[String, String] = {}
var _log: PackedStringArray = []
var _broom: Broom
var _buffer: SnapshotBuffer = SnapshotBuffer.new()
var _last_raw: Transform3D = Transform3D(Basis.IDENTITY, START)
var _flying: bool = false
var _connected: bool = false
var _settled_clients: int = 0
var _physics_frame: int = 0
var _physics_locked: Node3D = Node3D.new()
var _seat_child: Node3D = Node3D.new()

@onready var _proxy: Node3D = $BroomProxy
@onready var _load: Node = $CrewLoad


func _ready() -> void:
	for argument: String in OS.get_cmdline_user_args():
		_args[argument.get_slice("=", 0)] = argument.get_slice("=", 1)
	Engine.max_fps = 60
	if _args.has("speech"):
		_load.call(&"load_speech", _args["speech"])
	_proxy.position = START
	_broom = BROOM.instantiate() as Broom
	_broom.group_size = 4
	_broom.position = START
	add_child(_broom)
	if _args["role"] == "host":
		await _run_host()
	else:
		await _run_client()


func _run_host() -> void:
	for profile: int in 4:
		var occupant: BroomDummy = BroomDummy.new(profile)
		add_child(occupant)
		_broom.claim_seat(occupant, profile)
	_broom.freeze = true
	var peer: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	assert(peer.create_server(PORT, CLIENTS, 6) == OK)
	multiplayer.multiplayer_peer = peer
	if _args.get("throttle") != "default":
		EnetThrottle.stop(multiplayer)
	_start_netfox()
	while multiplayer.get_peers().size() < CLIENTS:
		await get_tree().process_frame
	_connected = true
	await _settle()
	while _settled_clients < CLIENTS:
		await get_tree().process_frame
	_begin.rpc()
	_broom.freeze = false
	_broom.set_input_override(0.0, true, 0.0)
	_flying = true
	await get_tree().create_timer(float(_args["seconds"])).timeout
	_flying = false
	_connected = false
	_load.set(&"active", false)
	_finish.rpc()
	await get_tree().create_timer(2.0).timeout
	_save_and_quit()


func _run_client() -> void:
	_broom.set_physics_process(false)
	_broom.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	_broom.freeze = true
	add_child(_physics_locked)
	_broom.get_seat_marker(PASSENGER_SEAT).add_child(_seat_child)
	var peer: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	assert(peer.create_client(_args["ip"], PORT, 6) == OK)
	multiplayer.multiplayer_peer = peer
	if _args.get("throttle") != "default":
		EnetThrottle.stop(multiplayer)
	multiplayer.server_disconnected.connect(_save_and_quit)
	multiplayer.connected_to_server.connect(_start_netfox)
	await multiplayer.connected_to_server
	await _settle()
	_settled.rpc_id(1)


func _settle() -> void:
	await get_tree().create_timer(SETTLE_S).timeout
	while _args.get("throttle") != "default" and not EnetThrottle.is_open(multiplayer):
		await get_tree().process_frame


## The addon is absent from the repository, so nothing here may name its types.
func _start_netfox() -> void:
	if _args["method"] != "netfox":
		return
	var paths: Array[String] = [":transform"]
	var schemas: GDScript = load("res://addons/netfox/schemas/network-schemas.gd") as GDScript
	var synchronizer: Node = (load("res://addons/netfox/state-synchronizer.gd") as GDScript).new() as Node
	synchronizer.name = "StateSynchronizer"
	synchronizer.set(&"root", _proxy)
	synchronizer.set(&"properties", paths)
	_proxy.add_child(synchronizer)
	synchronizer.call(&"set_schema", {":transform": schemas.call(&"transform3f32")})
	var network_time: Node = get_node(^"/root/NetworkTime")
	if multiplayer.is_server():
		network_time.connect(&"on_tick", func(_delta: float, _tick: int) -> void:
			_proxy.transform = _broom.global_transform)
	else:
		# netfox turns interpolation off in headless processes.
		get_node(^"/root/InterpolationServer").call(&"set_server_enabled", true)
		var interpolator: Node = (load("res://addons/netfox/tick-interpolator.gd") as GDScript).new() as Node
		interpolator.set(&"root", _proxy)
		interpolator.set(&"properties", paths)
		_proxy.add_child(interpolator)
	network_time.call(&"start")


func _physics_process(_delta: float) -> void:
	if _args["role"] == "client":
		# Same moment SeatController locks a wizard to the seat today.
		_physics_locked.global_transform = _broom.get_seat_marker(PASSENGER_SEAT).global_transform
		return
	_physics_frame += 1
	if _flying:
		_log_row([_broom.global_position, _broom.linear_velocity])
	if _args["method"] != "netfox" and _physics_frame % 2 == 0 and _connected:
		var q: Quaternion = _broom.global_basis.get_rotation_quaternion()
		_snapshot.rpc(Time.get_unix_time_from_system(), _broom.global_position,
				PackedFloat32Array([q.x, q.y, q.z, q.w]), _broom.linear_velocity)


func _process(delta: float) -> void:
	if _args["role"] == "host" or not _flying or (_args["method"] == "manual" and _buffer.is_empty()):
		return
	match _args["method"]:
		"manual":
			_broom.global_transform = _buffer.sample(Time.get_unix_time_from_system(), delta)
		"netfox":
			_broom.global_transform = _proxy.transform
		"raw":
			_broom.global_transform = _last_raw
	var seat: Vector3 = _broom.get_seat_marker(PASSENGER_SEAT).global_position
	_log_row([_broom.global_position, Vector3(
			_seat_child.global_position.distance_to(seat),
			_physics_locked.global_position.distance_to(seat), 0.0)])


func _log_row(vectors: Array[Vector3]) -> void:
	var row: PackedStringArray = ["%.6f" % Time.get_unix_time_from_system()]
	for v: Vector3 in vectors:
		row.append("%.5f,%.5f,%.5f" % [v.x, v.y, v.z])
	_log.append(",".join(row))


func _save_and_quit() -> void:
	var file: FileAccess = FileAccess.open(_args["out"], FileAccess.WRITE)
	file.store_string("\n".join(_log) + "\n")
	if _args["role"] == "client":
		var stats: Dictionary[String, Variant] = {
			"rtts_ms": _load.get(&"rtts_ms"), "sent": _load.get(&"newest_ping_answered"),
			"host_saw": _load.get(&"pings_seen_by_host")}
		FileAccess.open(_args["out"] + ".json", FileAccess.WRITE).store_string(JSON.stringify(stats))
	get_tree().quit()


@rpc("any_peer", "call_remote", "reliable")
func _settled() -> void:
	_settled_clients += 1


@rpc("authority", "call_local", "reliable")
func _begin() -> void:
	_load.set(&"active", true)
	_flying = not multiplayer.is_server()


@rpc("authority", "call_remote", "reliable")
func _finish() -> void:
	_flying = false
	_load.set(&"active", false)
	_save_and_quit()


# Not unreliable_ordered: GodotSteam's peer sends that mode as reliable.
@rpc("authority", "call_remote", "unreliable", 1)
func _snapshot(time: float, at: Vector3, rotation: PackedFloat32Array, velocity: Vector3) -> void:
	var snapshot: SnapshotBuffer.Snapshot = SnapshotBuffer.Snapshot.new()
	snapshot.time = time
	snapshot.position = at
	snapshot.rotation = Quaternion(rotation[0], rotation[1], rotation[2], rotation[3])
	snapshot.velocity = velocity
	if _buffer.push(snapshot, Time.get_unix_time_from_system()):
		_last_raw = Transform3D(Basis(snapshot.rotation), at)
