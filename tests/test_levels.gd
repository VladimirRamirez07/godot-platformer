extends SceneTree

## Pruebas de diseno de TODOS los niveles (se ejecutan en CI).
## Uso: godot --headless --path . --script res://tests/test_levels.gd
##
## Para cada nivel de Progress.LEVELS:
## 1. Alcanzabilidad: se arma un grafo de superficies donde pararse (suelo,
##    plataformas, bloques, plataformas moviles y que se desmoronan) y se une
##    cada par de superficies si el salto real del jugador (con su velocidad,
##    fuerza de salto y gravedad, y un margen de seguridad) llega de una a otra
##    sin atravesar bloques solidos mas altos que el camino. En las pozas el
##    agua conecta la superficie con el fondo (se nada), y desde el agua se
##    sale con un salto mas debil.
##    Desde el punto de inicio tienen que poder alcanzarse la meta y TODAS las
##    monedas.
## 2. Pinchos justos: suelo para tomar impulso antes y para aterrizar despues,
##    y ninguna plataforma encima o muy cerca.
## 3. Enemigos justos: la patrulla de los del suelo no toca el inicio, ni la
##    zona de impulso o aterrizaje de un hueco o de unos pinchos.
## 4. La meta existe, tiene base y el nivel la incluye.
## 5. Las bolas de fuego salen de un hueco con lava y no debajo de una
##    plataforma (no pueden golpear a alguien parado encima sin aviso).
## 6. El nivel tiene paredes en los bordes (no se sale caminando) y la zona de
##    la meta llega mas alto que el salto mas alto posible desde la escalera.

const TILE: int = 16
const SAFETY: float = 0.85
const RISE_MARGIN: float = 0.9
const COIN_REACH_TILES: int = 6
const COIN_SIDE_TILES: int = 3
const SPIKE_RUN_UP_TILES: int = 4
const SPIKE_LANDING_TILES: int = 6
const PLATFORM_CLEARANCE_TILES: int = 2
const SPAWN_CLEARANCE_TILES: int = 6
const GAP_RUN_UP_TILES: int = 4
const GAP_LANDING_TILES: int = 5
const PLATFORM_ATLAS: Vector2i = Vector2i(3, 0)
## Desde el agua: cuanto se puede subir y cuantos tiles se avanza al salir.
const WATER_EXIT_RISE_TILES: int = 2
const WATER_EXIT_GAP_TILES: int = 3

var _failures: Array[String] = []
var _index: int = 0
var _level: Node
var _frames: int = 0
var _physics: Dictionary = {}
## Fila mas alta con un bloque solido (no plataformas de un solo sentido) por columna.
var _column_top: Dictionary = {}


func _initialize() -> void:
	root.get_node("Settings").save_enabled = false
	root.get_node("Settings").set_language("es")
	root.get_node("Progress").save_enabled = false
	var player: Node = load("res://scenes/player/player.tscn").instantiate()
	_physics = {
		"speed": player.speed,
		"jump": -player.jump_velocity,
		"g_up": player.gravity_up,
		"g_down": player.gravity_down,
	}
	player.free()


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames == 1:
		var levels: Array = root.get_node("Progress").LEVELS
		if _index >= levels.size():
			_finish()
			return false
		_level = load(levels[_index]["path"]).instantiate()
		root.add_child(_level)
		# Se revisa enseguida, con los enemigos y plataformas en su posicion inicial.
		_check_level()
	elif _frames == 3:
		_level.queue_free()
		_index += 1
		_frames = 0
	return false


func _check_level() -> void:
	var id: String = _level.level_id
	var before: int = _failures.size()
	var segments: Array[Dictionary] = _build_segments()
	var reached: Array[int] = _reachable(segments)
	_check_goal(id, segments, reached)
	_check_coins(id, segments, reached)
	_check_spikes(id)
	_check_enemies(id)
	_check_fireballs(id)
	_check_bounds_and_goal(id)
	if _failures.size() == before:
		print("OK: %s es justo y alcanzable (%d superficies, meta y %d monedas alcanzables)" % [id, segments.size(), _level.coin_spots.size()])


# --- Superficies ---------------------------------------------------------------

func _spike_columns() -> Dictionary:
	var columns: Dictionary = {}
	for hazard in _level.get_node("Hazards").get_children():
		if hazard.name.begins_with("Spikes"):
			var start: int = int(hazard.position.x / TILE)
			for c in range(start, start + hazard.width_tiles):
				columns[c] = true
	return columns


