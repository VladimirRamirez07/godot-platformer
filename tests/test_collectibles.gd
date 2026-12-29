extends SceneTree

## Pruebas automatizadas de coleccionables y vidas (se ejecutan en CI).
## Uso: godot --headless --path . --script res://tests/test_collectibles.gd
##
## 1. El nivel arranca con 0 monedas, 3 vidas y 27 monedas colocadas.
## 2. Tocar monedas las suma al contador y desaparecen del nivel.
## 3. Caer al vacio resta una vida y el jugador reaparece.
## 4. Caer con la ultima vida muestra el game over y pausa el juego;
##    "Reintentar" reinicia el nivel, las vidas y las monedas.

const LEVEL_PATH: String = "res://scenes/levels/level_01.tscn"
const EXPECTED_COINS: int = 27

var _game_state: Node
var _level: Node
var _player: CharacterBody2D
var _frames: int = 0
var _step: int = 0
var _failures: Array[String] = []


func _initialize() -> void:
	root.get_node("Settings").save_enabled = false
	root.get_node("Settings").set_language("es")
	root.get_node("Progress").save_enabled = false
	_game_state = root.get_node_or_null("GameState")
	if _game_state == null:
		_fail("no se encontro el autoload GameState")
		_finish()
		return
	_level = load(LEVEL_PATH).instantiate()
	# Los enemigos se prueban aparte (test_enemies.gd): se quitan para aislar esta prueba.
	for enemy in _level.get_node("Enemies").get_children():
		enemy.free()
	root.add_child(_level)
	current_scene = _level
	_player = _level.get_node("Player")


func _physics_process(_delta: float) -> bool:
	if _game_state == null:
		return false
	_frames += 1
	match _step:
		0:
			_test_initial_state()
		1:
			_test_collect_coin()
		2:
			_test_lose_life()
		3:
			_test_game_over()
	return false


func _test_initial_state() -> void:
	if _frames == 5:
		var placed: int = _level.get_node("Coins").get_child_count()
		if _game_state.coins == 0 and _game_state.lives == 3 and placed == EXPECTED_COINS:
			print("OK: estado inicial (0 monedas, 3 vidas, %d monedas en el nivel)" % placed)
		else:
			_fail("estado inicial incorrecto (monedas=%d, vidas=%d, colocadas=%d)" % [_game_state.coins, _game_state.lives, placed])
		_next_step()


func _test_collect_coin() -> void:
	if _frames == 1:
		# Primera moneda del suelo: tile (7, 19) -> centro (120, 312).
		_place_player(Vector2(120, 300))
	elif _frames == 40:
		var remaining: int = _level.get_node("Coins").get_child_count()
		var collected: int = EXPECTED_COINS - remaining
		if _game_state.coins >= 1 and _game_state.coins == collected:
			print("OK: recoger monedas suma al contador (%d) y desaparecen del nivel" % collected)
		else:
			_fail("al recoger moneda: contador=%d, desaparecidas=%d" % [_game_state.coins, collected])
		_next_step()


func _test_lose_life() -> void:
	if _frames == 1:
		_place_player(Vector2(448, 300))
	elif _frames == 90:
		var spawn: Vector2 = _level.get_node("SpawnPoint").global_position
		if _game_state.lives == 2 and absf(_player.global_position.x - spawn.x) < 4.0:
			print("OK: caer al vacio resta una vida y reaparece")
		else:
			_fail("al caer: vidas=%d, x=%s" % [_game_state.lives, _player.global_position.x])
		_next_step()


func _test_game_over() -> void:
	if _frames == 1:
		_game_state.lives = 1
		_place_player(Vector2(448, 300))
	elif _frames == 60:
		var screen: Node = _level.get_node_or_null("GameOver")
		if screen != null and paused and _level.state == _level.State.GAME_OVER:
			print("OK: sin vidas aparece la pantalla de game over y el juego se pausa")
			screen.get_node("%RetryButton").pressed.emit()
		else:
			_fail("game over: pantalla=%s, pausado=%s" % [screen != null, paused])
	elif _frames == 150:
		# El reinicio usa un fundido (SceneRouter), por eso se espera mas.
		var reloaded: bool = not is_instance_valid(_level) and current_scene != null
		var coins_back: int = current_scene.get_node("Coins").get_child_count() if reloaded else -1
		if reloaded and _game_state.lives == 3 and _game_state.coins == 0 and coins_back == EXPECTED_COINS:
			print("OK: Reintentar reinicia el nivel, las vidas y las monedas")
		else:
			_fail("game over: recargado=%s, vidas=%d, monedas=%d, monedas en nivel=%d" % [reloaded, _game_state.lives, _game_state.coins, coins_back])
		_finish()


func _place_player(pos: Vector2) -> void:
	_player.global_position = pos
	_player.velocity = Vector2.ZERO


func _next_step() -> void:
	_step += 1
	_frames = 0


func _fail(message: String) -> void:
	_failures.append(message)
	printerr("FALLO: " + message)


func _finish() -> void:
	if _failures.is_empty():
		print("RESULTADO: todas las pruebas de coleccionables pasaron")
		quit(0)
	else:
		print("RESULTADO: fallaron %d prueba(s)" % _failures.size())
		quit(1)
