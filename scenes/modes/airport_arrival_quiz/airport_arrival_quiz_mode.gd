extends MiniGameMode

const DEFAULT_BACKGROUND_TEXTURE_PATH := "res://assets/art/backgrounds/airport_arrival_quiz.png"
const OPTION_BUTTON_TEXTURE_PATH := "res://assets/art/ui/option_button_normal.png"
const OPTION_KEYS := ["A", "B", "C", "D"]

var questions: Array = []
var shuffled_options_by_question: Array = []
var current_question_index := 0
var persona_score := 0
var credibility_score := 0
var risk_score := 0
var answers: Array[Dictionary] = []
var endings: Array = []
var contradiction_rules: Array = []
var quiet_answers: Dictionary = {}

var background: Sprite2D
var option_button_texture: Texture2D
var progress_label: Label
var question_label: Label
var option_buttons: Array[Button] = []


func _ready() -> void:
	if has_node("QuestionPanel"):
		_bind_scene_nodes()
	else:
		_build_scene()


func setup(config: Dictionary) -> void:
	super(config)
	questions = Array(level_config.get("questions", []))
	_build_shuffled_options()
	endings = Array(level_config.get("endings", []))
	contradiction_rules = Array(level_config.get("contradiction_rules", []))
	quiet_answers = level_config.get("quiet_answers", {}) as Dictionary
	target_score = questions.size()
	score_changed.emit(score, target_score)
	_show_question()


func finish(success: bool) -> void:
	if not running:
		return

	running = false
	var ending := _get_ending()
	finished.emit({
		"success": success,
		"score": score,
		"target_score": target_score,
		"time_left": time_left,
		"persona": persona_score,
		"credibility": credibility_score,
		"risk": risk_score,
		"fame": _get_fame_score(),
		"ending_id": ending.get("id", ""),
		"ending_title": ending.get("title", ""),
		"ending_description": ending.get("description", ""),
		"approvals": ending.get("approvals", ""),
		"favorites": ending.get("favorites", ""),
		"comments": Array(ending.get("comments", [])).duplicate(true),
		"answers": answers.duplicate(true)
	})


func _unhandled_input(event: InputEvent) -> void:
	if not running or not (event is InputEventKey) or not event.pressed or event.echo:
		return

	var key_event := event as InputEventKey
	var pressed_key := OS.get_keycode_string(key_event.keycode).to_upper()
	var option_index := OPTION_KEYS.find(pressed_key)
	if option_index >= 0:
		_choose_option(option_index)


func _build_scene() -> void:
	background = Sprite2D.new()
	background.name = "Background"
	background.texture = _load_texture_from_file(DEFAULT_BACKGROUND_TEXTURE_PATH)
	option_button_texture = _load_texture_from_file(OPTION_BUTTON_TEXTURE_PATH)
	background.centered = false
	background.scale = Vector2(1280.0 / background.texture.get_width(), 720.0 / background.texture.get_height())
	add_child(background)

	var shade := ColorRect.new()
	shade.name = "Shade"
	shade.color = Color(1.0, 0.96, 0.82, 0.32)
	shade.size = Vector2(1280, 720)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

	var panel := PanelContainer.new()
	panel.name = "QuestionPanel"
	panel.position = Vector2(68, 118)
	panel.size = Vector2(1144, 498)
	panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	add_child(panel)

	var margin := MarginContainer.new()
	margin.name = "Margin"
	margin.add_theme_constant_override("margin_left", 34)
	margin.add_theme_constant_override("margin_top", 28)
	margin.add_theme_constant_override("margin_right", 34)
	margin.add_theme_constant_override("margin_bottom", 28)
	panel.add_child(margin)

	var box := VBoxContainer.new()
	box.name = "Box"
	box.add_theme_constant_override("separation", 16)
	margin.add_child(box)

	progress_label = Label.new()
	progress_label.name = "ProgressLabel"
	progress_label.add_theme_font_size_override("font_size", 24)
	progress_label.add_theme_color_override("font_color", Color(0.18, 0.13, 0.09))
	box.add_child(progress_label)

	question_label = Label.new()
	question_label.name = "QuestionLabel"
	question_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	question_label.custom_minimum_size = Vector2(1076, 92)
	question_label.add_theme_font_size_override("font_size", 34)
	question_label.add_theme_color_override("font_color", Color(0.13, 0.10, 0.07))
	box.add_child(question_label)

	var options_grid := GridContainer.new()
	options_grid.name = "OptionsGrid"
	options_grid.columns = 2
	options_grid.add_theme_constant_override("h_separation", 16)
	options_grid.add_theme_constant_override("v_separation", 14)
	box.add_child(options_grid)

	for i in OPTION_KEYS.size():
		var button := Button.new()
		button.name = "Option%s" % OPTION_KEYS[i]
		button.custom_minimum_size = Vector2(530, 82)
		button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.add_theme_font_size_override("font_size", 24)
		_make_button_text_black(button)
		_make_button_background_textured(button)
		_setup_option_button_hover(button)
		button.pressed.connect(_choose_option.bind(i))
		option_buttons.append(button)
		options_grid.add_child(button)


