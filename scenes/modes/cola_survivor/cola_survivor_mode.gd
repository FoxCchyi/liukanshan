extends MiniGameMode

const PLAYER_TEXTURE_PATH := "res://assets/art/characters/player.png"
const BACKGROUND_TEXTURE_PATH := "res://assets/art/backgrounds/cola_survivor_arena.png"
const COLA_TEXTURE_PATH := "res://assets/art/weapons/cola_bottle.png"
const MELEE_TEXTURE_PATH := "res://assets/art/enemies/cola_level/melee_enemy.png"
const RANGED_TEXTURE_PATH := "res://assets/art/enemies/cola_level/ranged_enemy.png"
const ELITE_TEXTURE_PATH := "res://assets/art/enemies/cola_level/elite_enemy.png"
const ICE_CUBE_TEXTURE_PATH := "res://assets/art/items/ice_cube.png"
const MENTOS_TEXTURE_PATH := "res://assets/art/items/mentos.png"

const ARENA_SIZE := Vector2(1280, 720)
const PLAYER_SPEED := 315.0
const PLAYER_RADIUS := 36.0
const ENEMY_RADIUS := 42.0
const BULLET_RADIUS := 14.0
const PLAYER_HURT_INVINCIBLE_TIME := 1.0
const MAX_CHARGE_TIME := 1.35
const MIN_PRESSURE_CHARGE_TIME := 0.35
const PRESSURE_READY_TIME := 5.0
const BEAM_PRESSURE_COST := 0.24
const BEAM_LENGTH := 980.0
const BEAM_WIDTH := 54.0
const BEAM_TTL := 0.34
const BEAM_SPREAD_ANGLE := PI / 14.0
const SURVIVAL_TARGET_SECONDS := 60
const ITEM_RADIUS := 34.0
const ITEM_DROP_INTERVAL := 10.0
const ITEM_TTL := 11.0
const ICE_HEAL_AMOUNT := 1
const ICE_DROP_SCALE := 0.092
const MENTOS_DROP_SCALE := 0.118
const MENTOS_EFFECT_TIME := 8.0
const JOYSTICK_CENTER := Vector2(156, 568)
const JOYSTICK_RADIUS := 86.0
const JOYSTICK_KNOB_RADIUS := 31.0
const JOYSTICK_DEADZONE := 0.18


class VirtualJoystickView:
	extends Control

	var center := Vector2(156, 568)
	var radius := 86.0
	var knob_radius := 31.0
	var direction := Vector2.ZERO
	var active := false

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size = Vector2(1280, 720)

	func _draw() -> void:
		var base_alpha := 0.34 if active else 0.24
		var ring_color := Color(0.08, 0.06, 0.04, base_alpha)
		var fill_color := Color(1.0, 0.96, 0.84, 0.18 if active else 0.12)
		var knob_color := Color(0.96, 0.38, 0.14, 0.74 if active else 0.58)
		draw_circle(center, radius, fill_color)
		draw_arc(center, radius, 0.0, TAU, 96, ring_color, 8.0)
		draw_arc(center, radius * 0.62, 0.0, TAU, 96, Color(0.08, 0.06, 0.04, base_alpha * 0.58), 3.0)
		draw_circle(center + direction * (radius - knob_radius), knob_radius, knob_color)
		draw_arc(center + direction * (radius - knob_radius), knob_radius, 0.0, TAU, 72, Color(0.08, 0.05, 0.03, 0.36), 4.0)


class ColaSprayView:
	extends Node2D

	var length := 900.0
	var half_width := 24.0
	var ttl := 0.34
	var power := 1.0
	var age := 0.0
	var particles: Array[Dictionary] = []

	func setup(start_position: Vector2, spray_direction: Vector2, spray_length: float, spray_width: float, spray_power: float, random: RandomNumberGenerator) -> void:
		position = start_position
		rotation = spray_direction.angle()
		length = spray_length
		half_width = spray_width * 0.5
		power = spray_power
		z_index = 18
		add_to_group("cola_sprays")

		var particle_count := int(lerpf(58.0, 96.0, power))
		for i in particle_count:
			var t := random.randf()
			var spread := half_width * lerpf(0.32, 1.36, t)
			var base := Vector2(
				lerpf(16.0, length * 1.04, t),
				random.randf_range(-spread, spread) + sin(t * TAU * 2.2) * half_width * 0.16
			)
			var is_foam := random.randf() < 0.28 or t > 0.82
			particles.append({
				"base": base,
				"size": random.randf_range(2.4, 8.4) * lerpf(0.75, 1.25, power),
				"speed": random.randf_range(54.0, 190.0) * lerpf(0.7, 1.15, power),
				"drift": random.randf_range(-38.0, 38.0),
				"phase": random.randf_range(0.0, TAU),
				"foam": is_foam,
				"alpha": random.randf_range(0.48, 0.92)
			})

	func _process(delta: float) -> void:
		age += delta
		if age >= ttl:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var progress := clampf(age / ttl, 0.0, 1.0)
		var fade := 1.0 - progress
		var squeeze := 1.0 - progress * 0.28
		var top := PackedVector2Array()
		var bottom := PackedVector2Array()
		var segments := 16
		for i in segments + 1:
			var t := float(i) / float(segments)
			var x := length * t
			var wave := sin(age * 34.0 + t * TAU * 3.0) * half_width * 0.12
			var edge := lerpf(half_width * 0.22, half_width * 1.08, pow(t, 0.66)) * squeeze
			top.append(Vector2(x, -edge + wave))

		for i in range(segments, -1, -1):
			var t := float(i) / float(segments)
			var x := length * t
			var wave := sin(age * 34.0 + t * TAU * 3.0) * half_width * 0.12
			var edge := lerpf(half_width * 0.22, half_width * 1.08, pow(t, 0.66)) * squeeze
			bottom.append(Vector2(x, edge + wave * 0.55))

		var body := PackedVector2Array()
		body.append_array(top)
		body.append_array(bottom)
		draw_colored_polygon(body, Color(0.36, 0.12, 0.035, 0.42 * fade))

		var core_top := PackedVector2Array()
		var core_bottom := PackedVector2Array()
		for i in segments + 1:
			var t := float(i) / float(segments)
			var x := length * t
			var wave := sin(age * 42.0 + t * TAU * 4.0) * half_width * 0.055
			var edge := lerpf(half_width * 0.12, half_width * 0.58, pow(t, 0.72)) * squeeze
			core_top.append(Vector2(x, -edge + wave))

		for i in range(segments, -1, -1):
			var t := float(i) / float(segments)
			var x := length * t
			var wave := sin(age * 42.0 + t * TAU * 4.0) * half_width * 0.055
			var edge := lerpf(half_width * 0.12, half_width * 0.58, pow(t, 0.72)) * squeeze
			core_bottom.append(Vector2(x, edge - wave))

		var core := PackedVector2Array()
		core.append_array(core_top)
		core.append_array(core_bottom)
		draw_colored_polygon(core, Color(0.62, 0.22, 0.06, 0.58 * fade))

		for streak in 6:
			var t0 := fmod(age * (2.2 + streak * 0.18) + streak * 0.17, 1.0)
			var x0 := length * t0
			var y0 := sin(streak * 1.7 + age * 28.0) * half_width * 0.5
			var streak_len := lerpf(62.0, 132.0, power)
			draw_line(Vector2(x0, y0), Vector2(minf(length, x0 + streak_len), y0 + sin(age * 18.0 + streak) * 7.0), Color(0.95, 0.82, 0.55, 0.34 * fade), 3.0)

		for particle in particles:
			var base := particle["base"] as Vector2
			var phase := float(particle["phase"])
			var foam := bool(particle["foam"])
			var travel := age * float(particle["speed"])
			var drift := sin(age * 15.0 + phase) * float(particle["drift"])
			var p := base + Vector2(travel, drift)
			var local_t := clampf(p.x / maxf(1.0, length), 0.0, 1.35)
			var particle_fade := fade * (1.0 - maxf(0.0, local_t - 0.92) * 1.8) * float(particle["alpha"])
			if particle_fade <= 0.02:
				continue
			var radius := float(particle["size"]) * lerpf(0.72, 1.18, sin(age * 11.0 + phase) * 0.5 + 0.5)
			var color := Color(0.98, 0.88, 0.62, 0.74 * particle_fade) if foam else Color(0.46, 0.13, 0.035, 0.82 * particle_fade)
			draw_circle(p, radius, color)
			if foam:
				draw_circle(p + Vector2(-radius * 0.18, -radius * 0.16), radius * 0.42, Color(1.0, 0.96, 0.82, 0.62 * particle_fade))


