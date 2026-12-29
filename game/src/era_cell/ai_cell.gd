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
var genome: Dictionary = {}
var mutation_count: int = 0
var has_defensive_spikes: bool = false
var health: float = 28.0
var _state: AIState = AIState.WANDER
var _wander_dir: Vector2 = Vector2.RIGHT
var _wander_timer: float = 0.0
var _alive: bool = true
var _slow_timer: float = 0.0
var _slow_factor: float = 1.0
var _player_tier_cached: int = 1
var _col_shape: CircleShape2D = null
var _base_col_radius: float = 22.0

@onready var body_col: CollisionShape2D = $CollisionShape2D
@onready var visual: CellVisual = $CellVisual


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	add_to_group("ai_cells")
	if body_col.shape is CircleShape2D:
		_col_shape = (body_col.shape as CircleShape2D).duplicate() as CircleShape2D
		_base_col_radius = _col_shape.radius
		body_col.shape = _col_shape
	configure_stratum(is_predator, cell_tier, GameState.scale_tier)


func configure(predator: bool) -> void:
	configure_stratum(predator, cell_tier, GameState.scale_tier)


func configure_stratum(predator: bool, tier: int, player_tier: int) -> void:
	is_predator = predator
	cell_tier = maxi(1, tier)
	if genome.is_empty() or int(genome.get("tier", -1)) != cell_tier or bool(genome.get("is_predator", not is_predator)) != is_predator:
		var fallback_seed: int = (int(roundf(position.x)) * 73856093) ^ (int(roundf(position.y)) * 19349663) ^ (cell_tier * 83492791) ^ (1337 if is_predator else 4201)
		genome = ProceduralCellGen.generate_genome(fallback_seed, cell_tier, is_predator, 0)

	var base_tier_scale: float = GameState.get_scale_for_tier(cell_tier)
	var tier_scale: float = base_tier_scale * float(genome.get("size_jitter", 1.0))
	scale = Vector2(tier_scale, tier_scale)

	var stat_mult: float = pow(base_tier_scale, 0.85)
	var speed_mult: float = pow(base_tier_scale, 0.68)
	var bonuses: Dictionary = genome.get("stat_bonuses", {}) as Dictionary

	if visual != null:
		visual.apply_cell_design(genome["design"] as Dictionary)
		if _col_shape != null:
			var body_factor: float = clampf((visual.length_scale + visual.mid_width) * 0.5, 0.78, 1.30)
			_col_shape.radius = _base_col_radius * body_factor

	mutation_count = int(genome.get("mutation_count", 0))
	has_defensive_spikes = bool(bonuses.get("has_spikes", false))
	max_health = maxf(26.0, ((56.0 if is_predator else 40.0) + float(bonuses.get("health_add", 0.0)) * 1.6) * stat_mult)
	move_speed = clampf((122.0 if is_predator else 96.0) + float(bonuses.get("speed_add", 0.0)), 72.0, 215.0) * speed_mult
	if is_predator:
		attack_damage = (10.0 + float(bonuses.get("attack_add", 0.0))) * stat_mult
		detection_radius = (245.0 + float(bonuses.get("vision_add", 0.0))) * base_tier_scale
	else:
		attack_damage = (float(bonuses.get("attack_add", 0.0)) * 0.55 * stat_mult) if has_defensive_spikes else 0.0
		detection_radius = (195.0 + float(bonuses.get("vision_add", 0.0))) * base_tier_scale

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
		modulate = Color(0.80, 0.82, 0.82, 0.26)
	elif delta == -1:
		# Organismos menores que ahora huyen del jugador
		collision_layer = 8
		collision_mask = 9
		z_index = -1
		modulate = Color(1.0, 1.0, 1.0, 0.80)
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
		modulate = Color(0.62, 0.68, 0.72, 0.45)
	if visual != null:
		visual.set_saturation(GameState.get_entity_saturation(cell_tier))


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
