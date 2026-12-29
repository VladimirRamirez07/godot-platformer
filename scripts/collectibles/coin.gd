extends Area2D

## Moneda coleccionable: gira, flota suavemente y suma al contador (y al
## puntaje) al tocarla el jugador. Su animacion sale del estilo actual.

@export var value: int = 1
@export var points: int = 10
@export var bob_height: float = 2.0
@export var bob_speed: float = 4.0

@onready var sprite: AnimatedSprite2D = $Sprite

var _collected: bool = false
var _time: float = 0.0


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	_apply_skin()
	SkinManager.skin_changed.connect(_on_skin_changed)
	# Desfase aleatorio para que no todas floten ni giren al mismo ritmo.
	_time = randf() * TAU
	sprite.frame = randi() % maxi(sprite.sprite_frames.get_frame_count("spin"), 1)


func _process(delta: float) -> void:
	_time += delta
	sprite.position.y = sin(_time * bob_speed) * bob_height


func _on_body_entered(body: Node2D) -> void:
	if _collected or not body.is_in_group("player"):
		return
	_collected = true
	GameState.add_coin(value)
	GameState.add_score(points)
	Audio.play_sfx("coin", 0.04)
	set_deferred("monitoring", false)

	# Pequena animacion de recoleccion antes de desaparecer.
	var tween: Tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(sprite, "scale", Vector2(1.6, 1.6), 0.15)
	tween.tween_property(sprite, "modulate:a", 0.0, 0.15)
	tween.chain().tween_callback(queue_free)


func _apply_skin() -> void:
	sprite.sprite_frames = SkinManager.frames("coin")
	sprite.play("spin")


func _on_skin_changed(_skin_id: String) -> void:
	_apply_skin()
