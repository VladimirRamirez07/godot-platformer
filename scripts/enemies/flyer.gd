extends Enemy

## Murcielago: vuela de un lado a otro dentro de su ruta, subiendo y bajando
## suavemente. No le afecta la gravedad. Se derrota cayendole encima.

const SHEET: String = "res://assets/enemies/flyer.png"

@export var speed: float = 36.0
@export var bob_height: float = 10.0
@export var bob_speed: float = 2.4

var _time: float = 0.0


func _ready() -> void:
	needs_ground = false
	# Es delgado: el pisoton cuenta aunque el jugador lo toque mas abajo.
	stomp_margin = 5.0
	super._ready()
	_time = randf() * TAU


func _move(delta: float) -> void:
	_time += delta
	if _reached_range_limit():
		_turn()
	global_position.x += direction * speed * delta
	global_position.y = origin.y + sin(_time * bob_speed) * bob_height


func _build_frames() -> SpriteFrames:
	return Enemy.sheet_frames(SHEET, Vector2i(16, 16), {"fly": [[0, 1], 7.0, true]})


func _default_animation() -> String:
	return "fly"
