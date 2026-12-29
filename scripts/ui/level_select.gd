extends Node2D

## Selector de niveles: una tarjeta por nivel con su numero, nombre y mejor
## resultado. Los niveles bloqueados se ven apagados y no se pueden elegir.
## Elegir un nivel empieza una partida nueva en el. Esc vuelve al menu.

const CARD_SIZE: Vector2 = Vector2(150, 118)
const LIGHT: Color = Color(0.98, 0.93, 0.82)
const DARK: Color = Color(0.11, 0.09, 0.17)
const MUTED: Color = Color(0.55, 0.52, 0.6)

@onready var cards_root: HBoxContainer = %Cards
@onready var back_button: Button = %BackButton
@onready var intro_button: Button = %IntroButton

var cards: Array[Button] = []


func _ready() -> void:
	get_tree().paused = false
	_build_cards()
	back_button.pressed.connect(SceneRouter.to_main_menu)
	intro_button.pressed.connect(SceneRouter.play_intro)
	MenuHelpers.link_hover_to_focus([intro_button, back_button])
	# Enfoca el nivel desbloqueado mas avanzado.
	cards[clampi(Progress.unlocked - 1, 0, cards.size() - 1)].grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		SceneRouter.to_main_menu()


func _build_cards() -> void:
	for index in range(Progress.level_count()):
		var info: Dictionary = Progress.LEVELS[index]
		var card: Button = Button.new()
		card.name = "Card%d" % (index + 1)
		card.custom_minimum_size = CARD_SIZE
		card.disabled = not Progress.is_unlocked(index)
		card.focus_mode = Control.FOCUS_NONE if card.disabled else Control.FOCUS_ALL
		var box: VBoxContainer = VBoxContainer.new()
		box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
		box.alignment = BoxContainer.ALIGNMENT_CENTER
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_theme_constant_override("separation", 2)
		card.add_child(box)
		_add_line(box, "Number", info["id"], 26)
		_add_line(box, "Name", info["name"], 13)
		var best: Dictionary = Progress.best_for(info["id"])
		if card.disabled:
			_add_line(box, "Status", "Bloqueado", 11)
		elif best.is_empty():
			_add_line(box, "Status", "Sin completar", 11)
		else:
			_add_line(box, "Status", "Récord %06d" % int(best["score"]), 11)
			_add_line(box, "Coins", "Monedas x %d" % int(best["coins"]), 11)
		var path: String = info["path"]
		card.pressed.connect(func() -> void: SceneRouter.start_level(path))
		card.focus_entered.connect(_color_card.bind(card, true))
		card.focus_exited.connect(_color_card.bind(card, false))
		cards_root.add_child(card)
		cards.append(card)
		_color_card(card, false)
	MenuHelpers.link_hover_to_focus(cards.filter(func(c: Button) -> bool: return not c.disabled))


func _add_line(box: VBoxContainer, line_name: String, text: String, size: int) -> void:
	var label: Label = Label.new()
	label.name = line_name
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", size)
	box.add_child(label)


## Texto oscuro sobre la tarjeta resaltada, claro en las demas.
func _color_card(card: Button, focused: bool) -> void:
	var color: Color = MUTED if card.disabled else (DARK if focused else LIGHT)
	for label in card.get_child(0).get_children():
		label.add_theme_color_override("font_color", color)
		label.add_theme_constant_override("outline_size", 0 if focused else 4)
