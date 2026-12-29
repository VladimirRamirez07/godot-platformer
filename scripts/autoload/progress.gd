extends Node

## Progreso guardado entre partidas (autoload "Progress"), en user://progress.cfg:
## cuantos niveles estan desbloqueados y el mejor resultado de cada uno.
## El nombre de cada nivel es una clave de traduccion (translations/strings.csv).

signal changed

const LEVELS: Array[Dictionary] = [
	{"id": "1-1", "name": "LEVEL_1_1", "path": "res://scenes/levels/level_01.tscn"},
	{"id": "1-2", "name": "LEVEL_1_2", "path": "res://scenes/levels/level_02.tscn"},
	{"id": "1-3", "name": "LEVEL_1_3", "path": "res://scenes/levels/level_03.tscn"},
	{"id": "2-1", "name": "LEVEL_2_1", "path": "res://scenes/levels/level_04.tscn"},
	{"id": "2-2", "name": "LEVEL_2_2", "path": "res://scenes/levels/level_05.tscn"},
	{"id": "2-3", "name": "LEVEL_2_3", "path": "res://scenes/levels/level_06.tscn"},
	{"id": "2-4", "name": "LEVEL_2_4", "path": "res://scenes/levels/level_07.tscn"},
]

var path: String = "user://progress.cfg"
## Las pruebas lo apagan para no escribir el archivo de progreso.
var save_enabled: bool = true
## Cantidad de niveles que se pueden jugar (el primero siempre).
var unlocked: int = 1
## id del nivel -> {"score": int, "coins": int, "time": int}
var best: Dictionary = {}
## La intro se muestra automaticamente solo la primera vez.
var intro_seen: bool = false


## Se carga al crearse el autoload (antes que cualquier escena), asi lo que
## una escena o una prueba cambie despues no se pisa con lo guardado.
func _init() -> void:
	_load()


func level_count() -> int:
	return LEVELS.size()


func index_of(level_id: String) -> int:
	for i in range(LEVELS.size()):
		if LEVELS[i]["id"] == level_id:
			return i
	return -1


func is_unlocked(index: int) -> bool:
	return index >= 0 and index < unlocked


func is_completed(level_id: String) -> bool:
	return best.has(level_id)


func best_for(level_id: String) -> Dictionary:
	return best.get(level_id, {})


## Ruta de la escena del nivel siguiente, o "" si es el ultimo.
func next_level_path(level_id: String) -> String:
	var index: int = index_of(level_id)
	if index == -1 or index + 1 >= LEVELS.size():
		return ""
	return LEVELS[index + 1]["path"]


## Registra un nivel completado, desbloquea el siguiente y guarda.
## Devuelve true si el puntaje es un nuevo record para ese nivel.
func record_completion(level_id: String, score: int, coins: int, time_left: int) -> bool:
	var index: int = index_of(level_id)
	if index == -1:
		return false
	unlocked = clampi(maxi(unlocked, index + 2), 1, LEVELS.size())
	var previous: Dictionary = best_for(level_id)
	var is_record: bool = previous.is_empty() or score > int(previous["score"])
	if is_record:
		best[level_id] = {"score": score, "coins": coins, "time": time_left}
	_save()
	changed.emit()
	return is_record


func mark_intro_seen() -> void:
	if intro_seen:
		return
	intro_seen = true
	_save()


func reset_progress() -> void:
	unlocked = 1
	best = {}
	intro_seen = false
	_save()
	changed.emit()


func _load() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(path) != OK:
		return
	unlocked = clampi(int(cfg.get_value("progress", "unlocked", 1)), 1, LEVELS.size())
	var saved: Variant = cfg.get_value("progress", "best", {})
	best = saved if saved is Dictionary else {}
	intro_seen = bool(cfg.get_value("progress", "intro_seen", false))


func _save() -> void:
	if not save_enabled:
		return
	var cfg: ConfigFile = ConfigFile.new()
	cfg.set_value("progress", "unlocked", unlocked)
	cfg.set_value("progress", "best", best)
	cfg.set_value("progress", "intro_seen", intro_seen)
	cfg.save(path)
