extends SceneTree

## Pruebas de idiomas (se ejecutan en CI).
## Uso: godot --headless --path . --script res://tests/test_i18n.gd
##
## 1. Cada clave de translations/strings.csv tiene texto en espanol e ingles,
##    y toda clave usada en escenas y scripts existe en la tabla.
## 2. El menu cambia al instante entre espanol e ingles desde Opciones.
## 3. Los nombres de niveles, la tarjeta del nivel y el selector se traducen.
## 4. El idioma se guarda y se vuelve a leer.

const MENU: String = "res://scenes/ui/main_menu.tscn"
const CSV_PATH: String = "res://translations/strings.csv"
const TEST_SETTINGS: String = "user://test_i18n_settings.cfg"

var _settings: Node
var _menu: Node
var _frames: int = 0
var _failures: Array[String] = []
var _keys: Dictionary = {}


func _initialize() -> void:
	_settings = root.get_node("Settings")
	_settings.save_enabled = false
	root.get_node("Progress").save_enabled = false
	_settings.set_language("es")
	_check_table()
	_menu = load(MENU).instantiate()
	root.add_child(_menu)
	current_scene = _menu


func _check_table() -> void:
	var file: FileAccess = FileAccess.open(CSV_PATH, FileAccess.READ)
	var header: PackedStringArray = file.get_csv_line()
	var empty: Array[String] = []
	while not file.eof_reached():
		var row: PackedStringArray = file.get_csv_line()
		if row.size() < 3 or row[0] == "":
			continue
		_keys[row[0]] = true
		if row[1].strip_edges() == "" or row[2].strip_edges() == "":
			empty.append(row[0])
	# Claves usadas en escenas (text = "CLAVE") y en scripts (tr("CLAVE") y say("CLAVE")).
	var used: Dictionary = {}
	var key_regex: RegEx = RegEx.create_from_string("\"([A-Z][A-Z0-9]*_[A-Z0-9_]+)\"")
	for dir in ["res://scenes/ui", "res://scripts/ui", "res://scripts/cinematics", "res://scripts/autoload"]:
		for file_name in DirAccess.get_files_at(dir):
			if not (file_name.ends_with(".tscn") or file_name.ends_with(".gd")):
				continue
			var text: String = FileAccess.get_file_as_string(dir + "/" + file_name)
			for line in text.split("\n"):
				if not (line.contains("text = ") or line.contains("tr(") or line.contains("say(") or line.contains("[\"") or line.contains("\"name\"") or line.contains("_TEXT")):
					continue
				for m in key_regex.search_all(line):
					used[m.get_string(1)] = file_name
	var missing: Array[String] = []
	for key in used:
		if not _keys.has(key) and not key.begins_with("ui_") and not key in ["MUSIC_PATH", "SFX_PATH"]:
			missing.append("%s (%s)" % [key, used[key]])
	if header[1] == "es" and header[2] == "en" and empty.is_empty() and missing.is_empty() and _keys.size() > 50:
		print("OK: las %d claves tienen texto en espanol e ingles, y todas las claves usadas existen" % _keys.size())
	else:
		_fail("tabla: vacias=%s, faltan=%s" % [empty, missing])


func _process(_delta: float) -> bool:
	_frames += 1
	var play: Button = _menu.get_node("%PlayButton")
	if _frames == 3:
		_menu.get_node("%OptionsButton").pressed.emit()
	elif _frames == 5:
		var options: Control = _menu.get_node("UI/OptionsMenu")
		var es_ok: bool = _visible_text(play) == "Jugar" and options.get_node("%LanguageButton").text.contains("Español")
		options.get_node("%LanguageButton").pressed.emit()
		_wait_one = true
		if not es_ok:
			_fail("menu en espanol: %s" % _visible_text(play))
	elif _frames == 8:
		var options: Control = _menu.get_node("UI/OptionsMenu")
		var title: Label = options.get_node("Panel/VBox/Title")
		if _visible_text(play) == "Play" and _visible_text(title) == "OPTIONS" and options.get_node("%LanguageButton").text.contains("English"):
			print("OK: el menu cambia al instante de espanol a ingles desde Opciones")
		else:
			_fail("menu en ingles: jugar=%s, titulo=%s" % [_visible_text(play), _visible_text(title)])
		_check_levels_in_english()
	elif _frames == 10:
		_check_saved()
		_finish()
	return false


var _wait_one: bool = false


## Texto que se ve en pantalla (con la traduccion aplicada).
func _visible_text(control: Control) -> String:
	return control.tr(control.text) if control.auto_translate_mode != Node.AUTO_TRANSLATE_MODE_DISABLED else control.text


func _check_levels_in_english() -> void:
	var card: Node = load("res://scenes/ui/level_card.tscn").instantiate()
	root.add_child(card)
	card.present("1-1")
	var world: String = card.get_node("%World").text
	var level_name: String = card.get_node("%LevelName").text
	card.free()
	paused = false
	var select: Node = load("res://scenes/ui/level_select.tscn").instantiate()
	root.add_child(select)
	var card1: Node = select.find_child("Card1", true, false)
	var shown: String = card1.get_child(0).get_node("Name").text
	var status: String = card1.get_child(0).get_node("Status").text
	select.free()
	if world == "WORLD 1-1" and level_name == "Meadow" and shown == "Meadow" and status == "Not cleared yet":
		print("OK: la tarjeta del nivel y el selector muestran los niveles en ingles (WORLD 1-1, Meadow)")
	else:
		_fail("niveles en ingles: %s / %s / %s / %s" % [world, level_name, shown, status])


func _check_saved() -> void:
	_settings.path = TEST_SETTINGS
	_settings.save_enabled = true
	_settings.set_language("en")
	var cfg: ConfigFile = ConfigFile.new()
	var saved: bool = cfg.load(TEST_SETTINGS) == OK and cfg.get_value("general", "language") == "en"
	_settings.set_language("es")
	var back: bool = TranslationServer.get_locale().begins_with("es")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SETTINGS))
	_settings.save_enabled = false
	if saved and back:
		print("OK: el idioma se guarda y se puede volver al espanol")
	else:
		_fail("guardar idioma: guardado=%s, vuelve=%s" % [saved, back])


func _fail(message: String) -> void:
	_failures.append(message)
	printerr("FALLO: " + message)


func _finish() -> void:
	if _failures.is_empty():
		print("Todas las pruebas de idiomas pasaron.")
		quit(0)
	else:
		printerr("%d prueba(s) de idiomas fallaron." % _failures.size())
		quit(1)
