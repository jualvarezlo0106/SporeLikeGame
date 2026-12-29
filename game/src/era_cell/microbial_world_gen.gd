class_name MicrobialWorldGen
extends RefCounted

enum BiomeType {
	ALGAL_SHALLOWS,
	THERMAL_VENTS,
	BIOLUM_ABYSS,
	SILT_CURRENTS,
}

const BIOME_PALETTES: Dictionary = {
	BiomeType.ALGAL_SHALLOWS: {
		"name": "Arrecife de Algas Luminosas",
		"deep": Color(0.08, 0.24, 0.27, 1.0),
		"mid": Color(0.14, 0.36, 0.37, 1.0),
		"caustic": Color(0.42, 0.65, 0.52, 1.0),
		"accent": Color(0.71, 0.87, 0.49, 1.0),
	},
	BiomeType.THERMAL_VENTS: {
		"name": "Fumarolas Minerales",
		"deep": Color(0.16, 0.11, 0.09, 1.0),
		"mid": Color(0.28, 0.17, 0.13, 1.0),
		"caustic": Color(0.722, 0.365, 0.22, 1.0),
		"accent": Color(1.0, 0.784, 0.216, 1.0),
	},
	BiomeType.BIOLUM_ABYSS: {
		"name": "Abismo Bioluminiscente",
		"deep": Color(0.07, 0.09, 0.18, 1.0),
		"mid": Color(0.13, 0.14, 0.28, 1.0),
		"caustic": Color(0.43, 0.30, 0.62, 1.0),
		"accent": Color(0.30, 0.88, 0.82, 1.0),
	},
	BiomeType.SILT_CURRENTS: {
		"name": "Corrientes de Detritos",
		"deep": Color(0.10, 0.20, 0.23, 1.0),
		"mid": Color(0.19, 0.32, 0.36, 1.0),
		"caustic": Color(0.55, 0.63, 0.60, 1.0),
		"accent": Color(0.91, 0.847, 0.722, 1.0),
	},
}

var world_seed: int = 133701
var _temp_noise: FastNoiseLite = null
var _nutrient_noise: FastNoiseLite = null


func _init(seed_value: int = 133701) -> void:
	setup(seed_value)


func setup(seed_value: int) -> void:
	world_seed = seed_value

	_temp_noise = FastNoiseLite.new()
	_temp_noise.seed = seed_value
	_temp_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_temp_noise.frequency = 0.00038
	_temp_noise.fractal_octaves = 2

	_nutrient_noise = FastNoiseLite.new()
	_nutrient_noise.seed = seed_value + 7919
	_nutrient_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_nutrient_noise.frequency = 0.00034
	_nutrient_noise.fractal_octaves = 2


func compute_chunk_seed(cx: int, cy: int, salt: int = 0) -> int:
	# Mezcla entera determinista segura dentro de int64 con signo
	var h: int = world_seed
	h = (h * 6364136223846793005 + 1442695040888963407) ^ (cx * 73856093)
	h = (h * 6364136223846793005 + 1442695040888963407) ^ (cy * 19349663)
	h = (h * 6364136223846793005 + 1442695040888963407) ^ (salt * 83492791)
	return h


func sample_climate(world_pos: Vector2) -> Vector2:
	var temp: float = _temp_noise.get_noise_2d(world_pos.x, world_pos.y)
	var nutrient: float = _nutrient_noise.get_noise_2d(world_pos.x, world_pos.y)
	return Vector2(temp, nutrient)


func get_biome_at(world_pos: Vector2) -> BiomeType:
	var climate: Vector2 = sample_climate(world_pos)
	if climate.x >= 0.0:
		return BiomeType.THERMAL_VENTS if climate.y < 0.0 else BiomeType.ALGAL_SHALLOWS
	return BiomeType.BIOLUM_ABYSS if climate.y < 0.0 else BiomeType.SILT_CURRENTS


static func get_biome_name(biome: BiomeType) -> String:
	var entry: Dictionary = BIOME_PALETTES.get(biome, BIOME_PALETTES[BiomeType.ALGAL_SHALLOWS])
	return str(entry["name"])


static func get_biome_palette(biome: BiomeType) -> Dictionary:
	return BIOME_PALETTES.get(biome, BIOME_PALETTES[BiomeType.ALGAL_SHALLOWS])


func get_blended_palette(world_pos: Vector2) -> Dictionary:
	var c: Vector2 = sample_climate(world_pos)
	var tx: float = smoothstep(-0.24, 0.24, c.x) # 0 = frío, 1 = cálido
	var ty: float = smoothstep(-0.24, 0.24, c.y) # 0 = profundo/mineral, 1 = rico/superficial

	var p_cold_low: Dictionary = BIOME_PALETTES[BiomeType.BIOLUM_ABYSS]
	var p_cold_high: Dictionary = BIOME_PALETTES[BiomeType.SILT_CURRENTS]
	var p_warm_low: Dictionary = BIOME_PALETTES[BiomeType.THERMAL_VENTS]
	var p_warm_high: Dictionary = BIOME_PALETTES[BiomeType.ALGAL_SHALLOWS]

	var deep_c: Color = (p_cold_low["deep"] as Color).lerp(p_cold_high["deep"] as Color, ty).lerp(
		(p_warm_low["deep"] as Color).lerp(p_warm_high["deep"] as Color, ty), tx
	)
	var mid_c: Color = (p_cold_low["mid"] as Color).lerp(p_cold_high["mid"] as Color, ty).lerp(
		(p_warm_low["mid"] as Color).lerp(p_warm_high["mid"] as Color, ty), tx
	)
	var caustic_c: Color = (p_cold_low["caustic"] as Color).lerp(p_cold_high["caustic"] as Color, ty).lerp(
		(p_warm_low["caustic"] as Color).lerp(p_warm_high["caustic"] as Color, ty), tx
	)
	var accent_c: Color = (p_cold_low["accent"] as Color).lerp(p_cold_high["accent"] as Color, ty).lerp(
		(p_warm_low["accent"] as Color).lerp(p_warm_high["accent"] as Color, ty), tx
	)
	return {
		"deep": deep_c,
		"mid": mid_c,
		"caustic": caustic_c,
		"accent": accent_c,
		"biome": get_biome_at(world_pos),
	}


