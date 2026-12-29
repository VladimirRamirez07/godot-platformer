extends SceneTree

## Pruebas del agua, el nado, el pez y el nivel final (se ejecutan en CI).
## Uso: godot --headless --path . --script res://tests/test_water.gd
##
## 1. El 2-3 usa el mundo del lago con sus 3 pozas de agua, y la camara baja
##    lo suficiente para ver el fondo.
## 2. Al caer al agua el jugador nada: cae despacio y no pierde vidas.
## 3. Saltar bajo el agua da una brazada hacia arriba.
## 4. Saltando en la superficie se sale del agua y se llega a la orilla.
## 5. Las monedas bajo el agua se pueden recoger nadando.
## 6. El pez no se puede pisar: tocarlo hace dano y sigue nadando en su poza.
## 7. En el nivel final la meta es el faro: tocarlo lo enciende, da 1000
##    puntos y la pantalla final ofrece "Ver final".

const LAKE: String = "res://scenes/levels/level_06.tscn"
const SUMMIT: String = "res://scenes/levels/level_07.tscn"
const TILE: int = 16

var _game_state: Node
var _level: Node
var _player: CharacterBody2D
var _frames: int = 0
var _step: int = 0
var _failures: Array[String] = []
var _data: Dictionary = {}


func _initialize() -> void:
	root.get_node("Settings").save_enabled = false
	root.get_node("Settings").set_language("es")
	root.get_node("Progress").save_enabled = false
	_game_state = root.get_node("GameState")
	_open(LAKE)


func _open(path: String) -> void:
	if _level != null:
		_level.free()
	_game_state.reset()
	_level = load(path).instantiate()
	root.add_child(_level)
	current_scene = _level
	_player = _level.get_node("Player")


func _clear_enemies(keep: String = "") -> Node:
	var kept: Node = null
	for enemy in _level.get_node("Enemies").get_children():
		if enemy.name == keep:
			kept = enemy
		else:
			enemy.free()
	return kept


func _place(pos: Vector2, velocity: Vector2 = Vector2.ZERO) -> void:
	_player.global_position = pos
	_player.velocity = velocity


func _pool(index: int) -> Vector3i:
	return _level.pools[index]


func _process(_delta: float) -> bool:
	_frames += 1
	match _step:
		0: _test_lake_theme()
		1: _test_fall_into_water()
		2: _test_stroke()
		3: _test_exit_water()
		4: _test_underwater_coin()
		5: _test_fish()
		6: _test_beacon_goal()
	if _frames > 1500:
		_fail("el paso %d tardo demasiado" % _step)
		_finish()
	return false


func _test_lake_theme() -> void:
	if _frames == 2:
		_clear_enemies()
		var camera: Camera2D = _player.get_node("Camera2D")
		var tiles: String = _level.get_node("Terrain").tile_set.resource_path
		if _level.water_zones.size() == 3 and tiles.ends_with("tileset_lago.tres") and camera.limit_bottom == (_level.ground_row + 3) * TILE:
			print("OK: el 2-3 usa el mundo del lago con sus 3 pozas, y en tierra la camara se ve como siempre")
		else:
			_fail("lago: pozas=%d tiles=%s" % [_level.water_zones.size(), tiles])
		_next_step()


func _test_fall_into_water() -> void:
	var pool: Vector3i = _pool(1)
	if _frames == 1:
		_place(Vector2((pool.x + 6) * TILE, _level.ground_row * TILE - 40), Vector2(0, 300))
		_data = {"max_fall": 0.0}
	elif _frames > 20 and _frames < 80:
		if _player.is_swimming():
			_data["max_fall"] = maxf(_data["max_fall"], _player.velocity.y)
	elif _frames == 80:
		var camera: Camera2D = _player.get_node("Camera2D")
		var deep: bool = camera.limit_bottom >= (_level.ground_row + 3 + _level.max_pool_depth()) * TILE
		if _player.is_swimming() and float(_data["max_fall"]) <= _player.swim_max_fall + 1.0 and _game_state.lives == 3 and deep:
			print("OK: al caer al agua el jugador nada, cae despacio (%.0f px/s), no pierde vidas y la camara baja al fondo" % _data["max_fall"])
		else:
			_fail("caer al agua: nada=%s, caida=%.0f, vidas=%d" % [_player.is_swimming(), _data["max_fall"], _game_state.lives])
		_next_step()


func _test_stroke() -> void:
	var pool: Vector3i = _pool(1)
	if _frames == 1:
		_place(Vector2((pool.x + 6) * TILE, (_level.ground_row + 3) * TILE), Vector2.ZERO)
		_player.set("_stroke_timer", 0.0)
	elif _frames == 4:
		_data = {"y": _player.global_position.y}
		Input.action_press("jump")
	elif _frames == 6:
		Input.action_release("jump")
	elif _frames == 20:
		var rose: float = float(_data["y"]) - _player.global_position.y
		if rose > 6.0:
			print("OK: saltar bajo el agua da una brazada hacia arriba (subio %.0f px)" % rose)
		else:
			_fail("brazada: subio %.0f px" % rose)
		_next_step()


