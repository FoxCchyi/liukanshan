extends Node

const MAIN_SCENE_PATH := "res://scenes/main/main.tscn"
const HEART_TEXTURE_PATH := "res://assets/art/ui/heart.png"
const BACK_BUTTON_TEXTURE_PATH := "res://assets/art/ui/back_button.png"
const LEVEL_1_FAIL_RESULT_TEXTURE_PATH := "res://assets/art/ui/level_1_fail_result_panel_fullscreen.png"
const LEVEL_1_SUCCESS_RESULT_TEXTURE_PATH := "res://assets/art/ui/level_1_success_result_panel_fullscreen.png"

@export var level_id := ""

var level: Dictionary
var mode: MiniGameMode
var score_label: Label
var time_label: Label
var title_label: Label
var lives_container: HBoxContainer
var heart_texture: Texture2D
var back_button_texture: Texture2D
var result_panel: Control
var result_panel_image: TextureRect
var result_title_label: Label
var result_description_label: Label
var result_approvals_label: Label
var result_favorites_label: Label
var result_comments_label: Label
var result_persona_label: Label
var result_credibility_label: Label
var result_risk_label: Label
var result_fame_label: Label
var result_label: Label
var result_star_row: HBoxContainer


func _ready() -> void:
	level = GameState.get_level_by_id(level_id) if not level_id.is_empty() else GameState.get_selected_level()
	heart_texture = _load_texture(HEART_TEXTURE_PATH)
	back_button_texture = _load_texture(BACK_BUTTON_TEXTURE_PATH)
	_setup_hud()
	_setup_mode()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_return_to_main()


func _return_to_main() -> void:
	get_tree().change_scene_to_file(MAIN_SCENE_PATH)


func _return_to_level_select() -> void:
	GameState.request_level_select_on_main()
	_return_to_main()


func _return_from_hud() -> void:
	_return_to_level_select()


func _restart_level() -> void:
	get_tree().reload_current_scene()


func _setup_hud() -> void:
	if has_node("HUDLayer"):
		_bind_hud_nodes()
	else:
		_build_hud()


