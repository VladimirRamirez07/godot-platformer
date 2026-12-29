class_name MenuHelpers
extends RefCounted

## Utilidades compartidas por los menus.


## Al pasar el mouse por un control, este toma el foco: asi el resaltado del
## mouse y el del teclado son siempre el mismo. Tambien les pone sonido:
## un "tic" al moverse entre opciones y otro al elegir.
static func link_hover_to_focus(controls: Array) -> void:
	for control in controls:
		if not control is Control:
			continue
		if not control.mouse_entered.is_connected(control.grab_focus):
			control.mouse_entered.connect(control.grab_focus)
		if not control.focus_entered.is_connected(_on_focus_sound):
			control.focus_entered.connect(_on_focus_sound)
		if control is BaseButton and not control.pressed.is_connected(_on_press_sound):
			control.pressed.connect(_on_press_sound)


static func _on_focus_sound() -> void:
	Audio.play_sfx("ui_move", 0.0, -4.0)


static func _on_press_sound() -> void:
	Audio.play_sfx("ui_select")
