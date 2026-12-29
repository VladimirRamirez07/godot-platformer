extends CanvasLayer

## HUD: muestra puntaje, monedas y vidas (con senales de GameState), el mundo
## y el tiempo que quedan (los fija el nivel). Los iconos se toman del estilo
## visual actual (SkinManager). Con poco tiempo el reloj se pone en rojo.

@onready var score_label: Label = $Score/Value
@onready var coins_label: Label = $Stats/Coins/Label
@onready var lives_label: Label = $Stats/Lives/Label
@onready var coin_icon: TextureRect = $Stats/Coins/Icon
@onready var lives_icon: TextureRect = $Stats/Lives/Icon
@onready var world_label: Label = $World/Value
@onready var time_label: Label = $Time/Value

const LOW_TIME: int = 50
const NORMAL_COLOR: Color = Color(1, 1, 1)
const LOW_TIME_COLOR: Color = Color(1.0, 0.42, 0.36)


func _ready() -> void:
	GameState.score_changed.connect(_on_score_changed)
	GameState.coins_changed.connect(_on_coins_changed)
	GameState.lives_changed.connect(_on_lives_changed)
	SkinManager.skin_changed.connect(_on_skin_changed)
	_on_score_changed(GameState.score)
	_on_coins_changed(GameState.coins)
	_on_lives_changed(GameState.lives)
	_apply_skin()


func _on_score_changed(value: int) -> void:
	score_label.text = "%06d" % value


func _on_coins_changed(value: int) -> void:
	coins_label.text = "x %d" % value


func _on_lives_changed(value: int) -> void:
	lives_label.text = "x %d" % value


func _apply_skin() -> void:
	coin_icon.texture = SkinManager.frames("coin").get_frame_texture("spin", 0)
	lives_icon.texture = SkinManager.frames("player").get_frame_texture("idle", 0)


func _on_skin_changed(_skin_id: String) -> void:
	_apply_skin()


func set_world(level_id: String) -> void:
	world_label.text = level_id


func set_time(seconds: int) -> void:
	time_label.text = "%03d" % maxi(seconds, 0)
	time_label.add_theme_color_override("font_color", LOW_TIME_COLOR if seconds <= LOW_TIME else NORMAL_COLOR)
