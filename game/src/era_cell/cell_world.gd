class_name CellWorld
extends Node2D

const FOOD_SCENE: PackedScene = preload("res://src/era_cell/food_chunk.tscn")
const AI_CELL_SCENE: PackedScene = preload("res://src/era_cell/ai_cell.tscn")
const TOXIN_CLOUD_SCENE: PackedScene = preload("res://src/era_cell/toxin_cloud.tscn")

@export var base_chunk_size: float = 920.0
@export var load_radius: int = 1 # 3x3 chunks alrededor del jugador
@export var unload_radius: int = 2

var world_gen: MicrobialWorldGen = MicrobialWorldGen.new()
var _loaded_chunks: Dictionary[Vector2i, Dictionary] = {}
var _current_biome: int = -1
var _last_chunk_coord: Vector2i = Vector2i(999999, 999999)
var _pending_mutation: bool = false
var _pending_from_scale: float = 1.0
var _pending_to_scale: float = 1.0
var _pending_new_tier: int = 1
var _dynamic_spawn_seq: int = 0

@onready var caustics_rect: ColorRect = $BackdropLayer/CausticsRect
@onready var soup_bg: SoupBackground = $SoupBackground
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
	world_gen.setup(GameState.world_seed)

	hud.editor_requested.connect(_open_editor)
	hud.evolve_requested.connect(_open_evolve_modal)
	editor.closed.connect(_close_editor)
	player.feedback_text.connect(_spawn_floating_text)
	player.toxin_requested.connect(_on_toxin_requested)
	player.mutation_submerged.connect(_on_player_mutation_submerged)
	GameState.evolution_ready.connect(_on_evolution_ready_sfx)
	GameState.scale_tier_changed.connect(_on_scale_tier_changed)
	GameState.growth_step_changed.connect(_on_growth_step_changed)
	GameState.mutation_transition_requested.connect(_on_mutation_transition_requested)
	restart_btn.pressed.connect(_on_restart_pressed)
	continue_btn.pressed.connect(_on_continue_pressed)

	spawn_timer.timeout.connect(_refresh_stratum_population)
	evolve_modal.visible = false
	editor.visible = false

	_update_chunk_streaming(true)
	_sync_backdrop_and_biome(true)


func _process(_delta: float) -> void:
	_update_chunk_streaming(false)
	_sync_backdrop_and_biome(false)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"open_editor") and not evolve_modal.visible and not player.is_mutating:
		if editor.visible:
			_close_editor()
		else:
			_open_editor()
		get_viewport().set_input_as_handled()


func get_active_chunk_size() -> float:
	return base_chunk_size * maxf(1.0, GameState.get_scale_for_tier(GameState.scale_tier) * 0.72)


func get_chunk_coord_for_pos(world_pos: Vector2) -> Vector2i:
	var c_size: float = base_chunk_size
	return Vector2i(int(floor(world_pos.x / c_size)), int(floor(world_pos.y / c_size)))


func get_loaded_chunk_count() -> int:
	return _loaded_chunks.size()


func _update_chunk_streaming(force: bool) -> void:
	if player == null:
		return
	var center: Vector2i = get_chunk_coord_for_pos(player.global_position)
	if not force and center == _last_chunk_coord:
		return
	_last_chunk_coord = center

	var dyn_radius: int = load_radius + (1 if GameState.scale_tier >= 4 else 0)
	var dyn_unload: int = unload_radius + (1 if GameState.scale_tier >= 4 else 0)

	# Cargar chunks necesarios
	for cx: int in range(center.x - dyn_radius, center.x + dyn_radius + 1):
		for cy: int in range(center.y - dyn_radius, center.y + dyn_radius + 1):
			var coord: Vector2i = Vector2i(cx, cy)
			if not _loaded_chunks.has(coord):
				_load_chunk(coord)

	# Descargar chunks lejanos
	var to_unload: Array[Vector2i] = []
	for coord: Vector2i in _loaded_chunks.keys():
		var dx: int = absi(coord.x - center.x)
		var dy: int = absi(coord.y - center.y)
		if dx > dyn_unload or dy > dyn_unload:
			to_unload.append(coord)

	for coord: Vector2i in to_unload:
		_unload_chunk(coord)

	_rebuild_soup_props()


