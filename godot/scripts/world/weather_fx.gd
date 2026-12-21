class_name WeatherFx
extends Node3D

const RAIN_OFFSET := Vector3(0.0, 9.0, -6.0)

var _environment: Environment
var _rain: GPUParticles3D
var _rain_material: ParticleProcessMaterial
var _current_id := "clear"


func setup(environment: Environment) -> void:
	_environment = environment
	_rain_material = ParticleProcessMaterial.new()
	_rain_material.direction = Vector3(0.0, -1.0, 0.0)
	_rain_material.spread = 4.0
	_rain_material.initial_velocity_min = 18.0
	_rain_material.initial_velocity_max = 24.0
	_rain_material.gravity = Vector3(0.0, -9.8, 0.0)
	_rain_material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	_rain_material.emission_box_extents = Vector3(12.0, 0.5, 14.0)
	var streak := QuadMesh.new()
	streak.size = Vector2(0.04, 0.6)
	_rain = GPUParticles3D.new()
	_rain.process_material = _rain_material
	_rain.draw_pass_1 = streak
	_rain.amount = 400
	_rain.lifetime = 1.2
	_rain.emitting = false
	add_child(_rain)
	apply(_current_id)


func apply(weather_id: String) -> void:
	_current_id = weather_id
	match weather_id:
		"rain":
			_set_fog(0.012, Color(0.70, 0.74, 0.78))
			_set_rain(260, 1.0)
		"fog":
			_set_fog(0.05, Color(0.78, 0.80, 0.82))
			_set_rain(0, 0.0)
		"cyclone":
			_set_fog(0.02, Color(0.45, 0.48, 0.52))
			_set_rain(700, 1.6)
		_:
			_set_fog(0.0, Color(0.8, 0.8, 0.8))
			_set_rain(0, 0.0)


func follow(target: Vector3) -> void:
	position = target + RAIN_OFFSET


func current_weather_id() -> String:
	return _current_id


func _set_fog(density: float, color: Color) -> void:
	if _environment == null:
		return
	_environment.fog_enabled = density > 0.0
	_environment.fog_density = density
	_environment.fog_light_color = color
	_environment.background_color = color.lerp(Color(0.55, 0.75, 0.95), 0.4)


func _set_rain(amount: int, velocity_factor: float) -> void:
	_rain.amount = maxi(amount, 1)
	_rain.emitting = amount > 0
	_rain_material.initial_velocity_min = 18.0 * velocity_factor
	_rain_material.initial_velocity_max = 24.0 * velocity_factor
