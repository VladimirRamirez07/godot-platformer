extends Node2D

## Nivel generico. La forma del nivel se define con datos exportados (editables
## desde el inspector): huecos, plataformas de un solo sentido, bloques de
## piedra (escaleras y torres), monedas, arbustos y la columna de la meta.
## Los obstaculos y enemigos se colocan como nodos en la escena.
##
## Tambien maneja la partida dentro del nivel: tiempo limite, vidas (caer al
## vacio, recibir dano o quedarse sin tiempo resta una vida), la llegada a la
## meta con su bonus y las pantallas de nivel completado y de game over.
##
## Cada nivel pertenece a un mundo tematico (theme): pradera, lava o cielo.
## El tema cambia los tiles, las plataformas, el cielo y el fondo; en el mundo
## de lava los huecos se llenan de lava animada.

signal completed
signal game_over

enum State { PLAYING, CLEARING, CLEARED, GAME_OVER }

const COIN_SCENE: PackedScene = preload("res://scenes/collectibles/coin.tscn")
const GOAL_SCENE: PackedScene = preload("res://scenes/props/goal.tscn")
const COMPLETE_SCENE: PackedScene = preload("res://scenes/ui/level_complete.tscn")
const GAME_OVER_SCENE: PackedScene = preload("res://scenes/ui/game_over.tscn")
const CARD_SCENE: PackedScene = preload("res://scenes/ui/level_card.tscn")

const SOURCE_ID: int = 0
const GRASS: Vector2i = Vector2i(0, 0)
const DIRT: Vector2i = Vector2i(1, 0)
const STONE: Vector2i = Vector2i(2, 0)
const PLATFORM: Vector2i = Vector2i(3, 0)

## Puntos por cada segundo que sobra al llegar a la meta.
const TIME_BONUS_PER_SECOND: int = 10
const TIME_COUNT_STEP: float = 0.015

@export_group("Nivel")
## Identificador del nivel (debe existir en Progress.LEVELS).
@export var level_id: String = "1-1"
@export var tile_size: int = 16
@export var level_tiles_wide: int = 120
@export var ground_row: int = 20
@export var time_limit: int = 300

@export_group("Forma")
## Huecos en el suelo: (columna inicial, columna final), ambas incluidas.
@export var gaps: Array[Vector2i] = []
## Plataformas de un solo sentido: (columna, tiles sobre el suelo, largo).
@export var platforms: Array[Vector3i] = []
## Bloques de piedra solidos: (columna, alto en tiles, ancho).
@export var blocks: Array[Vector3i] = []
## Monedas: (columna, tiles sobre el suelo).
@export var coin_spots: Array[Vector2i] = []
## Columnas con un arbusto decorativo sobre el suelo.
@export var bush_columns: Array[int] = []
## Columna de la meta; se le pone una base de piedra de 1 tile.
@export var goal_column: int = 118
## Pozas de agua: (columna inicial, columna final, profundidad en tiles).
## El suelo baja y la poza se llena de agua; el jugador nada adentro.
@export var pools: Array[Vector3i] = []
## En el nivel final la meta es el faro de la Cumbre en lugar de la bandera.
@export var goal_is_beacon: bool = false

@export_group("Mundo")
@export_enum("pradera", "lava", "cielo", "lago", "cumbre") var theme: String = "pradera"

## Cielo y fondos de cada mundo (la pradera usa el color de fondo del proyecto).
const THEMES: Dictionary = {
	"pradera": {"sky": [], "lava": false},
	"lava": {"sky": [Color(0.1, 0.04, 0.07), Color(0.48, 0.16, 0.11)], "lava": true},
	"cielo": {"sky": [Color(0.18, 0.37, 0.7), Color(0.66, 0.83, 0.96)], "lava": false},
	"lago": {"sky": [Color(0.23, 0.54, 0.72), Color(0.75, 0.91, 0.9)], "lava": false},
	"cumbre": {"sky": [Color(0.16, 0.12, 0.28), Color(0.88, 0.56, 0.48)], "lava": false},
}
const LAVA_FRAMES: Array[String] = [
	"res://assets/props/lava_0.png", "res://assets/props/lava_1.png", "res://assets/props/lava_2.png",
]
const LAVA_FRAME_TIME: float = 0.22
## Tema musical de cada mundo.
const THEME_MUSIC: Dictionary = {"pradera": "pradera", "lava": "lava", "cielo": "cielo", "lago": "lago", "cumbre": "cumbre"}

