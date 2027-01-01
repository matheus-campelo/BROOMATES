class_name SaleCounter
extends Node3D
## The Guild's counter (GDD 3.3 and 6.4). At window 2 the scale weighs what the group
## brought home, and a second press closes the sale. At window 1 they choose the page to
## keep, with what it costs before anybody confirms, and before the trip which of the kept
## ones go along. It only shows and asks: NightSale says what is on it.
##
## Tree: Office > SaleCounter (Node3D, sale_counter.tscn)
##       |- PageScreen, SaleScreen (CrtScreen)
##       |- Scale (Node3D) > Stand; Beam (Node3D) > Bar, LoadPan and QuotaPan (Node3D) > Pan;
##       |  on the LoadPan, Book and Scrap, and on the QuotaPan, Weight
##       |- Stamper (Node3D) > Model
##       '- PagePoint (Interactable), SalePoint (ConfirmPoint)

const NO_PAGE: int = -1
const PAGE_TITLE: String = "GUICHÊ 1 · PÁGINA"
const SALE_TITLE: String = "GUICHÊ 2 · VENDA"
const LATER: String = "A Guilda compra quando vocês voltam da ilha"
const MAX_TILT: float = deg_to_rad(16.0)
## How much of the way to its place the beam goes in a second.
const SWING: float = 4.0
const RAISE_M: float = 0.5
const COUNT_S: float = 0.9
## How long the screen keeps what the sale did.
const SOLD_S: float = 5.0

var _tilt: float = 0.0
var _sold_s: float = 0.0

@onready var page_point: Interactable = $PagePoint
@onready var sale_point: ConfirmPoint = $SalePoint
@onready var _economy: EconomyManagerNode = get_node(^"/root/EconomyManager")
@onready var _game: GameManagerNode = get_node(^"/root/GameManager")
@onready var _audio: AudioManagerNode = get_node(^"/root/AudioManager")
@onready var _page_screen: CrtScreen = $PageScreen
@onready var _sale_screen: CrtScreen = $SaleScreen
@onready var _beam: Node3D = $Scale/Beam
@onready var _load_pan: Node3D = $Scale/Beam/LoadPan
@onready var _quota_pan: Node3D = $Scale/Beam/QuotaPan
@onready var _book_on_pan: Node3D = $Scale/Beam/LoadPan/Book
@onready var _scrap_on_pan: Node3D = $Scale/Beam/LoadPan/Scrap
@onready var _stamper: Node3D = $Stamper


func _ready() -> void:
	MeshMerge.merge(self, [_beam, _stamper])
	MeshMerge.merge(_stamper)
	MeshMerge.merge(_load_pan, [_book_on_pan, _scrap_on_pan])
	MeshMerge.merge(_quota_pan)


func _process(delta: float) -> void:
	_sold_s = maxf(_sold_s - delta, 0.0)
	_beam.rotation.z = lerpf(_beam.rotation.z, _tilt, 1.0 - exp(-SWING * delta))
	_load_pan.rotation.z = -_beam.rotation.z
	_quota_pan.rotation.z = -_beam.rotation.z


## Between two sales: how far the quota is.
func show_shut() -> void:
	if _sold_s > 0.0:
		return
	page_point.comes_first = false
	sale_point.offer(LATER, "")
	sale_point.comes_first = false
	_weigh(0, false, false)
	_sale_screen.mark("")
	_page_screen.mark("")
	_sale_screen.write("GUICHÊ 2 · COTA", Coins.text(_economy.quota), "Moedas\nNoite",
			tr("%s\n%d de %d") % [Coins.text(_economy.balance), _game.night,
			GameManagerNode.NIGHTS_PER_CYCLE], tr("Ciclo %d") % _game.cycle)
	_write_kept_pages()


## book is what the group brought home, empty if it did not; torn is the position in it
## of the page to keep, or NO_PAGE. is_full says that the group's page of that spell
## holds no more charges.
func show_open(book: Array[SpellData], torn: int, is_full: bool, scrap: int) -> void:
	var book_worth: int = _economy.sale_value(book, torn)
	var total: int = book_worth + scrap
	var missing: int = _economy.quota + _economy.inspection_fee() - _economy.balance - total
	_sold_s = 0.0
	_sale_screen.mark("")
	_page_screen.mark("")
	page_point.comes_first = not book.is_empty()
	page_point.words = (tr("[{grab_interact}] Escolher a página que fica com vocês") if not book.is_empty()
			else tr("Sem Grimório com páginas, não há o que arrancar"))
	sale_point.comes_first = true
	sale_point.offer(tr("[{grab_interact}] Fechar a venda e a noite · %s moedas") % Coins.text(total),
			tr("[{grab_interact}] de novo carimba: %s moedas, sem volta") % Coins.text(total))
	_weigh(float(total) / maxi(missing + total, 1), not book.is_empty(), scrap > 0)
	_sale_screen.write(SALE_TITLE, Coins.text(total), tr("Grimório%s\nSucata") % _synergy(book, torn),
			"%s\n%s" % [Coins.text(book_worth), Coins.text(scrap)],
			tr("Faltam %s para a cota") % Coins.text(missing) if missing > 0 else "Cota coberta")
	_write_page(book, torn, is_full)


