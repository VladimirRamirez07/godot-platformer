extends AnimatableBody2D

## Plataforma movil de un solo sentido. Va y vuelve suavemente entre su
## posicion inicial y (posicion inicial + travel), llevando al jugador encima.

@export var width_tiles: int = 3
@export var travel: Vector2 = Vector2(80, 0)
@export var duration: float = 3.0

const TILE: int = 16
const THICKNESS: float = 8.0
const BODY_COLOR: Color = Color(0.627451, 0.431373, 0.25098, 1)

var _start: Vector2
var _time: float = 0.0


func _ready() -> void:
	_start = position
	var width: float = width_tiles * TILE
	PlatformVisual.build(self, width, THICKNESS, BODY_COLOR)
	PlatformVisual.add_one_way_collision(self, width, THICKNESS)


func _physics_process(delta: float) -> void:
	_time += delta
	# Ida y vuelta con aceleracion y frenado suaves (coseno).
	var t: float = 0.5 - 0.5 * cos(_time * TAU / duration)
	position = _start + travel * t
