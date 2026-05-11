class_name MiniGameMode
extends Node2D

signal score_changed(score: int, target_score: int)
signal time_changed(time_left: float)
signal lives_changed(lives: int, max_lives: int)
signal finished(result: Dictionary)

var level_config: Dictionary = {}
var score := 0
var target_score := 1
var time_left := 10.0
var max_lives := 0
var lives := 0
var running := false


func setup(config: Dictionary) -> void:
	level_config = config.duplicate(true)
	target_score = int(level_config.get("target_score", target_score))
	time_left = float(level_config.get("time_limit", time_left))
	max_lives = int(level_config.get("lives", 0))
	lives = max_lives
	score = 0
	running = true
	score_changed.emit(score, target_score)
	time_changed.emit(time_left)
	lives_changed.emit(lives, max_lives)


func _process(delta: float) -> void:
	if not running:
		return

	time_left = maxf(0.0, time_left - delta)
	time_changed.emit(time_left)
	if time_left <= 0.0:
		finish(score >= target_score)


func add_score(amount: int = 1) -> void:
	if not running:
		return

	score += amount
	score_changed.emit(score, target_score)
	if score >= target_score:
		finish(true)


func finish(success: bool) -> void:
	if not running:
		return

	running = false
	finished.emit({
		"success": success,
		"score": score,
		"target_score": target_score,
		"time_left": time_left,
		"lives": lives,
		"max_lives": max_lives
	})


func lose_life(amount: int = 1) -> void:
	if not running or max_lives <= 0:
		return

	lives = maxi(0, lives - amount)
	lives_changed.emit(lives, max_lives)
	if lives <= 0:
		finish(false)
