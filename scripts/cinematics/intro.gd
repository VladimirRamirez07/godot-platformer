extends CinematicStage

## Intro: el faro de la Cumbre guia a los viajeros hasta que una tormenta lo
## apaga. Pip, el zorro, sale a encenderlo otra vez. Termina en el nivel 1-1.


func _ready() -> void:
	next_scene = "res://scenes/levels/level_01.tscn"
	super._ready()


func _play() -> void:
	Audio.play_music("intro")
	# Montana lejana con el faro encendido en la cima, al atardecer.
	_add_mountain()
	place_beacon(Vector2(500, 96))
	sky.color = SKY_SUNSET
	world_tint.color = WORLD_SUNSET
	set_beacon(true, 0.01)
	await wait(0.8)
	await say("En lo alto de la Cumbre, un faro guiaba a los viajeros del valle.", 1.8)

	# Llega la tormenta y apaga el faro.
	set_mood(SKY_STORM, WORLD_STORM, 1.4)
	rain.emitting = true
	await wait(1.2)
	do_flash()
	Audio.play_sfx("crumble", 0.0, 4.0)
	shake(0.5, 5.0)
	set_beacon(false, 0.3)
	await say("Una noche, una tormenta lo apagó y el valle quedó a oscuras.", 1.8)

	# Escampa: queda la noche estrellada.
	rain.emitting = false
	set_mood(SKY_NIGHT, WORLD_NIGHT, 1.5)
	show_stars(1.0, 1.5)
	await wait(0.8)

	# Pip entra, mira la Cumbre y se decide.
	await run_hero_to(190.0, 1.5)
	await wait(0.3)
	await hop()
	await say("Pip, un pequeño zorro, decidió subir a la Cumbre para encenderlo otra vez.", 2.0)
	await run_hero_to(700.0, 2.2)
	await wait(0.2)


func _add_mountain() -> void:
	var mountain: Polygon2D = Polygon2D.new()
	mountain.name = "Mountain"
	mountain.color = Color(0.36, 0.33, 0.5)
	mountain.polygon = PackedVector2Array([
		Vector2(300, 320), Vector2(380, 230), Vector2(420, 205), Vector2(470, 130), Vector2(486, 96),
		Vector2(514, 96), Vector2(545, 150), Vector2(590, 190), Vector2(640, 215), Vector2(640, 320),
	])
	mountain.z_index = -1
	add_child(mountain)
	var snow: Polygon2D = Polygon2D.new()
	snow.color = Color(0.86, 0.86, 0.95)
	snow.polygon = PackedVector2Array([
		Vector2(486, 96), Vector2(514, 96), Vector2(533, 128), Vector2(522, 122), Vector2(510, 134),
		Vector2(498, 120), Vector2(484, 132), Vector2(476, 122),
	])
	snow.z_index = -1
	add_child(snow)
