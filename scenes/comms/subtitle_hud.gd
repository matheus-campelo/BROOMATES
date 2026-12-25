class_name SubtitleHud
extends Control
## Bottom-center caption strip for critical SFX, proximity voice and pings (M2.13).
## Never intercepts mouse/focus input; respects AccessibilitySettings.subtitles_enabled.
##
## Tree: SubtitleHud (Control, fills FittedLayer viewport, mouse_filter=IGNORE)
##       '- Stack (VBoxContainer, bottom-center, mouse_filter=IGNORE)

const MAX_LINES: int = 3
const FADE_AFTER_S: float = 3.0
const FADE_WINDOW_S: float = 0.6
const BOTTOM_MARGIN_PX: float = 28.0
const STACK_WIDTH_PX: float = 640.0

const SFX_CAPTIONS: Dictionary[StringName, String] = {
	&"tumble": "Tombo!",
	&"arcane_horn": "Buzina Arcana",
	&"fragile_impact": "Item rachou!",
	&"hat_detach": "Chapéu voou!",
	&"beard_detach": "Barba voou!",
	&"spell_copy": "Transcrição de magia",
	&"chute_open": "Chapéu-paraquedas abriu",
	&"ping_call": "Chamado de aliado",
	&"pant": "Ofegando",
	&"spring": "Mola ativada!",
	&"bell": "Campainha!",
	# Hooks reserved for M3 enemies:
	&"inspector_spot": "Fiscal te viu!",
	&"inspector_step": "Passos do Fiscal",
	&"mannequin_move": "Manequim se moveu!",
}

var _enabled: bool = true
var _entries: Array[Dictionary] = []
var _audio: AudioManagerNode = null
var _voice: ProximityVoice = null
var _talking_state: Dictionary[int, bool] = {}
var _suppressed_sfx: Dictionary[StringName, int] = {}

@onready var _stack: VBoxContainer = $Stack


func _ready() -> void:
	theme = HudTheme.build()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_enabled = AccessibilitySettings.is_subtitles_enabled()
	_stack.visible = _enabled
	_layout_stack()
	resized.connect(_layout_stack)
	_audio = get_node_or_null(^"/root/AudioManager") as AudioManagerNode
	if _audio != null:
		_audio.sfx_played.connect(_on_sfx_played)
	_voice = get_node_or_null(^"/root/Voice") as ProximityVoice
	if _voice != null:
		_voice.voice_added.connect(_on_voice_added)


func _exit_tree() -> void:
	if _audio != null and is_instance_valid(_audio) and _audio.sfx_played.is_connected(_on_sfx_played):
		_audio.sfx_played.disconnect(_on_sfx_played)
	if _voice != null and is_instance_valid(_voice) and _voice.voice_added.is_connected(_on_voice_added):
		_voice.voice_added.disconnect(_on_voice_added)


func _layout_stack() -> void:
	if _stack == null:
		return
	var width: float = minf(STACK_WIDTH_PX, maxf(240.0, size.x - 64.0))
	_stack.size = Vector2(width, 130.0)
	_stack.position = Vector2((size.x - width) * 0.5, size.y - _stack.size.y - BOTTOM_MARGIN_PX)


func is_subtitles_enabled() -> bool:
	return _enabled


func reload_settings() -> void:
	set_subtitles_enabled(AccessibilitySettings.is_subtitles_enabled())


func set_subtitles_enabled(enabled: bool) -> void:
	_enabled = enabled
	if _stack != null:
		_stack.visible = enabled
	if not enabled:
		clear_all()


func clear_all() -> void:
	for entry: Dictionary in _entries:
		var node: Control = entry["node"] as Control
		if node != null and is_instance_valid(node):
			node.queue_free()
	_entries.clear()


func get_active_texts() -> Array[String]:
	var texts: Array[String] = []
	for entry: Dictionary in _entries:
		texts.append(str(entry["text"]))
	return texts


func add_ping_caption(slot: int, kind: int) -> void:
	var key: StringName = StringName("ping_%d_%d" % [slot, kind])
	add_caption(key, "[%s]: %s" % [WorldPing.speaker_label(slot), WorldPing.label_for(kind)])


func add_caption(key: StringName, text: String) -> void:
	if not _enabled or _stack == null:
		return
	for entry: Dictionary in _entries:
		if entry["key"] == key and float(entry["age"]) < 0.8:
			entry["age"] = 0.0
			entry["text"] = text
			(entry["label"] as Label).text = text
			(entry["node"] as Control).modulate.a = 1.0
			return
	while _entries.size() >= MAX_LINES:
		var oldest: Dictionary = _entries.pop_front()
		var old_node: Control = oldest["node"] as Control
		if old_node != null and is_instance_valid(old_node):
			old_node.queue_free()
	var panel: PanelContainer = PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override(&"panel", HudTheme.label_panel_style())
	var label: Label = Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.text = text
	panel.add_child(label)
	_stack.add_child(panel)
	_entries.append({"key": key, "text": text, "age": 0.0, "node": panel, "label": label})


func _process(delta: float) -> void:
	_poll_voices()
	if _entries.is_empty():
		return
	var keep: Array[Dictionary] = []
	for entry: Dictionary in _entries:
		var age: float = float(entry["age"]) + delta
		var node: Control = entry["node"] as Control
		if age >= FADE_AFTER_S:
			if node != null and is_instance_valid(node):
				node.queue_free()
			continue
		entry["age"] = age
		if age > FADE_AFTER_S - FADE_WINDOW_S:
			node.modulate.a = clampf((FADE_AFTER_S - age) / FADE_WINDOW_S, 0.0, 1.0)
		keep.append(entry)
	_entries = keep


## Suppresses the next matching sfx_played caption so callers like PingSync
## avoid double-captioning or mislabeling a salute horn as a tactical horn.
func suppress_next_sfx(sfx_id: StringName) -> void:
	_suppressed_sfx[sfx_id] = int(_suppressed_sfx.get(sfx_id, 0)) + 1


func _on_sfx_played(sfx_id: StringName) -> void:
	var count: int = int(_suppressed_sfx.get(sfx_id, 0))
	if count > 0:
		if count == 1:
			_suppressed_sfx.erase(sfx_id)
		else:
			_suppressed_sfx[sfx_id] = count - 1
		return
	if SFX_CAPTIONS.has(sfx_id):
		add_caption(sfx_id, SFX_CAPTIONS[sfx_id])


func _on_voice_added(_voice_node: WizardVoice) -> void:
	_poll_voices()


func _poll_voices() -> void:
	if _voice == null or not _enabled:
		return
	for peer_id: int in _voice.voices:
		var voice_node: WizardVoice = _voice.voices[peer_id]
		if voice_node == null or not is_instance_valid(voice_node):
			continue
		var talking: bool = voice_node.is_talking()
		var was_talking: bool = bool(_talking_state.get(peer_id, false))
		_talking_state[peer_id] = talking
		if talking and not was_talking:
			add_caption(StringName("voice_%d" % voice_node.slot),
					"[%s falando]" % WorldPing.speaker_label(voice_node.slot))
