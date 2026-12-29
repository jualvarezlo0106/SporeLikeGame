class_name CellPartData
extends Resource

enum PartCategory {
	MOUTH,
	PROPULSION,
	DEFENSE,
	SENSOR,
}

enum DietGrant {
	NONE,
	HERBIVORE,
	CARNIVORE,
	OMNIVORE,
}

@export var id: StringName = &""
@export var display_name: String = "Parte Celular"
@export_multiline var description: String = ""
@export var category: PartCategory = PartCategory.PROPULSION
@export var diet_grant: DietGrant = DietGrant.NONE
@export var dna_cost: int = 10
@export var speed_bonus: float = 0.0
@export var turn_bonus: float = 0.0
@export var health_bonus: float = 0.0
@export var attack_bonus: float = 0.0
@export var vision_bonus: float = 0.0
@export var dash_power_bonus: float = 0.0
@export var dash_cooldown_reduction: float = 0.0
@export var grants_toxin: bool = false
@export var grants_chemoreceptor: bool = false
@export var accent_color: Color = Color(0.42, 0.557, 0.459, 1.0)


func get_category_label() -> String:
	match category:
		PartCategory.MOUTH:
			return "Boca"
		PartCategory.PROPULSION:
			return "Propulsión"
		PartCategory.DEFENSE:
			return "Defensa / Ataque"
		PartCategory.SENSOR:
			return "Sensor"
	return "Otro"


func get_diet_label() -> String:
	match diet_grant:
		DietGrant.HERBIVORE:
			return "Herbívoro"
		DietGrant.CARNIVORE:
			return "Carnívoro"
		DietGrant.OMNIVORE:
			return "Omnívoro"
	return ""
