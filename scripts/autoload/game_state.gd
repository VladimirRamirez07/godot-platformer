extends Node

## Estado global de la partida (autoload "GameState"): monedas, vidas y puntaje.
## La interfaz y los niveles reaccionan a sus senales. Al empezar cada nivel se
## guarda una foto del estado, para calcular lo ganado en ese nivel y para
## volver a ella al reiniciarlo desde la pausa.

signal coins_changed(value: int)
signal lives_changed(value: int)
signal score_changed(value: int)

const STARTING_LIVES: int = 3

var coins: int = 0
var lives: int = STARTING_LIVES
var score: int = 0

var _level_start: Dictionary = {"coins": 0, "lives": STARTING_LIVES, "score": 0}


func add_coin(amount: int = 1) -> void:
	coins += amount
	coins_changed.emit(coins)


func add_score(points: int) -> void:
	score += points
	score_changed.emit(score)


func lose_life() -> void:
	lives = maxi(lives - 1, 0)
	lives_changed.emit(lives)


func is_game_over() -> bool:
	return lives <= 0


func reset() -> void:
	coins = 0
	lives = STARTING_LIVES
	score = 0
	coins_changed.emit(coins)
	lives_changed.emit(lives)
	score_changed.emit(score)


## Se llama al entrar a un nivel: guarda el estado de ese momento.
func begin_level() -> void:
	_level_start = {"coins": coins, "lives": lives, "score": score}


## Vuelve al estado que se tenia al entrar al nivel actual.
func restore_level_start() -> void:
	coins = _level_start["coins"]
	lives = _level_start["lives"]
	score = _level_start["score"]
	coins_changed.emit(coins)
	lives_changed.emit(lives)
	score_changed.emit(score)


func level_score() -> int:
	return score - int(_level_start["score"])


func level_coins() -> int:
	return coins - int(_level_start["coins"])
