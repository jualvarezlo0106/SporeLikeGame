extends Node

enum Era {
	CELL,
	CREATURE,
	INTELLIGENCE,
}

enum DietType {
	HERBIVORE,
	CARNIVORE,
	OMNIVORE,
}

enum ConsequenceTrait {
	GREEN_SOCIAL,
	BLUE_ADAPTABLE,
	RED_PREDATOR,
}

const MAX_EQUIPPED_PARTS: int = 6
const MAX_SCALE_TIER: int = 5
const TIER_SCALE_STEP: float = 1.38
const SATURATION_STEPS: int = 4
const STARTING_DNA: int = 20
const BASE_SPEED: float = 195.0
const BASE_TURN_SPEED: float = 8.0
const BASE_HEALTH: float = 60.0
const BASE_ATTACK: float = 8.0
const BASE_VISION_BONUS: float = 0.0

signal dna_changed(new_amount: int)
signal biomass_changed(current: float, target: float, stage: int)
signal diet_changed(new_diet: int)
signal parts_changed(parts: Array[StringName])
signal cell_design_changed(design: Dictionary)
signal scale_tier_changed(new_tier: int, new_scale: float)
signal growth_step_changed(tier: int, step: int)
signal mutation_transition_requested(from_scale: float, to_scale: float, new_tier: int)
signal evolution_ready()
signal stats_recalculated(stats: Dictionary)

var world_seed: int = 133701
var current_era: Era = Era.CELL
var starting_diet: DietType = DietType.OMNIVORE
var current_diet: DietType = DietType.OMNIVORE
var dna_points: int = STARTING_DNA
var biomass: float = 0.0
var biomass_to_evolve: float = 100.0
var growth_stage: int = 1
var scale_tier: int = 1
var continuous_tier: float = 1.0
var organism_scale: float = 1.0
var mutation_count: int = 0
var equipped_parts: Array[StringName] = []
var body_proportions: Dictionary = {
	"length_scale": 1.0,
	"front_width": 1.0,
	"mid_width": 1.0,
	"rear_width": 1.0,
}
var appearance: Dictionary = {
	"body_color": Color(0.29, 0.58, 0.62, 1.0),
	"core_color": Color(1.0, 0.784, 0.216, 1.0),
	"pattern_id": 0,
	"show_cilia": true,
	"custom_colors": false,
}
var placed_parts: Array[Dictionary] = []
var plants_eaten: int = 0
var meat_eaten: int = 0
var cells_defeated: int = 0
var evolution_unlocked: bool = false

var _equipped_paid_costs: Array[int] = []
var _next_part_uid: int = 1
var _last_growth_key: int = -1
var _editor_start_scale: float = 1.0
var _editor_start_tier: int = 1
var _editor_bought_in_session: bool = false
var _editor_design_modified: bool = false
var _cached_stats: Dictionary = {}


func _ready() -> void:
	start_new_run(DietType.OMNIVORE)


func start_new_run(diet: DietType) -> void:
	current_era = Era.CELL
	starting_diet = diet
	current_diet = diet
	dna_points = STARTING_DNA
	biomass = 0.0
	biomass_to_evolve = 100.0
	growth_stage = 1
	scale_tier = 1
	organism_scale = 1.0
	mutation_count = 0
	plants_eaten = 0
	meat_eaten = 0
	cells_defeated = 0
	evolution_unlocked = false
	_editor_bought_in_session = false
	_editor_design_modified = false
	_next_part_uid = 1
	_last_growth_key = -1
	body_proportions = {
		"length_scale": 1.0,
		"front_width": 1.0,
		"mid_width": 1.0,
		"rear_width": 1.0,
	}
	appearance = {
		"body_color": Color(0.29, 0.58, 0.62, 1.0),
		"core_color": Color(1.0, 0.784, 0.216, 1.0),
		"pattern_id": 0,
		"show_cilia": true,
		"custom_colors": false,
	}
	_apply_default_diet_colors(diet)
	placed_parts.clear()
	equipped_parts.clear()
	_equipped_paid_costs.clear()

	match diet:
		DietType.HERBIVORE:
			_append_placed_part_internal(&"mouth_filter", 0.0, false, 0.0, 1.0, 10)
		DietType.CARNIVORE:
			_append_placed_part_internal(&"mouth_jaw", 0.0, false, 0.0, 1.0, 15)
		DietType.OMNIVORE:
			_append_placed_part_internal(&"mouth_proboscis", 0.0, false, 0.0, 1.0, 25)
	_append_placed_part_internal(&"flagellum", PI, false, 0.0, 1.0, 10)
	_sync_equipped_from_placed()

	_recalculate()
	dna_changed.emit(dna_points)
	biomass_changed.emit(biomass, biomass_to_evolve, growth_stage)
	diet_changed.emit(int(current_diet))
	parts_changed.emit(equipped_parts.duplicate())
	cell_design_changed.emit(get_cell_design())
	scale_tier_changed.emit(scale_tier, organism_scale)


