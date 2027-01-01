extends NightCheck # seconds: 54 # green: ^RADIO SUMMARY: [1-9][0-9]* passed, 0 failed
## A night with Rádio Fenda FM on: its boards at home, what it announces on the way, halfway
## through the raid and in the last minute before the storm (also docs/PROGRESS.md M4.7a, issue 84),
## in captions too, and Barnabé's notes on the walls.
## Intent: docs/GDD.md 1.2.1, "anúncios burocráticos curtos (com legendas) que sinalizam
## relógio e modificadores" and "dicas curtas escritas à mão na Câmara Fria, nos caixas e na
## Balança Arcana", and docs/CONTRACTS.md 7.16.
## Run: godot --headless --path . --script res://tests/radio_check.gd

const RISKY: Array[StringName] = [&"fragile_loot", &"blackout"]
const NOTES: int = 10
## For announcements one after another. They go by the time of the game, which on a slow computer
## falls behind the clock that _until goes by.
const IN_TURN_S: float = 60.0
## Longer than from one announcement to the next.
const NO_MORE_S: float = 7.0

## What was announced to the whole place.
var _heard: Array[String] = []
var _radio: RadioFenda


func _run() -> void:
	await _open_island()
	_radio = current_scene.get_node(^"RadioFenda") as RadioFenda
	(root.get_node(^"AudioManager") as AudioManagerNode).caption_heard.connect(
			func(caption: String, at: Vector3) -> void:
				if not at.is_finite():
					_heard.append(caption))
	await _at_home_the_boards_have_news()
	await _it_announces_the_route()
	await _it_announces_half_of_the_raid()
	await _it_announces_the_closing()
	await _the_closing_goes_first_and_takes_nothing_away()
	await _it_counts_the_last_seconds()
	await _all_its_words_fit_on_the_board()
	_the_notes_can_be_read()
	await _close_island("RADIO")


func _at_home_the_boards_have_news() -> void:
	var boards: Array[Node] = get_nodes_in_group(RadioFenda.RADIOS)
	_equal([boards.size(), boards.map(func(radio: Node) -> int: return radio.find_children(
			"*", "AudioStreamPlayer3D", true, false).filter(func(player: AudioStreamPlayer3D) -> bool:
				return player.playing).size())], [2, [1, 1]], "there is music from the radio at home and on the island")
	var first: String = _news()
	_game.start_night(1, 2)
	_equal([first.is_empty(), _news() == first], [false, false], "each night at home has other news")
	_game.visit(RouteChoice.today())
	_choice()._tell(0, RouteChoice.DAILY)
	_equal("Expedição Diária" in _news(), true, "and with the Daily Expedition picked, the news is about it")
	_game.visit(0)
	await _frames(2)
	_equal(_heard, [], "nothing of that is announced")


func _it_announces_the_route() -> void:
	NightRoutes.pick(_choice(), 1, RISKY)
	_game.depart()
	var words: Array = _words_of_the_route()
	await _until(func() -> bool: return _heard.size() == 1)
	_equal([_heard, _on_screen()], [[words[0]], {words[0]: false}],
			"off they go, and the first modifier is announced, in a caption that points nowhere")
	_equal(_news(), "\n".join(words), "the boards have both")
	await _until(func() -> bool: return _heard.size() == 2, IN_TURN_S)
	_equal([_heard, _on_screen().keys()], [words, [words[1]]], "then the second, once the first is gone")
	await create_timer(NO_MORE_S).timeout
	_equal(_heard, words, "each only once")


## The raid is of 8 minutes (GDD 2.2). Until the closing the boards stay with it.
func _it_announces_half_of_the_raid() -> void:
	var route: String = _news()
	_heard.clear()
	_game.share_storm(241)
	await _frames(2)
	_equal([_heard, _news()], [[], route], "with more than half of the raid to go it says nothing")
	for seconds: int in [240, 240, 239]:
		_game.share_storm(seconds)
	await _frames(2)
	_equal([_heard, _on_screen().get(RadioFenda.HALFWAY)], [[RadioFenda.HALFWAY], false],
			"4 minutes before the storm it says so once, in a caption too")
	_game.share_storm(61)
	_equal(_news(), RadioFenda.HALFWAY, "and the boards keep it until the last minute")


func _it_announces_the_closing() -> void:
	_heard.clear()
	_game.call_storm(62.0)
	await create_timer(0.5).timeout
	_equal(_heard, [], "with more than a minute to go it says nothing")
	await _until(func() -> bool: return not _heard.is_empty())
	_equal([_heard, "60 segundos" in _news()], [[_news()], true], "a minute before the storm it announces the closing")


