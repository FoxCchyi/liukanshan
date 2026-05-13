extends MiniGameMode

const STEP_SCENES := [
	"res://scenes/modes/zucchini_eggplant_stew/steps/wash_zucchini_step.tscn",
	"res://scenes/modes/zucchini_eggplant_stew/steps/wash_eggplant_step.tscn",
	"res://scenes/modes/zucchini_eggplant_stew/steps/cut_zucchini_step.tscn",
	"res://scenes/modes/zucchini_eggplant_stew/steps/cut_eggplant_step.tscn",
	"res://scenes/modes/zucchini_eggplant_stew/steps/blend_step.tscn",
	"res://scenes/modes/zucchini_eggplant_stew/steps/salt_step.tscn",
	"res://scenes/modes/zucchini_eggplant_stew/steps/stew_step.tscn",
	"res://scenes/modes/zucchini_eggplant_stew/steps/plate_step.tscn"
]

const SETTLEMENT_STEP_INDEX := 7
const PLAYABLE_STEP_COUNT := SETTLEMENT_STEP_INDEX
const SETTLEMENT_TEXT := "我的孩子不吃我做的饭，怎么办？"

enum StepKind {
	WASH,
	CUT,
	CLICK,
	DRAG,
	WAIT,
	RESULT
}

const STEP_KINDS := [
	StepKind.WASH,
	StepKind.WASH,
	StepKind.CUT,
	StepKind.CUT,
	StepKind.CLICK,
	StepKind.DRAG,
	StepKind.WAIT,
	StepKind.RESULT
]

const HIT_AREA_TRANSPARENT_COLOR := Color(1.0, 0.88, 0.18, 0.0)
const CUT_SLIDER_POSITION := Vector2(305, 248)
const CUT_SLIDER_SIZE := Vector2(670, 28)
const CUT_SLIDER_COUNT := 3
const CUT_SLIDER_SPEEDS := [0.72, 0.92, 1.12]
const CUT_REWARD_ZUCCHINI_FLOAT_PATH := "res://assets/art/ui/generated/cut_reward_float.png"
const CUT_REWARD_EGGPLANT_FLOAT_PATH := "res://assets/art/ui/generated/cut_reward_eggplant_float.png"
const CUT_REWARD_FLOAT_RENDER_SIZE := 86.0
const BLEND_STEP_INDEX := 4
const BLEND_FLOAT_TEXT := "日——"
const BLEND_FLOAT_POSITION := Vector2(530, 248)
const BLEND_FLOAT_SIZE := Vector2(280, 120)
const BLEND_FEEDBACK_DURATION := 1.38
const UI_DISPLAY_FONT_PATH := "res://assets/fonts/NotoSansCJKsc-Black.otf"
const SERVE_BUTTON_POSITION := Vector2(516, 252)
const SERVE_BUTTON_SIZE := Vector2(248, 66)
const SALT_HAND_TEXTURE_PATH := "res://assets/art/backgrounds/cooking_level/salt_hand.png"
const SALT_HAND_RENDER_SCALE := 0.43
const SALT_HAND_START_POSITION := Vector2(675, 195)
const SALT_HAND_DRAG_MIN_X := 540.0
const SALT_HAND_DRAG_MAX_X := 840.0
const SALT_POUR_LOCAL_POINT := Vector2(46, 303)
const SALT_POUR_SUCCESS_PADDING := Vector2(90, 58)
const WASH_STREAM_TOP := Vector2(623, 350)
const WASH_STREAM_BOTTOM := Vector2(625, 621)
const WASH_ZUCCHINI_CENTER := Vector2(650, 525)
const WASH_EGGPLANT_CENTER := Vector2(630, 505)
const WASH_BACKGROUND_SCALE_BOOST := 1.012
const WASH_BACKGROUND_MAX_OFFSET := 12.0
const CUT_STEP_ZONES := {
	2: [
		Vector2(0.18, 0.34),
		Vector2(0.62, 0.74),
		Vector2(0.41, 0.52)
	],
	3: [
		Vector2(0.52, 0.66),
		Vector2(0.27, 0.37),
		Vector2(0.76, 0.84)
	]
}

var current_step := 0
var wash_amount := 0.0
var last_mouse_x := 0.0
var washing := false
var wash_activity := 0.0
var wash_feedback_time := 0.0
var wash_drag_offset := 0.0
var cut_cursor := 0.0
var cut_direction := 1.0
var cut_slider_index := 0
var cut_zones: Array = []
var wait_amount := 0.0
var stew_ready := false
var dragging_salt := false
var completed_steps := 0

var step_root: Node2D
var current_step_scene: Node
var shade: ColorRect
var progress_back: ColorRect
var progress_fill: ColorRect
var serve_button_shadow: Panel
var serve_button: Button
var timing_bars: Array[Control] = []
var timing_red_zones: Array[ColorRect] = []
var timing_cursors: Array[ColorRect] = []
var cut_reward_float: Sprite2D
var cut_reward_tween: Tween
var blend_float_label: Label
var blend_float_shadow: Label
var blend_feedback_tween: Tween
var blend_feedback_playing := false
var click_target: ColorRect
var salt_target: ColorRect
var salt_drag_origin: Node2D
var salt_hand: Sprite2D
var salt_hand_origin := SALT_HAND_START_POSITION
var salt_drag_offset := Vector2.ZERO
var salt_hand_tween: Tween
var wash_feedback_layer: Node2D
var wash_stream_lines: Array[Line2D] = []
var wash_droplets: Array[Line2D] = []
var wash_glints: Array[Line2D] = []
var wash_background: Sprite2D
var wash_background_base_position := Vector2.ZERO
var wash_background_base_scale := Vector2.ONE


