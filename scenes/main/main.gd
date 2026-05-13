extends Control

const LEVEL_HOST_SCENE_PATH := "res://scenes/level_host/level_host.tscn"
const COLLECTION_COMPLETE_TEXT := "愿我们在疲惫生活中拥有追逐星光的理想"

@export var unlocked_level_count := 5

@onready var start_menu: Control = $StartMenu
@onready var level_select_menu: Control = $LevelSelectMenu
@onready var start_button: Button = $StartMenu/MenuRoot/StartButton
@onready var back_button: Button = $LevelSelectMenu/Header/BackButton
@onready var collection_label: Label = $LevelSelectMenu/CollectionLabel
@onready var result_label: Label = $LevelSelectMenu/ResultLabel
@onready var player_marker: TextureRect = $LevelSelectMenu/LevelLayer/PlayerMarker
@onready var level_slots: Array[Control] = [
	$LevelSelectMenu/LevelLayer/LevelSlot1,
	$LevelSelectMenu/LevelLayer/LevelSlot2,
	$LevelSelectMenu/LevelLayer/LevelSlot3,
	$LevelSelectMenu/LevelLayer/LevelSlot4,
	$LevelSelectMenu/LevelLayer/LevelSlot5
]

var collection_button: Button
var collection_overlay: ColorRect
var collection_panel: PanelContainer
var collection_complete_label: Label
var collection_grid: HBoxContainer
var collection_empty_label: Label
var collection_panel_tween: Tween


func _ready() -> void:
	start_button.pressed.connect(_show_level_select)
	back_button.pressed.connect(_show_cover)
	level_select_menu.resized.connect(_update_player_marker)
	GameState.collection_changed.connect(_on_collection_changed)
	_setup_back_button_hover(back_button)
	_setup_level_buttons()
	_setup_collection_view()
	if GameState.consume_level_select_request():
		_show_level_select()
	else:
		_show_cover()


func _show_cover() -> void:
	start_menu.show()
	level_select_menu.hide()


func _show_level_select() -> void:
	start_menu.hide()
	level_select_menu.show()
	_update_level_buttons()
	_update_collection_label()
	call_deferred("_update_player_marker")
	_update_last_result()


func _setup_level_buttons() -> void:
	var levels := GameState.get_levels()
	for index in range(level_slots.size()):
		var button := level_slots[index].get_node("Button") as Button
		button.text = str(index + 1)
		_make_button_background_transparent(button)

		if index < levels.size():
			button.pressed.connect(_start_level.bind(index))

	_update_level_buttons()


func _update_level_buttons() -> void:
	var levels := GameState.get_levels()
	for index in range(level_slots.size()):
		var slot := level_slots[index]
		var button := slot.get_node("Button") as Button
		var is_configured := index < levels.size()
		var is_unlocked := is_configured and index < unlocked_level_count
		var lock_icon := slot.get_node_or_null("LockIcon") as TextureRect

		slot.visible = true
		button.text = str(index + 1) if is_unlocked else ""
		button.disabled = not is_unlocked
		button.focus_mode = Control.FOCUS_ALL if is_unlocked else Control.FOCUS_NONE
		if lock_icon != null:
			lock_icon.visible = not is_unlocked

	_update_player_marker()
	_update_collection_label()


func _update_player_marker() -> void:
	if player_marker == null or level_slots.is_empty():
		return

	var slot_index := clampi(GameState.selected_level_index, 0, level_slots.size() - 1)
	var target_slot := level_slots[slot_index]
	player_marker.visible = target_slot.visible
	if not target_slot.visible:
		return

	var marker_size := player_marker.custom_minimum_size
	if marker_size == Vector2.ZERO:
		marker_size = player_marker.size

	player_marker.size = marker_size
	player_marker.position = target_slot.position + Vector2(
		(target_slot.size.x - marker_size.x) * 0.5,
		-marker_size.y + 24.0
	)


func _make_button_background_transparent(button: Button) -> void:
	var empty := StyleBoxEmpty.new()
	button.add_theme_stylebox_override("normal", empty)
	button.add_theme_stylebox_override("hover", empty)
	button.add_theme_stylebox_override("pressed", empty)
	button.add_theme_stylebox_override("disabled", empty)
	button.add_theme_stylebox_override("focus", empty)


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


func _start_level(index: int) -> void:
	if index >= unlocked_level_count:
		return

	GameState.select_level(index)
	var levels := GameState.get_levels()
	var level_scene_path := String(levels[index].get("level_scene", ""))
	var packed := load(level_scene_path) as PackedScene if not level_scene_path.is_empty() else null
	if packed == null:
		packed = load(LEVEL_HOST_SCENE_PATH) as PackedScene
	get_tree().change_scene_to_packed(packed)


func _on_collection_changed(_unlocked_count: int, _total_count: int) -> void:
	_update_collection_label()
	if collection_overlay != null and collection_overlay.visible:
		_populate_collection_cards()


func _update_collection_label() -> void:
	if collection_label == null:
		return

	collection_label.text = "已解锁卡片%d/%d" % [
		GameState.get_unlocked_collection_card_count(),
		GameState.get_collection_card_total_count()
	]


