extends Node
## UITheme - Sistema centralizado de colores y temas
## NOTA: Registrado como autoload "UITheme" (no "Theme") para evitar
## la colisión con la clase nativa Theme de Godot, que tiene prioridad
## de resolución y rompía las llamadas al singleton.

# Paleta de colores principal
const COLORS = {
	# Blues - Tema principal
	"primary_blue": Color(0.7, 0.85, 1, 1),
	"secondary_blue": Color(0.5, 0.7, 1, 1),
	"dark_blue": Color(0.1, 0.1, 0.15, 1),
	"light_blue": Color(0.9, 0.9, 1, 1),

	# UI Elements
	"background_dark": Color(0.05, 0.05, 0.1, 0.95),
	"panel_bg": Color(0.1, 0.1, 0.15, 0.95),
	"border_color": Color(0.5, 0.7, 1, 0.6),

	# Text
	"text_primary": Color(0.9, 0.9, 0.9, 1),
	"text_secondary": Color(0.6, 0.7, 0.8, 1),
	"text_disabled": Color(0.4, 0.4, 0.4, 1),

	# Feedback
	"success_green": Color(0.4, 0.9, 0.4, 1),
	"error_red": Color(1, 0.3, 0.3, 1),
	"warning_yellow": Color(1, 0.9, 0.5, 1),
	"golden": Color(1, 0.9, 0.5, 1),

	# Protocol47
	"protocol_red": Color(1, 0.2, 0.2, 1),
	"protocol_dark": Color(0.3, 0.05, 0.05, 1)
}

# Paleta de alto contraste (WCAG AAA compliant)
const COLORS_HIGH_CONTRAST = {
	# Blues - Alto contraste
	"primary_blue": Color(1, 1, 1, 1),  # Blanco puro
	"secondary_blue": Color(0.9, 0.9, 1, 1),
	"dark_blue": Color(0, 0, 0, 1),  # Negro puro
	"light_blue": Color(1, 1, 1, 1),

	# UI Elements
	"background_dark": Color(0, 0, 0, 1),  # Negro puro
	"panel_bg": Color(0.1, 0.1, 0.1, 1),
	"border_color": Color(1, 1, 1, 1),  # Blanco puro

	# Text
	"text_primary": Color(1, 1, 1, 1),  # Blanco puro
	"text_secondary": Color(0.9, 0.9, 0.9, 1),
	"text_disabled": Color(0.5, 0.5, 0.5, 1),

	# Feedback
	"success_green": Color(0, 1, 0, 1),  # Verde puro
	"error_red": Color(1, 0, 0, 1),  # Rojo puro
	"warning_yellow": Color(1, 1, 0, 1),  # Amarillo puro
	"golden": Color(1, 1, 0, 1),

	# Protocol47
	"protocol_red": Color(1, 0, 0, 1),
	"protocol_dark": Color(0.2, 0, 0, 1)
}

var current_high_contrast: bool = false
var current_palette: Dictionary = COLORS

func _ready():
	# Cargar configuración de alto contraste
	_load_high_contrast_setting()

func _load_high_contrast_setting():
	"""
	Carga la configuración de alto contraste desde PlayerDataManager
	"""
	var save_data = PlayerDataManager.load_game()
	var settings = save_data.get("settings", {})
	current_high_contrast = settings.get("high_contrast", false)
	_update_palette()

func set_high_contrast(enabled: bool):
	"""
	Activa o desactiva el modo de alto contraste
	"""
	current_high_contrast = enabled
	_update_palette()
	_notify_theme_changed()

func _update_palette():
	"""
	Actualiza la paleta de colores según el modo actual
	"""
	if current_high_contrast:
		current_palette = COLORS_HIGH_CONTRAST.duplicate()
	else:
		current_palette = COLORS.duplicate()

func _notify_theme_changed():
	"""
	Notifica a todos los nodos que el tema ha cambiado
	"""
	# Emitir señal para que los nodos se actualicen
	get_tree().call_group("theme_aware", "_on_theme_changed")

func get_color(color_name: String) -> Color:
	"""
	Obtiene un color de la paleta actual
	"""
	if current_palette.has(color_name):
		return current_palette[color_name]

	push_warning("[Theme] Color '%s' not found in palette, returning white" % color_name)
	return Color.WHITE

# Shortcuts para colores comunes
func get_primary_blue() -> Color:
	return get_color("primary_blue")

func get_text_color() -> Color:
	return get_color("text_primary")

func get_background() -> Color:
	return get_color("background_dark")

func get_success() -> Color:
	return get_color("success_green")

func get_error() -> Color:
	return get_color("error_red")

func get_warning() -> Color:
	return get_color("warning_yellow")

func is_high_contrast() -> bool:
	"""
	Retorna si el modo de alto contraste está activo
	"""
	return current_high_contrast
