class_name EnvironmentDirector
extends Node
## EnvironmentDirector - Dirección de fotografía del juego
## Controla el sol según la hora real del jugador (el río vive en tu hora),
## la gradación de color por bioma, y los efectos visuales de Protocol47.

@export var world_environment_path: NodePath
@export var sun_path: NodePath

var _env: Environment
var _sun: DirectionalLight3D
var _biome_tween: Tween
var _sun_timer := 0.0
var _current_threat := 0.0

# Presets de gradación por bioma: [color_sol, mult_energía, albedo_niebla,
# densidad_niebla_volumétrica, color_niebla_profundidad]
const BIOME_PRESETS = {
	"Delta de los Primeros Pasos": {
		"sun_color": Color(1.0, 0.93, 0.82),
		"sun_energy": 1.0,
		"fog_albedo": Color(0.82, 0.88, 1.0),
		"fog_density": 0.010,
		"depth_fog": Color(0.65, 0.75, 0.92),
	},
	"Cataratas del Silencio": {
		"sun_color": Color(0.55, 0.60, 0.78),
		"sun_energy": 0.45,
		"fog_albedo": Color(0.55, 0.60, 0.75),
		"fog_density": 0.035,
		"depth_fog": Color(0.35, 0.40, 0.55),
	},
	"Pantano de las Cartas Sin Enviar": {
		"sun_color": Color(0.80, 0.90, 0.70),
		"sun_energy": 0.65,
		"fog_albedo": Color(0.62, 0.72, 0.58),
		"fog_density": 0.025,
		"depth_fog": Color(0.45, 0.55, 0.42),
	},
	"Isla del Debug": {
		"sun_color": Color(0.45, 1.0, 0.95),
		"sun_energy": 1.25,
		"fog_albedo": Color(0.30, 0.95, 0.90),
		"fog_density": 0.014,
		"depth_fog": Color(0.20, 0.70, 0.68),
	},
	"Presa Protocolo 47": {
		"sun_color": Color(0.75, 0.72, 0.72),
		"sun_energy": 0.50,
		"fog_albedo": Color(0.50, 0.48, 0.50),
		"fog_density": 0.030,
		"depth_fog": Color(0.38, 0.36, 0.40),
	},
}

var _biome_sun_energy := 1.0
var _biome_sun_color := Color(1.0, 0.93, 0.82)


func _ready():
	var we = get_node_or_null(world_environment_path)
	if we is WorldEnvironment:
		_env = we.environment
	_sun = get_node_or_null(sun_path) as DirectionalLight3D

	_update_sun()


func _process(delta):
	# El sol se mueve con la hora real: basta refrescarlo cada 30 s
	_sun_timer += delta
	if _sun_timer >= 30.0:
		_sun_timer = 0.0
		_update_sun()


func is_night() -> bool:
	var hour: int = Time.get_time_dict_from_system()["hour"]
	return hour < 7 or hour >= 20


func _update_sun():
	"""
	Posiciona el sol según la hora real del sistema.
	De noche se convierte en luna: luz fría, tenue, con las ventanas de las
	casas y las luciérnagas tomando el protagonismo.
	"""
	if not _sun:
		return

	var time_dict = Time.get_time_dict_from_system()
	var day_minutes: float = time_dict["hour"] * 60.0 + time_dict["minute"]

	if is_night():
		# Luna alta y fría
		_sun.rotation_degrees = Vector3(-38.0, 25.0, 0.0)
		_sun.light_color = Color(0.55, 0.65, 0.95)
		_sun.light_energy = 0.22 * _biome_sun_energy
		if _env:
			_env.background_energy_multiplier = 0.07
			_env.volumetric_fog_albedo = Color(0.30, 0.36, 0.55)
	else:
		# Arco solar de 7:00 a 20:00 — elevación 8° → 58° → 8°
		var phase = clampf((day_minutes - 7.0 * 60.0) / (13.0 * 60.0), 0.0, 1.0)
		var elevation = 8.0 + sin(phase * PI) * 50.0
		var azimuth = -60.0 + phase * 120.0
		_sun.rotation_degrees = Vector3(-elevation, azimuth, 0.0)

		# Horas doradas al amanecer/atardecer, partiendo del tinte del bioma
		var golden = 1.0 - sin(phase * PI)
		_sun.light_color = _biome_sun_color.lerp(Color(1.0, 0.62, 0.32), golden * 0.8)
		_sun.light_energy = (1.0 + sin(phase * PI) * 0.4) * _biome_sun_energy
		if _env:
			_env.background_energy_multiplier = 0.75 + sin(phase * PI) * 0.35


func apply_biome(biome_name: String):
	"""
	Transición suave de la fotografía al entrar en un bioma nuevo.
	"""
	if not _env or not BIOME_PRESETS.has(biome_name):
		return

	var preset = BIOME_PRESETS[biome_name]
	_biome_sun_energy = preset["sun_energy"]
	_biome_sun_color = preset["sun_color"]

	if _biome_tween and _biome_tween.is_valid():
		_biome_tween.kill()
	_biome_tween = create_tween().set_parallel(true)
	_biome_tween.tween_property(_env, "volumetric_fog_albedo", preset["fog_albedo"], 4.0)
	_biome_tween.tween_property(_env, "volumetric_fog_density", preset["fog_density"], 4.0)
	_biome_tween.tween_property(_env, "fog_light_color", preset["depth_fog"], 4.0)
	if _sun and not is_night():
		_biome_tween.tween_property(_sun, "light_color", preset["sun_color"], 4.0)
		_biome_tween.tween_property(_sun, "light_energy", preset["sun_energy"], 4.0)

	print("[EnvironmentDirector] Gradación aplicada: %s" % biome_name)


func set_threat(level: float):
	"""
	Efectos visuales progresivos de Protocol47: el mundo pierde luz y color,
	y con amenaza alta la pantalla empieza a glitchear.
	"""
	_current_threat = level
	if _env:
		_env.adjustment_enabled = true
		_env.adjustment_brightness = 1.0 - (level * 0.25)
		_env.adjustment_saturation = 1.0 - (level * 0.45)

	# Glitch de pantalla a partir del 65% de amenaza
	var glitch = clampf((level - 0.65) / 0.35, 0.0, 1.0) * 0.5
	get_tree().call_group("glitch_overlay", "set_base_intensity", glitch)