class ColaChargeView:
	extends Node2D

	var ratio := 0.0
	var active := false
	var age := 0.0
	var bubbles: Array[Dictionary] = []

	func setup(random: RandomNumberGenerator) -> void:
		z_index = 12
		for i in 24:
			bubbles.append({
				"angle": random.randf_range(0.0, TAU),
				"distance": random.randf_range(8.0, 36.0),
				"size": random.randf_range(1.8, 5.2),
				"phase": random.randf_range(0.0, TAU),
				"speed": random.randf_range(0.7, 1.8)
			})

	func set_state(anchor: Vector2, charge_ratio: float, is_active: bool) -> void:
		position = anchor
		ratio = clampf(charge_ratio, 0.0, 1.0)
		active = is_active
		visible = active or ratio > 0.02
		queue_redraw()

	func _process(delta: float) -> void:
		age += delta
		if visible:
			queue_redraw()

	func _draw() -> void:
		var energy := ratio if active else ratio * 0.64
		if energy <= 0.02:
			return

		var pulse := sin(age * 12.0) * 0.5 + 0.5
		var ring_radius := lerpf(24.0, 44.0, energy) + pulse * 3.0 * energy
		draw_circle(Vector2.ZERO, ring_radius * 0.82, Color(0.52, 0.16, 0.04, 0.055 * energy))
		draw_arc(Vector2.ZERO, ring_radius, -0.65, TAU - 0.65, 64, Color(0.42, 0.12, 0.03, 0.34 * energy), 4.0)
		draw_arc(Vector2.ZERO, ring_radius * 0.64, 0.25, TAU + 0.25, 64, Color(1.0, 0.76, 0.32, 0.32 * energy), 2.5)

		for i in 5:
			var side := -1.0 if i % 2 == 0 else 1.0
			var offset := Vector2(side * (9.0 + i * 4.0), -8.0 - i * 4.0)
			var flicker := sin(age * (20.0 + i * 2.0) + i) * 0.5 + 0.5
			var foam_radius := lerpf(3.0, 8.0, energy) * lerpf(0.75, 1.2, flicker)
			draw_circle(offset, foam_radius, Color(1.0, 0.91, 0.64, (0.24 + flicker * 0.36) * energy))
			draw_line(offset + Vector2(-side * 2.0, 8.0), offset + Vector2(side * 8.0, -10.0), Color(0.72, 0.22, 0.055, 0.32 * energy), 2.0)

		var mouth := Vector2(16.0, -5.0)
		for i in 12:
			var travel := fmod(age * (2.3 + i * 0.09) + i * 0.113, 1.0)
			var wobble := sin(age * (16.0 + i) + i * 0.8)
			var p := mouth + Vector2(travel * lerpf(18.0, 58.0, energy), -travel * lerpf(12.0, 38.0, energy) + wobble * 5.0 * energy)
			var fade_out := 1.0 - travel
			var radius := lerpf(2.0, 5.4, energy) * lerpf(0.7, 1.25, sin(age * 18.0 + i) * 0.5 + 0.5)
			var alpha := fade_out * energy * 0.78
			draw_circle(p, radius, Color(1.0, 0.93, 0.68, alpha))
			draw_circle(p + Vector2(-radius * 0.2, -radius * 0.2), radius * 0.38, Color(1.0, 0.99, 0.88, alpha * 0.72))

		for i in 4:
			var start := mouth + Vector2(i * 2.5, -i * 1.5)
			var end := start + Vector2(lerpf(24.0, 52.0, energy), -lerpf(10.0, 28.0, energy) + sin(age * 20.0 + i) * 4.0)
			draw_line(start, end, Color(0.88, 0.30, 0.07, 0.26 * energy), 1.8)

		for bubble in bubbles:
			var phase := float(bubble["phase"])
			var angle := float(bubble["angle"]) + sin(age * float(bubble["speed"]) + phase) * 0.45
			var distance := float(bubble["distance"]) * lerpf(0.58, 1.05, energy)
			var lift := fmod(age * (22.0 + float(bubble["speed"]) * 12.0) + phase * 9.0, 34.0) * energy
			var p := Vector2.RIGHT.rotated(angle) * distance + Vector2(sin(age * 10.0 + phase) * 4.0, -lift)
			var radius := float(bubble["size"]) * lerpf(0.62, 1.28, energy)
			var alpha := (0.08 + energy * 0.48) * (0.50 + pulse * 0.50)
			draw_circle(p, radius, Color(1.0, 0.92, 0.68, alpha))
			draw_circle(p + Vector2(-radius * 0.22, -radius * 0.18), radius * 0.36, Color(1.0, 0.98, 0.86, alpha * 0.72))


