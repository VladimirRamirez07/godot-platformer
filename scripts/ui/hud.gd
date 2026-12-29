extends CanvasLayer

## HUD: muestra puntaje, monedas y vidas, actualizandose con las senales de GameState.

@onready var score_label: Label = $Score/Value
@onready var coins_label: Label = $Stats/Coins/Label
@onready var lives_label: Label = $Stats/Lives/Label


func _ready() -> void:
	GameState.score_changed.connect(_on_score_changed)
	GameState.coins_changed.connect(_on_coins_changed)
	GameState.lives_changed.connect(_on_lives_changed)
	_on_score_changed(GameState.score)
	_on_coins_changed(GameState.coins)
	_on_lives_changed(GameState.lives)


func _on_score_changed(value: int) -> void:
	score_label.text = "%06d" % value


func _on_coins_changed(value: int) -> void:
	coins_label.text = "x %d" % value


func _on_lives_changed(value: int) -> void:
	lives_label.text = "x %d" % value
