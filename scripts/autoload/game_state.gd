extends Node

## Estado global de la partida (autoload "GameState"): monedas, vidas y puntaje.
## La interfaz y los niveles reaccionan a sus senales.

signal coins_changed(value: int)
signal lives_changed(value: int)
signal score_changed(value: int)

const STARTING_LIVES: int = 3

var coins: int = 0
var lives: int = STARTING_LIVES
var score: int = 0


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
