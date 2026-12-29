extends SceneTree

# Pruebas headless de Era Celular 2D (SporeLikeGame)
# godot --headless --path game --script res://tests/test_era1_core.gd

var passed: int = 0
var failed: int = 0
var _evolution_signal_fired: bool = false


func _initialize() -> void:
	await process_frame
	for test_name: String in [
		"test_part_catalog_loads",
		"test_gamestate_dna_and_refund",
		"test_gamestate_new_parts_stats",
		"test_gamestate_evolution_trigger",
		"test_audio_manager_and_buses",
		"test_toxin_cloud_damages_and_slows",
		"test_procedural_world_seed_sweep",
		"test_infinite_movement_and_chunk_streaming",
		"test_progressive_scale_and_mutation_emergence",
		"test_stratum_ecology_filtering",
		"test_reduced_density_and_dna_economy",
		"test_interactive_cell_editor_design_and_placement",
		"test_procedural_npc_cells_and_tier_mutations",
		"test_npc_health_mutations_and_saturation",
		"test_player_movement_and_eating",
		"test_ui_layout_and_focus",
	]:
		var ok = await call(test_name)
		if ok != true:
			failed += 1
			push_error("FAIL %s: did not finish (runtime error?)" % test_name)
	print("Results: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)


func assert_eq(actual, expected, label: String) -> void:
	if actual == expected:
		passed += 1
	else:
		failed += 1
		push_error("FAIL %s: expected %s, got %s" % [label, str(expected), str(actual)])


func assert_true(cond: bool, label: String) -> void:
	assert_eq(cond, true, label)


func test_part_catalog_loads() -> bool:
	var catalog: Node = root.get_node("PartCatalog")
	var parts: Array[CellPartData] = catalog.get_all_parts()
	assert_eq(parts.size(), 15, "catalog has 15 cell parts")

	for expected_id: StringName in [
		&"mouth_jaw", &"jet_nozzle", &"toxin_gland", &"chemoreceptor",
		&"cilia_band", &"tail_fin", &"armor_plate", &"stinger", &"compound_eye", &"electro_organ",
	]:
		assert_true(catalog.get_part(expected_id) != null, "part exists: %s" % str(expected_id))

	var jaw: CellPartData = catalog.get_part(&"mouth_jaw")
	if jaw != null:
		var copy: CellPartData = jaw.duplicate(true) as CellPartData
		copy.dna_cost += 50
		assert_true(copy.dna_cost != jaw.dna_cost, "duplicate(true) does not mutate template")
	return true


func test_gamestate_new_parts_stats() -> bool:
	var gs: Node = root.get_node("GameState")
	gs.start_new_run(gs.DietType.OMNIVORE)
	gs.add_dna(100)
	assert_true(gs.buy_and_equip_part(&"jet_nozzle"), "equip jet_nozzle")
	assert_true(gs.buy_and_equip_part(&"toxin_gland"), "equip toxin_gland")
	assert_true(gs.buy_and_equip_part(&"chemoreceptor"), "equip chemoreceptor")
	var stats: Dictionary = gs.get_computed_stats()
	assert_true(float(stats["dash_power_bonus"]) > 0.0, "dash_power_bonus > 0")
	assert_eq(int(stats["toxin_level"]), 1, "toxin_level == 1")
	assert_eq(int(stats["chemoreceptor_level"]), 1, "chemoreceptor_level == 1")
	return true


func test_audio_manager_and_buses() -> bool:
	for bus_name: StringName in [&"Master", &"SFX", &"Ambient"]:
		assert_true(AudioServer.get_bus_index(bus_name) != -1, "audio bus exists: %s" % str(bus_name))
	var am: Node = root.get_node("AudioManager")
	assert_true(am.get_available_sfx_names().size() >= 8, "AudioManager synthesizes >=8 SFX")
	am.set_bus_volume(&"SFX", 0.0)
	assert_true(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"SFX")), "volume 0 mutes SFX instead of -inf")
	am.set_bus_volume(&"SFX", 0.8)
	assert_eq(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"SFX")), false, "volume 0.8 unmutes SFX")
	am.set_muted(true)
	assert_eq(am.is_muted(), true, "AudioManager mute toggles on")
	am.set_muted(false)
	assert_eq(am.is_muted(), false, "AudioManager mute toggles off")
	return true


func test_toxin_cloud_damages_and_slows() -> bool:
	var gs: Node = root.get_node("GameState")
	gs.start_new_run(gs.DietType.OMNIVORE)

	var holder: Node2D = Node2D.new()
	root.add_child(holder)

	var ai: CharacterBody2D = (load("res://src/era_cell/ai_cell.tscn") as PackedScene).instantiate() as CharacterBody2D
	ai.position = Vector2(20.0, 0.0)
	ai.set("cell_tier", 1)
	holder.add_child(ai)
	ai.set("max_health", 100.0)
	ai.set("health", 100.0)

	var cloud: Area2D = (load("res://src/era_cell/toxin_cloud.tscn") as PackedScene).instantiate() as Area2D
	cloud.position = Vector2.ZERO
	cloud.set("toxin_level", 1)
	cloud.set("tick_interval", 0.05)
	holder.add_child(cloud)

	var start_hp: float = float(ai.get("health"))
	for _i: int in 10:
		await physics_frame
		await process_frame

	assert_true(is_instance_valid(ai), "ai survived partial toxin damage")
	assert_true(float(ai.get("health")) < start_hp, "toxin cloud damages overlapping AICell")
	assert_true(float(ai.get("_slow_factor")) < 1.0, "toxin cloud slows overlapping AICell")

	holder.queue_free()
	await process_frame
	return true


