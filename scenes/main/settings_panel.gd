class_name SettingsPanel
extends SidePanel
## The same choices over the menu's island, the room and the live match. The language is
## chosen only over the menu: a room or a match holds texts already written in it.
## SettingsPanel > Box > Rows > Title, Audio, Mix, Camera, Options, Error, BackButton.
## Each bus in Mix has a label, a slider named for the bus and its percentage.

const Look: GDScript = preload("res://scenes/main/graphics_preset.gd")

@export var can_change_language: bool = false

var _sliders: Dictionary[StringName, HSlider] = {}

@onready var _mix: GridContainer = %Mix
@onready var _language: OptionButton = %Language
@onready var _preset: OptionButton = %Preset
@onready var _sensitivity: HSlider = %Sensitivity
@onready var _shake: Button = %Shake
@onready var _captions: Button = %Captions
@onready var _size: OptionButton = %Size
@onready var _error: Label = %Error


func _ready() -> void:
	super()
	for bus: StringName in SettingsFile.BUSES:
		_add_volume(bus)
	# The sliders start hidden, before the grid has positions for spatial navigation.
	var steps: Array[Control] = []
	steps.assign(_sliders.values())
	for locale: String in SettingsFile.LANGUAGES:
		_language.add_item(SettingsFile.LANGUAGES[locale])
		_language.set_item_metadata(_language.item_count - 1, locale)
	_language.disabled = not can_change_language
	if can_change_language:
		steps.append(_language)
		_language.item_selected.connect(func(index: int) -> void:
			_keep("interface", "language", _language.get_item_metadata(index)))
	else:
		(%Tongue as Label).text = "Idioma (troque no menu)"
	steps.append_array([_preset, _sensitivity, _shake, _captions, _size, %BackButton])
	for i: int in steps.size():
		steps[i].focus_neighbor_top = steps[i].get_path_to(steps[i - 1])
		steps[i].focus_neighbor_bottom = steps[i].get_path_to(steps[(i + 1) % steps.size()])
	for key: String in Look.Preset:
		_preset.add_item(Look.NAMES.get(key, key.capitalize()), Look.Preset[key])
		_preset.set_item_metadata(_preset.item_count - 1, key)
	for pixels: int in SettingsFile.SIZES:
		_size.add_item(SettingsFile.SIZES[pixels], pixels)
	_preset.item_selected.connect(func(index: int) -> void:
		_keep("graphics", "preset", _preset.get_item_metadata(index)))
	_sensitivity.min_value = SettingsFile.MIN_SENSITIVITY
	_sensitivity.max_value = SettingsFile.MAX_SENSITIVITY
	_sensitivity.value_changed.connect(func(value: float) -> void:
		_keep("camera", "sensitivity", roundi(value)))
	_shake.toggled.connect(_toggle.bind("camera_shake"))
	_captions.toggled.connect(_toggle.bind("captions"))
	_size.item_selected.connect(func(index: int) -> void:
		_keep("accessibility", "caption_size", _size.get_item_id(index)))


func _add_volume(bus: StringName) -> void:
	var title: Label = Label.new()
	title.text = SettingsFile.BUSES[bus]
	title.add_theme_font_size_override(&"font_size", 24)
	_mix.add_child(title)
	var slider: HSlider = HSlider.new()
	slider.name = bus
	slider.step = 5.0
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.custom_minimum_size.y = 38.0
	_mix.add_child(slider)
	_sliders[bus] = slider
	var amount: Label = Label.new()
	amount.name = "Percent" + bus
	amount.custom_minimum_size.x = 84.0
	amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	amount.add_theme_font_size_override(&"font_size", 24)
	_mix.add_child(amount)
	slider.value_changed.connect(func(value: float) -> void:
		_keep("audio", bus, roundi(value)))


func _on_opened() -> void:
	_error.hide()
	_read_back()
	_sliders[&"Master"].grab_focus()
	var box: Control = $Box
	create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).tween_property(
			box, ^"modulate:a", 1.0, 0.16).from(0.0)


func _read_back() -> void:
	var file: ConfigFile = SettingsFile.read()
	for bus: StringName in _sliders:
		_sliders[bus].set_value_no_signal(SettingsFile.volume(file, bus))
	_language.select(SettingsFile.LANGUAGES.keys().find(SettingsFile.language(file)))
	_preset.select(_preset.get_item_index(Look.Preset[Look.saved_key(file)]))
	_sensitivity.set_value_no_signal(SettingsFile.sensitivity(file))
	_shake.set_pressed_no_signal(SettingsFile.shake(file))
	_captions.set_pressed_no_signal(SettingsFile.captions(file))
	_size.select(_size.get_item_index(SettingsFile.caption_size(file)))
	_refresh()


func _toggle(enabled: bool, key: String) -> void:
	_keep("accessibility", key, enabled)


func _keep(section: String, key: String, value: Variant) -> void:
	_error.visible = SettingsFile.live.keep(section, key, value) != OK
	if _error.visible:
		_read_back()
	else:
		_refresh()


func _refresh() -> void:
	for bus: StringName in _sliders:
		(_mix.get_node("Percent" + bus) as Label).text = "%d%%" % _sliders[bus].value
	(%Percent as Label).text = "%d%%" % _sensitivity.value
	_shake.text = "Ligado" if _shake.button_pressed else "Desligado"
	_captions.text = "Ligadas" if _captions.button_pressed else "Desligadas"
	_size.add_theme_font_size_override(&"font_size", _size.get_selected_id())