func generate_chunk_data(cx: int, cy: int, chunk_size: float, player_tier: int) -> Dictionary:
	var origin: Vector2 = Vector2(float(cx) * chunk_size, float(cy) * chunk_size)
	var center: Vector2 = origin + Vector2(chunk_size * 0.5, chunk_size * 0.5)
	var biome: BiomeType = get_biome_at(center)

	var props_rng: RandomNumberGenerator = RandomNumberGenerator.new()
	props_rng.seed = compute_chunk_seed(cx, cy, 11)
	var eco_rng: RandomNumberGenerator = RandomNumberGenerator.new()
	eco_rng.seed = compute_chunk_seed(cx, cy, 37 + player_tier * 17)

	# 1. Props artísticos del fondo (definidos por bioma)
	var props: Array[Dictionary] = []
	var prop_count: int = props_rng.randi_range(6, 10)
	for _i: int in prop_count:
		var pos: Vector2 = origin + Vector2(
			props_rng.randf_range(60.0, chunk_size - 60.0),
			props_rng.randf_range(60.0, chunk_size - 60.0)
		)
		var prop_data: Dictionary = {
			"pos": pos,
			"biome": int(biome),
			"radius": props_rng.randf_range(34.0, 96.0),
			"angle": props_rng.randf_range(0.0, TAU),
			"phase": props_rng.randf_range(0.0, TAU),
			"variant": props_rng.randi_range(0, 2),
		}
		props.append(prop_data)

	# 2. Comida por bioma y estratos relativos al jugador
	var meat_chance: float = 0.28
	var food_count: int = 8
	var pred_chance: float = 0.30
	var cell_count: int = 3
	var bonus_dna_mult: float = 1.0

	match biome:
		BiomeType.ALGAL_SHALLOWS:
			meat_chance = 0.22
			food_count = 10
			pred_chance = 0.22
			cell_count = 3
		BiomeType.THERMAL_VENTS:
			meat_chance = 0.56
			food_count = 8
			pred_chance = 0.52
			cell_count = 4
			bonus_dna_mult = 1.2
		BiomeType.BIOLUM_ABYSS:
			meat_chance = 0.38
			food_count = 9
			pred_chance = 0.36
			cell_count = 3
			bonus_dna_mult = 1.35
		BiomeType.SILT_CURRENTS:
			meat_chance = 0.35
			food_count = 9
			pred_chance = 0.32
			cell_count = 3

	var foods: Array[Dictionary] = []
	for _i: int in food_count:
		var pos: Vector2 = origin + Vector2(
			eco_rng.randf_range(40.0, chunk_size - 40.0),
			eco_rng.randf_range(40.0, chunk_size - 40.0)
		)
		var tier: int = _pick_relative_tier(eco_rng, player_tier, true)
		var is_meat: bool = eco_rng.randf() < meat_chance
		var base_dna: int = int(roundf(float((7 if is_meat else 5) + (tier - 1) * 3) * bonus_dna_mult))
		var base_bio: float = (11.0 if is_meat else 8.0) + float(tier - 1) * 3.0
		foods.append({
			"pos": pos,
			"is_meat": is_meat,
			"tier": tier,
			"dna": base_dna,
			"biomass": base_bio,
		})

	# 3. Organismos IA por bioma y estratos
	var cells: Array[Dictionary] = []
	for _i: int in cell_count:
		var pos: Vector2 = origin + Vector2(
			eco_rng.randf_range(80.0, chunk_size - 80.0),
			eco_rng.randf_range(80.0, chunk_size - 80.0)
		)
		var tier: int = _pick_relative_tier(eco_rng, player_tier, false)
		var is_pred: bool = eco_rng.randf() < pred_chance
		cells.append({
			"pos": pos,
			"is_predator": is_pred,
			"tier": tier,
		})

	return {
		"coord": Vector2i(cx, cy),
		"biome": int(biome),
		"props": props,
		"foods": foods,
		"cells": cells,
	}


func _pick_relative_tier(rng: RandomNumberGenerator, player_tier: int, is_food: bool) -> int:
	var roll: float = rng.randf()
	var delta: int = 0
	if is_food:
		# 18% micro (-1), 54% par (0), 16% grande (+1), 12% irrelevante (-2) si tier >= 3 o silueta (+2)
		if roll < 0.12:
			delta = -2 if player_tier >= 3 else 2
		elif roll < 0.30:
			delta = -1
		elif roll < 0.84:
			delta = 0
		else:
			delta = 1
	else:
		# Para células IA: muestra el salto de ecosistema con microfauna y gigantes bloqueados
		if roll < 0.14:
			delta = -2 if player_tier >= 3 else 2
		elif roll < 0.34:
			delta = -1
		elif roll < 0.78:
			delta = 0
		else:
			delta = 1
	return clampi(player_tier + delta, 1, 6)
