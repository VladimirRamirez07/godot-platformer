extends Node2D

## Meta del nivel: un mastil con bandera. Al tocarlo, el jugador gana un bonus
## segun la altura a la que lo toco (de 100 a 1000 puntos) y la bandera baja.
## El origen del nodo es la base del mastil (encima del bloque de piedra).

signal reached(bonus: int)
signal flag_lowered

const POLE_HEIGHT: float = 144.0
const MIN_BONUS: int = 100
const MAX_BONUS: int = 1000
const SLIDE_TIME: float = 0.9

@onready var flag: Sprite2D = $Flag
@onready var hitbox: Area2D = $Hitbox

var is_reached: bool = false
var _wave_time: float = 0.0


func _ready() -> void:
	hitbox.body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_wave_time += delta
	flag.frame = int(_wave_time * 4.0) % 2


## Bonus por tocar el mastil a cierta altura global (y del centro del jugador).
func bonus_for_height(global_y: float) -> int:
	var ratio: float = clampf((global_position.y - global_y) / POLE_HEIGHT, 0.0, 1.0)
	var steps: int = int(floor(ratio * 9.0))
	return clampi(MIN_BONUS + steps * 100, MIN_BONUS, MAX_BONUS)


func _on_body_entered(body: Node2D) -> void:
	if is_reached or not body.is_in_group("player"):
		return
	is_reached = true
	reached.emit(bonus_for_height(body.global_position.y))
	var tween: Tween = create_tween()
	tween.tween_property(flag, "position:y", -flag.texture.get_height() - 2.0, SLIDE_TIME).set_trans(Tween.TRANS_SINE)
	tween.finished.connect(func() -> void: flag_lowered.emit())
