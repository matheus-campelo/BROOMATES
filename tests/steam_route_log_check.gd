extends RoomCheck # seconds: 5 # green: ^STEAM LOG SUMMARY: [1-9][0-9]* passed, 0 failed
## What the game writes in its log about each Steam connection. Steam is not here:
## the readings have the shape and the values that the relay gave in the M1.0 spike
## (docs/CONTRACTS.md 7.1).
## Intent: docs/TESTE_COM_AMIGOS.md, "Steam reports a relayed path on every
## connection" and the delay between guests, both read from this log.
## Run: godot --headless --path . --script res://tests/steam_route_log_check.gd

## Letters i, a and d, as Steam sends the relay that the spike went through.
const IAD: int = 0x00696164


func _run() -> void:
	_equal(_route(16, IAD, 2, 1.0), "pelo relay iad, ping 2 ms, chega 100%",
			"a relayed connection says which relay")
	_equal(_route(0, 0, 14, 0.97), "SEM RELAY, ping 14 ms, chega 97%",
			"one without a relay stands out")
	_equal(_route(16, IAD, 2, -1.0), "pelo relay iad, ping 2 ms, chega ainda sem medida",
			"what Steam has not measured yet is not shown as loss")
	_finish("STEAM LOG")


func _route(flags: int, relay: int, ping: int, quality: float) -> String:
	return SteamRouteLog.route({"info_flags": flags, "pop_relay": relay},
			{"ping": ping, "local_quality": quality})
