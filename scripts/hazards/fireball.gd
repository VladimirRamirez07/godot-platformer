extends Node2D

## Bola de fuego que salta desde la lava: espera escondida, sube hasta una
## altura fija y vuelve a caer. Hace dano al tocarla y no se puede pisar.
## Se coloca en la escena sobre un hueco con lava, a la altura del suelo.

@export var height_tiles: float = 3.0
@export var interval: float = 2.6
@export var start_delay: float = 0.0

const TILE: int = 16
const GRAVITY: float = 900.0
const HIDE_DEPTH: float = 28.0

var is_flying: bool = false
var _velocity: float = 0.0
var _timer: float = 0.0
var _base_y: float = 0.0

@onready var sprite: Sprite2D = $Sprite
@onready var hitbox: Area2D = $Hitbox


func _ready() -> void:
	_base_y = position.y + HIDE_DEPTH
	position.y = _base_y
	visible = false
	_timer = start_delay
	hitbox.body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	if not is_flying:
		_timer -= delta
		if _timer <= 0.0:
			_launch()
		return
	_velocity += GRAVITY * delta
	position.y += _velocity * delta
	sprite.flip_v = _velocity > 0.0
	sprite.frame = int(Time.get_ticks_msec() / 100) % 2
	for body in hitbox.get_overlapping_bodies():
		_on_body_entered(body)
	if position.y >= _base_y and _velocity > 0.0:
		position.y = _base_y
		is_flying = false
		visible = false
		_timer = interval


func _launch() -> void:
	Audio.play_sfx_at("fireball", global_position, -3.0)
	is_flying = true
	visible = true
	# Velocidad justa para subir height_tiles por encima del suelo.
	var rise: float = height_tiles * TILE + HIDE_DEPTH
	_velocity = -sqrt(2.0 * GRAVITY * rise)


func _on_body_entered(body: Node2D) -> void:
	if is_flying and body.is_in_group("player"):
		body.take_damage(global_position)
