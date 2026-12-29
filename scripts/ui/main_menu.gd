extends Node2D

## Menu principal: titulo, fondo animado (nubes y colinas con parallax) y el
## protagonista corriendo de un lado al otro de la pantalla, con media vuelta
## en cada borde y algun salto de vez en cuando. Botones Jugar, Opciones y Salir.
## Se navega con teclado (flechas + Enter/Espacio) o con el mouse.

const GROUND_TILES: int = 44
const GROUND_ROW: int = 19

## Recorrido del protagonista (en pixeles de la pantalla).
const RUN_SPEED: float = 90.0
const LEFT_EDGE: float = 36.0
const RIGHT_EDGE: float = 604.0
const TURN_PAUSE: float = 0.45
const JUMP_VELOCITY: float = -260.0
const GRAVITY: float = 900.0
const JUMP_EVERY: Vector2 = Vector2(1.6, 3.4)

var _direction: float = 1.0
var _turn_timer: float = 0.0
var _jump_timer: float = 2.0
var _vertical_speed: float = 0.0
var _ground_y: float = 0.0
var _airborne: bool = false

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
	SkinManager.set_theme("pradera")
	Audio.play_music("menu")
	_ground_y = hero.position.y
	_jump_timer = randf_range(JUMP_EVERY.x, JUMP_EVERY.y)
	_build_ground()
	_apply_skin()
	SkinManager.skin_changed.connect(func(_id: String) -> void: _apply_skin())
	play_button.pressed.connect(_on_play)
	options_button.pressed.connect(_on_options)
	quit_button.pressed.connect(func() -> void: get_tree().quit())
	options_menu.closed.connect(_on_options_closed)
	# En la version web no se puede cerrar la pestana desde el juego.
	quit_button.visible = not OS.has_feature("web")
	version_label.text = "v%s" % ProjectSettings.get_setting("application/config/version", "0.12.0")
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
	hero.play("idle" if _turn_timer > 0.0 else "run")


func _process(delta: float) -> void:
	_update_hero(delta)


## Corre hacia un borde, se detiene un instante, da media vuelta y regresa.
## Cada pocos segundos salta sin dejar de avanzar.
func _update_hero(delta: float) -> void:
	if _turn_timer > 0.0:
		_turn_timer -= delta
		if _turn_timer <= 0.0:
			_direction = -_direction
			hero.flip_h = _direction < 0.0
			hero.play("run")
		return

	hero.position.x += _direction * RUN_SPEED * delta
	var reached_edge: bool = (_direction > 0.0 and hero.position.x >= RIGHT_EDGE) or (_direction < 0.0 and hero.position.x <= LEFT_EDGE)
	if reached_edge and not _airborne:
		hero.position.x = clampf(hero.position.x, LEFT_EDGE, RIGHT_EDGE)
		_turn_timer = TURN_PAUSE
		hero.play("idle")
		return

	if _airborne:
		_vertical_speed += GRAVITY * delta
		hero.position.y += _vertical_speed * delta
		hero.play("jump" if _vertical_speed < 0.0 else "fall")
		if hero.position.y >= _ground_y:
			hero.position.y = _ground_y
			_airborne = false
			hero.play("run")
	else:
		_jump_timer -= delta
		var room_ahead: float = (RIGHT_EDGE - hero.position.x) if _direction > 0.0 else (hero.position.x - LEFT_EDGE)
		if _jump_timer <= 0.0 and room_ahead > 140.0:
			_airborne = true
			_vertical_speed = JUMP_VELOCITY
			_jump_timer = randf_range(JUMP_EVERY.x, JUMP_EVERY.y)


func _on_play() -> void:
	buttons.process_mode = Node.PROCESS_MODE_DISABLED
	SceneRouter.to_level_select()


func _on_options() -> void:
	buttons.hide()
	options_menu.open()


func _on_options_closed() -> void:
	buttons.show()
	options_button.grab_focus()
