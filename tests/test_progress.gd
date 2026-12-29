extends SceneTree

## Pruebas de meta, tiempo y progreso guardado (se ejecutan en CI).
## Uso: godot --headless --path . --script res://tests/test_progress.gd
##
## 1. El HUD muestra el mundo y el tiempo, y el tiempo baja.
## 2. Si se acaba el tiempo se pierde una vida y el reloj vuelve a empezar.
## 3. Tocar la meta da un bonus segun la altura, bloquea los controles, baja la
##    bandera, suma el tiempo sobrante y muestra la pantalla de nivel completado.
## 4. Completar el nivel desbloquea el siguiente y guarda el record; el archivo
##    de progreso se vuelve a leer igual.
## 5. "Siguiente nivel" abre el 1-2 conservando puntaje y vidas.
## 6. "Reiniciar nivel" desde la pausa vuelve al estado con que se entro al nivel.
## 7. "Borrar progreso" en Opciones pide confirmar y luego deja todo en cero.

const LEVEL_1: String = "res://scenes/levels/level_01.tscn"
const LEVEL_2: String = "res://scenes/levels/level_02.tscn"
const TEST_PROGRESS: String = "user://test_progress.cfg"

var _progress: Node
var _game_state: Node
var _router: Node
var _level: Node
var _player: CharacterBody2D
var _frames: int = 0
var _step: int = 0
var _failures: Array[String] = []
var _mark: Dictionary = {}


func _initialize() -> void:
	root.get_node("Settings").save_enabled = false
	root.get_node("Settings").set_language("es")
	_progress = root.get_node("Progress")
	_game_state = root.get_node("GameState")
	_router = root.get_node("SceneRouter")
	_progress.path = TEST_PROGRESS
	_progress.save_enabled = true
	_progress.reset_progress()
	_game_state.reset()
	_open_level(LEVEL_1)


func _open_level(path: String) -> void:
	_level = load(path).instantiate()
	root.add_child(_level)
	current_scene = _level
	for enemy in _level.get_node("Enemies").get_children():
		enemy.free()
	_player = _level.get_node("Player")


func _process(_delta: float) -> bool:
	_frames += 1
	match _step:
		0: _test_hud_time()
		1: _test_time_out()
		2: _test_goal()
		3: _test_saved_progress()
		4: _test_next_level()
		5: _test_restart_level()
		6: _test_erase_progress()
	return false


func _test_hud_time() -> void:
	if _frames == 2:
		_mark["time"] = _level.time_left
	elif _frames == 40:
		var hud: Node = _level.get_node("HUD")
		var world: String = hud.get_node("World/Value").text
		var time_text: String = hud.get_node("Time/Value").text
		if world == "1-1" and time_text.length() == 3 and _level.time_left < _mark["time"]:
			print("OK: el HUD muestra el mundo 1-1 y el tiempo, que va bajando")
		else:
			_fail("HUD: mundo=%s tiempo=%s" % [world, time_text])
		_next_step()


func _test_time_out() -> void:
	if _frames == 1:
		_level.time_left = 0.05
	elif _frames == 10:
		if _game_state.lives == 2 and _level.time_left > _level.time_limit - 1.0:
			print("OK: al acabarse el tiempo se pierde una vida y el reloj vuelve a empezar")
		else:
			_fail("tiempo agotado: vidas=%d, tiempo=%.1f" % [_game_state.lives, _level.time_left])
		_game_state.lives = 3
		_next_step()


func _test_goal() -> void:
	var goal: Node2D = _level.goal
	if _frames == 1:
		_mark["score"] = _game_state.score
		_player.global_position = Vector2(goal.global_position.x - 40.0, goal.global_position.y - 16.0)
		_player.velocity = Vector2.ZERO
		Input.action_press("move_right")
	elif _frames == 60:
		Input.action_release("move_right")
		if goal.is_reached and not _player.controls_enabled and _level.state != _level.State.PLAYING:
			print("OK: tocar la meta la activa y bloquea los controles")
		else:
			_fail("meta: alcanzada=%s, controles=%s" % [goal.is_reached, _player.controls_enabled])
	elif _frames > 60 and _level.state == _level.State.CLEARED and not _mark.has("cleared"):
		_mark["cleared"] = true
		var screen: Node = _level.get_node_or_null("LevelComplete")
		var gained: int = _game_state.score - int(_mark["score"])
		var flag_bonus: int = int(screen.get_node("%FlagValue").text.trim_prefix("+")) if screen else 0
		var time_bonus: int = int(screen.get_node("%TimeValue").text.trim_prefix("+")) if screen else 0
		if screen != null and paused and flag_bonus >= 100 and time_bonus > 0 and gained == flag_bonus + time_bonus \
				and screen.get_node("%NextButton").visible and screen.get_node("%NextButton").has_focus():
			print("OK: la meta suma bonus de bandera (%d) y de tiempo (%d) y muestra nivel completado" % [flag_bonus, time_bonus])
		else:
			_fail("nivel completado: pantalla=%s, pausado=%s, ganado=%d, bandera=%d, tiempo=%d" % [screen != null, paused, gained, flag_bonus, time_bonus])
		_next_step()
	elif _frames > 900:
		_fail("la meta nunca termino de contar el tiempo")
		_finish()


