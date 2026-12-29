class_name CellCamera
extends Camera2D

@export_range(0.01, 10.0) var decay: float = 1.6
@export var max_offset: Vector2 = Vector2(14.0, 10.0)
@export var max_roll: float = 0.04
@export_range(0.0, 1.0) var strength: float = 0.75

var trauma: float = 0.0
var target_zoom: float = 1.0

var _t: float = 0.0
var _last_usec: int = 0
var _rest_offset: Vector2 = Vector2.ZERO
var _rest_rotation: float = 0.0


func _enter_tree() -> void:
	_rest_offset = offset
	_rest_rotation = rotation


func add_trauma(amount: float) -> void:
	if trauma <= 0.0:
		_last_usec = Time.get_ticks_usec()
	trauma = minf(trauma + maxf(0.0, amount), 1.0)


func set_target_zoom(z: float) -> void:
	target_zoom = clampf(z, 0.55, 1.35)


func _process(delta: float) -> void:
	var target_vec: Vector2 = Vector2(target_zoom, target_zoom)
	zoom = zoom.lerp(target_vec, 1.0 - exp(-4.5 * delta))

	if trauma <= 0.0:
		offset = _rest_offset
		rotation = _rest_rotation
		return

	var now_usec: int = Time.get_ticks_usec()
	var dt: float = float(now_usec - _last_usec) / 1_000_000.0
	_last_usec = now_usec
	trauma = maxf(trauma - decay * dt, 0.0)
	var shake: float = trauma * trauma * strength
	_t += dt * 32.0
	offset = _rest_offset + max_offset * Vector2(sin(_t * 1.7), sin(_t * 2.3)) * shake
	rotation = _rest_rotation + max_roll * shake * sin(_t * 1.1)


func _exit_tree() -> void:
	trauma = 0.0
	offset = _rest_offset
	rotation = _rest_rotation
