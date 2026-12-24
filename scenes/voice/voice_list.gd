class_name VoiceList
extends VBoxContainer
## One VoiceTag for each other player in the room, in the order of their names.

const TAG_SCENE: PackedScene = preload("res://scenes/voice/voice_tag.tscn")

@export var adjustable: bool = false


func _ready() -> void:
	var room: ProximityVoice = get_node(^"/root/Voice")
	room.voices.values().map(_add)
	room.voice_added.connect(_add)


func _add(voice: WizardVoice) -> void:
	var tag: VoiceTag = TAG_SCENE.instantiate() as VoiceTag
	tag.voice = voice
	tag.adjustable = adjustable
	var before: Array[Node] = get_children().filter(func(other: Node) -> bool:
		return (other as VoiceTag).voice.slot < voice.slot)
	add_child(tag)
	move_child(tag, before.size())
