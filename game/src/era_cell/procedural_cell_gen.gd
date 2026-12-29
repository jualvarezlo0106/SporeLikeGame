class_name ProceduralCellGen
extends RefCounted

const ARCHETYPES: Array[String] = [
	"proto_sphere",
	"torpedo",
	"teardrop",
	"flask",
	"shield",
	"hourglass",
	"ribbon",
]

const PREDATOR_BASE_COLORS: Array[Color] = [
	Color(0.722, 0.365, 0.22, 1.0), # Terracotta
	Color(0.74, 0.26, 0.26, 1.0),   # Carmesí coral
	Color(0.80, 0.48, 0.18, 1.0),   # Ámbar volcánico
	Color(0.49, 0.26, 0.56, 1.0),   # Púrpura abisal
	Color(0.76, 0.58, 0.18, 1.0),   # Ocre avispa
	Color(0.64, 0.24, 0.40, 1.0),   # Vino magenta
]

const PREDATOR_CORE_COLORS: Array[Color] = [
	Color(1.0, 0.784, 0.216, 1.0),  # Amber Glow
	Color(1.0, 0.54, 0.36, 1.0),    # Brasa coral
	Color(0.56, 0.94, 0.38, 1.0),   # Lima tóxica
	Color(0.38, 0.90, 0.96, 1.0),   # Cian biolum
	Color(0.96, 0.44, 0.68, 1.0),   # Fucsia suave
]

const PEACEFUL_BASE_COLORS: Array[Color] = [
	Color(0.42, 0.557, 0.459, 1.0), # Dusty Sage
	Color(0.28, 0.62, 0.46, 1.0),   # Esmeralda musgo
	Color(0.26, 0.56, 0.62, 1.0),   # Turquesa primordial
	Color(0.32, 0.66, 0.64, 1.0),   # Aguamarina
	Color(0.44, 0.44, 0.68, 1.0),   # Índigo suave
	Color(0.68, 0.64, 0.42, 1.0),   # Pergamino dorado
	Color(0.48, 0.58, 0.30, 1.0),   # Oliva
]

const PEACEFUL_CORE_COLORS: Array[Color] = [
	Color(0.68, 0.88, 0.62, 1.0),   # Clorofila
	Color(0.42, 0.92, 0.94, 1.0),   # Cian luminoso
	Color(0.91, 0.86, 0.70, 1.0),   # Pergamino
	Color(1.0, 0.80, 0.36, 1.0),    # Ámbar suave
	Color(0.80, 0.68, 0.98, 1.0),   # Lavanda
]


func build_genome(species_seed: int, tier: int, is_predator: bool, biome: int = 0) -> Dictionary:
	return ProceduralCellGen.generate_genome(species_seed, tier, is_predator, biome)


static func generate_genome(species_seed: int, tier: int, is_predator: bool, biome: int = 0) -> Dictionary:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = species_seed
	var t: int = clampi(tier, 1, 6)

	var extra_mutations: int = _roll_mutation_count(rng, t)
	var archetype: String = _pick_archetype(rng, is_predator, t)
	var proportions: Dictionary = _build_proportions(rng, archetype, t)
	var appearance: Dictionary = _build_appearance(rng, is_predator, t, biome, archetype)
	var placed_parts: Array[Dictionary] = _build_placed_parts(rng, is_predator, t, extra_mutations)
	var stat_bonuses: Dictionary = _compute_stat_bonuses(placed_parts, proportions)
	var size_jitter: float = rng.randf_range(0.90, 1.12)

	return {
		"species_seed": species_seed,
		"tier": t,
		"is_predator": is_predator,
		"biome": biome,
		"archetype": archetype,
		"size_jitter": size_jitter,
		"mutation_count": extra_mutations,
		"total_parts": placed_parts.size(),
		"stat_bonuses": stat_bonuses,
		"design": {
			"body_proportions": proportions,
			"appearance": appearance,
			"placed_parts": placed_parts,
			"diet": 1 if is_predator else 0,
		},
	}