func get_scale_for_tier(tier: int) -> float:
	return pow(TIER_SCALE_STEP, float(maxi(1, tier) - 1))


func get_max_equipped_parts() -> int:
	return 5 + scale_tier


func get_part_effective_cost(part_id: StringName) -> int:
	var part: CellPartData = PartCatalog.get_part(part_id)
	if part == null:
		return 0
	var mult: float = 1.0 + 0.28 * float(maxi(0, scale_tier - 1))
	return int(roundf(float(part.dna_cost) * mult))


func get_last_paid_cost(part_id: StringName) -> int:
	var idx: int = equipped_parts.rfind(part_id)
	if idx == -1 or idx >= _equipped_paid_costs.size():
		var part: CellPartData = PartCatalog.get_part(part_id)
		return part.dna_cost if part != null else 0
	return _equipped_paid_costs[idx]


func begin_editor_session() -> void:
	_editor_start_scale = organism_scale
	_editor_start_tier = scale_tier
	_editor_bought_in_session = false
	_editor_design_modified = false


func did_mutate_in_editor_session() -> bool:
	return _editor_bought_in_session


func did_modify_design_in_session() -> bool:
	return _editor_design_modified


func finish_editor_session() -> bool:
	if not _editor_bought_in_session:
		return false
	_editor_bought_in_session = false
	var target_scale: float = maxf(organism_scale, _editor_start_scale * 1.12)
	organism_scale = target_scale
	_cached_stats["scale"] = organism_scale
	mutation_transition_requested.emit(_editor_start_scale, target_scale, scale_tier)
	return true


func get_growth_step() -> int:
	var frac: float = clampf(continuous_tier - float(scale_tier), 0.0, 0.999)
	return clampi(int(floor(frac * float(SATURATION_STEPS))), 0, SATURATION_STEPS - 1)


func is_tier_edible(entity_tier: int) -> bool:
	var d: int = entity_tier - scale_tier
	return d == 0 or d == -1


func get_entity_saturation(entity_tier: int) -> float:
	var d: int = entity_tier - scale_tier
	if d <= -2:
		return 0.0 # demasiado pequeño: pierde toda la saturación de golpe
	if d <= 0:
		return 1.0 # comestible: saturación completa
	var step: int = get_growth_step()
	if d == 1:
		return 0.35 + 0.15 * float(step) # 0.35 / 0.50 / 0.65 / 0.80
	if d == 2:
		return 0.12 + 0.05 * float(step) # 0.12 .. 0.27
	return 0.06


func evaluate_food_yield(food_tier: int, base_bio: float, base_dna: int) -> Dictionary:
	var delta: int = food_tier - scale_tier
	if delta <= -2:
		return {
			"can_eat": false,
			"too_small": true,
			"too_large": false,
			"is_micro": true,
			"dna": 0,
			"biomass": 0.0,
		}
	if delta == -1:
		return {
			"can_eat": true,
			"too_small": false,
			"too_large": false,
			"is_micro": true,
			"dna": int(floor(float(base_dna) * 0.35)),
			"biomass": base_bio * 0.25,
		}
	if delta == 0:
		return {
			"can_eat": true,
			"too_small": false,
			"too_large": false,
			"is_micro": false,
			"dna": base_dna,
			"biomass": base_bio,
		}
	return {
		"can_eat": false,
		"too_small": false,
		"too_large": true,
		"is_micro": false,
		"dna": 0,
		"biomass": 0.0,
	}


func add_dna(amount: int) -> void:
	if amount == 0:
		return
	dna_points = maxi(0, dna_points + amount)
	dna_changed.emit(dna_points)


