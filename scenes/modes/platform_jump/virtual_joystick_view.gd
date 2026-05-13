extends Control

@export var center := Vector2(156, 568)
@export var radius := 86.0
@export var knob_radius := 31.0

var direction := Vector2.ZERO
var active := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var base_alpha := 0.34 if active else 0.24
	var ring_color := Color(0.08, 0.06, 0.04, base_alpha)
	var fill_color := Color(1.0, 0.96, 0.84, 0.18 if active else 0.12)
	var knob_color := Color(0.96, 0.38, 0.14, 0.74 if active else 0.58)
	var knob_position := center + direction * (radius - knob_radius)

	draw_circle(center, radius, fill_color)
	draw_arc(center, radius, 0.0, TAU, 96, ring_color, 8.0)
	draw_arc(center, radius * 0.62, 0.0, TAU, 96, Color(0.08, 0.06, 0.04, base_alpha * 0.58), 3.0)
	draw_circle(knob_position, knob_radius, knob_color)
	draw_arc(knob_position, knob_radius, 0.0, TAU, 72, Color(0.08, 0.05, 0.03, 0.36), 4.0)