class ColaDeathTransitionView:
	extends Control

	var burst_position := Vector2(640, 390)
	var age := 0.0
	var duration := 1.35
	var bubbles: Array[Dictionary] = []

	func setup(origin: Vector2, random: RandomNumberGenerator) -> void:
		burst_position = origin
		size = ARENA_SIZE
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		for i in 72:
			bubbles.append({
				"angle": random.randf_range(0.0, TAU),
				"distance": random.randf_range(16.0, 360.0),
				"size": random.randf_range(3.0, 13.0),
				"speed": random.randf_range(0.76, 1.28),
				"phase": random.randf_range(0.0, TAU),
				"foam": random.randf() < 0.42
			})

	func _process(delta: float) -> void:
		age = minf(duration, age + delta)
		queue_redraw()

	func _draw() -> void:
		var t := clampf(age / duration, 0.0, 1.0)
		var eased_t := 1.0 - pow(1.0 - t, 3.0)
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.10, 0.055, 0.025, 0.18 + eased_t * 0.58))

		var ring_alpha := maxf(0.0, 1.0 - t)
		for ring in 4:
			var ring_t := clampf(t * (1.12 + ring * 0.14) - ring * 0.075, 0.0, 1.0)
			var radius := lerpf(34.0 + ring * 18.0, 430.0 + ring * 72.0, ring_t)
			var width := lerpf(18.0, 3.0, ring_t)
			draw_arc(burst_position, radius, 0.0, TAU, 128, Color(0.96, 0.64, 0.28, ring_alpha * (0.34 - ring * 0.055)), width)

		for bubble in bubbles:
			var angle := float(bubble["angle"])
			var distance := float(bubble["distance"]) * eased_t * float(bubble["speed"])
			var phase := float(bubble["phase"])
			var wobble := Vector2(sin(age * 8.0 + phase), cos(age * 6.0 + phase)) * 18.0 * (1.0 - t)
			var p := burst_position + Vector2.RIGHT.rotated(angle) * distance + wobble
			var fade := clampf((1.0 - t) * 1.35, 0.0, 1.0)
			var radius := float(bubble["size"]) * lerpf(0.72, 1.28, sin(age * 9.0 + phase) * 0.5 + 0.5)
			var color := Color(1.0, 0.92, 0.66, 0.58 * fade) if bool(bubble["foam"]) else Color(0.55, 0.16, 0.045, 0.52 * fade)
			draw_circle(p, radius, color)
			if bool(bubble["foam"]):
				draw_circle(p + Vector2(-radius * 0.2, -radius * 0.2), radius * 0.38, Color(1.0, 0.98, 0.84, 0.52 * fade))

		var band_alpha := sin(clampf(t, 0.0, 1.0) * PI) * 0.26
		for i in 9:
			var y := lerpf(-80.0, 760.0, fmod(t * 0.74 + i * 0.13, 1.0))
			draw_rect(Rect2(Vector2(0, y), Vector2(1280, 18 + i % 3 * 5)), Color(0.94, 0.34, 0.08, band_alpha * (0.28 + i * 0.035)))

		var text_alpha := clampf((t - 0.16) / 0.42, 0.0, 1.0) * clampf((1.0 - t) / 0.22, 0.0, 1.0)
		var font := ThemeDB.fallback_font
		var headline := "可乐压力失控"
		var subline := "正在生成补给报告..."
		var headline_size := 48
		var subline_size := 24
		var headline_width := font.get_string_size(headline, HORIZONTAL_ALIGNMENT_LEFT, -1, headline_size).x
		var subline_width := font.get_string_size(subline, HORIZONTAL_ALIGNMENT_LEFT, -1, subline_size).x
		draw_string(font, Vector2((1280.0 - headline_width) * 0.5, 320.0), headline, HORIZONTAL_ALIGNMENT_LEFT, -1, headline_size, Color(1.0, 0.88, 0.58, text_alpha))
		draw_string(font, Vector2((1280.0 - subline_width) * 0.5, 360.0), subline, HORIZONTAL_ALIGNMENT_LEFT, -1, subline_size, Color(1.0, 0.96, 0.80, text_alpha * 0.86))


var background: Sprite2D
var player: Sprite2D
var weapon: Sprite2D
var hint_label: Label
var desktop_hint_label: Label
var charge_back: ColorRect
var charge_fill: ColorRect
var charge_label: Label
var charge_view: ColaChargeView
var shake_marks: Array[ColorRect] = []

var player_texture: Texture2D
var background_texture: Texture2D
var cola_texture: Texture2D
var enemy_textures: Dictionary = {}
var item_textures: Dictionary = {}
var rng := RandomNumberGenerator.new()
var joystick_view: VirtualJoystickView

var player_position := Vector2(640, 390)
var player_velocity := Vector2.ZERO
var aim_direction := Vector2.RIGHT
var charge_time := 0.0
var pressure := 0.0
var pressure_ready_timer := 0.0
var is_charging := false
var hurt_timer := 0.0
var spawn_timer := 0.0
var elapsed_time := 0.0
var survival_seconds := 0
var kills := 0
var shots_fired := 0
var hits_taken := 0
var item_drop_timer := 0.0
var mentos_spread_active := false
var mentos_spread_timer := 0.0
var joystick_touch_index := -1
var joystick_mouse_active := false
var joystick_direction := Vector2.ZERO
var attack_touch_indices: Dictionary = {}
var finishing_transition := false

var enemies: Array[Dictionary] = []
var player_projectiles: Array[Dictionary] = []
var enemy_projectiles: Array[Dictionary] = []
var dropped_items: Array[Dictionary] = []


func _ready() -> void:
	rng.randomize()
	player_texture = _load_texture_from_file(PLAYER_TEXTURE_PATH)
	background_texture = _load_texture_from_file(BACKGROUND_TEXTURE_PATH)
	cola_texture = _load_texture_from_file(COLA_TEXTURE_PATH)
	enemy_textures = {
		"melee": _load_texture_from_file(MELEE_TEXTURE_PATH),
		"ranged": _load_texture_from_file(RANGED_TEXTURE_PATH),
		"elite": _load_texture_from_file(ELITE_TEXTURE_PATH)
	}
	item_textures = {
		"ice": _load_texture_from_file(ICE_CUBE_TEXTURE_PATH),
		"mentos": _load_texture_from_file(MENTOS_TEXTURE_PATH)
	}
	_build_scene()
	_build_mobile_controls()