func _load_chunk(coord: Vector2i) -> void:
	var data: Dictionary = world_gen.generate_chunk_data(coord.x, coord.y, base_chunk_size, GameState.scale_tier)
	var spawned_foods: Array[FoodChunk] = []
	var spawned_cells: Array[AICell] = []

	for f_data: Dictionary in data["foods"]:
		var pos: Vector2 = f_data["pos"]
		if player != null and pos.distance_to(player.global_position) < 95.0 * GameState.organism_scale:
			continue
		var chunk: FoodChunk = _spawn_food(
			bool(f_data["is_meat"]),
			pos,
			int(f_data["tier"]),
			float(f_data["biomass"]),
			int(f_data["dna"]),
			coord
		)
		spawned_foods.append(chunk)

	for c_data: Dictionary in data["cells"]:
		var pos: Vector2 = c_data["pos"]
		if player != null and pos.distance_to(player.global_position) < 220.0 * GameState.organism_scale:
			continue
		var ai_genome: Dictionary = c_data.get("genome", {}) as Dictionary
		var ai: AICell = _spawn_ai_cell(bool(c_data["is_predator"]), pos, int(c_data["tier"]), coord, ai_genome)
		spawned_cells.append(ai)

	_loaded_chunks[coord] = {
		"props": data["props"],
		"foods": spawned_foods,
		"cells": spawned_cells,
		"biome": int(data["biome"]),
	}


func _unload_chunk(coord: Vector2i) -> void:
	if not _loaded_chunks.has(coord):
		return
	var entry: Dictionary = _loaded_chunks[coord]
	for f: Variant in entry["foods"]:
		if is_instance_valid(f):
			(f as Node).queue_free()
	for c: Variant in entry["cells"]:
		if is_instance_valid(c):
			(c as Node).queue_free()
	_loaded_chunks.erase(coord)


func _rebuild_soup_props() -> void:
	var all_props: Array[Dictionary] = []
	for entry: Dictionary in _loaded_chunks.values():
		var props: Array = entry["props"]
		for p: Dictionary in props:
			all_props.append(p)
	soup_bg.set_chunk_props(all_props)


func _sync_backdrop_and_biome(force: bool) -> void:
	if player == null:
		return
	var cam: Camera2D = player.camera
	var cam_pos: Vector2 = cam.global_position if cam != null else player.global_position
	var cam_zoom: float = cam.zoom.x if cam != null else 1.0
	var vp_size: Vector2 = get_viewport_rect().size

	var palette: Dictionary = world_gen.get_blended_palette(cam_pos)
	var mat: ShaderMaterial = caustics_rect.material as ShaderMaterial
	if mat != null:
		mat.set_shader_parameter("deep_color", palette["deep"])
		mat.set_shader_parameter("mid_color", palette["mid"])
		mat.set_shader_parameter("nebula_color", palette["nebula"])
		mat.set_shader_parameter("caustic_color", palette["caustic"])
		mat.set_shader_parameter("camera_world_pos", cam_pos)
		mat.set_shader_parameter("camera_zoom", cam_zoom)
		mat.set_shader_parameter("viewport_size", vp_size)

	soup_bg.update_view(cam_pos, cam_zoom, vp_size, GameState.scale_tier, palette["accent"] as Color, palette["nebula"] as Color)

	var biome_id: int = int(palette["biome"])
	if force or biome_id != _current_biome:
		_current_biome = biome_id
		var b_name: String = MicrobialWorldGen.get_biome_name(biome_id as MicrobialWorldGen.BiomeType)
		hud.set_biome_name(b_name)
		if not force:
			_spawn_floating_text("Ambiente: %s" % b_name, player.global_position, palette["accent"] as Color)


