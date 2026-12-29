class_name FoodChunk
extends Area2D

signal consumed(chunk: FoodChunk)

const INK_COLOR: Color = Color(0.169, 0.118, 0.086, 1.0) # Walnut Ink #2B1E16
const PLANT_COLOR: Color = Color(0.42, 0.557, 0.459, 1.0) # Dusty Sage #6B8E75
const PLANT_HIGHLIGHT: Color = Color(0.71, 0.87, 0.49, 1.0)
const MEAT_COLOR: Color = Color(0.722, 0.365, 0.22, 1.0) # Terracotta #B85D38
const MEAT_HIGHLIGHT: Color = Color(0.95, 0.67, 0.51, 1.0)

@export var is_meat: bool = false
@export var biomass_value: float = 8.0
@export var dna_value: int = 5

var _phase: float = 0.0
var _consumed_flag: bool = false
var _base_scale: Vector2 = Vector2.ONE


func _ready() -> void:
	_phase = randf() * TAU
	monitoring = false
	monitorable = true
	collision_mask = 0
	collision_layer = 4 if is_meat else 2 # bit 3 = meat_food, bit 2 = plant_food
	queue_redraw()


func setup(meat: bool, biomass_amt: float = 8.0, dna_amt: int = 5) -> void:
	is_meat = meat
	biomass_value = biomass_amt
	dna_value = dna_amt
	if is_inside_tree():
		collision_layer = 4 if is_meat else 2
		queue_redraw()


func _process(delta: float) -> void:
	if _consumed_flag:
		return
	_phase += delta * 2.2
	rotation += delta * (0.35 if is_meat else -0.22)
	var pulse: float = 1.0 + sin(_phase) * 0.06
	scale = _base_scale * pulse


func consume() -> Dictionary:
	if _consumed_flag:
		return {}
	_consumed_flag = true
	set_deferred("monitorable", false)
	var data: Dictionary = {
		"is_meat": is_meat,
		"biomass": biomass_value,
		"dna": dna_value,
	}
	consumed.emit(self)
	queue_free()
	return data


func _draw() -> void:
	if is_meat:
		var pts: PackedVector2Array = PackedVector2Array([
			Vector2(-11, -5),
			Vector2(-2, -12),
			Vector2(10, -7),
			Vector2(12, 4),
			Vector2(3, 11),
			Vector2(-9, 8),
		])
		draw_colored_polygon(pts, MEAT_COLOR)
		var closed: PackedVector2Array = pts.duplicate()
		closed.append(pts[0])
		draw_polyline(closed, INK_COLOR, 3.0, true)
		draw_circle(Vector2(-3, -3), 4.0, MEAT_HIGHLIGHT)
		draw_line(Vector2(-1, 5), Vector2(6, 2), MEAT_HIGHLIGHT, 2.0, true)
	else:
		# Racimo de microalga con contorno entintado
		var main_col: Color = PLANT_COLOR
		draw_circle(Vector2(-5, -3), 7.5, INK_COLOR)
		draw_circle(Vector2(6, -1), 6.5, INK_COLOR)
		draw_circle(Vector2(0, 6), 6.5, INK_COLOR)
		draw_circle(Vector2(-5, -3), 5.0, main_col)
		draw_circle(Vector2(6, -1), 4.2, main_col)
		draw_circle(Vector2(0, 6), 4.2, main_col)
		draw_circle(Vector2(-5, -4), 2.3, PLANT_HIGHLIGHT)
		draw_circle(Vector2(6, -2), 1.8, PLANT_HIGHLIGHT)
		draw_circle(Vector2(0, 5), 1.6, Color(1.0, 0.784, 0.216, 0.85))
