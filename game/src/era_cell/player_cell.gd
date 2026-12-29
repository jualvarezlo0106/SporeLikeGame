class_name PlayerCell
extends CharacterBody2D

signal health_changed(current: float, max_hp: float)
signal died()
signal feedback_text(text: String, world_pos: Vector2, color: Color)
signal toxin_requested(world_pos: Vector2, level: int)
signal mutation_submerged()
signal mutation_emergence_finished()

@export var dash_speed_bonus: float = 340.0
@export var dash_cooldown: float = 1.1
@export var dash_duration: float = 0.22
@export var toxin_cooldown: float = 2.8

var max_health: float = 60.0
var health: float = 60.0
var move_speed: float = 200.0
var turn_speed: float = 8.0
var attack_damage: float = 8.0
var vision_bonus: float = 0.0
var dash_power_bonus: float = 0.0
var dash_cooldown_reduction: float = 0.0
var toxin_level: int = 0
var chemoreceptor_level: int = 0
var is_mutating: bool = false

var _dash_timer: float = 0.0
var _dash_cd_timer: float = 0.0
var _dash_dir: Vector2 = Vector2.RIGHT
var _toxin_cd_timer: float = 0.0
var _chemo_timer: float = 0.0
var _invuln_timer: float = 0.0
var _hint_cd_timer: float = 0.0
var _mutation_tween: Tween = null

var _base_body_radius: float = 23.0
var _base_eat_radius: float = 36.0
var _base_combat_radius: float = 29.0
var _body_shape: CircleShape2D = null
var _eat_shape: CircleShape2D = null
var _combat_shape: CircleShape2D = null

@onready var body_col: CollisionShape2D = $CollisionShape2D
@onready var visual: CellVisual = $CellVisual
@onready var eat_area: Area2D = $EatArea
@onready var eat_col: CollisionShape2D = $EatArea/CollisionShape2D
@onready var combat_area: Area2D = $CombatArea
@onready var combat_col: CollisionShape2D = $CombatArea/CollisionShape2D
@onready var camera: CellCamera = $CellCamera
@onready var dash_particles: CPUParticles2D = $DashParticles


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 1 # player
	collision_mask = 24 # bits 4 (ai_cell) + 5 (world_bounds)
	add_to_group("player")

	if body_col.shape is CircleShape2D:
		_body_shape = (body_col.shape as CircleShape2D).duplicate() as CircleShape2D
		_base_body_radius = _body_shape.radius
		body_col.shape = _body_shape
	if eat_col.shape is CircleShape2D:
		_eat_shape = (eat_col.shape as CircleShape2D).duplicate() as CircleShape2D
		_base_eat_radius = _eat_shape.radius
		eat_col.shape = _eat_shape
	if combat_col.shape is CircleShape2D:
		_combat_shape = (combat_col.shape as CircleShape2D).duplicate() as CircleShape2D
		_base_combat_radius = _combat_shape.radius
		combat_col.shape = _combat_shape

	eat_area.area_entered.connect(_on_eat_area_entered)
	combat_area.body_entered.connect(_on_combat_body_entered)

	GameState.parts_changed.connect(_on_parts_changed)
	GameState.cell_design_changed.connect(_on_cell_design_changed)
	GameState.biomass_changed.connect(_on_biomass_changed)
	GameState.stats_recalculated.connect(_on_stats_recalculated)

	_apply_stats(GameState.get_computed_stats(), true)
	_apply_cell_design(GameState.get_cell_design())


