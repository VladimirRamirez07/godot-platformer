extends StaticBody2D

## Plataforma que se desmorona: al pararse encima tiembla, cae y despues de
## un tiempo vuelve a aparecer, para que el camino siempre sea alcanzable.

signal crumbled
signal restored

@export var width_tiles: int = 3
@export var shake_time: float = 0.5
@export var respawn_time: float = 3.0

const TILE: int = 16
const THICKNESS: float = 8.0

var is_fallen: bool = false
var _triggered: bool = false
var _visual: Node2D
var _collision: CollisionShape2D
var _detector: Area2D


func _ready() -> void:
	var width: float = width_tiles * TILE
	_visual = PlatformVisual.build(self, width, THICKNESS, "crumble")
	SkinManager.skin_changed.connect(_on_skin_changed)
	_collision = PlatformVisual.add_one_way_collision(self, width, THICKNESS)
	_build_detector(width)


func _physics_process(_delta: float) -> void:
	if _triggered:
		return
	# Solo se activa cuando el jugador esta parado encima (no al atravesarla).
	for body in _detector.get_overlapping_bodies():
		if body.is_in_group("player") and body.is_on_floor():
			_triggered = true
			_crumble()
			return


func _build_detector(width: float) -> void:
	_detector = Area2D.new()
	_detector.name = "Detector"
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = Vector2(width - 2.0, 4.0)
	var collision: CollisionShape2D = CollisionShape2D.new()
	collision.shape = shape
	collision.position = Vector2(0, -THICKNESS / 2.0 - 2.0)
	_detector.add_child(collision)
	add_child(_detector)


func _crumble() -> void:
	Audio.play_sfx_at("crumble", global_position, -4.0)
	# Temblor de aviso.
	var shake: Tween = create_tween()
	var step: float = shake_time / 6.0
	for i in range(6):
		shake.tween_property(_visual, "position:x", 1.5 if i % 2 == 0 else -1.5, step)
	shake.tween_property(_visual, "position:x", 0.0, 0.01)
	await shake.finished

	# Cae: se apaga la colision y el dibujo baja desvaneciendose.
	is_fallen = true
	_collision.set_deferred("disabled", true)
	crumbled.emit()
	var fall: Tween = create_tween().set_parallel(true)
	fall.tween_property(_visual, "position:y", 40.0, 0.4)
	fall.tween_property(_visual, "modulate:a", 0.0, 0.4)

	await get_tree().create_timer(respawn_time).timeout
	_restore()


func _restore() -> void:
	_visual.position = Vector2.ZERO
	_visual.modulate.a = 0.0
	_collision.set_deferred("disabled", false)
	var appear: Tween = create_tween()
	appear.tween_property(_visual, "modulate:a", 1.0, 0.3)
	is_fallen = false
	_triggered = false
	restored.emit()


func _on_skin_changed(_skin_id: String) -> void:
	PlatformVisual.retexture(_visual, "crumble")
