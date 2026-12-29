extends CinematicStage

## Final: Pip llega a la Cumbre de noche, enciende el faro, amanece y pasan
## los creditos. Al terminar (o al saltarla) vuelve al menu principal.

const CREDITS: Array[Array] = [
	["PIXEL LEAP", 30],
	["", 10],
	["Programación, diseño de niveles y dirección", 11],
	["Axel Vladimir Ramirez", 16],
	["", 8],
	["Protagonista, enemigo y objetos", 11],
	["ForgeGUI (arte generado con IA) y diseños propios", 14],
	["", 8],
	["Estilo alternativo y fondos", 11],
	["Kenney - Pixel Platformer (CC0)", 14],
	["", 8],
	["Motor", 11],
	["Godot Engine 4.8", 14],
	["", 18],
	["¡Gracias por jugar!", 20],
]
const CREDITS_SCROLL_TIME: float = 13.0

var credits_box: VBoxContainer


func _play() -> void:
	Audio.play_music("ending")
	sky.color = SKY_NIGHT
	world_tint.color = WORLD_NIGHT
	stars.modulate.a = 1.0
	_summit_stones()
	_low_clouds()
	place_beacon(Vector2(450, GROUND_ROW * 16), 2.0)
	set_beacon(false)
	await wait(0.6)

	await run_hero_to(390.0, 2.0)
	await say("Pip llegó por fin a la Cumbre.", 1.2)
	await hop()

	# El faro se enciende y amanece.
	do_flash(0.7)
	Audio.play_sfx("beacon")
	set_beacon(true, 0.8)
	sparks.emitting = true
	await wait(0.6)
	set_mood(SKY_SUNSET, WORLD_SUNSET, 2.5)
	show_stars(0.0, 2.5)
	await hop()
	await say("El faro volvió a brillar y el valle recuperó su luz.", 1.6)
	set_mood(SKY_DAY, WORLD_DAY, 2.5)
	await wait(1.0)
	await _roll_credits()


func _summit_stones() -> void:
	# La cima es de piedra a partir de la columna 22.
	for x in range(22, GROUND_TILES):
		ground.set_cell(Vector2i(x, GROUND_ROW), 0, Vector2i(2, 0))


## Nubes por debajo de la cima, para que se note la altura.
func _low_clouds() -> void:
	var clouds: Sprite2D = Sprite2D.new()
	clouds.name = "LowClouds"
	clouds.texture = load("res://assets/backgrounds/clouds.png")
	clouds.centered = false
	clouds.region_enabled = true
	clouds.region_rect = Rect2(0, 0, 640, clouds.texture.get_height())
	clouds.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	clouds.position = Vector2(0, 236)
	clouds.modulate = Color(1, 1, 1, 0.9)
	add_child(clouds)
	move_child(clouds, ground.get_index())


func _roll_credits() -> void:
	if is_done:
		return
	var layer: CanvasLayer = CanvasLayer.new()
	layer.name = "Credits"
	layer.layer = 35
	add_child(layer)
	var shade: ColorRect = ColorRect.new()
	shade.size = Vector2(640, 360)
	shade.color = Color(0.04, 0.03, 0.08, 0.0)
	layer.add_child(shade)
	create_tween().tween_property(shade, "color:a", 0.65, 1.0)
	credits_box = VBoxContainer.new()
	credits_box.name = "Box"
	credits_box.size = Vector2(640, 0)
	credits_box.position = Vector2(0, 360)
	credits_box.add_theme_constant_override("separation", 2)
	layer.add_child(credits_box)
	for line in CREDITS:
		var label: Label = Label.new()
		label.text = line[0]
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", line[1])
		label.add_theme_color_override("font_color", Color(1, 0.95, 0.8))
		label.add_theme_color_override("font_outline_color", Color(0.07, 0.05, 0.11))
		label.add_theme_constant_override("outline_size", 6)
		if line[0] == "":
			label.custom_minimum_size = Vector2(0, line[1])
		credits_box.add_child(label)
	await wait(0.05)
	var height: float = credits_box.get_combined_minimum_size().y
	var tween: Tween = create_tween()
	tween.tween_property(credits_box, "position:y", -height, CREDITS_SCROLL_TIME)
	await wait(CREDITS_SCROLL_TIME + 0.3)
