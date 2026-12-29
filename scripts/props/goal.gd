extends Node2D

## Meta del nivel: un mastil con bandera. Al tocarlo, el jugador gana un bonus
## segun la altura a la que lo toco (de 100 a 1000 puntos) y la bandera baja.
## El origen del nodo es la base del mastil (encima del bloque de piedra).
## En el nivel final (beacon_mode) la meta es el faro: al tocarlo se enciende
## y da el bonus maximo.

signal reached(bonus: int)
signal flag_lowered

const POLE_HEIGHT: float = 144.0
const MIN_BONUS: int = 100
const MAX_BONUS: int = 1000
const SLIDE_TIME: float = 0.9

const BEACON_TEXTURE: String = "res://assets/props/beacon.png"
const BEACON_SCALE: float = 2.0

@onready var flag: Sprite2D = $Flag
@onready var pole: Sprite2D = $Pole
@onready var hitbox: Area2D = $Hitbox

var beacon_mode: bool = false
var is_reached: bool = false
var beacon: Sprite2D
var _wave_time: float = 0.0


func _ready() -> void:
	hitbox.body_entered.connect(_on_body_entered)
	if beacon_mode:
		_build_beacon()


func _process(delta: float) -> void:
	_wave_time += delta
	flag.frame = int(_wave_time * 4.0) % 2
	if beacon != null and is_reached:
		beacon.frame = 1 + int(_wave_time * 8.0) % 3


func _build_beacon() -> void:
	pole.visible = false
	flag.visible = false
	beacon = Sprite2D.new()
	beacon.name = "Beacon"
	beacon.texture = load(BEACON_TEXTURE)
	beacon.hframes = 4
	beacon.frame = 0
	beacon.scale = Vector2.ONE * BEACON_SCALE
	beacon.position = Vector2(0, -20.0 * BEACON_SCALE)
	add_child(beacon)
	# El faro es ancho: la zona de contacto es mas ancha que la del mastil y
	# igual de alta, para que no se pueda saltar por encima.
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = Vector2(52, 220)
	var collision: CollisionShape2D = hitbox.get_node("CollisionShape2D")
	collision.shape = shape
	collision.position = Vector2(0, -94)


## Bonus por tocar el mastil a cierta altura global (y del centro del jugador).
func bonus_for_height(global_y: float) -> int:
	var ratio: float = clampf((global_position.y - global_y) / POLE_HEIGHT, 0.0, 1.0)
	var steps: int = int(floor(ratio * 9.0))
	return clampi(MIN_BONUS + steps * 100, MIN_BONUS, MAX_BONUS)


func _on_body_entered(body: Node2D) -> void:
	if is_reached or not body.is_in_group("player"):
		return
	is_reached = true
	if beacon_mode:
		reached.emit(MAX_BONUS)
		_light_beacon()
		return
	reached.emit(bonus_for_height(body.global_position.y))
	var tween: Tween = create_tween()
	tween.tween_property(flag, "position:y", -flag.texture.get_height() - 2.0, SLIDE_TIME).set_trans(Tween.TRANS_SINE)
	tween.finished.connect(func() -> void: flag_lowered.emit())


func _light_beacon() -> void:
	beacon.frame = 1
	var glow: Sprite2D = Sprite2D.new()
	var gradient: Gradient = Gradient.new()
	gradient.set_color(0, Color(1, 0.8, 0.4, 0.9))
	gradient.set_color(1, Color(1, 0.8, 0.4, 0.0))
	var texture: GradientTexture2D = GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(0.5, 0.0)
	texture.width = 128
	texture.height = 128
	glow.texture = texture
	var additive: CanvasItemMaterial = CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.material = additive
	glow.position = Vector2(0, -64)
	glow.modulate.a = 0.0
	add_child(glow)
	var tween: Tween = create_tween()
	tween.tween_property(glow, "modulate:a", 1.0, SLIDE_TIME)
	tween.finished.connect(func() -> void: flag_lowered.emit())
