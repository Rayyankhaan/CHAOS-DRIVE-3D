class_name SpeedLinesOverlay
extends Control

## Lightweight procedural peripheral speed-line feedback drawn with 2D lines
## at high speed and intensified during Nitro Boost.

var intensity: float = 0.0
var is_nitro: bool = false
var _phase: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_speed_state(speed_norm: float, nitro_active: bool) -> void:
	is_nitro = nitro_active
	var target: float = 0.0
	if nitro_active:
		target = 1.0
	elif speed_norm > 0.68:
		target = (speed_norm - 0.68) / 0.32 * 0.55
	intensity = lerpf(intensity, target, 0.22)
	visible = intensity > 0.02
	if visible:
		queue_redraw()


func _process(delta: float) -> void:
	if visible:
		_phase += delta * (26.0 if is_nitro else 14.0)
		queue_redraw()


func _draw() -> void:
	if intensity <= 0.02:
		return
	var center: Vector2 = size * 0.5
	var line_count: int = 22
	var base_col: Color = Color(0.32, 0.88, 1.0, 0.50 * intensity) if is_nitro else Color(0.86, 0.94, 1.0, 0.28 * intensity)

	for i in range(line_count):
		var angle: float = TAU * float(i) / float(line_count) + sin(_phase * 0.2 + float(i)) * 0.04
		var dir := Vector2(cos(angle), sin(angle))
		var edge_dist: float = minf(
			absf(center.x / maxf(0.05, absf(dir.x))),
			absf(center.y / maxf(0.05, absf(dir.y)))
		)
		var pulse: float = fmod(_phase * 0.15 + float(i) * 0.37, 1.0)
		var r_outer: float = edge_dist * 1.02
		var r_inner: float = edge_dist * lerpf(0.62, 0.84, pulse)
		var p0: Vector2 = center + dir * r_inner
		var p1: Vector2 = center + dir * r_outer
		draw_line(p0, p1, base_col, 2.2 if is_nitro else 1.5, true)