func _refresh_stratum_population() -> void:
	if player == null:
		return
	var p_tier: int = GameState.scale_tier
	var relevant_food: int = 0
	var relevant_ai: int = 0
	var view_range: float = 1800.0 * maxf(1.0, GameState.get_scale_for_tier(p_tier) * 0.72)

	for child: Node in food_container.get_children():
		if child is FoodChunk:
			var fc: FoodChunk = child as FoodChunk
			if fc.food_tier == p_tier and fc.global_position.distance_to(player.global_position) < view_range:
				relevant_food += 1

	for child: Node in ai_container.get_children():
		if child is AICell:
			var ai: AICell = child as AICell
			if ai.cell_tier == p_tier and ai.global_position.distance_to(player.global_position) < view_range:
				relevant_ai += 1

	var center: Vector2i = get_chunk_coord_for_pos(player.global_position)
	if relevant_food < 5:
		var ang: float = randf() * TAU
		var dist: float = randf_range(420.0, view_range * 0.85)
		var pos: Vector2 = player.global_position + Vector2.from_angle(ang) * dist
		var biome: int = int(world_gen.get_biome_at(pos))
		var is_meat: bool = randf() < (0.56 if biome == MicrobialWorldGen.BiomeType.THERMAL_VENTS else 0.28)
		var dna: int = (2 if is_meat else 1) + int((p_tier - 1) / 2.0)
		if biome == MicrobialWorldGen.BiomeType.BIOLUM_ABYSS and randf() < 0.25:
			dna += 1
		var bio: float = (6.5 + float(p_tier - 1) * 1.3) if is_meat else (4.5 + float(p_tier - 1) * 1.0)
		var fc: FoodChunk = _spawn_food(is_meat, pos, p_tier, bio, dna, center)
		if _loaded_chunks.has(center):
			(_loaded_chunks[center]["foods"] as Array).append(fc)

	if relevant_ai < 3:
		var ang: float = randf() * TAU
		var dist: float = randf_range(520.0, view_range * 0.9)
		var pos: Vector2 = player.global_position + Vector2.from_angle(ang) * dist
		var is_pred: bool = randf() < 0.36
		_dynamic_spawn_seq += 1
		var dyn_seed: int = world_gen.compute_chunk_seed(center.x, center.y, 4099 + _dynamic_spawn_seq * 97)
		var biome_id: int = int(world_gen.get_biome_at(pos))
		var dyn_genome: Dictionary = ProceduralCellGen.generate_genome(dyn_seed, p_tier, is_pred, biome_id)
		var ai: AICell = _spawn_ai_cell(is_pred, pos, p_tier, center, dyn_genome)
		if _loaded_chunks.has(center):
			(_loaded_chunks[center]["cells"] as Array).append(ai)


func _on_scale_tier_changed(new_tier: int, _new_scale: float) -> void:
	_refresh_all_entities_stratum(new_tier)


func _on_growth_step_changed(_tier: int, _step: int) -> void:
	_refresh_all_entities_stratum(GameState.scale_tier)


func _on_mutation_transition_requested(from_scale: float, to_scale: float, new_tier: int) -> void:
	_pending_mutation = true
	_pending_from_scale = from_scale
	_pending_to_scale = to_scale
	_pending_new_tier = new_tier


func _on_player_mutation_submerged() -> void:
	_refresh_all_entities_stratum(GameState.scale_tier)
	_refresh_stratum_population()
	_refresh_stratum_population()


func _refresh_all_entities_stratum(player_tier: int) -> void:
	for child: Node in food_container.get_children():
		if child is FoodChunk:
			(child as FoodChunk).apply_stratum_state(player_tier)
	for child: Node in ai_container.get_children():
		if child is AICell:
			(child as AICell).apply_stratum_state(player_tier)


func _spawn_food(is_meat: bool, pos: Vector2, tier: int, biomass_val: float, dna_val: int, coord: Vector2i) -> FoodChunk:
	var chunk: FoodChunk = FOOD_SCENE.instantiate() as FoodChunk
	chunk.position = pos
	chunk.is_meat = is_meat
	chunk.food_tier = maxi(1, tier)
	chunk.biomass_value = biomass_val
	chunk.dna_value = dna_val
	chunk.chunk_coord = coord
	food_container.add_child(chunk)
	return chunk


