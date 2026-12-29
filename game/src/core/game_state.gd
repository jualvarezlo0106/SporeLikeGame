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
signal evolution_ready()
signal stats_recalculated(stats: Dictionary)

var current_era: Era = Era.CELL
var starting_diet: DietType = DietType.OMNIVORE
var current_diet: DietType = DietType.OMNIVORE
var dna_points: int = STARTING_DNA
var biomass: float = 0.0
var biomass_to_evolve: float = 100.0
var growth_stage: int = 1
var equipped_parts: Array[StringName] = []
var plants_eaten: int = 0
var meat_eaten: int = 0
var cells_defeated: int = 0
var evolution_unlocked: bool = false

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
	plants_eaten = 0
	meat_eaten = 0
	cells_defeated = 0
	evolution_unlocked = false
	equipped_parts.clear()

	match diet:
		DietType.HERBIVORE:
			equipped_parts.append(&"mouth_filter")
		DietType.CARNIVORE:
			equipped_parts.append(&"mouth_jaw")
		DietType.OMNIVORE:
			equipped_parts.append(&"mouth_proboscis")
	equipped_parts.append(&"flagellum")

	_recalculate()
	dna_changed.emit(dna_points)
	biomass_changed.emit(biomass, biomass_to_evolve, growth_stage)
	diet_changed.emit(int(current_diet))
	parts_changed.emit(equipped_parts.duplicate())


func add_dna(amount: int) -> void:
	if amount == 0:
		return
	dna_points = maxi(0, dna_points + amount)
	dna_changed.emit(dna_points)


func can_afford(cost: int) -> bool:
	return dna_points >= cost


func buy_and_equip_part(part_id: StringName) -> bool:
	if equipped_parts.size() >= MAX_EQUIPPED_PARTS:
		return false
	var part: CellPartData = PartCatalog.get_part(part_id)
	if part == null:
		return false
	if not can_afford(part.dna_cost):
		return false
	dna_points -= part.dna_cost
	equipped_parts.append(part_id)
	_recalculate()
	dna_changed.emit(dna_points)
	diet_changed.emit(int(current_diet))
	parts_changed.emit(equipped_parts.duplicate())
	return true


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


func remove_and_refund_part(part_id: StringName) -> bool:
	var idx: int = equipped_parts.rfind(part_id)
	if idx == -1:
		return false
	var part: CellPartData = PartCatalog.get_part(part_id)
	if part == null:
		return false
	if part.category == CellPartData.PartCategory.MOUTH and count_equipped_mouths() <= 1:
		return false
	equipped_parts.remove_at(idx)
	dna_points += part.dna_cost # Reembolso 100% estilo Spore
	_recalculate()
	dna_changed.emit(dna_points)
	diet_changed.emit(int(current_diet))
	parts_changed.emit(equipped_parts.duplicate())
	return true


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
		"scale": 1.0 + float(growth_stage - 1) * 0.16,
	}
	stats_recalculated.emit(_cached_stats.duplicate())
