extends MiniGameMode

const PLAYER_TEXTURE_PATH := "res://assets/art/characters/player.png"
const SNAIL_TEXTURE_PATH := "res://assets/art/enemies/snail_chaser.png"
const BACKGROUND_TEXTURE_PATH := "res://assets/art/backgrounds/snail_chase_park.png"

const GRAVITY := 1850.0
const JUMP_FORCE := -720.0
const BASE_SPEED := 430.0
const MAX_SPEED := 1080.0
const SPEED_RAMP_TIME := 52.0
const LATE_PRESSURE_START_TIME := 45.0
const LATE_PRESSURE_RAMP_TIME := 15.0
const LATE_SPEED_BONUS := 145.0
const LATE_OBSTACLE_HEIGHT_BONUS := 18.0
const EARLY_MIN_OBSTACLE_GAP := 540.0
const EARLY_MAX_OBSTACLE_GAP := 760.0
const LATE_MIN_OBSTACLE_GAP := 650.0
const LATE_MAX_OBSTACLE_GAP := 760.0
const GROUND_Y := 590.0
const OBSTACLE_GROUND_Y := GROUND_Y + 78.0
const CATCH_DISTANCE := 58.0
const HURT_INVINCIBLE_TIME := 1.15
const SLOWDOWN_TIME := 1.4
const SLOWDOWN_MULTIPLIER := 0.48
const PLAYER_START_X := 360.0
const SNAIL_START_X := -18.0
const SNAIL_BASE_TARGET_X := 16.0
const SNAIL_TARGET_PROGRESS_X := 62.0
const SNAIL_OBSTACLE_PRESSURE_X := 105.0
const SNAIL_MAX_PRESSURE_X := 250.0
const SNAIL_CHASE_RATE := 1.65
const SNAIL_SLOWDOWN_CHASE_RATE := 3.8
const STAR_TARGET_SCORE := 100

var background_a: Sprite2D
var background_b: Sprite2D
var player: Sprite2D
var snail: Sprite2D
var ground_line: ColorRect
var player_texture: Texture2D
var snail_texture: Texture2D
var background_texture: Texture2D
var velocity_y := 0.0
var distance := 0.0
var elapsed_run_time := 0.0
var obstacle_timer := 0.0
var obstacles: Array[ColorRect] = []
var player_frame := Rect2(196, 0, 196, 207)
var hurt_timer := 0.0
var slowdown_timer := 0.0
var snail_pressure_x := 0.0
var hint_label: Label
var survival_seconds := 0
var cleared_obstacles := 0
var obstacle_hits := 0
var caught_count := 0


func _ready() -> void:
	player_texture = _load_texture_from_file(PLAYER_TEXTURE_PATH)
	snail_texture = _load_texture_from_file(SNAIL_TEXTURE_PATH)
	background_texture = _load_texture_from_file(BACKGROUND_TEXTURE_PATH)
	if has_node("BackgroundA"):
		_bind_scene_nodes()
	else:
		_build_scene()


func setup(config: Dictionary) -> void:
	super(config)
	target_score = STAR_TARGET_SCORE
	score = 0
	survival_seconds = 0
	cleared_obstacles = 0
	obstacle_hits = 0
	caught_count = 0
	score_changed.emit(score, target_score)


func _process(delta: float) -> void:
	if not running:
		return

	elapsed_run_time += delta
	time_left = maxf(0.0, time_left - delta)
	time_changed.emit(time_left)
	_set_score_from_time()
	if time_left <= 0.0:
		finish(true)
		return
	if not running:
		return

	var speed := _get_current_speed()
	_update_background(delta, speed * 0.35)
	_update_player(delta)
	_update_snail(delta)
	_spawn_obstacles(delta, speed)
	_update_obstacles(delta, speed)
	_update_hurt_state(delta)
	_update_slowdown(delta)
	distance += speed * delta * 0.04


func _unhandled_input(event: InputEvent) -> void:
	if not running:
		return
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("move_up"):
		_jump()
	elif event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.pressed and mouse_event.button_index == MOUSE_BUTTON_LEFT:
			_jump()
	elif event is InputEventScreenTouch:
		var touch_event := event as InputEventScreenTouch
		if touch_event.pressed:
			_jump()