static func _roll_mutation_count(rng: RandomNumberGenerator, tier: int) -> int:
	match tier:
		1:
			return 1 if rng.randf() < 0.45 else 0
		2:
			return rng.randi_range(1, 2)
		3:
			return rng.randi_range(2, 4)
		4:
			return rng.randi_range(4, 5)
		5:
			return rng.randi_range(5, 7)
		_:
			return rng.randi_range(6, 8)


static func _pick_archetype(rng: RandomNumberGenerator, is_predator: bool, tier: int) -> String:
	var weights: Array[float] = []
	if is_predator:
		if tier <= 1:
			weights = [2.4, 2.2, 1.5, 0.7, 0.8, 0.8, 1.0]
		else:
			weights = [0.7, 3.0, 2.0, 0.9, 1.2, 1.6, 1.8]
	else:
		if tier <= 1:
			weights = [2.8, 0.9, 1.4, 1.6, 1.1, 0.8, 0.8]
		else:
			weights = [1.0, 1.1, 1.8, 2.3, 2.2, 1.4, 1.3]
	var idx: int = rng.rand_weighted(PackedFloat32Array(weights))
	return ARCHETYPES[clampi(idx, 0, ARCHETYPES.size() - 1)]


static func _build_proportions(rng: RandomNumberGenerator, archetype: String, tier: int) -> Dictionary:
	var len_s: float = 1.0
	var front_w: float = 1.0
	var mid_w: float = 1.0
	var rear_w: float = 1.0

	match archetype:
		"proto_sphere":
			len_s = rng.randf_range(0.74, 0.92)
			front_w = rng.randf_range(0.90, 1.12)
			mid_w = rng.randf_range(0.95, 1.16)
			rear_w = rng.randf_range(0.88, 1.10)
		"torpedo":
			len_s = rng.randf_range(1.24, 1.52)
			front_w = rng.randf_range(0.60, 0.82)
			mid_w = rng.randf_range(0.72, 0.92)
			rear_w = rng.randf_range(0.55, 0.76)
		"teardrop":
			len_s = rng.randf_range(1.08, 1.38)
			front_w = rng.randf_range(1.12, 1.40)
			mid_w = rng.randf_range(0.88, 1.08)
			rear_w = rng.randf_range(0.52, 0.72)
		"flask":
			len_s = rng.randf_range(1.05, 1.34)
			front_w = rng.randf_range(0.58, 0.78)
			mid_w = rng.randf_range(0.92, 1.15)
			rear_w = rng.randf_range(1.14, 1.42)
		"shield":
			len_s = rng.randf_range(0.74, 0.98)
			front_w = rng.randf_range(1.10, 1.36)
			mid_w = rng.randf_range(1.24, 1.48)
			rear_w = rng.randf_range(1.06, 1.34)
		"hourglass":
			len_s = rng.randf_range(1.12, 1.44)
			front_w = rng.randf_range(1.12, 1.42)
			mid_w = rng.randf_range(0.60, 0.74)
			rear_w = rng.randf_range(1.10, 1.40)
		"ribbon":
			len_s = rng.randf_range(1.34, 1.55)
			front_w = rng.randf_range(0.58, 0.74)
			mid_w = rng.randf_range(0.62, 0.78)
			rear_w = rng.randf_range(0.54, 0.72)

	# En estrato 1 suavizar un 40% hacia silueta embrionaria; en estratos 3+ aplicar 100%
	var blend: float = 0.60 if tier == 1 else (0.82 if tier == 2 else 1.0)
	return {
		"length_scale": clampf(lerpf(1.0, len_s, blend), 0.65, 1.55),
		"front_width": clampf(lerpf(1.0, front_w, blend), 0.55, 1.45),
		"mid_width": clampf(lerpf(1.0, mid_w, blend), 0.60, 1.50),
		"rear_width": clampf(lerpf(1.0, rear_w, blend), 0.50, 1.45),
	}


