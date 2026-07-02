extends CanvasLayer
## PauseMenu - Menú de pausa del juego (ESC)
## Construido por código para no depender de una escena.
## Pausa el árbol completo: Protocol47 no puede borrar nada mientras
## el jugador está en pausa.

var _panel: PanelContainer
var _resume_button: Button

func _ready():
	layer = 20
	# El menú debe seguir procesando mientras el árbol está pausado
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	visible = false

func _build_ui():
	# Fondo oscurecido a pantalla completa
	var dim = ColorRect.new()
	dim.name = "Dim"
	dim.color = Color(0.02, 0.03, 0.06, 0.75)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	# Centrador
	var center = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	_panel = PanelContainer.new()
	var panel_style = StyleBoxFlat.new()
	panel_style.bg_color = Color(0.08, 0.09, 0.14, 0.97)
	panel_style.border_color = Color(0.5, 0.7, 1.0, 0.6)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(8)
	panel_style.set_content_margin_all(32)
	_panel.add_theme_stylebox_override("panel", panel_style)
	center.add_child(_panel)

	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	vbox.custom_minimum_size = Vector2(320, 0)
	_panel.add_child(vbox)

	var title = Label.new()
	title.text = "PAUSA"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color(0.7, 0.85, 1.0))
	vbox.add_child(title)

	var subtitle = Label.new()
	subtitle.text = "El río espera. Protocol47 también."
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 13)
	subtitle.add_theme_color_override("font_color", Color(0.6, 0.7, 0.8))
	vbox.add_child(subtitle)

	vbox.add_child(HSeparator.new())

	_resume_button = _add_button(vbox, "Continuar", _on_resume)
	_add_button(vbox, "Guardar partida", _on_save)
	_add_button(vbox, "Volver al menú principal", _on_main_menu)
	_add_button(vbox, "Salir del juego", _on_quit)

func _add_button(parent: Node, text: String, callback: Callable) -> Button:
	var button = Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0, 42)
	button.pressed.connect(callback)
	parent.add_child(button)
	return button

func toggle():
	if visible:
		close()
	else:
		open()

func open():
	visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_resume_button.grab_focus()

func close():
	visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _on_resume():
	AudioManager.play_ui_sound("button_click")
	close()

func _on_save():
	AudioManager.play_ui_sound("button_click")
	PlayerDataManager.save_game()
	var hud = get_node_or_null("/root/Main/CanvasLayer/GameHUD")
	if hud and hud.has_method("show_notification"):
		hud.show_notification("Partida guardada", 2.0)

func _on_main_menu():
	AudioManager.play_ui_sound("button_click")
	PlayerDataManager.save_game()
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")

func _on_quit():
	AudioManager.play_ui_sound("button_click")
	PlayerDataManager.save_game()
	get_tree().paused = false
	get_tree().quit()

func _input(event):
	# ESC dentro del menú de pausa lo cierra (Main solo lo abre)
	if visible and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()