func _bind_hud_nodes() -> void:
	title_label = get_node_or_null("HUDLayer/HUD/TitleLabel") as Label
	score_label = get_node_or_null("HUDLayer/HUD/ScoreLabel") as Label
	time_label = get_node_or_null("HUDLayer/HUD/TimeLabel") as Label
	lives_container = get_node_or_null("HUDLayer/HUD/LivesContainer") as HBoxContainer
	result_panel = get_node_or_null("HUDLayer/ResultPanel") as Control
	result_panel_image = get_node_or_null("HUDLayer/ResultPanel/PanelImage") as TextureRect
	result_title_label = get_node_or_null("HUDLayer/ResultPanel/TitleLabel") as Label
	result_description_label = get_node_or_null("HUDLayer/ResultPanel/DescriptionLabel") as Label
	result_approvals_label = get_node_or_null("HUDLayer/ResultPanel/RewardsRow/ApprovalsBox/Box/ValueLabel") as Label
	result_favorites_label = get_node_or_null("HUDLayer/ResultPanel/RewardsRow/FavoritesBox/Box/ValueLabel") as Label
	result_comments_label = get_node_or_null("HUDLayer/ResultPanel/CommentsPanel/CommentsBox/CommentsLabel") as Label
	result_persona_label = get_node_or_null("HUDLayer/ResultPanel/MetricGrid/PersonaBox/ValueLabel") as Label
	result_credibility_label = get_node_or_null("HUDLayer/ResultPanel/MetricGrid/CredibilityBox/ValueLabel") as Label
	result_risk_label = get_node_or_null("HUDLayer/ResultPanel/MetricGrid/RiskBox/ValueLabel") as Label
	result_fame_label = get_node_or_null("HUDLayer/ResultPanel/MetricGrid/FameBox/ValueLabel") as Label
	result_star_row = get_node_or_null("HUDLayer/ResultPanel/StarRow") as HBoxContainer
	result_label = get_node_or_null("HUDLayer/ResultPanel/ResultLabel") as Label
	if result_label == null:
		result_label = get_node_or_null("HUDLayer/ResultPanel/Content/Box/ResultLabel") as Label
	if result_label == null:
		result_label = get_node_or_null("HUDLayer/ResultPanel/Box/ResultLabel") as Label
	_configure_result_label(result_label)
	_configure_wrapping_label(result_description_label, true)
	_configure_wrapping_label(result_comments_label, false)

	if title_label != null:
		title_label.text = String(level.get("title", "小游戏"))

	var back_button := get_node_or_null("HUDLayer/HUD/BackButton") as Button
	if back_button != null:
		back_button.icon = back_button_texture
		_setup_back_button_hover(back_button)
		back_button.pressed.connect(_return_from_hud)

	var menu_button := get_node_or_null("HUDLayer/ResultPanel/MenuButton") as BaseButton
	var uses_scene_button_style := menu_button != null
	if menu_button == null:
		menu_button = get_node_or_null("HUDLayer/ResultPanel/Content/Box/MenuButton") as BaseButton
	if menu_button == null:
		menu_button = get_node_or_null("HUDLayer/ResultPanel/Box/MenuButton") as BaseButton
	if menu_button != null:
		if uses_scene_button_style and level_id == "airport_arrival_quiz" and menu_button is Button:
			var airport_menu_button := menu_button as Button
			airport_menu_button.text = ""
			airport_menu_button.icon = back_button_texture
			airport_menu_button.expand_icon = true
		if not uses_scene_button_style and menu_button is Button:
			_configure_result_button(menu_button as Button)
		_setup_result_button_hover(menu_button)
		menu_button.pressed.connect(_return_to_level_select)

	var restart_button := get_node_or_null("HUDLayer/ResultPanel/RestartButton") as BaseButton
	if restart_button != null:
		_setup_result_button_hover(restart_button)
		restart_button.pressed.connect(_restart_level)


func _build_hud() -> void:
	var canvas := CanvasLayer.new()
	canvas.name = "HUDLayer"
	canvas.layer = 10
	add_child(canvas)

	var hud := HBoxContainer.new()
	hud.name = "HUD"
	hud.set_anchors_preset(Control.PRESET_TOP_WIDE)
	hud.offset_left = 24
	hud.offset_top = 18
	hud.offset_right = -24
	hud.custom_minimum_size = Vector2(0, 42)
	hud.add_theme_constant_override("separation", 18)
	canvas.add_child(hud)

	title_label = Label.new()
	title_label.name = "TitleLabel"
	title_label.text = String(level.get("title", "小游戏"))
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_label.add_theme_font_size_override("font_size", 24)
	hud.add_child(title_label)

	score_label = Label.new()
	score_label.name = "ScoreLabel"
	score_label.text = "得分 0/0"
	score_label.add_theme_font_size_override("font_size", 22)
	hud.add_child(score_label)

	time_label = Label.new()
	time_label.name = "TimeLabel"
	time_label.text = "时间 0"
	time_label.add_theme_font_size_override("font_size", 22)
	hud.add_child(time_label)

	lives_container = HBoxContainer.new()
	lives_container.name = "LivesContainer"
	lives_container.visible = false
	lives_container.add_theme_constant_override("separation", 4)
	hud.add_child(lives_container)

	var back_button := Button.new()
	back_button.name = "BackButton"
	back_button.custom_minimum_size = Vector2(96, 46)
	back_button.icon = back_button_texture
	back_button.expand_icon = true
	_make_button_background_transparent(back_button)
	_setup_back_button_hover(back_button)
	back_button.pressed.connect(_return_from_hud)
	hud.add_child(back_button)

	result_panel = PanelContainer.new()
	result_panel.name = "ResultPanel"
	result_panel.visible = false
	result_panel.set_anchors_preset(Control.PRESET_CENTER)
	result_panel.custom_minimum_size = Vector2(760, 520)
	result_panel.position = Vector2(-380, -260)
	canvas.add_child(result_panel)

	var box := VBoxContainer.new()
	box.name = "Box"
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 14)
	result_panel.add_child(box)

	result_label = Label.new()
	result_label.name = "ResultLabel"
	_configure_result_label(result_label)
	box.add_child(result_label)

	var menu_button := Button.new()
	menu_button.name = "MenuButton"
	menu_button.text = "回到关卡选择"
	menu_button.custom_minimum_size = Vector2(240, 44)
	_configure_result_button(menu_button)
	menu_button.pressed.connect(_return_to_level_select)
	box.add_child(menu_button)


