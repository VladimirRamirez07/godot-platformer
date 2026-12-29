extends Node2D

## Construye el nivel con tiles por codigo, coloca las monedas, configura los
## limites de la camara y maneja las vidas: caer al vacio o recibir dano de un
## obstaculo resta una vida; sin vidas se reinicia el nivel.
## Los obstaculos (pinchos, plataformas moviles y que se desmoronan) estan
## colocados en la escena para poder ajustarlos desde el editor. El tileset y
## la decoracion salen del estilo visual activo (SkinManager).

@export var tile_size: int = 16
@export var level_tiles_wide: int = 120
@export var ground_row: int = 20

@onready var terrain: TileMapLayer = $Terrain
@onready var player: CharacterBody2D = $Player
@onready var spawn_point: Marker2D = $SpawnPoint
@onready var death_zone: Area2D = $DeathZone
@onready var coins_root: Node2D = $Coins
@onready var decor_root: Node2D = $Decor

const COIN_SCENE: PackedScene = preload("res://scenes/collectibles/coin.tscn")

const SOURCE_ID: int = 0
const GRASS: Vector2i = Vector2i(0, 0)
const DIRT: Vector2i = Vector2i(1, 0)
const STONE: Vector2i = Vector2i(2, 0)
const PLATFORM: Vector2i = Vector2i(3, 0)


func _ready() -> void:
	terrain.tile_set = SkinManager.tileset()
	SkinManager.skin_changed.connect(_on_skin_changed)
	_build_level()
	_spawn_decor()
	_spawn_coins()
	_reset_player()
	_setup_camera_limits()
	death_zone.body_entered.connect(_on_death_zone_body_entered)
	player.hurt.connect(_on_player_hurt)


func _build_level() -> void:
	# Columnas sin suelo. El segundo hueco es ancho y se cruza con la
	# plataforma movil.
	var gap_columns: Dictionary = {}
	for c in range(26, 30):
		gap_columns[c] = true
	for c in range(58, 66):
		gap_columns[c] = true

	# Suelo con tierra debajo.
	for x in range(0, level_tiles_wide):
		if gap_columns.has(x):
			continue
		terrain.set_cell(Vector2i(x, ground_row), SOURCE_ID, GRASS)
		terrain.set_cell(Vector2i(x, ground_row + 1), SOURCE_ID, DIRT)
		terrain.set_cell(Vector2i(x, ground_row + 2), SOURCE_ID, DIRT)

	# Plataformas en escalera: cada una esta a 3 tiles de una superficie
	# ya alcanzable, para que TODAS se puedan alcanzar saltando.
	# Son de un solo sentido: se atraviesan desde abajo y por debajo.
	# (Las de x 46 y x 98 son plataformas que se desmoronan, en la escena.)
	_platform(10, ground_row - 3, 3)
	_platform(16, ground_row - 6, 3)
	_platform(21, ground_row - 9, 4)
	_platform(38, ground_row - 3, 4)
	_platform(70, ground_row - 3, 4)
	_platform(90, ground_row - 3, 5)


func _platform(start_x: int, y: int, length: int) -> void:
	for i in range(length):
		terrain.set_cell(Vector2i(start_x + i, y), SOURCE_ID, PLATFORM)


func _spawn_decor() -> void:
	# Arbustos decorativos sobre el suelo (no tienen colision).
	var columns: Array[int] = [3, 14, 33, 44, 52, 68, 79, 96, 116]
	for column in columns:
		var bush: Sprite2D = Sprite2D.new()
		bush.texture = SkinManager.texture("bush")
		bush.position = Vector2(column * tile_size + tile_size / 2.0, (ground_row - 1) * tile_size + tile_size / 2.0)
		decor_root.add_child(bush)


func _on_skin_changed(_skin_id: String) -> void:
	terrain.tile_set = SkinManager.tileset()
	for bush in decor_root.get_children():
		bush.texture = SkinManager.texture("bush")


func _spawn_coins() -> void:
	# Posiciones en tiles (columna, fila). Las de las plataformas quedan justo
	# encima de ellas; las de los huecos forman un arco que se toma al saltar.
	var g: int = ground_row
	var spots: Array[Vector2i] = [
		# Suelo inicial (separadas del punto de inicio para no tomarlas al reaparecer)
		Vector2i(7, g - 1), Vector2i(8, g - 1), Vector2i(9, g - 1),
		# Escalera hacia la zona alta (recompensa)
		Vector2i(11, g - 4), Vector2i(17, g - 7),
		Vector2i(22, g - 10), Vector2i(23, g - 10), Vector2i(24, g - 10),
		# Arco sobre el primer hueco
		Vector2i(27, g - 3), Vector2i(28, g - 3),
		# Plataformas del medio
		Vector2i(39, g - 4), Vector2i(40, g - 4), Vector2i(47, g - 4),
		# Sobre el hueco ancho (se toman desde la plataforma movil)
		Vector2i(59, g - 3), Vector2i(60, g - 3),
		Vector2i(71, g - 4), Vector2i(72, g - 4),
		Vector2i(80, g - 1), Vector2i(81, g - 1), Vector2i(82, g - 1),
		Vector2i(92, g - 4), Vector2i(93, g - 4), Vector2i(99, g - 7),
		Vector2i(110, g - 1), Vector2i(111, g - 1),
	]
	var half: float = tile_size / 2.0
	for spot in spots:
		var coin: Node2D = COIN_SCENE.instantiate()
		coin.position = Vector2(spot.x * tile_size + half, spot.y * tile_size + half)
		coins_root.add_child(coin)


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
	player.reset_state()


## Resta una vida. Devuelve true si se acabaron (y ya se pidio reiniciar).
func _lose_life() -> bool:
	GameState.lose_life()
	if GameState.is_game_over():
		# Sin vidas: se reinicia el estado y el nivel completo.
		GameState.reset()
		get_tree().call_deferred("reload_current_scene")
		return true
	return false


func _on_death_zone_body_entered(body: Node2D) -> void:
	if body != player:
		return
	if not _lose_life():
		_reset_player()


func _on_player_hurt() -> void:
	# El jugador ya recibio el retroceso; solo se descuenta la vida.
	_lose_life()
