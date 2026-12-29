extends CanvasLayer

## HUD: muestra puntaje, monedas y vidas (con senales de GameState) y el estilo
## visual activo; los iconos se toman del estilo actual (SkinManager).

@onready var score_label: Label = $Score/Value
@onready var coins_label: Label = $Stats/Coins/Label
@onready var lives_label: Label = $Stats/Lives/Label
@onready var coin_icon: TextureRect = $Stats/Coins/Icon
@onready var lives_icon: TextureRect = $Stats/Lives/Icon
@onready var style_label: Label = $Style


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
	style_label.text = "Estilo: %s  [Tab]" % SkinManager.label()


func _on_skin_changed(_skin_id: String) -> void:
	_apply_skin()