func _build_scene() -> void:
	background_a = _make_background(Vector2.ZERO)
	background_a.name = "BackgroundA"
	background_b = _make_background(Vector2(1280, 0))
	background_b.name = "BackgroundB"
	add_child(background_a)
	add_child(background_b)

	ground_line = ColorRect.new()
	ground_line.name = "GroundLine"
	ground_line.color = Color(0.17, 0.12, 0.07, 0.25)
	ground_line.size = Vector2(1280, 8)
	ground_line.position = Vector2(0, OBSTACLE_GROUND_Y)
	ground_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ground_line)

	snail = Sprite2D.new()
	snail.name = "Snail"
	snail.texture = snail_texture
	snail.position = Vector2(SNAIL_START_X, GROUND_Y + 22)
	snail.scale = Vector2(0.18, 0.18)
	add_child(snail)

	player = Sprite2D.new()
	player.name = "Player"
	player.texture = player_texture
	player.region_enabled = true
	player.region_rect = player_frame
	player.flip_h = true
	player.position = Vector2(PLAYER_START_X, GROUND_Y)
	player.scale = Vector2(0.62, 0.62)
	add_child(player)

	hint_label = Label.new()
	hint_label.name = "HintLabel"
	hint_label.text = "给你 10 亿美元，但会有一只蜗牛永远追杀你，你干不干？"
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_label.add_theme_font_size_override("font_size", 28)
	hint_label.add_theme_color_override("font_color", Color(0.08, 0.07, 0.05))
	hint_label.position = Vector2(0, 102)
	hint_label.size = Vector2(1280, 92)
	hint_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hint_label)


func _bind_scene_nodes() -> void:
	background_a = $BackgroundA
	background_b = $BackgroundB
	ground_line = $GroundLine
	snail = $Snail
	player = $Player
	hint_label = $HintLabel

	background_a.texture = background_texture
	background_b.texture = background_texture
	_configure_background(background_a, Vector2.ZERO)
	_configure_background(background_b, Vector2(1280, 0))

	snail.texture = snail_texture
	player.texture = player_texture
	player.region_enabled = true
	player.region_rect = player_frame


func _make_background(pos: Vector2) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = background_texture
	_configure_background(sprite, pos)
	return sprite


func _configure_background(sprite: Sprite2D, pos: Vector2) -> void:
	sprite.centered = false
	sprite.position = pos
	sprite.scale = Vector2(1280.0 / background_texture.get_width(), 720.0 / background_texture.get_height())


func _load_texture_from_file(path: String) -> Texture2D:
	if FileAccess.file_exists("%s.import" % path):
		var texture := load(path) as Texture2D
		if texture != null:
			return texture

	var image := Image.load_from_file(path)
	if image == null:
		push_error("Cannot load image: %s" % path)
		return PlaceholderTexture2D.new()
	return ImageTexture.create_from_image(image)


func _update_background(delta: float, scroll_speed: float) -> void:
	for background in [background_a, background_b]:
		background.position.x -= scroll_speed * delta
		if background.position.x <= -1280.0:
			background.position.x += 2560.0


func _update_player(delta: float) -> void:
	velocity_y += GRAVITY * delta
	player.position.y += velocity_y * delta
	if player.position.y >= GROUND_Y:
		player.position.y = GROUND_Y
		velocity_y = 0.0


func _update_snail(delta: float) -> void:
	var chase_pressure := _get_difficulty()
	var target_x := SNAIL_BASE_TARGET_X + chase_pressure * SNAIL_TARGET_PROGRESS_X + snail_pressure_x
	target_x = maxf(target_x, snail.position.x)
	var chase_rate := SNAIL_SLOWDOWN_CHASE_RATE if slowdown_timer > 0.0 else SNAIL_CHASE_RATE

	snail.position.x = lerpf(snail.position.x, target_x, delta * chase_rate)
	snail.rotation = sin(Time.get_ticks_msec() * 0.008) * 0.035


func _jump() -> void:
	if player.position.y >= GROUND_Y - 1.0:
		velocity_y = JUMP_FORCE


func _spawn_obstacles(delta: float, speed: float) -> void:
	obstacle_timer -= delta
	if obstacle_timer > 0.0:
		return

	var difficulty := _get_difficulty()
	var late_pressure := _get_late_pressure()
	var obstacle_gap := randf_range(
		lerpf(EARLY_MIN_OBSTACLE_GAP, LATE_MIN_OBSTACLE_GAP, difficulty),
		lerpf(EARLY_MAX_OBSTACLE_GAP, LATE_MAX_OBSTACLE_GAP, difficulty)
	)
	obstacle_gap -= late_pressure * 55.0
	obstacle_timer = obstacle_gap / speed
	var obstacle := ColorRect.new()
	obstacle.color = Color(0.22, 0.16, 0.10)
	obstacle.size = Vector2(
		randf_range(42.0 + late_pressure * 4.0, 76.0 + late_pressure * 8.0),
		randf_range(
			44.0 + difficulty * 30.0,
			80.0 + difficulty * 55.0 + late_pressure * LATE_OBSTACLE_HEIGHT_BONUS
		)
	)
	obstacle.position = Vector2(1340.0, OBSTACLE_GROUND_Y - obstacle.size.y)
	obstacle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	obstacle.set_meta("cleared", false)
	obstacles.append(obstacle)
	add_child(obstacle)