func _build_segments() -> Array[Dictionary]:
	var terrain: TileMapLayer = _level.get_node("Terrain")
	var spikes: Dictionary = _spike_columns()
	var segments: Array[Dictionary] = []
	var g: int = _level.ground_row
	var depth: int = _level.max_pool_depth()
	_column_top.clear()
	for x in range(_level.level_tiles_wide):
		for row in range(g - 14, g + 3 + depth):
			var cell: int = terrain.get_cell_source_id(Vector2i(x, row))
			if cell != -1 and terrain.get_cell_atlas_coords(Vector2i(x, row)) != PLATFORM_ATLAS:
				_column_top[x] = row
				break
	for row in range(g - 14, g + 1 + depth):
		var open: Dictionary = {}
		for x in range(-1, _level.level_tiles_wide + 1):
			var standable: bool = x >= 0 and x < _level.level_tiles_wide \
				and terrain.get_cell_source_id(Vector2i(x, row)) != -1 \
				and terrain.get_cell_source_id(Vector2i(x, row - 1)) == -1 \
				and not (row == g and spikes.has(x))
			if standable and open.is_empty():
				open = {"row": row, "x0": x, "x1": x, "group": -1, "water": false}
			elif standable:
				open["x1"] = x
			elif not open.is_empty():
				segments.append(open)
				open = {}
	# Pozas: la superficie del agua es una "superficie" mas, unida al fondo.
	var group: int = 0
	for pool in _level.pools:
		group += 1
		for seg in segments:
			if seg["row"] > g and seg["x0"] >= pool.x and seg["x1"] <= pool.y:
				seg["group"] = group
		segments.append({"row": g, "x0": pool.x, "x1": pool.y, "group": group, "water": true, "pool": pool})
	# Plataformas moviles (muestras a lo largo del recorrido, unidas entre si)
	# y plataformas que se desmoronan.
	for hazard in _level.get_node("Hazards").get_children():
		if hazard.name.begins_with("MovingPlatform"):
			group += 1
			for t in [0.0, 0.5, 1.0]:
				segments.append(_platform_segment(hazard, hazard.position + hazard.travel * t, group))
		elif hazard.name.begins_with("Crumbling"):
			segments.append(_platform_segment(hazard, hazard.position, -1))
	return segments


func _platform_segment(hazard: Node2D, pos: Vector2, group: int) -> Dictionary:
	var half: float = hazard.width_tiles * TILE / 2.0
	var x0: int = int(floor((pos.x - half) / TILE))
	return {"row": int(round((pos.y - 4.0) / TILE)), "x0": x0, "x1": x0 + hazard.width_tiles - 1, "group": group, "water": false}


## Distancia horizontal maxima (en tiles libres entre bordes) para un salto que
## termina dy tiles mas arriba (dy negativo = mas abajo). -1 si no llega.
func _max_gap_tiles(dy: int) -> int:
	var h_max: float = _physics["jump"] * _physics["jump"] / (2.0 * _physics["g_up"])
	var rise: float = dy * TILE
	if rise > h_max * RISE_MARGIN:
		return -1
	var t_up: float = _physics["jump"] / _physics["g_up"]
	var t_down: float = sqrt(2.0 * (h_max - rise) / _physics["g_down"])
	return int(floor(_physics["speed"] * (t_up + t_down) * SAFETY / TILE))


func _can_reach(a: Dictionary, b: Dictionary) -> bool:
	if a["group"] != -1 and a["group"] == b["group"]:
		return true
	var gap: int = maxi(b["x0"] - a["x1"] - 1, a["x0"] - b["x1"] - 1)
	var limit: int = _max_gap_tiles(a["row"] - b["row"])
	if a["water"]:
		# Saliendo del agua el salto es mas corto.
		limit = WATER_EXIT_GAP_TILES if a["row"] - b["row"] <= WATER_EXIT_RISE_TILES else -1
	if limit < 0 or gap > limit:
		return false
	# Un bloque solido en medio, mas alto que la menor de las dos superficies,
	# corta el salto (no se puede atravesar una torre).
	var lowest_row: int = mini(a["row"], b["row"])
	var from_x: int = mini(a["x1"], b["x1"]) + 1
	var to_x: int = maxi(a["x0"], b["x0"]) - 1
	for x in range(from_x, to_x + 1):
		if _column_top.has(x) and _column_top[x] < lowest_row:
			return false
	return true