func test_gamestate_dna_and_refund() -> bool:
	var gs: Node = root.get_node("GameState")
	gs.start_new_run(gs.DietType.HERBIVORE)
	assert_eq(gs.dna_points, 20, "starting DNA is 20")
	assert_eq(gs.current_diet, gs.DietType.HERBIVORE, "starting diet herbivore")
	assert_true(gs.can_eat_plant() and not gs.can_eat_meat(), "herbivore eats plants only")

	# No debe permitir quitar la última boca
	var removed_mouth: bool = gs.remove_and_refund_part(&"mouth_filter")
	assert_eq(removed_mouth, false, "cannot remove last mouth")

	# Comprar púa (15 ADN) -> quedan 5
	var bought: bool = gs.buy_and_equip_part(&"spike")
	assert_eq(bought, true, "buy spike succeeds")
	assert_eq(gs.dna_points, 5, "DNA deducted accurately")

	# Reembolso 100% -> vuelve a 20
	var refunded: bool = gs.remove_and_refund_part(&"spike")
	assert_eq(refunded, true, "refund spike succeeds")
	assert_eq(gs.dna_points, 20, "100% DNA refund applied")

	# Comprar mandíbula además del filtro convierte en omnívoro
	var bought_jaw: bool = gs.buy_and_equip_part(&"mouth_jaw")
	assert_eq(bought_jaw, true, "buy mouth_jaw succeeds")
	assert_eq(gs.current_diet, gs.DietType.OMNIVORE, "filter + jaw grants omnivore")
	assert_true(gs.can_eat_plant() and gs.can_eat_meat(), "omnivore eats both")
	return true


func test_gamestate_evolution_trigger() -> bool:
	var gs: Node = root.get_node("GameState")
	gs.start_new_run(gs.DietType.CARNIVORE)
	_evolution_signal_fired = false
	var cb: Callable = func() -> void: _evolution_signal_fired = true
	gs.evolution_ready.connect(cb, CONNECT_ONE_SHOT)

	gs.register_food_eaten(true, 40.0, 5)
	assert_eq(gs.growth_stage, 2, "growth stage reaches 2 at 40%")
	gs.register_food_eaten(true, 35.0, 5)
	assert_eq(gs.growth_stage, 3, "growth stage reaches 3 at 75%")
	gs.register_food_eaten(true, 30.0, 5)
	assert_eq(gs.evolution_unlocked, true, "evolution unlocked at 100%")
	assert_eq(_evolution_signal_fired, true, "evolution_ready signal emitted")
	assert_eq(gs.get_consequence_trait(), gs.ConsequenceTrait.RED_PREDATOR, "carnivore yields RED_PREDATOR trait")
	return true


func test_procedural_world_seed_sweep() -> bool:
	var gen_script: Script = load("res://src/era_cell/microbial_world_gen.gd") as Script
	var det_failures: int = 0
	var distinct_hashes: Dictionary[String, bool] = {}

	for seed_val: int in range(200):
		var g1: RefCounted = gen_script.new(seed_val)
		var g2: RefCounted = gen_script.new(seed_val)
		var c1: Dictionary = g1.call("generate_chunk_data", 2, -1, 920.0, 2)
		var c2: Dictionary = g2.call("generate_chunk_data", 2, -1, 920.0, 2)
		var s1: String = JSON.stringify(c1)
		var s2: String = JSON.stringify(c2)
		if s1 != s2:
			det_failures += 1
		distinct_hashes[s1.sha1_text()] = true

	assert_eq(det_failures, 0, "200-seed sweep is 100% deterministic")
	assert_true(distinct_hashes.size() >= 195, "200 seeds produce diverse chunks (%d distinct)" % distinct_hashes.size())

	# Verificar que los 4 biomas aparecen al recorrer el mundo
	var g_biomes: RefCounted = gen_script.new(133701)
	var seen_biomes: Dictionary[int, bool] = {}
	for x: int in range(-8, 9):
		for y: int in range(-8, 9):
			var b: int = int(g_biomes.call("get_biome_at", Vector2(float(x) * 900.0, float(y) * 900.0)))
			seen_biomes[b] = true
	assert_eq(seen_biomes.size(), 4, "all 4 microbial biomes reachable in infinite world")
	return true