func can_afford(cost: int) -> bool:
	return dna_points >= cost


func get_cell_design() -> Dictionary:
	var parts_copy: Array[Dictionary] = []
	for entry: Dictionary in placed_parts:
		parts_copy.append(entry.duplicate())
	return {
		"body_proportions": body_proportions.duplicate(),
		"appearance": appearance.duplicate(),
		"placed_parts": parts_copy,
		"diet": int(current_diet),
	}


func get_default_placement_for_part(part_id: StringName) -> Dictionary:
	var part: CellPartData = PartCatalog.get_part(part_id)
	if part == null:
		return {"angle": 0.0, "mirror": false}
	var cat_count: int = 0
	for entry: Dictionary in placed_parts:
		var other: CellPartData = PartCatalog.get_part(entry["part_id"] as StringName)
		if other != null and other.category == part.category:
			cat_count += 1
	match part.category:
		CellPartData.PartCategory.MOUTH:
			if cat_count == 0:
				return {"angle": 0.0, "mirror": false}
			return {"angle": clampf(0.36 * float(cat_count), 0.25, 1.05), "mirror": true}
		CellPartData.PartCategory.PROPULSION:
			if cat_count == 0:
				return {"angle": PI, "mirror": false}
			return {"angle": clampf(PI - 0.34 * float(cat_count), 1.85, 2.88), "mirror": true}
		CellPartData.PartCategory.DEFENSE:
			return {"angle": clampf(0.85 + 0.45 * float(cat_count), 0.55, 2.45), "mirror": true}
		CellPartData.PartCategory.SENSOR:
			return {"angle": clampf(0.42 + 0.30 * float(cat_count), 0.28, 1.45), "mirror": true}
	return {"angle": 1.1, "mirror": true}


func buy_and_place_part(part_id: StringName, angle: float, mirror: bool, rot_offset: float = 0.0, part_scale: float = 1.0) -> int:
	if placed_parts.size() >= get_max_equipped_parts():
		return -1
	var part: CellPartData = PartCatalog.get_part(part_id)
	if part == null:
		return -1
	var effective_cost: int = get_part_effective_cost(part_id)
	if not can_afford(effective_cost):
		return -1

	var norm: Dictionary = _normalize_part_placement(angle, mirror)
	var uid: int = _append_placed_part_internal(
		part_id,
		float(norm["angle"]),
		bool(norm["mirror"]),
		clampf(rot_offset, -1.15, 1.15),
		clampf(part_scale, 0.65, 1.45),
		effective_cost
	)
	_sync_equipped_from_placed()
	dna_points -= effective_cost
	mutation_count += 1
	_editor_bought_in_session = true
	_editor_design_modified = true
	_recalculate()
	dna_changed.emit(dna_points)
	diet_changed.emit(int(current_diet))
	parts_changed.emit(equipped_parts.duplicate())
	cell_design_changed.emit(get_cell_design())
	return uid


func buy_and_equip_part(part_id: StringName) -> bool:
	var def_pos: Dictionary = get_default_placement_for_part(part_id)
	var uid: int = buy_and_place_part(part_id, float(def_pos["angle"]), bool(def_pos["mirror"]))
	return uid != -1


func get_placed_part(uid: int) -> Dictionary:
	for entry: Dictionary in placed_parts:
		if int(entry["uid"]) == uid:
			return entry.duplicate()
	return {}


func move_placed_part(uid: int, angle: float, mirror: bool) -> bool:
	for i: int in placed_parts.size():
		if int(placed_parts[i]["uid"]) == uid:
			var norm: Dictionary = _normalize_part_placement(angle, mirror)
			placed_parts[i]["angle"] = float(norm["angle"])
			placed_parts[i]["mirror"] = bool(norm["mirror"])
			_editor_design_modified = true
			cell_design_changed.emit(get_cell_design())
			return true
	return false


func transform_placed_part(uid: int, rot_offset: float, part_scale: float) -> bool:
	for i: int in placed_parts.size():
		if int(placed_parts[i]["uid"]) == uid:
			placed_parts[i]["rot_offset"] = clampf(rot_offset, -1.15, 1.15)
			placed_parts[i]["part_scale"] = clampf(part_scale, 0.65, 1.45)
			_editor_design_modified = true
			cell_design_changed.emit(get_cell_design())
			return true
	return false


