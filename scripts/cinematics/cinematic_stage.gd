class_name CinematicStage
extends Cutscene

## Escenario comun de las cinematicas: cielo, estrellas, colinas, suelo con
## tiles del estilo activo, el protagonista, el faro con su resplandor, lluvia,
## destello y camara con temblor. Las cinematicas concretas (intro y final)
## heredan de aqui y solo escriben la secuencia.

const GROUND_ROW: int = 19
const GROUND_TILES: int = 42
const STAR_COUNT: int = 46
const HERO_SCALE: float = 2.0

const SKY_DAY: Color = Color(0.53, 0.81, 0.92)
const SKY_SUNSET: Color = Color(0.98, 0.68, 0.45)
const SKY_STORM: Color = Color(0.16, 0.17, 0.27)
const SKY_NIGHT: Color = Color(0.09, 0.1, 0.2)
const WORLD_DAY: Color = Color(1, 1, 1)
const WORLD_SUNSET: Color = Color(1, 0.9, 0.85)
const WORLD_STORM: Color = Color(0.45, 0.47, 0.62)
const WORLD_NIGHT: Color = Color(0.36, 0.38, 0.55)

var sky: ColorRect
var stars: Node2D
var world_tint: CanvasModulate
var ground: TileMapLayer
var hero: AnimatedSprite2D
var beacon: Sprite2D
var glow: Sprite2D
var rain: CPUParticles2D
var sparks: CPUParticles2D
var flash: ColorRect
var camera: Camera2D
var _beacon_lit: bool = false
var _flame_time: float = 0.0
var _glow_base_scale: float = 1.0


func _ready() -> void:
	SkinManager.set_theme("pradera")
	_build_stage()
	super._ready()


func _process(delta: float) -> void:
	if _beacon_lit:
		_flame_time += delta
		beacon.frame = 1 + int(_flame_time * 8.0) % 3
		glow.scale = Vector2.ONE * _glow_base_scale * (1.0 + 0.06 * sin(_flame_time * 6.0))


# --- Acciones para las secuencias ----------------------------------------------

func set_mood(sky_color: Color, world_color: Color, seconds: float) -> void:
	var tween: Tween = create_tween().set_parallel(true)
	tween.tween_property(sky, "color", sky_color, seconds)
	tween.tween_property(world_tint, "color", world_color, seconds)


func show_stars(visible_amount: float, seconds: float) -> void:
	create_tween().tween_property(stars, "modulate:a", visible_amount, seconds)


func set_beacon(lit: bool, glow_seconds: float = 0.0) -> void:
	_beacon_lit = lit
	beacon.frame = 1 if lit else 0
	var tween: Tween = create_tween()
	tween.tween_property(glow, "modulate:a", 0.85 if lit else 0.0, maxf(glow_seconds, 0.01))


func is_beacon_lit() -> bool:
	return _beacon_lit


func do_flash(strength: float = 0.9) -> void:
	flash.color.a = strength
	create_tween().tween_property(flash, "color:a", 0.0, 0.4)


func shake(seconds: float = 0.4, amount: float = 4.0) -> void:
	var tween: Tween = create_tween()
	var steps: int = int(seconds / 0.04)
	for i in range(steps):
		tween.tween_property(camera, "offset", Vector2(randf_range(-amount, amount), randf_range(-amount, amount)), 0.04)
	tween.tween_property(camera, "offset", Vector2.ZERO, 0.04)


## Mueve al protagonista corriendo hasta x (mirando hacia donde va).
func run_hero_to(x: float, seconds: float) -> void:
	if is_done:
		return
	hero.flip_h = x < hero.position.x
	hero.play("run")
	var tween: Tween = create_tween()
	tween.tween_property(hero, "position:x", x, seconds)
	await wait(seconds)
	hero.play("idle")


