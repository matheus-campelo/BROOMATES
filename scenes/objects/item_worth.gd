class_name ItemWorth
extends RefCounted
## What a carried item is worth and how whole it is (GDD 3.3, CONTRACTS 3). Both live in
## the metas of its body, so anything that hands can hold has them.

const INTEGRITY: StringName = &"integrity"
## How much of a blow it bears tonight: at half of it, every blow takes twice as much.
const STURDINESS: StringName = &"sturdiness"
const HEAVY_POINTS: int = 150
const LIGHT_POINTS: int = 50
## The integrity travels in percent, and the host has to sell what the others see.
const PERCENT: float = 0.01


## From 0, scrap, to 1, as good as new.
static func integrity_of(body: RigidBody3D) -> float:
	return float(body.get_meta(INTEGRITY, 1.0))


static func set_integrity(body: RigidBody3D, integrity: float) -> void:
	body.set_meta(INTEGRITY, clampf(integrity, 0.0, 1.0))


## A blow took that much from it, or would have on a night like any other.
static func wear(body: RigidBody3D, loss: float) -> void:
	set_integrity(body, snappedf(integrity_of(body) - loss / float(body.get_meta(STURDINESS, 1.0)), PERCENT))


static func points_of(body: RigidBody3D) -> int:
	var whole: int = int(body.get_meta(&"score_value",
			HEAVY_POINTS if bool(body.get_meta(&"heavy", false)) else LIGHT_POINTS))
	return roundi(whole * integrity_of(body))
