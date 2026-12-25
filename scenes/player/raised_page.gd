class_name RaisedPage
extends RefCounted
## What a pair of hands holds up to read: the grimoire that it carries, or the Guild's
## contract. CarryHands carries, and asks here how far a raised book comes up.

signal changed

## The numbers travel in RemoteWizard's snapshot.
enum Page { NONE, BOOK, CONTRACT }

## The raised book: how far from the chest, how much higher, how much it leans back.
const DISTANCE_M: float = 0.8
const RISE_M: float = 0.34
const TILT: float = deg_to_rad(52.0)
## To the side the camera is on, and turned to it: straight ahead, the hat covers the page.
const SIDE_M: float = 0.45
const TURN: float = deg_to_rad(8.0)
const LIFT_S: float = 0.25

var page: Page = Page.NONE:
	set(value):
		if value == page:
			return
		page = value
		_contract.set_raised(page == Page.CONTRACT)
		changed.emit()

var _lift: float = 0.0
var _book: Grimoire = null
var _hold_point: Marker3D = null
var _contract: GuildContract = null


func setup(hold_point: Marker3D, contract: GuildContract) -> void:
	_hold_point = hold_point
	_contract = contract


func is_up() -> bool: return page != Page.NONE
func rise_m() -> float: return RISE_M * _lift
func distance_m(carried_m: float) -> float: return lerpf(carried_m, DISTANCE_M, _lift)


## One tick, with whatever the hands hold, or null. A book that left them closes.
func lift(delta: float, held: RigidBody3D) -> void:
	_lift = move_toward(_lift, float(page == Page.BOOK), delta / LIFT_S)
	_hold_point.position.x = SIDE_M * _lift
	_hold_point.rotation = Vector3(TILT, TURN, 0.0) * smoothstep(0.0, 1.0, _lift)
	if _book != null and _book != held:
		_book.is_read = false
	_book = held as Grimoire
	if _book != null:
		_book.is_read = page == Page.BOOK