func set_placed_part_mirror(uid: int, mirror: bool) -> bool:
	for i: int in placed_parts.size():
		if int(placed_parts[i]["uid"]) == uid:
			var ang: float = float(placed_parts[i]["angle"])
			if mirror and absf(sin(ang)) < 0.14:
				ang = 0.32 if cos(ang) >= 0.0 else (PI - 0.32)
			var norm: Dictionary = _normalize_part_placement(ang, mirror)
			placed_parts[i]["angle"] = float(norm["angle"])
			placed_parts[i]["mirror"] = bool(norm["mirror"])
			_editor_design_modified = true
			cell_design_changed.emit(get_cell_design())
			return true
	return false


func count_equipped_mouths() -> int:
	var count: int = 0
	for id: StringName in equipped_parts:
		var part: CellPartData = PartCatalog.get_part(id)
		if part != null and part.category == CellPartData.PartCategory.MOUTH:
			count += 1
	return count


func count_part(part_id: StringName) -> int:
	var count: int = 0
	for id: StringName in equipped_parts:
		if id == part_id:
			count += 1
	return count


func remove_placed_part_by_uid(uid: int) -> bool:
	var idx: int = -1
	for i: int in placed_parts.size():
		if int(placed_parts[i]["uid"]) == uid:
			idx = i
			break
	if idx == -1:
		return false
	var part_id: StringName = placed_parts[idx]["part_id"] as StringName
	var part: CellPartData = PartCatalog.get_part(part_id)
	if part == null:
		return false
	if part.category == CellPartData.PartCategory.MOUTH and count_equipped_mouths() <= 1:
		return false
	var refund_amount: int = int(placed_parts[idx]["paid_cost"])
	placed_parts.remove_at(idx)
	_sync_equipped_from_placed()
	dna_points += refund_amount # Reembolso exacto 100% estilo Spore
	_editor_design_modified = true
	_recalculate()
	dna_changed.emit(dna_points)
	diet_changed.emit(int(current_diet))
	parts_changed.emit(equipped_parts.duplicate())
	cell_design_changed.emit(get_cell_design())
	return true


func remove_and_refund_part(part_id: StringName) -> bool:
	var target_uid: int = -1
	for i: int in range(placed_parts.size() - 1, -1, -1):
		if (placed_parts[i]["part_id"] as StringName) == part_id:
			target_uid = int(placed_parts[i]["uid"])
			break
	if target_uid == -1:
		return false
	return remove_placed_part_by_uid(target_uid)


func set_body_proportions(length_s: float, front_w: float, mid_w: float, rear_w: float) -> void:
	body_proportions["length_scale"] = clampf(length_s, 0.65, 1.55)
	body_proportions["front_width"] = clampf(front_w, 0.55, 1.45)
	body_proportions["mid_width"] = clampf(mid_w, 0.60, 1.50)
	body_proportions["rear_width"] = clampf(rear_w, 0.50, 1.45)
	_editor_design_modified = true
	_cached_stats["length_scale"] = float(body_proportions["length_scale"])
	_cached_stats["mid_width"] = float(body_proportions["mid_width"])
	cell_design_changed.emit(get_cell_design())


func reset_body_proportions() -> void:
	set_body_proportions(1.0, 1.0, 1.0, 1.0)


func set_cell_appearance(patch: Dictionary) -> void:
	if patch.has("reset_colors") and bool(patch["reset_colors"]):
		appearance["custom_colors"] = false
		_apply_default_diet_colors(current_diet)
	if patch.has("body_color"):
		appearance["body_color"] = patch["body_color"]
		appearance["custom_colors"] = true
	if patch.has("core_color"):
		appearance["core_color"] = patch["core_color"]
		appearance["custom_colors"] = true
	if patch.has("pattern_id"):
		appearance["pattern_id"] = clampi(int(patch["pattern_id"]), 0, 4)
	if patch.has("show_cilia"):
		appearance["show_cilia"] = bool(patch["show_cilia"])
	_editor_design_modified = true
	cell_design_changed.emit(get_cell_design())


func register_food_eaten(is_meat: bool, biomass_gain: float, dna_gain: int) -> void:
	if is_meat:
		meat_eaten += 1
	else:
		plants_eaten += 1
	add_dna(dna_gain)
	add_biomass(biomass_gain)