func hop() -> void:
	if is_done:
		return
	var ground_y: float = hero.position.y
	hero.play("jump")
	var tween: Tween = create_tween()
	tween.tween_property(hero, "position:y", ground_y - 30.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func() -> void: hero.play("fall"))
	tween.tween_property(hero, "position:y", ground_y, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await wait(0.44)
	hero.play("idle")


# --- Construccion ------------------------------------------------------------------

func _build_stage() -> void:
	var back: CanvasLayer = CanvasLayer.new()
	back.layer = -10
	add_child(back)
	sky = ColorRect.new()
	sky.name = "Sky"
	sky.size = Vector2(640, 360)
	sky.color = SKY_DAY
	back.add_child(sky)

	stars = Node2D.new()
	stars.name = "Stars"
	stars.modulate.a = 0.0
	back.add_child(stars)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7
	for i in range(STAR_COUNT):
		var star: ColorRect = ColorRect.new()
		var big: bool = rng.randf() < 0.2
		star.size = Vector2(2, 2) if big else Vector2(1, 1)
		star.position = Vector2(rng.randf_range(4, 636), rng.randf_range(4, 200))
		star.color = Color(1, 0.97, 0.85, rng.randf_range(0.5, 1.0))
		stars.add_child(star)

	world_tint = CanvasModulate.new()
	world_tint.color = WORLD_DAY
	add_child(world_tint)

	camera = Camera2D.new()
	camera.position = Vector2(320, 180)
	add_child(camera)
	camera.make_current()

	var hills: Sprite2D = Sprite2D.new()
	hills.name = "Hills"
	hills.texture = load("res://assets/backgrounds/hills.png")
	hills.centered = false
	hills.region_enabled = true
	hills.region_rect = Rect2(0, 0, 640, hills.texture.get_height())
	hills.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	hills.position = Vector2(0, GROUND_ROW * 16 - hills.texture.get_height() + 8)
	add_child(hills)

	ground = TileMapLayer.new()
	ground.name = "Ground"
	ground.tile_set = SkinManager.tileset()
	add_child(ground)
	for x in range(GROUND_TILES):
		ground.set_cell(Vector2i(x, GROUND_ROW), 0, Vector2i(0, 0))
		ground.set_cell(Vector2i(x, GROUND_ROW + 1), 0, Vector2i(1, 0))
		ground.set_cell(Vector2i(x, GROUND_ROW + 2), 0, Vector2i(1, 0))

	glow = Sprite2D.new()
	glow.name = "Glow"
	glow.texture = _glow_texture()
	glow.modulate = Color(1, 0.75, 0.35, 0.0)
	var additive: CanvasItemMaterial = CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.material = additive
	add_child(glow)

	beacon = Sprite2D.new()
	beacon.name = "Beacon"
	beacon.texture = load("res://assets/props/beacon.png")
	beacon.hframes = 4
	add_child(beacon)

	hero = AnimatedSprite2D.new()
	hero.name = "Hero"
	hero.sprite_frames = SkinManager.frames("player")
	hero.scale = Vector2.ONE * HERO_SCALE
	hero.position = Vector2(-40, GROUND_ROW * 16 - 12 * HERO_SCALE)
	hero.play("idle")
	add_child(hero)

	rain = CPUParticles2D.new()
	rain.name = "Rain"
	rain.emitting = false
	rain.amount = 220
	rain.lifetime = 0.7
	rain.position = Vector2(320, -10)
	rain.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	rain.emission_rect_extents = Vector2(380, 4)
	rain.direction = Vector2(0.25, 1)
	rain.spread = 2.0
	rain.initial_velocity_min = 420.0
	rain.initial_velocity_max = 520.0
	rain.gravity = Vector2.ZERO
	rain.texture = _rain_texture()
	rain.color = Color(0.7, 0.8, 1.0, 0.7)
	add_child(rain)

	sparks = CPUParticles2D.new()
	sparks.name = "Sparks"
	sparks.emitting = false
	sparks.amount = 24
	sparks.lifetime = 1.2
	sparks.direction = Vector2(0, -1)
	sparks.spread = 35.0
	sparks.initial_velocity_min = 20.0
	sparks.initial_velocity_max = 55.0
	sparks.gravity = Vector2(0, -10)
	sparks.scale_amount_min = 1.0
	sparks.scale_amount_max = 2.0
	sparks.color = Color(1, 0.8, 0.35)
	add_child(sparks)

	var front: CanvasLayer = CanvasLayer.new()
	front.layer = 30
	add_child(front)
	flash = ColorRect.new()
	flash.name = "Flash"
	flash.size = Vector2(640, 360)
	flash.color = Color(1, 1, 1, 0)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	front.add_child(flash)
	place_beacon(Vector2(520, GROUND_ROW * 16))


## Coloca el faro con su base en "bottom" (y su resplandor y chispas encima).
## size_scale agranda el faro cuando se ve de cerca.
func place_beacon(bottom: Vector2, size_scale: float = 1.0) -> void:
	beacon.scale = Vector2.ONE * size_scale
	glow.scale = Vector2.ONE * size_scale
	beacon.position = bottom + Vector2(0, -20 * size_scale)
	glow.position = bottom + Vector2(0, -30 * size_scale)
	sparks.position = bottom + Vector2(0, -34 * size_scale)
	_glow_base_scale = size_scale


func _glow_texture() -> GradientTexture2D:
	var gradient: Gradient = Gradient.new()
	gradient.set_color(0, Color(1, 1, 1, 1))
	gradient.set_color(1, Color(1, 1, 1, 0))
	var texture: GradientTexture2D = GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(0.5, 0.0)
	texture.width = 96
	texture.height = 96
	return texture


func _rain_texture() -> ImageTexture:
	var image: Image = Image.create(1, 5, false, Image.FORMAT_RGBA8)
	image.fill(Color(1, 1, 1, 1))
	return ImageTexture.create_from_image(image)