func _ready() -> void:
	_build_scene()


func setup(config: Dictionary) -> void:
	super(config)
	target_score = PLAYABLE_STEP_COUNT
	completed_steps = 0
	current_step = 0
	score_changed.emit(score, target_score)
	_show_step(0)


func _process(delta: float) -> void:
	super(delta)
	if not running:
		return

	if STEP_KINDS[current_step] == StepKind.CUT:
		cut_cursor += cut_direction * delta * _get_cut_slider_speed()
		if cut_cursor >= 1.0:
			cut_cursor = 1.0
			cut_direction = -1.0
		elif cut_cursor <= 0.0:
			cut_cursor = 0.0
			cut_direction = 1.0
		_update_timing_bar()
	elif STEP_KINDS[current_step] == StepKind.WAIT:
		if not stew_ready:
			wait_amount = minf(1.0, wait_amount + delta / 3.2)
			_update_progress(wait_amount)
			if wait_amount >= 1.0:
				_set_stew_ready()

	if int(STEP_KINDS[current_step]) == StepKind.WASH:
		_update_wash_feedback(delta)


func _input(event: InputEvent) -> void:
	if not running:
		return

	var step_kind := int(STEP_KINDS[current_step])
	if step_kind == StepKind.WASH:
		_handle_wash_input(event)
	elif step_kind == StepKind.CUT and event is InputEventMouseButton and event.pressed:
		var active_zone := cut_zones[cut_slider_index] as Vector2
		if cut_cursor >= active_zone.x and cut_cursor <= active_zone.y:
			_complete_cut_slider()
		else:
			_reset_cut_after_miss()
	elif step_kind == StepKind.CLICK and event is InputEventMouseButton and event.pressed:
		var mouse_event := event as InputEventMouseButton
		if click_target.get_global_rect().has_point(mouse_event.position):
			if current_step == BLEND_STEP_INDEX:
				_play_blend_feedback()
			else:
				_complete_step()
	elif step_kind == StepKind.DRAG:
		_handle_drag_input(event)


func finish(success: bool) -> void:
	if not running:
		return

	running = false
	if current_step != SETTLEMENT_STEP_INDEX:
		_show_step(SETTLEMENT_STEP_INDEX)
	finished.emit({
		"success": success,
		"score": completed_steps,
		"target_score": target_score,
		"time_left": time_left,
		"report_text": SETTLEMENT_TEXT,
		"suppress_result_panel": true
	})


