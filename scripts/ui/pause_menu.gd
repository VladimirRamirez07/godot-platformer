extends CanvasLayer

## Menu de pausa del nivel: Esc o P pausa el juego y muestra Continuar,
## Reiniciar nivel, Opciones y Menu principal. Se procesa aunque el arbol
## este en pausa.

@onready var root_control: Control = $Root
@onready var buttons: Control = %Buttons
@onready var resume_button: Button = %ResumeButton
@onready var restart_button: Button = %RestartButton
@onready var options_button: Button = %OptionsButton
@onready var menu_button: Button = %MenuButton
@onready var options_menu: Control = $Root/OptionsMenu

## El nivel lo apaga al terminar (meta o game over) para que Esc no abra la pausa.
var enabled: bool = true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	root_control.hide()
	resume_button.pressed.connect(resume)
	restart_button.pressed.connect(_on_restart)
	options_button.pressed.connect(_on_options)
	menu_button.pressed.connect(_on_main_menu)
	options_menu.closed.connect(_on_options_closed)
	MenuHelpers.link_hover_to_focus([resume_button, restart_button, options_button, menu_button])


func is_open() -> bool:
	return root_control.visible


func _unhandled_input(event: InputEvent) -> void:
	if SceneRouter.busy or options_menu.visible or not enabled:
		return
	# Si el juego ya esta en pausa por otra cosa (la tarjeta del nivel), no se abre.
	if get_tree().paused and not is_open():
		return
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		if is_open():
			resume()
		else:
			pause()


func pause() -> void:
	if is_open() or not enabled:
		return
	get_tree().paused = true
	Audio.play_sfx("pause")
	root_control.show()
	buttons.show()
	resume_button.grab_focus()


func resume() -> void:
	if not is_open():
		return
	options_menu.close()
	root_control.hide()
	get_tree().paused = false


func _on_restart() -> void:
	# Vuelve al puntaje, monedas y vidas con que se entro al nivel.
	GameState.restore_level_start()
	SceneRouter.reload()


func _on_options() -> void:
	buttons.hide()
	options_menu.open()


func _on_options_closed() -> void:
	if not is_open():
		return
	buttons.show()
	options_button.grab_focus()


func _on_main_menu() -> void:
	SceneRouter.to_main_menu()
