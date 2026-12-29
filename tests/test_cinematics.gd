extends SceneTree

## Pruebas de cinematicas y tarjeta de nivel (se ejecutan en CI).
## Uso: godot --headless --path . --script res://tests/test_cinematics.gd
##
## 1. Empezar el 1-1 por primera vez muestra la intro y la marca como vista.
## 2. La intro escribe sus textos, empieza con el faro encendido y la tormenta
##    lo apaga.
## 3. Esc salta la intro y lleva al 1-1.
## 4. Al llegar al nivel se ve la tarjeta (MUNDO, nombre y vidas) con el juego
##    en pausa, y despues se cierra sola.
## 5. Con la intro ya vista, empezar el 1-1 va directo al nivel.
## 6. En el ultimo nivel, la pantalla de nivel completado ofrece "Ver final".
## 7. El final enciende el faro, pasa los creditos y vuelve al menu principal.

const INTRO: String = "res://scenes/cinematics/intro.tscn"
const ENDING: String = "res://scenes/cinematics/ending.tscn"
const LEVEL_1: String = "res://scenes/levels/level_01.tscn"
const MENU: String = "res://scenes/ui/main_menu.tscn"

var _progress: Node
var _router: Node
var _frames: int = 0
var _elapsed: float = 0.0
var _step: int = 0
var _failures: Array[String] = []
var _flags: Dictionary = {}


func _initialize() -> void:
	root.get_node("Settings").save_enabled = false
	root.get_node("Settings").set_language("es")
	_progress = root.get_node("Progress")
	_progress.save_enabled = false
	_progress.reset_progress()
	_router = root.get_node("SceneRouter")
	var menu: Node = load(MENU).instantiate()
	root.add_child(menu)
	current_scene = menu


func _process(delta: float) -> bool:
	_frames += 1
	_elapsed += delta
	match _step:
		0: _test_first_start_plays_intro()
		1: _test_intro_story()
		2: _test_skip_intro()
		3: _test_level_card()
		4: _test_intro_only_once()
		5: _test_last_level_offers_ending()
		6: _test_ending()
	if _elapsed > 120.0:
		_fail("las pruebas de cinematicas tardaron demasiado (paso %d)" % _step)
		_finish()
	return false


func _scene_path() -> String:
	return current_scene.scene_file_path if current_scene != null else ""


func _test_first_start_plays_intro() -> void:
	if _frames == 1:
		_router.start_level(LEVEL_1)
	elif not _router.busy and _frames > 5:
		if _scene_path() == INTRO and _progress.intro_seen:
			print("OK: empezar el 1-1 por primera vez muestra la intro y la marca como vista")
		else:
			_fail("primera partida: escena=%s, intro vista=%s" % [_scene_path(), _progress.intro_seen])
		_next_step()


func _test_intro_story() -> void:
	var intro: Node = current_scene
	if _frames == 1:
		_flags["lit_at_start"] = intro.is_beacon_lit()
	if intro.caption_text() != "":
		_flags["caption"] = true
	if _flags.get("lit_at_start", false) and not intro.is_beacon_lit():
		if _flags.get("caption", false):
			print("OK: la intro escribe sus textos y la tormenta apaga el faro")
		else:
			_fail("la intro no mostro textos antes de apagar el faro")
		_next_step()
	elif _frames > 1 and not _flags.get("lit_at_start", false):
		_fail("la intro no empieza con el faro encendido")
		_next_step()


func _test_skip_intro() -> void:
	if _frames == 1:
		var event: InputEventAction = InputEventAction.new()
		event.action = "ui_cancel"
		event.pressed = true
		Input.parse_input_event(event)
	elif _frames == 4:
		if not _router.busy:
			_fail("Esc no salto la intro")
	elif _frames > 4 and not _router.busy:
		if _scene_path() == LEVEL_1:
			print("OK: Esc salta la intro y lleva al 1-1")
		else:
			_fail("saltar intro: escena=%s" % _scene_path())
		_next_step()


func _test_level_card() -> void:
	var level: Node = current_scene
	var card: Node = level.get_node_or_null("LevelCard")
	if _frames == 1:
		if card != null and paused and card.get_node("%World").text == "MUNDO 1-1" \
				and card.get_node("%LevelName").text == "Pradera" and card.get_node("%Lives").text == "x 3":
			print("OK: la tarjeta del nivel muestra MUNDO 1-1, Pradera y las vidas con el juego en pausa")
		else:
			_fail("tarjeta: existe=%s, pausado=%s" % [card != null, paused])
	elif card == null and not paused:
		print("OK: la tarjeta se cierra sola y el juego sigue")
		_next_step()


func _test_intro_only_once() -> void:
	if _frames == 1:
		_router.start_level(LEVEL_1)
	elif _frames > 5 and not _router.busy:
		if _scene_path() == LEVEL_1:
			print("OK: con la intro ya vista, empezar el 1-1 va directo al nivel")
		else:
			_fail("segunda partida: escena=%s" % _scene_path())
		_next_step()


func _test_last_level_offers_ending() -> void:
	if _frames == 1:
		var screen: Node = load("res://scenes/ui/level_complete.tscn").instantiate()
		current_scene.add_child(screen)
		screen.show_results({"level_id": "1-3", "coins": 10, "flag_bonus": 500, "time_bonus": 900, "score": 3000, "record": false, "next_path": ""})
		var button: Button = screen.get_node("%NextButton")
		if button.text == "Ver final" and button.visible and button.has_focus():
			print("OK: al completar el ultimo nivel se ofrece Ver final")
			button.pressed.emit()
		else:
			_fail("ultimo nivel: boton=%s" % button.text)
	elif _frames > 5 and not _router.busy:
		if _scene_path() == ENDING:
			_flags["ending_start"] = _elapsed
			_next_step()
		else:
			_fail("Ver final no abrio el final: %s" % _scene_path())
			_finish()


func _test_ending() -> void:
	var path: String = _scene_path()
	if path == ENDING:
		var ending: Node = current_scene
		if ending.is_beacon_lit():
			_flags["ending_lit"] = true
		if ending.get_node_or_null("Credits") != null:
			_flags["credits"] = true
	elif path == MENU and not _router.busy:
		if _flags.get("ending_lit", false) and _flags.get("credits", false):
			print("OK: el final enciende el faro, pasa los creditos y vuelve al menu principal")
		else:
			_fail("final: faro=%s, creditos=%s" % [_flags.get("ending_lit", false), _flags.get("credits", false)])
		_finish()


func _next_step() -> void:
	_step += 1
	_frames = 0


func _fail(message: String) -> void:
	_failures.append(message)
	printerr("FALLO: " + message)


func _finish() -> void:
	if _failures.is_empty():
		print("Todas las pruebas de cinematicas pasaron.")
		quit(0)
	else:
		printerr("%d prueba(s) de cinematicas fallaron." % _failures.size())
		quit(1)
