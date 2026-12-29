extends Node2D

## Menu principal: titulo, fondo animado (nubes, colinas y suelo con parallax
## mientras el protagonista corre) y botones Jugar, Opciones y Salir.
## Se navega con teclado (flechas + Enter/Espacio) o con el mouse.

const GROUND_TILES: int = 44
const GROUND_ROW: int = 19

@onready var ground: TileMapLayer = $Background/Ground/Tiles
@onready var hero: AnimatedSprite2D = $Hero
@onready var play_button: Button = %PlayButton
@onready var options_button: Button = %OptionsButton
@onready var quit_button: Button = %QuitButton
@onready var options_menu: Control = $UI/OptionsMenu
@onready var buttons: Control = $UI/Buttons
@onready var version_label: Label = $UI/Version


func _ready() -> void:
	get_tree().paused = false
	_build_ground()
	_apply_skin()
	SkinManager.skin_changed.connect(func(_id: String) -> void: _apply_skin())
	play_button.pressed.connect(_on_play)
	options_button.pressed.connect(_on_options)
	quit_button.pressed.connect(func() -> void: get_tree().quit())
	options_menu.closed.connect(_on_options_closed)
	# En la version web no se puede cerrar la pestana desde el juego.
	quit_button.visible = not OS.has_feature("web")
	version_label.text = "v%s" % ProjectSettings.get_setting("application/config/version", "0.7.0")
	MenuHelpers.link_hover_to_focus([play_button, options_button, quit_button])
	play_button.grab_focus()


func _build_ground() -> void:
	for x in range(GROUND_TILES):
		ground.set_cell(Vector2i(x, GROUND_ROW), 0, Vector2i(0, 0))
		ground.set_cell(Vector2i(x, GROUND_ROW + 1), 0, Vector2i(1, 0))
		ground.set_cell(Vector2i(x, GROUND_ROW + 2), 0, Vector2i(1, 0))


func _apply_skin() -> void:
	ground.tile_set = SkinManager.tileset()
	hero.sprite_frames = SkinManager.frames("player")
	hero.play("run")


func _on_play() -> void:
	buttons.process_mode = Node.PROCESS_MODE_DISABLED
	SceneRouter.start_game()


func _on_options() -> void:
	buttons.hide()
	options_menu.open()


func _on_options_closed() -> void:
	buttons.show()
	options_button.grab_focus()
