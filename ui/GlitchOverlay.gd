extends ColorRect
## GlitchOverlay - Distorsión digital de pantalla completa
## Dos fuentes de intensidad que se suman: la amenaza de Protocol47
## (EnvironmentDirector) y el clima "glitch" de la Isla del Debug (WeatherSystem).

var _base_intensity := 0.0     # amenaza de Protocol47
var _weather_intensity := 0.0  # clima glitch
var _tween: Tween


func _ready():
	add_to_group("glitch_overlay")
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_apply()


func set_base_intensity(value: float):
	_base_intensity = value
	_apply()


func set_weather_intensity(value: float):
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(func(v): _weather_intensity = v; _apply(),
		_weather_intensity, value, 2.5)


func _apply():
	var total = clampf(_base_intensity + _weather_intensity, 0.0, 1.0)
	if material is ShaderMaterial:
		material.set_shader_parameter("glitch_intensity", total)
	visible = total > 0.005
