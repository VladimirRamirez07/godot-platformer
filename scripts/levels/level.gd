extends Node2D

## Construye el nivel con tiles por codigo, configura los limites de la
## camara segun el tamano del nivel y reaparece al jugador si cae al vacio.

@export var tile_size: int = 16
@export var level_tiles_wide: int = 120
@export var ground_row: int = 20

@onready var terrain: TileMapLayer = $Terrain
@onready var player: CharacterBody2D = $Player
@onready var spawn_point: Marker2D = $SpawnPoint
@onready var death_zone: Area2D = $DeathZone

const SOURCE_ID: int = 0
const GRASS: Vector2i = Vector2i(0, 0)
const DIRT: Vector2i = Vector2i(1, 0)
const STONE: Vector2i = Vector2i(2, 0)


func _ready() -> void:
	_build_level()
	_reset_player()
	_setup_camera_limits()
	death_zone.body_entered.connect(_on_death_zone_body_entered)


func _build_level() -> void:
	# Columnas sin suelo (vacios para caer).
	var gap_columns: Dictionary = {}
	for c in range(25, 29):
		gap_columns[c] = true
	for c in range(60, 64):
		gap_columns[c] = true

	# Suelo con tierra debajo.
	for x in range(0, level_tiles_wide):
		if gap_columns.has(x):
			continue
		terrain.set_cell(Vector2i(x, ground_row), SOURCE_ID, GRASS)
		terrain.set_cell(Vector2i(x, ground_row + 1), SOURCE_ID, DIRT)
		terrain.set_cell(Vector2i(x, ground_row + 2), SOURCE_ID, DIRT)

	# Plataformas flotantes.
	_platform(14, ground_row - 4, 4)
	_platform(34, ground_row - 5, 5)
	_platform(50, ground_row - 3, 3)
	_platform(72, ground_row - 6, 4)
	_platform(92, ground_row - 4, 6)

	# Paredes de piedra en los extremos.
	for y in range(ground_row - 10, ground_row + 3):
		terrain.set_cell(Vector2i(0, y), SOURCE_ID, STONE)
		terrain.set_cell(Vector2i(level_tiles_wide - 1, y), SOURCE_ID, STONE)


func _platform(start_x: int, y: int, length: int) -> void:
	for i in range(length):
		terrain.set_cell(Vector2i(start_x + i, y), SOURCE_ID, GRASS)


func _setup_camera_limits() -> void:
	var camera: Camera2D = player.get_node_or_null("Camera2D")
	if camera == null:
		return
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = level_tiles_wide * tile_size
	camera.limit_bottom = (ground_row + 3) * tile_size


func _reset_player() -> void:
	player.global_position = spawn_point.global_position
	player.velocity = Vector2.ZERO


func _on_death_zone_body_entered(body: Node2D) -> void:
	if body == player:
		_reset_player()