func _test_exit_water() -> void:
	var pool: Vector3i = _pool(0)
	var bank_x: float = (pool.y + 3) * TILE
	if _frames == 1:
		_place(Vector2((pool.y - 1) * TILE, _level.ground_row * TILE + 12), Vector2.ZERO)
		_player.set("_stroke_timer", 0.0)
		Input.action_press("move_right")
	elif _frames == 6:
		Input.action_press("jump")
	elif _frames == 9:
		Input.action_release("jump")
	elif _frames == 50:
		# Se suelta antes de llegar a los pinchos que hay mas adelante.
		Input.action_release("move_right")
	elif _frames == 130:
		var on_bank: bool = _player.is_on_floor() and not _player.is_swimming() and _player.global_position.x > (pool.y + 1) * TILE \
				and _player.global_position.y < _level.ground_row * TILE
		if on_bank:
			print("OK: saltando en la superficie se sale del agua y se llega a la orilla")
		else:
			_fail("salir del agua: en orilla=%s, x=%.0f (orilla %.0f), y=%.0f, nada=%s" % [on_bank, _player.global_position.x, bank_x, _player.global_position.y, _player.is_swimming()])
		_next_step()


func _test_underwater_coin() -> void:
	if _frames == 1:
		_data = {"coins": _game_state.coins}
		# Moneda en (48, -4): fondo de la segunda poza.
		_place(Vector2(48 * TILE + 8, (_level.ground_row + 4) * TILE + 8), Vector2.ZERO)
	elif _frames == 20:
		if _game_state.coins == int(_data["coins"]) + 1:
			print("OK: las monedas bajo el agua se recogen nadando")
		else:
			_fail("moneda bajo el agua: monedas=%d" % _game_state.coins)
		_next_step()


func _test_fish() -> void:
	if _frames == 1:
		_open(LAKE)
		var fish: Node = _clear_enemies("Fish2")
		_data = {"fish": fish, "min_x": INF, "max_x": -INF}
		fish.speed = 0.0
		_place(fish.global_position + Vector2(0, -26), Vector2(0, 60))
	var fish: Node = _data["fish"]
	if _frames == 40:
		var alive: bool = is_instance_valid(fish) and fish.state == fish.State.ACTIVE
		if _game_state.lives == 2 and alive:
			print("OK: el pez no se puede pisar: tocarlo hace dano y sigue nadando")
		else:
			_fail("pez: vidas=%d, vivo=%s" % [_game_state.lives, alive])
		fish.speed = 30.0
		_place(Vector2(8 * TILE, _level.ground_row * TILE - 20))
	elif _frames > 40 and _frames < 400:
		_data["min_x"] = minf(_data["min_x"], fish.global_position.x)
		_data["max_x"] = maxf(_data["max_x"], fish.global_position.x)
	elif _frames == 400:
		var pool: Vector3i = _pool(1)
		var inside: bool = float(_data["min_x"]) >= pool.x * TILE and float(_data["max_x"]) <= (pool.y + 1) * TILE
		if inside and float(_data["max_x"]) - float(_data["min_x"]) > 20.0:
			print("OK: el pez nada de un lado a otro sin salirse de su poza")
		else:
			_fail("pez fuera de su poza: %.0f a %.0f" % [_data["min_x"], _data["max_x"]])
		_next_step()


func _test_beacon_goal() -> void:
	if _frames == 1:
		_open(SUMMIT)
		_clear_enemies()
		var goal: Node2D = _level.goal
		_data = {"score": _game_state.score, "goal": goal}
		_place(Vector2(goal.global_position.x - 60.0, goal.global_position.y - 16.0))
		Input.action_press("move_right")
	elif _frames == 60:
		Input.action_release("move_right")
	var goal: Node2D = _data["goal"]
	if _level.state == _level.State.CLEARED and not _data.has("done"):
		_data["done"] = true
		var screen: Node = _level.get_node_or_null("LevelComplete")
		var flag_bonus: int = int(screen.get_node("%FlagValue").text.trim_prefix("+")) if screen else 0
		var next_text: String = screen.get_node("%NextButton").text if screen else ""
		if goal.beacon_mode and goal.beacon.frame > 0 and flag_bonus == 1000 and next_text == "Ver final":
			print("OK: en el nivel final el faro es la meta: se enciende, da 1000 puntos y ofrece Ver final")
		else:
			_fail("faro final: modo=%s, bonus=%d, boton=%s" % [goal.beacon_mode, flag_bonus, next_text])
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
		print("Todas las pruebas de agua y del nivel final pasaron.")
		quit(0)
	else:
		printerr("%d prueba(s) de agua y del nivel final fallaron." % _failures.size())
		quit(1)