func _bind_scene_nodes() -> void:
	background = $Background
	background.texture = _load_texture_from_file(DEFAULT_BACKGROUND_TEXTURE_PATH)
	option_button_texture = _load_texture_from_file(OPTION_BUTTON_TEXTURE_PATH)
	background.centered = false
	background.scale = Vector2(1280.0 / background.texture.get_width(), 720.0 / background.texture.get_height())

	progress_label = $QuestionPanel/Margin/Box/ProgressLabel
	question_label = $QuestionPanel/Margin/Box/QuestionLabel

	option_buttons = [
		$QuestionPanel/Margin/Box/OptionsGrid/OptionA,
		$QuestionPanel/Margin/Box/OptionsGrid/OptionB,
		$QuestionPanel/Margin/Box/OptionsGrid/OptionC,
		$QuestionPanel/Margin/Box/OptionsGrid/OptionD
	]

	for i in option_buttons.size():
		var button := option_buttons[i]
		_make_button_text_black(button)
		_make_button_background_textured(button)
		_setup_option_button_hover(button)
		if not button.pressed.is_connected(_choose_option.bind(i)):
			button.pressed.connect(_choose_option.bind(i))


func _show_question() -> void:
	if questions.is_empty():
		finish(false)
		return

	if current_question_index >= questions.size():
		finish(true)
		return

	var question := questions[current_question_index] as Dictionary
	var options := _get_current_options()
	progress_label.text = "第 %d / %d 题" % [current_question_index + 1, questions.size()]
	question_label.text = String(question.get("question", ""))

	for i in option_buttons.size():
		var button := option_buttons[i]
		if i >= options.size():
			button.visible = false
			continue

		var option := options[i] as Dictionary
		button.visible = true
		button.text = "%s. %s" % [OPTION_KEYS[i], String(option.get("text", ""))]


func _choose_option(option_index: int) -> void:
	if not running or current_question_index >= questions.size():
		return

	var question := questions[current_question_index] as Dictionary
	var options := _get_current_options()
	if option_index < 0 or option_index >= options.size():
		return

	var option := options[option_index] as Dictionary
	var effect := option.get("effect", {}) as Dictionary
	persona_score += int(effect.get("persona", 0))
	credibility_score += int(effect.get("credibility", 0))
	risk_score += int(effect.get("risk", 0))
	answers.append({
		"question_id": int(question.get("id", current_question_index + 1)),
		"key": String(option.get("key", OPTION_KEYS[option_index])),
		"text": String(option.get("text", "")),
		"effect": effect.duplicate(true)
	})

	score += 1
	score_changed.emit(score, target_score)
	current_question_index += 1
	_show_question()


func _build_shuffled_options() -> void:
	randomize()
	shuffled_options_by_question.clear()
	for question in questions:
		var question_config := question as Dictionary
		var options := Array(question_config.get("options", [])).duplicate(true)
		options.shuffle()
		shuffled_options_by_question.append(options)


func _get_current_options() -> Array:
	if current_question_index >= 0 and current_question_index < shuffled_options_by_question.size():
		return shuffled_options_by_question[current_question_index] as Array

	if current_question_index >= 0 and current_question_index < questions.size():
		var question := questions[current_question_index] as Dictionary
		return Array(question.get("options", []))

	return []


func _get_ending() -> Dictionary:
	for ending in endings:
		var ending_config := ending as Dictionary
		if _matches_conditions(Array(ending_config.get("conditions", []))):
			return ending_config

	var default_id := String(level_config.get("default_ending_id", ""))
	for ending in endings:
		var ending_config := ending as Dictionary
		if String(ending_config.get("id", "")) == default_id:
			return ending_config

	if not endings.is_empty():
		return endings[0] as Dictionary

	return {
		"id": "success" if score >= target_score else "failed",
		"title": "完成" if score >= target_score else "失败"
	}


func _matches_conditions(conditions: Array) -> bool:
	for condition in conditions:
		if not _matches_condition(condition as Dictionary):
			return false
	return true


func _matches_condition(condition: Dictionary) -> bool:
	var metric := String(condition.get("metric", ""))
	var op := String(condition.get("op", "=="))
	var expected := int(condition.get("value", 0))
	var actual := _get_metric(metric)

	match op:
		">":
			return actual > expected
		">=":
			return actual >= expected
		"<":
			return actual < expected
		"<=":
			return actual <= expected
		"!=":
			return actual != expected
		_:
			return actual == expected


