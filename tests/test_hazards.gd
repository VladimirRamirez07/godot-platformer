extends SceneTree

## Pruebas automatizadas de obstaculos (se ejecutan en CI).
## Uso: godot --headless --path . --script res://tests/test_hazards.gd
##
## 1. Reglas de accesibilidad para cada grupo de pinchos:
##    - suelo firme antes (para tomar impulso) y despues (para aterrizar);
##    - ninguna plataforma encima o a menos de 2 tiles, para que bajarse de
##      una plataforma nunca deje al jugador encima de los pinchos.
## 2. Tocar pinchos resta una vida, empuja al jugador y lo deja invulnerable.
## 3. Durante la invulnerabilidad los pinchos no vuelven a hacer dano.
## 4. Cada grupo de pinchos se puede saltar corriendo sin recibir dano.
## 5. La plataforma movil lleva al jugador y le permite cruzar el hueco ancho.
## 6. La plataforma que se desmorona cae al pisarla y despues reaparece.

const LEVEL_PATH: String = "res://scenes/levels/level_01.tscn"
const TILE: int = 16
const RUN_UP_TILES: int = 4
const LANDING_TILES: int = 6
const PLATFORM_CLEARANCE_TILES: int = 2
const PLATFORM_ATLAS: Vector2i = Vector2i(3, 0)

var _game_state: Node
var _level: Node
var _player: CharacterBody2D
var _spikes: Array[Node2D] = []
var _frames: int = 0
var _step: int = 0
var _spike_index: int = 0
var _failures: Array[String] = []


func _initialize() -> void:
	root.get_node("Settings").save_enabled = false
	root.get_node("Settings").set_language("es")
	root.get_node("Progress").save_enabled = false
	_game_state = root.get_node("GameState")
	_level = load(LEVEL_PATH).instantiate()
	# Los enemigos se prueban aparte (test_enemies.gd): se quitan para aislar esta prueba.
	for enemy in _level.get_node("Enemies").get_children():
		enemy.free()
	root.add_child(_level)
	current_scene = _level
	_player = _level.get_node("Player")
	for child in _level.get_node("Hazards").get_children():
		if child.name.begins_with("Spikes"):
			_spikes.append(child)


func _physics_process(_delta: float) -> bool:
	if not is_instance_valid(_level):
		_fail("el nivel se reinicio inesperadamente (game over durante la prueba)")
		_finish()
		return false
	_frames += 1
	match _step:
		0:
			_test_spikes_have_room()
		1:
			_test_spikes_damage()
		2:
			_test_spikes_invulnerability()
		3:
			_test_jump_over_each_spike()
		4:
			_test_moving_platform_crossing()
		5:
			_test_crumbling_platform()
	return false


func _test_spikes_have_room() -> void:
	var terrain: TileMapLayer = _level.get_node("Terrain")
	var ground_row: int = _level.ground_row
	var all_ok: bool = true
	for spike in _spikes:
		var start: int = int(spike.position.x / TILE)
		var finish: int = start + spike.width_tiles - 1
		for x in range(start - RUN_UP_TILES, finish + LANDING_TILES + 1):
			if terrain.get_cell_source_id(Vector2i(x, ground_row)) == -1:
				_fail("%s no deja suelo suficiente (hueco en la columna %d)" % [spike.name, x])
				all_ok = false
				break
		var lo: int = start - PLATFORM_CLEARANCE_TILES
		var hi: int = finish + PLATFORM_CLEARANCE_TILES
		for x in range(lo, hi + 1):
			for y in range(ground_row - 8, ground_row):
				if terrain.get_cell_atlas_coords(Vector2i(x, y)) == PLATFORM_ATLAS:
					_fail("%s tiene una plataforma encima o muy cerca (columna %d)" % [spike.name, x])
					all_ok = false
		for hazard in _level.get_node("Hazards").get_children():
			if hazard.name.begins_with("Crumbling") or hazard.name.begins_with("MovingPlatform"):
				var half: float = hazard.width_tiles * TILE / 2.0
				var h_lo: int = int((hazard.position.x - half) / TILE)
				var h_hi: int = int((hazard.position.x + half - 1.0) / TILE)
				if h_hi >= lo and h_lo <= hi:
					_fail("%s tiene la plataforma %s encima o muy cerca" % [spike.name, hazard.name])
					all_ok = false
	if all_ok:
		print("OK: los %d grupos de pinchos tienen suelo para impulso y aterrizaje, sin plataformas encima" % _spikes.size())
	_next_step()


## Centro del grupo de pinchos usado para las pruebas de dano (no tiene nada encima).
func _damage_spike_center() -> float:
	var spike: Node2D = _level.get_node("Hazards/Spikes3")
	return spike.position.x + spike.width_tiles * TILE / 2.0