func _physics_process(delta: float) -> void:
	if _dash_cd_timer > 0.0:
		_dash_cd_timer = maxf(0.0, _dash_cd_timer - delta)
	if _dash_timer > 0.0:
		_dash_timer = maxf(0.0, _dash_timer - delta)
	if _toxin_cd_timer > 0.0:
		_toxin_cd_timer = maxf(0.0, _toxin_cd_timer - delta)
	if _invuln_timer > 0.0:
		_invuln_timer = maxf(0.0, _invuln_timer - delta)
	if _hint_cd_timer > 0.0:
		_hint_cd_timer = maxf(0.0, _hint_cd_timer - delta)

	if is_mutating:
		velocity = velocity.lerp(Vector2.ZERO, 1.0 - exp(-10.0 * delta))
		return

	var input_dir: Vector2 = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	var speed_scale_mult: float = pow(maxf(0.5, GameState.organism_scale), 0.72)

	if Input.is_action_just_pressed(&"dash") and _dash_cd_timer <= 0.0:
		_dash_dir = input_dir if input_dir.length_squared() > 0.01 else Vector2.from_angle(rotation)
		_dash_timer = dash_duration
		_dash_cd_timer = maxf(0.35, dash_cooldown - dash_cooldown_reduction)
		visual.play_eat_pulse()
		AudioManager.play_sfx(&"dash")
		if dash_particles != null:
			dash_particles.restart()
			dash_particles.emitting = true

	if Input.is_action_just_pressed(&"use_toxin") and toxin_level > 0 and _toxin_cd_timer <= 0.0:
		_toxin_cd_timer = toxin_cooldown
		toxin_requested.emit(global_position, toxin_level)
		AudioManager.play_sfx(&"toxin")
		visual.play_eat_pulse()
		feedback_text.emit("¡Nube Tóxica!", global_position, Color(0.55, 0.92, 0.38, 1.0))

	var eff_speed: float = move_speed * speed_scale_mult
	var target_velocity: Vector2 = input_dir * eff_speed
	if _dash_timer > 0.0:
		target_velocity = _dash_dir * (eff_speed + (dash_speed_bonus + dash_power_bonus) * speed_scale_mult)

	var accel_rate: float = 12.0 if _dash_timer > 0.0 else 7.5
	velocity = velocity.lerp(target_velocity, 1.0 - exp(-accel_rate * delta))
	move_and_slide()

	if input_dir.length_squared() > 0.01:
		var target_angle: float = input_dir.angle()
		rotation = lerp_angle(rotation, target_angle, 1.0 - exp(-turn_speed * delta))

	visual.swim_speed_factor = clampf(velocity.length() / maxf(1.0, eff_speed), 0.15, 2.0)

	# Guía química hacia la comida compatible de estrato relevante más cercana
	if chemoreceptor_level > 0:
		_chemo_timer -= delta
		if _chemo_timer <= 0.0:
			_chemo_timer = 0.2
			_update_chemoreceptor_guide()
	else:
		visual.has_chemo_target = false


func play_mutation_emergence(from_scale: float, to_scale: float, new_tier: int) -> void:
	if _mutation_tween != null and _mutation_tween.is_valid():
		_mutation_tween.kill()

	is_mutating = true
	_invuln_timer = 1.6
	velocity = Vector2.ZERO
	AudioManager.play_sfx(&"mutate")
	if dash_particles != null:
		dash_particles.restart()
		dash_particles.emitting = true

	var submerged_scale: float = maxf(0.06, from_scale * 0.08)
	_mutation_tween = create_tween()
	# Fase 1: sumergirse/desaparecer girando (en paralelo dentro de esta fase)
	_mutation_tween.set_parallel(true)
	_mutation_tween.tween_property(self, "scale", Vector2(submerged_scale, submerged_scale), 0.34).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
	_mutation_tween.tween_property(visual, "modulate:a", 0.0, 0.30).set_ease(Tween.EASE_IN)
	_mutation_tween.tween_property(visual, "rotation", TAU * 0.75, 0.34)
	# Cambio de morfología y estratos mientras está oculto
	_mutation_tween.chain().tween_callback(func() -> void:
		_apply_cell_design(GameState.get_cell_design())
		visual.rotation = 0.0
		_update_camera_zoom(to_scale)
		mutation_submerged.emit()
	)
	_mutation_tween.chain().tween_interval(0.16)
	# Fase 2: reaparecer más grande con rebote elástico
	_mutation_tween.chain().tween_callback(func() -> void:
		AudioManager.play_sfx(&"evolve_ready")
		if dash_particles != null:
			dash_particles.restart()
			dash_particles.emitting = true
		if camera != null:
			camera.add_trauma(0.24)
		feedback_text.emit("¡Mutación! Estrato %d (x%.2f)" % [new_tier, to_scale], global_position, Color(1.0, 0.784, 0.216, 1.0))
	)
	_mutation_tween.chain().set_parallel(true)
	_mutation_tween.tween_property(self, "scale", Vector2(to_scale, to_scale), 0.44).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	_mutation_tween.tween_property(visual, "modulate:a", 1.0, 0.28).set_ease(Tween.EASE_OUT)
	_mutation_tween.chain().tween_callback(func() -> void:
		is_mutating = false
		mutation_emergence_finished.emit()
	)


