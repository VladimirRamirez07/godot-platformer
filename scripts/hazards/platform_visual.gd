class_name PlatformVisual
extends RefCounted

## Utilidades compartidas para construir plataformas por codigo: el dibujo
## repite una textura del estilo actual y la colision es de un solo sentido.

const TILE: int = 16


## Dibuja una plataforma centrada en el origen del padre. Devuelve un nodo
## contenedor "Visual" (para animarlo) con el Sprite2D adentro.
static func build(parent: Node2D, width: float, thickness: float, texture_name: String) -> Node2D:
	var visual: Node2D = Node2D.new()
	visual.name = "Visual"
	var sprite: Sprite2D = Sprite2D.new()
	sprite.name = "Sprite"
	sprite.centered = false
	sprite.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	sprite.region_enabled = true
	sprite.region_rect = Rect2(0, 0, width, TILE)
	# La parte de arriba del tile coincide con la parte de arriba de la colision.
	sprite.position = Vector2(-width / 2.0, -thickness / 2.0)
	sprite.texture = SkinManager.texture(texture_name)
	visual.add_child(sprite)
	parent.add_child(visual)
	return visual


## Vuelve a aplicar la textura del estilo actual a un visual creado con build().
static func retexture(visual: Node2D, texture_name: String) -> void:
	var sprite: Sprite2D = visual.get_node("Sprite")
	sprite.texture = SkinManager.texture(texture_name)


## Agrega una colision rectangular de un solo sentido (solida solo desde arriba).
static func add_one_way_collision(parent: CollisionObject2D, width: float, thickness: float) -> CollisionShape2D:
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = Vector2(width, thickness)
	var collision: CollisionShape2D = CollisionShape2D.new()
	collision.shape = shape
	collision.one_way_collision = true
	parent.add_child(collision)
	return collision
