extends MiniGameMode

const ARENA_SIZE := Vector2(1280, 720)
const PLAYER_SIZE := Vector2(72, 82)
const PLATFORM_SIZE := Vector2(178, 46)
const JOYSTICK_CENTER := Vector2(156, 568)
const JOYSTICK_RADIUS := 86.0
const JOYSTICK_KNOB_RADIUS := 31.0
const JOYSTICK_DEADZONE := 0.18
const GRAVITY := 1700.0
const MIN_JUMP_VELOCITY := -600.0
const MAX_JUMP_VELOCITY := -880.0
const MAX_CHARGE_TIME := 0.72
const FRAGILE_JUMP_RATIO := 0.78
const FRAGILE_BREAK_DELAY := 0.48
const MOVE_SPEED := 380.0
const CAMERA_FOLLOW_Y := 255.0
const PLATFORM_GAP_MIN := 88.0
const PLATFORM_GAP_MAX := 126.0
const STAR_LIGHT_MAX := 100.0
const STAR_LIGHT_START := 78.0
const STAR_LIGHT_DRAIN := 5.8
const SMALL_STAR_VALUE := 18.0
const BIG_STAR_AVAILABLE_TIME := 60.0
const DISTANCE_PIXELS_PER_METER := 100.0
const CHARGE_SPARKLE_COUNT := 10
const CHARGE_RING_SEGMENTS := 44

@export var platform_normal_texture: Texture2D
@export var platform_fragile_texture: Texture2D
@export var platform_moving_texture: Texture2D
@export var star_small_texture: Texture2D
@export var star_big_texture: Texture2D

@onready var background: Sprite2D = $Background
@onready var parallax_background: Sprite2D = $SkyOverlay
@onready var player: Sprite2D = $Player
@onready var star_light_back: ColorRect = $StarLightBack
@onready var star_light_fill: ColorRect = $StarLightFill
@onready var charge_back: ColorRect = $ChargeBack
@onready var charge_fill: ColorRect = $ChargeFill
@onready var hint_label: Label = $HintLabel
@onready var big_star_hint_label: Label = $BigStarHintLabel
@onready var joystick_view = $TouchControlsLayer/VirtualJoystick

var platform_textures: Dictionary = {}
var rng := RandomNumberGenerator.new()

var player_world := Vector2(640, 540)
var player_velocity := Vector2.ZERO
var camera_top := 0.0
var highest_platform_y := 620.0
var star_light := STAR_LIGHT_START
var elapsed_time := 0.0
var collected_stars := 0
var max_height := 0.0
var big_star_spawned := false
var big_star_world_position := Vector2.ZERO
var final_report_text := ""
var grounded := false
var is_charging := false
var charge_time := 0.0
var current_platform: Dictionary = {}
var joystick_touch_index := -1
var joystick_mouse_active := false
var joystick_direction := Vector2.ZERO
var touch_control_by_index: Dictionary = {}
var charge_effect_root: Node2D
var charge_outer_ring: Line2D
var charge_inner_ring: Line2D
var charge_sparkles: Array[Sprite2D] = []
var charge_effect_phase := 0.0

var platforms: Array[Dictionary] = []
var stars: Array[Dictionary] = []


func _ready() -> void:
	rng.randomize()
	platform_textures = {
		"normal": platform_normal_texture,
		"fragile": platform_fragile_texture,
		"moving": platform_moving_texture
	}
	player.z_index = 5
	_create_charge_effects()


func setup(config: Dictionary) -> void:
	super(config)
	target_score = int(STAR_LIGHT_MAX)
	score = int(roundf(STAR_LIGHT_START))
	time_left = BIG_STAR_AVAILABLE_TIME
	elapsed_time = 0.0
	collected_stars = 0
	max_height = 0.0
	star_light = STAR_LIGHT_START
	big_star_spawned = false
	big_star_world_position = Vector2.ZERO
	final_report_text = ""
	grounded = true
	is_charging = false
	charge_time = 0.0
	_reset_touch_controls()
	current_platform = {}
	player_world = Vector2(640, 568)
	player_velocity = Vector2.ZERO
	camera_top = 0.0
	highest_platform_y = 620.0
	_clear_world()
	_spawn_initial_platforms()
	_update_world_nodes()
	_update_star_light_ui()
	score_changed.emit(collected_stars, target_score)
	time_changed.emit(time_left)