func setup(config: Dictionary) -> void:
	super(config)
	score = 0
	survival_seconds = 0
	kills = 0
	shots_fired = 0
	hits_taken = 0
	elapsed_time = 0.0
	spawn_timer = 0.65
	player_position = Vector2(640, 390)
	item_drop_timer = ITEM_DROP_INTERVAL
	mentos_spread_active = false
	mentos_spread_timer = 0.0
	finishing_transition = false
	charge_time = 0.0
	pressure = 0.0
	pressure_ready_timer = 0.0
	is_charging = false
	_reset_touch_controls()
	_clear_combat()


func _process(delta: float) -> void:
	if not running:
		return

	elapsed_time += delta
	item_drop_timer = maxf(0.0, item_drop_timer - delta)
	time_left = maxf(0.0, time_left - delta)
	time_changed.emit(time_left)
	_update_player(delta)
	_update_charge(delta)
	_spawn_enemies(delta)
	_update_enemies(delta)
	_update_player_projectiles(delta)
	_update_enemy_projectiles(delta)
	_update_dropped_items(delta)
	_update_mentos_effect(delta)
	_update_hurt_state(delta)
	_update_survival_time()

	if time_left <= 0.0:
		finish(true)


func _input(event: InputEvent) -> void:
	if not running:
		return

	if event is InputEventScreenTouch:
		var touch_event := event as InputEventScreenTouch
		if _handle_screen_touch(touch_event):
			get_viewport().set_input_as_handled()
			return
	elif event is InputEventScreenDrag:
		var drag_event := event as InputEventScreenDrag
		if _handle_screen_drag(drag_event):
			get_viewport().set_input_as_handled()
			return
	elif event is InputEventMouseMotion:
		var motion_event := event as InputEventMouseMotion
		if joystick_mouse_active:
			_set_joystick_from_point(motion_event.position)
			get_viewport().set_input_as_handled()
			return

	if event.is_action_pressed("ui_accept"):
		_start_charge()
	elif event.is_action_released("ui_accept"):
		_release_charge()
	elif event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.button_index == MOUSE_BUTTON_LEFT:
			if _handle_mouse_joystick(mouse_event):
				get_viewport().set_input_as_handled()
				return
			_update_aim_from_point(mouse_event.position)
			if mouse_event.pressed:
				if _can_attack():
					_fire_cola_beam()
				else:
					_start_charge()
			else:
				_release_charge()


func _build_scene() -> void:
	background = Sprite2D.new()
	background.name = "Background"
	background.texture = background_texture
	background.centered = false
	background.scale = Vector2(1280.0 / background_texture.get_width(), 720.0 / background_texture.get_height())
	background.modulate = Color(0.96, 0.98, 1.0)
	add_child(background)

	var shade := ColorRect.new()
	shade.name = "ArenaShade"
	shade.size = ARENA_SIZE
	shade.color = Color(1.0, 0.96, 0.82, 0.2)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

	hint_label = Label.new()
	hint_label.name = "HintLabel"
	hint_label.text = "如果你有一瓶永远也喝不完的可乐（500ml），你会怎么做？"
	hint_label.position = Vector2(0, 92)
	hint_label.size = Vector2(1280, 72)
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_label.add_theme_font_size_override("font_size", 30)
	hint_label.add_theme_color_override("font_color", Color(0.08, 0.07, 0.05))
	hint_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hint_label)

	desktop_hint_label = Label.new()
	desktop_hint_label.name = "DesktopHintLabel"
	desktop_hint_label.text = "电脑端: WASD移动, 左键可乐"
	desktop_hint_label.position = Vector2(952, 612)
	desktop_hint_label.size = Vector2(280, 28)
	desktop_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	desktop_hint_label.add_theme_font_size_override("font_size", 18)
	desktop_hint_label.add_theme_color_override("font_color", Color(0.18, 0.12, 0.08, 0.72))
	desktop_hint_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(desktop_hint_label)

	_build_charge_ui()

	player = Sprite2D.new()
	player.name = "Player"
	player.texture = player_texture
	player.region_enabled = true
	player.region_rect = Rect2(196, 0, 196, 207)
	player.position = player_position
	player.scale = Vector2(0.52, 0.52)
	add_child(player)

	weapon = Sprite2D.new()
	weapon.name = "ColaBottle"
	weapon.texture = cola_texture
	weapon.position = Vector2(42, -18)
	weapon.scale = Vector2(0.068, 0.068)
	weapon.rotation = 0.82
	player.add_child(weapon)

	charge_view = ColaChargeView.new()
	charge_view.name = "ColaChargeView"
	charge_view.setup(rng)
	charge_view.visible = false
	add_child(charge_view)

	for i in 7:
		var mark := ColorRect.new()
		mark.name = "ShakeMark%d" % i
		mark.size = Vector2(16 + i * 3, 4)
		mark.color = Color(0.50, 0.21, 0.08, 0.0)
		mark.position = Vector2(700 + i * 16, 378 - i * 9)
		mark.rotation = -0.42
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		shake_marks.append(mark)
		add_child(mark)


func _build_charge_ui() -> void:
	charge_back = ColorRect.new()
	charge_back.name = "ChargeBack"
	charge_back.position = Vector2(456, 650)
	charge_back.size = Vector2(368, 18)
	charge_back.color = Color(0.12, 0.09, 0.05, 0.22)
	charge_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(charge_back)

	charge_fill = ColorRect.new()
	charge_fill.name = "ChargeFill"
	charge_fill.position = charge_back.position
	charge_fill.size = Vector2(0, charge_back.size.y)
	charge_fill.color = Color(0.75, 0.22, 0.10, 0.85)
	charge_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(charge_fill)

	charge_label = Label.new()
	charge_label.name = "ChargeLabel"
	charge_label.text = "长按摇晃充气，松开后点击喷射"
	charge_label.position = Vector2(0, 674)
	charge_label.size = Vector2(1280, 30)
	charge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	charge_label.add_theme_font_size_override("font_size", 20)
	charge_label.add_theme_color_override("font_color", Color(0.18, 0.12, 0.08))
	charge_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(charge_label)


func _update_player(delta: float) -> void:
	var direction := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		direction.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		direction.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		direction.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		direction.y += 1.0
	direction += joystick_direction

	player_velocity = direction.normalized() * PLAYER_SPEED if direction.length_squared() > 0.0 else Vector2.ZERO
	player_position += player_velocity * delta
	player_position.x = clampf(player_position.x, 80.0, 1200.0)
	player_position.y = clampf(player_position.y, 178.0, 628.0)
	player.position = player_position
	player.flip_h = player_velocity.x < -0.1
	player.rotation = sin(Time.get_ticks_msec() * 0.006) * 0.015 if player_velocity.length_squared() > 0.0 else 0.0