func _reachable(segments: Array[Dictionary]) -> Array[int]:
	var spawn_col: int = int(_level.get_node("SpawnPoint").position.x / TILE)
	var start: int = -1
	for i in range(segments.size()):
		var s: Dictionary = segments[i]
		if s["row"] == _level.ground_row and spawn_col >= s["x0"] and spawn_col <= s["x1"]:
			start = i
	if start == -1:
		_fail("%s: el punto de inicio no tiene suelo" % _level.level_id)
		return []
	var reached: Array[int] = [start]
	var queue: Array[int] = [start]
	while not queue.is_empty():
		var current: int = queue.pop_front()
		for j in range(segments.size()):
			if not reached.has(j) and _can_reach(segments[current], segments[j]):
				reached.append(j)
				queue.append(j)
	return reached


# --- Reglas --------------------------------------------------------------------

func _check_goal(id: String, segments: Array[Dictionary], reached: Array[int]) -> void:
	var goal_col: int = _level.goal_column
	if _level.goal == null or goal_col >= _level.level_tiles_wide - 2:
		_fail("%s: la meta no existe o esta pegada al borde del nivel" % id)
		return
	for i in reached:
		var s: Dictionary = segments[i]
		if s["x0"] <= goal_col - 1 and s["x1"] >= goal_col - 1:
			return
	_fail("%s: la meta (columna %d) no se puede alcanzar desde el inicio" % [id, goal_col])


func _check_coins(id: String, segments: Array[Dictionary], reached: Array[int]) -> void:
	for spot in _level.coin_spots:
		var row: int = _level.ground_row - spot.y
		var ok: bool = false
		# Monedas bajo el agua: basta con llegar a la poza (se nada hasta ellas).
		for i in reached:
			var w: Dictionary = segments[i]
			if w["water"] and spot.x >= w["pool"].x and spot.x <= w["pool"].y and row >= _level.ground_row and row < _level.ground_row + w["pool"].z:
				ok = true
		for i in reached:
			if ok:
				break
			var s: Dictionary = segments[i]
			var height: int = s["row"] - row
			if height >= 1 and height <= COIN_REACH_TILES and spot.x >= s["x0"] - COIN_SIDE_TILES and spot.x <= s["x1"] + COIN_SIDE_TILES:
				ok = true
				break
		if not ok:
			_fail("%s: la moneda en (%d, %d) no se puede alcanzar" % [id, spot.x, spot.y])


func _check_spikes(id: String) -> void:
	var terrain: TileMapLayer = _level.get_node("Terrain")
	var g: int = _level.ground_row
	for spike in _level.get_node("Hazards").get_children():
		if not spike.name.begins_with("Spikes"):
			continue
		var start: int = int(spike.position.x / TILE)
		var finish: int = start + spike.width_tiles - 1
		for x in range(start - SPIKE_RUN_UP_TILES, finish + SPIKE_LANDING_TILES + 1):
			var solid_ground: bool = terrain.get_cell_source_id(Vector2i(x, g)) != -1 and terrain.get_cell_source_id(Vector2i(x, g - 1)) == -1
			if not solid_ground:
				_fail("%s: %s no deja suelo libre para impulso y aterrizaje (columna %d)" % [id, spike.name, x])
				break
		var lo: int = start - PLATFORM_CLEARANCE_TILES
		var hi: int = finish + PLATFORM_CLEARANCE_TILES
		for x in range(lo, hi + 1):
			for y in range(g - 10, g):
				if terrain.get_cell_atlas_coords(Vector2i(x, y)) == PLATFORM_ATLAS:
					_fail("%s: %s tiene una plataforma encima o muy cerca (columna %d)" % [id, spike.name, x])
		for hazard in _level.get_node("Hazards").get_children():
			if hazard.name.begins_with("Crumbling") or hazard.name.begins_with("MovingPlatform"):
				var half: float = hazard.width_tiles * TILE / 2.0
				var travel: Vector2 = hazard.travel if hazard.name.begins_with("MovingPlatform") else Vector2.ZERO
				var h_lo: int = int((minf(hazard.position.x, hazard.position.x + travel.x) - half) / TILE)
				var h_hi: int = int((maxf(hazard.position.x, hazard.position.x + travel.x) + half - 1.0) / TILE)
				if h_hi >= lo and h_lo <= hi:
					_fail("%s: %s tiene la plataforma %s encima o muy cerca" % [id, spike.name, hazard.name])