func test_infinite_movement_and_chunk_streaming() -> bool:
	var gs: Node = root.get_node("GameState")
	gs.start_new_run(gs.DietType.OMNIVORE)

	var world: Node2D = (load("res://src/era_cell/cell_world.tscn") as PackedScene).instantiate() as Node2D
	root.add_child(world)
	await process_frame
	await physics_frame

	var initial_chunks: int = int(world.call("get_loaded_chunk_count"))
	assert_true(initial_chunks >= 9, "initial 3x3 chunk window loaded (%d)" % initial_chunks)

	var player: CharacterBody2D = world.get_node("PlayerCell") as CharacterBody2D
	# Mover más allá del antiguo muro circular (1200 px)
	player.position = Vector2(2800.0, 0.0)
	Input.action_press(&"move_right")
	for _i: int in 6:
		await physics_frame
		await process_frame
	Input.action_release(&"move_right")

	assert_true(player.position.x > 2790.0, "no circular boundary blocks player past 2800 px")
	var loaded_after: int = int(world.call("get_loaded_chunk_count"))
	assert_true(loaded_after >= 9 and loaded_after <= 25, "chunk streaming unloads distant chunks cleanly (%d)" % loaded_after)
	var origin_loaded: bool = (world.get("_loaded_chunks") as Dictionary).has(Vector2i(0, 0))
	assert_eq(origin_loaded, false, "origin chunk unloaded after traveling 2800 px")

	world.queue_free()
	await process_frame
	return true


func test_progressive_scale_and_mutation_emergence() -> bool:
	var gs: Node = root.get_node("GameState")
	gs.start_new_run(gs.DietType.OMNIVORE)
	gs.add_dna(200)
	var base_scale: float = float(gs.organism_scale)
	var base_cost_t1: int = int(gs.call("get_part_effective_cost", &"spike"))

	gs.call("begin_editor_session")
	assert_true(gs.buy_and_equip_part(&"spike"), "buy spike in editor session")
	assert_true(float(gs.organism_scale) > base_scale, "organism grows after mutation")

	# Subir biomasa para entrar en estrato superior y verificar costes escalados + reembolso exacto
	gs.call("add_biomass", 80.0)
	assert_true(int(gs.scale_tier) >= 3, "scale_tier increases with biomass + mutations")
	var cost_higher_tier: int = int(gs.call("get_part_effective_cost", &"spike"))
	assert_true(cost_higher_tier > base_cost_t1, "effective DNA cost scales in higher tiers")

	var dna_before_buy: int = int(gs.dna_points)
	assert_true(gs.buy_and_equip_part(&"flagellum"), "buy flagellum at higher tier")
	var paid: int = dna_before_buy - int(gs.dna_points)
	assert_true(gs.remove_and_refund_part(&"flagellum"), "refund flagellum")
	assert_eq(int(gs.dna_points), dna_before_buy, "100% exact paid DNA refunded even after tier scaling")

	var did_mutate: bool = bool(gs.call("finish_editor_session"))
	assert_eq(did_mutate, true, "finish_editor_session signals mutation occurred")

	# Probar ceremonia real de desaparecer -> reaparecer más grande en PlayerCell
	var holder: Node2D = Node2D.new()
	root.add_child(holder)
	var player: CharacterBody2D = (load("res://src/era_cell/player_cell.tscn") as PackedScene).instantiate() as CharacterBody2D
	holder.add_child(player)
	await process_frame

	var submerged_seen: Array[bool] = [false]
	var finished_seen: Array[bool] = [false]
	player.connect("mutation_submerged", func() -> void: submerged_seen[0] = true)
	player.connect("mutation_emergence_finished", func() -> void: finished_seen[0] = true)

	var target_scale: float = 1.95
	player.call("play_mutation_emergence", 1.0, target_scale, 3)
	assert_eq(bool(player.get("is_mutating")), true, "player enters mutating state")

	var deadline_ms: int = Time.get_ticks_msec() + 2500
	while not finished_seen[0] and Time.get_ticks_msec() < deadline_ms:
		await create_timer(0.04).timeout

	assert_eq(submerged_seen[0], true, "mutation submerged callback fired")
	assert_eq(finished_seen[0], true, "mutation emergence finished")
	assert_eq(bool(player.get("is_mutating")), false, "player unlocks control after emergence")
	assert_true(player.scale.x >= target_scale - 0.05, "player reappeared visibly larger (%.2f)" % player.scale.x)

	holder.queue_free()
	await process_frame
	return true


func test_stratum_ecology_filtering() -> bool:
	var gs: Node = root.get_node("GameState")
	gs.start_new_run(gs.DietType.HERBIVORE)
	gs.add_dna(100)
	gs.call("add_biomass", 75.0)
	assert_true(int(gs.scale_tier) >= 3, "player reached tier >= 3 for ecology test")
	var p_tier: int = int(gs.scale_tier)

	var y_irrelevant: Dictionary = gs.call("evaluate_food_yield", p_tier - 2, 10.0, 10)
	assert_eq(bool(y_irrelevant["can_eat"]), false, "tier -2 food cannot be interacted")
	assert_eq(bool(y_irrelevant["too_small"]), true, "tier -2 flagged as too_small")

	var y_micro: Dictionary = gs.call("evaluate_food_yield", p_tier - 1, 10.0, 10)
	assert_eq(bool(y_micro["can_eat"]), true, "tier -1 food still edible")
	assert_true(int(y_micro["dna"]) < 10 and int(y_micro["dna"]) >= 1, "tier -1 yields reduced DNA")

	var y_peer: Dictionary = gs.call("evaluate_food_yield", p_tier, 10.0, 10)
	assert_eq(int(y_peer["dna"]), 10, "same tier yields 100% DNA")

	var y_large: Dictionary = gs.call("evaluate_food_yield", p_tier + 1, 10.0, 10)
	assert_eq(bool(y_large["can_eat"]), false, "tier +1 food rejected")
	assert_eq(bool(y_large["too_large"]), true, "tier +1 flagged as too_large")

	# Verificar que FoodChunk aplica invisibilidad/monitorable=false en estrato -2
	var chunk: Area2D = (load("res://src/era_cell/food_chunk.tscn") as PackedScene).instantiate() as Area2D
	chunk.set("food_tier", p_tier - 2)
	root.add_child(chunk)
	await physics_frame
	assert_eq(chunk.monitorable, false, "tier -2 FoodChunk disables monitorable")
	chunk.queue_free()
	await process_frame
	return true