func _start_charge() -> void:
	if is_charging:
		return

	is_charging = true
	charge_time = 0.0
	pressure_ready_timer = 0.0
	charge_label.text = "摇晃中..."


func _release_charge() -> void:
	if not is_charging:
		return

	var power := clampf(charge_time / MAX_CHARGE_TIME, 0.0, 1.0)
	is_charging = false
	charge_time = 0.0
	if power < MIN_PRESSURE_CHARGE_TIME / MAX_CHARGE_TIME:
		charge_label.text = "压力不足，长按摇晃充气"
		return

	pressure = power
	pressure_ready_timer = PRESSURE_READY_TIME
	charge_label.text = "高压可乐已就绪，点击喷射"


func _update_charge(delta: float) -> void:
	var now := Time.get_ticks_msec() * 0.001
	if is_charging:
		charge_time = minf(MAX_CHARGE_TIME, charge_time + delta)
		var charge_ratio := clampf(charge_time / MAX_CHARGE_TIME, 0.0, 1.0)
		var shake_strength := lerpf(0.8, 1.8, charge_ratio)
		var shake := sin(now * 38.0) * (0.08 + charge_ratio * 0.20) + sin(now * 67.0) * 0.035 * shake_strength
		weapon.rotation = 0.82 + shake
		weapon.position = Vector2(
			42 + sin(now * 31.0) * lerpf(3.0, 9.0, charge_ratio),
			-18 + cos(now * 43.0) * lerpf(1.0, 5.0, charge_ratio)
		)
		weapon.scale = Vector2.ONE * (0.068 + sin(now * 24.0) * 0.0025 * charge_ratio)
	else:
		weapon.rotation = lerpf(weapon.rotation, 0.82, delta * 12.0)
		weapon.position = weapon.position.lerp(Vector2(42, -18), delta * 12.0)
		weapon.scale = weapon.scale.lerp(Vector2.ONE * 0.068, delta * 12.0)
		if pressure > 0.0:
			pressure_ready_timer = maxf(0.0, pressure_ready_timer - delta)
			if pressure_ready_timer <= 0.0:
				pressure = 0.0
				charge_label.text = "压力耗尽，长按摇晃充气"

	var ratio := clampf(charge_time / MAX_CHARGE_TIME, 0.0, 1.0) if is_charging else pressure
	charge_fill.size.x = charge_back.size.x * ratio
	charge_fill.color = Color(0.98, 0.34, 0.14, 0.9) if pressure > 0.0 and not is_charging else Color(lerpf(0.66, 1.0, ratio), lerpf(0.18, 0.46, ratio), 0.08, 0.88)
	var charge_anchor := weapon.global_position if weapon != null else player_position + Vector2(34, -28)
	if charge_view != null:
		charge_view.set_state(charge_anchor + Vector2(4, -4), ratio, is_charging)
	for i in shake_marks.size():
		var mark := shake_marks[i]
		var lane := -1.0 if i % 2 == 0 else 1.0
		var phase := now * (13.0 + i * 1.8) + i * 0.9
		var pair_index := floori(float(i) * 0.5)
		mark.size = Vector2(12 + pair_index * 5 + ratio * 10.0, 2.4 + ratio * 1.4)
		mark.color = Color(0.52 + ratio * 0.34, 0.18 + ratio * 0.20, 0.035, ratio * (0.58 - pair_index * 0.10))
		mark.position.x = charge_anchor.x + lane * (24 + pair_index * 13) + sin(phase) * 7.0 * ratio
		mark.position.y = charge_anchor.y - 2 - pair_index * 9 + cos(phase * 1.3) * 5.5 * ratio
		mark.rotation = lane * (0.48 + ratio * 0.28) + sin(phase) * 0.10


func _build_mobile_controls() -> void:
	var controls_layer := CanvasLayer.new()
	controls_layer.name = "MobileControlsLayer"
	controls_layer.layer = 6
	add_child(controls_layer)

	joystick_view = VirtualJoystickView.new()
	joystick_view.name = "VirtualJoystick"
	controls_layer.add_child(joystick_view)


func _handle_screen_touch(event: InputEventScreenTouch) -> bool:
	if event.pressed:
		if joystick_touch_index == -1 and _is_in_joystick_zone(event.position):
			joystick_touch_index = event.index
			_set_joystick_from_point(event.position)
			return true

		attack_touch_indices[event.index] = true
		_update_aim_from_point(event.position)
		if _can_attack():
			_fire_cola_beam()
		else:
			_start_charge()
		return true

	if event.index == joystick_touch_index:
		joystick_touch_index = -1
		_clear_joystick()
		return true

	if attack_touch_indices.erase(event.index):
		_release_charge_if_no_attack_touches()
		return true

	return false


func _handle_screen_drag(event: InputEventScreenDrag) -> bool:
	if event.index == joystick_touch_index:
		_set_joystick_from_point(event.position)
		return true

	if attack_touch_indices.has(event.index):
		_update_aim_from_point(event.position)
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


func _release_charge_if_no_attack_touches() -> void:
	if attack_touch_indices.is_empty():
		_release_charge()


func _reset_touch_controls() -> void:
	joystick_touch_index = -1
	joystick_mouse_active = false
	attack_touch_indices.clear()
	_clear_joystick()


func _can_attack() -> bool:
	return not is_charging and pressure > 0.0 and pressure_ready_timer > 0.0


func _fire_cola_beam() -> void:
	if not _can_attack():
		charge_label.text = "压力不足，长按摇晃充气"
		return

	shots_fired += 1
	var direction := _get_aim_direction()
	_fire_cola_burst(direction, pressure)
	pressure = maxf(0.0, pressure - BEAM_PRESSURE_COST)
	if pressure <= 0.0:
		pressure_ready_timer = 0.0
		charge_label.text = "压力耗尽，长按摇晃充气"
	else:
		pressure_ready_timer = PRESSURE_READY_TIME
		charge_label.text = "继续点击喷射"


func _get_bottle_mouth_position(direction: Vector2) -> Vector2:
	return player_position + Vector2(22.0, -22.0) + direction * 54.0


func _fire_cola_burst(direction: Vector2, power: float) -> void:
	if mentos_spread_active:
		for angle in [-BEAM_SPREAD_ANGLE, 0.0, BEAM_SPREAD_ANGLE]:
			var beam_direction := direction.rotated(angle).normalized()
			_spawn_cola_beam(_get_bottle_mouth_position(beam_direction), beam_direction, power)
	else:
		_spawn_cola_beam(_get_bottle_mouth_position(direction), direction, power)


