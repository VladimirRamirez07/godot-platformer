extends Area2D

## Moneda coleccionable: flota suavemente y suma una moneda al tocarla el jugador.

@export var value: int = 1
@export var points: int = 10
@export var bob_height: float = 2.0
@export var bob_speed: float = 4.0

@onready var sprite: Sprite2D = $Sprite2D

var _collected: bool = false
var _time: float = 0.0


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	# Desfase aleatorio para que no todas floten al mismo ritmo.
	_time = randf() * TAU


func _process(delta: float) -> void:
	_time += delta
	sprite.position.y = sin(_time * bob_speed) * bob_height


func _on_body_entered(body: Node2D) -> void:
	if _collected or not body.is_in_group("player"):
		return
	_collected = true
	GameState.add_coin(value)
	GameState.add_score(points)
	set_deferred("monitoring", false)

	# Pequena animacion de recoleccion antes de desaparecer.
	var tween: Tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(sprite, "scale", Vector2(1.6, 1.6), 0.15)
	tween.tween_property(sprite, "modulate:a", 0.0, 0.15)
	tween.chain().tween_callback(queue_free)