func _input(event: InputEvent) -> void:
	if not running:
		return

	if event is InputEventScreenTouch:
		_handle_screen_touch(event as InputEventScreenTouch)
	elif event is InputEventScreenDrag:
		_handle_screen_drag(event as InputEventScreenDrag)
	elif event is InputEventMouseMotion:
		var motion_event := event as InputEventMouseMotion
		if joystick_mouse_active:
			_set_joystick_from_point(motion_event.position)
			get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if not running:
		return

	if event.is_action_pressed("ui_accept") or event.is_action_pressed("move_up"):
		_start_charge()
	elif event.is_action_released("ui_accept") or event.is_action_released("move_up"):
		_release_jump()
	elif event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.button_index == MOUSE_BUTTON_LEFT:
			if _handle_mouse_joystick(mouse_event):
				get_viewport().set_input_as_handled()
				return
			if mouse_event.pressed:
				_start_charge()
			else:
				_release_jump()
	elif event is InputEventScreenTouch:
		return


func _process(delta: float) -> void:
	if not running:
		return

	elapsed_time += delta
	time_left = maxf(0.0, BIG_STAR_AVAILABLE_TIME - elapsed_time)
	time_changed.emit(time_left)

	_update_input(delta)
	_update_platforms(delta)
	_update_charge(delta)
	_update_physics(delta)
	_update_camera()
	_ensure_platforms()
	_update_stars(delta)
	if not running:
		return
	_update_star_light(delta)
	if not running:
		return
	_cleanup_below_camera()
	_update_world_nodes()
	_update_charge_effects(delta)
	_update_hint()

	if player_world.y - camera_top > ARENA_SIZE.y:
		_finish_jump(false, "星光散了，刘看山掉出了云层。")


func _update_input(delta: float) -> void:
	var direction := 0.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		direction -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		direction += 1.0
	direction += joystick_direction.x

	player_velocity.x = move_toward(player_velocity.x, direction * MOVE_SPEED, MOVE_SPEED * 7.0 * delta)
	player_world.x += player_velocity.x * delta
	if player_world.x < -PLAYER_SIZE.x:
		player_world.x = ARENA_SIZE.x + PLAYER_SIZE.x
	elif player_world.x > ARENA_SIZE.x + PLAYER_SIZE.x:
		player_world.x = -PLAYER_SIZE.x


func _update_physics(delta: float) -> void:
	if grounded:
		_snap_to_current_platform()
		return

	var previous_bottom := player_world.y + PLAYER_SIZE.y * 0.42
	player_velocity.y += GRAVITY * delta
	player_world.y += player_velocity.y * delta

	if player_velocity.y <= 0.0:
		return

	var current_bottom := player_world.y + PLAYER_SIZE.y * 0.42
	for platform in platforms:
		if bool(platform.get("broken", false)):
			continue
		var platform_pos := platform["position"] as Vector2
		var half_width := float(platform.get("width", PLATFORM_SIZE.x)) * 0.5
		var platform_top := platform_pos.y - PLATFORM_SIZE.y * 0.38
		var within_x := absf(player_world.x - platform_pos.x) <= half_width + PLAYER_SIZE.x * 0.28
		var crossed_top := previous_bottom <= platform_top and current_bottom >= platform_top
		if within_x and crossed_top:
			_land_on_platform(platform, platform_top)
			if String(platform.get("type", "normal")) == "fragile":
				_start_fragile_break(platform)
			return


func _update_camera() -> void:
	var desired_top := player_world.y - CAMERA_FOLLOW_Y
	if desired_top < camera_top:
		camera_top = desired_top
	max_height = maxf(max_height, -camera_top)


func _update_platforms(delta: float) -> void:
	for platform in platforms:
		if bool(platform.get("breaking", false)):
			var break_timer := float(platform.get("break_timer", 0.0)) - delta
			platform["break_timer"] = break_timer
			if break_timer <= 0.0:
				platform["broken"] = true

		if String(platform.get("type", "normal")) != "moving":
			continue
		var direction := float(platform.get("direction", 1.0))
		var speed := float(platform.get("speed", 96.0))
		var base_x := float(platform.get("base_x", 640.0))
		var movement_range := float(platform.get("range", 160.0))
		var pos := platform["position"] as Vector2
		var old_x := pos.x
		pos.x += direction * speed * delta
		if pos.x < base_x - movement_range or pos.x > base_x + movement_range:
			direction *= -1.0
			pos.x = clampf(pos.x, base_x - movement_range, base_x + movement_range)
		platform["position"] = pos
		platform["direction"] = direction
		if grounded and current_platform == platform:
			player_world.x += pos.x - old_x


