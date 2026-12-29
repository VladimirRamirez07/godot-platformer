extends Node2D

## Nivel generico. La forma del nivel se define con datos exportados (editables
## desde el inspector): huecos, plataformas de un solo sentido, bloques de
## piedra (escaleras y torres), monedas, arbustos y la columna de la meta.
## Los obstaculos y enemigos se colocan como nodos en la escena.
##
## Tambien maneja la partida dentro del nivel: tiempo limite, vidas (caer al
## vacio, recibir dano o quedarse sin tiempo resta una vida), la llegada a la
## meta con su bonus y las pantallas de nivel completado y de game over.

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


func _ready() -> void:
	get_tree().paused = false
	GameState.begin_level()
	terrain.tile_set = SkinManager.tileset()
	SkinManager.skin_changed.connect(_on_skin_changed)
	_build_level()
	_spawn_decor()
	_spawn_coins()
	_spawn_goal()
	_reset_player()
	_setup_camera_limits()
	_setup_death_zone()
	time_left = time_limit
	hud.set_world(level_id)
	hud.set_time(ceili(time_left))
	death_zone.body_entered.connect(_on_death_zone_body_entered)
	player.hurt.connect(_on_player_hurt)
	if SceneRouter.consume_level_card():
		var card: CanvasLayer = CARD_SCENE.instantiate()
		add_child(card)
		card.present(level_id)


func _process(delta: float) -> void:
	if state != State.PLAYING:
		return
	time_left = maxf(time_left - delta, 0.0)
	hud.set_time(ceili(time_left))
	if time_left <= 0.0:
		# Se acabo el tiempo: se pierde una vida y se reinicia el reloj.
		if not _lose_life():
			_reset_player()
			time_left = time_limit


# --- Construccion -----------------------------------------------------------

func is_gap_column(column: int) -> bool:
	for gap in gaps:
		if column >= gap.x and column <= gap.y:
			return true
	return false


func _build_level() -> void:
	# Suelo con tierra debajo, salvo en los huecos.
	for x in range(0, level_tiles_wide):
		if is_gap_column(x):
			continue
		terrain.set_cell(Vector2i(x, ground_row), SOURCE_ID, GRASS)
		terrain.set_cell(Vector2i(x, ground_row + 1), SOURCE_ID, DIRT)
		terrain.set_cell(Vector2i(x, ground_row + 2), SOURCE_ID, DIRT)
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
	goal.position = Vector2(goal_column * tile_size + tile_size / 2.0, (ground_row - 1) * tile_size)
	add_child(goal)
	goal.reached.connect(_on_goal_reached)


func _setup_camera_limits() -> void:
	var camera: Camera2D = player.get_node_or_null("Camera2D")
	if camera == null:
		return
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = level_tiles_wide * tile_size
	camera.limit_bottom = (ground_row + 3) * tile_size


func _setup_death_zone() -> void:
	# La zona de caida cubre todo el ancho del nivel, debajo del suelo.
	var width: float = level_tiles_wide * tile_size + 400.0
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = Vector2(width, 200.0)
	death_zone.get_node("CollisionShape2D").shape = shape
	death_zone.position = Vector2(level_tiles_wide * tile_size / 2.0, (ground_row + 9) * tile_size)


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
	if not _lose_life():
		_reset_player()


func _on_player_hurt() -> void:
	# El jugador ya recibio el retroceso; solo se descuenta la vida.
	_lose_life()


func _show_game_over() -> void:
	state = State.GAME_OVER
	pause_menu.enabled = false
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
	var screen: CanvasLayer = COMPLETE_SCENE.instantiate()
	add_child(screen)
	screen.show_results({
		"level_id": level_id,
		"coins": GameState.level_coins(),
		"flag_bonus": bonus,
		"time_bonus": time_bonus,
		"score": GameState.level_score(),
		"record": is_record,
		"next_path": Progress.next_level_path(level_id),
	})
	get_tree().paused = true
	completed.emit()