func take_damage(amount: float, knock_dir: Vector2) -> void:
	if _invuln_timer > 0.0 or is_mutating:
		return
	health = maxf(0.0, health - amount)
	_invuln_timer = 0.65
	velocity += knock_dir * 220.0 * pow(maxf(0.5, GameState.organism_scale), 0.5)
	visual.play_hit_flash()
	AudioManager.play_sfx(&"hit")
	if camera != null:
		camera.add_trauma(0.35)
	health_changed.emit(health, max_health)
	feedback_text.emit("-%d" % int(roundf(amount)), global_position, Color(0.95, 0.4, 0.32, 1.0))

	if health <= 0.0:
		died.emit()
		_respawn()


func _respawn() -> void:
	GameState.apply_death_penalty()
	health = max_health
	velocity = Vector2.ZERO
	position += Vector2.from_angle(randf() * TAU) * (240.0 * GameState.organism_scale)
	_invuln_timer = 1.4
	health_changed.emit(health, max_health)
	feedback_text.emit("Reapareciste", global_position, Color(1.0, 0.784, 0.216, 1.0))


func _on_eat_area_entered(area: Area2D) -> void:
	if is_mutating or not (area is FoodChunk):
		return
	var chunk: FoodChunk = area as FoodChunk
	var allowed_diet: bool = GameState.can_eat_meat() if chunk.is_meat else GameState.can_eat_plant()
	if not allowed_diet:
		if _hint_cd_timer <= 0.0:
			_hint_cd_timer = 0.75
			feedback_text.emit("Dieta incompatible", chunk.global_position, Color(0.91, 0.847, 0.722, 0.9))
		return

	var eval: Dictionary = GameState.evaluate_food_yield(chunk.food_tier, chunk.biomass_value, chunk.dna_value)
	if not bool(eval["can_eat"]):
		if bool(eval["too_large"]):
			var bounce_dir: Vector2 = (global_position - chunk.global_position).normalized()
			velocity += bounce_dir * (180.0 * pow(maxf(0.5, GameState.organism_scale), 0.5))
			if _hint_cd_timer <= 0.0:
				_hint_cd_timer = 0.8
				feedback_text.emit("¡Muy grande! (Estrato %d)" % chunk.food_tier, chunk.global_position, Color(1.0, 0.62, 0.45, 0.95))
		return

	var payload: Dictionary = chunk.consume()
	if payload.is_empty():
		return
	var is_meat_val: bool = payload["is_meat"]
	var bio_val: float = float(eval["biomass"])
	var dna_val: int = int(eval["dna"])
	GameState.register_food_eaten(is_meat_val, bio_val, dna_val)
	health = minf(max_health, health + 4.0)
	health_changed.emit(health, max_health)
	visual.play_eat_pulse()
	AudioManager.play_sfx(&"eat")
	if camera != null:
		camera.add_trauma(0.08)
	var label_txt: String = "+%d ADN" % dna_val
	if bool(eval.get("is_micro", false)):
		label_txt = "+%d ADN (Micro)" % dna_val if dna_val > 0 else "+Biomasa (Micro)"
	feedback_text.emit(label_txt, global_position, Color(1.0, 0.784, 0.216, 1.0))


func _on_combat_body_entered(body: Node2D) -> void:
	if is_mutating or not (body is AICell):
		return
	var enemy: AICell = body as AICell
	var tier_delta: int = enemy.cell_tier - GameState.scale_tier
	if absi(tier_delta) >= 2:
		return

	var dir_to_enemy: Vector2 = (enemy.global_position - global_position).normalized()
	if dir_to_enemy.length_squared() < 0.01:
		dir_to_enemy = Vector2.RIGHT

	var player_can_attack: bool = GameState.current_diet != GameState.DietType.HERBIVORE or attack_damage > GameState.BASE_ATTACK
	if player_can_attack:
		var dmg_mult: float = 1.6 if tier_delta == -1 else (0.65 if tier_delta == 1 else 1.0)
		enemy.take_damage(attack_damage * dmg_mult, dir_to_enemy)
		if camera != null:
			camera.add_trauma(0.22)
		visual.play_eat_pulse()

	if (enemy.is_predator or enemy.has_defensive_spikes) and enemy.attack_damage > 0.0 and tier_delta >= 0:
		var incoming_mult: float = 1.35 if tier_delta == 1 else 1.0
		take_damage(enemy.attack_damage * incoming_mult, -dir_to_enemy)