func _get_metric(metric: String) -> int:
	match metric:
		"persona":
			return persona_score
		"credibility":
			return credibility_score
		"risk":
			return risk_score
		"fame":
			return _get_fame_score()
		"contradiction_count":
			return _get_contradiction_count()
		"quiet_count":
			return _get_quiet_answer_count()
		"score":
			return score
		_:
			return 0


func _get_fame_score() -> int:
	return persona_score + maxi(risk_score, 0) + maxi(0, -credibility_score)


func _get_contradiction_count() -> int:
	var count := 0
	var keys_by_question := _get_answer_keys_by_question()

	for rule in contradiction_rules:
		var matches := true
		for condition in Array((rule as Dictionary).get("when", [])):
			var answer_condition := condition as Dictionary
			var question_id := int(answer_condition.get("question_id", 0))
			var allowed_keys := Array(answer_condition.get("keys", []))
			if not (keys_by_question.get(question_id, "") in allowed_keys):
				matches = false
				break
		if matches:
			count += 1

	return count


func _get_quiet_answer_count() -> int:
	var count := 0

	for answer in answers:
		var question_id := int(answer.get("question_id", 0))
		var key := String(answer.get("key", ""))
		if key in Array(quiet_answers.get(str(question_id), [])):
			count += 1

	return count


func _get_answer_keys_by_question() -> Dictionary:
	var keys := {}
	for answer in answers:
		keys[int(answer.get("question_id", 0))] = String(answer.get("key", ""))
	return keys


func _load_texture_from_file(path: String) -> Texture2D:
	var configured_path := String(level_config.get("background_texture", path))
	if FileAccess.file_exists("%s.import" % configured_path):
		var imported_texture := load(configured_path) as Texture2D
		if imported_texture != null:
			return imported_texture

	var image := Image.load_from_file(configured_path)
	if image == null:
		push_error("Cannot load image: %s" % configured_path)
		return PlaceholderTexture2D.new()
	return ImageTexture.create_from_image(image)


func _make_button_background_textured(button: Button) -> void:
	if option_button_texture == null:
		var empty := StyleBoxEmpty.new()
		button.add_theme_stylebox_override("normal", empty)
		button.add_theme_stylebox_override("hover", empty)
		button.add_theme_stylebox_override("pressed", empty)
		button.add_theme_stylebox_override("disabled", empty)
		button.add_theme_stylebox_override("focus", empty)
		return

	var stylebox := StyleBoxTexture.new()
	stylebox.texture = option_button_texture
	stylebox.texture_margin_left = 24
	stylebox.texture_margin_top = 18
	stylebox.texture_margin_right = 24
	stylebox.texture_margin_bottom = 18
	button.add_theme_stylebox_override("normal", stylebox)
	button.add_theme_stylebox_override("hover", stylebox)
	button.add_theme_stylebox_override("pressed", stylebox)
	button.add_theme_stylebox_override("disabled", stylebox)
	button.add_theme_stylebox_override("focus", stylebox)


func _make_button_text_black(button: Button) -> void:
	button.add_theme_color_override("font_color", Color.BLACK)
	button.add_theme_color_override("font_hover_color", Color.BLACK)
	button.add_theme_color_override("font_pressed_color", Color.BLACK)
	button.add_theme_color_override("font_focus_color", Color.BLACK)
	button.add_theme_color_override("font_disabled_color", Color(0.24, 0.24, 0.24))


func _setup_option_button_hover(button: Button) -> void:
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.call_deferred("set", "pivot_offset", button.custom_minimum_size * 0.5)
	if not button.mouse_entered.is_connected(_animate_option_button.bind(button, true)):
		button.mouse_entered.connect(_animate_option_button.bind(button, true))
	if not button.mouse_exited.is_connected(_animate_option_button.bind(button, false)):
		button.mouse_exited.connect(_animate_option_button.bind(button, false))


func _animate_option_button(button: Button, is_hovered: bool) -> void:
	if button.has_meta("hover_tween"):
		var old_tween := button.get_meta("hover_tween") as Tween
		if old_tween != null:
			old_tween.kill()

	var tween := button.create_tween()
	button.set_meta("hover_tween", tween)
	tween.set_parallel(true)
	tween.set_trans(Tween.TRANS_BACK if is_hovered else Tween.TRANS_QUAD)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(button, "scale", Vector2.ONE * (1.03 if is_hovered else 1.0), 0.14)
	tween.tween_property(button, "modulate", Color(1.08, 1.04, 0.92, 1.0) if is_hovered else Color.WHITE, 0.14)