func _spawn_cola_beam(start_position: Vector2, direction: Vector2, power: float) -> void:
	var length := lerpf(BEAM_LENGTH * 0.72, BEAM_LENGTH, power)
	var width := lerpf(BEAM_WIDTH * 0.72, BEAM_WIDTH, power)
	var spray := ColaSprayView.new()
	spray.name = "ColaSpray"
	spray.setup(start_position, direction, length, width, power, rng)
	add_child(spray)
	_damage_beam_hits(start_position, direction, length, width * 0.5)


func _get_aim_direction() -> Vector2:
	var mouse_direction := get_global_mouse_position() - player_position
	if mouse_direction.length_squared() > 16.0:
		aim_direction = mouse_direction.normalized()
	return aim_direction


func _update_aim_from_point(point: Vector2) -> void:
	var direction := point - player_position
	if direction.length_squared() > 16.0:
		aim_direction = direction.normalized()


func _spawn_player_projectile(start_position: Vector2, velocity: Vector2, damage: int, power: float) -> void:
	var sprite := ColorRect.new()
	sprite.size = Vector2(24 + power * 16.0, 24 + power * 16.0)
	sprite.position = start_position - sprite.size * 0.5
	sprite.color = Color(0.38, 0.13, 0.05, 0.92)
	sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sprite)
	player_projectiles.append({
		"node": sprite,
		"position": start_position,
		"velocity": velocity,
		"damage": damage,
		"radius": sprite.size.x * 0.5,
		"ttl": lerpf(1.8, 2.45, power),
		"hit_enemy_ids": {}
	})


func _spawn_enemies(delta: float) -> void:
	spawn_timer -= delta
	if spawn_timer > 0.0:
		return

	var difficulty := _get_difficulty()
	spawn_timer = randf_range(0.42, 0.82) * lerpf(1.0, 0.58, difficulty)
	var roll := rng.randf()
	if elapsed_time > 30.0 and roll > 0.88:
		_spawn_enemy("elite")
	elif elapsed_time > 10.0 and roll > 0.56:
		_spawn_enemy("ranged")
	else:
		_spawn_enemy("melee")


func _spawn_enemy(kind: String) -> void:
	var pos := _get_spawn_position()
	var sprite := Sprite2D.new()
	sprite.name = "%sEnemy" % kind.capitalize()
	sprite.texture = enemy_textures[kind]
	sprite.position = pos
	match kind:
		"melee":
			sprite.scale = Vector2(0.18, 0.18)
		"ranged":
			sprite.scale = Vector2(0.17, 0.17)
		"elite":
			sprite.scale = Vector2(0.18, 0.18)
	add_child(sprite)

	var max_health := 1
	if kind == "elite":
		max_health = 15
	var enemy := {
		"kind": kind,
		"node": sprite,
		"position": pos,
		"health": max_health,
		"max_health": max_health,
		"shoot_timer": randf_range(0.6, 1.2),
		"radius": ENEMY_RADIUS * (1.45 if kind == "elite" else 1.0),
		"health_bar_back": null,
		"health_bar_fill": null
	}
	if kind == "elite":
		_add_elite_health_bar(enemy)
	enemies.append(enemy)


func _add_elite_health_bar(enemy: Dictionary) -> void:
	var back := ColorRect.new()
	back.name = "EliteHealthBack"
	back.size = Vector2(112, 10)
	back.color = Color(0.13, 0.08, 0.05, 0.72)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(back)

	var fill := ColorRect.new()
	fill.name = "EliteHealthFill"
	fill.size = Vector2(108, 6)
	fill.color = Color(0.82, 0.12, 0.08, 0.92)
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fill)

	enemy["health_bar_back"] = back
	enemy["health_bar_fill"] = fill
	_update_enemy_health_bar(enemy)


func _get_spawn_position() -> Vector2:
	var side := rng.randi_range(0, 3)
	match side:
		0:
			return Vector2(rng.randf_range(60.0, 1220.0), 158.0)
		1:
			return Vector2(rng.randf_range(60.0, 1220.0), 660.0)
		2:
			return Vector2(38.0, rng.randf_range(188.0, 620.0))
		_:
			return Vector2(1242.0, rng.randf_range(188.0, 620.0))


func _update_enemies(delta: float) -> void:
	for i in range(enemies.size() - 1, -1, -1):
		var enemy := enemies[i]
		var kind := String(enemy["kind"])
		var node := enemy["node"] as Sprite2D
		var pos := enemy["position"] as Vector2
		var to_player := player_position - pos
		var distance := maxf(1.0, to_player.length())
		var direction := to_player / distance

		if kind == "melee":
			pos += direction * lerpf(92.0, 160.0, _get_difficulty()) * delta
		elif kind == "ranged":
			if distance > 380.0:
				pos += direction * 108.0 * delta
			elif distance < 245.0:
				pos -= direction * 96.0 * delta
			enemy["shoot_timer"] = float(enemy["shoot_timer"]) - delta
			if float(enemy["shoot_timer"]) <= 0.0:
				enemy["shoot_timer"] = randf_range(1.05, 1.55)
				_spawn_enemy_projectile(pos, direction * 280.0, 1, 3.0)
		else:
			pos += direction * 58.0 * delta
			enemy["shoot_timer"] = float(enemy["shoot_timer"]) - delta
			if float(enemy["shoot_timer"]) <= 0.0:
				enemy["shoot_timer"] = randf_range(1.75, 2.35)
				_spawn_bullet_ring(pos)

		pos.x = clampf(pos.x, 40.0, 1240.0)
		pos.y = clampf(pos.y, 154.0, 658.0)
		enemy["position"] = pos
		node.position = pos
		node.flip_h = pos.x > player_position.x
		node.rotation = sin(Time.get_ticks_msec() * 0.006 + i) * 0.025
		_update_enemy_health_bar(enemy)

		if distance <= PLAYER_RADIUS + float(enemy["radius"]):
			_take_hit()


func _update_player_projectiles(delta: float) -> void:
	for i in range(player_projectiles.size() - 1, -1, -1):
		var projectile := player_projectiles[i]
		var node := projectile["node"] as ColorRect
		var pos := projectile["position"] as Vector2
		pos += (projectile["velocity"] as Vector2) * delta
		projectile["position"] = pos
		projectile["ttl"] = float(projectile["ttl"]) - delta
		node.position = pos - node.size * 0.5

		_damage_projectile_hits(projectile)
		if float(projectile["ttl"]) <= 0.0 or not Rect2(Vector2(-160, 70), Vector2(1600, 720)).has_point(pos):
			_remove_player_projectile(i)