## For whoever enters around the last minute, when the route is news too and the host tells it
## before or after the clock. Until then a guest knows of no day, and so of no route.
func _the_closing_goes_first_and_takes_nothing_away() -> void:
	var words: Array = _words_of_the_route()
	var first: Array = [RadioFenda.CLOSING] + words
	await _enters(62.0, func(clock: Callable, route: Callable) -> void: route.call(); clock.call())
	_equal(_heard, [words[0], RadioFenda.CLOSING, words[1]], "the closing cuts in, and the second modifier comes after it")
	await _enters(60.0, func(clock: Callable, route: Callable) -> void: route.call(); clock.call())
	_equal(_heard, first, "the route and the closing at once: the closing first, and all of them")
	await _enters(60.0, func(clock: Callable, route: Callable) -> void: clock.call(); route.call())
	_equal(_heard, first, "the same when the clock is told before the route")


func _enters(seconds_left: float, tell: Callable) -> void:
	_game.start_night(1, 1)
	_choice().set(&"_day", 0)
	_heard.clear()
	_game.depart()
	# The clock twice: once for everybody and once for who enters.
	tell.call(func() -> void: _game.call_storm(seconds_left); _game.tell_storm(1),
			NightRoutes.pick.bind(_choice(), 1, RISKY))
	await _until(func() -> bool: return _heard.size() == 3, IN_TURN_S)


## The clock of the host, second by second: the marks of the last minute and one between.
## A new night first, or the clock of the one before would still be ticking.
func _it_counts_the_last_seconds() -> void:
	_game.start_night(1, 1)
	_heard.clear()
	for seconds: int in [30, 30, 29]:
		_game.share_storm(seconds)
	await _frames(2)
	_equal([_heard.size(), "30 segundos" in _news()], [1, true], "30 seconds from the storm, once")
	_game.share_storm(10)
	await _frames(2)
	_equal([_heard.size(), "10 segundos" in _news()], [2, true], "then at 10")
	_game.share_storm(0)
	await _frames(2)
	_equal([_heard.size(), "Loja fechada" in _news(), _heard[-1] == _news()], [3, true, true],
			"and when it arrives")


func _words_of_the_route() -> Array:
	return RISKY.map(func(id: StringName) -> String:
		return (load("res://data/modifiers/%s.tres" % id) as RouteModifierData).announcement)


## The two longest of a route are together on it.
func _all_its_words_fit_on_the_board() -> void:
	var all: Array = RadioFenda.AT_HOME + [RadioFenda.DAILY, RadioFenda.HALFWAY] + RadioFenda.COUNTDOWN.values()
	for one: RouteModifierData in RouteChoice.MODIFIERS:
		for other: RouteModifierData in RouteChoice.MODIFIERS:
			all.append(one.announcement + "\n" + other.announcement)
	for radio: Node in get_nodes_in_group(RadioFenda.RADIOS):
		var board: SignBoard = radio.get_node(^"News") as SignBoard
		var off: Array[String] = []
		for words: String in all:
			_radio._show(words)
			await process_frame
			if board.body != words or words.is_empty() or not SignBoardTests.holds_its_words(board):
				off.append(words)
		_equal(off, [], "everything it says fits on the board of %s" % radio.get_parent().name)


func _the_notes_can_be_read() -> void:
	var notes: Array[Node] = current_scene.find_children("*", "PostIt", true, false)
	_equal(notes.size(), NOTES, "Barnabé left his notes")
	for note: PostIt in notes:
		_equal([note.words.is_empty(), SignBoardTests.holds_its_words(note)], [false, true],
				"the one in %s fits on its paper" % note.get_parent().name)


## The same on both boards.
func _news() -> String:
	var said: Array = get_nodes_in_group(RadioFenda.RADIOS).map(func(radio: Node) -> String:
		return (radio.get_node(^"News") as SignBoard).body)
	return said[0] if said[0] == said[1] else "different: %s" % [said]


## The captions in the corner, each with whether it shows the way.
func _on_screen() -> Dictionary[String, bool]:
	var lines: Dictionary[String, bool] = {}
	for line: CaptionTag in current_scene.find_children("*", "CaptionList", true, false)[0].get_children():
		lines[line.get_caption()] = (line.get_node(^"Row/Way") as CanvasItem).visible
	return lines


func _choice() -> RouteChoice:
	return current_scene.get_node(^"RouteChoice") as RouteChoice