static func _build_appearance(rng: RandomNumberGenerator, is_predator: bool, tier: int, biome: int, archetype: String) -> Dictionary:
	var base_palette: Array[Color] = PREDATOR_BASE_COLORS if is_predator else PEACEFUL_BASE_COLORS
	var core_palette: Array[Color] = PREDATOR_CORE_COLORS if is_predator else PEACEFUL_CORE_COLORS

	var base_c: Color = base_palette[rng.randi_range(0, base_palette.size() - 1)]
	var core_c: Color = core_palette[rng.randi_range(0, core_palette.size() - 1)]

	# Modulación sutil de bioma para cohesión ecológica
	match biome:
		1: # THERMAL_VENTS
			base_c = base_c.lerp(Color(0.76, 0.38, 0.22, 1.0), 0.16)
		2: # BIOLUM_ABYSS
			base_c = base_c.lerp(Color(0.38, 0.28, 0.64, 1.0), 0.20)
			core_c = core_c.lerp(Color(0.38, 0.94, 0.92, 1.0), 0.28)
		3: # SILT_CURRENTS
			base_c = base_c.lerp(Color(0.46, 0.56, 0.50, 1.0), 0.14)

	var h_body: float = fposmod(base_c.h + rng.randf_range(-0.045, 0.045), 1.0)
	var s_body: float = clampf(base_c.s + rng.randf_range(-0.08, 0.12), 0.42 if not is_predator else 0.48, 0.82)
	var v_body: float = clampf(base_c.v + rng.randf_range(-0.08, 0.10), 0.52 if not is_predator else 0.55, 0.86)
	var body_color: Color = Color.from_hsv(h_body, s_body, v_body, 1.0)

	var h_core: float = fposmod(core_c.h + rng.randf_range(-0.04, 0.04), 1.0)
	var s_core: float = clampf(core_c.s + rng.randf_range(-0.06, 0.08), 0.32, 0.88)
	var v_core: float = clampf(core_c.v + rng.randf_range(-0.06, 0.08), 0.72, 0.98)
	var core_color: Color = Color.from_hsv(h_core, s_core, v_core, 1.0)

	var pattern_id: int = 0
	if tier <= 1:
		var pat_w1: Array[float] = [5.5, 3.5, 0.0, 1.0, 0.0]
		pattern_id = rng.rand_weighted(PackedFloat32Array(pat_w1))
	elif tier == 2:
		var pat_w2: Array[float] = [2.8, 3.2, 2.0, 2.0, 0.0]
		pattern_id = rng.rand_weighted(PackedFloat32Array(pat_w2))
	else:
		var w_ret: float = 2.6 if biome == 2 else (1.8 if tier >= 4 else 1.2)
		var pat_w3: Array[float] = [1.4, 2.2, 2.1, 1.9, w_ret]
		pattern_id = rng.rand_weighted(PackedFloat32Array(pat_w3))

	var cilia_chance: float = 0.72 if (archetype == "proto_sphere" or archetype == "flask" or not is_predator) else 0.40
	var show_cilia: bool = rng.randf() < cilia_chance

	return {
		"body_color": body_color,
		"core_color": core_color,
		"pattern_id": clampi(pattern_id, 0, 4),
		"show_cilia": show_cilia,
		"custom_colors": true,
	}