func _setup_mode() -> void:
	mode = _find_embedded_mode()
	if mode == null:
		mode = _instantiate_mode()
	if mode == null:
		return

	mode.score_changed.connect(_on_score_changed)
	mode.time_changed.connect(_on_time_changed)
	mode.lives_changed.connect(_on_lives_changed)
	mode.finished.connect(_on_mode_finished)
	mode.setup(level)


func _find_embedded_mode() -> MiniGameMode:
	for child in get_children():
		if child is MiniGameMode:
			return child as MiniGameMode
	return null


func _instantiate_mode() -> MiniGameMode:
	var mode_scene_path := String(level.get("mode_scene", level.get("scene", "")))
	var packed := load(mode_scene_path) as PackedScene
	if packed == null:
		push_error("Cannot load level mode scene: %s" % mode_scene_path)
		get_tree().change_scene_to_file(MAIN_SCENE_PATH)
		return null

	var instance := packed.instantiate() as MiniGameMode
	add_child(instance)
	return instance


func _on_score_changed(score: int, target_score: int) -> void:
	if score_label == null:
		return

	score_label.text = "得分 %d/%d" % [score, target_score]


func _on_time_changed(time_left: float) -> void:
	if time_label == null:
		return

	time_label.text = "时间 %02d" % ceili(time_left)


func _on_lives_changed(lives: int, max_lives: int) -> void:
	if lives_container == null:
		return

	for child in lives_container.get_children():
		child.queue_free()

	lives_container.visible = max_lives > 0
	for i in max_lives:
		var heart := TextureRect.new()
		heart.texture = heart_texture
		heart.custom_minimum_size = Vector2(34, 34)
		heart.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		heart.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		heart.modulate = Color.WHITE if i < lives else Color(1.0, 1.0, 1.0, 0.25)
		lives_container.add_child(heart)


func _make_button_background_transparent(button: Button) -> void:
	var empty := StyleBoxEmpty.new()
	button.add_theme_stylebox_override("normal", empty)
	button.add_theme_stylebox_override("hover", empty)
	button.add_theme_stylebox_override("pressed", empty)
	button.add_theme_stylebox_override("disabled", empty)
	button.add_theme_stylebox_override("focus", empty)


func _configure_result_label(label: Label) -> void:
	if label == null:
		return

	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	label.add_theme_font_size_override("font_size", 18)
	label.add_theme_color_override("font_color", Color(0.23, 0.15, 0.08))
	label.add_theme_color_override("font_shadow_color", Color(1.0, 0.94, 0.78, 0.9))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	label.add_theme_constant_override("line_spacing", 0)


func _configure_wrapping_label(label: Label, trim_overrun: bool) -> void:
	if label == null:
		return

	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS if trim_overrun else TextServer.OVERRUN_NO_TRIMMING
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.size_flags_vertical = Control.SIZE_EXPAND_FILL


func _configure_result_button(button: Button) -> void:
	if button == null:
		return

	button.add_theme_font_size_override("font_size", 19)
	button.add_theme_color_override("font_color", Color(0.28, 0.16, 0.07))
	button.add_theme_color_override("font_hover_color", Color(0.55, 0.23, 0.08))
	button.add_theme_color_override("font_pressed_color", Color(0.18, 0.10, 0.04))
	button.add_theme_color_override("font_focus_color", Color(0.28, 0.16, 0.07))
	button.add_theme_color_override("font_disabled_color", Color(0.42, 0.34, 0.26))


