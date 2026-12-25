class_name ConfirmPoint
extends Interactable
## Something that cannot be taken back: the first press only changes the words, and the
## second one, soon after, means it.

signal confirmed

const SURE_S: float = 5.0

var _first_words: String = ""
## Empty while there is nothing to confirm.
var _sure_words: String = ""
var _sure_s: float = 0.0


func _ready() -> void:
	super()
	used.connect(_on_used.unbind(1))


func _process(delta: float) -> void:
	_sure_s = maxf(_sure_s - delta, 0.0)
	words = _first_words if _sure_s == 0.0 else _sure_words


func offer(first_words: String, sure_words: String) -> void:
	_first_words = first_words
	_sure_words = sure_words
	if sure_words.is_empty():
		_sure_s = 0.0


## For what can be taken back: the first press already means it.
func offer_at_once(words_now: String) -> void:
	offer(words_now, words_now)


func _on_used() -> void:
	if _sure_words.is_empty():
		return
	if _sure_s == 0.0 and _sure_words != _first_words:
		_sure_s = SURE_S
		return
	_sure_s = 0.0
	confirmed.emit()
