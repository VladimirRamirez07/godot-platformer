extends Area2D

## Pinchos: hacen dano al jugador mientras los toque (respetando su
## invulnerabilidad). El origen es la esquina inferior izquierda, apoyada
## sobre el suelo; el ancho se define en tiles. El dibujo repite la textura de
## pinchos del estilo actual.

@export var width_tiles: int = 2

const TILE: int = 16

var _sprite: Sprite2D


func _ready() -> void:
	_build()
	SkinManager.skin_changed.connect(_on_skin_changed)


func _physics_process(_delta: float) -> void:
	# Se revisa cada frame (no solo al entrar) para volver a golpear si el
	# jugador sigue encima cuando termina su invulnerabilidad.
	for body in get_overlapping_bodies():
		if body.has_method("take_damage"):
			body.take_damage(global_position + Vector2(width_tiles * TILE / 2.0, 0.0))


func _build() -> void:
	var width: float = width_tiles * TILE
	_sprite = Sprite2D.new()
	_sprite.name = "Sprite"
	_sprite.centered = false
	_sprite.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_sprite.region_enabled = true
	_sprite.region_rect = Rect2(0, 0, width, TILE)
	_sprite.position = Vector2(0, -TILE)
	_sprite.texture = SkinManager.texture("spikes")
	add_child(_sprite)

	# Hitbox un poco mas chica que el dibujo para que sea justa.
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = Vector2(width - 4.0, 6.0)
	var collision: CollisionShape2D = CollisionShape2D.new()
	collision.shape = shape
	collision.position = Vector2(width / 2.0, -3.0)
	add_child(collision)


func _on_skin_changed(_skin_id: String) -> void:
	_sprite.texture = SkinManager.texture("spikes")