func _on_parts_changed(_parts: Array[StringName]) -> void:
	if not is_mutating:
		_apply_cell_design(GameState.get_cell_design())


func _on_cell_design_changed(design: Dictionary) -> void:
	if not is_mutating:
		_apply_cell_design(design)


func _apply_cell_design(design: Dictionary) -> void:
	visual.apply_cell_design(design)
	var body_factor: float = clampf((visual.length_scale + visual.mid_width) * 0.5, 0.78, 1.30)
	if _body_shape != null:
		_body_shape.radius = _base_body_radius * body_factor
	if _eat_shape != null:
		_eat_shape.radius = _base_eat_radius * body_factor
	if _combat_shape != null:
		_combat_shape.radius = _base_combat_radius * body_factor
	eat_area.position.x = (visual.length_scale - 1.0) * 14.0
	if dash_particles != null:
		dash_particles.position.x = -24.0 * visual.length_scale


func _on_biomass_changed(_current: float, _target: float, _stage: int) -> void:
	_apply_stats(GameState.get_computed_stats(), false)


func _on_stats_recalculated(stats: Dictionary) -> void:
	_apply_stats(stats, false)


func _apply_stats(stats: Dictionary, reset_hp: bool) -> void:
	move_speed = stats.get("speed", 200.0)
	turn_speed = stats.get("turn_speed", 8.0)
	var new_max_hp: float = stats.get("max_health", 60.0)
	var hp_ratio: float = 1.0 if (reset_hp or max_health <= 0.0) else (health / max_health)
	max_health = new_max_hp
	health = max_health if reset_hp else clampf(max_health * hp_ratio, 1.0, max_health)
	attack_damage = stats.get("attack", 8.0)
	vision_bonus = stats.get("vision_bonus", 0.0)
	dash_power_bonus = stats.get("dash_power_bonus", 0.0)
	dash_cooldown_reduction = stats.get("dash_cooldown_reduction", 0.0)
	toxin_level = int(stats.get("toxin_level", 0))
	chemoreceptor_level = int(stats.get("chemoreceptor_level", 0))

	var body_scale: float = float(stats.get("scale", 1.0))
	if not is_mutating:
		scale = Vector2(body_scale, body_scale)
		_update_camera_zoom(body_scale)
	health_changed.emit(health, max_health)


func _update_camera_zoom(body_scale: float) -> void:
	if camera == null:
		return
	var target_z: float = clampf(1.06 / pow(maxf(0.5, body_scale), 0.80) - vision_bonus * 0.22, 0.20, 1.25)
	camera.set_target_zoom(target_z)


func _update_chemoreceptor_guide() -> void:
	var max_dist: float = (760.0 + float(chemoreceptor_level - 1) * 220.0) * maxf(1.0, GameState.organism_scale * 0.85)
	var best_score: float = INF
	var best_pos: Vector2 = Vector2.ZERO
	var found: bool = false
	for node: Node in get_tree().get_nodes_in_group("food_chunks"):
		if node is FoodChunk:
			var fc: FoodChunk = node as FoodChunk
			var allowed: bool = GameState.can_eat_meat() if fc.is_meat else GameState.can_eat_plant()
			if not allowed:
				continue
			var delta: int = fc.food_tier - GameState.scale_tier
			if delta != 0 and delta != -1:
				continue
			var dist: float = global_position.distance_to(fc.global_position)
			if dist > 45.0 * GameState.organism_scale and dist < max_dist:
				# Prioriza alimento del mismo estrato frente al micro
				var score: float = dist * (1.0 if delta == 0 else 1.8)
				if score < best_score:
					best_score = score
					best_pos = fc.global_position
					found = true
	visual.has_chemo_target = found
	if found:
		var world_angle: float = (best_pos - global_position).angle()
		visual.chemo_target_local_angle = wrapf(world_angle - rotation, -PI, PI)