func _build_scene() -> void:
	shade = ColorRect.new()
	shade.name = "Shade"
	shade.color = Color(1.0, 0.96, 0.82, 0.18)
	shade.size = Vector2(1280, 720)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

	step_root = Node2D.new()
	step_root.name = "StepRoot"
	add_child(step_root)

	progress_back = ColorRect.new()
	progress_back.name = "ProgressBack"
	progress_back.position = Vector2(320, 204)
	progress_back.size = Vector2(640, 26)
	progress_back.color = Color(0.12, 0.10, 0.08, 0.28)
	progress_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(progress_back)

	progress_fill = ColorRect.new()
	progress_fill.name = "ProgressFill"
	progress_fill.position = progress_back.position
	progress_fill.size = Vector2(0, 26)
	progress_fill.color = Color(0.38, 0.76, 0.56, 0.92)
	progress_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(progress_fill)

	serve_button_shadow = Panel.new()
	serve_button_shadow.name = "ServeButtonShadow"
	serve_button_shadow.position = SERVE_BUTTON_POSITION + Vector2(0, 6)
	serve_button_shadow.size = SERVE_BUTTON_SIZE
	serve_button_shadow.add_theme_stylebox_override("panel", _make_serve_button_style(Color(0.18, 0.11, 0.06, 0.24), 0, Color.TRANSPARENT))
	serve_button_shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	serve_button_shadow.visible = false
	add_child(serve_button_shadow)

	serve_button = Button.new()
	serve_button.name = "ServeButton"
	serve_button.position = SERVE_BUTTON_POSITION
	serve_button.size = SERVE_BUTTON_SIZE
	serve_button.text = "出锅"
	serve_button.focus_mode = Control.FOCUS_NONE
	serve_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	serve_button.add_theme_font_size_override("font_size", 32)
	serve_button.add_theme_color_override("font_color", Color(0.18, 0.10, 0.04, 1.0))
	serve_button.add_theme_color_override("font_hover_color", Color(0.10, 0.06, 0.03, 1.0))
	serve_button.add_theme_color_override("font_pressed_color", Color(0.26, 0.12, 0.03, 1.0))
	serve_button.add_theme_stylebox_override("normal", _make_serve_button_style(Color(0.98, 0.72, 0.30, 0.96), 2, Color(0.52, 0.25, 0.08, 0.9)))
	serve_button.add_theme_stylebox_override("hover", _make_serve_button_style(Color(1.0, 0.80, 0.38, 1.0), 3, Color(0.62, 0.31, 0.10, 1.0)))
	serve_button.add_theme_stylebox_override("pressed", _make_serve_button_style(Color(0.91, 0.55, 0.18, 1.0), 3, Color(0.42, 0.19, 0.07, 1.0)))
	serve_button.add_theme_stylebox_override("disabled", _make_serve_button_style(Color(0.60, 0.55, 0.47, 0.52), 2, Color(0.32, 0.27, 0.22, 0.38)))
	serve_button.visible = false
	serve_button.disabled = true
	serve_button.pressed.connect(_on_serve_button_pressed)
	add_child(serve_button)

	for index in range(CUT_SLIDER_COUNT):
		var timing_bar := Control.new()
		timing_bar.name = "TimingBar%d" % [index + 1]
		timing_bar.position = CUT_SLIDER_POSITION
		timing_bar.size = CUT_SLIDER_SIZE
		timing_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(timing_bar)
		timing_bars.append(timing_bar)

		var timing_back := ColorRect.new()
		timing_back.name = "Back"
		timing_back.size = timing_bar.size
		timing_back.color = Color(0.12, 0.10, 0.08, 0.35)
		timing_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
		timing_bar.add_child(timing_back)

		var timing_red := ColorRect.new()
		timing_red.name = "RedZone"
		timing_red.color = Color(0.88, 0.16, 0.12, 0.9)
		timing_red.mouse_filter = Control.MOUSE_FILTER_IGNORE
		timing_bar.add_child(timing_red)
		timing_red_zones.append(timing_red)

		var timing_cursor := ColorRect.new()
		timing_cursor.name = "Cursor"
		timing_cursor.size = Vector2(12, 42)
		timing_cursor.position = Vector2(0, -7)
		timing_cursor.color = Color(1.0, 0.94, 0.28, 1.0)
		timing_cursor.mouse_filter = Control.MOUSE_FILTER_IGNORE
		timing_bar.add_child(timing_cursor)
		timing_cursors.append(timing_cursor)

	cut_reward_float = Sprite2D.new()
	cut_reward_float.name = "CutRewardFloat"
	cut_reward_float.texture = _load_texture_from_file(_get_cut_reward_float_path())
	cut_reward_float.centered = true
	cut_reward_float.visible = false
	cut_reward_float.z_index = 30
	cut_reward_float.scale = _get_reward_float_scale()
	add_child(cut_reward_float)

	blend_float_shadow = _make_blend_float_label(Color(0.20, 0.10, 0.04, 0.36), 0, Color.TRANSPARENT)
	blend_float_shadow.name = "BlendFloatShadow"
	blend_float_shadow.position = BLEND_FLOAT_POSITION + Vector2(8, 10)
	blend_float_shadow.visible = false
	add_child(blend_float_shadow)

	blend_float_label = _make_blend_float_label(Color(0.92, 0.20, 0.07, 1.0), 9, Color(1.0, 0.86, 0.42, 1.0))
	blend_float_label.name = "BlendFloatLabel"
	blend_float_label.position = BLEND_FLOAT_POSITION
	blend_float_label.visible = false
	add_child(blend_float_label)

	click_target = ColorRect.new()
	click_target.name = "ClickTarget"
	_set_hit_area_color(click_target)
	click_target.size = Vector2(172, 116)
	click_target.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(click_target)

	salt_target = ColorRect.new()
	salt_target.name = "SaltTarget"
	_set_hit_area_color(salt_target)
	salt_target.size = Vector2(270, 150)
	salt_target.position = Vector2(505, 424)
	salt_target.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(salt_target)

	salt_hand = Sprite2D.new()
	salt_hand.name = "SaltHand"
	salt_hand.texture = _make_salt_hand_texture()
	salt_hand.centered = false
	salt_hand.position = salt_hand_origin
	salt_hand.scale = Vector2.ONE * SALT_HAND_RENDER_SCALE
	salt_hand.z_index = 8
	salt_hand.visible = false
	add_child(salt_hand)

	_build_wash_feedback()


func _show_step(step_index: int) -> void:
	current_step = clampi(step_index, 0, STEP_SCENES.size() - 1)
	_load_step_scene(current_step)

	wash_amount = 0.0
	wash_activity = 0.0
	wash_feedback_time = 0.0
	wash_drag_offset = 0.0
	wait_amount = 0.0
	stew_ready = false
	cut_cursor = 0.0
	cut_direction = 1.0
	cut_slider_index = 0
	cut_zones = _get_cut_zones(current_step)
	last_mouse_x = get_viewport().get_mouse_position().x
	washing = false
	dragging_salt = false
	blend_feedback_playing = false
	_reset_blend_feedback()
	_reset_salt_hand(false)

	var kind := int(STEP_KINDS[current_step])
	progress_back.visible = kind == StepKind.WASH or kind == StepKind.WAIT
	progress_fill.visible = progress_back.visible
	_set_serve_button_visible(false)
	for timing_bar in timing_bars:
		timing_bar.visible = false
	click_target.visible = kind == StepKind.CLICK
	salt_target.visible = kind == StepKind.DRAG
	salt_hand.visible = kind == StepKind.DRAG
	if wash_feedback_layer != null:
		wash_feedback_layer.visible = kind == StepKind.WASH
	_prepare_wash_background(kind == StepKind.WASH)

	if kind == StepKind.CLICK and click_target.get_parent() == self:
		click_target.position = Vector2(560, 390) if current_step == BLEND_STEP_INDEX else Vector2(500, 390)
		click_target.size = Vector2(160, 120) if current_step == BLEND_STEP_INDEX else Vector2(280, 190)

	_update_progress(0.0)
	_update_timing_bar()


