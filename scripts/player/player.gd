extends CharacterBody2D

## Movimiento del jugador con game feel:
## - Correr con aceleracion y friccion.
## - Gravedad variable (cae mas rapido de lo que sube).
## - Salto variable (soltar el boton corta el salto).
## - Coyote time (saltar un instante despues de dejar el borde).
## - Jump buffer (registrar el salto un instante antes de tocar el piso).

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

var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0


func _physics_process(delta: float) -> void:
	_update_timers(delta)
	_apply_gravity(delta)
	_handle_jump()
	_handle_horizontal(delta)
	move_and_slide()


func _update_timers(delta: float) -> void:
	if is_on_floor():
		_coyote_timer = coyote_time
	else:
		_coyote_timer -= delta

	if Input.is_action_just_pressed("jump"):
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

	# Salto variable: al soltar mientras sube, se corta el impulso.
	if Input.is_action_just_released("jump") and velocity.y < 0.0:
		velocity.y *= jump_cut_multiplier


func _handle_horizontal(delta: float) -> void:
	var direction: float = Input.get_axis("move_left", "move_right")
	if direction != 0.0:
		velocity.x = move_toward(velocity.x, direction * speed, acceleration * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, friction * delta)