func test_reduced_density_and_dna_economy() -> bool:
	var gen_script: Script = load("res://src/era_cell/microbial_world_gen.gd") as Script
	var g: RefCounted = gen_script.new(133701)
	var total_food: int = 0
	var total_cells: int = 0
	var max_plant_dna_t1: int = 0
	var max_meat_dna_t1: int = 0
	var chunk_count: int = 0

	for cx: int in range(-2, 3):
		for cy: int in range(-2, 2):
			var d: Dictionary = g.call("generate_chunk_data", cx, cy, 920.0, 1)
			chunk_count += 1
			var foods: Array = d["foods"]
			var cells: Array = d["cells"]
			total_food += foods.size()
			total_cells += cells.size()
			for f: Dictionary in foods:
				if int(f["tier"]) == 1:
					if bool(f["is_meat"]):
						max_meat_dna_t1 = maxi(max_meat_dna_t1, int(f["dna"]))
					else:
						max_plant_dna_t1 = maxi(max_plant_dna_t1, int(f["dna"]))

	var avg_food: float = float(total_food) / float(maxi(1, chunk_count))
	var avg_cells: float = float(total_cells) / float(maxi(1, chunk_count))
	assert_true(avg_food <= 3.2, "reduced food density avg %.2f <= 3.2 per chunk" % avg_food)
	assert_true(avg_cells <= 1.6, "reduced AI density avg %.2f <= 1.6 per chunk" % avg_cells)
	assert_true(max_plant_dna_t1 <= 2, "tier 1 plant DNA reduced (max %d <= 2)" % max_plant_dna_t1)
	assert_true(max_meat_dna_t1 <= 3, "tier 1 meat DNA reduced (max %d <= 3)" % max_meat_dna_t1)

	# Micro-alimento de 1 ADN debe rendir 0 ADN al subir de estrato
	var gs: Node = root.get_node("GameState")
	gs.start_new_run(gs.DietType.HERBIVORE)
	gs.call("add_biomass", 50.0) # Tier >= 2
	var micro_yield: Dictionary = gs.call("evaluate_food_yield", int(gs.scale_tier) - 1, 4.5, 1)
	assert_eq(int(micro_yield["dna"]), 0, "1-DNA food drops to 0 DNA once player outgrows it")
	return true