func _complete_step() -> void:
	if blend_feedback_playing:
		return

	completed_steps += 1
	if current_step >= SETTLEMENT_STEP_INDEX - 1:
		completed_steps = target_score
	score = completed_steps
	score_changed.emit(score, target_score)

	if current_step >= SETTLEMENT_STEP_INDEX - 1:
		_show_step(SETTLEMENT_STEP_INDEX)
		finish(true)
	else:
		_show_step(current_step + 1)


func _complete_cut_slider() -> void:
	_show_cut_reward_float()
	cut_slider_index += 1
	if cut_slider_index >= timing_bars.size():
		_complete_step()
	else:
		cut_cursor = 0.0
		cut_direction = 1.0
		_update_timing_bar()


func _reset_cut_after_miss() -> void:
	cut_cursor = 0.0
	cut_direction = 1.0
	_update_timing_bar()


func _handle_wash_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.button_index != MOUSE_BUTTON_LEFT:
			return

		washing = mouse_event.pressed
		last_mouse_x = mouse_event.position.x
	elif event is InputEventMouseMotion and washing:
		var motion := event as InputEventMouseMotion
		var delta_x := absf(motion.position.x - last_mouse_x)
		var signed_delta_x := motion.position.x - last_mouse_x
		last_mouse_x = motion.position.x
		if delta_x > 2.0:
			wash_amount = minf(1.0, wash_amount + delta_x / 1250.0)
			_pulse_wash_feedback(signed_delta_x, motion.position)
			_update_progress(wash_amount)
			if wash_amount >= 1.0:
				washing = false
				_complete_step()
	elif event is InputEventScreenTouch:
		var touch_event := event as InputEventScreenTouch
		washing = touch_event.pressed
		last_mouse_x = touch_event.position.x
	elif event is InputEventScreenDrag and washing:
		var drag_event := event as InputEventScreenDrag
		var delta_x := absf(drag_event.position.x - last_mouse_x)
		var signed_delta_x := drag_event.position.x - last_mouse_x
		last_mouse_x = drag_event.position.x
		if delta_x > 2.0:
			wash_amount = minf(1.0, wash_amount + delta_x / 1250.0)
			_pulse_wash_feedback(signed_delta_x, drag_event.position)
			_update_progress(wash_amount)
			if wash_amount >= 1.0:
				washing = false
				_complete_step()


func _build_wash_feedback() -> void:
	wash_feedback_layer = Node2D.new()
	wash_feedback_layer.name = "WashFeedbackLayer"
	wash_feedback_layer.z_index = 9
	wash_feedback_layer.visible = false
	add_child(wash_feedback_layer)

	var stream_offsets := [-10.0, -3.0, 4.0, 11.0]
	var stream_widths := [5.0, 10.0, 8.0, 4.0]
	for index in range(stream_offsets.size()):
		var line := Line2D.new()
		line.name = "WashStream%d" % [index + 1]
		line.width = stream_widths[index]
		line.default_color = Color(0.58, 0.92, 1.0, 0.0)
		line.joint_mode = Line2D.LINE_JOINT_ROUND
		line.begin_cap_mode = Line2D.LINE_CAP_ROUND
		line.end_cap_mode = Line2D.LINE_CAP_ROUND
		line.add_point(WASH_STREAM_TOP + Vector2(stream_offsets[index], 0))
		line.add_point(WASH_STREAM_BOTTOM + Vector2(stream_offsets[index] * 0.36, 0))
		wash_feedback_layer.add_child(line)
		wash_stream_lines.append(line)

	for index in range(18):
		var droplet := Line2D.new()
		droplet.name = "WashDroplet%d" % [index + 1]
		droplet.width = 3.0 + float(index % 3)
		droplet.default_color = Color(0.55, 0.90, 1.0, 0.0)
		droplet.begin_cap_mode = Line2D.LINE_CAP_ROUND
		droplet.end_cap_mode = Line2D.LINE_CAP_ROUND
		var angle := -PI * 0.88 + float(index) / 17.0 * PI * 1.72
		var radius := 58.0 + float((index * 19) % 42)
		var base_position := WASH_ZUCCHINI_CENTER + Vector2(cos(angle) * radius, sin(angle) * radius * 0.44)
		droplet.set_meta("base_position", base_position)
		droplet.set_meta("phase", float(index) * 0.53)
		droplet.add_point(Vector2.ZERO)
		droplet.add_point(Vector2(0, -12))
		wash_feedback_layer.add_child(droplet)
		wash_droplets.append(droplet)

	for index in range(7):
		var glint := Line2D.new()
		glint.name = "WashGlint%d" % [index + 1]
		glint.width = 4.0
		glint.default_color = Color(1.0, 1.0, 1.0, 0.0)
		glint.begin_cap_mode = Line2D.LINE_CAP_ROUND
		glint.end_cap_mode = Line2D.LINE_CAP_ROUND
		glint.add_point(Vector2.ZERO)
		glint.add_point(Vector2(28, -8))
		glint.set_meta("phase", float(index) * 0.71)
		wash_feedback_layer.add_child(glint)
		wash_glints.append(glint)


