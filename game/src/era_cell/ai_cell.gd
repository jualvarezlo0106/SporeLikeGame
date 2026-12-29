class_name AICell
extends CharacterBody2D

signal defeated(world_pos: Vector2, was_predator: bool)

enum AIState {
	WANDER,
	FLEE,
	CHASE,
}

@export var is_predator: bool = false
@export var max_health: float = 28.0
@export var move_speed: float = 115.0
@export var attack_damage: float = 10.0
@export var detection_radius: float = 240.0
@export var arena_radius: float = 1140.0

var health: float = 28.0
var _state: AIState = AIState.WANDER
var _wander_dir: Vector2 = Vector2.RIGHT
var _wander_timer: float = 0.0
var _alive: bool = true
var _slow_timer: float = 0.0
var _slow_factor: float = 1.0

@onready var visual: CellVisual = $CellVisual


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 8 # ai_cell
	collision_mask = 25 # player + ai_cell + world_bounds
	add_to_group("ai_cells")
	configure(is_predator)


func configure(predator: bool) -> void:
	is_predator = predator
	if is_predator:
		max_health = 40.0
		move_speed = 132.0
		attack_damage = 12.0
		detection_radius = 270.0
		if visual != null:
			visual.body_color = Color(0.722, 0.365, 0.22, 1.0) # Terracotta
			visual.core_color = Color(1.0, 0.56, 0.38, 1.0)
			visual.body_radius_x = 30.0
			visual.body_radius_y = 22.0
			visual.mouth_style = 1
			visual.spike_count = 2
			visual.flagellum_count = 2
			visual.eyespot_count = 2
	else:
		max_health = 24.0
		move_speed = 102.0
		attack_damage = 0.0
		detection_radius = 210.0
		if visual != null:
			visual.body_color = Color(0.51, 0.69, 0.57, 1.0)
			visual.core_color = Color(0.91, 0.847, 0.722, 1.0)
			visual.body_radius_x = 22.0
			visual.body_radius_y = 17.0
			visual.mouth_style = 0
			visual.spike_count = 0
			visual.flagellum_count = 1
			visual.eyespot_count = 2
	health = max_health
	_wander_dir = Vector2.from_angle(randf() * TAU)
	_wander_timer = randf_range(1.2, 3.0)


func _physics_process(delta: float) -> void:
	if not _alive:
		return

	if _slow_timer > 0.0:
		_slow_timer = maxf(0.0, _slow_timer - delta)
		if _slow_timer <= 0.0:
			_slow_factor = 1.0
			if visual != null:
				visual.modulate = Color.WHITE

	_wander_timer -= delta
	if _wander_timer <= 0.0:
		_wander_dir = Vector2.from_angle(randf() * TAU)
		_wander_timer = randf_range(1.5, 3.6)

	var player: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	var desired_dir: Vector2 = _wander_dir
	_state = AIState.WANDER

	if player != null and is_instance_valid(player):
		var to_player: Vector2 = player.global_position - global_position
		var dist: float = to_player.length()
		if dist < detection_radius and dist > 0.001:
			if is_predator:
				_state = AIState.CHASE
				desired_dir = to_player.normalized()
			elif GameState.current_diet != GameState.DietType.HERBIVORE:
				_state = AIState.FLEE
				desired_dir = -to_player.normalized()

	var speed_mult: float = 1.15 if _state == AIState.CHASE else (1.2 if _state == AIState.FLEE else 0.72)
	velocity = velocity.lerp(desired_dir * (move_speed * speed_mult * _slow_factor), 1.0 - exp(-5.0 * delta))
	move_and_slide()

	if position.length() > arena_radius:
		_wander_dir = -position.normalized()
		position = position.normalized() * arena_radius

	if velocity.length_squared() > 9.0:
		rotation = lerp_angle(rotation, velocity.angle(), 1.0 - exp(-6.0 * delta))
	visual.swim_speed_factor = clampf(velocity.length() / maxf(1.0, move_speed), 0.2, 1.8)


func apply_slow(factor: float, duration: float) -> void:
	_slow_factor = minf(_slow_factor, clampf(factor, 0.25, 1.0))
	_slow_timer = maxf(_slow_timer, duration)
	if visual != null:
		visual.modulate = Color(0.68, 1.0, 0.62, 1.0)


func take_damage(amount: float, knock_dir: Vector2) -> void:
	if not _alive:
		return
	health -= amount
	velocity += knock_dir * 210.0
	visual.play_hit_flash()
	if health <= 0.0:
		_alive = false
		defeated.emit(global_position, is_predator)
		queue_free()