func _ensure_platforms() -> void:
	while highest_platform_y > camera_top - 140.0:
		var y := highest_platform_y - rng.randf_range(PLATFORM_GAP_MIN, PLATFORM_GAP_MAX)
		var x := rng.randf_range(128.0, 1152.0)
		var platform_type := _pick_platform_type()
		_spawn_platform(Vector2(x, y), platform_type)
		highest_platform_y = y
		if rng.randf() < 0.62:
			_spawn_small_star(Vector2(clampf(x + rng.randf_range(-76.0, 76.0), 64.0, 1216.0), y - rng.randf_range(58.0, 92.0)))

	if elapsed_time >= BIG_STAR_AVAILABLE_TIME and not big_star_spawned:
		big_star_spawned = true
		_spawn_big_star(Vector2(rng.randf_range(170.0, 1110.0), camera_top - 120.0))


func _pick_platform_type() -> String:
	var roll := rng.randf()
	if roll < 0.58:
		return "normal"
	if roll < 0.80:
		return "fragile"
	return "moving"


func _spawn_initial_platforms() -> void:
	_spawn_platform(Vector2(640, 620), "normal")
	_spawn_platform(Vector2(460, 510), "normal")
	_spawn_platform(Vector2(800, 405), "moving")
	_spawn_small_star(Vector2(800, 318))
	highest_platform_y = 405.0
	_ensure_platforms()


func _spawn_platform(pos: Vector2, platform_type: String) -> void:
	var sprite := Sprite2D.new()
	sprite.name = "%sPlatform" % platform_type.capitalize()
	sprite.texture = platform_textures.get(platform_type, platform_textures["normal"])
	sprite.scale = _scale_for_width(sprite.texture, PLATFORM_SIZE.x)
	sprite.position = pos - Vector2(0, camera_top)
	sprite.z_index = 1
	add_child(sprite)

	var platform := {
		"node": sprite,
		"position": pos,
		"type": platform_type,
		"width": PLATFORM_SIZE.x,
		"broken": false
	}
	if platform_type == "moving":
		platform["base_x"] = pos.x
		platform["range"] = rng.randf_range(120.0, 210.0)
		platform["speed"] = rng.randf_range(78.0, 128.0)
		platform["direction"] = -1.0 if rng.randf() < 0.5 else 1.0
	platforms.append(platform)


func _spawn_small_star(pos: Vector2) -> void:
	_spawn_star(pos, false)


func _spawn_big_star(pos: Vector2) -> void:
	big_star_world_position = pos
	_spawn_star(pos, true)


func _spawn_star(pos: Vector2, is_big: bool) -> void:
	var sprite := Sprite2D.new()
	sprite.name = "BigStar" if is_big else "SmallStar"
	sprite.texture = star_big_texture if is_big else star_small_texture
	sprite.scale = _scale_for_width(sprite.texture, 92.0 if is_big else 48.0)
	sprite.position = pos - Vector2(0, camera_top)
	sprite.z_index = 4
	add_child(sprite)
	stars.append({
		"node": sprite,
		"position": pos,
		"big": is_big,
		"phase": rng.randf_range(0.0, TAU)
	})


func _update_stars(delta: float) -> void:
	for i in range(stars.size() - 1, -1, -1):
		var star := stars[i]
		var pos := star["position"] as Vector2
		var is_big := bool(star.get("big", false))
		var radius := 58.0 if is_big else 36.0
		if player_world.distance_to(pos) <= radius:
			var collected_node := star.get("node") as Node
			if collected_node != null:
				collected_node.queue_free()
			stars.remove_at(i)
			if is_big:
				_finish_jump(true, "刘看山接住了大星星，星光满格冲上云端。")
			else:
				collected_stars += 1
				star_light = minf(STAR_LIGHT_MAX, star_light + SMALL_STAR_VALUE)
				score = roundi(star_light)
				score_changed.emit(collected_stars, target_score)
			continue

		var node := star.get("node") as Sprite2D
		if node != null:
			var phase := float(star.get("phase", 0.0)) + delta * 3.0
			star["phase"] = phase
			node.rotation = sin(phase) * (0.10 if is_big else 0.16)
			node.scale = _scale_for_width(node.texture, 92.0 if is_big else 48.0) * (1.0 + sin(phase * 1.6) * 0.05)