func _prepare_wash_background(enabled: bool) -> void:
	wash_background = null
	if not enabled or current_step_scene == null:
		return

	wash_background = _find_descendant(current_step_scene, "Background") as Sprite2D
	if wash_background == null:
		return

	var original_scale := wash_background.scale
	var boosted_scale := original_scale * WASH_BACKGROUND_SCALE_BOOST
	var extra_size := Vector2.ZERO
	if wash_background.texture != null:
		extra_size = wash_background.texture.get_size() * (boosted_scale - original_scale)
	wash_background_base_position = wash_background.position - extra_size * 0.5
	wash_background_base_scale = boosted_scale
	wash_background.scale = wash_background_base_scale
	wash_background.position = wash_background_base_position


func _pulse_wash_feedback(signed_delta_x: float, pointer_position: Vector2) -> void:
	wash_activity = minf(1.0, wash_activity + absf(signed_delta_x) / 46.0)
	wash_drag_offset = clampf(wash_drag_offset + signed_delta_x * 0.09, -WASH_BACKGROUND_MAX_OFFSET, WASH_BACKGROUND_MAX_OFFSET)

	var wash_center := _get_wash_center()
	for index in range(wash_droplets.size()):
		var droplet := wash_droplets[index]
		var phase := float(droplet.get_meta("phase"))
		var direction := signf(signed_delta_x)
		if direction == 0.0:
			direction = 1.0
		var burst := Vector2(direction * (26.0 + float(index % 4) * 8.0), -18.0 - float(index % 5) * 4.0)
		var base_position := wash_center + (Vector2(droplet.get_meta("base_position")) - WASH_ZUCCHINI_CENTER)
		droplet.set_meta("burst_position", base_position + burst * (0.35 + 0.10 * sin(phase + wash_feedback_time)))

	for glint in wash_glints:
		var local_pointer := pointer_position - wash_center
		local_pointer.x = clampf(local_pointer.x, -150.0, 150.0)
		local_pointer.y = clampf(local_pointer.y, -52.0, 54.0)
		glint.set_meta("pointer_offset", local_pointer * 0.24)


func _update_wash_feedback(delta: float) -> void:
	wash_feedback_time += delta
	wash_activity = maxf(0.0, wash_activity - delta * 1.45)
	wash_drag_offset = lerpf(wash_drag_offset, 0.0, minf(1.0, delta * 5.8))

	if wash_background != null:
		wash_background.position = wash_background_base_position + Vector2(wash_drag_offset, 0)
		wash_background.scale = wash_background_base_scale

	if wash_feedback_layer == null:
		return

	var wash_center := _get_wash_center()
	var idle_alpha := 0.26
	var active_alpha := idle_alpha + wash_activity * 0.54
	for index in range(wash_stream_lines.size()):
		var line := wash_stream_lines[index]
		var sway := sin(wash_feedback_time * (7.4 + float(index) * 0.6) + float(index)) * (1.0 + wash_activity * 3.5)
		line.set_point_position(0, WASH_STREAM_TOP + Vector2(sway + float(index - 1) * 4.0, 0))
		line.set_point_position(1, WASH_STREAM_BOTTOM + Vector2(sway * 0.38 + wash_drag_offset * 0.15, 0))
		line.default_color = Color(0.54, 0.91, 1.0, clampf(active_alpha - float(index) * 0.06, 0.0, 0.82))

	for index in range(wash_droplets.size()):
		var droplet := wash_droplets[index]
		var phase := float(droplet.get_meta("phase"))
		var local_base := Vector2(droplet.get_meta("base_position")) - WASH_ZUCCHINI_CENTER
		var base_position := wash_center + local_base
		var burst_position := Vector2(droplet.get_meta("burst_position", base_position))
		var wave := Vector2(sin(wash_feedback_time * 4.6 + phase) * 9.0, cos(wash_feedback_time * 3.2 + phase) * 6.0)
		var origin := base_position.lerp(burst_position, wash_activity) + wave
		var length := 8.0 + wash_activity * 16.0 + float(index % 4) * 2.0
		droplet.set_point_position(0, origin)
		droplet.set_point_position(1, origin + Vector2(wash_drag_offset * 0.22, -length))
		droplet.default_color = Color(0.55, 0.92, 1.0, clampf(0.10 + wash_activity * 0.64, 0.0, 0.76))

	for index in range(wash_glints.size()):
		var glint := wash_glints[index]
		var phase := float(glint.get_meta("phase"))
		var sweep := fmod(wash_feedback_time * 72.0 + phase * 96.0, 270.0) - 135.0
		var pointer_offset := Vector2(glint.get_meta("pointer_offset", Vector2.ZERO))
		var origin := wash_center + Vector2(sweep, -32.0 + sin(phase) * 44.0) + pointer_offset + Vector2(wash_drag_offset * 0.35, 0)
		var glint_length := 22.0 + wash_activity * 18.0
		glint.set_point_position(0, origin)
		glint.set_point_position(1, origin + Vector2(glint_length, -7.0))
		glint.default_color = Color(1.0, 1.0, 1.0, clampf(wash_activity * 0.50 + 0.08 * sin(wash_feedback_time * 5.0 + phase), 0.0, 0.56))


