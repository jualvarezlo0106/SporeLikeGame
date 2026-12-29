class_name ToxinCloud
extends Area2D

@export var toxin_level: int = 1
@export var base_scale_mult: float = 1.0
@export var lifetime: float = 2.6
@export var tick_interval: float = 0.4
@export var damage_per_tick: float = 8.0
@export var slow_factor: float = 0.55

var _life_timer: float = 0.0
var _tick_timer: float = 0.0

@onready var sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	collision_layer = 0
	collision_mask = 8 # ai_cell
	monitoring = true
	monitorable = false
	scale = Vector2(0.45, 0.45) * base_scale_mult

	var expand_tw: Tween = create_tween()
	var target_scale: float = (1.0 + float(maxi(0, toxin_level - 1)) * 0.2) * base_scale_mult
	expand_tw.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	expand_tw.tween_property(self, "scale", Vector2(target_scale, target_scale), 0.35)


func _process(delta: float) -> void:
	_life_timer += delta
	_tick_timer += delta
	rotation += delta * 0.45

	if _tick_timer >= tick_interval:
		_tick_timer -= tick_interval
		_apply_toxin_tick()

	var remaining: float = lifetime - _life_timer
	if remaining < 0.7 and sprite != null:
		sprite.modulate.a = clampf(remaining / 0.7, 0.0, 1.0)

	if _life_timer >= lifetime:
		queue_free()


func _apply_toxin_tick() -> void:
	var dmg: float = damage_per_tick * float(maxi(1, toxin_level))
	for body: Node2D in get_overlapping_bodies():
		if body is AICell:
			var enemy: AICell = body as AICell
			var push_dir: Vector2 = (enemy.global_position - global_position).normalized()
			enemy.apply_slow(slow_factor, 0.85)
			enemy.take_damage(dmg, push_dir * 0.35)