func _update_star_light(delta: float) -> void:
	if not running:
		return
	star_light = maxf(0.0, star_light - STAR_LIGHT_DRAIN * delta)
	score = roundi(star_light)
	_update_star_light_ui()
	if star_light <= 0.0:
		_finish_jump(false, "星光太低，刘看山没力气继续往上跳了。")


func _update_star_light_ui() -> void:
	if star_light_fill == null:
		return
	var ratio := clampf(star_light / STAR_LIGHT_MAX, 0.0, 1.0)
	star_light_fill.size.x = star_light_back.size.x * ratio
	star_light_fill.color = Color(1.0, 0.78, 0.12, 0.96).lerp(Color(0.96, 0.25, 0.12, 0.96), 1.0 - ratio)
	if charge_fill != null and charge_back != null:
		var charge_ratio := clampf(charge_time / MAX_CHARGE_TIME, 0.0, 1.0)
		charge_fill.size.x = charge_back.size.x * charge_ratio
		charge_fill.color = Color(0.28, 0.72, 1.0, 0.88).lerp(Color(1.0, 0.86, 0.18, 0.94), charge_ratio)


func _update_world_nodes() -> void:
	var offset := Vector2(0, camera_top)
	player.position = player_world - offset
	player.flip_h = player_velocity.x < -8.0
	player.rotation = clampf(player_velocity.x / MOVE_SPEED, -1.0, 1.0) * 0.08
	if is_charging:
		player.scale = Vector2(0.42 + charge_time * 0.035, 0.42 - charge_time * 0.025)
	else:
		player.scale = player.scale.lerp(Vector2(0.42, 0.42), 0.22)
	background.position.y = fmod(-camera_top * 0.10, ARENA_SIZE.y)
	parallax_background.position.y = background.position.y - ARENA_SIZE.y

	for platform in platforms:
		var sprite := platform.get("node") as Sprite2D
		if sprite == null:
			continue
		sprite.position = (platform["position"] as Vector2) - offset
		if String(platform.get("type", "normal")) == "moving":
			sprite.rotation = sin(Time.get_ticks_msec() * 0.004) * 0.02

	for star in stars:
		var sprite := star.get("node") as Sprite2D
		if sprite != null:
			sprite.position = (star["position"] as Vector2) - offset

	if charge_effect_root != null:
		charge_effect_root.position = player.position + Vector2(0, PLAYER_SIZE.y * 0.18)


func _cleanup_below_camera() -> void:
	for i in range(platforms.size() - 1, -1, -1):
		var pos := platforms[i]["position"] as Vector2
		if pos.y - camera_top > ARENA_SIZE.y + 160.0 or bool(platforms[i].get("broken", false)):
			var node := platforms[i].get("node") as Node
			if node != null:
				node.queue_free()
			platforms.remove_at(i)

	for i in range(stars.size() - 1, -1, -1):
		var pos := stars[i]["position"] as Vector2
		if pos.y - camera_top > ARENA_SIZE.y + 120.0:
			var node := stars[i].get("node") as Node
			if node != null:
				node.queue_free()
			stars.remove_at(i)


func _start_fragile_break(platform: Dictionary) -> void:
	if bool(platform.get("breaking", false)) or bool(platform.get("broken", false)):
		return
	platform["breaking"] = true
	platform["break_timer"] = FRAGILE_BREAK_DELAY
	var sprite := platform.get("node") as Sprite2D
	if sprite == null:
		return
	var tween := sprite.create_tween()
	tween.set_loops(3)
	tween.tween_property(sprite, "rotation", -0.05, 0.05)
	tween.tween_property(sprite, "rotation", 0.05, 0.05)


func _break_platform(platform: Dictionary) -> void:
	platform["broken"] = true
	var sprite := platform.get("node") as Sprite2D
	if sprite == null:
		return
	var tween := sprite.create_tween()
	tween.set_parallel(true)
	tween.tween_property(sprite, "modulate:a", 0.0, 0.18)
	tween.tween_property(sprite, "rotation", rng.randf_range(-0.24, 0.24), 0.18)
	tween.tween_property(sprite, "position:y", sprite.position.y + 34.0, 0.18)


