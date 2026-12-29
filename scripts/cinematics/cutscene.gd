class_name Cutscene
extends Node2D

## Base para las cinematicas. Agrega franjas negras de cine, un texto que se
## escribe letra por letra y un aviso para saltar (Esc o Enter). Cada
## cinematica hereda de aqui e implementa _play() con pasos encadenados
## (await wait(), await say(), tweens...). Al terminar, o al saltarla, va a
## la escena de next_scene con un fundido.

signal finished

const BAR_HEIGHT: float = 46.0
const TYPE_SPEED: float = 38.0

## Escena a la que se va al terminar (si se deja vacio se usa _on_finished()).
@export_file("*.tscn") var next_scene: String = ""

var is_done: bool = false
var _ui: CanvasLayer
var _caption: Label
var _top_bar: ColorRect
var _bottom_bar: ColorRect


func _ready() -> void:
	get_tree().paused = false
	_build_ui()
	_open_bars()
	_run()


func _run() -> void:
	await _play()
	_finish()


## Cada cinematica escribe aqui su secuencia.
func _play() -> void:
	pass


## Se llama al terminar si no hay next_scene.
func _on_finished() -> void:
	SceneRouter.to_main_menu()


func _unhandled_input(event: InputEvent) -> void:
	if is_done:
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause") or event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		skip()


func skip() -> void:
	_finish()


# --- Pasos ---------------------------------------------------------------------

## Espera unos segundos (si la escena se libera, la secuencia se corta sola).
func wait(seconds: float) -> void:
	if is_done:
		return
	var timer: Timer = Timer.new()
	timer.one_shot = true
	timer.wait_time = maxf(seconds, 0.01)
	add_child(timer)
	timer.start()
	await timer.timeout
	timer.queue_free()


## Escribe un texto letra por letra, lo deja en pantalla y lo borra.
## text es una clave de traduccion (o un texto literal).
func say(text: String, hold: float = 2.2) -> void:
	if is_done:
		return
	text = tr(text)
	_caption.text = text
	_caption.visible_ratio = 0.0
	_caption.modulate.a = 1.0
	var type_time: float = text.length() / TYPE_SPEED
	var tween: Tween = create_tween()
	tween.tween_property(_caption, "visible_ratio", 1.0, type_time)
	await wait(type_time + hold)
	var fade: Tween = create_tween()
	fade.tween_property(_caption, "modulate:a", 0.0, 0.3)
	await wait(0.3)


func caption_text() -> String:
	return _caption.text


# --- Interno ---------------------------------------------------------------------

func _finish() -> void:
	if is_done:
		return
	is_done = true
	finished.emit()
	if next_scene != "":
		SceneRouter.go_to(next_scene)
	else:
		_on_finished()


func _build_ui() -> void:
	_ui = CanvasLayer.new()
	_ui.name = "CutsceneUI"
	_ui.layer = 40
	add_child(_ui)
	_top_bar = _bar(Vector2(0, -BAR_HEIGHT))
	_bottom_bar = _bar(Vector2(0, 360))
	_caption = Label.new()
	_caption.z_index = 1
	_caption.name = "Caption"
	# El texto va dentro de la franja de abajo, como un subtitulo.
	_caption.position = Vector2(30, 360 - BAR_HEIGHT + 4)
	_caption.size = Vector2(580, BAR_HEIGHT - 8)
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_caption.add_theme_font_size_override("font_size", 14)
	_caption.add_theme_color_override("font_color", Color(1, 0.95, 0.8))
	_caption.add_theme_color_override("font_outline_color", Color(0.07, 0.05, 0.11))
	_caption.add_theme_constant_override("outline_size", 6)
	_ui.add_child(_caption)
	var hint: Label = Label.new()
	hint.name = "SkipHint"
	hint.text = "CUT_SKIP"
	hint.position = Vector2(500, 14)
	hint.size = Vector2(130, 16)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.add_theme_font_size_override("font_size", 10)
	hint.add_theme_color_override("font_color", Color(0.75, 0.72, 0.8))
	_ui.add_child(hint)


func _bar(start: Vector2) -> ColorRect:
	var bar: ColorRect = ColorRect.new()
	bar.color = Color(0.02, 0.02, 0.04)
	bar.size = Vector2(640, BAR_HEIGHT)
	bar.position = start
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(bar)
	return bar


func _open_bars() -> void:
	var tween: Tween = create_tween().set_parallel(true)
	tween.tween_property(_top_bar, "position:y", 0.0, 0.6).set_trans(Tween.TRANS_SINE)
	tween.tween_property(_bottom_bar, "position:y", 360.0 - BAR_HEIGHT, 0.6).set_trans(Tween.TRANS_SINE)
