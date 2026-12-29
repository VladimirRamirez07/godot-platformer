class_name WaterZone
extends Area2D

## Zona de agua: el jugador nada mientras esta adentro. Dibuja el agua
## semitransparente por delante (para que se vea sumergido) y una superficie
## que ondea, y salpica al entrar o salir. La crea el nivel para cada poza.

const SURFACE_FRAMES: Array[String] = [
	"res://assets/props/water_0.png", "res://assets/props/water_1.png", "res://assets/props/water_2.png",
]
const FRAME_TIME: float = 0.25
const WATER_COLOR: Color = Color(0.2, 0.5, 0.85, 0.42)

var rect: Rect2
var surface_y: float = 0.0
var _surface: Sprite2D
var _textures: Array[Texture2D] = []
var _time: float = 0.0


## Arma la zona a partir de un rectangulo en coordenadas del nivel.
func setup(area: Rect2) -> void:
	rect = area
	surface_y = area.position.y
	collision_layer = 0
	collision_mask = 1
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = area.size
	var collision: CollisionShape2D = CollisionShape2D.new()
	collision.shape = shape
	collision.position = area.get_center()
	add_child(collision)

	var body: ColorRect = ColorRect.new()
	body.name = "Water"
	body.color = WATER_COLOR
	body.position = area.position + Vector2(0, 4)
	body.size = area.size - Vector2(0, 4)
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.z_index = 10
	add_child(body)

	for path in SURFACE_FRAMES:
		_textures.append(load(path))
	_surface = Sprite2D.new()
	_surface.name = "Surface"
	_surface.texture = _textures[0]
	_surface.centered = false
	_surface.region_enabled = true
	_surface.region_rect = Rect2(0, 0, area.size.x, 6)
	_surface.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_surface.position = area.position - Vector2(0, 2)
	_surface.z_index = 11
	add_child(_surface)

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _process(delta: float) -> void:
	if _surface == null:
		return
	_time += delta
	_surface.texture = _textures[int(_time / FRAME_TIME) % _textures.size()]


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		body.enter_water(surface_y)
		Audio.play_sfx("splash", 0.05)
		_splash(body.global_position.x)


func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		body.exit_water()
		_splash(body.global_position.x)


func _splash(x: float) -> void:
	var splash: CPUParticles2D = CPUParticles2D.new()
	splash.one_shot = true
	splash.amount = 10
	splash.lifetime = 0.5
	splash.explosiveness = 1.0
	splash.position = Vector2(x, surface_y)
	splash.direction = Vector2(0, -1)
	splash.spread = 50.0
	splash.initial_velocity_min = 40.0
	splash.initial_velocity_max = 90.0
	splash.gravity = Vector2(0, 300)
	splash.color = Color(0.8, 0.93, 1.0, 0.9)
	splash.z_index = 12
	add_child(splash)
	splash.emitting = true
	splash.finished.connect(splash.queue_free)
