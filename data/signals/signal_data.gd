class_name SignalData
extends Resource
## Something a player says without a microphone, from the wheel of ArenaSignals. The
## instances live in data/signals/.

@export var title: String = ""
@export var icon: Texture2D = null
## Shown where the player is looking, and not over their head.
@export var marks_place: bool = false
## Of the ping_call that comes with it.
@export_range(0.5, 2.0) var pitch: float = 1.0
## The arcane greeting: hat up and a toot of the pocket horn instead of the ping.
@export var greets: bool = false