func add_biomass(amount: float) -> void:
	biomass = clampf(biomass + amount, 0.0, biomass_to_evolve)
	var ratio: float = biomass / maxf(1.0, biomass_to_evolve)
	var new_stage: int = 1
	if ratio >= 0.7:
		new_stage = 3
	elif ratio >= 0.35:
		new_stage = 2
	growth_stage = new_stage
	_recalculate()
	biomass_changed.emit(biomass, biomass_to_evolve, growth_stage)
	if biomass >= biomass_to_evolve and not evolution_unlocked:
		evolution_unlocked = true
		evolution_ready.emit()


func apply_death_penalty() -> void:
	var loss: float = minf(biomass, 10.0)
	if loss > 0.0:
		biomass = maxf(0.0, biomass - loss)
		var ratio: float = biomass / maxf(1.0, biomass_to_evolve)
		growth_stage = 3 if ratio >= 0.7 else (2 if ratio >= 0.35 else 1)
		_recalculate()
		biomass_changed.emit(biomass, biomass_to_evolve, growth_stage)


func register_cell_defeated(dna_reward: int, biomass_reward: float) -> void:
	cells_defeated += 1
	add_dna(dna_reward)
	add_biomass(biomass_reward)


func can_eat_plant() -> bool:
	return current_diet == DietType.HERBIVORE or current_diet == DietType.OMNIVORE


func can_eat_meat() -> bool:
	return current_diet == DietType.CARNIVORE or current_diet == DietType.OMNIVORE


func get_computed_stats() -> Dictionary:
	if _cached_stats.is_empty():
		_recalculate()
	return _cached_stats.duplicate()


func get_diet_label(diet: DietType = current_diet) -> String:
	match diet:
		DietType.HERBIVORE:
			return "Herbívoro"
		DietType.CARNIVORE:
			return "Carnívoro"
		DietType.OMNIVORE:
			return "Omnívoro"
	return "Desconocido"


func get_diet_color(diet: DietType = current_diet) -> Color:
	match diet:
		DietType.HERBIVORE:
			return Color(0.42, 0.557, 0.459, 1.0) # Dusty Sage #6B8E75
		DietType.CARNIVORE:
			return Color(0.722, 0.365, 0.22, 1.0) # Terracotta #B85D38
		DietType.OMNIVORE:
			return Color(1.0, 0.784, 0.216, 1.0) # Amber Glow #FFC837
	return Color(0.29, 0.439, 0.478, 1.0)


func get_consequence_trait() -> ConsequenceTrait:
	if current_diet == DietType.HERBIVORE and cells_defeated <= 1:
		return ConsequenceTrait.GREEN_SOCIAL
	if current_diet == DietType.CARNIVORE or (meat_eaten > plants_eaten and cells_defeated >= 2):
		return ConsequenceTrait.RED_PREDATOR
	return ConsequenceTrait.BLUE_ADAPTABLE


func get_consequence_trait_label() -> String:
	match get_consequence_trait():
		ConsequenceTrait.GREEN_SOCIAL:
			return "Verde — Armonioso / Social"
		ConsequenceTrait.RED_PREDATOR:
			return "Rojo — Depredador / Agresivo"
		ConsequenceTrait.BLUE_ADAPTABLE:
			return "Azul — Adaptable / Oportunista"
	return "Azul — Adaptable / Oportunista"