func _update_hint() -> void:
	if hint_label != null:
		hint_label.text = ""
	if big_star_hint_label != null:
		if big_star_spawned:
			big_star_hint_label.text = "大星星出现了，收集它完成挑战"
		elif grounded:
			big_star_hint_label.text = "选择起跳时机，但别让星光耗尽"
		else:
			big_star_hint_label.text = "%02d 秒后出现大星星" % ceili(time_left)


func _finish_jump(success: bool, report_text: String) -> void:
	if not running:
		return
	final_report_text = report_text
	finish(success)


func _get_distance_to_big_star_meters(success: bool) -> Variant:
	if success:
		return 0.0
	if not big_star_spawned:
		return null

	var distance_pixels := player_world.distance_to(big_star_world_position)
	return snappedf(distance_pixels / DISTANCE_PIXELS_PER_METER, 0.1)


func finish(success: bool) -> void:
	if not running:
		return
	_reset_touch_controls()
	running = false
	finished.emit({
		"success": success,
		"score": target_score if success else roundi(star_light),
		"target_score": target_score,
		"time_left": time_left,
		"survival_seconds": floori(elapsed_time),
		"collected_stars": collected_stars,
		"big_star_spawned": big_star_spawned,
		"distance_to_big_star_meters": _get_distance_to_big_star_meters(success),
		"lives": 0,
		"max_lives": 0,
		"report_text": final_report_text if not final_report_text.is_empty() else ("挑战成功：刘看山带着星光跳到了云端。" if success else "挑战失败：星光耗尽或掉出平台。")
	})


func _clear_world() -> void:
	for platform in platforms:
		var node := platform.get("node") as Node
		if node != null:
			node.queue_free()
	for star in stars:
		var node := star.get("node") as Node
		if node != null:
			node.queue_free()
	platforms.clear()
	stars.clear()
	if charge_effect_root != null:
		charge_effect_root.visible = false


func _land_on_platform(platform: Dictionary, platform_top: float) -> void:
	current_platform = platform
	grounded = true
	is_charging = false
	charge_time = 0.0
	player_world.y = platform_top - PLAYER_SIZE.y * 0.42
	player_velocity.y = 0.0
	_update_charge_effects(0.0)
	_update_star_light_ui()


func _snap_to_current_platform() -> void:
	if current_platform.is_empty() or bool(current_platform.get("broken", false)):
		grounded = false
		current_platform = {}
		return

	var platform_pos := current_platform["position"] as Vector2
	var half_width := float(current_platform.get("width", PLATFORM_SIZE.x)) * 0.5 + PLAYER_SIZE.x * 0.32
	if absf(player_world.x - platform_pos.x) > half_width:
		grounded = false
		current_platform = {}
		return

	var platform_top := platform_pos.y - PLATFORM_SIZE.y * 0.38
	player_world.y = platform_top - PLAYER_SIZE.y * 0.42
	player_velocity.y = 0.0


func _start_charge() -> void:
	if not grounded:
		return
	if String(current_platform.get("type", "normal")) == "fragile":
		_jump_with_ratio(FRAGILE_JUMP_RATIO)
		return
	is_charging = true
	_update_charge_effects(0.0)


func _release_jump() -> void:
	if not is_charging or not grounded:
		return
	var ratio := clampf(charge_time / MAX_CHARGE_TIME, 0.0, 1.0)
	_jump_with_ratio(ratio)


func _jump_with_ratio(ratio: float) -> void:
	var jump_ratio := clampf(ratio, 0.0, 1.0)
	_spawn_charge_release_burst(jump_ratio)
	player_velocity.y = lerpf(MIN_JUMP_VELOCITY, MAX_JUMP_VELOCITY, jump_ratio)
	grounded = false
	is_charging = false
	charge_time = 0.0
	current_platform = {}
	_update_charge_effects(0.0)
	_update_star_light_ui()


func _update_charge(delta: float) -> void:
	if is_charging and grounded:
		charge_time = minf(MAX_CHARGE_TIME, charge_time + delta)
	elif not is_charging:
		charge_time = move_toward(charge_time, 0.0, delta * 3.0)
	_update_star_light_ui()


