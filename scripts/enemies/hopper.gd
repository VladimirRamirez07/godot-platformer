extends Enemy

## Saltarin (slime): se queda quieto, se agacha y salta. Si el jugador esta
## cerca salta hacia el; si no, va y viene dentro de su ruta. Antes de saltar
## revisa que haya suelo donde va a caer, asi nunca se tira al vacio.

const SHEET: String = "res://assets/enemies/hopper.png"

@export var hop_interval: float = 1.4
@export var hop_speed: float = 70.0
@export var hop_velocity: float = -300.0
@export var chase_distance_tiles: float = 6.0

const CROUCH_TIME: float = 0.25

var _timer: float = 0.0

@onready var ledge_ray: RayCast2D = $LedgeRay


func _ready() -> void:
	super._ready()
	_timer = hop_interval * randf_range(0.5, 1.0)


func patrol_reach() -> float:
	# Un salto puede pasarse un poco del limite de la ruta.
	return patrol_range_tiles * TILE + 36.0


func _move(delta: float) -> void:
	_apply_gravity(delta)
	if is_on_floor():
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
		_timer -= delta
		if _timer <= CROUCH_TIME:
			visual.play("crouch")
		else:
			visual.play("idle")
		if _timer <= 0.0:
			_hop()
	else:
		visual.play("jump")
	move_and_slide()


func _hop() -> void:
	_timer = hop_interval
	Audio.play_sfx_at("hop", global_position, -6.0)
	_choose_direction()
	_update_facing()
	# Si adelante no hay suelo, o se llego al limite, salta hacia el otro lado.
	if not ledge_ray.is_colliding() or _reached_range_limit() or test_move(global_transform, Vector2(direction * 12.0, -2.0)):
		_turn()
		if not ledge_ray.is_colliding():
			# Tampoco hay suelo del otro lado: solo salta en su lugar.
			velocity = Vector2(0.0, hop_velocity)
			return
	velocity = Vector2(direction * hop_speed, hop_velocity)


func _choose_direction() -> void:
	var player: Node2D = get_tree().get_first_node_in_group("player")
	if player == null:
		return
	var dx: float = player.global_position.x - global_position.x
	if absf(dx) <= chase_distance_tiles * TILE and absf(player.global_position.y - global_position.y) < 3.0 * TILE:
		direction = 1 if dx > 0.0 else -1


func _update_facing() -> void:
	ledge_ray.position.x = 26.0 * direction
	ledge_ray.force_raycast_update()
	super._update_facing()


func _build_frames() -> SpriteFrames:
	return Enemy.sheet_frames(SHEET, Vector2i(16, 16), {
		"idle": [[0], 1.0, true],
		"crouch": [[1], 1.0, true],
		"jump": [[2], 1.0, true],
	})


func _default_animation() -> String:
	return "idle"
