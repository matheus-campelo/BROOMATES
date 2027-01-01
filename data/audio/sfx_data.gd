class_name SfxData
extends Resource
## One sound of the game. Instances live in data/audio/sfx_bank.tres; tune them there, not in code.
## The files come from tools/audio/build_sfx.py, levelled by docs/contracts/10-assets.md.

@export var id: StringName = &"sfx"
@export var display_name: String = "SFX" # untranslated: editor default
## Written on the screen when it sounds in the world, for whoever plays without sound.
## Only what a player has to know about has one.
@export var caption: String = ""
## More than one for a sound heard many times in a row: one is drawn at random.
@export var streams: Array[AudioStream] = []
## How loud it is in the game beside the others, which the files do not say.
@export_range(-40.0, 1.0) var volume_db: float = -8.0
## Random pitch of each play (fraction, 0.06 = +/-6%).
@export_range(0.0, 0.3) var pitch_jitter: float = 0.04
@export var loop: bool = false