func _create_charge_effects() -> void:
	charge_effect_root = Node2D.new()
	charge_effect_root.name = "ChargeJumpEffect"
	charge_effect_root.z_index = 6
	charge_effect_root.visible = false
	add_child(charge_effect_root)

	charge_outer_ring = _make_charge_ring(5.0, Color(0.48, 0.86, 1.0, 0.0))
	charge_inner_ring = _make_charge_ring(3.0, Color(1.0, 0.88, 0.24, 0.0))
	charge_effect_root.add_child(charge_outer_ring)
	charge_effect_root.add_child(charge_inner_ring)

	for index in range(CHARGE_SPARKLE_COUNT):
		var sparkle := Sprite2D.new()
		sparkle.name = "ChargeSparkle%d" % index
		sparkle.texture = star_small_texture
		sparkle.centered = true
		sparkle.modulate = Color(1.0, 0.92, 0.36, 0.0)
		sparkle.scale = _scale_for_width(star_small_texture, 16.0)
		sparkle.set_meta("phase", float(index) / float(CHARGE_SPARKLE_COUNT) * TAU)
		charge_effect_root.add_child(sparkle)
		charge_sparkles.append(sparkle)


func _make_charge_ring(width: float, color: Color) -> Line2D:
	var ring := Line2D.new()
	ring.closed = true
	ring.width = width
	ring.default_color = color
	ring.antialiased = true
	ring.points = _make_circle_points(1.0)
	return ring


