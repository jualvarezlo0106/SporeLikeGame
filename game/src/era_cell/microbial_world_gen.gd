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
		"name": "Arrecife Turquesa Luminoso",
		"deep": Color(0.06, 0.25, 0.30, 1.0),
		"mid": Color(0.11, 0.42, 0.45, 1.0),
		"nebula": Color(0.16, 0.54, 0.48, 1.0),
		"caustic": Color(0.48, 0.86, 0.68, 1.0),
		"accent": Color(0.56, 0.94, 0.60, 1.0),
	},
	BiomeType.THERMAL_VENTS: {
		"name": "Fumarolas Minerales",
		"deep": Color(0.15, 0.11, 0.10, 1.0),
		"mid": Color(0.28, 0.17, 0.14, 1.0),
		"nebula": Color(0.56, 0.28, 0.18, 1.0),
		"caustic": Color(0.86, 0.50, 0.28, 1.0),
		"accent": Color(1.0, 0.784, 0.216, 1.0),
	},
	BiomeType.BIOLUM_ABYSS: {
		"name": "Abismo Bioluminiscente",
		"deep": Color(0.09, 0.08, 0.22, 1.0),
		"mid": Color(0.18, 0.13, 0.36, 1.0),
		"nebula": Color(0.40, 0.20, 0.52, 1.0),
		"caustic": Color(0.28, 0.74, 0.78, 1.0),
		"accent": Color(0.42, 0.96, 0.88, 1.0),
	},
	BiomeType.SILT_CURRENTS: {
		"name": "Corrientes de Biofilm",
		"deep": Color(0.09, 0.21, 0.25, 1.0),
		"mid": Color(0.17, 0.36, 0.39, 1.0),
		"nebula": Color(0.32, 0.48, 0.46, 1.0),
		"caustic": Color(0.62, 0.74, 0.66, 1.0),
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
	var tx: float = smoothstep(-0.24, 0.24, c.x)
	var ty: float = smoothstep(-0.24, 0.24, c.y)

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
	var nebula_c: Color = (p_cold_low["nebula"] as Color).lerp(p_cold_high["nebula"] as Color, ty).lerp(
		(p_warm_low["nebula"] as Color).lerp(p_warm_high["nebula"] as Color, ty), tx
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
		"nebula": nebula_c,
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

	# 1. Formaciones orgánicas agrupadas en 2–4 islas (dejando ~75% agua abierta)
	var props: Array[Dictionary] = _generate_biome_clusters(props_rng, origin, chunk_size, biome)

	# 2. Densidad reducida de comida y fauna + economía pausada de ADN
	var meat_chance: float = 0.28
	var food_count: int = 2
	var pred_chance: float = 0.30
	var cell_count: int = 1
	var abyss_bonus_dna: bool = false

	match biome:
		BiomeType.ALGAL_SHALLOWS:
			meat_chance = 0.20
			food_count = eco_rng.randi_range(2, 3)
			pred_chance = 0.24
			cell_count = 1 if eco_rng.randf() < 0.78 else 0
		BiomeType.THERMAL_VENTS:
			meat_chance = 0.58
			food_count = eco_rng.randi_range(1, 3)
			pred_chance = 0.54
			cell_count = eco_rng.randi_range(1, 2)
		BiomeType.BIOLUM_ABYSS:
			meat_chance = 0.36
			food_count = eco_rng.randi_range(1, 3)
			pred_chance = 0.36
			cell_count = 1 if eco_rng.randf() < 0.72 else 0
			abyss_bonus_dna = true
		BiomeType.SILT_CURRENTS:
			meat_chance = 0.34
			food_count = eco_rng.randi_range(1, 2)
			pred_chance = 0.30
			cell_count = 1 if eco_rng.randf() < 0.70 else 0

	var foods: Array[Dictionary] = []
	for _i: int in food_count:
		var pos: Vector2 = origin + Vector2(
			eco_rng.randf_range(70.0, chunk_size - 70.0),
			eco_rng.randf_range(70.0, chunk_size - 70.0)
		)
		var tier: int = _pick_relative_tier(eco_rng, player_tier, true)
		var is_meat: bool = eco_rng.randf() < meat_chance
		var base_dna: int = (2 if is_meat else 1) + int((tier - 1) / 2.0)
		if abyss_bonus_dna and eco_rng.randf() < 0.25:
			base_dna += 1
		var base_bio: float = (6.5 + float(tier - 1) * 1.3) if is_meat else (4.5 + float(tier - 1) * 1.0)
		foods.append({
			"pos": pos,
			"is_meat": is_meat,
			"tier": tier,
			"dna": base_dna,
			"biomass": base_bio,
		})

	var cells: Array[Dictionary] = []
	for idx: int in cell_count:
		var pos: Vector2 = origin + Vector2(
			eco_rng.randf_range(100.0, chunk_size - 100.0),
			eco_rng.randf_range(100.0, chunk_size - 100.0)
		)
		var tier: int = _pick_relative_tier(eco_rng, player_tier, false)
		var is_pred: bool = eco_rng.randf() < pred_chance
		var species_seed: int = compute_chunk_seed(cx, cy, 911 + idx * 137 + tier * 53 + (17 if is_pred else 0))
		var genome: Dictionary = ProceduralCellGen.generate_genome(species_seed, tier, is_pred, int(biome))
		cells.append({
			"pos": pos,
			"is_predator": is_pred,
			"tier": tier,
			"species_seed": species_seed,
			"genome": genome,
		})

	return {
		"coord": Vector2i(cx, cy),
		"biome": int(biome),
		"props": props,
		"foods": foods,
		"cells": cells,
	}


func _generate_biome_clusters(rng: RandomNumberGenerator, origin: Vector2, chunk_size: float, biome: BiomeType) -> Array[Dictionary]:
	var props: Array[Dictionary] = []
	var cluster_count: int = rng.randi_range(2, 4)

	for _c: int in cluster_count:
		var cluster_pos: Vector2 = origin + Vector2(
			rng.randf_range(110.0, chunk_size - 110.0),
			rng.randf_range(110.0, chunk_size - 110.0)
		)
		var base_angle: float = rng.randf_range(0.0, TAU)
		var phase: float = rng.randf_range(0.0, TAU)

		match biome:
			BiomeType.ALGAL_SHALLOWS:
				# Banco arrecifal poroso + ramificaciones de coral bioluminiscente
				props.append({
					"pos": cluster_pos,
					"kind": "reef_mound",
					"radius": rng.randf_range(58.0, 92.0),
					"angle": rng.randf_range(-0.35, 0.35),
					"phase": phase,
					"tint": Color(0.95, 1.0, 0.96, 0.68),
				})
				props.append({
					"pos": cluster_pos + Vector2(rng.randf_range(-65.0, 65.0), rng.randf_range(-55.0, -25.0)),
					"kind": "glow_coral" if rng.randf() > 0.35 else "algal_fronds",
					"radius": rng.randf_range(44.0, 68.0),
					"angle": rng.randf_range(-0.4, 0.4),
					"phase": phase + 1.1,
					"tint": Color(0.92, 1.0, 0.98, 0.72),
				})
			BiomeType.THERMAL_VENTS:
				props.append({
					"pos": cluster_pos,
					"kind": "vent_chimney",
					"radius": rng.randf_range(54.0, 88.0),
					"angle": base_angle,
					"phase": phase,
					"tint": Color.WHITE,
				})
				if rng.randf() > 0.3:
					props.append({
						"pos": cluster_pos + Vector2.from_angle(base_angle) * rng.randf_range(65.0, 95.0),
						"kind": "reef_mound",
						"radius": rng.randf_range(44.0, 66.0),
						"angle": rng.randf_range(-0.4, 0.4),
						"phase": phase + 0.8,
						"tint": Color(1.0, 0.72, 0.56, 0.62),
					})
			BiomeType.BIOLUM_ABYSS:
				props.append({
					"pos": cluster_pos,
					"kind": "protoplasm_web",
					"radius": rng.randf_range(62.0, 98.0),
					"angle": base_angle,
					"phase": phase,
					"tint": Color(0.96, 0.90, 1.0, 0.74),
				})
				props.append({
					"pos": cluster_pos + Vector2.from_angle(base_angle + 1.6) * rng.randf_range(55.0, 85.0),
					"kind": "glow_coral",
					"radius": rng.randf_range(42.0, 64.0),
					"angle": rng.randf_range(-0.5, 0.5),
					"phase": phase + 1.5,
					"tint": Color(0.82, 0.96, 1.0, 0.76),
				})
			BiomeType.SILT_CURRENTS:
				props.append({
					"pos": cluster_pos,
					"kind": "biofilm_lobe",
					"radius": rng.randf_range(58.0, 96.0),
					"angle": base_angle,
					"phase": phase,
					"tint": Color(0.94, 0.96, 0.90, 0.62),
				})
				if rng.randf() > 0.35:
					props.append({
						"pos": cluster_pos + Vector2.from_angle(base_angle - 1.2) * rng.randf_range(58.0, 88.0),
						"kind": "algal_fronds",
						"radius": rng.randf_range(42.0, 62.0),
						"angle": base_angle,
						"phase": phase + 0.7,
						"tint": Color(0.92, 0.94, 0.86, 0.56),
					})

	return props


func _pick_relative_tier(rng: RandomNumberGenerator, player_tier: int, is_food: bool) -> int:
	var roll: float = rng.randf()
	var delta: int = 0
	if is_food:
		if roll < 0.12:
			delta = -2 if player_tier >= 3 else 2
		elif roll < 0.30:
			delta = -1
		elif roll < 0.84:
			delta = 0
		else:
			delta = 1
	else:
		if roll < 0.14:
			delta = -2 if player_tier >= 3 else 2
		elif roll < 0.34:
			delta = -1
		elif roll < 0.78:
			delta = 0
		else:
			delta = 1
	return clampi(player_tier + delta, 1, 6)