func _test_saved_progress() -> void:
	if _frames == 1:
		var best: Dictionary = _progress.best_for("1-1")
		var cfg: ConfigFile = ConfigFile.new()
		var loaded: bool = cfg.load(TEST_PROGRESS) == OK
		var saved_best: Dictionary = cfg.get_value("progress", "best", {}) if loaded else {}
		if _progress.unlocked == 2 and not best.is_empty() and int(best["score"]) == _game_state.level_score() \
				and int(cfg.get_value("progress", "unlocked", 0)) == 2 and saved_best.has("1-1"):
			print("OK: completar el 1-1 desbloquea el 1-2 y guarda el record en el archivo")
		else:
			_fail("progreso: desbloqueados=%d, record=%s" % [_progress.unlocked, best])
		_mark["run_score"] = _game_state.score
		_mark["run_lives"] = _game_state.lives
		_level.get_node("LevelComplete").get_node("%NextButton").pressed.emit()
	elif _frames > 5 and not _router.busy:
		_next_step()


func _test_next_level() -> void:
	# Al llegar con transicion se ve la tarjeta del nivel; se espera a que termine.
	if current_scene.get_node_or_null("LevelCard") != null or paused:
		_frames = 0
		return
	if _frames == 1:
		var scene: Node = current_scene
		var ok: bool = scene != null and scene.scene_file_path == LEVEL_2 and not paused
		if ok and _game_state.score == _mark["run_score"] and _game_state.lives == _mark["run_lives"] and scene.get_node("HUD/World/Value").text == "1-2":
			print("OK: Siguiente nivel abre el 1-2 conservando puntaje y vidas")
		else:
			_fail("siguiente nivel: escena=%s, puntaje=%d" % [scene.scene_file_path if scene else "-", _game_state.score])
		_level = scene
		_player = scene.get_node("Player")
		_next_step()


func _test_restart_level() -> void:
	if _frames == 1:
		_mark["start_score"] = _game_state.score
		_game_state.add_score(500)
		_game_state.add_coin(3)
		_game_state.lose_life()
		var pause_menu: Node = _level.get_node("PauseMenu")
		pause_menu.pause()
		pause_menu.get_node("%RestartButton").pressed.emit()
	elif _frames > 5 and not _router.busy and not paused:
		var scene: Node = current_scene
		if scene.scene_file_path == LEVEL_2 and scene != _level and _game_state.score == _mark["start_score"] and _game_state.lives == _mark["run_lives"]:
			print("OK: Reiniciar nivel vuelve al puntaje y las vidas con que se entro al nivel")
		else:
			_fail("reiniciar: puntaje=%d (esperado %d), vidas=%d" % [_game_state.score, _mark["start_score"], _game_state.lives])
		_next_step()


func _test_erase_progress() -> void:
	if _frames == 1:
		var options: Control = current_scene.get_node("PauseMenu/Root/OptionsMenu")
		options.open()
		var erase: Button = options.get_node("%EraseButton")
		erase.pressed.emit()
		var still_saved: bool = _progress.unlocked == 2
		erase.pressed.emit()
		var cfg: ConfigFile = ConfigFile.new()
		cfg.load(TEST_PROGRESS)
		if still_saved and _progress.unlocked == 1 and _progress.best.is_empty() and int(cfg.get_value("progress", "unlocked", 0)) == 1:
			print("OK: Borrar progreso pide confirmar y luego deja el progreso en cero")
		else:
			_fail("borrar progreso: tras 1er clic=%s, desbloqueados=%d" % [still_saved, _progress.unlocked])
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PROGRESS))
		_progress.save_enabled = false
		_finish()


func _next_step() -> void:
	_step += 1
	_frames = 0


func _fail(message: String) -> void:
	_failures.append(message)
	printerr("FALLO: " + message)


func _finish() -> void:
	paused = false
	if _failures.is_empty():
		print("Todas las pruebas de progreso pasaron.")
		quit(0)
	else:
		printerr("%d prueba(s) de progreso fallaron." % _failures.size())
		quit(1)
