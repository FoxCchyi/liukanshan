extends Node

signal level_started(level: Dictionary)
signal level_completed(level: Dictionary, result: Dictionary)
signal collection_changed(unlocked_count: int, total_count: int)

const COLLECTION_SAVE_PATH := "user://collection_cards.cfg"
const COLLECTION_CARDS := [
	{
		"level_id": "snail_chase",
		"title": "焦虑",
		"texture_path": "res://assets/art/ui/collection_cards/card_1_pressure.png",
		"survival_seconds": 30
	},
	{
		"level_id": "airport_arrival_quiz",
		"title": "人设",
		"texture_path": "res://assets/art/ui/collection_cards/card_2_persona.png",
		"requires_success": true
	},
	{
		"level_id": "zucchini_eggplant_stew",
		"title": "生活",
		"texture_path": "res://assets/art/ui/collection_cards/card_3_life.png",
		"requires_success": true
	},
	{
		"level_id": "cola_survivor",
		"title": "输出",
		"texture_path": "res://assets/art/ui/collection_cards/card_4_output.png",
		"survival_seconds": 20
	},
	{
		"level_id": "platform_jump",
		"title": "理想",
		"texture_path": "res://assets/art/ui/collection_cards/card_5_ideal.png",
		"survival_seconds": 15
	}
]

const LEVELS := [
	{
		"id": "snail_chase",
		"title": "第一关: 蜗牛追杀",
		"description": "给你10亿美元，但会有一只蜗牛永远追杀你，你干不干？",
		"level_scene": "res://scenes/levels/level_1_snail_chase.tscn",
		"mode_scene": "res://scenes/modes/snail_chase/snail_chase_mode.tscn",
		"player_texture": "res://assets/art/characters/player.png",
		"target_score": 60,
		"time_limit": 60.0,
		"lives": 3
	},
	{
		"id": "airport_arrival_quiz",
		"title": "第二关: 人在美国，刚下飞机",
		"description": "限时答题，根据回答生成一份人设报告。",
		"level_scene": "res://scenes/levels/level_2_airport_arrival_quiz.tscn",
		"mode_scene": "res://scenes/modes/airport_arrival_quiz/airport_arrival_quiz_mode.tscn",
		"config_path": "res://configs/level_2_airport_arrival_quiz.json"
	},
	{
		"id": "zucchini_eggplant_stew",
		"title": "第三关: 西葫芦炖茄子",
		"description": "第一人称做饭游戏，完成知乎名菜「西葫芦炖茄子」。",
		"level_scene": "res://scenes/levels/level_3_zucchini_eggplant_stew.tscn",
		"mode_scene": "res://scenes/modes/zucchini_eggplant_stew/zucchini_eggplant_stew_mode.tscn",
		"background_texture": "res://assets/art/backgrounds/cooking_level/wash_zucchini.png",
		"target_score": 7,
		"time_limit": 90.0
	},
	{
		"id": "cola_survivor",
		"title": "第四关: 无限可乐",
		"description": "如果你有一瓶永远也喝不完的可乐（500ml），你会怎么做？",
		"level_scene": "res://scenes/levels/level_4_cola_survivor.tscn",
		"mode_scene": "res://scenes/modes/cola_survivor/cola_survivor_mode.tscn",
		"player_texture": "res://assets/art/characters/player.png",
		"time_limit": 60.0,
		"lives": 3
	},
	{
		"id": "platform_jump",
		"title": "第五关: 追逐星光",
		"description": "不断向上跳跃，踩过普通、碎裂和移动平台，收集星星维持星光。",
		"level_scene": "res://scenes/levels/level_5_platform_jump.tscn",
		"mode_scene": "res://scenes/modes/platform_jump/platform_jump_mode.tscn",
		"player_texture": "res://assets/art/characters/player.png",
		"target_score": 100,
		"time_limit": 60.0
	}
]

var selected_level_index := 0
var last_result: Dictionary = {}
var last_unlocked_collection_card: Dictionary = {}
var return_to_level_select := false
var unlocked_cards: Dictionary = {}


