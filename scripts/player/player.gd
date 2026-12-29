extends CharacterBody2D

## Movimiento del jugador con game feel:
## - Correr con aceleracion y friccion.
## - Gravedad variable (cae mas rapido de lo que sube).
## - Salto variable (soltar el boton corta el salto).
## - Coyote time (saltar un instante despues de dejar el borde).
## - Jump buffer (registrar el salto un instante antes de tocar el piso).
## Ademas maneja el dano (retroceso, invulnerabilidad y parpadeo) y la parte
## visual: animaciones del estilo actual, squash and stretch y polvo.

signal hurt

@export_group("Movimiento")
@export var speed: float = 180.0
@export var acceleration: float = 1400.0
@export var friction: float = 1600.0

@export_group("Salto")
@export var jump_velocity: float = -380.0
@export var jump_cut_multiplier: float = 0.45
@export var gravity_up: float = 980.0
@export var gravity_down: float = 1300.0
@export var max_fall_speed: float = 600.0

@export_group("Asistencias")
@export var coyote_time: float = 0.1
@export var jump_buffer_time: float = 0.12

@export_group("Stomp")
@export var stomp_bounce: float = -300.0
@export var stomp_bounce_held: float = -420.0

@export_group("Dano")
@export var invulnerability_time: float = 1.2
@export var knockback: Vector2 = Vector2(170.0, -240.0)
@export var knockback_lock_time: float = 0.25
@export var blink_interval: float = 0.08

@export_group("Visual")
@export var jump_stretch: Vector2 = Vector2(0.8, 1.2)
@export var land_squash: Vector2 = Vector2(1.25, 0.75)
@export var squash_return_time: float = 0.18

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var dust: CPUParticles2D = $Dust

var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _invulnerable_timer: float = 0.0
var _knockback_timer: float = 0.0
var _was_on_floor: bool = true
var _facing: int = 1
var _squash_tween: Tween

## Con false el jugador ignora el teclado (al llegar a la meta) y no recibe dano.
var controls_enabled: bool = true


func _ready() -> void:
	_apply_skin()
	SkinManager.skin_changed.connect(_on_skin_changed)


func is_invulnerable() -> bool:
	return _invulnerable_timer > 0.0


func _physics_process(delta: float) -> void:
	_update_timers(delta)
	_apply_gravity(delta)
	if not controls_enabled:
		velocity.x = move_toward(velocity.x, 0.0, friction * delta)
	elif _knockback_timer <= 0.0:
		_handle_jump()
		_handle_horizontal(delta)
	move_and_slide()
	_update_visuals()


func _process(_delta: float) -> void:
	# Parpadeo mientras dura la invulnerabilidad.
	if is_invulnerable():
		var phase: int = int(_invulnerable_timer / blink_interval)
		modulate.a = 0.35 if phase % 2 == 0 else 1.0
	else:
		modulate.a = 1.0


## Recibe dano desde una posicion: empuja al jugador en sentido contrario
## y lo deja invulnerable un momento. Ignora golpes durante la invulnerabilidad.
func take_damage(source_position: Vector2) -> void:
	if is_invulnerable() or not controls_enabled:
		return
	_invulnerable_timer = invulnerability_time
	_knockback_timer = knockback_lock_time
	var direction: float = signf(global_position.x - source_position.x)
	if direction == 0.0:
		direction = -1.0
	velocity = Vector2(direction * knockback.x, knockback.y)
	hurt.emit()


## Rebote al pisar un enemigo. Si se mantiene saltar, el rebote es mas alto.
func bounce() -> void:
	velocity.y = stomp_bounce_held if Input.is_action_pressed("jump") else stomp_bounce
	_coyote_timer = 0.0
	_jump_buffer_timer = 0.0
	_squash(jump_stretch)


## Deja al jugador quieto y sin estados temporales (al reaparecer).
func reset_state() -> void:
	velocity = Vector2.ZERO
	_invulnerable_timer = 0.0
	_knockback_timer = 0.0
	_coyote_timer = 0.0
	_jump_buffer_timer = 0.0
	controls_enabled = true
	modulate.a = 1.0


## Nombre de la animacion que se esta mostrando (util para pruebas).
func current_animation() -> String:
	return sprite.animation


func _update_timers(delta: float) -> void:
	_invulnerable_timer = maxf(_invulnerable_timer - delta, 0.0)
	_knockback_timer = maxf(_knockback_timer - delta, 0.0)

	if is_on_floor():
		_coyote_timer = coyote_time
	else:
		_coyote_timer -= delta

	if controls_enabled and Input.is_action_just_pressed("jump"):
		_jump_buffer_timer = jump_buffer_time
	else:
		_jump_buffer_timer -= delta


func _apply_gravity(delta: float) -> void:
	if not is_on_floor():
		var current_gravity: float = gravity_up if velocity.y < 0.0 else gravity_down
		velocity.y += current_gravity * delta
		velocity.y = minf(velocity.y, max_fall_speed)


func _handle_jump() -> void:
	# Salto con coyote time y jump buffer combinados.
	if _jump_buffer_timer > 0.0 and _coyote_timer > 0.0:
		velocity.y = jump_velocity
		_jump_buffer_timer = 0.0
		_coyote_timer = 0.0
		_squash(jump_stretch)
		_puff()

	# Salto variable: al soltar mientras sube, se corta el impulso.
	if Input.is_action_just_released("jump") and velocity.y < 0.0:
		velocity.y *= jump_cut_multiplier


func _handle_horizontal(delta: float) -> void:
	var direction: float = Input.get_axis("move_left", "move_right")
	if direction != 0.0:
		velocity.x = move_toward(velocity.x, direction * speed, acceleration * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, friction * delta)


func _update_visuals() -> void:
	var on_floor: bool = is_on_floor()
	if velocity.x > 5.0:
		_facing = 1
	elif velocity.x < -5.0:
		_facing = -1
	sprite.flip_h = _facing < 0

	var anim: String
	if on_floor:
		anim = "run" if absf(velocity.x) > 10.0 else "idle"
	else:
		anim = "jump" if velocity.y < 0.0 else "fall"
	if sprite.animation != anim:
		sprite.play(anim)

	if on_floor and not _was_on_floor:
		_squash(land_squash)
		_puff()
	_was_on_floor = on_floor


func _squash(amount: Vector2) -> void:
	# El sprite tiene su origen en los pies, asi que se aplasta contra el piso.
	if _squash_tween:
		_squash_tween.kill()
	sprite.scale = amount
	_squash_tween = create_tween()
	_squash_tween.tween_property(sprite, "scale", Vector2.ONE, squash_return_time) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _puff() -> void:
	dust.restart()
	dust.emitting = true


func _apply_skin() -> void:
	var previous: String = sprite.animation
	sprite.sprite_frames = SkinManager.frames("player")
	sprite.play(previous if sprite.sprite_frames.has_animation(previous) else "idle")


func _on_skin_changed(_skin_id: String) -> void:
	_apply_skin()
