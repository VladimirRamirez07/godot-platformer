extends CanvasLayer

## Tarjeta de presentacion antes de empezar un nivel (estilo arcade): fondo
## oscuro con el mundo, el nombre del nivel y las vidas. Pausa el juego mientras
## se ve y despues se desvanece.

signal closed

const HOLD_TIME: float = 1.6
const FADE_TIME: float = 0.35

@onready var root_control: Control = $Root
@onready var world_label: Label = %World
@onready var name_label: Label = %LevelName
@onready var lives_icon: TextureRect = %LivesIcon
@onready var lives_label: Label = %Lives


func _ready() -> void:
	layer = 80
	process_mode = Node.PROCESS_MODE_ALWAYS


func present(level_id: String) -> void:
	var index: int = Progress.index_of(level_id)
	world_label.text = tr("WORLD_N") % level_id
	name_label.text = tr(Progress.LEVELS[index]["name"]) if index != -1 else ""
	lives_icon.texture = SkinManager.frames("player").get_frame_texture("idle", 0)
	lives_label.text = "x %d" % GameState.lives
	get_tree().paused = true
	var timer: SceneTreeTimer = get_tree().create_timer(HOLD_TIME, true)
	await timer.timeout
	var tween: Tween = create_tween()
	tween.tween_property(root_control, "modulate:a", 0.0, FADE_TIME)
	await tween.finished
	get_tree().paused = false
	closed.emit()
	queue_free()