func test_procedural_npc_cells_and_tier_mutations() -> bool:
	var gen_script: Script = load("res://src/era_cell/procedural_cell_gen.gd") as Script
	var gen: RefCounted = gen_script.new() as RefCounted
	var catalog: Node = root.get_node("PartCatalog")

	# 1. Determinismo en 200 semillas
	var det_failures: int = 0
	for s: int in range(200):
		var g1: Dictionary = gen.call("build_genome", s * 31 + 7, (s % 5) + 1, (s % 2) == 0, s % 4) as Dictionary
		var g2: Dictionary = gen.call("build_genome", s * 31 + 7, (s % 5) + 1, (s % 2) == 0, s % 4) as Dictionary
		if JSON.stringify(g1) != JSON.stringify(g2):
			det_failures += 1
	assert_eq(det_failures, 0, "200-seed procedural NPC genome sweep is deterministic")

	# 2. Escalado progresivo de mutaciones por estrato (Tiers 1 a 5)
	var avg_parts: Array[float] = []
	var t1_in_range: bool = true
	var t5_in_range: bool = true
	var all_have_mouth: bool = true

	for tier: int in range(1, 6):
		var sum_parts: int = 0
		for i: int in range(60):
			var g: Dictionary = gen.call("build_genome", 5000 + tier * 1000 + i * 19, tier, (i % 3) == 0, i % 4) as Dictionary
			var design: Dictionary = g["design"] as Dictionary
			var placed: Array = design["placed_parts"] as Array
			var count: int = placed.size()
			sum_parts += count
			if tier == 1 and (count < 1 or count > 2):
				t1_in_range = false
			if tier == 5 and (count < 6 or count > 8):
				t5_in_range = false
			var has_mouth: bool = false
			for item: Variant in placed:
				var p_id: StringName = (item as Dictionary)["part_id"] as StringName
				var part_res: CellPartData = catalog.get_part(p_id)
				if part_res != null and part_res.category == CellPartData.PartCategory.MOUTH:
					has_mouth = true
					break
			if not has_mouth:
				all_have_mouth = false
		avg_parts.append(float(sum_parts) / 60.0)

	assert_true(t1_in_range, "tier 1 NPCs always have 1..2 total parts (0..1 extra mutations)")
	assert_true(avg_parts[0] < 1.85, "tier 1 average parts %.2f < 1.85" % avg_parts[0])
	assert_true(t5_in_range, "tier 5 NPCs always have 6..8 total parts (5..7 extra mutations)")
	assert_true(avg_parts[4] >= 6.2, "tier 5 average parts %.2f >= 6.2" % avg_parts[4])
	assert_true(all_have_mouth, "100% of procedural NPCs keep at least 1 MOUTH part")
	var monotonic: bool = (
		avg_parts[0] < avg_parts[1]
		and avg_parts[1] < avg_parts[2]
		and avg_parts[2] < avg_parts[3]
		and avg_parts[3] < avg_parts[4]
	)
	assert_true(
		monotonic,
		"NPC mutations scale strictly with size/tier (%.2f < %.2f < %.2f < %.2f < %.2f)" % [
			avg_parts[0], avg_parts[1], avg_parts[2], avg_parts[3], avg_parts[4]
		]
	)

	# 3. Diversidad de formas, patrones, cilios y colores
	var seen_archetypes: Dictionary[String, bool] = {}
	var seen_patterns: Dictionary[int, bool] = {}
	var seen_cilia: Dictionary[bool, bool] = {}
	var seen_colors: Dictionary[String, bool] = {}

	for i: int in range(120):
		var tier_d: int = 3 + (i % 3)
		var g: Dictionary = gen.call("build_genome", 90000 + i * 73, tier_d, (i % 2) == 0, i % 4) as Dictionary
		seen_archetypes[str(g["archetype"])] = true
		var app: Dictionary = (g["design"] as Dictionary)["appearance"] as Dictionary
		seen_patterns[int(app["pattern_id"])] = true
		seen_cilia[bool(app["show_cilia"])] = true
		var col: Color = app["body_color"] as Color
		seen_colors["%d_%d_%d" % [int(col.r * 50.0), int(col.g * 50.0), int(col.b * 50.0)]] = true

	assert_eq(seen_archetypes.size(), 7, "all 7 body archetypes generated (%d)" % seen_archetypes.size())
	assert_eq(seen_patterns.size(), 5, "all 5 coat patterns generated (%d)" % seen_patterns.size())
	assert_eq(seen_cilia.size(), 2, "both cilia ON and OFF variants generated")
	assert_true(seen_colors.size() >= 30, "diverse procedural membrane colors (%d >= 30)" % seen_colors.size())

	# 4. Integración real en AICell (instancias independientes, diseño custom y escalado real)
	var holder: Node2D = Node2D.new()
	root.add_child(holder)
	var ai_scene: PackedScene = load("res://src/era_cell/ai_cell.tscn") as PackedScene

	var ai_small: CharacterBody2D = ai_scene.instantiate() as CharacterBody2D
	ai_small.set("cell_tier", 1)
	ai_small.set("is_predator", false)
	ai_small.set("genome", gen.call("build_genome", 77701, 1, false, 0) as Dictionary)
	holder.add_child(ai_small)

	var ai_large: CharacterBody2D = ai_scene.instantiate() as CharacterBody2D
	ai_large.set("cell_tier", 5)
	ai_large.set("is_predator", true)
	ai_large.set("genome", gen.call("build_genome", 77705, 5, true, 1) as Dictionary)
	holder.add_child(ai_large)
	await process_frame

	var vis_small: Node2D = ai_small.get_node("CellVisual") as Node2D
	var vis_large: Node2D = ai_large.get_node("CellVisual") as Node2D
	assert_eq(bool(vis_small.get("use_custom_design")), true, "small AICell uses procedural design")
	assert_eq(bool(vis_large.get("use_custom_design")), true, "large AICell uses procedural design")
	assert_true(int(ai_large.get("mutation_count")) > int(ai_small.get("mutation_count")), "large AICell has more mutations than small")
	assert_true(float(ai_large.get("max_health")) > float(ai_small.get("max_health")), "large AICell has more HP than small")
	assert_true(ai_large.scale.x > ai_small.scale.x * 2.0, "large AICell scales noticeably larger than small")
	var col_s: Shape2D = (ai_small.get_node("CollisionShape2D") as CollisionShape2D).shape
	var col_l: Shape2D = (ai_large.get_node("CollisionShape2D") as CollisionShape2D).shape
	assert_true(col_s != col_l, "AICell instances duplicate their own CollisionShape2D")

	holder.queue_free()
	await process_frame
	return true


