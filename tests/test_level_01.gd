extends SceneTree

## Pruebas automatizadas de jugabilidad del nivel 1 (se ejecutan en CI).
## Uso: godot --headless --path . --script res://tests/test_level_01.gd
##
## 1. El jugador camina por debajo de la primera plataforma sin chocar.
## 2. Desde debajo de la plataforma, salta, la atraviesa y aterriza encima.
## 3. Al caer en un hueco, reaparece en el punto de inicio.

const LEVEL_PATH: String = "res://scenes/levels/level_01.tscn"

var _level: Node2D
var _player: CharacterBody2D
var _frames: int = 0
var _step: int = 0
var _failures: Array[String] = []


func _initialize() -> void:
	root.get_node("Settings").save_enabled = false
	root.get_node("Settings").set_language("es")
	root.get_node("Progress").save_enabled = false
	_level = load(LEVEL_PATH).instantiate()
	# Los enemigos se prueban aparte (test_enemies.gd): se quitan para aislar esta prueba.
	for enemy in _level.get_node("Enemies").get_children():
		enemy.free()
	root.add_child(_level)
	_player = _level.get_node("Player")
	Input.action_press("move_right")


func _physics_process(_delta: float) -> bool:
	_frames += 1
	match _step:
		0:
			_test_walk_under_platform()
		1:
			_test_jump_onto_platform()
		2:
			_test_fall_and_respawn()
	return false


func _test_walk_under_platform() -> void:
	# La primera plataforma ocupa x 160-208. Hay que pasar de largo sin chocar.
	if _player.is_on_wall():
		_fail("el jugador choco al caminar por debajo de la plataforma")
		_next_step()
	elif _player.global_position.x > 230.0:
		print("OK: camina por debajo de la plataforma")
		_next_step()
	elif _frames > 120:
		_fail("el jugador no logro pasar por debajo de la plataforma")
		_next_step()


func _test_jump_onto_platform() -> void:
	if _frames == 1:
		Input.action_release("move_right")
		_place_player(Vector2(184, 300))
	elif _frames == 20:
		Input.action_press("jump")
	elif _frames == 90:
		Input.action_release("jump")
		var landed: bool = _player.is_on_floor() and absf(_player.global_position.y - 260.0) < 2.0
		if landed:
			print("OK: atraviesa la plataforma desde abajo y aterriza encima")
		else:
			_fail("no aterrizo encima de la plataforma (y=%s)" % _player.global_position.y)
		_next_step()


func _test_fall_and_respawn() -> void:
	if _frames == 1:
		# Encima del primer hueco (columnas 26-29, x 416-480).
		_place_player(Vector2(448, 300))
	elif _frames == 90:
		var spawn: Vector2 = _level.get_node("SpawnPoint").global_position
		if absf(_player.global_position.x - spawn.x) < 4.0:
			print("OK: al caer al vacio reaparece en el inicio")
		else:
			_fail("no reaparecio en el inicio tras caer (pos=%s)" % _player.global_position)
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
		print("RESULTADO: todas las pruebas de jugabilidad pasaron")
		quit(0)
	else:
		print("RESULTADO: fallaron %d prueba(s)" % _failures.size())
		quit(1)
