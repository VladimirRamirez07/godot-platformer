extends CanvasLayer

## Pantalla de game over: reintentar el nivel con una partida nueva, ir al
## selector de niveles o volver al menu principal.

@onready var retry_button: Button = %RetryButton
@onready var select_button: Button = %SelectButton
@onready var menu_button: Button = %MenuButton


func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	retry_button.pressed.connect(_on_retry)
	select_button.pressed.connect(SceneRouter.to_level_select)
	menu_button.pressed.connect(SceneRouter.to_main_menu)
	MenuHelpers.link_hover_to_focus([retry_button, select_button, menu_button])
	retry_button.grab_focus()


func _on_retry() -> void:
	GameState.reset()
	SceneRouter.reload()