func _recalculate() -> void:
	var has_herb: bool = false
	var has_carn: bool = false
	var has_omni: bool = false
	var speed: float = BASE_SPEED
	var turn: float = BASE_TURN_SPEED
	var max_hp: float = BASE_HEALTH
	var attack: float = BASE_ATTACK
	var vision: float = BASE_VISION_BONUS
	var dash_power: float = 0.0
	var dash_cd_red: float = 0.0
	var toxin_lvl: int = 0
	var chemo_lvl: int = 0

	for id: StringName in equipped_parts:
		var part: CellPartData = PartCatalog.get_part(id)
		if part == null:
			continue
		speed += part.speed_bonus
		turn += part.turn_bonus
		max_hp += part.health_bonus
		attack += part.attack_bonus
		vision += part.vision_bonus
		dash_power += part.dash_power_bonus
		dash_cd_red += part.dash_cooldown_reduction
		if part.grants_toxin:
			toxin_lvl += 1
		if part.grants_chemoreceptor:
			chemo_lvl += 1
		match part.diet_grant:
			CellPartData.DietGrant.HERBIVORE:
				has_herb = true
			CellPartData.DietGrant.CARNIVORE:
				has_carn = true
			CellPartData.DietGrant.OMNIVORE:
				has_omni = true

	if has_omni or (has_herb and has_carn):
		current_diet = DietType.OMNIVORE
	elif has_carn:
		current_diet = DietType.CARNIVORE
	elif has_herb:
		current_diet = DietType.HERBIVORE

	if not bool(appearance.get("custom_colors", false)):
		_apply_default_diet_colors(current_diet)

	var prev_tier: int = scale_tier
	var extra_parts: int = maxi(0, equipped_parts.size() - 2)
	var bio_ratio: float = biomass / maxf(1.0, biomass_to_evolve)
	var ct: float = clampf(1.0 + float(extra_parts) * 0.38 + bio_ratio * 2.8, 1.0, 5.35)
	continuous_tier = ct
	scale_tier = clampi(int(floor(ct + 0.001)), 1, MAX_SCALE_TIER)
	organism_scale = pow(TIER_SCALE_STEP, ct - 1.0)

	_cached_stats = {
		"speed": speed,
		"turn_speed": turn,
		"max_health": max_hp,
		"attack": attack,
		"vision_bonus": clampf(vision, 0.0, 0.55),
		"dash_power_bonus": dash_power,
		"dash_cooldown_reduction": clampf(dash_cd_red, 0.0, 0.72),
		"toxin_level": toxin_lvl,
		"chemoreceptor_level": chemo_lvl,
		"diet": int(current_diet),
		"scale": organism_scale,
		"scale_tier": scale_tier,
		"length_scale": float(body_proportions.get("length_scale", 1.0)),
		"mid_width": float(body_proportions.get("mid_width", 1.0)),
	}
	stats_recalculated.emit(_cached_stats.duplicate())
	if scale_tier != prev_tier:
		scale_tier_changed.emit(scale_tier, organism_scale)
	var step_now: int = get_growth_step()
	var key: int = scale_tier * 10 + step_now
	if key != _last_growth_key:
		_last_growth_key = key
		growth_step_changed.emit(scale_tier, step_now)


func _apply_default_diet_colors(diet: DietType) -> void:
	match diet:
		DietType.HERBIVORE:
			appearance["body_color"] = Color(0.42, 0.557, 0.459, 1.0)
			appearance["core_color"] = Color(0.68, 0.85, 0.62, 1.0)
		DietType.CARNIVORE:
			appearance["body_color"] = Color(0.722, 0.365, 0.22, 1.0)
			appearance["core_color"] = Color(1.0, 0.56, 0.38, 1.0)
		DietType.OMNIVORE:
			appearance["body_color"] = Color(0.29, 0.58, 0.62, 1.0)
			appearance["core_color"] = Color(1.0, 0.784, 0.216, 1.0)


func _append_placed_part_internal(part_id: StringName, angle: float, mirror: bool, rot_offset: float, part_scale: float, paid_cost: int) -> int:
	var uid: int = _next_part_uid
	_next_part_uid += 1
	placed_parts.append({
		"uid": uid,
		"part_id": part_id,
		"angle": angle,
		"rot_offset": rot_offset,
		"part_scale": part_scale,
		"mirror": mirror,
		"paid_cost": paid_cost,
	})
	return uid


func _sync_equipped_from_placed() -> void:
	equipped_parts.clear()
	_equipped_paid_costs.clear()
	for entry: Dictionary in placed_parts:
		equipped_parts.append(entry["part_id"] as StringName)
		_equipped_paid_costs.append(int(entry["paid_cost"]))


func _normalize_part_placement(angle: float, mirror: bool) -> Dictionary:
	var a: float = wrapf(angle, -PI, PI)
	if absf(a) < 0.14 or (absf(sin(a)) < 0.14 and cos(a) >= 0.0):
		return {"angle": 0.0, "mirror": false}
	if absf(absf(a) - PI) < 0.14 or (absf(sin(a)) < 0.14 and cos(a) < 0.0):
		return {"angle": PI, "mirror": false}
	if mirror:
		return {"angle": absf(a), "mirror": true}
	return {"angle": a, "mirror": false}
