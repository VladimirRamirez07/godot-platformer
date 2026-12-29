extends Area2D

## Pinchos: hacen dano al jugador mientras los toque (respetando su
## invulnerabilidad). El origen es la esquina inferior izquierda, apoyada
## sobre el suelo; el ancho se define en tiles.

@export var width_tiles: int = 2

const TILE: int = 16
const SPIKE_HEIGHT: float = 10.0
const SPIKE_COLOR: Color = Color(0.784314, 0.8, 0.847059, 1)
const BASE_COLOR: Color = Color(0.45098, 0.47451, 0.52549, 1)


func _ready() -> void:
	_build()


func _physics_process(_delta: float) -> void:
	# Se revisa cada frame (no solo al entrar) para volver a golpear si el
	# jugador sigue encima cuando termina su invulnerabilidad.
	for body in get_overlapping_bodies():
		if body.has_method("take_damage"):
			body.take_damage(global_position + Vector2(width_tiles * TILE / 2.0, 0.0))


func _build() -> void:
	var width: float = width_tiles * TILE
	var teeth: int = width_tiles * 2
	var tooth_width: float = width / teeth

	var points: PackedVector2Array = PackedVector2Array([Vector2(0, 0)])
	for i in range(teeth):
		points.append(Vector2(i * tooth_width + tooth_width / 2.0, -SPIKE_HEIGHT))
		points.append(Vector2((i + 1) * tooth_width, 0))
	var spikes: Polygon2D = Polygon2D.new()
	spikes.color = SPIKE_COLOR
	spikes.polygon = points
	add_child(spikes)

	var base: Polygon2D = Polygon2D.new()
	base.color = BASE_COLOR
	base.polygon = PackedVector2Array([
		Vector2(0, -2), Vector2(width, -2), Vector2(width, 0), Vector2(0, 0),
	])
	add_child(base)

	# Hitbox un poco mas chica que el dibujo para que sea justa.
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = Vector2(width - 4.0, 6.0)
	var collision: CollisionShape2D = CollisionShape2D.new()
	collision.shape = shape
	collision.position = Vector2(width / 2.0, -3.0)
	add_child(collision)
