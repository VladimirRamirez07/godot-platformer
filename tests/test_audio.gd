extends SceneTree

## Pruebas del audio (se ejecutan en CI). Sin pantalla el autoload Audio no
## reproduce sonido, pero lleva la cuenta de que tema y que efectos sonarian.
## Uso: godot --headless --path . --script res://tests/test_audio.gd
##
## 1. Existen los buses Music y SFX, y toda la musica y los efectos cargan.
## 2. El menu usa el tema "menu" y cada mundo su propio tema, que se repite.
## 3. Saltar, recoger una moneda, pisar un enemigo, recibir dano, caer al
##    vacio, entrar al agua y pausar hacen sonar su efecto.
## 4. La meta hace sonar la bandera y el jingle de nivel completado; quedarse
##    sin vidas hace sonar el jingle de game over.
## 5. Los volumenes de musica y efectos cambian sus buses y se guardan.

const MENU: String = "res://scenes/ui/main_menu.tscn"
const LEVEL_1: String = "res://scenes/levels/level_01.tscn"
const TEST_SETTINGS: String = "user://test_audio_settings.cfg"
const THEMES: Dictionary = {
	"res://scenes/levels/level_04.tscn": "lava",
	"res://scenes/levels/level_05.tscn": "cielo",
	"res://scenes/levels/level_06.tscn": "lago",
	"res://scenes/levels/level_07.tscn": "cumbre",
}

var _audio: Node
var _game_state: Node
var _settings: Node
var _scene: Node
var _player: CharacterBody2D
var _frames: int = 0
var _step: int = 0
var _failures: Array[String] = []
var _data: Dictionary = {}


func _initialize() -> void:
	_settings = root.get_node("Settings")
	_settings.save_enabled = false
	_settings.set_language("es")
	root.get_node("Progress").save_enabled = false
	_audio = root.get_node("Audio")
	_game_state = root.get_node("GameState")


func _open(path: String) -> void:
	if _scene != null:
		_scene.free()
	_game_state.reset()
	_scene = load(path).instantiate()
	root.add_child(_scene)
	current_scene = _scene
	_player = _scene.get_node_or_null("Player")


func _count(sfx_name: String) -> int:
	return int(_audio.sfx_counts.get(sfx_name, 0))


func _process(_delta: float) -> bool:
	_frames += 1
	match _step:
		0: _test_assets()
		1: _test_music_per_scene()
		2: _test_gameplay_sfx()
		3: _test_goal_jingle()
		4: _test_game_over_jingle()
		5: _test_volumes()
	if _frames > 1500:
		_fail("el paso %d tardo demasiado" % _step)
		_finish()
	return false


func _test_assets() -> void:
	var buses_ok: bool = AudioServer.get_bus_index("Music") != -1 and AudioServer.get_bus_index("SFX") != -1
	var missing: Array[String] = []
	for track in _audio.MUSIC_TRACKS + _audio.JINGLES:
		if not load(_audio.MUSIC_PATH % track) is AudioStream:
			missing.append(track)
	for sfx_name in _audio.SFX_NAMES:
		if not load(_audio.SFX_PATH % sfx_name) is AudioStream:
			missing.append(sfx_name)
	if buses_ok and missing.is_empty():
		print("OK: existen los buses Music y SFX y cargan %d temas y %d efectos" % [_audio.MUSIC_TRACKS.size() + _audio.JINGLES.size(), _audio.SFX_NAMES.size()])
	else:
		_fail("audio: buses=%s, faltan=%s" % [buses_ok, missing])
	_next_step()


func _test_music_per_scene() -> void:
	if _frames == 1:
		_open(MENU)
	elif _frames == 3:
		_data = {"menu": _audio.current_music}
		_open(LEVEL_1)
	elif _frames == 5:
		_data["pradera"] = _audio.current_music
		var stream: AudioStream = _audio.get("_music_players")[_audio.get("_active")].stream
		_data["loops"] = stream != null and stream.loop
		var wrong: Array[String] = []
		for path in THEMES:
			_open(path)
			if _audio.current_music != THEMES[path]:
				wrong.append("%s=%s" % [THEMES[path], _audio.current_music])
		if _data["menu"] == "menu" and _data["pradera"] == "pradera" and _data["loops"] and wrong.is_empty():
			print("OK: el menu y cada mundo tienen su propio tema musical, que se repite sin cortes")
		else:
			_fail("musica: menu=%s pradera=%s bucle=%s mal=%s" % [_data["menu"], _data["pradera"], _data["loops"], wrong])
		_next_step()