func _check_enemies(id: String) -> void:
	var terrain: TileMapLayer = _level.get_node("Terrain")
	var g: int = _level.ground_row
	var spawn_tile: int = int(_level.get_node("SpawnPoint").position.x / TILE)
	var forbidden: Array = [[0, spawn_tile + SPAWN_CLEARANCE_TILES, "el inicio"]]
	var gap_start: int = -1
	for x in range(0, _level.level_tiles_wide + 1):
		var has_ground: bool = x < _level.level_tiles_wide and terrain.get_cell_source_id(Vector2i(x, g)) != -1
		if not has_ground and gap_start == -1:
			gap_start = x
		elif has_ground and gap_start != -1:
			forbidden.append([gap_start - GAP_RUN_UP_TILES, x - 1 + GAP_LANDING_TILES, "el hueco %d-%d" % [gap_start, x - 1]])
			gap_start = -1
	for hazard in _level.get_node("Hazards").get_children():
		if hazard.name.begins_with("Spikes"):
			var s0: int = int(hazard.position.x / TILE)
			forbidden.append([s0 - SPIKE_RUN_UP_TILES, s0 + hazard.width_tiles - 1 + SPIKE_LANDING_TILES, hazard.name])
	for enemy in _level.get_node("Enemies").get_children():
		# Los voladores no necesitan suelo ni siguen las reglas del suelo.
		if not enemy.needs_ground:
			continue
		var column: int = int(enemy.position.x / TILE)
		var feet_row: int = int(round((enemy.position.y + 7.0) / TILE))
		if terrain.get_cell_source_id(Vector2i(column, feet_row)) == -1:
			_fail("%s: %s no esta apoyado en una superficie" % [id, enemy.name])
		if enemy.position.y < g * TILE - 20.0:
			continue
		var reach: float = enemy.patrol_reach()
		var lo: int = int(floor((enemy.position.x - reach) / TILE))
		var hi: int = int(floor((enemy.position.x + reach) / TILE))
		for zone in forbidden:
			if hi >= zone[0] and lo <= zone[1]:
				_fail("%s: %s patrulla las columnas %d-%d, cerca de %s" % [id, enemy.name, lo, hi, zone[2]])


func _check_bounds_and_goal(id: String) -> void:
	var bounds: Node = _level.get_node_or_null("Bounds")
	var right_edge: float = _level.level_tiles_wide * TILE
	var has_right: bool = false
	if bounds != null:
		for wall in bounds.get_children():
			if absf(wall.position.x - (right_edge + 8.0)) < 1.0:
				has_right = true
	if not has_right:
		_fail("%s: falta la pared invisible del borde derecho" % id)
	# Lo mas alto que llegan los pies saltando desde lo mas alto cerca de la meta.
	var goal_col: int = _level.goal_column
	var highest_row: int = _level.ground_row
	for x in range(goal_col - 8, goal_col):
		if _column_top.has(x):
			highest_row = mini(highest_row, _column_top[x])
	var h_max: float = _physics["jump"] * _physics["jump"] / (2.0 * _physics["g_up"])
	var feet_top: float = highest_row * TILE - h_max
	var shape: CollisionShape2D = _level.goal.get_node("Hitbox/CollisionShape2D")
	var zone_top: float = _level.goal.global_position.y + shape.position.y - shape.shape.size.y / 2.0
	# El cuerpo del jugador mide 24 px: si sus pies pasan por encima de la zona, se la salta.
	if zone_top > feet_top - 24.0:
		_fail("%s: se puede saltar por encima de la meta (zona hasta y=%.0f, pies hasta y=%.0f)" % [id, zone_top, feet_top])


func _check_fireballs(id: String) -> void:
	var terrain: TileMapLayer = _level.get_node("Terrain")
	for hazard in _level.get_node("Hazards").get_children():
		if not hazard.name.begins_with("Fireball"):
			continue
		var column: int = int(hazard.position.x / TILE)
		if _level.theme != "lava" or not _level.is_gap_column(column):
			_fail("%s: %s no sale de un hueco con lava" % [id, hazard.name])
		for y in range(_level.ground_row - 6, _level.ground_row):
			if terrain.get_cell_source_id(Vector2i(column, y)) != -1:
				_fail("%s: %s esta debajo de una plataforma" % [id, hazard.name])
				break


func _fail(message: String) -> void:
	_failures.append(message)
	printerr("FALLO: " + message)


func _finish() -> void:
	if _failures.is_empty():
		print("Todas las pruebas de niveles pasaron.")
		quit(0)
	else:
		printerr("%d problema(s) de diseno en los niveles." % _failures.size())
		quit(1)
