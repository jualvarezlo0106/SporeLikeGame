class_name SoupBackground
extends Node2D

@export var arena_radius: float = 1200.0

var _bubbles: Array[Dictionary] = []
var _time: float = 0.0


func _ready() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 4207
	for _i: int in 90:
		_bubbles.append({
			"pos": Vector2(rng.randf_range(-arena_radius, arena_radius), rng.randf_range(-arena_radius, arena_radius)),
			"radius": rng.randf_range(5.0, 26.0),
			"depth": rng.randf_range(0.35, 0.9),
			"phase": rng.randf_range(0.0, TAU),
			"glow": rng.randf() > 0.72,
		})


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	# Base oceánica en Faded Teal oscuro
	draw_circle(Vector2.ZERO, arena_radius + 420.0, Color(0.09, 0.21, 0.26, 1.0))
	draw_circle(Vector2.ZERO, arena_radius, Color(0.16, 0.36, 0.42, 1.0))
	draw_circle(Vector2.ZERO, arena_radius * 0.72, Color(0.22, 0.43, 0.49, 0.55))
	draw_circle(Vector2.ZERO, arena_radius * 0.42, Color(0.29, 0.49, 0.53, 0.35))

	# Microorganismos y burbujas de fondo (capa visual suave para alto contraste con la célula)
	for b: Dictionary in _bubbles:
		var base_pos: Vector2 = b["pos"]
		var phase: float = b["phase"]
		var r: float = b["radius"]
		var drift: Vector2 = Vector2(cos(_time * 0.25 + phase), sin(_time * 0.2 + phase)) * 14.0
		var p: Vector2 = base_pos + drift
		if b["glow"]:
			draw_circle(p, r, Color(0.42, 0.72, 0.68, 0.14))
			draw_arc(p, r, 0.0, TAU, 16, Color(0.91, 0.847, 0.722, 0.16), 2.0, true)
		else:
			draw_circle(p, r, Color(0.11, 0.26, 0.31, 0.28))
			draw_arc(p, r, 0.0, TAU, 16, Color(0.169, 0.118, 0.086, 0.22), 1.8, true)

	# Borde circular de la poza primordial con tinta nogal
	draw_arc(Vector2.ZERO, arena_radius, 0.0, TAU, 96, Color(0.169, 0.118, 0.086, 0.85), 14.0, true)
	draw_arc(Vector2.ZERO, arena_radius + 2.0, 0.0, TAU, 96, Color(0.91, 0.847, 0.722, 0.22), 4.0, true)