@onready var terrain: TileMapLayer = $Terrain
@onready var player: CharacterBody2D = $Player
@onready var spawn_point: Marker2D = $SpawnPoint
@onready var death_zone: Area2D = $DeathZone
@onready var coins_root: Node2D = $Coins
@onready var decor_root: Node2D = $Decor
@onready var hud: CanvasLayer = $HUD
@onready var pause_menu: CanvasLayer = $PauseMenu

var state: State = State.PLAYING
var time_left: float = 0.0
var goal: Node2D
var lava_surfaces: Array[Sprite2D] = []
var water_zones: Array[WaterZone] = []
var _lava_textures: Array[Texture2D] = []
var _lava_time: float = 0.0


func _enter_tree() -> void:
	# Antes de que los hijos (plataformas, pinchos) tomen sus texturas.
	SkinManager.set_theme(theme)


func _ready() -> void:
	get_tree().paused = false
	GameState.begin_level()
	terrain.tile_set = SkinManager.tileset()
	SkinManager.skin_changed.connect(_on_skin_changed)
	_build_level()
	_spawn_decor()
	_spawn_coins()
	_spawn_goal()
	_spawn_water()
	_apply_theme()
	_reset_player()
	_setup_camera_limits()
	_setup_death_zone()
	_build_bounds()
	time_left = time_limit
	Audio.play_music(THEME_MUSIC.get(theme, "pradera"))
	hud.set_world(level_id)
	hud.set_time(ceili(time_left))
	death_zone.body_entered.connect(_on_death_zone_body_entered)
	player.hurt.connect(_on_player_hurt)
	if SceneRouter.consume_level_card():
		var card: CanvasLayer = CARD_SCENE.instantiate()
		add_child(card)
		card.present(level_id)


func _process(delta: float) -> void:
	_animate_lava(delta)
	_update_camera_depth()
	if state != State.PLAYING:
		return
	time_left = maxf(time_left - delta, 0.0)
	hud.set_time(ceili(time_left))
	if time_left <= 0.0:
		# Se acabo el tiempo: se pierde una vida y se reinicia el reloj.
		Audio.play_sfx("fall")
		if not _lose_life():
			_reset_player()
			time_left = time_limit


# --- Construccion -----------------------------------------------------------

func is_gap_column(column: int) -> bool:
	for gap in gaps:
		if column >= gap.x and column <= gap.y:
			return true
	return false


func pool_at(column: int) -> Vector3i:
	for pool in pools:
		if column >= pool.x and column <= pool.y:
			return pool
	return Vector3i(-1, -1, 0)


## Profundidad de la poza mas honda (0 si no hay agua).
func max_pool_depth() -> int:
	var deepest: int = 0
	for pool in pools:
		deepest = maxi(deepest, pool.z)
	return deepest


func _build_level() -> void:
	# Suelo con tierra debajo, salvo en los huecos. Si hay pozas, la tierra
	# llega mas abajo para que el fondo y las paredes de la poza queden llenos.
	var bottom: int = ground_row + 2 + max_pool_depth()
	for x in range(0, level_tiles_wide):
		if is_gap_column(x):
			continue
		var top: int = ground_row + pool_at(x).z
		terrain.set_cell(Vector2i(x, top), SOURCE_ID, GRASS)
		for y in range(top + 1, bottom + 1):
			terrain.set_cell(Vector2i(x, y), SOURCE_ID, DIRT)
	# Plataformas de un solo sentido: se atraviesan desde abajo.
	for platform in platforms:
		for i in range(platform.z):
			terrain.set_cell(Vector2i(platform.x + i, ground_row - platform.y), SOURCE_ID, PLATFORM)
	# Bloques de piedra apoyados en el suelo.
	for block in blocks:
		_stone_block(block.x, block.y, block.z)


func _stone_block(column: int, height: int, width: int) -> void:
	for dx in range(width):
		for h in range(1, height + 1):
			terrain.set_cell(Vector2i(column + dx, ground_row - h), SOURCE_ID, STONE)


func _spawn_decor() -> void:
	# Arbustos decorativos sobre el suelo (sin colision).
	for column in bush_columns:
		var bush: Sprite2D = Sprite2D.new()
		bush.texture = SkinManager.texture("bush")
		bush.position = Vector2(column * tile_size + tile_size / 2.0, (ground_row - 1) * tile_size + tile_size / 2.0)
		decor_root.add_child(bush)


func _spawn_coins() -> void:
	var half: float = tile_size / 2.0
	for spot in coin_spots:
		var coin: Node2D = COIN_SCENE.instantiate()
		coin.position = Vector2(spot.x * tile_size + half, (ground_row - spot.y) * tile_size + half)
		coins_root.add_child(coin)


