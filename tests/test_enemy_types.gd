extends SceneTree

## Pruebas de los mundos tematicos y de los enemigos nuevos (se ejecutan en CI).
## Uso: godot --headless --path . --script res://tests/test_enemy_types.gd
##
## 1. El 2-1 usa el mundo de lava: tiles, fondo y cielo propios, y lava en
##    todos sus huecos. El 2-2 usa el mundo del cielo.
## 2. Caer en la lava quita una vida y el jugador reaparece.
## 3. La bola de fuego sale de la lava, sube unos 3 tiles, vuelve a esconderse
##    y hace dano al tocarla.
## 4. El erizo no se puede pisar: caerle encima hace dano y el erizo sigue.
## 5. El saltarin salta, no se sale de su ruta ni se cae, y se puede pisar.
## 6. El murcielago vuela dentro de su ruta subiendo y bajando, y se puede pisar.

const LAVA_LEVEL: String = "res://scenes/levels/level_04.tscn"
const SKY_LEVEL: String = "res://scenes/levels/level_05.tscn"
const TILE: int = 16

var _game_state: Node
var _skins: Node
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
	_skins = root.get_node("SkinManager")
	_skins.set_skin(_skins.DEFAULT_SKIN)
	_open(LAVA_LEVEL)


func _open(path: String) -> void:
	if _level != null:
		_level.free()
	_game_state.reset()
	_level = load(path).instantiate()
	root.add_child(_level)
	current_scene = _level
	_player = _level.get_node("Player")


## Deja solo al enemigo pedido (los demas se quitan para que no molesten).
func _only_enemy(enemy_name: String) -> Node:
	var kept: Node = null
	for enemy in _level.get_node("Enemies").get_children():
		if enemy.name == enemy_name:
			kept = enemy
		else:
			enemy.free()
	return kept


func _process(_delta: float) -> bool:
	_frames += 1
	match _step:
		0: _test_lava_theme()
		1: _test_lava_kills()
		2: _test_fireball()
		3: _test_spiky()
		4: _test_hopper()
		5: _test_sky_theme_and_flyer()
	return false


func _test_lava_theme() -> void:
	if _frames == 2:
		var tiles_path: String = _level.get_node("Terrain").tile_set.resource_path
		var hills: Texture2D = _level.get_node("Background/Hills/Sprite").texture
		var lava_count: int = _level.lava_surfaces.size()
		var sky: Node = _level.get_node_or_null("Sky")
		var platform_texture: String = _skins.texture("platform").resource_path
		if _skins.theme == "lava" and tiles_path.ends_with("tileset_lava.tres") and hills.resource_path.ends_with("hills_lava.png") \
				and lava_count == _level.gaps.size() and sky != null and platform_texture.ends_with("platform_lava.png"):
			print("OK: el 2-1 usa el mundo de lava (tiles, plataformas, fondo y cielo) con lava en sus %d huecos" % lava_count)
		else:
			_fail("mundo de lava: tema=%s tiles=%s lava=%d" % [_skins.theme, tiles_path, lava_count])
		_next_step()


func _test_lava_kills() -> void:
	if _frames == 1:
		_only_enemy("")
		var gap: Vector2i = _level.gaps[0]
		_player.global_position = Vector2((gap.x + 2) * TILE + 8, _level.ground_row * TILE - 30)
		_player.velocity = Vector2.ZERO
		for hazard in _level.get_node("Hazards").get_children():
			if hazard.name.begins_with("Fireball"):
				hazard.free()
	elif _frames == 60:
		var spawn: Vector2 = _level.get_node("SpawnPoint").global_position
		if _game_state.lives == 2 and absf(_player.global_position.x - spawn.x) < 4.0:
			print("OK: caer en la lava quita una vida y el jugador reaparece")
		else:
			_fail("lava: vidas=%d, x=%.0f" % [_game_state.lives, _player.global_position.x])
		_next_step()


