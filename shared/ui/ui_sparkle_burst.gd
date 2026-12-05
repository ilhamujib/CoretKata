class_name UiSparkleBurst
extends RefCounted
## Lightweight self-cleaning notebook confetti burst spawned on UI Controls (buttons, badges).

static var _gradient: Gradient = null
static var _curve: Curve = null


static func spawn_on(target: Control, amount: int = 8) -> void:
	if not is_instance_valid(target) or not target.is_inside_tree():
		return
	var particles: CPUParticles2D = CPUParticles2D.new()
	particles.position = target.size * 0.5
	particles.z_index = 4
	particles.one_shot = true
	particles.explosiveness = 0.94
	particles.lifetime = 0.34
	particles.amount = amount
	particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	particles.emission_rect_extents = Vector2(maxf(target.size.x * 0.40, 16.0), maxf(target.size.y * 0.32, 10.0))
	particles.direction = Vector2.UP
	particles.spread = 180.0
	particles.gravity = Vector2(0.0, 260.0)
	particles.initial_velocity_min = 90.0
	particles.initial_velocity_max = 200.0
	particles.damping_min = 80.0
	particles.damping_max = 130.0
	particles.angle_min = -180.0
	particles.angle_max = 180.0
	particles.angular_velocity_min = -320.0
	particles.angular_velocity_max = 320.0
	particles.scale_amount_min = 5.0
	particles.scale_amount_max = 9.0
	particles.scale_amount_curve = _get_curve()
	particles.color_initial_ramp = _get_gradient()
	target.add_child(particles)
	particles.finished.connect(particles.queue_free)
	particles.emitting = true


static func _get_gradient() -> Gradient:
	if _gradient == null:
		var g: Gradient = Gradient.new()
		g.colors = PackedColorArray([
			Color(0.957, 0.722, 0.255),
			Color(0.840, 0.157, 0.157),
			Color(0.118, 0.529, 0.294),
			Color(0.353, 0.663, 0.890),
			Color(1.000, 0.969, 0.871),
		])
		g.offsets = PackedFloat32Array([0.0, 0.25, 0.5, 0.75, 1.0])
		_gradient = g
	return _gradient


static func _get_curve() -> Curve:
	if _curve == null:
		var c: Curve = Curve.new()
		c.add_point(Vector2(0.0, 0.7))
		c.add_point(Vector2(0.25, 1.0))
		c.add_point(Vector2(1.0, 0.0))
		_curve = c
	return _curve
