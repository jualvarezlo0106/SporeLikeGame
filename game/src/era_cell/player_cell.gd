class_name PlayerCell
extends CharacterBody2D

signal health_changed(current: float, max_hp: float)
signal died()
signal feedback_text(text: String, world_pos: Vector2, color: Color)

@export var arena_radius: float = 1160.0
@export var dash_speed_bonus: float = 340.0
@export var dash_cooldown: float = 1.1
@export var dash_duration: float = 0.22

var max_health: float = 60.0
var health: float = 60.0
var move_speed: float = 200.0
var turn_speed: float = 8.0
var attack_damage: float = 8.0
var vision_bonus: float = 0.0

var _dash_timer: float = 0.0
var _dash_cd_timer: float = 0.0
var _dash_dir: Vector2 = Vector2.RIGHT
var _invuln_timer: float = 0.0

@onready var visual: CellVisual = $CellVisual
@onready var eat_area: Area2D = $EatArea
@onready var combat_area: Area2D = $CombatArea
@onready var camera: CellCamera = $CellCamera


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 1 # player
	collision_mask = 24 # bits 4 (ai_cell) + 5 (world_bounds)
	add_to_group("player")

	eat_area.area_entered.connect(_on_eat_area_entered)
	combat_area.body_entered.connect(_on_combat_body_entered)

	GameState.parts_changed.connect(_on_parts_changed)
	GameState.biomass_changed.connect(_on_biomass_changed)
	GameState.stats_recalculated.connect(_on_stats_recalculated)

	_apply_stats(GameState.get_computed_stats(), true)
	visual.apply_equipped_parts(GameState.equipped_parts, int(GameState.current_diet))


func _physics_process(delta: float) -> void:
	if _dash_cd_timer > 0.0:
		_dash_cd_timer = maxf(0.0, _dash_cd_timer - delta)
	if _dash_timer > 0.0:
		_dash_timer = maxf(0.0, _dash_timer - delta)
	if _invuln_timer > 0.0:
		_invuln_timer = maxf(0.0, _invuln_timer - delta)

	var input_dir: Vector2 = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	if Input.is_action_just_pressed(&"dash") and _dash_cd_timer <= 0.0:
		_dash_dir = input_dir if input_dir.length_squared() > 0.01 else Vector2.from_angle(rotation)
		_dash_timer = dash_duration
		_dash_cd_timer = dash_cooldown
		visual.play_eat_pulse()

	var target_velocity: Vector2 = input_dir * move_speed
	if _dash_timer > 0.0:
		target_velocity = _dash_dir * (move_speed + dash_speed_bonus)

	var accel_rate: float = 12.0 if _dash_timer > 0.0 else 7.5
	velocity = velocity.lerp(target_velocity, 1.0 - exp(-accel_rate * delta))
	move_and_slide()

	# Mantener dentro del límite circular de la poza primordial
	var dist: float = position.length()
	if dist > arena_radius:
		var normal: Vector2 = -position.normalized()
		position = position.normalized() * arena_radius
		velocity = velocity.bounce(normal) * 0.35

	# Rotación suave mirando hacia el desplazamiento
	if input_dir.length_squared() > 0.01:
		var target_angle: float = input_dir.angle()
		rotation = lerp_angle(rotation, target_angle, 1.0 - exp(-turn_speed * delta))

	visual.swim_speed_factor = clampf(velocity.length() / maxf(1.0, move_speed), 0.15, 2.0)


func take_damage(amount: float, knock_dir: Vector2) -> void:
	if _invuln_timer > 0.0:
		return
	health = maxf(0.0, health - amount)
	_invuln_timer = 0.65
	velocity += knock_dir * 220.0
	visual.play_hit_flash()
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
	position = Vector2(randf_range(-160.0, 160.0), randf_range(-160.0, 160.0))
	_invuln_timer = 1.4
	health_changed.emit(health, max_health)
	feedback_text.emit("Reapareciste", global_position, Color(1.0, 0.784, 0.216, 1.0))


func _on_eat_area_entered(area: Area2D) -> void:
	if not (area is FoodChunk):
		return
	var chunk: FoodChunk = area as FoodChunk
	var allowed: bool = GameState.can_eat_meat() if chunk.is_meat else GameState.can_eat_plant()
	if not allowed:
		feedback_text.emit("Dieta incompatible", chunk.global_position, Color(0.91, 0.847, 0.722, 0.9))
		return
	var payload: Dictionary = chunk.consume()
	if payload.is_empty():
		return
	var is_meat_val: bool = payload["is_meat"]
	var bio_val: float = payload["biomass"]
	var dna_val: int = payload["dna"]
	GameState.register_food_eaten(is_meat_val, bio_val, dna_val)
	health = minf(max_health, health + 4.0)
	health_changed.emit(health, max_health)
	visual.play_eat_pulse()
	if camera != null:
		camera.add_trauma(0.08)
	feedback_text.emit("+%d ADN" % dna_val, global_position, Color(1.0, 0.784, 0.216, 1.0))


func _on_combat_body_entered(body: Node2D) -> void:
	if not (body is AICell):
		return
	var enemy: AICell = body as AICell
	var dir_to_enemy: Vector2 = (enemy.global_position - global_position).normalized()
	if dir_to_enemy.length_squared() < 0.01:
		dir_to_enemy = Vector2.RIGHT

	# Daño del jugador al embestir (mayor si es carnívoro/omnívoro o lleva púas)
	var player_can_attack: bool = GameState.current_diet != GameState.DietType.HERBIVORE or attack_damage > GameState.BASE_ATTACK
	if player_can_attack:
		enemy.take_damage(attack_damage, dir_to_enemy)
		if camera != null:
			camera.add_trauma(0.22)
		visual.play_eat_pulse()

	if enemy.is_predator:
		take_damage(enemy.attack_damage, -dir_to_enemy)


func _on_parts_changed(parts: Array[StringName]) -> void:
	visual.apply_equipped_parts(parts, int(GameState.current_diet))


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

	var body_scale: float = stats.get("scale", 1.0)
	scale = Vector2(body_scale, body_scale)

	if camera != null:
		var base_zoom: float = 1.08 - (body_scale - 1.0) * 0.35 - vision_bonus
		camera.set_target_zoom(base_zoom)
	health_changed.emit(health, max_health)