func _test_fireball() -> void:
	if _frames == 1:
		_open(LAVA_LEVEL)
		_only_enemy("")
		_data["fire"] = _level.get_node("Hazards/Fireball1")
		_data["top"] = INF
		_data["flew"] = false
		_data["landed"] = false
		_player.global_position = Vector2(8 * TILE, _level.ground_row * TILE - 20)
	var fire: Node2D = _data["fire"]
	if fire.is_flying:
		_data["flew"] = true
		_data["top"] = minf(_data["top"], fire.global_position.y)
	elif _data["flew"]:
		_data["landed"] = true
	if _data["landed"] and not _data.has("checked"):
		_data["checked"] = true
		var rise_tiles: float = (_level.ground_row * TILE - float(_data["top"])) / TILE
		if rise_tiles > 2.5 and rise_tiles < 3.5 and not fire.visible:
			print("OK: la bola de fuego sale de la lava, sube %.1f tiles y se vuelve a esconder" % rise_tiles)
		else:
			_fail("bola de fuego: subio %.1f tiles, visible=%s" % [rise_tiles, fire.visible])
		_data["lives_before"] = _game_state.lives
	if _data.has("checked") and fire.is_flying and not _data.has("hit_tried"):
		_data["hit_tried"] = true
		_player.global_position = fire.global_position + Vector2(0, -2)
		_player.velocity = Vector2.ZERO
	if _data.has("hit_tried") and not _data.has("hit_checked"):
		if _game_state.lives < int(_data["lives_before"]):
			_data["hit_checked"] = true
			print("OK: tocar la bola de fuego hace dano")
			_next_step()
	if _frames > 900:
		_fail("la bola de fuego no se comporto como se esperaba (subio=%s, golpe=%s)" % [_data["flew"], _data.has("hit_tried")])
		_next_step()


func _test_spiky() -> void:
	if _frames == 1:
		_open(LAVA_LEVEL)
		var spiky: Node = _only_enemy("Spiky1")
		_data = {"enemy": spiky}
		_player.global_position = spiky.global_position + Vector2(0, -34)
		_player.velocity = Vector2(0, 120)
	elif _frames == 30:
		var spiky: Node = _data["enemy"]
		var alive: bool = is_instance_valid(spiky) and spiky.state == spiky.State.ACTIVE
		if _game_state.lives == 2 and alive:
			print("OK: el erizo no se puede pisar: caerle encima hace dano y sigue caminando")
		else:
			_fail("erizo: vidas=%d, vivo=%s" % [_game_state.lives, alive])
		_next_step()


func _test_hopper() -> void:
	if _frames == 1:
		_open(LAVA_LEVEL)
		var hopper: Node = _only_enemy("Hopper1")
		_data = {"enemy": hopper, "start_y": hopper.global_position.y, "min_y": INF, "max_dx": 0.0, "max_y": -INF}
		_player.global_position = Vector2(8 * TILE, _level.ground_row * TILE - 20)
	var enemy: Node = _data["enemy"]
	if _frames < 420 and is_instance_valid(enemy):
		_data["min_y"] = minf(_data["min_y"], enemy.global_position.y)
		_data["max_y"] = maxf(_data["max_y"], enemy.global_position.y)
		_data["max_dx"] = maxf(_data["max_dx"], absf(enemy.global_position.x - enemy.origin.x))
	if _frames == 420:
		var jumped: bool = float(_data["start_y"]) - float(_data["min_y"]) > 12.0
		var stayed: bool = float(_data["max_dx"]) <= enemy.patrol_reach() and float(_data["max_y"]) <= float(_data["start_y"]) + 2.0
		if jumped and stayed:
			print("OK: el saltarin salta, no se sale de su ruta y no se cae")
		else:
			_fail("saltarin: salto=%s, dentro=%s (dx=%.0f)" % [jumped, stayed, _data["max_dx"]])
		_data["score"] = _game_state.score
		_data["dropped"] = false
	elif _frames > 420 and not _data["dropped"]:
		# Se espera a que este en el suelo y se lo deja quieto antes de soltar
		# al jugador encima (asi no depende del ritmo de cuadros).
		if enemy.is_on_floor():
			enemy.set("_timer", 99.0)
			_player.global_position = enemy.global_position + Vector2(0, -34)
			_player.velocity = Vector2(0, 160)
			_data["dropped"] = true
			_data["drop_frame"] = _frames
	elif _data.get("dropped", false):
		var defeated: bool = not is_instance_valid(enemy) or enemy.state == enemy.State.STOMPED
		if defeated or _frames > int(_data["drop_frame"]) + 120:
			if defeated and _game_state.score >= int(_data["score"]) + 100:
				print("OK: al saltarin se le puede caer encima para derrotarlo")
			else:
				_fail("pisar saltarin: derrotado=%s" % defeated)
			_next_step()


