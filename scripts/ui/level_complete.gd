extends CanvasLayer

## Pantalla de nivel completado: monedas, bonus de bandera y de tiempo, puntaje
## del nivel y aviso de record. Permite ir al siguiente nivel, al selector o
## al menu principal. Si era el ultimo nivel, ofrece ver la escena final.

@onready var title: Label = %Title
@onready var subtitle: Label = %Subtitle
@onready var coins_value: Label = %CoinsValue
@onready var flag_value: Label = %FlagValue
@onready var flag_label: Label = $Root/Panel/VBox/Grid/FlagLabel
@onready var time_value: Label = %TimeValue
@onready var score_value: Label = %ScoreValue
@onready var record_label: Label = %Record
@onready var next_button: Button = %NextButton
@onready var select_button: Button = %SelectButton
@onready var menu_button: Button = %MenuButton

var _next_path: String = ""


func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	next_button.pressed.connect(func() -> void: SceneRouter.go_to(_next_path))
	select_button.pressed.connect(SceneRouter.to_level_select)
	menu_button.pressed.connect(SceneRouter.to_main_menu)
	MenuHelpers.link_hover_to_focus([next_button, select_button, menu_button])


func show_results(data: Dictionary) -> void:
	var index: int = Progress.index_of(data["level_id"])
	var level_name: String = tr(Progress.LEVELS[index]["name"]) if index != -1 else ""
	_next_path = data["next_path"]
	var is_last: bool = _next_path == ""
	title.text = tr("COMPLETE_GAME") if is_last else tr("COMPLETE_TITLE")
	subtitle.text = "%s  %s" % [data["level_id"], level_name]
	coins_value.text = "x %d" % data["coins"]
	flag_value.text = "+%d" % data["flag_bonus"]
	flag_label.text = "COMPLETE_BEACON" if data.get("beacon", false) else "COMPLETE_FLAG"
	time_value.text = "+%d" % data["time_bonus"]
	score_value.text = "%06d" % data["score"]
	record_label.visible = data["record"]
	# En el ultimo nivel el boton principal lleva a la escena final.
	if is_last:
		_next_path = SceneRouter.ENDING
		next_button.text = tr("COMPLETE_ENDING")
	next_button.grab_focus()
