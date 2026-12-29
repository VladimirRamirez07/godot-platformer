extends Enemy

## Enemigo caminante (escarabajo): camina y se da vuelta al chocar una pared,
## al llegar a un borde o al alcanzar el limite de su ruta. Se derrota
## cayendole encima. Su animacion sale del estilo visual actual.

@export var speed: float = 40.0

@onready var ledge_ray: RayCast2D = $LedgeRay


func _move(delta: float) -> void:
	_apply_gravity(delta)
	if _should_turn():
		_turn()
	velocity.x = direction * speed
	move_and_slide()


func _should_turn() -> bool:
	if is_on_wall():
		return true
	# Sin suelo adelante: es un borde, no hay que caerse.
	if is_on_floor() and not ledge_ray.is_colliding():
		return true
	return _reached_range_limit()


func _update_facing() -> void:
	ledge_ray.position.x = 8.0 * direction
	super._update_facing()
