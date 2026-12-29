class_name MenuHelpers
extends RefCounted

## Utilidades compartidas por los menus.


## Al pasar el mouse por un control, este toma el foco: asi el resaltado del
## mouse y el del teclado son siempre el mismo.
static func link_hover_to_focus(controls: Array) -> void:
	for control in controls:
		if control is Control and not control.mouse_entered.is_connected(control.grab_focus):
			control.mouse_entered.connect(control.grab_focus)
