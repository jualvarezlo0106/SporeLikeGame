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
	assert_eq(parts.size(), 9, "catalog has 9 cell parts")

	for expected_id: StringName in [&"mouth_jaw", &"jet_nozzle", &"toxin_gland", &"chemoreceptor"]:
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
	var holder: Node2D = Node2D.new()
	root.add_child(holder)

	var ai: CharacterBody2D = (load("res://src/era_cell/ai_cell.tscn") as PackedScene).instantiate() as CharacterBody2D
	ai.position = Vector2(20.0, 0.0)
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
	plant_chunk.set("dna_value", 5)
	world.get_node("FoodContainer").add_child(plant_chunk)

	var meat_chunk: Area2D = food_scene.instantiate() as Area2D
	meat_chunk.position = player.position
	meat_chunk.set("is_meat", true)
	meat_chunk.set("dna_value", 7)
	world.get_node("FoodContainer").add_child(meat_chunk)

	for _i: int in 4:
		await physics_frame

	assert_eq(gs.dna_points, dna_before + 5, "herbivore ate plant (+5 DNA) and skipped meat")
	assert_true(is_instance_valid(meat_chunk), "meat chunk remains untouched by herbivore")

	world.queue_free()
	await process_frame
	return true


func test_ui_layout_and_focus() -> bool:
	var sizes: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1152, 648)]
	for s: Vector2i in sizes:
		var vp: SubViewport = SubViewport.new()
		vp.size = s
		root.add_child(vp)
		var menu: Control = (load("res://ui/main_menu.tscn") as PackedScene).instantiate() as Control
		vp.add_child(menu)
		await process_frame
		await process_frame

		var screen: Rect2 = Rect2(Vector2.ZERO, Vector2(s))
		var clipped: int = 0
		for node: Node in menu.find_children("*", "Control", true, false):
			var c: Control = node as Control
			if c.is_visible_in_tree() and not screen.encloses(c.get_global_rect()):
				clipped += 1
				push_error("UI clipped at %s: %s -> %s" % [str(s), str(menu.get_path_to(c)), str(c.get_global_rect())])
		assert_eq(clipped, 0, "main_menu fits viewport %s" % str(s))
		assert_true(vp.gui_get_focus_owner() != null, "main_menu sets initial focus at %s" % str(s))
		vp.free()
	return true