static func _build_placed_parts(rng: RandomNumberGenerator, is_predator: bool, tier: int, extra_mutations: int) -> Array[Dictionary]:
	var parts: Array[Dictionary] = []
	var uid_counter: int = 1

	# Pieza 0: Boca base obligatoria
	var mouth_id: StringName = &"mouth_jaw" if is_predator else &"mouth_filter"
	var mouth_angle: float = 0.0
	var mouth_mirror: bool = false
	if tier >= 3:
		if rng.randf() < (0.25 if is_predator else 0.22):
			mouth_id = &"mouth_proboscis"
		elif is_predator and rng.randf() < 0.22:
			mouth_angle = rng.randf_range(0.28, 0.44)
			mouth_mirror = true
		elif (not is_predator) and rng.randf() < 0.18:
			mouth_angle = 0.32
			mouth_mirror = true

	var mouth_scale: float = rng.randf_range(0.88, 1.12) if tier <= 2 else rng.randf_range(0.92, 1.24)
	parts.append({
		"uid": uid_counter,
		"part_id": mouth_id,
		"angle": mouth_angle,
		"rot_offset": rng.randf_range(-0.10, 0.10),
		"part_scale": mouth_scale,
		"mirror": mouth_mirror,
		"paid_cost": 0,
	})
	uid_counter += 1

	var placed_propulsion: bool = false
	for i: int in extra_mutations:
		var part_id: StringName = &""
		# En Tiers 2+, asegurar al menos 1 propulsor en la mayoría de los NPCs
		if i == 0 and tier >= 2 and not placed_propulsion and rng.randf() < 0.75:
			if tier >= 3:
				var p_roll: float = rng.randf()
				if p_roll < 0.28:
					part_id = &"jet_nozzle"
				elif p_roll < 0.50:
					part_id = &"tail_fin"
				else:
					part_id = &"flagellum"
			else:
				part_id = &"flagellum"
		else:
			part_id = _pick_mutation_part(rng, is_predator, tier)

		if part_id == &"flagellum" or part_id == &"jet_nozzle" or part_id == &"tail_fin" or part_id == &"cilia_band":
			placed_propulsion = true

		var placement: Dictionary = _pick_anatomical_placement(rng, part_id, is_predator, tier, parts, mouth_mirror)
		var p_scale: float = rng.randf_range(0.82, 1.12) if tier <= 2 else rng.randf_range(0.88, 1.30)
		parts.append({
			"uid": uid_counter,
			"part_id": part_id,
			"angle": float(placement["angle"]),
			"rot_offset": rng.randf_range(-0.28, 0.28),
			"part_scale": p_scale,
			"mirror": bool(placement["mirror"]),
			"paid_cost": 0,
		})
		uid_counter += 1

	return parts


static func _pick_mutation_part(rng: RandomNumberGenerator, is_predator: bool, tier: int) -> StringName:
	var pool: Array[StringName] = []
	var weights: Array[float] = []
	if is_predator:
		pool = [&"flagellum", &"eyespot", &"spike", &"cilia_band"]
		weights = [2.6, 2.0, 2.8, 1.2]
		if tier >= 2:
			pool.append(&"chemoreceptor")
			weights.append(1.4)
			pool.append(&"stinger")
			weights.append(1.8)
			pool.append(&"armor_plate")
			weights.append(1.0)
			pool.append(&"compound_eye")
			weights.append(1.0)
		if tier >= 3:
			pool.append(&"jet_nozzle")
			weights.append(1.9)
			pool.append(&"toxin_gland")
			weights.append(1.6)
			pool.append(&"tail_fin")
			weights.append(1.5)
			pool.append(&"electro_organ")
			weights.append(1.4)
	else:
		pool = [&"flagellum", &"eyespot", &"cilia_band"]
		weights = [3.0, 2.3, 2.0]
		if tier >= 2:
			pool.append(&"chemoreceptor")
			weights.append(2.0)
			pool.append(&"spike")
			weights.append(1.3)
			pool.append(&"armor_plate")
			weights.append(1.6)
			pool.append(&"compound_eye")
			weights.append(1.2)
		if tier >= 3:
			pool.append(&"jet_nozzle")
			weights.append(1.4)
			pool.append(&"toxin_gland")
			weights.append(1.1)
			pool.append(&"tail_fin")
			weights.append(1.5)
			pool.append(&"electro_organ")
			weights.append(0.9)

	var idx: int = rng.rand_weighted(PackedFloat32Array(weights))
	return pool[clampi(idx, 0, pool.size() - 1)]


