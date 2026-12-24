class_name VoiceList
extends VBoxContainer
## One VoiceTag for each other player in the arena, in the order of their names.

const TAG_SCENE: PackedScene = preload("res://scenes/voice/voice_tag.tscn")

@export var adjustable: bool = false


func add(voice: WizardVoice) -> void:
	var tag: VoiceTag = TAG_SCENE.instantiate() as VoiceTag
	tag.voice = voice
	tag.adjustable = adjustable
	var before: Array[Node] = get_children().filter(func(other: Node) -> bool:
		return (other as VoiceTag).voice.wizard.title() < voice.wizard.title())
	add_child(tag)
	move_child(tag, before.size())