func test_npc_health_mutations_and_saturation() -> bool:
	var gs: Node = root.get_node("GameState")
	gs.start_new_run(gs.DietType.HERBIVORE)
	var gen_script: Script = load("res://src/era_cell/procedural_cell_gen.gd") as Script
	var gen: RefCounted = gen_script.new() as RefCounted
	var ai_scene: PackedScene = load("res://src/era_cell/ai_cell.tscn") as PackedScene
	var food_scene: PackedScene = load("res://src/era_cell/food_chunk.tscn") as PackedScene

	var holder: Node2D = Node2D.new()
	root.add_child(holder)

	# 1. Vida reforzada de NPCs
	var ai_peace: CharacterBody2D = ai_scene.instantiate() as CharacterBody2D
	ai_peace.set("cell_tier", 1)
	ai_peace.set("is_predator", false)
	ai_peace.set("genome", gen.call("build_genome", 424242, 1, false, 0) as Dictionary)
	holder.add_child(ai_peace)

	var ai_pred: CharacterBody2D = ai_scene.instantiate() as CharacterBody2D
	ai_pred.set("cell_tier", 1)
	ai_pred.set("is_predator", true)
	ai_pred.set("genome", gen.call("build_genome", 424243, 1, true, 0) as Dictionary)
	holder.add_child(ai_pred)
	await process_frame

	assert_true(float(ai_peace.get("max_health")) >= 30.0, "peaceful tier 1 NPC HP >= 30 (%.1f)" % float(ai_peace.get("max_health")))
	assert_true(float(ai_pred.get("max_health")) >= 45.0, "predator tier 1 NPC HP >= 45 (%.1f)" % float(ai_pred.get("max_health")))

	# 2. Presencia de las 6 mutaciones nuevas en 300 genomas NPC (tiers 3-5)
	var new_ids: Array[StringName] = [&"cilia_band", &"tail_fin", &"armor_plate", &"stinger", &"compound_eye", &"electro_organ"]
	var seen_new: Dictionary[StringName, bool] = {}
	for i: int in range(300):
		var tier_n: int = 3 + (i % 3)
		var g: Dictionary = gen.call("build_genome", 61000 + i * 41, tier_n, (i % 2) == 0, i % 4) as Dictionary
		var placed: Array = (g["design"] as Dictionary)["placed_parts"] as Array
		for item: Variant in placed:
			var pid: StringName = (item as Dictionary)["part_id"] as StringName
			if new_ids.has(pid):
				seen_new[pid] = true
	for nid: StringName in new_ids:
		assert_true(seen_new.has(nid), "new mutation spawned in NPC sweep: %s" % str(nid))

	# 3. Saturación por saltos de crecimiento del jugador
	assert_true(is_equal_approx(float(gs.call("get_entity_saturation", 1)), 1.0), "tier 1 edible sat == 1.0 at start")
	assert_true(is_equal_approx(float(gs.call("get_entity_saturation", 2)), 0.35), "tier 2 sat == 0.35 at start")
	assert_true(is_equal_approx(float(gs.call("get_entity_saturation", 3)), 0.12), "tier 3 sat == 0.12 at start")

	var step_events: Array[int] = [0]
	var step_cb: Callable = func(_t: int, _s: int) -> void: step_events[0] += 1
	gs.growth_step_changed.connect(step_cb)

	gs.call("add_biomass", 20.0)
	var sat2_mid: float = float(gs.call("get_entity_saturation", 2))
	var valid_step_mid: bool = is_equal_approx(sat2_mid, 0.5) or is_equal_approx(sat2_mid, 0.65) or is_equal_approx(sat2_mid, 0.8)
	assert_true(sat2_mid > 0.35 and valid_step_mid, "tier 2 saturation jumps cleanly on growth (%.2f)" % sat2_mid)
	assert_true(step_events[0] >= 1, "growth_step_changed emitted (%d)" % step_events[0])

	gs.call("add_biomass", 55.0)
	assert_eq(int(gs.scale_tier), 3, "player reached tier 3 after +75 biomass")
	assert_true(is_equal_approx(float(gs.call("get_entity_saturation", 1)), 0.0), "tier 1 drops immediately to 0.0 sat at tier 3")
	assert_true(is_equal_approx(float(gs.call("get_entity_saturation", 2)), 1.0), "tier 2 edible sat == 1.0 at tier 3")
	assert_true(is_equal_approx(float(gs.call("get_entity_saturation", 3)), 1.0), "tier 3 edible sat == 1.0 at tier 3")
	var sat4: float = float(gs.call("get_entity_saturation", 4))
	var valid_sat4: bool = is_equal_approx(sat4, 0.35) or is_equal_approx(sat4, 0.5) or is_equal_approx(sat4, 0.65) or is_equal_approx(sat4, 0.8)
	assert_true(valid_sat4, "tier 4 sat in discrete step set at tier 3 (%.2f)" % sat4)

	if gs.growth_step_changed.is_connected(step_cb):
		gs.growth_step_changed.disconnect(step_cb)

	# 4. Aplicación real de saturación en FoodChunk y AICell (jugador en tier 3)
	var fc_old: Area2D = food_scene.instantiate() as Area2D
	fc_old.set("food_tier", 1)
	holder.add_child(fc_old)

	var ai_t3: CharacterBody2D = ai_scene.instantiate() as CharacterBody2D
	ai_t3.set("cell_tier", 3)
	ai_t3.set("is_predator", false)
	holder.add_child(ai_t3)

	var ai_t4: CharacterBody2D = ai_scene.instantiate() as CharacterBody2D
	ai_t4.set("cell_tier", 4)
	ai_t4.set("is_predator", true)
	holder.add_child(ai_t4)
	await process_frame

	assert_true(is_equal_approx(float(fc_old.get("saturation_level")), 0.0), "tier 1 FoodChunk saturation_level == 0.0 at tier 3")
	var fc_mat: ShaderMaterial = (fc_old.get_node("Sprite2D") as Sprite2D).material as ShaderMaterial
	assert_true(fc_mat != null and is_equal_approx(float(fc_mat.get_shader_parameter("saturation")), 0.0), "FoodChunk shader saturation == 0.0")

	var vis_t3: Node2D = ai_t3.get_node("CellVisual") as Node2D
	var vis_t4: Node2D = ai_t4.get_node("CellVisual") as Node2D
	var sat_t3_vis: float = float(vis_t3.get("saturation_level"))
	var sat_t4_vis: float = float(vis_t4.get("saturation_level"))
	assert_true(is_equal_approx(sat_t3_vis, 1.0), "tier 3 AICell CellVisual saturation == 1.0")
	assert_true(sat_t4_vis > 0.0 and sat_t4_vis < 1.0, "tier 4 AICell CellVisual saturation partial (%.2f)" % sat_t4_vis)
	var t4_mat: ShaderMaterial = vis_t4.material as ShaderMaterial
	assert_true(t4_mat != null and is_equal_approx(float(t4_mat.get_shader_parameter("saturation")), sat_t4_vis), "tier 4 AICell shader material matches saturation_level")

	holder.queue_free()
	await process_frame
	return true


