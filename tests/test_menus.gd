extends SceneTree

## Pruebas automatizadas del menu principal, opciones, pausa y transiciones.
## Uso: godot --headless --path . --script res://tests/test_menus.gd
##
## 1. El menu principal arranca con "Jugar" enfocado y el protagonista corre de
##    un borde al otro de la pantalla, da media vuelta y salta.
## 2. Opciones cambia el estilo en vivo, el volumen y la pantalla completa, y
##    los ajustes se guardan y se vuelven a leer del archivo.
## 3. "Jugar" lleva al selector de niveles y elegir el 1-1 abre el nivel con
##    un fundido y la partida reiniciada.
## 4. Esc pausa el nivel (el jugador no se mueve) y "Continuar" lo reanuda.
## 5. "Menu principal" desde la pausa vuelve al menu y quita la pausa.

const MENU_PATH: String = "res://scenes/ui/main_menu.tscn"
const LEVEL_PATH: String = "res://scenes/levels/level_01.tscn"
const SELECT_PATH: String = "res://scenes/ui/level_select.tscn"
const TEST_SETTINGS: String = "user://test_settings.cfg"

var _settings: Node
var _skins: Node
var _router: Node
var _game_state: Node
var _menu: Node
var _frames: int = 0
var _step: int = 0
var _failures: Array[String] = []
var _paused_x: float = 0.0
var _hero_start_x: float = 0.0
var _hero_min_x: float = INF
var _hero_max_x: float = -INF
var _hero_turned: bool = false
var _hero_jumped: bool = false
var _elapsed: float = 0.0
var _card_pressed_at: int = -1
var _card_wait: bool = true
var _hero_checked: bool = false


func _initialize() -> void:
	_settings = root.get_node("Settings")
	_settings.set_language("es")
	_skins = root.get_node("SkinManager")
	_router = root.get_node("SceneRouter")
	_game_state = root.get_node("GameState")
	root.get_node("Progress").unlocked = 1
	root.get_node("Progress").best = {}
	# La intro tiene su propia prueba (test_cinematics.gd).
	root.get_node("Progress").intro_seen = true
	_settings.path = TEST_SETTINGS
	_settings.save_enabled = true
	_settings.set_skin(_skins.DEFAULT_SKIN)
	_menu = load(MENU_PATH).instantiate()
	root.add_child(_menu)
	current_scene = _menu


func _process(delta: float) -> bool:
	_frames += 1
	_elapsed += delta
	match _step:
		0: _test_main_menu()
		1: _test_options()
		2: _test_play()
		3: _test_pause()
		4: _test_back_to_menu()
	return false


func _test_main_menu() -> void:
	var hero_node: AnimatedSprite2D = _menu.get_node("Hero")
	if _frames == 1:
		_hero_start_x = hero_node.position.x
	_hero_min_x = minf(_hero_min_x, hero_node.position.x)
	_hero_max_x = maxf(_hero_max_x, hero_node.position.x)
	_hero_turned = _hero_turned or hero_node.flip_h
	_hero_jumped = _hero_jumped or hero_node.animation == "jump"
	if _elapsed >= 16.0 and not _hero_checked:
		# 16 segundos: tiene que haber cruzado la pantalla, girado y saltado.
		_hero_checked = true
		var crossed: bool = _hero_max_x >= 600.0 and _hero_min_x <= 40.0
		if crossed and _hero_turned and _hero_jumped:
			print("OK: en el menu el protagonista corre de un borde al otro, gira y salta")
		else:
			_fail("protagonista del menu: min=%.0f max=%.0f giro=%s salto=%s" % [_hero_min_x, _hero_max_x, _hero_turned, _hero_jumped])
		_next_step()
	if _frames == 5:
		var play: Button = _menu.get_node("%PlayButton")
		var hero: AnimatedSprite2D = _menu.get_node("Hero")
		var cells: int = _menu.get_node("Background/Ground/Tiles").get_used_cells().size()
		if play.has_focus() and hero.is_playing() and hero.animation == "run" and cells > 0 and not _menu.get_node("UI/OptionsMenu").visible:
			print("OK: el menu principal arranca con Jugar enfocado, suelo y protagonista corriendo")
		else:
			_fail("menu principal: foco=%s, anim=%s, celdas=%d" % [play.has_focus(), hero.animation, cells])


