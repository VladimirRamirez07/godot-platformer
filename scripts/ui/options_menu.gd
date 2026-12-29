extends Control

## Panel de opciones reutilizable (menu principal y pausa): idioma, estilo visual,
## pantalla completa, volumenes (general, musica y efectos) y borrar el
## progreso (pide confirmar). Los cambios se aplican y guardan al momento
## (autoload Settings). Esc o "Volver" lo cierran.

signal closed

@onready var skin_button: Button = %SkinButton
@onready var language_button: Button = %LanguageButton
@onready var fullscreen_check: CheckButton = %FullscreenCheck
@onready var volume_slider: HSlider = %VolumeSlider
@onready var volume_value: Label = %VolumeValue
@onready var music_slider: HSlider = %MusicSlider
@onready var music_value: Label = %MusicValue
@onready var sfx_slider: HSlider = %SfxSlider
@onready var sfx_value: Label = %SfxValue
@onready var back_button: Button = %BackButton
@onready var erase_button: Button = %EraseButton

const ERASE_TEXT: String = "OPT_ERASE"
const ERASE_CONFIRM_TEXT: String = "OPT_ERASE_CONFIRM"
const ERASED_TEXT: String = "OPT_ERASED"

var _erase_armed: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	skin_button.pressed.connect(func() -> void: Settings.next_skin(1))
	skin_button.gui_input.connect(_on_skin_button_input)
	language_button.pressed.connect(func() -> void: Settings.next_language(1))
	language_button.gui_input.connect(_on_language_button_input)
	fullscreen_check.toggled.connect(func(on: bool) -> void: Settings.set_fullscreen(on))
	volume_slider.value_changed.connect(func(value: float) -> void: Settings.set_volume(value / 100.0))
	music_slider.value_changed.connect(func(value: float) -> void: Settings.set_music_volume(value / 100.0))
	# Al mover el volumen de efectos suena uno, para escuchar como queda.
	sfx_slider.value_changed.connect(func(value: float) -> void:
		Settings.set_sfx_volume(value / 100.0)
		Audio.play_sfx("coin"))
	back_button.pressed.connect(close)
	erase_button.pressed.connect(_on_erase_pressed)
	erase_button.focus_exited.connect(_disarm_erase)
	Settings.changed.connect(_refresh)
	MenuHelpers.link_hover_to_focus([language_button, skin_button, fullscreen_check, volume_slider, music_slider, sfx_slider, erase_button, back_button])


func open() -> void:
	_disarm_erase()
	_refresh()
	show()
	language_button.grab_focus()


func close() -> void:
	if not visible:
		return
	hide()
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause")):
		get_viewport().set_input_as_handled()
		close()


func _on_skin_button_input(event: InputEvent) -> void:
	# Izquierda y derecha tambien cambian el estilo.
	if event.is_action_pressed("ui_left"):
		Settings.next_skin(-1)
		accept_event()
	elif event.is_action_pressed("ui_right"):
		Settings.next_skin(1)
		accept_event()


func _on_language_button_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_left"):
		Settings.next_language(-1)
		accept_event()
	elif event.is_action_pressed("ui_right"):
		Settings.next_language(1)
		accept_event()


func _refresh() -> void:
	language_button.text = "<  %s  >" % Settings.LANGUAGE_NAMES[Settings.language]
	skin_button.text = "<  %s  >" % SkinManager.label()
	fullscreen_check.set_pressed_no_signal(Settings.fullscreen)
	volume_slider.set_value_no_signal(roundf(Settings.volume * 100.0))
	volume_value.text = "%d%%" % roundi(Settings.volume * 100.0)
	music_slider.set_value_no_signal(roundf(Settings.music_volume * 100.0))
	music_value.text = "%d%%" % roundi(Settings.music_volume * 100.0)
	sfx_slider.set_value_no_signal(roundf(Settings.sfx_volume * 100.0))
	sfx_value.text = "%d%%" % roundi(Settings.sfx_volume * 100.0)


## El primer clic pide confirmar; el segundo borra el progreso guardado.
func _on_erase_pressed() -> void:
	if not _erase_armed:
		_erase_armed = true
		erase_button.text = ERASE_CONFIRM_TEXT
		return
	Progress.reset_progress()
	_erase_armed = false
	erase_button.text = ERASED_TEXT


func _disarm_erase() -> void:
	_erase_armed = false
	erase_button.text = ERASE_TEXT
