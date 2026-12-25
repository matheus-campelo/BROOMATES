class_name ItemUse
extends Node3D
## What an item does besides being sold (GDD 3.5). Only the host switches it on and off,
## and every computer shows that it is on, which travels with the item (CONTRACTS 7.5).
##
## Tree: LootItem > the shape of its data (CollisionShape3D) > Use (this, or a script that
##       extends it, with the parts that move and the lights as children)

## Host only: whoever is this close hears it (M3.6).
signal noise_made(radius_m: float)
## Host only: small enemies this close stop for that long (M3).
signal stunned(radius_m: float, seconds: float)

## On while the key is down, from one press to the next, or for burst_s after a press.
enum Mode { HOLD, TOGGLE, BURST }

const NOISE_EVERY_S: float = 1.0

@export var mode: Mode
## What the prompt says after the key, and what it says while it is on. {coins} becomes
## what the item is worth right then. One without words has no key.
@export var words: String
@export var words_on: String
@export var burst_s: float
## The breath it takes after a burst.
@export var rest_s: float
@export var start_sfx: StringName
@export var loop_sfx: StringName

var is_on: bool = false:
	set(value):
		if value != is_on:
			is_on = value
			_switched()
## Whose it is, both set by LootItem.
var body: SharedCrate = null
var data: ItemData = null

var _left_s: float = 0.0
var _rest_left_s: float = 0.0
var _noise_in_s: float = 0.0
var _loop: AudioStreamPlayer3D = null

@onready var _audio: AudioManagerNode = get_node(^"/root/AudioManager")


func _ready() -> void:
	if not loop_sfx.is_empty():
		_loop = _audio.player_on(loop_sfx, self)


## Host only: the key of whoever has it in hands went down or up.
func press(is_down: bool) -> void:
	if mode == Mode.HOLD:
		is_on = is_down
	elif is_down and mode == Mode.TOGGLE:
		is_on = not is_on
	elif is_down and _rest_left_s <= 0.0:
		_left_s = burst_s
		_rest_left_s = burst_s + rest_s
		is_on = true


## Host only, once per physics tick.
func run(delta: float) -> void:
	_rest_left_s -= delta
	_left_s -= delta
	if (mode == Mode.HOLD and body.holder == 0) or (mode == Mode.BURST and _left_s <= 0.0):
		is_on = false
	_noise_in_s -= delta
	if is_on and _noise_in_s <= 0.0:
		_noise_in_s = NOISE_EVERY_S
		noise_made.emit(data.noise_on_use)


## On every computer. The scripts that extend this show the rest of it here.
func _switched() -> void:
	if is_on and not start_sfx.is_empty():
		_audio.play_at(start_sfx, global_position)
	if _loop != null:
		_loop.playing = is_on
