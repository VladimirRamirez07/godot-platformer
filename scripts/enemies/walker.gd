extends CharacterBody2D

## Enemigo caminante (escarabajo) con maquina de estados:
## - PATROL: camina y se da vuelta al chocar una pared, al llegar a un borde
##   o al alcanzar el limite de su ruta.
## - STOMPED: el jugador le cayo encima; se aplasta, da puntos y desaparece.
## Si el jugador lo toca de costado o desde abajo, el jugador recibe dano.
## Esta en la capa de colision 2, asi no empuja ni frena al jugador: el
## contacto se resuelve con su Hitbox. Su animacion sale del estilo actual.

signal stomped

enum State { PATROL, STOMPED }

@export var speed: float = 40.0
@export var patrol_range_tiles: int = 3
@export_enum("Izquierda:-1", "Derecha:1") var start_direction: int = -1
@export var stomp_points: int = 100

const TILE: int = 16
const GRAVITY: float = 1300.0
const MAX_FALL_SPEED: float = 600.0
## Cuanto mas arriba que el enemigo tiene que estar el jugador para que cuente
## como pisoton (y no como choque de costado).
const STOMP_HEIGHT_MARGIN: float = 12.0

var state: State = State.PATROL
var direction: int = -1
var origin_x: float = 0.0

@onready var visual: AnimatedSprite2D = $Visual
@onready var body_shape: CollisionShape2D = $CollisionShape2D
@onready var hitbox: Area2D = $Hitbox
@onready var ledge_ray: RayCast2D = $LedgeRay


func _ready() -> void:
	direction = start_direction
	origin_x = global_position.x
	_apply_skin()
	SkinManager.skin_changed.connect(_on_skin_changed)
	_update_facing()


func _physics_process(delta: float) -> void:
	match state:
		State.PATROL:
			_patrol(delta)
		State.STOMPED:
			pass


func _patrol(delta: float) -> void:
	if not is_on_floor():
		velocity.y = minf(velocity.y + GRAVITY * delta, MAX_FALL_SPEED)
	if _should_turn():
		direction = -direction
		_update_facing()
	velocity.x = direction * speed
	move_and_slide()
	_check_player_contact()


func _should_turn() -> bool:
	if is_on_wall():
		return true
	# Sin suelo adelante: es un borde, no hay que caerse.
	if is_on_floor() and not ledge_ray.is_colliding():
		return true
	var offset: float = global_position.x - origin_x
	var limit: float = patrol_range_tiles * TILE
	if direction > 0 and offset >= limit:
		return true
	if direction < 0 and offset <= -limit:
		return true
	return false


func _update_facing() -> void:
	ledge_ray.position.x = 8.0 * direction
	# El arte mira a la derecha.
	visual.flip_h = direction < 0


func _check_player_contact() -> void:
	for body in hitbox.get_overlapping_bodies():
		if not body.is_in_group("player"):
			continue
		if _is_stomp(body):
			_get_stomped(body)
			return
		body.take_damage(global_position)


func _is_stomp(player: Node2D) -> bool:
	var falling: bool = player.velocity.y > 0.0
	var above: bool = player.global_position.y < global_position.y - STOMP_HEIGHT_MARGIN
	return falling and above


func _get_stomped(player: Node2D) -> void:
	state = State.STOMPED
	player.bounce()
	GameState.add_score(stomp_points)
	stomped.emit()
	body_shape.set_deferred("disabled", true)
	hitbox.set_deferred("monitoring", false)

	# Se aplasta, queda un instante y se desvanece.
	visual.play("squashed")
	var tween: Tween = create_tween()
	tween.tween_interval(0.4)
	tween.tween_property(visual, "modulate:a", 0.0, 0.2)
	tween.tween_callback(queue_free)


func _apply_skin() -> void:
	var previous: String = visual.animation
	visual.sprite_frames = SkinManager.frames("enemy")
	visual.play(previous if visual.sprite_frames.has_animation(previous) else "walk")


func _on_skin_changed(_skin_id: String) -> void:
	_apply_skin()
