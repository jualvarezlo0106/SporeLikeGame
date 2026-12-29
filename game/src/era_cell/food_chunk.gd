class_name FoodChunk
extends Area2D

signal consumed(chunk: FoodChunk)

const PLANT_TEXTURE: Texture2D = preload("res://assets/art_2d/food_plant.svg")
const MEAT_TEXTURE: Texture2D = preload("res://assets/art_2d/food_meat.svg")

@export var is_meat: bool = false
@export var food_tier: int = 1
@export var biomass_value: float = 4.5
@export var dna_value: int = 1

var chunk_coord: Vector2i = Vector2i.ZERO
var saturation_level: float = 1.0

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
	apply_stratum_state(GameState.scale_tier)


func setup(meat: bool, biomass_amt: float = 8.0, dna_amt: int = 5, tier: int = 1) -> void:
	is_meat = meat
	biomass_value = biomass_amt
	dna_value = dna_amt
	food_tier = maxi(1, tier)
	if is_inside_tree():
		collision_layer = 4 if is_meat else 2
		_apply_visual()
		apply_stratum_state(GameState.scale_tier)


func apply_stratum_state(player_tier: int) -> void:
	var tier_scale: float = GameState.get_scale_for_tier(food_tier)
	_base_scale = Vector2(tier_scale, tier_scale)
	scale = _base_scale

	var delta: int = food_tier - player_tier
	if delta <= -2:
		# Muy pequeño: irrelevante y no interactuable
		z_index = -3
		modulate = Color(0.80, 0.82, 0.82, 0.26)
		set_deferred("monitorable", false)
	elif delta == -1:
		# Menor: aún interactuable, rinde menos ADN
		z_index = -1
		modulate = Color(1.0, 1.0, 1.0, 0.80)
		set_deferred("monitorable", not _consumed_flag)
	elif delta == 0:
		# Estrato actual: interactuable al 100%
		z_index = 0
		modulate = Color.WHITE
		set_deferred("monitorable", not _consumed_flag)
	elif delta == 1:
		# Recién visible pero demasiado grande para comerlo
		z_index = 1
		modulate = Color.WHITE
		set_deferred("monitorable", not _consumed_flag)
	else:
		# Silueta profunda de un estrato superior aún bloqueado
		z_index = -4
		modulate = Color(0.62, 0.68, 0.72, 0.45)
		set_deferred("monitorable", false)
	saturation_level = GameState.get_entity_saturation(food_tier)
	if sprite != null and sprite.material is ShaderMaterial:
		(sprite.material as ShaderMaterial).set_shader_parameter("saturation", saturation_level)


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
		"tier": food_tier,
	}
	consumed.emit(self)
	queue_free()
	return data