func _damage_projectile_hits(projectile: Dictionary) -> void:
	var pos := projectile["position"] as Vector2
	var radius := float(projectile["radius"])
	var hit_enemy_ids := projectile["hit_enemy_ids"] as Dictionary
	for i in range(enemies.size() - 1, -1, -1):
		var enemy := enemies[i]
		var enemy_pos := enemy["position"] as Vector2
		var enemy_node := enemy["node"] as Node
		var enemy_id := enemy_node.get_instance_id()
		if hit_enemy_ids.has(enemy_id):
			continue
		if pos.distance_to(enemy_pos) <= radius + float(enemy["radius"]):
			hit_enemy_ids[enemy_id] = true
			_damage_enemy(i, int(projectile["damage"]))


func _damage_beam_hits(start_position: Vector2, direction: Vector2, length: float, half_width: float) -> void:
	for i in range(enemies.size() - 1, -1, -1):
		var enemy := enemies[i]
		var enemy_pos := enemy["position"] as Vector2
		var relative := enemy_pos - start_position
		var forward_distance := relative.dot(direction)
		if forward_distance < -float(enemy["radius"]) or forward_distance > length + float(enemy["radius"]):
			continue

		var closest_point := start_position + direction * clampf(forward_distance, 0.0, length)
		if enemy_pos.distance_to(closest_point) <= half_width + float(enemy["radius"]):
			_damage_enemy(i, 1)


func _damage_enemy(index: int, damage: int) -> void:
	if index < 0 or index >= enemies.size():
		return

	var enemy := enemies[index]
	enemy["health"] = int(enemy["health"]) - damage
	var node := enemy["node"] as Sprite2D
	node.modulate = Color(1.0, 0.68, 0.56)
	var tween := node.create_tween()
	tween.tween_property(node, "modulate", Color.WHITE, 0.12)
	if int(enemy["health"]) <= 0:
		kills += 1
		_maybe_drop_item(enemy["position"] as Vector2)
		_free_enemy_health_bar(enemy)
		node.queue_free()
		enemies.remove_at(index)
	else:
		_update_enemy_health_bar(enemy)


func _update_enemy_health_bar(enemy: Dictionary) -> void:
	var back := enemy.get("health_bar_back") as ColorRect
	var fill := enemy.get("health_bar_fill") as ColorRect
	if back == null or fill == null:
		return

	var pos := enemy["position"] as Vector2
	var health_ratio := clampf(float(enemy["health"]) / float(enemy["max_health"]), 0.0, 1.0)
	back.position = pos + Vector2(-56, -92)
	fill.position = back.position + Vector2(2, 2)
	fill.size.x = 108.0 * health_ratio


func _free_enemy_health_bar(enemy: Dictionary) -> void:
	var back := enemy.get("health_bar_back") as Node
	var fill := enemy.get("health_bar_fill") as Node
	if back != null:
		back.queue_free()
	if fill != null:
		fill.queue_free()


func _remove_player_projectile(index: int) -> void:
	var projectile := player_projectiles[index]
	var node := projectile["node"] as Node
	node.queue_free()
	player_projectiles.remove_at(index)


func _spawn_enemy_projectile(start_position: Vector2, velocity: Vector2, damage: int, ttl: float) -> void:
	var bullet := ColorRect.new()
	bullet.size = Vector2(BULLET_RADIUS * 2.0, BULLET_RADIUS * 2.0)
	bullet.position = start_position - bullet.size * 0.5
	bullet.color = Color(0.78, 0.16, 0.11, 0.82)
	bullet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bullet)
	enemy_projectiles.append({
		"node": bullet,
		"position": start_position,
		"velocity": velocity,
		"damage": damage,
		"radius": BULLET_RADIUS,
		"ttl": ttl
	})


func _spawn_bullet_ring(start_position: Vector2) -> void:
	var count := 14
	var base_angle := Time.get_ticks_msec() * 0.0015
	for i in count:
		var direction := Vector2.RIGHT.rotated(base_angle + TAU * float(i) / float(count))
		_spawn_enemy_projectile(start_position + direction * 48.0, direction * 220.0, 1, 4.2)


func _update_enemy_projectiles(delta: float) -> void:
	for i in range(enemy_projectiles.size() - 1, -1, -1):
		var projectile := enemy_projectiles[i]
		var node := projectile["node"] as ColorRect
		var pos := projectile["position"] as Vector2
		pos += (projectile["velocity"] as Vector2) * delta
		projectile["position"] = pos
		projectile["ttl"] = float(projectile["ttl"]) - delta
		node.position = pos - node.size * 0.5

		if pos.distance_to(player_position) <= PLAYER_RADIUS + float(projectile["radius"]):
			_remove_enemy_projectile(i)
			_take_hit()
		elif float(projectile["ttl"]) <= 0.0 or not Rect2(Vector2(-100, 80), Vector2(1480, 700)).has_point(pos):
			_remove_enemy_projectile(i)


func _remove_enemy_projectile(index: int) -> void:
	var projectile := enemy_projectiles[index]
	var node := projectile["node"] as Node
	node.queue_free()
	enemy_projectiles.remove_at(index)


func _maybe_drop_item(drop_position: Vector2) -> void:
	if item_drop_timer > 0.0:
		return

	item_drop_timer = ITEM_DROP_INTERVAL
	var kind := "ice" if rng.randf() < 0.5 else "mentos"
	_spawn_dropped_item(kind, drop_position)


func _spawn_dropped_item(kind: String, drop_position: Vector2) -> void:
	var sprite := Sprite2D.new()
	sprite.name = "%sDrop" % kind.capitalize()
	sprite.texture = item_textures[kind]
	sprite.position = drop_position
	var base_scale := MENTOS_DROP_SCALE if kind == "mentos" else ICE_DROP_SCALE
	sprite.scale = Vector2.ONE * base_scale
	sprite.rotation = rng.randf_range(-0.16, 0.16)
	add_child(sprite)
	dropped_items.append({
		"kind": kind,
		"node": sprite,
		"position": drop_position,
		"base_y": drop_position.y,
		"age": 0.0,
		"ttl": ITEM_TTL,
		"radius": ITEM_RADIUS,
		"scale": base_scale,
		"phase": rng.randf_range(0.0, TAU)
	})