func test_player_movement_and_eating() -> bool:
	var gs: Node = root.get_node("GameState")
	gs.start_new_run(gs.DietType.HERBIVORE)

	var world_scene: PackedScene = load("res://src/era_cell/cell_world.tscn") as PackedScene
	var world: Node2D = world_scene.instantiate() as Node2D
	root.add_child(world)
	await physics_frame
	await physics_frame

	var player: CharacterBody2D = world.get_node("PlayerCell") as CharacterBody2D
	assert_eq(player.motion_mode, CharacterBody2D.MOTION_MODE_FLOATING, "player uses floating motion mode")

	var start_pos: Vector2 = player.position
	Input.action_press(&"move_right")
	for _i: int in 12:
		await physics_frame
	Input.action_release(&"move_right")
	assert_true(player.position.x > start_pos.x + 5.0, "player moves right on input")

	var before_y: float = player.position.y
	Input.action_press(&"move_down")
	for _i: int in 12:
		await physics_frame
	Input.action_release(&"move_down")
	assert_true(player.position.y > before_y + 5.0, "player moves down on input")

	# Verificar consumo de planta y rechazo de carne para herbívoro
	var dna_before: int = gs.dna_points
	var food_scene: PackedScene = load("res://src/era_cell/food_chunk.tscn") as PackedScene
	var plant_chunk: Area2D = food_scene.instantiate() as Area2D
	plant_chunk.position = player.position
	plant_chunk.set("is_meat", false)
	plant_chunk.set("food_tier", int(gs.scale_tier))
	plant_chunk.set("dna_value", 5)
	world.get_node("FoodContainer").add_child(plant_chunk)

	var meat_chunk: Area2D = food_scene.instantiate() as Area2D
	meat_chunk.position = player.position
	meat_chunk.set("is_meat", true)
	meat_chunk.set("food_tier", int(gs.scale_tier))
	meat_chunk.set("dna_value", 7)
	world.get_node("FoodContainer").add_child(meat_chunk)

	for _i: int in 4:
		await physics_frame

	assert_eq(gs.dna_points, dna_before + 5, "herbivore ate plant (+5 DNA) and skipped meat")
	assert_true(is_instance_valid(meat_chunk), "meat chunk remains untouched by herbivore")

	world.queue_free()
	await process_frame
	return true