func _setup_collection_view() -> void:
	collection_button = Button.new()
	collection_button.name = "CollectionButton"
	collection_button.text = "查看"
	collection_button.custom_minimum_size = Vector2(104, 40)
	collection_button.anchor_left = 0.5
	collection_button.anchor_right = 0.5
	collection_button.anchor_top = 1.0
	collection_button.anchor_bottom = 1.0
	collection_button.offset_left = 158.0
	collection_button.offset_top = -120.0
	collection_button.offset_right = 262.0
	collection_button.offset_bottom = -80.0
	collection_button.add_theme_font_size_override("font_size", 22)
	collection_button.add_theme_color_override("font_color", Color(0.24, 0.12, 0.04, 1))
	collection_button.add_theme_color_override("font_hover_color", Color(0.52, 0.22, 0.06, 1))
	collection_button.add_theme_stylebox_override("normal", _make_pill_style(Color(1.0, 0.82, 0.32, 0.92), Color(0.45, 0.24, 0.07, 0.9)))
	collection_button.add_theme_stylebox_override("hover", _make_pill_style(Color(1.0, 0.90, 0.46, 0.96), Color(0.50, 0.25, 0.05, 0.95)))
	collection_button.add_theme_stylebox_override("pressed", _make_pill_style(Color(0.94, 0.68, 0.22, 0.98), Color(0.40, 0.20, 0.05, 1)))
	collection_button.pressed.connect(_show_collection_overlay)
	level_select_menu.add_child(collection_button)

	collection_overlay = ColorRect.new()
	collection_overlay.name = "CollectionOverlay"
	collection_overlay.visible = false
	collection_overlay.color = Color(0.10, 0.07, 0.03, 0.48)
	collection_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	collection_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	level_select_menu.add_child(collection_overlay)

	var center := CenterContainer.new()
	center.name = "CollectionOverlayCenter"
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	collection_overlay.add_child(center)

	collection_panel = PanelContainer.new()
	collection_panel.name = "CollectionPanel"
	collection_panel.custom_minimum_size = Vector2(1080, 612)
	collection_panel.add_theme_stylebox_override("panel", _make_panel_style())
	center.add_child(collection_panel)

	var box := VBoxContainer.new()
	box.name = "Box"
	box.add_theme_constant_override("separation", 14)
	collection_panel.add_child(box)

	var header := HBoxContainer.new()
	header.name = "Header"
	header.custom_minimum_size = Vector2(0, 54)
	header.add_theme_constant_override("separation", 12)
	box.add_child(header)

	var title_label := Label.new()
	title_label.text = "收藏卡片"
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_label.add_theme_font_size_override("font_size", 34)
	title_label.add_theme_color_override("font_color", Color(0.20, 0.11, 0.04, 1))
	title_label.add_theme_color_override("font_shadow_color", Color(1.0, 0.94, 0.72, 0.85))
	title_label.add_theme_constant_override("shadow_offset_x", 2)
	title_label.add_theme_constant_override("shadow_offset_y", 2)
	header.add_child(title_label)

	var close_button := Button.new()
	close_button.text = "关闭"
	close_button.custom_minimum_size = Vector2(112, 42)
	close_button.add_theme_font_size_override("font_size", 20)
	close_button.add_theme_color_override("font_color", Color(0.24, 0.12, 0.04, 1))
	close_button.add_theme_stylebox_override("normal", _make_pill_style(Color(1.0, 0.85, 0.42, 0.92), Color(0.45, 0.24, 0.07, 0.9)))
	close_button.add_theme_stylebox_override("hover", _make_pill_style(Color(1.0, 0.92, 0.54, 0.96), Color(0.50, 0.25, 0.05, 0.95)))
	close_button.add_theme_stylebox_override("pressed", _make_pill_style(Color(0.94, 0.70, 0.25, 0.98), Color(0.40, 0.20, 0.05, 1)))
	close_button.pressed.connect(_hide_collection_overlay)
	header.add_child(close_button)

	collection_complete_label = Label.new()
	collection_complete_label.visible = false
	collection_complete_label.text = "「%s」" % COLLECTION_COMPLETE_TEXT
	collection_complete_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	collection_complete_label.add_theme_font_size_override("font_size", 30)
	collection_complete_label.add_theme_color_override("font_color", Color(0.23, 0.12, 0.05, 1))
	collection_complete_label.add_theme_color_override("font_shadow_color", Color(1.0, 0.94, 0.72, 0.9))
	collection_complete_label.add_theme_constant_override("shadow_offset_x", 2)
	collection_complete_label.add_theme_constant_override("shadow_offset_y", 2)
	box.add_child(collection_complete_label)

	var card_center := CenterContainer.new()
	card_center.name = "CardCenter"
	card_center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(card_center)

	collection_grid = HBoxContainer.new()
	collection_grid.name = "CardRow"
	collection_grid.alignment = BoxContainer.ALIGNMENT_CENTER
	collection_grid.add_theme_constant_override("separation", 24)
	card_center.add_child(collection_grid)

	collection_empty_label = Label.new()
	collection_empty_label.visible = false
	collection_empty_label.text = "还没有解锁卡片"
	collection_empty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	collection_empty_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	collection_empty_label.add_theme_font_size_override("font_size", 30)
	collection_empty_label.add_theme_color_override("font_color", Color(0.25, 0.14, 0.06, 0.82))
	card_center.add_child(collection_empty_label)


