class_name AICell
extends CharacterBody2D

signal defeated(world_pos: Vector2, was_predator: bool, cell_tier: int)

enum AIState {
	WANDER,
	FLEE,
	CHASE,
}

@export var is_predator: bool = false
@export var cell_tier: int = 1
@export var max_health: float = 28.0
@export var move_speed: float = 115.0
@export var attack_damage: float = 10.0
@export var detection_radius: float = 240.0

var chunk_coord: Vector2i = Vector2i.ZERO
var health: float = 28.0
var _state: AIState = AIState.WANDER
var _wander_dir: Vector2 = Vector2.RIGHT
var _wander_timer: float = 0.0
var _alive: bool = true
var _slow_timer: float = 0.0
var _slow_factor: float = 1.0
var _player_tier_cached: int = 1

@onready var visual: CellVisual = $CellVisual


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	add_to_group("ai_cells")
	configure_stratum(is_predator, cell_tier, GameState.scale_tier)


func configure(predator: bool) -> void:
	configure_stratum(predator, cell_tier, GameState.scale_tier)


func configure_stratum(predator: bool, tier: int, player_tier: int) -> void:
	is_predator = predator
	cell_tier = maxi(1, tier)
	var tier_scale: float = GameState.get_scale_for_tier(cell_tier)
	scale = Vector2(tier_scale, tier_scale)

	var stat_mult: float = pow(tier_scale, 0.85)
	var speed_mult: float = pow(tier_scale, 0.68)

	if is_predator:
		max_health = 38.0 * stat_mult
		move_speed = 132.0 * speed_mult
		attack_damage = 12.0 * stat_mult
		detection_radius = 270.0 * tier_scale
		if visual != null:
			visual.body_color = Color(0.722, 0.365, 0.22, 1.0) # Terracotta
			visual.core_color = Color(1.0, 0.56, 0.38, 1.0)
			visual.body_radius_x = 30.0
			visual.body_radius_y = 22.0
			visual.mouth_style = 1
			visual.spike_count = mini(4, 1 + cell_tier)
			visual.flagellum_count = mini(5, 1 + cell_tier)
			visual.eyespot_count = mini(4, 1 + int(cell_tier / 2.0))
	else:
		max_health = 24.0 * stat_mult
		move_speed = 102.0 * speed_mult
		attack_damage = 0.0
		detection_radius = 210.0 * tier_scale
		if visual != null:
			visual.body_color = Color(0.51, 0.69, 0.57, 1.0)
			visual.core_color = Color(0.91, 0.847, 0.722, 1.0)
			visual.body_radius_x = 22.0
			visual.body_radius_y = 17.0
			visual.mouth_style = 0
			visual.spike_count = 0 if cell_tier < 3 else 1
			visual.flagellum_count = mini(4, cell_tier)
			visual.eyespot_count = mini(4, 1 + int(cell_tier / 2.0))

	health = max_health
	_wander_dir = Vector2.from_angle(randf() * TAU)
	_wander_timer = randf_range(1.2, 3.0)
	apply_stratum_state(player_tier)


func apply_stratum_state(player_tier: int) -> void:
	_player_tier_cached = player_tier
	var delta: int = cell_tier - player_tier
	if delta <= -2:
		# Microfauna irrelevante de fondo
		collision_layer = 0
		collision_mask = 0
		z_index = -3
		modulate = Color(0.65, 0.80, 0.82, 0.22)
	elif delta == -1:
		# Organismos menores que ahora huyen del jugador
		collision_layer = 8
		collision_mask = 9
		z_index = -1
		modulate = Color(0.88, 0.92, 0.90, 0.70)
	elif delta == 0:
		# Ecosistema par
		collision_layer = 8
		collision_mask = 9
		z_index = 0
		modulate = Color.WHITE
	elif delta == 1:
		# Gigante peligroso recién desbloqueado
		collision_layer = 8
		collision_mask = 9
		z_index = 2
		modulate = Color.WHITE
	else:
		# Sombra colosal abisal aún no interactuable
		collision_layer = 0
		collision_mask = 0
		z_index = -5
		modulate = Color(0.08, 0.19, 0.24, 0.34)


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

	var tier_delta: int = cell_tier - _player_tier_cached
	if player != null and is_instance_valid(player) and absi(tier_delta) <= 1:
		var to_player: Vector2 = player.global_position - global_position
		var dist: float = to_player.length()
		if dist < detection_radius and dist > 0.001:
			if tier_delta == -1:
				# Todo organismo menor huye al ver al jugador más grande
				_state = AIState.FLEE
				desired_dir = -to_player.normalized()
			elif is_predator:
				_state = AIState.CHASE
				desired_dir = to_player.normalized()
			elif GameState.current_diet != GameState.DietType.HERBIVORE:
				_state = AIState.FLEE
				desired_dir = -to_player.normalized()

	var speed_mult: float = 1.15 if _state == AIState.CHASE else (1.25 if _state == AIState.FLEE else 0.72)
	velocity = velocity.lerp(desired_dir * (move_speed * speed_mult * _slow_factor), 1.0 - exp(-5.0 * delta))
	move_and_slide()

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
		defeated.emit(global_position, is_predator, cell_tier)
		queue_free()
