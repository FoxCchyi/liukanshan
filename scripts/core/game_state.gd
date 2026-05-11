extends Node

signal level_started(level: Dictionary)
signal level_completed(level: Dictionary, result: Dictionary)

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
		"target_score": 8,
		"time_limit": 90.0
	}
]

var selected_level_index := 0
var last_result: Dictionary = {}
var return_to_level_select := false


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
	last_result = result.duplicate(true)
	level_completed.emit(get_selected_level(), last_result)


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