func _setup_result_button_hover(button: BaseButton) -> void:
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.call_deferred("set", "pivot_offset", button.custom_minimum_size * 0.5)
	button.mouse_entered.connect(_animate_result_button.bind(button, true))
	button.mouse_exited.connect(_animate_result_button.bind(button, false))


func _animate_result_button(button: BaseButton, is_hovered: bool) -> void:
	if button.has_meta("hover_tween"):
		var old_tween := button.get_meta("hover_tween") as Tween
		if old_tween != null:
			old_tween.kill()

	var tween := button.create_tween()
	button.set_meta("hover_tween", tween)
	tween.set_parallel(true)
	tween.set_trans(Tween.TRANS_BACK if is_hovered else Tween.TRANS_QUAD)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(button, "scale", Vector2.ONE * (1.04 if is_hovered else 1.0), 0.14)
	tween.tween_property(button, "modulate", Color(1.08, 1.04, 0.92, 1.0) if is_hovered else Color.WHITE, 0.14)


func _setup_back_button_hover(button: Button) -> void:
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.call_deferred("set", "pivot_offset", button.custom_minimum_size * 0.5)
	button.mouse_entered.connect(_animate_back_button.bind(button, true))
	button.mouse_exited.connect(_animate_back_button.bind(button, false))


func _animate_back_button(button: Button, is_hovered: bool) -> void:
	if button.has_meta("hover_tween"):
		var old_tween := button.get_meta("hover_tween") as Tween
		if old_tween != null:
			old_tween.kill()

	var tween := button.create_tween()
	button.set_meta("hover_tween", tween)
	tween.set_parallel(true)
	tween.set_trans(Tween.TRANS_BACK if is_hovered else Tween.TRANS_QUAD)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(button, "scale", Vector2.ONE * (1.08 if is_hovered else 1.0), 0.16)
	tween.tween_property(button, "modulate", Color(1.18, 1.12, 0.9, 1.0) if is_hovered else Color.WHITE, 0.16)


func _on_mode_finished(result: Dictionary) -> void:
	GameState.complete_selected_level(result)
	_update_result_background(result)
	if result.get("suppress_result_panel", false):
		if result_panel != null:
			result_panel.visible = false
		_configure_settlement_hud()
		return
	if result_panel != null:
		result_panel.visible = true
	if level_id == "airport_arrival_quiz":
		_populate_airport_result_panel(result)
		return
	if result_title_label != null:
		result_title_label.text = "挑战成功" if result.get("success", false) else "挑战失败"
	if result_label != null:
		var display_text := _format_result_text(String(result.get("report_text", "成功" if result.get("success", false) else "失败")))
		result_label.text = display_text
		result_label.add_theme_font_size_override("font_size", _get_result_font_size(display_text))
	_update_result_stars(result)


func _configure_settlement_hud() -> void:
	if title_label != null:
		title_label.visible = false
	if score_label != null:
		score_label.visible = false
	if time_label != null:
		time_label.visible = false
	if lives_container != null:
		lives_container.visible = false

	var hud := get_node_or_null("HUDLayer/HUD") as HBoxContainer
	if hud != null:
		hud.offset_left = 28.0
		hud.offset_top = 24.0
		hud.offset_right = -28.0
		hud.offset_bottom = 118.0
		hud.custom_minimum_size = Vector2(0, 94)

	var back_button := get_node_or_null("HUDLayer/HUD/BackButton") as Button
	if back_button != null:
		back_button.custom_minimum_size = Vector2(132, 94)
		back_button.pivot_offset = back_button.custom_minimum_size * 0.5
		back_button.icon = back_button_texture
		back_button.expand_icon = true


