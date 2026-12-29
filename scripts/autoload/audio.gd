extends Node

## Musica y efectos de sonido (autoload "Audio").
## - La musica suena en el bus "Music": cambia de tema con un fundido cruzado,
##   se repite sin cortes y baja de volumen mientras el juego esta en pausa.
## - Los jingles (nivel completado, game over) cortan la musica y no se repiten.
## - Los efectos suenan en el bus "SFX" desde un grupo de reproductores, asi
##   varios pueden sonar a la vez. play_sfx_at() solo suena si la fuente esta
##   cerca de la pantalla.
## Todo el audio se compone con tools/build_audio.py.

const MUSIC_PATH: String = "res://assets/audio/music/%s.ogg"
const SFX_PATH: String = "res://assets/audio/sfx/%s.ogg"
const MUSIC_TRACKS: Array[String] = ["menu", "pradera", "lava", "cielo", "lago", "cumbre", "intro", "ending"]
const JINGLES: Array[String] = ["clear", "gameover"]
const SFX_NAMES: Array[String] = [
	"jump", "coin", "stomp", "hurt", "fall", "splash", "stroke", "fireball", "flag", "beacon",
	"ui_move", "ui_select", "pause", "crumble", "hop",
]
const SFX_VOICES: int = 10
const CROSSFADE: float = 0.6
const PAUSE_DUCK_DB: float = -9.0
const HEARING_DISTANCE: float = 380.0

## Tema que esta sonando ("" si no hay musica).
var current_music: String = ""
## Ultimo efecto y cuantas veces sono cada uno (los usan las pruebas).
var last_sfx: String = ""
var sfx_counts: Dictionary = {}

var _music_players: Array[AudioStreamPlayer] = []
var _active: int = 0
var _sfx_players: Array[AudioStreamPlayer] = []
var _next_voice: int = 0
var _streams: Dictionary = {}
var _fade_tween: Tween
## Sin pantalla (pruebas y CI) el controlador de audio es uno de mentira que
## no libera lo reproducido: ahi solo se lleva la cuenta, sin reproducir.
var _silent: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_silent = DisplayServer.get_name() == "headless" or AudioServer.get_driver_name() == "Dummy"
	for i in range(2):
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.bus = &"Music"
		player.volume_db = -80.0
		add_child(player)
		_music_players.append(player)
	for i in range(SFX_VOICES):
		var voice: AudioStreamPlayer = AudioStreamPlayer.new()
		voice.bus = &"SFX"
		add_child(voice)
		_sfx_players.append(voice)


## Al cerrar el juego se detiene y suelta todo el audio (si algo sigue
## sonando al salir, Godot lo reporta como memoria sin liberar).
func _exit_tree() -> void:
	if _fade_tween:
		_fade_tween.kill()
	for player in _music_players + _sfx_players:
		player.stop()
		player.stream = null
	_streams.clear()


func _process(_delta: float) -> void:
	# En pausa la musica baja un poco (se escucha "de fondo").
	var target: float = PAUSE_DUCK_DB if get_tree().paused else 0.0
	var current: AudioStreamPlayer = _music_players[_active]
	if current.playing and (_fade_tween == null or not _fade_tween.is_running()):
		current.volume_db = move_toward(current.volume_db, target, 1.5)


# --- Musica ------------------------------------------------------------------------

func play_music(track: String) -> void:
	if track == current_music and (_music_players[_active].playing or _silent):
		return
	var stream: AudioStream = _load(MUSIC_PATH % track)
	if stream == null:
		return
	if "loop" in stream:
		stream.loop = true
	current_music = track
	var old: AudioStreamPlayer = _music_players[_active]
	_active = 1 - _active
	var new: AudioStreamPlayer = _music_players[_active]
	new.stream = stream
	new.volume_db = -40.0
	if _silent:
		return
	new.play()
	_crossfade(old, new)


func stop_music(fade: float = CROSSFADE) -> void:
	current_music = ""
	var player: AudioStreamPlayer = _music_players[_active]
	if _fade_tween:
		_fade_tween.kill()
	_fade_tween = create_tween()
	_fade_tween.tween_property(player, "volume_db", -60.0, maxf(fade, 0.01))
	_fade_tween.tween_callback(player.stop)


## Jingle corto: corta la musica y suena una sola vez.
func play_jingle(jingle: String) -> void:
	var stream: AudioStream = _load(MUSIC_PATH % jingle)
	if stream == null:
		return
	if "loop" in stream:
		stream.loop = false
	if _fade_tween:
		_fade_tween.kill()
	for player in _music_players:
		player.stop()
	current_music = jingle
	var player: AudioStreamPlayer = _music_players[_active]
	player.stream = stream
	player.volume_db = 0.0
	if not _silent:
		player.play()


func _crossfade(old: AudioStreamPlayer, new: AudioStreamPlayer) -> void:
	if _fade_tween:
		_fade_tween.kill()
	_fade_tween = create_tween().set_parallel(true)
	_fade_tween.tween_property(new, "volume_db", 0.0, CROSSFADE)
	if old.playing:
		_fade_tween.tween_property(old, "volume_db", -60.0, CROSSFADE)
		_fade_tween.chain().tween_callback(old.stop)


# --- Efectos -------------------------------------------------------------------------

## Reproduce un efecto. pitch_jitter varia un poco el tono para que no suene
## siempre igual (por ejemplo, las monedas seguidas).
func play_sfx(sfx_name: String, pitch_jitter: float = 0.0, volume_db: float = 0.0) -> void:
	var stream: AudioStream = _load(SFX_PATH % sfx_name)
	if stream == null:
		return
	var voice: AudioStreamPlayer = _sfx_players[_next_voice]
	_next_voice = (_next_voice + 1) % SFX_VOICES
	voice.stream = stream
	voice.volume_db = volume_db
	voice.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	if not _silent:
		voice.play()
	last_sfx = sfx_name
	sfx_counts[sfx_name] = int(sfx_counts.get(sfx_name, 0)) + 1


## Igual que play_sfx, pero solo si la fuente esta cerca del jugador (a la
## vista). Evita escuchar bolas de fuego o saltarines del otro lado del nivel.
func play_sfx_at(sfx_name: String, world_position: Vector2, volume_db: float = 0.0) -> void:
	var listener: Node2D = get_tree().get_first_node_in_group("player")
	if listener == null or listener.global_position.distance_to(world_position) > HEARING_DISTANCE:
		return
	play_sfx(sfx_name, 0.05, volume_db)


func _load(path: String) -> AudioStream:
	if not _streams.has(path):
		_streams[path] = load(path) if ResourceLoader.exists(path) else null
	return _streams[path]