func _test_gameplay_sfx() -> void:
	if _frames == 1:
		_open(LEVEL_1)
		_data = {"jump": _count("jump"), "coin": _count("coin"), "stomp": _count("stomp"), "hurt": _count("hurt"),
			"fall": _count("fall"), "pause": _count("pause"), "splash": _count("splash"), "ui_move": _count("ui_move")}
	elif _frames == 20:
		# Ya parado en el suelo (al aparecer cae un poco).
		Input.action_press("jump")
	elif _frames == 23:
		Input.action_release("jump")
	elif _frames == 30:
		# Moneda: el jugador se pone encima de la primera.
		var coin: Node2D = _scene.get_node("Coins").get_child(0)
		_player.global_position = coin.global_position
	elif _frames == 40:
		# Pisoton: se suelta al jugador encima del primer enemigo.
		var walker: Node2D = _scene.get_node("Enemies").get_child(0)
		walker.set_physics_process(true)
		_player.global_position = walker.global_position + Vector2(0, -34)
		_player.velocity = Vector2(0, 160)
	elif _frames == 70:
		_player.take_damage(_player.global_position + Vector2(10, 0))
	elif _frames == 80:
		_player.global_position = Vector2(_scene.gaps[0].x * 16 + 30, 340)
		_player.velocity = Vector2(0, 300)
	elif _frames == 140:
		_scene.get_node("PauseMenu").pause()
	elif _frames == 142:
		var pause_menu: Node = _scene.get_node("PauseMenu")
		pause_menu.get_node("%RestartButton").grab_focus()
		pause_menu.resume()
		_open("res://scenes/levels/level_06.tscn")
		var pool: Vector3i = _scene.pools[0]
		_player.global_position = Vector2((pool.x + 4) * 16, _scene.ground_row * 16 - 30)
		_player.velocity = Vector2(0, 200)
	elif _frames == 175:
		var missing: Array[String] = []
		for sfx_name in _data:
			if _count(sfx_name) <= int(_data[sfx_name]):
				missing.append(sfx_name)
		if missing.is_empty():
			print("OK: saltar, moneda, pisoton, dano, caida, agua, pausa y menu hacen sonar su efecto")
		else:
			_fail("efectos que no sonaron: %s" % [missing])
		_next_step()


func _test_goal_jingle() -> void:
	if _frames == 1:
		_open(LEVEL_1)
		for enemy in _scene.get_node("Enemies").get_children():
			enemy.free()
		_data = {"flag": _count("flag")}
		var goal: Node2D = _scene.goal
		_player.global_position = Vector2(goal.global_position.x - 40.0, goal.global_position.y - 16.0)
		Input.action_press("move_right")
	elif _frames == 60:
		Input.action_release("move_right")
	elif _scene.state == _scene.State.CLEARED:
		if _count("flag") > int(_data["flag"]) and _audio.current_music == "clear":
			print("OK: la meta hace sonar la bandera y el jingle de nivel completado")
		else:
			_fail("meta: bandera=%d, musica=%s" % [_count("flag"), _audio.current_music])
		paused = false
		_next_step()


func _test_game_over_jingle() -> void:
	if _frames == 1:
		_open(LEVEL_1)
		_game_state.lives = 1
		_player.global_position = Vector2(_scene.gaps[0].x * 16 + 30, 340)
		_player.velocity = Vector2(0, 300)
	elif _scene.state == _scene.State.GAME_OVER:
		if _audio.current_music == "gameover":
			print("OK: quedarse sin vidas hace sonar el jingle de game over")
		else:
			_fail("game over: musica=%s" % _audio.current_music)
		paused = false
		_next_step()


func _test_volumes() -> void:
	_settings.path = TEST_SETTINGS
	_settings.save_enabled = true
	_settings.set_music_volume(0.3)
	_settings.set_sfx_volume(0.6)
	var music_db: float = AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music"))
	var sfx_db: float = AudioServer.get_bus_volume_db(AudioServer.get_bus_index("SFX"))
	var cfg: ConfigFile = ConfigFile.new()
	var saved: bool = cfg.load(TEST_SETTINGS) == OK and is_equal_approx(float(cfg.get_value("audio", "music")), 0.3) and is_equal_approx(float(cfg.get_value("audio", "sfx")), 0.6)
	if absf(music_db - linear_to_db(0.3)) < 0.01 and absf(sfx_db - linear_to_db(0.6)) < 0.01 and saved:
		print("OK: los volumenes de musica y efectos cambian sus buses y se guardan")
	else:
		_fail("volumenes: musica=%.1f dB efectos=%.1f dB guardado=%s" % [music_db, sfx_db, saved])
	_settings.set_music_volume(_settings.DEFAULT_VOLUME)
	_settings.set_sfx_volume(_settings.DEFAULT_VOLUME)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SETTINGS))
	_settings.save_enabled = false
	_finish()


func _next_step() -> void:
	_step += 1
	_frames = 0


func _fail(message: String) -> void:
	_failures.append(message)
	printerr("FALLO: " + message)


func _finish() -> void:
	paused = false
	if _scene != null:
		_scene.free()
	if _failures.is_empty():
		print("Todas las pruebas de audio pasaron.")
		quit(0)
	else:
		printerr("%d prueba(s) de audio fallaron." % _failures.size())
		quit(1)