func _make_circle_points(radius: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for index in range(CHARGE_RING_SEGMENTS):
		var angle := float(index) / float(CHARGE_RING_SEGMENTS) * TAU
		points.append(Vector2(cos(angle), sin(angle)) * radius)
	return points


func _update_charge_effects(delta: float) -> void:
	if charge_effect_root == null:
		return

	charge_effect_phase += delta
	var ratio := clampf(charge_time / MAX_CHARGE_TIME, 0.0, 1.0)
	var active := is_charging and grounded and ratio > 0.0
	charge_effect_root.visible = active
	if not active:
		return

	charge_effect_root.position = player.position + Vector2(0, PLAYER_SIZE.y * 0.18)
	var pulse := sin(charge_effect_phase * 9.0) * 2.0
	var outer_radius := 38.0 + ratio * 25.0 + pulse
	var inner_radius := 21.0 + ratio * 14.0 - pulse * 0.4
	charge_outer_ring.points = _make_circle_points(outer_radius)
	charge_inner_ring.points = _make_circle_points(inner_radius)
	charge_outer_ring.default_color = Color(0.48, 0.86, 1.0, 0.18 + ratio * 0.38)
	charge_inner_ring.default_color = Color(1.0, 0.88, 0.24, 0.20 + ratio * 0.48)
	charge_outer_ring.rotation = -charge_effect_phase * (0.9 + ratio * 0.6)
	charge_inner_ring.rotation = charge_effect_phase * (1.4 + ratio * 0.9)

	for index in range(charge_sparkles.size()):
		var sparkle := charge_sparkles[index]
		var phase := float(sparkle.get_meta("phase", 0.0))
		var orbit := phase + charge_effect_phase * (1.8 + ratio * 1.4)
		var radius := 30.0 + ratio * 32.0 + sin(charge_effect_phase * 5.0 + phase) * 5.0
		sparkle.position = Vector2(cos(orbit) * radius, sin(orbit) * radius * 0.42 - 6.0)
		sparkle.rotation = orbit + charge_effect_phase * 2.0
		sparkle.modulate = Color(1.0, 0.94, 0.42, clampf(0.14 + ratio * 0.68 + sin(charge_effect_phase * 6.0 + phase) * 0.12, 0.0, 0.86))
		sparkle.scale = _scale_for_width(star_small_texture, 11.0 + ratio * 13.0)


func _spawn_charge_release_burst(ratio: float) -> void:
	if charge_effect_root == null:
		return

	var burst_origin := player.position + Vector2(0, PLAYER_SIZE.y * 0.18)
	var burst_ring := _make_charge_ring(6.0, Color(1.0, 0.86, 0.22, 0.78))
	burst_ring.name = "ChargeReleaseRing"
	burst_ring.position = burst_origin
	burst_ring.z_index = 7
	burst_ring.points = _make_circle_points(30.0 + ratio * 20.0)
	add_child(burst_ring)

	var ring_tween := burst_ring.create_tween()
	ring_tween.set_parallel(true)
	ring_tween.tween_property(burst_ring, "points", _make_circle_points(82.0 + ratio * 48.0), 0.24).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	ring_tween.tween_property(burst_ring, "modulate:a", 0.0, 0.24).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	ring_tween.finished.connect(burst_ring.queue_free)

	var sparkle_count := 6 + roundi(ratio * 7.0)
	for index in range(sparkle_count):
		var sparkle := Sprite2D.new()
		sparkle.name = "ChargeReleaseSparkle"
		sparkle.texture = star_small_texture
		sparkle.centered = true
		sparkle.position = burst_origin
		sparkle.scale = _scale_for_width(star_small_texture, 14.0 + ratio * 10.0)
		sparkle.modulate = Color(1.0, 0.92, 0.34, 0.88)
		sparkle.z_index = 8
		add_child(sparkle)

		var angle := -PI * 0.88 + float(index) / maxf(1.0, float(sparkle_count - 1)) * PI * 0.76
		var distance := 42.0 + ratio * 54.0 + rng.randf_range(-6.0, 10.0)
		var target := burst_origin + Vector2(cos(angle) * distance, sin(angle) * distance - 10.0)
		var tween := sparkle.create_tween()
		tween.set_parallel(true)
		tween.tween_property(sparkle, "position", target, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tween.tween_property(sparkle, "rotation", rng.randf_range(-1.2, 1.2), 0.28)
		tween.tween_property(sparkle, "modulate:a", 0.0, 0.28).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		tween.finished.connect(sparkle.queue_free)


func _handle_screen_touch(touch_event: InputEventScreenTouch) -> void:
	if touch_event.pressed:
		if joystick_touch_index == -1 and _is_in_joystick_zone(touch_event.position):
			joystick_touch_index = touch_event.index
			_set_joystick_from_point(touch_event.position)
			return

		touch_control_by_index[touch_event.index] = "screen_jump"
		_start_charge()
		return

	if touch_event.index == joystick_touch_index:
		joystick_touch_index = -1
		_clear_joystick()
		return

	var previous_control := String(touch_control_by_index.get(touch_event.index, ""))
	touch_control_by_index.erase(touch_event.index)
	if previous_control == "screen_jump" and not _has_active_jump_touch():
		_release_jump()


func _handle_screen_drag(drag_event: InputEventScreenDrag) -> void:
	if drag_event.index == joystick_touch_index:
		_set_joystick_from_point(drag_event.position)
		return


func _has_active_jump_touch() -> bool:
	for control_name in touch_control_by_index.values():
		if String(control_name) == "screen_jump":
			return true
	return false


func _handle_mouse_joystick(event: InputEventMouseButton) -> bool:
	if event.pressed and _is_in_joystick_zone(event.position):
		joystick_mouse_active = true
		_set_joystick_from_point(event.position)
		return true

	if joystick_mouse_active and not event.pressed:
		joystick_mouse_active = false
		_clear_joystick()
		return true

	return false


func _is_in_joystick_zone(point: Vector2) -> bool:
	return point.distance_to(JOYSTICK_CENTER) <= JOYSTICK_RADIUS * 1.35


func _set_joystick_from_point(point: Vector2) -> void:
	var offset := point - JOYSTICK_CENTER
	var ratio := clampf(offset.length() / JOYSTICK_RADIUS, 0.0, 1.0)
	if offset.length_squared() <= 0.001 or ratio < JOYSTICK_DEADZONE:
		joystick_direction = Vector2.ZERO
	else:
		joystick_direction = offset.normalized() * ratio
	_update_joystick_view(true)


func _clear_joystick() -> void:
	joystick_direction = Vector2.ZERO
	_update_joystick_view(false)


func _update_joystick_view(active: bool) -> void:
	if joystick_view == null:
		return
	joystick_view.active = active
	joystick_view.direction = joystick_direction
	joystick_view.queue_redraw()


func _reset_touch_controls() -> void:
	joystick_touch_index = -1
	joystick_mouse_active = false
	touch_control_by_index.clear()
	_clear_joystick()


func _scale_for_width(texture: Texture2D, desired_width: float) -> Vector2:
	if texture == null or texture.get_width() <= 0:
		return Vector2.ONE
	var texture_scale := desired_width / float(texture.get_width())
	return Vector2(texture_scale, texture_scale)
