class_name FoodChunk
extends Area2D

signal consumed(chunk: FoodChunk)

const PLANT_TEXTURE: Texture2D = preload("res://assets/art_2d/food_plant.svg")
const MEAT_TEXTURE: Texture2D = preload("res://assets/art_2d/food_meat.svg")

@export var is_meat: bool = false
@export var biomass_value: float = 8.0
@export var dna_value: int = 5

var _phase: float = 0.0
var _consumed_flag: bool = false
var _base_scale: Vector2 = Vector2.ONE

@onready var sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	_phase = randf() * TAU
	monitoring = false
	monitorable = true
	collision_mask = 0
	collision_layer = 4 if is_meat else 2 # bit 3 = meat_food, bit 2 = plant_food
	_apply_visual()


func setup(meat: bool, biomass_amt: float = 8.0, dna_amt: int = 5) -> void:
	is_meat = meat
	biomass_value = biomass_amt
	dna_value = dna_amt
	if is_inside_tree():
		collision_layer = 4 if is_meat else 2
		_apply_visual()


func _apply_visual() -> void:
	if sprite != null:
		sprite.texture = MEAT_TEXTURE if is_meat else PLANT_TEXTURE
		var mat: ShaderMaterial = sprite.material as ShaderMaterial
		if mat != null:
			var glow: Color = Color(0.95, 0.52, 0.36, 1.0) if is_meat else Color(0.86, 1.0, 0.45, 1.0)
			mat.set_shader_parameter("glow_color", glow)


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