func _ready() -> void:
	_load_collection()


func get_levels() -> Array:
	var levels: Array = []
	for level in LEVELS:
		levels.append(_with_external_config(level))
	return levels


func get_selected_level() -> Dictionary:
	return _with_external_config(LEVELS[selected_level_index])


func get_level_by_id(id: String) -> Dictionary:
	for level in LEVELS:
		if String(level.get("id", "")) == id:
			return _with_external_config(level)
	return get_selected_level()


func select_level(index: int) -> void:
	selected_level_index = clampi(index, 0, LEVELS.size() - 1)
	level_started.emit(get_selected_level())


func complete_selected_level(result: Dictionary) -> void:
	complete_level(get_selected_level(), result)


func complete_level(level: Dictionary, result: Dictionary) -> void:
	last_unlocked_collection_card = {}
	last_result = result.duplicate(true)
	_unlock_collection_card_if_needed(level, last_result)
	level_completed.emit(level, last_result)


func get_unlocked_collection_card_count() -> int:
	var count := 0
	for card in COLLECTION_CARDS:
		if unlocked_cards.get(String(card.get("level_id", "")), false):
			count += 1
	return count


func get_collection_card_total_count() -> int:
	return COLLECTION_CARDS.size()


func get_last_unlocked_collection_card() -> Dictionary:
	return last_unlocked_collection_card.duplicate(true)


func get_collection_cards() -> Array:
	var cards: Array = []
	for card in COLLECTION_CARDS:
		var card_state: Dictionary = card.duplicate(true)
		var level_id := String(card_state.get("level_id", ""))
		card_state["unlocked"] = bool(unlocked_cards.get(level_id, false))
		cards.append(card_state)
	return cards


func request_level_select_on_main() -> void:
	return_to_level_select = true


func consume_level_select_request() -> bool:
	var should_show_level_select := return_to_level_select
	return_to_level_select = false
	return should_show_level_select


func _with_external_config(level: Dictionary) -> Dictionary:
	var merged := level.duplicate(true)
	var config_path := String(merged.get("config_path", ""))
	if config_path.is_empty():
		return merged

	var config := _load_json_config(config_path)
	for key in config:
		merged[key] = config[key]

	return merged


func _load_json_config(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		push_warning("Level config not found: %s" % path)
		return {}

	var text := FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_warning("Level config is not a JSON object: %s" % path)
		return {}

	return parsed as Dictionary


func _unlock_collection_card_if_needed(level: Dictionary, result: Dictionary) -> void:
	var level_id := String(level.get("id", ""))
	if level_id.is_empty() or unlocked_cards.get(level_id, false):
		return

	for card in COLLECTION_CARDS:
		if String(card.get("level_id", "")) != level_id:
			continue

		if _is_collection_card_unlocked(card, result):
			unlocked_cards[level_id] = true
			last_unlocked_collection_card = card.duplicate(true)
			_save_collection()
			collection_changed.emit(get_unlocked_collection_card_count(), get_collection_card_total_count())
		return


func _is_collection_card_unlocked(card: Dictionary, result: Dictionary) -> bool:
	if bool(card.get("requires_success", false)):
		return bool(result.get("success", false))

	var required_seconds := int(card.get("survival_seconds", 0))
	if required_seconds > 0:
		var survived_seconds := int(result.get("survival_seconds", result.get("survival_score", 0)))
		return survived_seconds >= required_seconds

	return false


func _load_collection() -> void:
	unlocked_cards.clear()
	var config := ConfigFile.new()
	if config.load(COLLECTION_SAVE_PATH) != OK:
		return

	for card in COLLECTION_CARDS:
		var level_id := String(card.get("level_id", ""))
		unlocked_cards[level_id] = bool(config.get_value("cards", level_id, false))


func _save_collection() -> void:
	var config := ConfigFile.new()
	for card in COLLECTION_CARDS:
		var level_id := String(card.get("level_id", ""))
		config.set_value("cards", level_id, bool(unlocked_cards.get(level_id, false)))
	config.save(COLLECTION_SAVE_PATH)
