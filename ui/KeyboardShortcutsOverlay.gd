extends Control
## KeyboardShortcutsOverlay - Overlay de ayuda con atajos de teclado

@onready var panel: PanelContainer = $Panel

var is_visible_overlay: bool = false

func _ready():
	hide()
	mouse_filter = Control.MOUSE_FILTER_IGNORE  # No bloquear clicks cuando está oculto

func _input(event):
	"""
	Toggle con F12
	"""
	if event is InputEventKey and event.pressed and event.keycode == KEY_F12:
		toggle_overlay()
		get_viewport().set_input_as_handled()

func toggle_overlay():
	"""
	Alterna la visibilidad del overlay
	"""
	is_visible_overlay = !is_visible_overlay

	if is_visible_overlay:
		show_overlay()
	else:
		hide_overlay()

func show_overlay():
	"""
	Muestra el overlay con animación
	"""
	show()
	mouse_filter = Control.MOUSE_FILTER_PASS  # Bloquear clicks cuando está visible

	# Fade in animation
	modulate = Color(1, 1, 1, 0)
	panel.scale = Vector2(0.95, 0.95)

	var tween = create_tween().set_parallel(true)
	tween.tween_property(self, "modulate:a", 1.0, 0.15).set_ease(Tween.EASE_OUT)
	tween.tween_property(panel, "scale", Vector2(1.0, 1.0), 0.15).set_ease(Tween.EASE_OUT)

	# Sonido
	if AudioManager:
		AudioManager.play_ui_sound("button_click", -5.0, 1.5)

func hide_overlay():
	"""
	Oculta el overlay con animación
	"""
	var tween = create_tween().set_parallel(true)
	tween.tween_property(self, "modulate:a", 0.0, 0.1).set_ease(Tween.EASE_IN)
	tween.tween_property(panel, "scale", Vector2(0.95, 0.95), 0.1).set_ease(Tween.EASE_IN)

	await tween.finished
	hide()
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Sonido
	if AudioManager:
		AudioManager.play_ui_sound("button_click", -5.0, 1.2)