func _update_dropped_items(delta: float) -> void:
	for i in range(dropped_items.size() - 1, -1, -1):
		var item := dropped_items[i]
		var node := item["node"] as Sprite2D
		var pos := item["position"] as Vector2
		var age := float(item["age"]) + delta
		var ttl := float(item["ttl"]) - delta
		var base_scale := float(item["scale"])
		var phase := float(item["phase"])
		item["age"] = age
		item["ttl"] = ttl
		pos.y = float(item["base_y"]) + sin(age * 4.2 + phase) * 6.0
		item["position"] = pos
		node.position = pos
		node.rotation = sin(age * 3.0 + phase) * 0.08
		node.scale = Vector2.ONE * (base_scale + sin(age * 5.0 + phase) * 0.006)
		if ttl < 2.0:
			node.modulate.a = 0.32 + abs(sin(age * 12.0)) * 0.68

		if pos.distance_to(player_position) <= PLAYER_RADIUS + float(item["radius"]):
			_collect_dropped_item(i)
		elif ttl <= 0.0:
			_remove_dropped_item(i)


func _collect_dropped_item(index: int) -> void:
	var item := dropped_items[index]
	var kind := String(item["kind"])
	if kind == "ice":
		_restore_life(ICE_HEAL_AMOUNT)
		charge_label.text = "冰块降温：生命恢复"
	else:
		mentos_spread_active = true
		mentos_spread_timer = MENTOS_EFFECT_TIME
		charge_label.text = "曼妥思加持：三向喷射 8 秒"
	_remove_dropped_item(index)


func _update_mentos_effect(delta: float) -> void:
	if not mentos_spread_active:
		return

	mentos_spread_timer = maxf(0.0, mentos_spread_timer - delta)
	if mentos_spread_timer > 0.0:
		return

	mentos_spread_active = false
	if not is_charging and pressure <= 0.0:
		charge_label.text = "曼妥思效果结束，长按摇晃充气"


func _restore_life(amount: int) -> void:
	if max_lives <= 0 or amount <= 0:
		return

	var next_lives := mini(max_lives, lives + amount)
	if next_lives == lives:
		return
	lives = next_lives
	lives_changed.emit(lives, max_lives)


func _remove_dropped_item(index: int) -> void:
	var item := dropped_items[index]
	var node := item["node"] as Node
	if node != null:
		node.queue_free()
	dropped_items.remove_at(index)


func _take_hit() -> void:
	if hurt_timer > 0.0 or not running:
		return

	hits_taken += 1
	if lives <= 1:
		_begin_death_transition()
		return

	hurt_timer = PLAYER_HURT_INVINCIBLE_TIME
	lose_life()


func _begin_death_transition() -> void:
	if finishing_transition:
		return

	finishing_transition = true
	_update_survival_time()
	lives = 0
	lives_changed.emit(lives, max_lives)
	running = false
	_reset_touch_controls()
	pressure = 0.0
	pressure_ready_timer = 0.0
	is_charging = false
	charge_label.text = "可乐压力失控"
	if charge_view != null:
		charge_view.visible = false
	for mark in shake_marks:
		mark.color.a = 0.0

	var transition_layer := CanvasLayer.new()
	transition_layer.name = "DeathTransitionLayer"
	transition_layer.layer = 12
	add_child(transition_layer)

	var transition := ColaDeathTransitionView.new()
	transition.name = "ColaDeathTransition"
	transition.setup(player_position, rng)
	transition_layer.add_child(transition)

	if player != null:
		player.modulate = Color(1.0, 0.72, 0.56, 1.0)
		var player_tween := player.create_tween()
		player_tween.set_parallel(true)
		player_tween.set_trans(Tween.TRANS_QUAD)
		player_tween.set_ease(Tween.EASE_OUT)
		player_tween.tween_property(player, "scale", Vector2(0.60, 0.60), 0.18)
		player_tween.tween_property(player, "rotation", -0.18, 0.26)
		player_tween.chain().tween_property(player, "modulate", Color(1.0, 1.0, 1.0, 0.42), 0.62)

	var tween := create_tween()
	tween.tween_interval(1.35)
	tween.tween_callback(_finish_death_transition.bind(transition))


func _finish_death_transition(transition: Control) -> void:
	_emit_finish_result(false)
	if transition == null:
		return

	var transition_layer := transition.get_parent()
	var tween := transition.create_tween()
	tween.set_trans(Tween.TRANS_QUAD)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(transition, "modulate", Color(1.0, 1.0, 1.0, 0.0), 0.26)
	if transition_layer != null:
		tween.tween_callback(transition_layer.queue_free)


func _update_hurt_state(delta: float) -> void:
	if hurt_timer <= 0.0:
		player.modulate = Color.WHITE
		return

	hurt_timer = maxf(0.0, hurt_timer - delta)
	player.modulate = Color(1, 1, 1, 0.32) if int(hurt_timer * 14.0) % 2 == 0 else Color.WHITE


func _update_survival_time() -> void:
	var new_survival_seconds := clampi(floori(elapsed_time), 0, SURVIVAL_TARGET_SECONDS)
	if new_survival_seconds == survival_seconds:
		return
	survival_seconds = new_survival_seconds


func _get_difficulty() -> float:
	return clampf(elapsed_time / 60.0, 0.0, 1.0)


func _get_nearest_enemy() -> Dictionary:
	var nearest: Dictionary = {}
	var nearest_distance := INF
	for enemy in enemies:
		var distance := player_position.distance_squared_to(enemy["position"] as Vector2)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest = enemy
	return nearest


func _clear_combat() -> void:
	if is_inside_tree():
		for spray in get_tree().get_nodes_in_group("cola_sprays"):
			var spray_node := spray as Node
			if spray_node != null and spray_node.get_parent() == self:
				spray_node.queue_free()
	for enemy in enemies:
		var node := enemy.get("node") as Node
		if node != null:
			node.queue_free()
		_free_enemy_health_bar(enemy)
	for projectile in player_projectiles:
		var node := projectile.get("node") as Node
		if node != null:
			node.queue_free()
	for projectile in enemy_projectiles:
		var node := projectile.get("node") as Node
		if node != null:
			node.queue_free()
	for item in dropped_items:
		var node := item.get("node") as Node
		if node != null:
			node.queue_free()
	enemies.clear()
	player_projectiles.clear()
	enemy_projectiles.clear()
	dropped_items.clear()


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


func finish(success: bool) -> void:
	if not running:
		return

	_update_survival_time()
	running = false
	_emit_finish_result(success)


func _emit_finish_result(success: bool) -> void:
	finished.emit({
		"success": success,
		"score": 0,
		"target_score": 0,
		"scoreless": true,
		"survival_seconds": survival_seconds,
		"time_left": time_left,
		"lives": lives,
		"max_lives": max_lives,
		"kills": kills,
		"shots_fired": shots_fired,
		"hits_taken": hits_taken,
		"report_text": "坚持 %d 秒\n击败敌人 %d 个\n发射可乐 %d 次\n受击 %d 次\n剩余生命 %d 条" % [
			survival_seconds,
			kills,
			shots_fired,
			hits_taken,
			lives
		]
	})
