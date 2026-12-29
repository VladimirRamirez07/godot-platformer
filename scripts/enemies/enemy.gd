class_name Enemy
extends CharacterBody2D

## Base de todos los enemigos. Resuelve el contacto con el jugador:
## - si el jugador le cae encima y el enemigo es "pisable", el enemigo queda
##   aplastado, el jugador rebota y se suman puntos;
## - si no es pisable (por ejemplo, el erizo) o el contacto es de costado o
##   desde abajo, el jugador recibe dano.
## Cada tipo de enemigo hereda de aqui y solo define como se mueve (_move) y
## que animaciones usa (_build_frames). Estan en la capa de colision 2, asi no
## empujan al jugador: el contacto se resuelve con su Hitbox.

signal stomped

enum State { ACTIVE, STOMPED }

@export var patrol_range_tiles: int = 3
@export_enum("Izquierda:-1", "Derecha:1") var start_direction: int = -1
@export var stomp_points: int = 100

const TILE: int = 16
const GRAVITY: float = 1300.0
const MAX_FALL_SPEED: float = 600.0

## Se puede derrotar cayendole encima.
var stompable: bool = true
## Cuanto mas arriba que el enemigo tiene que estar el jugador para que cuente
## como pisoton (y no como choque de costado). Los enemigos delgados usan menos.
var stomp_margin: float = 12.0
## Camina o salta sobre una superficie (los voladores no).
var needs_ground: bool = true

var state: State = State.ACTIVE
var direction: int = -1
var origin: Vector2 = Vector2.ZERO

@onready var visual: AnimatedSprite2D = $Visual
@onready var body_shape: CollisionShape2D = $CollisionShape2D
@onready var hitbox: Area2D = $Hitbox


func _ready() -> void:
	direction = start_direction
	origin = global_position
	_apply_frames()
	SkinManager.skin_changed.connect(func(_id: String) -> void: _apply_frames())
	_update_facing()


func _physics_process(delta: float) -> void:
	if state != State.ACTIVE:
		return
	_move(delta)
	_check_player_contact()


## Distancia maxima (en pixeles) que el enemigo se aleja de su origen.
## La usan las pruebas de ubicacion justa.
func patrol_reach() -> float:
	return patrol_range_tiles * TILE + 8.0


# --- Para los tipos de enemigo -------------------------------------------------

func _move(_delta: float) -> void:
	pass


func _build_frames() -> SpriteFrames:
	return SkinManager.frames("enemy")


func _default_animation() -> String:
	return "walk"


func _update_facing() -> void:
	# El arte mira a la derecha.
	visual.flip_h = direction < 0


func _apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y = minf(velocity.y + GRAVITY * delta, MAX_FALL_SPEED)


func _reached_range_limit() -> bool:
	var offset: float = global_position.x - origin.x
	var limit: float = patrol_range_tiles * TILE
	return (direction > 0 and offset >= limit) or (direction < 0 and offset <= -limit)


func _turn() -> void:
	direction = -direction
	_update_facing()


# --- Contacto con el jugador ----------------------------------------------------

func _check_player_contact() -> void:
	for body in hitbox.get_overlapping_bodies():
		if not body.is_in_group("player"):
			continue
		if stompable and _is_stomp(body):
			_get_stomped(body)
			return
		body.take_damage(global_position)


func _is_stomp(player: Node2D) -> bool:
	var falling: bool = player.velocity.y > 0.0
	var above: bool = player.global_position.y < global_position.y - stomp_margin
	return falling and above


func _get_stomped(player: Node2D) -> void:
	state = State.STOMPED
	player.bounce()
	Audio.play_sfx("stomp")
	GameState.add_score(stomp_points)
	stomped.emit()
	body_shape.set_deferred("disabled", true)
	hitbox.set_deferred("monitoring", false)
	# Se aplasta, queda un instante y se desvanece.
	if visual.sprite_frames.has_animation("squashed"):
		visual.play("squashed")
	else:
		visual.stop()
		var squash: Tween = create_tween()
		squash.tween_property(visual, "scale", Vector2(1.3, 0.5), 0.08)
	var tween: Tween = create_tween()
	tween.tween_interval(0.4)
	tween.tween_property(visual, "modulate:a", 0.0, 0.2)
	tween.tween_callback(queue_free)


func _apply_frames() -> void:
	var previous: String = visual.animation
	visual.sprite_frames = _build_frames()
	visual.play(previous if visual.sprite_frames.has_animation(previous) else _default_animation())


## Arma animaciones a partir de una hoja de cuadros (para los enemigos que no
## cambian con el estilo visual). anims: nombre -> [cuadros, fps, loop].
static func sheet_frames(path: String, frame_size: Vector2i, anims: Dictionary) -> SpriteFrames:
	var texture: Texture2D = load(path)
	var frames: SpriteFrames = SpriteFrames.new()
	frames.remove_animation("default")
	for anim_name in anims:
		var data: Array = anims[anim_name]
		frames.add_animation(anim_name)
		frames.set_animation_speed(anim_name, data[1])
		frames.set_animation_loop(anim_name, data[2])
		for index in data[0]:
			var atlas: AtlasTexture = AtlasTexture.new()
			atlas.atlas = texture
			atlas.region = Rect2(index * frame_size.x, 0, frame_size.x, frame_size.y)
			frames.add_frame(anim_name, atlas)
	return frames
