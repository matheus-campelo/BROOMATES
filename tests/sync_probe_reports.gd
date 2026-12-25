class_name SyncProbeReports
extends RefCounted
## Query helpers over SyncProbe's per-peer reports (extracted from
## tests/sync_probe.gd to keep it under the 250 effective-line ceiling).


static func report(net: NetworkManagerNode, reports: Dictionary[int, Dictionary],
		viewer: int) -> Dictionary:
	return reports.get(net.peer_at(viewer), {"wizards": {}, "returns": 0})


static func shown(net: NetworkManagerNode, reports: Dictionary[int, Dictionary],
		viewer: int, slot: int) -> Dictionary:
	return (report(net, reports, viewer)["wizards"] as Dictionary).get(slot, {})


static func own_place(net: NetworkManagerNode, reports: Dictionary[int, Dictionary],
		slot: int) -> Vector3:
	return shown(net, reports, slot, slot).get("at", Vector3.INF)


static func place(net: NetworkManagerNode, reports: Dictionary[int, Dictionary],
		slot: int) -> Vector3:
	return shown(net, reports, 0, slot).get("at", Vector3.INF)


static func places(net: NetworkManagerNode,
		reports: Dictionary[int, Dictionary]) -> Array[Vector3]:
	var found: Array[Vector3] = []
	for slot: int in 4:
		found.append(place(net, reports, slot))
	return found


static func seen_at(net: NetworkManagerNode, reports: Dictionary[int, Dictionary],
		slot: int, there: Vector3, same_place_m: float) -> int:
	return range(4).filter(func(viewer: int) -> bool:
		return there.distance_to(
				shown(net, reports, viewer, slot).get("at", Vector3.INF)) < same_place_m).size()


static func count(net: NetworkManagerNode, reports: Dictionary[int, Dictionary],
		slot: int, what: String, value: Variant) -> int:
	return range(4).filter(func(viewer: int) -> bool:
		return shown(net, reports, viewer, slot).get(what) == value).size()


static func at_rest(net: NetworkManagerNode, reports: Dictionary[int, Dictionary],
		same_place_m: float) -> bool:
	return range(4).all(func(slot: int) -> bool:
		return count(net, reports, slot, "still", true) == 4 \
				and seen_at(net, reports, slot, place(net, reports, slot), same_place_m) == 4)


static func games_showing(net: NetworkManagerNode, reports: Dictionary[int, Dictionary],
		wizards: int) -> int:
	return range(4).filter(func(viewer: int) -> bool:
		return (report(net, reports, viewer)["wizards"] as Dictionary).size() == wizards).size()


static func returns(net: NetworkManagerNode, reports: Dictionary[int, Dictionary]) -> int:
	return range(4).reduce(func(total: int, viewer: int) -> int:
		return total + int(report(net, reports, viewer)["returns"]), 0)
