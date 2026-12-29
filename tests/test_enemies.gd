extends SceneTree

## Pruebas automatizadas de enemigos (se ejecutan en CI).
## Uso: godot --headless --path . --script res://tests/test_enemies.gd
##
## 1. Reglas de ubicacion justa para enemigos en el suelo: su ruta de patrulla
##    no puede acercarse al punto de inicio, a la zona de impulso o aterrizaje
##    de un hueco, ni a la de un grupo de pinchos.
## 2. Los enemigos patrullan sin salirse de su ruta ni caerse (tambien el que
##    esta sobre una plataforma).
## 3. Saltarle encima a un enemigo lo derrota, hace rebotar al jugador, suma
##    100 puntos y no quita vidas.
## 4. Tocar un enemigo de costado le hace dano al jugador.

const LEVEL_PATH: String = "res://scenes/levels/level_01.tscn"
const TILE: int = 16
const ENEMY_HALF_WIDTH: float = 8.0
const SPAWN_CLEARANCE_TILES: int = 6
const GAP_RUN_UP_TILES: int = 4
const GAP_LANDING_TILES: int = 5
const SPIKE_RUN_UP_TILES: int = 4
const SPIKE_LANDING_TILES: int = 6

var _game_state: Node
var _level: Node
var _player: CharacterBody2D
var _enemies: Array[Node] = []
var _start_y: Dictionary = {}
var _frames: int = 0
var _step: int = 0
var _failures: Array[String] = []
var _min_velocity_y: float = 0.0
var _target: Node


func _initialize() -> void:
	root.get_node("Settings").save_enabled = false
	root.get_node("Settings").set_language("es")
	root.get_node("Progress").save_enabled = false
	_game_state = root.get_node("GameState")
	_level = load(LEVEL_PATH).instantiate()
	root.add_child(_level)
	current_scene = _level
	_player = _level.get_node("Player")
	for enemy in _level.get_node("Enemies").get_children():
		_enemies.append(enemy)


func _physics_process(_delta: float) -> bool:
	if not is_instance_valid(_level):
		_fail("el nivel se reinicio inesperadamente (game over durante la prueba)")
		_finish()
		return false
	_frames += 1
	match _step:
		0:
			_test_fair_placement()
		1:
			_test_patrol()
		2:
			_test_stomp()
		3:
			_test_side_damage()
	return false


func _test_fair_placement() -> void:
	var terrain: TileMapLayer = _level.get_node("Terrain")
	var ground_row: int = _level.ground_row
	var ground_top: float = ground_row * TILE
	var spawn_tile: int = int(_level.get_node("SpawnPoint").position.x / TILE)

	# Zonas prohibidas, en columnas de tiles: [desde, hasta, motivo].
	var forbidden: Array = [[0, spawn_tile + SPAWN_CLEARANCE_TILES, "el punto de inicio"]]
	var gap_start: int = -1
	for x in range(0, _level.level_tiles_wide + 1):
		var has_ground: bool = x < _level.level_tiles_wide and terrain.get_cell_source_id(Vector2i(x, ground_row)) != -1
		if not has_ground and gap_start == -1:
			gap_start = x
		elif has_ground and gap_start != -1:
			forbidden.append([gap_start - GAP_RUN_UP_TILES, x - 1 + GAP_LANDING_TILES, "el hueco de las columnas %d-%d" % [gap_start, x - 1]])
			gap_start = -1
	for hazard in _level.get_node("Hazards").get_children():
		if hazard.name.begins_with("Spikes"):
			var s_start: int = int(hazard.position.x / TILE)
			var s_end: int = s_start + hazard.width_tiles - 1
			forbidden.append([s_start - SPIKE_RUN_UP_TILES, s_end + SPIKE_LANDING_TILES, "los pinchos %s" % hazard.name])

	var checked: int = 0
	for enemy in _enemies:
		# Solo los que patrullan el suelo (los de plataformas giran en los bordes).
		if enemy.position.y < ground_top - 20.0:
			continue
		checked += 1
		var reach: float = enemy.patrol_range_tiles * TILE + ENEMY_HALF_WIDTH
		var lo: int = int(floor((enemy.position.x - reach) / TILE))
		var hi: int = int(floor((enemy.position.x + reach) / TILE))
		for zone in forbidden:
			if hi >= zone[0] and lo <= zone[1]:
				_fail("%s patrulla las columnas %d-%d, cerca de %s" % [enemy.name, lo, hi, zone[2]])
	print("OK: revisada la ubicacion justa de %d enemigos de suelo" % checked)
	_next_step()


