extends Enemy

## Pez espinoso: nada de un lado a otro dentro de su poza, con un leve vaiven.
## Tiene espinas: no se puede pisar, hay que esquivarlo.

const SHEET: String = "res://assets/enemies/fish.png"

@export var speed: float = 30.0
@export var bob_height: float = 3.0

var _time: float = 0.0


func _ready() -> void:
	needs_ground = false
	stompable = false
	super._ready()
	_time = randf() * TAU


func _move(delta: float) -> void:
	_time += delta
	if _reached_range_limit():
		_turn()
	global_position.x += direction * speed * delta
	global_position.y = origin.y + sin(_time * 2.0) * bob_height


func _build_frames() -> SpriteFrames:
	return Enemy.sheet_frames(SHEET, Vector2i(16, 12), {"swim": [[0, 1], 5.0, true]})


func _default_animation() -> String:
	return "swim"