func _test_sky_theme_and_flyer() -> void:
	if _frames == 1:
		_open(SKY_LEVEL)
		var flyer: Node = _only_enemy("Flyer2")
		_data = {"enemy": flyer, "min_y": INF, "max_y": -INF, "max_dx": 0.0, "x0": flyer.global_position.x}
		var tiles_path: String = _level.get_node("Terrain").tile_set.resource_path
		if _skins.theme == "cielo" and tiles_path.ends_with("tileset_cielo.tres") and _level.lava_surfaces.is_empty():
			print("OK: el 2-2 usa el mundo del cielo, sin lava")
		else:
			_fail("mundo del cielo: tema=%s tiles=%s" % [_skins.theme, tiles_path])
		_player.global_position = Vector2(8 * TILE, _level.ground_row * TILE - 20)
	var enemy: Node = _data["enemy"]
	if _frames < 300 and is_instance_valid(enemy):
		_data["min_y"] = minf(_data["min_y"], enemy.global_position.y)
		_data["max_y"] = maxf(_data["max_y"], enemy.global_position.y)
		_data["max_dx"] = maxf(_data["max_dx"], absf(enemy.global_position.x - enemy.origin.x))
	if _frames == 300:
		var bobbed: bool = float(_data["max_y"]) - float(_data["min_y"]) > 10.0
		var moved: bool = float(_data["max_dx"]) > 8.0 and float(_data["max_dx"]) <= enemy.patrol_reach()
		if bobbed and moved:
			print("OK: el murcielago vuela dentro de su ruta subiendo y bajando")
		else:
			_fail("murcielago: sube y baja=%s, ruta=%s (dx=%.0f)" % [bobbed, moved, _data["max_dx"]])
		_data["score"] = _game_state.score
		# Se lo deja quieto antes de soltar al jugador encima.
		enemy.speed = 0.0
		enemy.bob_height = 0.0
		enemy.origin = enemy.global_position
		_player.global_position = enemy.global_position + Vector2(0, -30)
		_player.velocity = Vector2(0, 180)
	elif _frames > 300:
		var defeated: bool = not is_instance_valid(enemy) or enemy.state == enemy.State.STOMPED
		if defeated or _frames > 420:
			if defeated and _game_state.score >= int(_data["score"]) + 100 and _game_state.lives == 3:
				print("OK: al murcielago se le puede caer encima para derrotarlo")
			else:
				_fail("pisar murcielago: derrotado=%s" % defeated)
			_finish()


func _next_step() -> void:
	_step += 1
	_frames = 0


func _fail(message: String) -> void:
	_failures.append(message)
	printerr("FALLO: " + message)


func _finish() -> void:
	if _failures.is_empty():
		print("Todas las pruebas de mundos y enemigos pasaron.")
		quit(0)
	else:
		printerr("%d prueba(s) de mundos y enemigos fallaron." % _failures.size())
		quit(1)
