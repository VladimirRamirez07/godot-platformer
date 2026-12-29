extends SceneTree

## Pruebas automatizadas de estilos visuales y animaciones (se ejecutan en CI).
## Uso: godot --headless --path . --script res://tests/test_skins.gd
##
## 1. Cada estilo tiene todos sus archivos y sus animaciones caben en la hoja.
## 2. El nivel arranca con el estilo por defecto aplicado a todo.
## 3. Cambiar de estilo actualiza en vivo jugador, enemigos, monedas, pinchos,
##    plataformas, decoracion y tileset, sin perder el mapa construido.
## 4. El jugador muestra la animacion correcta: quieto, corriendo, saltando y cayendo.

const LEVEL_PATH: String = "res://scenes/levels/level_01.tscn"
const SKIN_FILES: Array[String] = [
	"player.png", "enemy.png", "coin.png", "spikes.png", "platform.png",
	"crumble.png", "bush.png", "tiles.png", "tileset.tres",
]

var _skins: Node
var _level: Node
var _player: CharacterBody2D
var _frames: int = 0
var _step: int = 0
var _failures: Array[String] = []
var _cells_before: int = 0
var _seen_jump: bool = false
var _seen_fall: bool = false


func _initialize() -> void:
	root.get_node("Settings").save_enabled = false
	root.get_node("Settings").set_language("es")
	root.get_node("Progress").save_enabled = false
	_skins = root.get_node("SkinManager")
	_skins.set_skin(_skins.DEFAULT_SKIN)
	_level = load(LEVEL_PATH).instantiate()
	root.add_child(_level)
	current_scene = _level
	_player = _level.get_node("Player")


func _physics_process(_delta: float) -> bool:
	_frames += 1
	match _step:
		0:
			_test_skin_files()
		1:
			_test_default_skin_applied()
		2:
			_test_live_switch()
		3:
			_test_player_animations()
	return false


func _test_skin_files() -> void:
	var all_ok: bool = true
	for skin_id in _skins.SKIN_ORDER:
		var base: String = _skins.SKINS[skin_id]["path"]
		for file_name in SKIN_FILES:
			if not ResourceLoader.exists(base + file_name):
				_fail("al estilo %s le falta %s" % [skin_id, file_name])
				all_ok = false
		for kind in ["player", "enemy", "coin"]:
			var definition: Dictionary = _skins.SKINS[skin_id][kind]
			var sheet: Texture2D = load(base + kind + ".png")
			var frame_count: int = int(sheet.get_width() / definition["frame_size"].x)
			for anim_name in definition["anims"]:
				for index in definition["anims"][anim_name]["frames"]:
					if index >= frame_count:
						_fail("%s/%s: la animacion %s usa el cuadro %d y la hoja tiene %d" % [skin_id, kind, anim_name, index, frame_count])
						all_ok = false
	if all_ok:
		print("OK: los %d estilos tienen todos sus archivos y animaciones validas" % _skins.SKIN_ORDER.size())
	_next_step()


func _test_default_skin_applied() -> void:
	if _frames == 5:
		var expected: String = _skins.SKINS[_skins.DEFAULT_SKIN]["path"]
		var problems: Array[String] = _skins_mismatch(expected)
		if problems.is_empty():
			print("OK: el nivel arranca con el estilo %s aplicado a todo" % _skins.label())
		else:
			_fail("estilo por defecto no aplicado en: %s" % ", ".join(problems))
		_cells_before = _level.get_node("Terrain").get_used_cells().size()
		_next_step()


func _test_live_switch() -> void:
	if _frames == 1:
		_skins.toggle()
	elif _frames == 3:
		var expected: String = _skins.SKINS[_skins.current]["path"]
		var problems: Array[String] = _skins_mismatch(expected)
		var cells_after: int = _level.get_node("Terrain").get_used_cells().size()
		if _skins.current == _skins.DEFAULT_SKIN:
			_fail("toggle() no cambio de estilo")
		elif not problems.is_empty():
			_fail("al cambiar de estilo no se actualizo: %s" % ", ".join(problems))
		elif cells_after != _cells_before or cells_after == 0:
			_fail("el mapa cambio al cambiar de estilo (%d -> %d tiles)" % [_cells_before, cells_after])
		else:
			print("OK: cambiar a %s actualiza todo en vivo sin perder el mapa (%d tiles)" % [_skins.label(), cells_after])
		_skins.set_skin(_skins.DEFAULT_SKIN)
		_next_step()


func _test_player_animations() -> void:
	if _frames == 1:
		_player.global_position = _level.get_node("SpawnPoint").global_position
		_player.reset_state()
	elif _frames == 40:
		_check_anim("idle", "quieto en el piso")
		Input.action_press("move_right")
	elif _frames == 60:
		_check_anim("run", "corriendo")
		Input.action_release("move_right")
	elif _frames == 90:
		Input.action_press("jump")
	elif _frames > 90 and _frames < 160:
		if _player.velocity.y < -50.0 and _player.current_animation() == "jump":
			_seen_jump = true
		if _player.velocity.y > 50.0 and _player.current_animation() == "fall":
			_seen_fall = true
	elif _frames == 160:
		Input.action_release("jump")
		if _seen_jump and _seen_fall:
			print("OK: el jugador muestra idle, run, jump y fall segun su estado")
		else:
			_fail("animaciones del salto: vio jump=%s, vio fall=%s" % [_seen_jump, _seen_fall])
		_finish()


func _check_anim(expected: String, situation: String) -> void:
	var actual: String = _player.current_animation()
	if actual != expected:
		_fail("%s deberia mostrar '%s' y muestra '%s'" % [situation, expected, actual])


## Devuelve los elementos cuya textura no viene de la carpeta del estilo esperado.
func _skins_mismatch(expected_path: String) -> Array[String]:
	var problems: Array[String] = []
	var checks: Dictionary = {
		"jugador": _frame_path(_player.get_node("Sprite")),
		"tileset": _level.get_node("Terrain").tile_set.resource_path,
		"pinchos": _level.get_node("Hazards/Spikes1/Sprite").texture.resource_path,
		"plataforma movil": _level.get_node("Hazards/MovingPlatform/Visual/Sprite").texture.resource_path,
		"plataforma que se cae": _level.get_node("Hazards/Crumbling1/Visual/Sprite").texture.resource_path,
		"enemigo": _frame_path(_level.get_node("Enemies/Walker1/Visual")),
		"moneda": _frame_path(_level.get_node("Coins").get_child(0).get_node("Sprite")),
		"decoracion": _level.get_node("Decor").get_child(0).texture.resource_path,
	}
	for item in checks:
		if not String(checks[item]).begins_with(expected_path):
			problems.append("%s (%s)" % [item, checks[item]])
	return problems


func _frame_path(sprite: AnimatedSprite2D) -> String:
	var texture: Texture2D = sprite.sprite_frames.get_frame_texture(sprite.animation, 0)
	if texture is AtlasTexture:
		return texture.atlas.resource_path
	return texture.resource_path


func _next_step() -> void:
	_step += 1
	_frames = 0


func _fail(message: String) -> void:
	_failures.append(message)
	printerr("FALLO: " + message)


func _finish() -> void:
	if _failures.is_empty():
		print("RESULTADO: todas las pruebas de estilos y animaciones pasaron")
		quit(0)
	else:
		print("RESULTADO: fallaron %d prueba(s)" % _failures.size())
		quit(1)