func _spawn_goal() -> void:
	_stone_block(goal_column, 1, 1)
	goal = GOAL_SCENE.instantiate()
	goal.beacon_mode = goal_is_beacon
	goal.position = Vector2(goal_column * tile_size + tile_size / 2.0, (ground_row - 1) * tile_size)
	add_child(goal)
	goal.reached.connect(_on_goal_reached)


func _spawn_water() -> void:
	for pool in pools:
		var zone: WaterZone = WaterZone.new()
		zone.name = "Water%d" % pool.x
		var top: float = ground_row * tile_size + 4.0
		var rect: Rect2 = Rect2(pool.x * tile_size, top, (pool.y - pool.x + 1) * tile_size, (ground_row + pool.z) * tile_size - top)
		add_child(zone)
		zone.setup(rect)
		water_zones.append(zone)


func _setup_camera_limits() -> void:
	var camera: Camera2D = player.get_node_or_null("Camera2D")
	if camera == null:
		return
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = level_tiles_wide * tile_size
	camera.limit_bottom = (ground_row + 3) * tile_size
	# Con pozas, la camara baja suavemente solo mientras el jugador esta abajo.
	camera.limit_smoothed = true


## Limite inferior de la camara: en tierra se ve como siempre; bajo el agua
## baja hasta el fondo de la poza para ver por donde se nada.
func _update_camera_depth() -> void:
	if pools.is_empty():
		return
	var camera: Camera2D = player.get_node_or_null("Camera2D")
	if camera == null:
		return
	var below_ground: bool = player.global_position.y > ground_row * tile_size + 8.0
	var rows: int = 3 + (max_pool_depth() if below_ground or player.is_swimming() else 0)
	camera.limit_bottom = (ground_row + rows) * tile_size


## Paredes invisibles en los bordes izquierdo y derecho del nivel, para que
## no se pueda salir caminando (por ejemplo, pasando de largo la meta).
func _build_bounds() -> void:
	var bounds: StaticBody2D = StaticBody2D.new()
	bounds.name = "Bounds"
	var height: float = (ground_row + 6 + max_pool_depth()) * tile_size
	for x in [0.0, float(level_tiles_wide * tile_size)]:
		var shape: RectangleShape2D = RectangleShape2D.new()
		shape.size = Vector2(16, height + 400.0)
		var wall: CollisionShape2D = CollisionShape2D.new()
		wall.shape = shape
		wall.position = Vector2(x + (-8.0 if x == 0.0 else 8.0), height / 2.0 - 200.0)
		bounds.add_child(wall)
	add_child(bounds)


func _setup_death_zone() -> void:
	# La zona de caida cubre todo el ancho del nivel, debajo del suelo.
	var width: float = level_tiles_wide * tile_size + 400.0
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = Vector2(width, 200.0)
	death_zone.get_node("CollisionShape2D").shape = shape
	death_zone.position = Vector2(level_tiles_wide * tile_size / 2.0, (ground_row + 9 + max_pool_depth()) * tile_size)


# --- Mundo tematico ------------------------------------------------------------------

func _apply_theme() -> void:
	var data: Dictionary = THEMES.get(theme, THEMES["pradera"])
	var background: Node = get_node_or_null("Background")
	if background != null and theme != "pradera":
		for layer_name in ["Clouds", "Hills"]:
			var sprite: Sprite2D = background.get_node_or_null(layer_name + "/Sprite")
			var path: String = "res://assets/backgrounds/%s_%s.png" % [layer_name.to_lower(), theme]
			if sprite != null and ResourceLoader.exists(path):
				sprite.texture = load(path)
		# En el cielo, el mar de nubes queda mas abajo que el suelo: asi se ve
		# que los huecos son vacio y no un piso.
		var hills_sprite: Sprite2D = background.get_node_or_null("Hills/Sprite")
		if theme == "cielo" and hills_sprite != null:
			hills_sprite.position.y += 56.0
			hills_sprite.modulate = Color(1, 1, 1, 0.85)
	if not data["sky"].is_empty():
		_add_sky(data["sky"][0], data["sky"][1])
	if data["lava"]:
		_fill_gaps_with_lava()


func _add_sky(top: Color, bottom: Color) -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	layer.name = "Sky"
	layer.layer = -100
	var gradient: Gradient = Gradient.new()
	gradient.set_color(0, top)
	gradient.set_color(1, bottom)
	var texture: GradientTexture2D = GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill_from = Vector2(0, 0)
	texture.fill_to = Vector2(0, 1)
	var rect: TextureRect = TextureRect.new()
	rect.texture = texture
	rect.size = Vector2(640, 360)
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	layer.add_child(rect)
	add_child(layer)


