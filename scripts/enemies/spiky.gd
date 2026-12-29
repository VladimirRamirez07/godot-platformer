extends "res://scripts/enemies/walker.gd"

## Erizo: camina como el escarabajo, pero tiene puas en la espalda. No se
## puede pisar: hay que saltarlo por encima. Tocarlo desde cualquier lado
## hace dano.

const SHEET: String = "res://assets/enemies/spiky.png"


func _ready() -> void:
	stompable = false
	speed = 32.0
	super._ready()


func _build_frames() -> SpriteFrames:
	return Enemy.sheet_frames(SHEET, Vector2i(16, 16), {"walk": [[0, 1], 6.0, true]})
