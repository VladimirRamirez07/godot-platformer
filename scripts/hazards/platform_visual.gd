class_name PlatformVisual
extends RefCounted

## Utilidades compartidas para construir plataformas por codigo
## (visual placeholder y colision de un solo sentido).

const GRASS_COLOR: Color = Color(0.372549, 0.682353, 0.372549, 1)
const GRASS_HEIGHT: float = 3.0


## Dibuja una plataforma centrada en el origen del padre y devuelve su nodo visual.
static func build(parent: Node2D, width: float, thickness: float, body_color: Color) -> Node2D:
	var half_w: float = width / 2.0
	var half_h: float = thickness / 2.0
	var visual: Node2D = Node2D.new()
	visual.name = "Visual"

	var body: Polygon2D = Polygon2D.new()
	body.color = body_color
	body.polygon = PackedVector2Array([
		Vector2(-half_w, -half_h), Vector2(half_w, -half_h),
		Vector2(half_w, half_h), Vector2(-half_w, half_h),
	])
	visual.add_child(body)

	var grass: Polygon2D = Polygon2D.new()
	grass.color = GRASS_COLOR
	grass.polygon = PackedVector2Array([
		Vector2(-half_w, -half_h), Vector2(half_w, -half_h),
		Vector2(half_w, -half_h + GRASS_HEIGHT), Vector2(-half_w, -half_h + GRASS_HEIGHT),
	])
	visual.add_child(grass)

	parent.add_child(visual)
	return visual


## Agrega una colision rectangular de un solo sentido (solida solo desde arriba).
static func add_one_way_collision(parent: CollisionObject2D, width: float, thickness: float) -> CollisionShape2D:
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = Vector2(width, thickness)
	var collision: CollisionShape2D = CollisionShape2D.new()
	collision.shape = shape
	collision.one_way_collision = true
	parent.add_child(collision)
	return collision