## Pone lava animada en cada hueco y una zona que quita una vida al tocarla.
func _fill_gaps_with_lava() -> void:
	for path in LAVA_FRAMES:
		_lava_textures.append(load(path))
	var surface_y: float = ground_row * tile_size + 6.0
	for gap in gaps:
		var width: float = (gap.y - gap.x + 1) * tile_size
		var left: float = gap.x * tile_size
		var surface: Sprite2D = Sprite2D.new()
		surface.name = "Lava%d" % gap.x
		surface.texture = _lava_textures[0]
		surface.centered = false
		surface.region_enabled = true
		surface.region_rect = Rect2(0, 0, width, tile_size)
		surface.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		surface.position = Vector2(left, surface_y)
		add_child(surface)
		lava_surfaces.append(surface)
		var depth: ColorRect = ColorRect.new()
		depth.color = Color(0.43, 0.09, 0.1)
		depth.position = Vector2(left, surface_y + tile_size)
		depth.size = Vector2(width, tile_size * 4)
		add_child(depth)
		var kill: Area2D = Area2D.new()
		kill.name = "LavaKill%d" % gap.x
		kill.collision_layer = 0
		kill.collision_mask = 1
		var shape: RectangleShape2D = RectangleShape2D.new()
		shape.size = Vector2(width, tile_size)
		var collision: CollisionShape2D = CollisionShape2D.new()
		collision.shape = shape
		collision.position = Vector2(left + width / 2.0, surface_y + tile_size)
		kill.add_child(collision)
		kill.body_entered.connect(_on_death_zone_body_entered)
		add_child(kill)


func _animate_lava(delta: float) -> void:
	if lava_surfaces.is_empty():
		return
	_lava_time += delta
	var frame: int = int(_lava_time / LAVA_FRAME_TIME) % _lava_textures.size()
	for surface in lava_surfaces:
		surface.texture = _lava_textures[frame]


func _on_skin_changed(_skin_id: String) -> void:
	terrain.tile_set = SkinManager.tileset()
	for bush in decor_root.get_children():
		bush.texture = SkinManager.texture("bush")


# --- Vidas -------------------------------------------------------------------

func _reset_player() -> void:
	player.global_position = spawn_point.global_position
	player.reset_state()


## Resta una vida. Devuelve true si se acabaron (y ya se mostro el game over).
func _lose_life() -> bool:
	if state != State.PLAYING:
		return false
	GameState.lose_life()
	if GameState.is_game_over():
		_show_game_over()
		return true
	return false


func _on_death_zone_body_entered(body: Node2D) -> void:
	if body != player or state != State.PLAYING:
		return
	Audio.play_sfx("fall")
	if not _lose_life():
		_reset_player()


func _on_player_hurt() -> void:
	# El jugador ya recibio el retroceso; solo se descuenta la vida.
	_lose_life()


func _show_game_over() -> void:
	state = State.GAME_OVER
	pause_menu.enabled = false
	Audio.play_jingle("gameover")
	var screen: CanvasLayer = GAME_OVER_SCENE.instantiate()
	add_child(screen)
	get_tree().paused = true
	game_over.emit()


# --- Meta ----------------------------------------------------------------------

func _on_goal_reached(bonus: int) -> void:
	if state != State.PLAYING:
		return
	state = State.CLEARING
	pause_menu.enabled = false
	player.controls_enabled = false
	GameState.add_score(bonus)
	Audio.stop_music(0.3)
	Audio.play_sfx("beacon" if goal_is_beacon else "flag")
	await goal.flag_lowered
	# El tiempo que sobra se convierte en puntos, segundo a segundo.
	var seconds: int = ceili(time_left)
	var time_bonus: int = seconds * TIME_BONUS_PER_SECOND
	while seconds > 0:
		var step: int = mini(seconds, 3)
		seconds -= step
		GameState.add_score(step * TIME_BONUS_PER_SECOND)
		hud.set_time(seconds)
		await get_tree().create_timer(TIME_COUNT_STEP).timeout
	state = State.CLEARED
	var is_record: bool = Progress.record_completion(level_id, GameState.level_score(), GameState.level_coins(), ceili(time_left))
	Audio.play_jingle("clear")
	var screen: CanvasLayer = COMPLETE_SCENE.instantiate()
	add_child(screen)
	screen.show_results({
		"level_id": level_id,
		"coins": GameState.level_coins(),
		"flag_bonus": bonus,
		"beacon": goal_is_beacon,
		"time_bonus": time_bonus,
		"score": GameState.level_score(),
		"record": is_record,
		"next_path": Progress.next_level_path(level_id),
	})
	get_tree().paused = true
	completed.emit()