## The coins are counted and the stamp comes down.
func show_sold(total: int, words: String, keeps_page: bool) -> void:
	_sold_s = SOLD_S
	_weigh(0, false, false)
	page_point.comes_first = false
	sale_point.comes_first = false
	sale_point.offer("", "")
	var tween: Tween = create_tween()
	tween.tween_method(_count.bind(total), 0.0, 1.0, COUNT_S)
	tween.tween_property(_stamper, ^"position:y", _stamper.position.y + RAISE_M, 0.22).set_trans(
			Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(_stamper, ^"position:y", _stamper.position.y, 0.1).set_trans(
			Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(_slam.bind(words, keeps_page))


func _count(part: float, total: int) -> void:
	_sale_screen.write(SALE_TITLE, Coins.text(roundi(total * part)), "", "",
			tr("agora vocês têm %s") % Coins.text(_economy.balance))


func _slam(words: String, keeps_page: bool) -> void:
	_sale_screen.mark(words)
	if keeps_page:
		_page_screen.mark("GUARDADA")
	_audio.play_at(&"stamp", _stamper.global_position)


func _write_page(book: Array[SpellData], torn: int, is_full: bool) -> void:
	var whole: int = _economy.sale_value(book)
	if book.is_empty():
		_page_screen.write(PAGE_TITLE, "SEM LIVRO", "", "", "o Grimório não voltou")
	elif torn == NO_PAGE:
		_page_screen.write(PAGE_TITLE, "NENHUMA", "Livro inteiro", Coins.text(whole),
				"uma pode ficar com vocês")
	else:
		var spell: SpellData = book[torn]
		var copy: int = book.slice(0, torn + 1).count(spell)
		_page_screen.write(PAGE_TITLE, spell.display_name,
				tr("Custa%s\nLivro sem ela") % (tr(" (%dª cópia)") % copy if book.count(spell) > 1 else ""),
				"%s\n%s" % [Coins.text(whole - _economy.sale_value(book, torn)),
				Coins.text(_economy.sale_value(book, torn))],
				"já tem 2 cargas: não soma" if is_full else "+1 carga em toda noite")


## Until the broom leaves, a group that has more pages than fit changes which ones go.
func _write_kept_pages() -> void:
	var owned: int = _economy.pages.size()
	var taken: Array[StringName] = _economy.equipped
	var can_swap: bool = owned > taken.size() and _game.phase == GameManagerNode.PREPARATION
	page_point.words = tr("[{grab_interact}] Trocar as páginas desta noite") if can_swap else LATER
	if owned == 0:
		_page_screen.write(PAGE_TITLE, "FECHADO", "", "", "abre na volta da ilha")
		return
	_page_screen.write("GUICHÊ 1 · PÁGINAS DA NOITE", tr("%d DE %d") % [taken.size(), owned],
			"\n".join(taken.map(_name_of)), "\n".join(taken.map(func(spell_id: StringName) -> String:
				return "+%d" % _economy.pages[spell_id])), "cargas em toda noite")


func _name_of(spell_id: StringName) -> String:
	for spell: SpellData in SpellSync.SPELLS:
		if spell.id == spell_id:
			return tr(spell.display_name)
	return ""


func _synergy(book: Array[SpellData], torn: int) -> String:
	var sold: Array[SpellData] = book.duplicate()
	if torn != NO_PAGE:
		sold.remove_at(torn)
	var synergy: float = _economy.synergy_of(sold)
	return " " + Coins.times(synergy) if synergy > 1.0 else ""


## part is how much of what is missing the load pays: at the whole of it the pans are
## level.
func _weigh(part: float, has_book: bool, has_scrap: bool) -> void:
	_tilt = lerpf(MAX_TILT, -MAX_TILT, clampf(part * 0.5, 0.0, 1.0))
	_book_on_pan.visible = has_book
	_scrap_on_pan.visible = has_scrap