func test_interactive_cell_editor_design_and_placement() -> bool:
	var gs: Node = root.get_node("GameState")
	gs.start_new_run(gs.DietType.HERBIVORE)
	gs.add_dna(100)

	# 1. Esculpido de proporciones y verificación geométrica en CellVisual
	gs.call("set_body_proportions", 1.40, 0.70, 1.35, 0.80)
	var vis_script: Script = load("res://src/era_cell/cell_visual.gd") as Script
	var vis: Node2D = vis_script.new() as Node2D
	root.add_child(vis)
	vis.call("apply_cell_design", gs.call("get_cell_design"))

	var nose_pt: Vector2 = vis.call("get_contour_point", 0.0) as Vector2
	var side_pt: Vector2 = vis.call("get_contour_point", PI * 0.5) as Vector2
	assert_true(nose_pt.x > 36.0, "sculpted length extends front contour (%.2f > 36)" % nose_pt.x)
	assert_true(side_pt.y > 26.0, "sculpted mid_width widens lateral contour (%.2f > 26)" % side_pt.y)

	# 2. Colocación libre con simetría bilateral, movimiento, transformación y reembolso por uid
	var dna_before: int = int(gs.dna_points)
	var uid_spike: int = int(gs.call("buy_and_place_part", &"spike", 0.95, true, 0.25, 1.25))
	assert_true(uid_spike > 0, "buy_and_place_part returns valid uid")
	var paid: int = dna_before - int(gs.dna_points)
	assert_true(paid > 0, "DNA deducted for placed spike")

	vis.call("apply_cell_design", gs.call("get_cell_design"))
	var handles: Array = vis.call("get_placed_part_handles") as Array
	var spike_handles: int = 0
	for h: Variant in handles:
		if h is Dictionary and int((h as Dictionary)["uid"]) == uid_spike:
			spike_handles += 1
	assert_eq(spike_handles, 2, "mirrored spike yields 2 interactive handles")

	assert_true(bool(gs.call("move_placed_part", uid_spike, 1.35, false)), "move_placed_part succeeds")
	assert_true(bool(gs.call("transform_placed_part", uid_spike, -0.35, 0.85)), "transform_placed_part succeeds")
	var updated: Dictionary = gs.call("get_placed_part", uid_spike) as Dictionary
	assert_true(absf(float(updated["angle"]) - 1.35) < 0.02, "moved angle persisted")
	assert_eq(bool(updated["mirror"]), false, "mirror disabled after move")
	assert_true(absf(float(updated["rot_offset"]) - (-0.35)) < 0.02, "rot_offset persisted")
	assert_true(absf(float(updated["part_scale"]) - 0.85) < 0.02, "part_scale persisted")

	# No debe permitir quitar la única boca por uid
	var mouth_uid: int = -1
	for entry: Variant in (gs.get("placed_parts") as Array):
		var d: Dictionary = entry as Dictionary
		if (d["part_id"] as StringName) == &"mouth_filter":
			mouth_uid = int(d["uid"])
			break
	assert_true(mouth_uid > 0, "starter mouth uid found")
	assert_eq(bool(gs.call("remove_placed_part_by_uid", mouth_uid)), false, "cannot remove last mouth by uid")

	# Quitar la púa por uid devuelve el 100% del ADN exacto pagado
	assert_true(bool(gs.call("remove_placed_part_by_uid", uid_spike)), "remove_placed_part_by_uid succeeds")
	assert_eq(int(gs.dna_points), dna_before, "100% DNA refunded on remove by uid")

	# 3. Apariencia personalizada y preservación de colores frente a cambio de dieta
	var custom_body: Color = Color(0.68, 0.34, 0.48, 1.0)
	var custom_core: Color = Color(0.42, 0.90, 0.94, 1.0)
	gs.call("set_cell_appearance", {
		"body_color": custom_body,
		"core_color": custom_core,
		"pattern_id": 3,
		"show_cilia": false,
	})
	assert_true(bool(gs.buy_and_equip_part(&"mouth_jaw")), "buy jaw switches herbivore to omnivore")
	var design_after: Dictionary = gs.call("get_cell_design") as Dictionary
	var app_after: Dictionary = design_after["appearance"] as Dictionary
	assert_eq(bool(app_after["custom_colors"]), true, "custom_colors flag preserved")
	assert_true((app_after["body_color"] as Color).is_equal_approx(custom_body), "custom body_color preserved after diet change")
	assert_eq(int(app_after["pattern_id"]), 3, "pattern_id persisted")
	assert_eq(bool(app_after["show_cilia"]), false, "show_cilia=false persisted")

	vis.call("apply_cell_design", design_after)
	assert_eq(int(vis.get("pattern_id")), 3, "CellVisual receives pattern_id")
	assert_eq(bool(vis.get("show_cilia")), false, "CellVisual receives show_cilia")

	vis.queue_free()
	await process_frame
	return true


func test_ui_layout_and_focus() -> bool:
	var sizes: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1152, 648)]
	var scenes: Array[Dictionary] = [
		{"path": "res://ui/main_menu.tscn", "is_editor": false},
		{"path": "res://ui/cell_editor.tscn", "is_editor": true},
	]
	for spec: Dictionary in scenes:
		var path: String = str(spec["path"])
		var is_editor: bool = bool(spec["is_editor"])
		for s: Vector2i in sizes:
			var vp: SubViewport = SubViewport.new()
			vp.size = s
			root.add_child(vp)
			var ui: Control = (load(path) as PackedScene).instantiate() as Control
			vp.add_child(ui)
			if is_editor:
				ui.call("open_editor")
			await process_frame
			await process_frame

			var screen: Rect2 = Rect2(Vector2.ZERO, Vector2(s))
			var clipped: int = 0
			for node: Node in ui.find_children("*", "Control", true, false):
				var c: Control = node as Control
				if not c.is_visible_in_tree():
					continue
				if _is_inside_scroll_container(c, ui):
					continue
				if not screen.encloses(c.get_global_rect()):
					clipped += 1
					push_error("UI clipped in %s at %s: %s -> %s" % [path, str(s), str(ui.get_path_to(c)), str(c.get_global_rect())])
			assert_eq(clipped, 0, "%s fits viewport %s" % [path.get_file(), str(s)])
			assert_true(vp.gui_get_focus_owner() != null, "%s sets initial focus at %s" % [path.get_file(), str(s)])
			vp.free()
	return true


func _is_inside_scroll_container(node: Node, root_ui: Node) -> bool:
	var p: Node = node.get_parent()
	while p != null and p != root_ui:
		if p is ScrollContainer:
			return true
		p = p.get_parent()
	return false
