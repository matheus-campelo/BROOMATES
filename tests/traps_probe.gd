class_name TrapsProbe
extends ItemProbe
## ItemProbe for traps_check: also tells where each game shows the traps of the night and the
## loose hats, what the fans and the mines are doing, and how many springs it heard.

var _springs: int = 0


func _ready() -> void:
	super()
	get_node(^"/root/AudioManager").connect(&"sfx_played", func(id: StringName) -> void:
		_springs += int(id == &"spring"))


## In the same order in every game.
func traps() -> Array[Node3D]:
	return (get_tree().current_scene.get_node(^"TrapSync") as TrapSync).places.keys()


func _observe() -> Dictionary:
	var report: Dictionary = super()
	report.merge({
		"traps_at": traps().map(func(trap: Node3D) -> Transform3D: return trap.global_transform),
		"traps_do": traps().map(_shown_doing),
		"springs": _springs,
		"loose": get_tree().get_nodes_in_group(&"detached_cosmetic").map(
				func(piece: Node) -> Vector3: return (piece as Node3D).global_position),
	})
	return report


## What a player sees and hears of it. The lamp blinks, so it says nothing by itself.
func _shown_doing(trap: Node3D) -> String:
	if trap is SpringMine:
		return SpringMine.State.keys()[(trap as SpringMine).state]
	var is_loud: bool = trap.find_children("*", "AudioStreamPlayer3D", true, false).any(
			func(sound: AudioStreamPlayer3D) -> bool: return sound.playing)
	if trap is Conveyor:
		return "runs" if is_loud else "stopped"
	var is_blowing: bool = (trap.get_node(^"Mouth/FanGust/Lines") as GPUParticles3D).emitting
	return "blows" if is_blowing else "hums" if is_loud else "rests"