func _get_wash_center() -> Vector2:
	return WASH_EGGPLANT_CENTER if current_step == 1 else WASH_ZUCCHINI_CENTER


func _handle_drag_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.button_index != MOUSE_BUTTON_LEFT:
			return

		if mouse_event.pressed:
			if _is_on_salt_hand(mouse_event.position):
				_start_salt_drag(mouse_event.position)
		elif dragging_salt:
			_finish_salt_drag(mouse_event.position)
	elif event is InputEventMouseMotion and dragging_salt:
		var motion := event as InputEventMouseMotion
		_update_salt_hand_position(motion.position)
	elif event is InputEventScreenTouch:
		var touch_event := event as InputEventScreenTouch
		if touch_event.pressed:
			if _is_on_salt_hand(touch_event.position):
				_start_salt_drag(touch_event.position)
		elif dragging_salt:
			_finish_salt_drag(touch_event.position)
	elif event is InputEventScreenDrag and dragging_salt:
		var drag_event := event as InputEventScreenDrag
		_update_salt_hand_position(drag_event.position)


func _start_salt_drag(pointer_position: Vector2) -> void:
	if salt_hand_tween != null and salt_hand_tween.is_valid():
		salt_hand_tween.kill()

	dragging_salt = true
	salt_drag_offset = pointer_position - salt_hand.global_position
	salt_hand.scale = Vector2.ONE * SALT_HAND_RENDER_SCALE * 1.03
	_update_salt_hand_position(pointer_position)


func _finish_salt_drag(pointer_position: Vector2) -> void:
	dragging_salt = false
	salt_hand.scale = Vector2.ONE * SALT_HAND_RENDER_SCALE
	if _is_salt_poured_into_target(pointer_position):
		_complete_step()
	else:
		_reset_salt_hand(true)


func _update_salt_hand_position(pointer_position: Vector2) -> void:
	var next_position := salt_hand.global_position
	next_position.x = clampf(pointer_position.x - salt_drag_offset.x, SALT_HAND_DRAG_MIN_X, SALT_HAND_DRAG_MAX_X)
	next_position.y = salt_hand_origin.y
	salt_hand.global_position = next_position


