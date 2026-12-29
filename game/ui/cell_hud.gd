class_name CellHUD
extends Control

signal editor_requested()
signal evolve_requested()

const ICON_HERB: Texture2D = preload("res://assets/art_2d/icon_diet_herb.svg")
const ICON_CARN: Texture2D = preload("res://assets/art_2d/icon_diet_carn.svg")
const ICON_OMNI: Texture2D = preload("res://assets/art_2d/icon_diet_omni.svg")

@onready var health_bar: ProgressBar = %HealthBar
@onready var health_label: Label = %HealthLabel
@onready var dna_label: Label = %DNALabel
@onready var diet_icon: TextureRect = %DietIcon
@onready var diet_label: Label = %DietLabel
@onready var parts_count_label: Label = %PartsCountLabel
@onready var biomass_bar: ProgressBar = %BiomassBar
@onready var stage_label: Label = %StageLabel
@onready var biome_label: Label = %BiomeLabel
@onready var hint_label: Label = %HintLabel
@onready var mute_btn: Button = %MuteButton
@onready var editor_btn: Button = %EditorButton
@onready var evolve_btn: Button = %EvolveButton


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	editor_btn.pressed.connect(func() -> void: editor_requested.emit())
	evolve_btn.pressed.connect(func() -> void: evolve_requested.emit())
	mute_btn.pressed.connect(_on_mute_pressed)

	GameState.dna_changed.connect(_on_dna_changed)
	GameState.biomass_changed.connect(_on_biomass_changed)
	GameState.diet_changed.connect(_on_diet_changed)
	GameState.parts_changed.connect(_on_parts_changed)
	GameState.scale_tier_changed.connect(_on_scale_tier_changed)
	GameState.evolution_ready.connect(_on_evolution_ready)

	call_deferred("_bind_player")
	_on_dna_changed(GameState.dna_points)
	_on_biomass_changed(GameState.biomass, GameState.biomass_to_evolve, GameState.growth_stage)
	_on_diet_changed(int(GameState.current_diet))
	_on_parts_changed(GameState.equipped_parts)
	_update_mute_label()
	evolve_btn.disabled = not GameState.evolution_unlocked


func _bind_player() -> void:
	var player: PlayerCell = get_tree().get_first_node_in_group("player") as PlayerCell
	if player != null:
		player.health_changed.connect(_on_health_changed)
		_on_health_changed(player.health, player.max_health)


func _on_health_changed(current: float, max_hp: float) -> void:
	health_bar.max_value = maxf(1.0, max_hp)
	health_bar.value = current
	health_label.text = "Salud: %d / %d" % [int(roundf(current)), int(roundf(max_hp))]


func _on_dna_changed(amount: int) -> void:
	dna_label.text = "ADN: %d" % amount


func _on_diet_changed(diet: int) -> void:
	var d_enum: GameState.DietType = diet as GameState.DietType
	diet_label.text = "Dieta: %s" % GameState.get_diet_label(d_enum)
	diet_label.add_theme_color_override("font_color", GameState.get_diet_color(d_enum).darkened(0.35))
	match d_enum:
		GameState.DietType.HERBIVORE:
			diet_icon.texture = ICON_HERB
		GameState.DietType.CARNIVORE:
			diet_icon.texture = ICON_CARN
		GameState.DietType.OMNIVORE:
			diet_icon.texture = ICON_OMNI


func set_biome_name(biome_name: String) -> void:
	if biome_label != null:
		biome_label.text = "Ambiente: %s" % biome_name


func _on_parts_changed(parts: Array[StringName]) -> void:
	parts_count_label.text = "Partes: %d / %d  ·  Escala x%.2f" % [parts.size(), GameState.get_max_equipped_parts(), GameState.organism_scale]
	var stats: Dictionary = GameState.get_computed_stats()
	var has_toxin: bool = int(stats.get("toxin_level", 0)) > 0
	var hint: String = "WASD/Flechas: Nadar  ·  Espacio: Impulso  ·  E: Mutar"
	if has_toxin:
		hint += "  ·  Q: Nube Tóxica"
	hint_label.text = hint


func _on_scale_tier_changed(_new_tier: int, _new_scale: float) -> void:
	_on_parts_changed(GameState.equipped_parts)
	_on_biomass_changed(GameState.biomass, GameState.biomass_to_evolve, GameState.growth_stage)


func _on_mute_pressed() -> void:
	AudioManager.set_muted(not AudioManager.is_muted())
	_update_mute_label()


func _update_mute_label() -> void:
	mute_btn.text = "Audio: OFF" if AudioManager.is_muted() else "Audio: ON"


func _on_biomass_changed(current: float, target: float, stage: int) -> void:
	biomass_bar.max_value = maxf(1.0, target)
	biomass_bar.value = current
	var pct: int = int(roundf((current / maxf(1.0, target)) * 100.0))
	stage_label.text = "Complejidad: %d%%  ·  Estrato %d/%d  (x%.2f)" % [pct, GameState.scale_tier, GameState.MAX_SCALE_TIER, GameState.organism_scale]
	if parts_count_label != null:
		parts_count_label.text = "Partes: %d / %d  ·  Estadio %d/3" % [GameState.equipped_parts.size(), GameState.get_max_equipped_parts(), stage]


func _on_evolution_ready() -> void:
	evolve_btn.disabled = false
	evolve_btn.text = "¡Evolucionar a Era 2!"
