extends Node

## Ajustes del jugador (autoload "Settings"), guardados en user://settings.cfg:
## estilo visual, pantalla completa y volumenes (general, musica y efectos). Se aplican al arrancar
## y cada vez que cambian; los menus de opciones solo llaman a los setters.

signal changed

var path: String = "user://settings.cfg"
const DEFAULT_VOLUME: float = 0.8

var skin: String = SkinManager.DEFAULT_SKIN
var fullscreen: bool = false
var volume: float = DEFAULT_VOLUME
var music_volume: float = DEFAULT_VOLUME
var sfx_volume: float = DEFAULT_VOLUME
## Las pruebas lo apagan para no escribir el archivo de ajustes.
var save_enabled: bool = true


func _ready() -> void:
	_load()
	SkinManager.set_skin(skin)
	_apply_fullscreen()
	_apply_volume()


func set_skin(skin_id: String) -> void:
	if not SkinManager.SKINS.has(skin_id):
		return
	skin = skin_id
	SkinManager.set_skin(skin)
	_save_and_notify()


func next_skin(step: int = 1) -> void:
	var order: Array[String] = SkinManager.SKIN_ORDER
	var index: int = order.find(skin)
	set_skin(order[posmod(index + step, order.size())])


func set_fullscreen(value: bool) -> void:
	fullscreen = value
	_apply_fullscreen()
	_save_and_notify()


func set_volume(value: float) -> void:
	volume = clampf(value, 0.0, 1.0)
	_apply_volume()
	_save_and_notify()


func set_music_volume(value: float) -> void:
	music_volume = clampf(value, 0.0, 1.0)
	_apply_volume()
	_save_and_notify()


func set_sfx_volume(value: float) -> void:
	sfx_volume = clampf(value, 0.0, 1.0)
	_apply_volume()
	_save_and_notify()


func _apply_fullscreen() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var mode: DisplayServer.WindowMode = DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != mode:
		DisplayServer.window_set_mode(mode)


func _apply_volume() -> void:
	_apply_bus("Master", volume)
	_apply_bus("Music", music_volume)
	_apply_bus("SFX", sfx_volume)


func _apply_bus(bus_name: String, amount: float) -> void:
	var bus: int = AudioServer.get_bus_index(bus_name)
	if bus == -1:
		return
	AudioServer.set_bus_mute(bus, amount <= 0.0)
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(amount, 0.0001)))


func _load() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(path) != OK:
		return
	var saved_skin: String = str(cfg.get_value("video", "skin", SkinManager.DEFAULT_SKIN))
	skin = saved_skin if SkinManager.SKINS.has(saved_skin) else SkinManager.DEFAULT_SKIN
	fullscreen = bool(cfg.get_value("video", "fullscreen", false))
	volume = clampf(float(cfg.get_value("audio", "volume", DEFAULT_VOLUME)), 0.0, 1.0)
	music_volume = clampf(float(cfg.get_value("audio", "music", DEFAULT_VOLUME)), 0.0, 1.0)
	sfx_volume = clampf(float(cfg.get_value("audio", "sfx", DEFAULT_VOLUME)), 0.0, 1.0)


func _save_and_notify() -> void:
	if save_enabled:
		var cfg: ConfigFile = ConfigFile.new()
		cfg.set_value("video", "skin", skin)
		cfg.set_value("video", "fullscreen", fullscreen)
		cfg.set_value("audio", "volume", volume)
		cfg.set_value("audio", "music", music_volume)
		cfg.set_value("audio", "sfx", sfx_volume)
		cfg.save(path)
	changed.emit()
