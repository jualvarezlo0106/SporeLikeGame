class_name CellWorld
extends Node2D

const FOOD_SCENE: PackedScene = preload("res://src/era_cell/food_chunk.tscn")
const AI_CELL_SCENE: PackedScene = preload("res://src/era_cell/ai_cell.tscn")
const TOXIN_CLOUD_SCENE: PackedScene = preload("res://src/era_cell/toxin_cloud.tscn")

@export var arena_radius: float = 1120.0
@export var target_plants: int = 28
@export var target_meat: int = 10
@export var target_herbivores: int = 8
@export var target_predators: int = 4

@onready var food_container: Node2D = $FoodContainer
@onready var ai_container: Node2D = $AICellContainer
@onready var effects_container: Node2D = $EffectsContainer
@onready var player: PlayerCell = $PlayerCell
@onready var spawn_timer: Timer = $SpawnTimer
@onready var hud: CellHUD = $CanvasLayer/CellHUD
@onready var editor: CellEditor = $CanvasLayer/CellEditor
@onready var evolve_modal: PanelContainer = $CanvasLayer/EraCompleteModal
@onready var evolve_summary: Label = %EvolveSummaryLabel
@onready var restart_btn: Button = %RestartButton
@onready var continue_btn: Button = %ContinueSwimButton
@onready var floating_layer: Node2D = $FloatingTextLayer


func _ready() -> void:
	hud.editor_requested.connect(_open_editor)
	hud.evolve_requested.connect(_open_evolve_modal)
	editor.closed.connect(_close_editor)
	player.feedback_text.connect(_spawn_floating_text)
	player.toxin_requested.connect(_on_toxin_requested)
	GameState.evolution_ready.connect(_on_evolution_ready_sfx)
	restart_btn.pressed.connect(_on_restart_pressed)
	continue_btn.pressed.connect(_on_continue_pressed)

	spawn_timer.timeout.connect(_maintain_ecosystem)
	_populate_initial_ecosystem()
	evolve_modal.visible = false
	editor.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"open_editor") and not evolve_modal.visible:
		if editor.visible:
			_close_editor()
		else:
			_open_editor()
		get_viewport().set_input_as_handled()


func _populate_initial_ecosystem() -> void:
	for _i: int in target_plants:
		_spawn_food(false, _random_point_away_from_player(160.0))
	for _i: int in target_meat:
		_spawn_food(true, _random_point_away_from_player(200.0))
	for _i: int in target_herbivores:
		_spawn_ai_cell(false, _random_point_away_from_player(260.0))
	for _i: int in target_predators:
		_spawn_ai_cell(true, _random_point_away_from_player(420.0))


func _maintain_ecosystem() -> void:
	var plants: int = 0
	var meats: int = 0
	for child: Node in food_container.get_children():
		if child is FoodChunk:
			if (child as FoodChunk).is_meat:
				meats += 1
			else:
				plants += 1
	if plants < target_plants:
		_spawn_food(false, _random_point_away_from_player(320.0))
	if meats < target_meat:
		_spawn_food(true, _random_point_away_from_player(340.0))

	var herbs: int = 0
	var preds: int = 0
	for child: Node in ai_container.get_children():
		if child is AICell:
			if (child as AICell).is_predator:
				preds += 1
			else:
				herbs += 1
	if herbs < target_herbivores:
		_spawn_ai_cell(false, _random_point_away_from_player(420.0))
	if preds < target_predators:
		_spawn_ai_cell(true, _random_point_away_from_player(520.0))


func _spawn_food(is_meat: bool, pos: Vector2) -> void:
	var chunk: FoodChunk = FOOD_SCENE.instantiate() as FoodChunk
	chunk.position = pos
	chunk.is_meat = is_meat
	chunk.biomass_value = 11.0 if is_meat else 8.0
	chunk.dna_value = 7 if is_meat else 5
	food_container.add_child(chunk)


func _spawn_ai_cell(predator: bool, pos: Vector2) -> void:
	var ai: AICell = AI_CELL_SCENE.instantiate() as AICell
	ai.position = pos
	ai.is_predator = predator
	ai.defeated.connect(_on_ai_defeated)
	ai_container.add_child(ai)


func _on_ai_defeated(world_pos: Vector2, was_predator: bool) -> void:
	var dna_reward: int = 16 if was_predator else 10
	var bio_reward: float = 16.0 if was_predator else 10.0
	GameState.register_cell_defeated(dna_reward, bio_reward)
	AudioManager.play_sfx(&"kill")
	_spawn_floating_text("+%d ADN (Caza)" % dna_reward, world_pos, Color(1.0, 0.784, 0.216, 1.0))
	var drops: int = 3 if was_predator else 2
	for _i: int in drops:
		var offset: Vector2 = Vector2(randf_range(-28.0, 28.0), randf_range(-28.0, 28.0))
		_spawn_food(true, world_pos + offset)


func _on_toxin_requested(world_pos: Vector2, level: int) -> void:
	var cloud: ToxinCloud = TOXIN_CLOUD_SCENE.instantiate() as ToxinCloud
	cloud.position = world_pos
	cloud.toxin_level = level
	effects_container.add_child(cloud)


func _on_evolution_ready_sfx() -> void:
	AudioManager.play_sfx(&"evolve_ready")


func _random_point_away_from_player(min_dist: float) -> Vector2:
	for _attempt: int in 16:
		var angle: float = randf() * TAU
		var r: float = sqrt(randf()) * arena_radius
		var pt: Vector2 = Vector2(cos(angle) * r, sin(angle) * r)
		if player == null or pt.distance_to(player.position) >= min_dist:
			return pt
	return Vector2(arena_radius * 0.65, 0.0)


func _open_editor() -> void:
	get_tree().paused = true
	editor.open_editor()


func _close_editor() -> void:
	editor.visible = false
	get_tree().paused = false


func _open_evolve_modal() -> void:
	get_tree().paused = true
	var summary: String = (
		"Tu especie ha desarrollado un sistema nervioso primitivo y está lista para salir a tierra (Era 2 — 3D).\n\n"
		+ "• Dieta final: %s\n" % GameState.get_diet_label()
		+ "• Rasgo de consecuencia: %s\n" % GameState.get_consequence_trait_label()
		+ "• Plantas consumidas: %d  |  Carne consumida: %d\n" % [GameState.plants_eaten, GameState.meat_eaten]
		+ "• Células derrotadas: %d  |  ADN restante: %d\n\n" % [GameState.cells_defeated, GameState.dna_points]
		+ "La Era 2 (Criatura 3D con shader Borderlands) será el siguiente hito de desarrollo."
	)
	evolve_summary.text = summary
	evolve_modal.visible = true
	continue_btn.grab_focus()


func _on_continue_pressed() -> void:
	evolve_modal.visible = false
	get_tree().paused = false


func _on_restart_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://ui/main_menu.tscn")


func _spawn_floating_text(text: String, world_pos: Vector2, color: Color) -> void:
	var lbl: Label = Label.new()
	lbl.text = text
	lbl.position = world_pos + Vector2(-32.0, -34.0)
	lbl.modulate = color
	lbl.z_index = 20
	lbl.add_theme_color_override("font_outline_color", Color(0.169, 0.118, 0.086, 1.0))
	lbl.add_theme_constant_override("outline_size", 5)
	floating_layer.add_child(lbl)

	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y - 38.0, 0.85).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.85).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(lbl.queue_free)
