extends CanvasLayer

## Cambios de escena con fundido a negro (autoload "SceneRouter").
## Siempre se procesa, asi funciona aunque el juego este en pausa, y quita la
## pausa al cambiar de escena.

signal transition_finished

const MAIN_MENU: String = "res://scenes/ui/main_menu.tscn"
const LEVEL_SELECT: String = "res://scenes/ui/level_select.tscn"
const INTRO: String = "res://scenes/cinematics/intro.tscn"
const ENDING: String = "res://scenes/cinematics/ending.tscn"
const FADE_TIME: float = 0.3

var busy: bool = false
## Si es true, el proximo nivel que se cargue muestra su tarjeta de presentacion.
## Solo se activa al llegar a un nivel con una transicion (no al instanciarlo
## directamente, como en las pruebas).
var level_card_pending: bool = false
var _curtain: ColorRect


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_curtain = ColorRect.new()
	_curtain.name = "Curtain"
	_curtain.color = Color(0.04, 0.03, 0.08, 1.0)
	_curtain.set_anchors_preset(Control.PRESET_FULL_RECT)
	_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_curtain.modulate.a = 0.0
	add_child(_curtain)


func go_to(path: String) -> void:
	_transition(func() -> void:
		level_card_pending = _is_level_path(path)
		get_tree().change_scene_to_file(path))


func reload() -> void:
	_transition(func() -> void:
		var scene: Node = get_tree().current_scene
		level_card_pending = scene != null and _is_level_path(scene.scene_file_path)
		get_tree().reload_current_scene())


## Devuelve true una sola vez si el nivel recien cargado debe mostrar la tarjeta.
func consume_level_card() -> bool:
	var pending: bool = level_card_pending
	level_card_pending = false
	return pending


func _is_level_path(path: String) -> bool:
	for info in Progress.LEVELS:
		if info["path"] == path:
			return true
	return false


## Empieza una partida nueva en un nivel (desde el selector). La primera vez
## que se empieza por el 1-1 se ve antes la intro.
func start_level(path: String) -> void:
	GameState.reset()
	if path == Progress.LEVELS[0]["path"] and not Progress.intro_seen:
		Progress.mark_intro_seen()
		go_to(INTRO)
	else:
		go_to(path)


func play_intro() -> void:
	GameState.reset()
	go_to(INTRO)


func to_level_select() -> void:
	go_to(LEVEL_SELECT)


func to_main_menu() -> void:
	go_to(MAIN_MENU)


func _transition(change: Callable) -> void:
	if busy:
		return
	busy = true
	_curtain.mouse_filter = Control.MOUSE_FILTER_STOP
	var fade_out: Tween = create_tween()
	fade_out.tween_property(_curtain, "modulate:a", 1.0, FADE_TIME)
	await fade_out.finished
	get_tree().paused = false
	change.call()
	# Un cuadro para que la escena nueva entre al arbol antes de mostrarla.
	await get_tree().process_frame
	var fade_in: Tween = create_tween()
	fade_in.tween_property(_curtain, "modulate:a", 0.0, FADE_TIME)
	await fade_in.finished
	_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	busy = false
	transition_finished.emit()