func _update_obstacles(delta: float, speed: float) -> void:
	var player_rect := _get_player_collision_rect()
	for i in range(obstacles.size() - 1, -1, -1):
		var obstacle := obstacles[i]
		obstacle.position.x -= speed * delta

		if Rect2(obstacle.position, obstacle.size).intersects(player_rect):
			obstacle_hits += 1
			_set_score_from_time()
			_apply_slowdown()
			obstacles.remove_at(i)
			obstacle.queue_free()
			return

		if not bool(obstacle.get_meta("cleared", false)) and obstacle.position.x + obstacle.size.x < player_rect.position.x:
			obstacle.set_meta("cleared", true)
			cleared_obstacles += 1
			_set_score_from_time()

		if obstacle.position.x < -100.0:
			obstacles.remove_at(i)
			obstacle.queue_free()

	if player.position.x - 72.0 <= snail.position.x + CATCH_DISTANCE:
		_take_snail_hit()


func _get_player_collision_rect() -> Rect2:
	var rect_size := Vector2(74, 168)
	return Rect2(player.position - Vector2(rect_size.x * 0.5, 90), rect_size)


func _set_score_from_time() -> void:
	var survival_time := float(level_config.get("time_limit", target_score)) - time_left
	survival_seconds = clampi(floori(survival_time), 0, int(level_config.get("time_limit", target_score)))
	_set_score(_calculate_final_score())


func _calculate_final_score() -> int:
	var life_score := lives * 10
	var operation_score := cleared_obstacles * 2
	var penalty := caught_count * 8 + obstacle_hits * 3
	return maxi(0, survival_seconds + life_score + operation_score - penalty)


func _set_score(new_score: int) -> void:
	if new_score == score:
		return

	score = new_score
	score_changed.emit(score, target_score)


func _get_current_speed() -> float:
	var difficulty := _get_difficulty()
	var speed := lerpf(BASE_SPEED, MAX_SPEED, difficulty)
	speed += _get_late_pressure() * LATE_SPEED_BONUS
	if slowdown_timer > 0.0:
		speed *= SLOWDOWN_MULTIPLIER
	return speed


func _get_difficulty() -> float:
	var time_pressure := clampf(elapsed_run_time / SPEED_RAMP_TIME, 0.0, 1.0)
	return pow(time_pressure, 1.35)


func _get_late_pressure() -> float:
	var pressure := clampf((elapsed_run_time - LATE_PRESSURE_START_TIME) / LATE_PRESSURE_RAMP_TIME, 0.0, 1.0)
	return pressure * pressure * (3.0 - 2.0 * pressure)


func _apply_slowdown() -> void:
	if not running:
		return

	slowdown_timer = SLOWDOWN_TIME
	snail_pressure_x = minf(SNAIL_MAX_PRESSURE_X, snail_pressure_x + SNAIL_OBSTACLE_PRESSURE_X)


func _take_snail_hit() -> void:
	if hurt_timer > 0.0 or not running:
		return

	caught_count += 1
	_set_score_from_time()
	lose_life()
	if not running:
		return

	hurt_timer = HURT_INVINCIBLE_TIME
	_reset_chase_positions()


func _reset_chase_positions() -> void:
	player.position = Vector2(PLAYER_START_X, GROUND_Y)
	snail.position = Vector2(SNAIL_START_X, GROUND_Y + 22)
	velocity_y = 0.0
	slowdown_timer = 0.0
	snail_pressure_x = 0.0
	elapsed_run_time = maxf(0.0, elapsed_run_time - 5.0)
	for obstacle in obstacles:
		obstacle.queue_free()
	obstacles.clear()
	obstacle_timer = 0.7


func _update_hurt_state(delta: float) -> void:
	if hurt_timer <= 0.0:
		player.modulate = Color.WHITE
		return

	hurt_timer = maxf(0.0, hurt_timer - delta)
	player.modulate = Color(1, 1, 1, 0.35) if int(hurt_timer * 12.0) % 2 == 0 else Color.WHITE


func _update_slowdown(delta: float) -> void:
	if slowdown_timer <= 0.0:
		return

	slowdown_timer = maxf(0.0, slowdown_timer - delta)


func finish(success: bool) -> void:
	if not running:
		return

	_set_score_from_time()
	running = false
	finished.emit({
		"success": success,
		"score": score,
		"target_score": STAR_TARGET_SCORE,
		"time_left": time_left,
		"lives": lives,
		"max_lives": max_lives,
		"survival_score": survival_seconds,
		"life_score": lives * 10,
		"operation_score": cleared_obstacles * 2,
		"penalty_score": caught_count * 8 + obstacle_hits * 3,
		"cleared_obstacles": cleared_obstacles,
		"caught_count": caught_count,
		"obstacle_hits": obstacle_hits,
		"report_text": "分数 %d" % score
	})