func _test_patrol() -> void:
	if _frames == 1:
		for enemy in _enemies:
			_start_y[enemy.name] = enemy.global_position.y
	elif _frames == 300:
		var all_ok: bool = true
		for enemy in _enemies:
			var limit: float = enemy.patrol_range_tiles * TILE + TILE
			var offset: float = absf(enemy.global_position.x - enemy.origin.x)
			var drop: float = absf(enemy.global_position.y - _start_y[enemy.name])
			if offset > limit or drop > 2.0 or not enemy.is_on_floor():
				_fail("%s se salio de su ruta o se cayo (desvio=%s, caida=%s)" % [enemy.name, offset, drop])
				all_ok = false
		if all_ok:
			print("OK: los %d enemigos patrullan sin salirse de su ruta ni caerse" % _enemies.size())
		_next_step()


func _test_stomp() -> void:
	if _frames == 1:
		_target = _level.get_node("Enemies/Walker1")
		_park_player()
	elif _frames == 5:
		_settle()
	elif _frames == 10:
		_min_velocity_y = 0.0
		_player.global_position = _target.global_position + Vector2(0, -40)
		_player.velocity = Vector2.ZERO
	elif _frames > 10 and _frames < 60:
		_min_velocity_y = minf(_min_velocity_y, _player.velocity.y)
	elif _frames == 60:
		var defeated: bool = not is_instance_valid(_target) or _target.state == _target.State.STOMPED
		var bounced: bool = _min_velocity_y < -100.0
		if defeated and bounced and _game_state.lives == 3 and _game_state.score == 100:
			print("OK: saltar encima derrota al enemigo, rebota, suma 100 puntos y no quita vidas")
		else:
			_fail("stomp: derrotado=%s, reboto=%s, vidas=%d, puntos=%d" % [defeated, bounced, _game_state.lives, _game_state.score])
	elif _frames == 120:
		if is_instance_valid(_target):
			_fail("el enemigo aplastado no desaparecio")
		_next_step()


func _test_side_damage() -> void:
	if _frames == 1:
		_target = _level.get_node("Enemies/Walker2")
		_park_player()
	elif _frames == 5:
		_settle()
	elif _frames == 10:
		# Al lado del enemigo, a la altura del suelo.
		_player.global_position = Vector2(_target.global_position.x - 14.0, 300.0)
		_player.velocity = Vector2.ZERO
	elif _frames == 40:
		var enemy_alive: bool = is_instance_valid(_target) and _target.state == _target.State.ACTIVE
		if _game_state.lives == 2 and _player.is_invulnerable() and enemy_alive:
			print("OK: tocar un enemigo de costado le hace dano al jugador")
		else:
			_fail("contacto lateral: vidas=%d, invulnerable=%s, enemigo vivo=%s" % [_game_state.lives, _player.is_invulnerable(), enemy_alive])
		_finish()


## Deja al jugador en el punto de inicio, lejos de cualquier peligro.
func _park_player() -> void:
	_player.global_position = _level.get_node("SpawnPoint").global_position
	_player.velocity = Vector2.ZERO


## Tras mover al jugador, reinicia vidas, puntaje e invulnerabilidad.
func _settle() -> void:
	_game_state.lives = 3
	_game_state.score = 0
	_player.reset_state()


func _next_step() -> void:
	_step += 1
	_frames = 0


func _fail(message: String) -> void:
	_failures.append(message)
	printerr("FALLO: " + message)


func _finish() -> void:
	if _failures.is_empty():
		print("RESULTADO: todas las pruebas de enemigos pasaron")
		quit(0)
	else:
		print("RESULTADO: fallaron %d prueba(s)" % _failures.size())
		quit(1)