func _show_collection_overlay() -> void:
	_populate_collection_cards()
	collection_overlay.visible = true
	collection_overlay.modulate = Color(1, 1, 1, 0)
	collection_panel.scale = Vector2(0.965, 0.965)
	collection_panel.pivot_offset = collection_panel.size * 0.5
	if collection_panel_tween != null:
		collection_panel_tween.kill()
	collection_panel_tween = collection_overlay.create_tween()
	collection_panel_tween.set_parallel(true)
	collection_panel_tween.set_trans(Tween.TRANS_CUBIC)
	collection_panel_tween.set_ease(Tween.EASE_OUT)
	collection_panel_tween.tween_property(collection_overlay, "modulate", Color.WHITE, 0.2)
	collection_panel_tween.tween_property(collection_panel, "scale", Vector2.ONE, 0.24)


func _hide_collection_overlay() -> void:
	collection_overlay.visible = false


func _populate_collection_cards() -> void:
	for child in collection_grid.get_children():
		child.queue_free()

	var unlocked_cards: Array = []
	for card in GameState.get_collection_cards():
		if bool(card.get("unlocked", false)):
			unlocked_cards.append(card)

	var unlocked_count := unlocked_cards.size()
	collection_complete_label.visible = unlocked_count == GameState.get_collection_card_total_count()
	collection_grid.visible = unlocked_count > 0
	collection_empty_label.visible = unlocked_count == 0
	collection_grid.add_theme_constant_override("separation", _get_collection_card_gap(unlocked_count))

	for card in unlocked_cards:
		var texture := load(String(card.get("texture_path", ""))) as Texture2D
		if texture == null:
			continue

		var card_frame := PanelContainer.new()
		card_frame.custom_minimum_size = _get_collection_card_size(unlocked_count)
		card_frame.add_theme_stylebox_override("panel", _make_card_frame_style())
		collection_grid.add_child(card_frame)

		var image := TextureRect.new()
		image.texture = texture
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		image.custom_minimum_size = _get_collection_card_size(unlocked_count)
		card_frame.add_child(image)


func _get_collection_card_size(count: int) -> Vector2:
	var height := 420.0
	if count >= 5:
		height = 338.0
	elif count == 4:
		height = 360.0
	elif count == 3:
		height = 390.0
	elif count == 2:
		height = 410.0
	elif count <= 1:
		height = 430.0
	return Vector2(roundf(height * 355.0 / 887.0), height)


func _get_collection_card_gap(count: int) -> int:
	if count >= 5:
		return 18
	if count == 4:
		return 22
	return 30


func _make_pill_style(bg_color: Color, border_color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg_color
	style.border_color = border_color
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 2
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_left = 8
	style.corner_radius_bottom_right = 8
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 5
	style.content_margin_bottom = 5
	return style


func _make_panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(1.0, 0.90, 0.62, 0.99)
	style.border_color = Color(0.37, 0.20, 0.06, 0.95)
	style.border_width_left = 4
	style.border_width_top = 4
	style.border_width_right = 4
	style.border_width_bottom = 4
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_left = 8
	style.corner_radius_bottom_right = 8
	style.shadow_color = Color(0.08, 0.05, 0.02, 0.28)
	style.shadow_size = 16
	style.content_margin_left = 32
	style.content_margin_top = 24
	style.content_margin_right = 32
	style.content_margin_bottom = 28
	return style


func _make_card_frame_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(1.0, 0.96, 0.82, 0.98)
	style.border_color = Color(0.35, 0.19, 0.06, 0.88)
	style.border_width_left = 3
	style.border_width_top = 3
	style.border_width_right = 3
	style.border_width_bottom = 3
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_left = 8
	style.corner_radius_bottom_right = 8
	style.shadow_color = Color(0.10, 0.06, 0.02, 0.22)
	style.shadow_size = 9
	style.content_margin_left = 5
	style.content_margin_top = 5
	style.content_margin_right = 5
	style.content_margin_bottom = 5
	return style


func _update_last_result() -> void:
	if GameState.last_result.is_empty():
		result_label.text = ""
		return

	var status := "完成" if GameState.last_result.get("success", false) else "失败"
	if GameState.last_result.get("scoreless", false):
		result_label.text = "上一局：%s，坚持 %d 秒" % [
			status,
			int(GameState.last_result.get("survival_seconds", GameState.last_result.get("score", 0)))
		]
		return

	result_label.text = "上一局：%s，得分 %d/%d" % [
		status,
		int(GameState.last_result.get("score", 0)),
		int(GameState.last_result.get("target_score", 0))
	]