static func _pick_anatomical_placement(
	rng: RandomNumberGenerator,
	part_id: StringName,
	is_predator: bool,
	tier: int,
	existing_parts: Array[Dictionary],
	mouth_is_lateral_pair: bool
) -> Dictionary:
	var is_prop: bool = (part_id == &"flagellum" or part_id == &"jet_nozzle" or part_id == &"tail_fin")
	var is_cilia: bool = (part_id == &"cilia_band")
	var is_sensor: bool = (part_id == &"eyespot" or part_id == &"chemoreceptor" or part_id == &"compound_eye")

	var best_ang: float = PI if is_prop else (0.55 if is_sensor else 1.35)
	var best_mirror: bool = is_cilia
	var best_score: float = -1.0

	for _attempt: int in 10:
		var cand_ang: float = 0.0
		var cand_mirror: bool = false
		if is_prop:
			if _min_angle_clearance(PI, existing_parts) > 0.30 and rng.randf() < 0.58:
				cand_ang = PI
				cand_mirror = false
			else:
				cand_ang = rng.randf_range(1.95, 2.90)
				cand_mirror = (tier >= 2) or (rng.randf() < 0.45)
		elif is_cilia:
			cand_ang = rng.randf_range(0.80, 2.40)
			cand_mirror = true
		elif is_sensor:
			if mouth_is_lateral_pair and _min_angle_clearance(0.0, existing_parts) > 0.25 and rng.randf() < 0.32:
				cand_ang = 0.0
				cand_mirror = false
			else:
				cand_ang = rng.randf_range(0.26, 1.35)
				cand_mirror = true
		else:
			if is_predator:
				cand_ang = rng.randf_range(0.45, 2.45)
				cand_mirror = true
			else:
				if _min_angle_clearance(PI, existing_parts) > 0.30 and rng.randf() < 0.20:
					cand_ang = PI
					cand_mirror = false
				else:
					cand_ang = rng.randf_range(0.90, 2.75)
					cand_mirror = true

		var clear_a: float = _min_angle_clearance(cand_ang, existing_parts)
		var clear_m: float = _min_angle_clearance(-cand_ang, existing_parts) if cand_mirror else clear_a
		var score: float = minf(clear_a, clear_m)
		if score > best_score:
			best_score = score
			best_ang = cand_ang
			best_mirror = cand_mirror
			if best_score >= 0.34:
				break

	return {"angle": best_ang, "mirror": best_mirror}


static func _min_angle_clearance(angle: float, existing_parts: Array[Dictionary]) -> float:
	if existing_parts.is_empty():
		return PI
	var min_d: float = PI
	for entry: Dictionary in existing_parts:
		var other_a: float = float(entry["angle"])
		var d: float = absf(wrapf(angle - other_a, -PI, PI))
		if d < min_d:
			min_d = d
		if bool(entry["mirror"]) and absf(sin(other_a)) >= 0.14:
			var d_m: float = absf(wrapf(angle + other_a, -PI, PI))
			if d_m < min_d:
				min_d = d_m
	return min_d


static func _compute_stat_bonuses(placed_parts: Array[Dictionary], proportions: Dictionary) -> Dictionary:
	var speed_add: float = (float(proportions["length_scale"]) - 1.0) * 18.0
	var health_add: float = (float(proportions["mid_width"]) - 1.0) * 14.0
	var attack_add: float = 0.0
	var vision_add: float = 0.0
	var has_spikes: bool = false

	for entry: Dictionary in placed_parts:
		var pid: StringName = entry["part_id"] as StringName
		match pid:
			&"flagellum":
				speed_add += 14.0
			&"jet_nozzle":
				speed_add += 20.0
			&"spike":
				health_add += 9.0
				attack_add += 4.5
				has_spikes = true
			&"toxin_gland":
				health_add += 12.0
				attack_add += 2.5
			&"eyespot":
				vision_add += 26.0
			&"chemoreceptor":
				vision_add += 20.0
			&"mouth_jaw":
				attack_add += 4.0
			&"mouth_proboscis":
				attack_add += 2.0
				health_add += 4.0
			&"cilia_band":
				speed_add += 10.0
			&"tail_fin":
				speed_add += 16.0
			&"armor_plate":
				health_add += 16.0
			&"stinger":
				attack_add += 7.0
				health_add += 2.0
				has_spikes = true
			&"compound_eye":
				vision_add += 32.0
			&"electro_organ":
				health_add += 6.0
				attack_add += 5.0
				has_spikes = true

	return {
		"speed_add": speed_add,
		"health_add": health_add,
		"attack_add": attack_add,
		"vision_add": vision_add,
		"has_spikes": has_spikes,
	}