func _spawn_ai_cell(predator: bool, pos: Vector2, tier: int, coord: Vector2i, genome_data: Dictionary = {}) -> AICell:
	var ai: AICell = AI_CELL_SCENE.instantiate() as AICell
	ai.position = pos
	ai.is_predator = predator
	ai.cell_tier = maxi(1, tier)
	ai.chunk_coord = coord
	ai.genome = genome_data
	ai.defeated.connect(_on_ai_defeated)
	ai_container.add_child(ai)
	return ai


func _on_ai_defeated(world_pos: Vector2, was_predator: bool, tier: int) -> void:
	var tier_delta: int = tier - GameState.scale_tier
	var reward_mult: float = 0.35 if tier_delta == -1 else (1.4 if tier_delta == 1 else 1.0)
	var base_dna: int = (3 if was_predator else 2) + int((tier - 1) / 2.0)
	var dna_reward: int = maxi(1, int(roundf(float(base_dna) * reward_mult)))
	var bio_reward: float = ((11.0 if was_predator else 7.5) + float(tier - 1) * 2.0) * reward_mult

	GameState.register_cell_defeated(dna_reward, bio_reward)
	AudioManager.play_sfx(&"kill")
	_spawn_floating_text("+%d ADN (Caza)" % dna_reward, world_pos, Color(1.0, 0.784, 0.216, 1.0))

	var drops: int = 2 if was_predator else 1
	var drop_dna: int = 2 + int((tier - 1) / 2.0)
	var drop_bio: float = 6.5 + float(tier - 1) * 1.3
	var coord: Vector2i = get_chunk_coord_for_pos(world_pos)
	for _i: int in drops:
		var offset: Vector2 = Vector2(randf_range(-28.0, 28.0), randf_range(-28.0, 28.0)) * GameState.get_scale_for_tier(tier)
		var drop: FoodChunk = _spawn_food(true, world_pos + offset, tier, drop_bio, drop_dna, coord)
		if _loaded_chunks.has(coord):
			(_loaded_chunks[coord]["foods"] as Array).append(drop)


func _on_toxin_requested(world_pos: Vector2, level: int) -> void:
	var cloud: ToxinCloud = TOXIN_CLOUD_SCENE.instantiate() as ToxinCloud
	cloud.position = world_pos
	cloud.toxin_level = level
	cloud.base_scale_mult = maxf(1.0, GameState.organism_scale * 0.85)
	effects_container.add_child(cloud)


func _on_evolution_ready_sfx() -> void:
	AudioManager.play_sfx(&"evolve_ready")


func _open_editor() -> void:
	GameState.begin_editor_session()
	get_tree().paused = true
	editor.open_editor()


func _close_editor() -> void:
	editor.visible = false
	get_tree().paused = false
	var did_mutate: bool = GameState.finish_editor_session()
	if did_mutate and _pending_mutation:
		_pending_mutation = false
		player.play_mutation_emergence(_pending_from_scale, _pending_to_scale, _pending_new_tier)
	elif not did_mutate and GameState.did_modify_design_in_session():
		AudioManager.play_sfx(&"mutate")
		player.visual.play_eat_pulse()


func _open_evolve_modal() -> void:
	get_tree().paused = true
	var summary: String = (
		"Tu especie ha desarrollado un sistema nervioso primitivo y está lista para salir a tierra (Era 2 — 3D).\n\n"
		+ "• Dieta final: %s\n" % GameState.get_diet_label()
		+ "• Estrato alcanzado: %d/5 (Escala x%.2f)\n" % [GameState.scale_tier, GameState.organism_scale]
		+ "• Mutaciones realizadas: %d\n" % GameState.mutation_count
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
	var s: float = clampf(1.0 / maxf(0.28, player.camera.zoom.x if player != null and player.camera != null else 1.0), 0.9, 3.0)
	lbl.scale = Vector2(s * 0.9, s * 0.9)
	lbl.position = world_pos + Vector2(-36.0 * s, -38.0 * s)
	lbl.modulate = color
	lbl.z_index = 20
	lbl.add_theme_color_override("font_outline_color", Color(0.169, 0.118, 0.086, 1.0))
	lbl.add_theme_constant_override("outline_size", 5)
	floating_layer.add_child(lbl)

	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y - 40.0 * s, 0.9).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.9).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(lbl.queue_free)
