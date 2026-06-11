class_name WeatherSystem
extends Node3D
## WeatherSystem - Renderiza el clima que RiverGenerator ya generaba pero
## que nunca se veía: lluvia, niebla, glitch. Añade luciérnagas nocturnas.
## Todo el sistema sigue al jugador.

@export var environment_director_path: NodePath

var _rain: GPUParticles3D
var _fireflies: GPUParticles3D
var _mist: FogVolume
var _mist_material: FogMaterial
var _director: EnvironmentDirector
var _player: Node3D
var _weather_tween: Tween
var _current_weather := "clear"
var _night_check_timer := 0.0


func _ready():
	_director = get_node_or_null(environment_director_path) as EnvironmentDirector

	_rain = load("res://particles/RainEffect.tscn").instantiate()
	_rain.emitting = false
	add_child(_rain)

	_fireflies = load("res://particles/Fireflies.tscn").instantiate()
	_fireflies.emitting = false
	add_child(_fireflies)

	# Niebla local (FogVolume requiere niebla volumétrica activa en el Environment)
	_mist_material = FogMaterial.new()
	_mist_material.density = 0.0
	_mist_material.albedo = Color(0.70, 0.76, 0.88)
	_mist = FogVolume.new()
	_mist.size = Vector3(70, 12, 130)
	_mist.material = _mist_material
	_mist.position.y = 3.0
	add_child(_mist)


func _process(delta):
	if not _player:
		_player = get_tree().get_first_node_in_group("player")
		return

	# El clima acompaña al jugador
	global_position = Vector3(0, 0, _player.global_position.z)

	# Luciérnagas solo de noche y con cielo despejado
	_night_check_timer += delta
	if _night_check_timer >= 10.0:
		_night_check_timer = 0.0
		_update_fireflies()


func set_weather(weather_type: String, intensity: float = 1.0):
	"""
	Transiciona al clima de la sección actual del río.
	Tipos: clear, rain, mist, glitch (de RiverGenerator._generate_weather)
	"""
	if weather_type == _current_weather:
		return
	_current_weather = weather_type
	print("[WeatherSystem] Clima: %s (%.1f)" % [weather_type, intensity])

	if _weather_tween and _weather_tween.is_valid():
		_weather_tween.kill()
	_weather_tween = create_tween().set_parallel(true)

	# Lluvia
	if weather_type == "rain":
		_rain.emitting = true
		_rain.amount_ratio = 0.0
		_weather_tween.tween_property(_rain, "amount_ratio", clampf(intensity, 0.3, 1.0), 3.0)
	elif _rain.emitting:
		_weather_tween.tween_property(_rain, "amount_ratio", 0.0, 3.0)
		_weather_tween.chain().tween_callback(func(): _rain.emitting = false)

	# Niebla (densidad contenida: 0.08 emblanquecía la pantalla por completo
	# al sumarse a la niebla volumétrica del Environment)
	var mist_target = 0.018 * intensity if weather_type == "mist" else 0.0
	_weather_tween.tween_property(_mist_material, "density", mist_target, 4.0)

	# Glitch de pantalla (Isla del Debug)
	var glitch_target = 0.3 * intensity if weather_type == "glitch" else 0.0
	get_tree().call_group("glitch_overlay", "set_weather_intensity", glitch_target)

	_update_fireflies()


func _update_fireflies():
	var night = _director != null and _director.is_night()
	var calm = _current_weather in ["clear", "mist"]
	_fireflies.emitting = night and calm