func _test_options() -> void:
	var options: Control = _menu.get_node("UI/OptionsMenu")
	if _frames == 1:
		_menu.get_node("%OptionsButton").pressed.emit()
	elif _frames == 3:
		var skin_button: Button = options.get_node("%SkinButton")
		var hero: AnimatedSprite2D = _menu.get_node("Hero")
		var frames_before: SpriteFrames = hero.sprite_frames
		skin_button.pressed.emit()
		var skin_ok: bool = _skins.current == "kenney" and hero.sprite_frames != frames_before and skin_button.text.contains("Kenney")
		options.get_node("%VolumeSlider").value = 40.0
		var db: float = AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Master"))
		var volume_ok: bool = is_equal_approx(_settings.volume, 0.4) and absf(db - linear_to_db(0.4)) < 0.01
		options.get_node("%FullscreenCheck").button_pressed = true
		var fullscreen_ok: bool = _settings.fullscreen
		# Releer el archivo guardado.
		var cfg: ConfigFile = ConfigFile.new()
		var saved: bool = cfg.load(TEST_SETTINGS) == OK and cfg.get_value("video", "skin") == "kenney" and is_equal_approx(float(cfg.get_value("audio", "volume")), 0.4) and bool(cfg.get_value("video", "fullscreen"))
		if options.visible and skin_ok and volume_ok and fullscreen_ok and saved:
			print("OK: opciones cambian el estilo en vivo, el volumen y la pantalla completa, y se guardan")
		else:
			_fail("opciones: visible=%s estilo=%s volumen=%s completa=%s guardado=%s" % [options.visible, skin_ok, volume_ok, fullscreen_ok, saved])
		# Dejar los ajustes como estaban.
		_settings.set_fullscreen(false)
		_settings.set_volume(_settings.DEFAULT_VOLUME)
		_settings.set_skin(_skins.DEFAULT_SKIN)
		options.get_node("%BackButton").pressed.emit()
	elif _frames == 5:
		if not options.visible and _menu.get_node("UI/Buttons").visible and _menu.get_node("%OptionsButton").has_focus():
			print("OK: Volver cierra las opciones y regresa el foco a Opciones")
		else:
			_fail("volver de opciones: opciones visibles=%s" % options.visible)
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SETTINGS))
		_settings.save_enabled = false
		_next_step()


func _test_play() -> void:
	if _frames == 1:
		_game_state.lives = 1
		_game_state.add_coin(5)
		_menu.get_node("%PlayButton").pressed.emit()
	elif _frames == 10:
		if not _router.busy:
			_fail("Jugar no inicio la transicion")
	elif _frames >= 40 and _card_pressed_at == -1 and not _router.busy:
		_card_pressed_at = _frames
		var select: Node = current_scene
		var in_select: bool = select != null and select.scene_file_path == SELECT_PATH
		var card: Button = select.find_child("Card1", true, false) if in_select else null
		if in_select and card != null and card.has_focus():
			print("OK: Jugar abre el selector de niveles con el 1-1 enfocado")
			card.pressed.emit()
		else:
			_fail("selector: abierto=%s, tarjeta enfocada=%s" % [in_select, card != null and card.has_focus()])
	elif _card_pressed_at != -1 and _frames == _card_pressed_at + 90:
		var scene: Node = current_scene
		var in_level: bool = scene != null and scene.scene_file_path == LEVEL_PATH
		if in_level and not _router.busy and _game_state.lives == 3 and _game_state.coins == 0:
			print("OK: elegir el 1-1 abre el nivel con un fundido y la partida reiniciada")
		else:
			_fail("jugar: en nivel=%s, transicion=%s, vidas=%d" % [in_level, _router.busy, _game_state.lives])
		_next_step()


func _test_pause() -> void:
	var level: Node = current_scene
	var pause_menu: CanvasLayer = level.get_node("PauseMenu")
	var player: CharacterBody2D = level.get_node("Player")
	# Primero se espera a que termine la tarjeta de presentacion del nivel.
	if _card_wait:
		if level.get_node_or_null("LevelCard") == null and not paused:
			_card_wait = false
			_frames = 0
		return
	if _frames == 1:
		var event: InputEventAction = InputEventAction.new()
		event.action = "pause"
		event.pressed = true
		Input.parse_input_event(event)
	elif _frames == 5:
		_paused_x = player.global_position.x
		Input.action_press("move_right")
	elif _frames == 40:
		Input.action_release("move_right")
		var still: bool = absf(player.global_position.x - _paused_x) < 0.5
		if paused and pause_menu.is_open() and pause_menu.get_node("%ResumeButton").has_focus() and still:
			print("OK: Esc pausa el nivel, enfoca Continuar y el jugador no se mueve")
		else:
			_fail("pausa: pausado=%s, menu=%s, quieto=%s" % [paused, pause_menu.is_open(), still])
		pause_menu.get_node("%ResumeButton").pressed.emit()
	elif _frames == 42:
		if not paused and not pause_menu.is_open():
			print("OK: Continuar reanuda el juego")
		else:
			_fail("continuar: pausado=%s" % paused)
		pause_menu.pause()
		pause_menu.get_node("%MenuButton").pressed.emit()
		_next_step()


func _test_back_to_menu() -> void:
	if _frames == 90:
		var scene: Node = current_scene
		var in_menu: bool = scene != null and scene.scene_file_path == MENU_PATH
		if in_menu and not paused and not _router.busy:
			print("OK: Menu principal desde la pausa vuelve al menu sin dejar el juego en pausa")
		else:
			_fail("volver al menu: en menu=%s, pausado=%s" % [in_menu, paused])
		_finish()


func _next_step() -> void:
	_step += 1
	_frames = 0


func _fail(message: String) -> void:
	_failures.append(message)
	printerr("FALLO: " + message)


func _finish() -> void:
	if _failures.is_empty():
		print("Todas las pruebas de menus pasaron.")
		quit(0)
	else:
		printerr("%d prueba(s) de menus fallaron." % _failures.size())
		quit(1)