func _update_result_background(result: Dictionary) -> void:
	if result_panel_image == null or level_id != "snail_chase":
		return

	var texture_path := LEVEL_1_SUCCESS_RESULT_TEXTURE_PATH if result.get("success", false) else LEVEL_1_FAIL_RESULT_TEXTURE_PATH
	result_panel_image.texture = _load_texture(texture_path)


func _populate_airport_result_panel(result: Dictionary) -> void:
	if result_title_label != null:
		result_title_label.text = String(result.get("ending_title", "结算"))
	if result_description_label != null:
		result_description_label.text = String(result.get("ending_description", result.get("report_text", ""))).strip_edges()
	if result_approvals_label != null:
		result_approvals_label.text = String(result.get("approvals", "0 赞同"))
	if result_favorites_label != null:
		result_favorites_label.text = String(result.get("favorites", "0 收藏"))
	if result_comments_label != null:
		var comments := Array(result.get("comments", []))
		var lines := PackedStringArray()
		for comment in comments:
			var comment_text := String(comment).strip_edges()
			if not comment_text.is_empty():
				lines.append("“%s”" % comment_text)
		result_comments_label.text = "\n".join(lines)
	_update_airport_metric(result_persona_label, result.get("persona", 0))
	_update_airport_metric(result_credibility_label, result.get("credibility", 0))
	_update_airport_metric(result_risk_label, result.get("risk", 0))
	_update_airport_metric(result_fame_label, result.get("fame", 0))


func _update_airport_metric(label: Label, value: Variant) -> void:
	if label == null:
		return

	var number := int(value)
	label.text = "+%d" % number if number > 0 else str(number)


func _format_result_text(text: String) -> String:
	if level_id != "airport_arrival_quiz":
		return text.strip_edges()

	var lines := text.strip_edges().split("\n")
	var compact_lines := PackedStringArray()
	for raw_line in lines:
		var line := String(raw_line).strip_edges()
		if line.is_empty():
			continue
		compact_lines.append(line)

	return "\n".join(compact_lines)


func _get_result_font_size(text: String) -> int:
	var lines := text.split("\n")
	var longest_line := 0
	for line in lines:
		longest_line = maxi(longest_line, String(line).length())

	if level_id == "snail_chase" and result_panel != null and result_panel.custom_minimum_size.x >= 1200:
		return 25

	var scale := 1.0
	if level_id == "airport_arrival_quiz" and result_panel != null and result_panel.custom_minimum_size.x >= 1200:
		scale = 1.38

	var size := 18
	if lines.size() >= 22 or longest_line >= 28:
		size = 15
	elif lines.size() >= 18 or longest_line >= 24:
		size = 16
	elif lines.size() >= 14:
		size = 17

	return roundi(float(size) * scale)


func _update_result_stars(result: Dictionary) -> void:
	if result_star_row == null:
		return

	var filled_count := _get_result_star_count(result)
	var filled_color := Color(1.0, 0.75, 0.16)
	var empty_color := Color(0.66, 0.55, 0.40, 0.48)
	for i in result_star_row.get_child_count():
		var star := result_star_row.get_child(i) as Label
		if star == null:
			continue
		star.text = "★"
		star.add_theme_color_override("font_color", filled_color if i < filled_count else empty_color)


func _get_result_star_count(result: Dictionary) -> int:
	if result.get("success", false):
		return 3

	var target := maxf(1.0, float(result.get("target_score", 1)))
	var score_ratio := clampf(float(result.get("score", 0)) / target, 0.0, 1.0)
	return clampi(floori(score_ratio * 3.0), 0, 2)


func _load_texture(path: String) -> Texture2D:
	if FileAccess.file_exists("%s.import" % path):
		var texture := load(path) as Texture2D
		if texture != null:
			return texture

	var image := Image.load_from_file(path)
	if image == null:
		push_error("Cannot load image: %s" % path)
		return PlaceholderTexture2D.new()
	return ImageTexture.create_from_image(image)