func _reset_salt_hand(animated: bool) -> void:
	if salt_hand == null:
		return

	if salt_hand_tween != null and salt_hand_tween.is_valid():
		salt_hand_tween.kill()

	salt_hand.scale = Vector2.ONE * SALT_HAND_RENDER_SCALE
	if not animated:
		salt_hand.position = salt_hand_origin
		return

	salt_hand_tween = create_tween()
	salt_hand_tween.tween_property(salt_hand, "position", salt_hand_origin, 0.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _is_on_salt_hand(pointer_position: Vector2) -> bool:
	if salt_hand == null or salt_hand.texture == null:
		return false

	var hand_rect := Rect2(salt_hand.global_position, salt_hand.texture.get_size() * salt_hand.scale.x)
	hand_rect = hand_rect.grow(36.0)
	return hand_rect.has_point(pointer_position)


func _is_salt_poured_into_target(pointer_position: Vector2) -> bool:
	if salt_target == null or salt_hand == null:
		return false

	var success_rect := salt_target.get_global_rect().grow_individual(
		SALT_POUR_SUCCESS_PADDING.x,
		SALT_POUR_SUCCESS_PADDING.y,
		SALT_POUR_SUCCESS_PADDING.x,
		SALT_POUR_SUCCESS_PADDING.y
	)
	return success_rect.has_point(_get_salt_pour_global_point()) or success_rect.has_point(pointer_position)


func _get_salt_pour_global_point() -> Vector2:
	return salt_hand.global_position + SALT_POUR_LOCAL_POINT * salt_hand.scale.x


func _update_progress(value: float) -> void:
	progress_fill.size.x = progress_back.size.x * clampf(value, 0.0, 1.0)


func _set_stew_ready() -> void:
	stew_ready = true
	_update_progress(1.0)
	_set_serve_button_visible(true)


func _set_serve_button_visible(visible: bool) -> void:
	if serve_button == null or serve_button_shadow == null:
		return

	serve_button.visible = visible
	serve_button.disabled = not visible
	serve_button_shadow.visible = visible
	if not visible:
		serve_button.modulate.a = 1.0
		serve_button.scale = Vector2.ONE
		serve_button_shadow.modulate.a = 1.0
		return

	serve_button.pivot_offset = serve_button.size * 0.5
	serve_button.scale = Vector2(0.94, 0.94)
	serve_button.modulate.a = 0.0
	serve_button_shadow.modulate.a = 0.0

	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(serve_button, "modulate:a", 1.0, 0.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(serve_button, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(serve_button_shadow, "modulate:a", 1.0, 0.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _on_serve_button_pressed() -> void:
	if not running or int(STEP_KINDS[current_step]) != StepKind.WAIT or not stew_ready:
		return

	_set_serve_button_visible(false)
	_complete_step()


func _play_blend_feedback() -> void:
	if blend_feedback_playing:
		return

	blend_feedback_playing = true
	click_target.visible = false

	if blend_feedback_tween != null and blend_feedback_tween.is_valid():
		blend_feedback_tween.kill()

	_reset_blend_feedback()
	var float_origin := BLEND_FLOAT_POSITION
	var shadow_origin := BLEND_FLOAT_POSITION + Vector2(8, 10)
	blend_float_label.visible = true
	blend_float_shadow.visible = true
	blend_float_label.position = float_origin
	blend_float_shadow.position = shadow_origin
	blend_float_label.scale = Vector2(0.78, 0.78)
	blend_float_shadow.scale = Vector2(0.78, 0.78)
	blend_float_label.modulate.a = 0.0
	blend_float_shadow.modulate.a = 0.0

	blend_feedback_tween = create_tween()
	blend_feedback_tween.set_parallel(true)
	blend_feedback_tween.tween_property(blend_float_label, "modulate:a", 1.0, 0.10).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	blend_feedback_tween.tween_property(blend_float_shadow, "modulate:a", 1.0, 0.10).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	blend_feedback_tween.tween_property(blend_float_label, "scale", Vector2(1.13, 1.13), 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	blend_feedback_tween.tween_property(blend_float_shadow, "scale", Vector2(1.13, 1.13), 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	blend_feedback_tween.tween_property(blend_float_label, "position", float_origin + Vector2(0, -62), 0.86).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	blend_feedback_tween.tween_property(blend_float_shadow, "position", shadow_origin + Vector2(0, -62), 0.86).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	blend_feedback_tween.tween_property(blend_float_label, "modulate:a", 0.0, 0.34).set_delay(0.54).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	blend_feedback_tween.tween_property(blend_float_shadow, "modulate:a", 0.0, 0.34).set_delay(0.54).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	blend_feedback_tween.tween_property(shade, "color", Color(1.0, 0.78, 0.30, 0.32), 0.10).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	blend_feedback_tween.tween_property(shade, "color", Color(1.0, 0.96, 0.82, 0.18), 0.24).set_delay(0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	var current_step_node := current_step_scene as Node2D
	if current_step_node != null:
		blend_feedback_tween.tween_property(current_step_node, "scale", Vector2(1.006, 1.006), 0.06).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		blend_feedback_tween.tween_property(current_step_node, "scale", Vector2.ONE, 0.18).set_delay(0.06).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	blend_feedback_tween.chain().tween_interval(maxf(0.0, BLEND_FEEDBACK_DURATION - 0.88))
	blend_feedback_tween.tween_callback(Callable(self, "_finish_blend_feedback"))


func _finish_blend_feedback() -> void:
	if not running or current_step != BLEND_STEP_INDEX:
		blend_feedback_playing = false
		_reset_blend_feedback()
		return

	blend_feedback_playing = false
	_reset_blend_feedback()
	_complete_step()


func _reset_blend_feedback() -> void:
	if blend_feedback_tween != null and blend_feedback_tween.is_valid():
		blend_feedback_tween.kill()

	if blend_float_label != null:
		blend_float_label.visible = false
		blend_float_label.position = BLEND_FLOAT_POSITION
		blend_float_label.scale = Vector2.ONE
		blend_float_label.modulate.a = 1.0
	if blend_float_shadow != null:
		blend_float_shadow.visible = false
		blend_float_shadow.position = BLEND_FLOAT_POSITION + Vector2(8, 10)
		blend_float_shadow.scale = Vector2.ONE
		blend_float_shadow.modulate.a = 1.0
	if shade != null:
		shade.color = Color(1.0, 0.96, 0.82, 0.18)
	var current_step_node := current_step_scene as Node2D
	if current_step_node != null:
		current_step_node.scale = Vector2.ONE


func _make_blend_float_label(font_color: Color, outline_size: int, outline_color: Color) -> Label:
	var label := Label.new()
	label.text = BLEND_FLOAT_TEXT
	label.size = BLEND_FLOAT_SIZE
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.z_index = 40
	label.pivot_offset = BLEND_FLOAT_SIZE * 0.5
	label.add_theme_font_size_override("font_size", 76)
	label.add_theme_color_override("font_color", font_color)
	label.add_theme_constant_override("outline_size", outline_size)
	label.add_theme_color_override("font_outline_color", outline_color)
	var display_font := load(UI_DISPLAY_FONT_PATH) as Font
	if display_font != null:
		label.add_theme_font_override("font", display_font)
	return label


func _make_serve_button_style(fill_color: Color, border_width: int, border_color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill_color
	style.border_color = border_color
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(18)
	style.content_margin_left = 20
	style.content_margin_right = 20
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	return style


func _update_timing_bar() -> void:
	for index in range(timing_bars.size()):
		var timing_bar := timing_bars[index]
		var timing_red := timing_red_zones[index]
		var timing_cursor := timing_cursors[index]
		var zone := cut_zones[index] as Vector2
		var is_active := index == cut_slider_index

		timing_bar.visible = int(STEP_KINDS[current_step]) == StepKind.CUT and is_active
		timing_red.position = Vector2(timing_bar.size.x * zone.x, 0)
		timing_red.size = Vector2(timing_bar.size.x * (zone.y - zone.x), timing_bar.size.y)
		timing_red.color = Color(0.88, 0.16, 0.12, 0.9)
		timing_cursor.visible = is_active
		timing_cursor.position.x = timing_bar.size.x * cut_cursor - timing_cursor.size.x * 0.5


func _get_cut_zones(step_index: int) -> Array:
	var configured_zones := CUT_STEP_ZONES.get(step_index, CUT_STEP_ZONES[2]) as Array
	return configured_zones.duplicate(true)


func _get_cut_slider_speed() -> float:
	return float(CUT_SLIDER_SPEEDS[clampi(cut_slider_index, 0, CUT_SLIDER_SPEEDS.size() - 1)])


func _show_cut_reward_float() -> void:
	if cut_reward_float == null or cut_slider_index >= timing_bars.size():
		return

	if cut_reward_tween != null and cut_reward_tween.is_valid():
		cut_reward_tween.kill()

	var timing_bar := timing_bars[cut_slider_index]
	var origin := timing_bar.global_position + Vector2(timing_bar.size.x * cut_cursor, -30.0)
	cut_reward_float.texture = _load_texture_from_file(_get_cut_reward_float_path())
	var base_scale := _get_reward_float_scale()
	cut_reward_float.global_position = origin
	cut_reward_float.scale = base_scale * 0.72
	cut_reward_float.modulate = Color(1.0, 1.0, 1.0, 1.0)
	cut_reward_float.visible = true

	cut_reward_tween = create_tween()
	cut_reward_tween.set_parallel(true)
	cut_reward_tween.tween_property(cut_reward_float, "global_position", origin + Vector2(0.0, -56.0), 0.58).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	cut_reward_tween.tween_property(cut_reward_float, "modulate:a", 0.0, 0.58).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	cut_reward_tween.tween_property(cut_reward_float, "scale", base_scale * 1.08, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	cut_reward_tween.chain().tween_callback(Callable(cut_reward_float, "hide"))


func _get_reward_float_scale() -> Vector2:
	if cut_reward_float == null or cut_reward_float.texture == null:
		return Vector2.ONE

	var texture_size := cut_reward_float.texture.get_size()
	var longest_side := maxf(texture_size.x, texture_size.y)
	if longest_side <= 0.0:
		return Vector2.ONE

	return Vector2.ONE * (CUT_REWARD_FLOAT_RENDER_SIZE / longest_side)


func _get_cut_reward_float_path() -> String:
	return CUT_REWARD_EGGPLANT_FLOAT_PATH if current_step == 3 else CUT_REWARD_ZUCCHINI_FLOAT_PATH


func _load_texture_from_file(path: String) -> Texture2D:
	var imported_texture := load(path) as Texture2D
	if imported_texture != null:
		return imported_texture

	var image := Image.load_from_file(path)
	if image == null:
		push_error("Cannot load image: %s" % path)
		return PlaceholderTexture2D.new()

	return ImageTexture.create_from_image(image)


func _make_salt_hand_texture() -> Texture2D:
	return _load_texture_from_file(SALT_HAND_TEXTURE_PATH)


func _load_step_scene(step_index: int) -> void:
	if current_step_scene != null:
		step_root.remove_child(current_step_scene)
		current_step_scene.queue_free()
		current_step_scene = null

	var packed := load(STEP_SCENES[step_index]) as PackedScene
	if packed == null:
		push_error("Cannot load cooking step scene: %s" % STEP_SCENES[step_index])
		return

	current_step_scene = packed.instantiate()
	step_root.add_child(current_step_scene)

	var scene_click_target := _find_descendant(current_step_scene, "ClickTarget") as ColorRect
	click_target = scene_click_target if scene_click_target != null else get_node("ClickTarget") as ColorRect
	_set_hit_area_color(click_target)

	var scene_salt_target := _find_descendant(current_step_scene, "SaltTarget") as ColorRect
	salt_target = scene_salt_target if scene_salt_target != null else get_node("SaltTarget") as ColorRect
	_set_hit_area_color(salt_target)

	salt_drag_origin = _find_descendant(current_step_scene, "SaltDragOrigin") as Node2D


func _set_hit_area_color(hit_area: ColorRect, _highlighted := false) -> void:
	if hit_area == null:
		return

	hit_area.color = HIT_AREA_TRANSPARENT_COLOR


func _find_descendant(root: Node, node_name: StringName) -> Node:
	if root.name == node_name:
		return root

	for child in root.get_children():
		var found := _find_descendant(child, node_name)
		if found != null:
			return found

	return null