func _test_spikes_damage() -> void:
	var center: float = _damage_spike_center()
	if _frames == 1:
		_game_state.lives = 3
		_place_player(Vector2(center, 290))
	elif _frames == 30:
		var pushed: bool = absf(_player.global_position.x - center) > 8.0
		if _game_state.lives == 2 and _player.is_invulnerable() and pushed:
			print("OK: los pinchos restan una vida, empujan y dan invulnerabilidad")
		else:
			_fail("pinchos: vidas=%d, invulnerable=%s, x=%s" % [_game_state.lives, _player.is_invulnerable(), _player.global_position.x])
		_next_step()


func _test_spikes_invulnerability() -> void:
	if _frames == 1:
		# Volver a caer encima mientras sigue invulnerable.
		_player.global_position = Vector2(_damage_spike_center(), 290)
		_player.velocity = Vector2.ZERO
	elif _frames == 20:
		if _game_state.lives == 2:
			print("OK: durante la invulnerabilidad los pinchos no hacen dano")
		else:
			_fail("invulnerabilidad: vidas=%d (esperaba 2)" % _game_state.lives)
		_next_step()


func _test_jump_over_each_spike() -> void:
	var spike: Node2D = _spikes[_spike_index]
	var start_x: float = spike.position.x
	var end_x: float = start_x + spike.width_tiles * TILE
	if _frames == 1:
		_place_player(Vector2(start_x - RUN_UP_TILES * TILE, 300))
	elif _frames == 5:
		_settle()
	elif _frames == 10:
		Input.action_press("move_right")
	elif _frames > 10 and _frames < 240:
		if not Input.is_action_pressed("jump") and _player.global_position.x >= start_x - 28.0:
			Input.action_press("jump")
		if _player.global_position.x > end_x + 16.0 and _player.is_on_floor():
			_finish_jump(spike, true)
	elif _frames >= 240:
		_finish_jump(spike, false)


func _finish_jump(spike: Node2D, landed: bool) -> void:
	Input.action_release("move_right")
	Input.action_release("jump")
	if not landed or _game_state.lives != 3:
		_fail("%s no se pudo saltar limpio (x=%s, vidas=%d)" % [spike.name, _player.global_position.x, _game_state.lives])
	_spike_index += 1
	_frames = 0
	if _spike_index >= _spikes.size():
		if _failures.is_empty():
			print("OK: cada grupo de pinchos se puede saltar corriendo sin recibir dano")
		_next_step()


func _test_moving_platform_crossing() -> void:
	var platform: Node2D = _level.get_node("Hazards/MovingPlatform")
	if _frames == 1:
		_place_player(platform.global_position + Vector2(0, -20))
	elif _frames == 5:
		_settle()
	elif _frames > 5 and _frames < 400:
		if platform.global_position.x > 1025.0 and not Input.is_action_pressed("move_right"):
			# La plataforma llego al lado derecho: el jugador camina a tierra firme.
			Input.action_press("move_right")
		if _player.global_position.x > 1080.0 and _player.is_on_floor():
			Input.action_release("move_right")
			if _game_state.lives == 3:
				print("OK: la plataforma movil lleva al jugador al otro lado del hueco ancho")
			else:
				_fail("plataforma movil: cruzo pero perdio vidas (vidas=%d)" % _game_state.lives)
			_next_step()
	elif _frames >= 400:
		Input.action_release("move_right")
		_fail("plataforma movil: no logro cruzar (x=%s, en piso=%s)" % [_player.global_position.x, _player.is_on_floor()])
		_next_step()


func _test_crumbling_platform() -> void:
	var platform: Node = _level.get_node("Hazards/Crumbling1")
	if _frames == 1:
		_place_player(Vector2(760, 250))
	elif _frames == 5:
		_settle()
	elif _frames == 60:
		if not platform.is_fallen:
			_fail("la plataforma no se desmorono despues de pisarla")
	elif _frames == 320:
		if platform.is_fallen:
			_fail("la plataforma no reaparecio")
		else:
			print("OK: la plataforma se desmorona al pisarla y luego reaparece")
		_finish()


func _place_player(pos: Vector2) -> void:
	_player.global_position = pos
	_player.velocity = Vector2.ZERO


## Tras mover al jugador, espera a que la fisica actualice los contactos y
## recien ahi reinicia vidas e invulnerabilidad (evita golpes "fantasma" del
## lugar anterior).
func _settle() -> void:
	_game_state.lives = 3
	_player.reset_state()


func _next_step() -> void:
	_step += 1
	_frames = 0


func _fail(message: String) -> void:
	_failures.append(message)
	printerr("FALLO: " + message)


func _finish() -> void:
	if _failures.is_empty():
		print("RESULTADO: todas las pruebas de obstaculos pasaron")
		quit(0)
	else:
		print("RESULTADO: fallaron %d prueba(s)" % _failures.size())
		quit(1)
