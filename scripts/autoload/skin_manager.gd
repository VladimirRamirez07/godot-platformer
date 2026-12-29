extends Node

## Estilos visuales del juego (autoload "SkinManager").
## Todos los elementos graficos piden aca sus texturas y animaciones y se
## actualizan en vivo con la senal skin_changed. La accion "toggle_skin"
## (tecla Tab) alterna entre los estilos disponibles.
##
## Cada estilo vive en res://assets/skins/<id>/ con los mismos archivos:
## player.png, enemy.png, coin.png (hojas de animacion en una fila),
## spikes.png, platform.png, crumble.png, bush.png (tiles de 16 px) y
## tileset.tres (mismo orden de tiles en todos los estilos).

signal skin_changed(skin_id: String)

const DEFAULT_SKIN: String = "forgegui"
const SKIN_ORDER: Array[String] = ["forgegui", "kenney"]

const SKINS: Dictionary = {
	"forgegui": {
		"label": "ForgeGUI",
		"path": "res://assets/skins/forgegui/",
		"player": {
			"frame_size": Vector2i(24, 24),
			"anims": {
				"idle": {"frames": [0, 0, 0, 0, 0, 1], "fps": 4.0, "loop": true},
				"run": {"frames": [2, 3], "fps": 10.0, "loop": true},
				"jump": {"frames": [4], "fps": 1.0, "loop": false},
				"fall": {"frames": [5], "fps": 1.0, "loop": false},
			},
		},
		"enemy": {
			"frame_size": Vector2i(24, 24),
			"anims": {
				"walk": {"frames": [0, 1], "fps": 6.0, "loop": true},
				"squashed": {"frames": [2], "fps": 1.0, "loop": false},
			},
		},
		"coin": {
			"frame_size": Vector2i(12, 12),
			"anims": {
				"spin": {"frames": [0, 1, 2, 3], "fps": 8.0, "loop": true},
			},
		},
	},
	"kenney": {
		"label": "Kenney (CC0)",
		"path": "res://assets/skins/kenney/",
		"player": {
			"frame_size": Vector2i(24, 24),
			"anims": {
				"idle": {"frames": [0], "fps": 1.0, "loop": true},
				"run": {"frames": [0, 1], "fps": 8.0, "loop": true},
				"jump": {"frames": [1], "fps": 1.0, "loop": false},
				"fall": {"frames": [1], "fps": 1.0, "loop": false},
			},
		},
		"enemy": {
			"frame_size": Vector2i(24, 24),
			"anims": {
				"walk": {"frames": [0, 1], "fps": 6.0, "loop": true},
				"squashed": {"frames": [2], "fps": 1.0, "loop": false},
			},
		},
		"coin": {
			"frame_size": Vector2i(12, 12),
			"anims": {
				"spin": {"frames": [0, 1], "fps": 4.0, "loop": true},
			},
		},
	},
}

var current: String = DEFAULT_SKIN
var _frames_cache: Dictionary = {}
var _texture_cache: Dictionary = {}


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_skin"):
		toggle()


func label() -> String:
	return SKINS[current]["label"]


func set_skin(skin_id: String) -> void:
	if not SKINS.has(skin_id) or skin_id == current:
		return
	current = skin_id
	skin_changed.emit(current)


func toggle() -> void:
	var index: int = SKIN_ORDER.find(current)
	set_skin(SKIN_ORDER[(index + 1) % SKIN_ORDER.size()])


## Animaciones de un tipo de elemento ("player", "enemy" o "coin") en el estilo actual.
func frames(kind: String) -> SpriteFrames:
	var key: String = current + ":" + kind
	if _frames_cache.has(key):
		return _frames_cache[key]
	var definition: Dictionary = SKINS[current][kind]
	var sheet: Texture2D = load(SKINS[current]["path"] + kind + ".png")
	var size: Vector2i = definition["frame_size"]
	var sprite_frames: SpriteFrames = SpriteFrames.new()
	sprite_frames.remove_animation("default")
	var anims: Dictionary = definition["anims"]
	for anim_name in anims:
		var anim: Dictionary = anims[anim_name]
		sprite_frames.add_animation(anim_name)
		sprite_frames.set_animation_speed(anim_name, anim["fps"])
		sprite_frames.set_animation_loop(anim_name, anim["loop"])
		for index in anim["frames"]:
			var atlas: AtlasTexture = AtlasTexture.new()
			atlas.atlas = sheet
			atlas.region = Rect2(index * size.x, 0, size.x, size.y)
			sprite_frames.add_frame(anim_name, atlas)
	_frames_cache[key] = sprite_frames
	return sprite_frames


## Textura suelta del estilo actual ("spikes", "platform", "crumble", "bush").
func texture(texture_name: String) -> Texture2D:
	var key: String = current + ":" + texture_name
	if not _texture_cache.has(key):
		_texture_cache[key] = load(SKINS[current]["path"] + texture_name + ".png")
	return _texture_cache[key]


func tileset() -> TileSet:
	return load(SKINS[current]["path"] + "tileset.tres")
