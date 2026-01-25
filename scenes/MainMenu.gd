extends Control
## MainMenu - Menú principal del juego con introducción de lore

signal start_game_requested
signal settings_requested
signal credits_requested
signal quit_requested

@onready var play_button: Button = $MenuContainer/ButtonsPanel/ButtonsContainer/PlayButton
@onready var settings_button: Button = $MenuContainer/ButtonsPanel/ButtonsContainer/SettingsButton
@onready var credits_button: Button = $MenuContainer/ButtonsPanel/ButtonsContainer/CreditsButton
@onready var quit_button: Button = $MenuContainer/ButtonsPanel/ButtonsContainer/QuitButton
@onready var lore_text: RichTextLabel = $MenuContainer/LorePanel/LoreText
@onready var title_label: Label = $MenuContainer/TitleContainer/TitleLabel
@onready var subtitle_label: Label = $MenuContainer/TitleContainer/SubtitleLabel
@onready var settings_panel: Control = null  # Will be set when settings scene is loaded
@onready var credits_panel: Control = null   # Will be set when credits scene is loaded
@onready var tutorial_overlay: Control = null  # Will be set when tutorial is loaded

var lore_texts: Array[String] = [
	"[center][i]En el límite entre la memoria y el olvido,\nuna autopista azul se extiende infinita.[/i][/center]",
	"[center][i]Casas abandonadas. Puentes que recuerdan.\nNPCs que preguntan lo que no deberían.[/i][/center]",
	"[center][i]Protocol47 borra lo que no sirve.\nPero tú decides qué merece ser recordado.[/i][/center]",
	"[center][i]Cada carta que generes es una huella.\nCada kilómetro, una decisión.[/i][/center]",
	"[center][i]Bienvenido a CODICE AZUL.\nDonde caminar es recordar.[/i][/center]"
]

var current_lore_index: int = 0
var lore_timer: Timer
var typing_timer: Timer
var current_typing_text: String = ""
var target_typing_text: String = ""
var typing_char_index: int = 0

func _ready():
	# Conectar botones
	play_button.pressed.connect(_on_play_pressed)
	settings_button.pressed.connect(_on_settings_pressed)
	credits_button.pressed.connect(_on_credits_pressed)
	quit_button.pressed.connect(_on_quit_pressed)

	# Configurar timer de lore
	lore_timer = Timer.new()
	lore_timer.wait_time = 4.0
	lore_timer.one_shot = false
	lore_timer.timeout.connect(_cycle_lore_text)
	add_child(lore_timer)

	# Configurar timer de typing
	typing_timer = Timer.new()
	typing_timer.wait_time = 0.03
	typing_timer.one_shot = false
	typing_timer.timeout.connect(_type_next_char)
	add_child(typing_timer)

	# Mostrar primer texto de lore
	_start_typing_text(lore_texts[0])
	lore_timer.start()

	# Reproducir música de menú (si existe)
	if AudioManager.has_method("play_music"):
		AudioManager.play_music("menu_theme")

	# Mostrar cursor
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	# Focus en botón de jugar
	play_button.grab_focus()

	# Configurar tooltips
	_setup_tooltips()

	# Cargar estado de primer inicio para tutorial
	_check_first_time_player()

func _check_first_time_player():
	"""
	Verifica si es la primera vez que el jugador abre el juego
	"""
	var save_data = PlayerDataManager.load_game()
	if save_data.is_empty() or not save_data.has("has_played_before"):
		# Primera vez - mostrar tutorial al empezar
		PlayerDataManager.save_data["has_played_before"] = false
		PlayerDataManager.save_game()

func _start_typing_text(text: String):
	"""
	Inicia el efecto de typing para un texto
	"""
	target_typing_text = text
	typing_char_index = 0
	current_typing_text = ""
	lore_text.text = ""
	typing_timer.start()

func _type_next_char():
	"""
	Añade el siguiente carácter al texto
	"""
	if typing_char_index < target_typing_text.length():
		# Extraer el siguiente carácter (o tag BBCode completo)
		var char = target_typing_text[typing_char_index]

		# Si es un tag BBCode, extraer todo el tag
		if char == "[":
			var end_bracket = target_typing_text.find("]", typing_char_index)
			if end_bracket != -1:
				current_typing_text += target_typing_text.substr(typing_char_index, end_bracket - typing_char_index + 1)
				typing_char_index = end_bracket + 1
			else:
				current_typing_text += char
				typing_char_index += 1
		else:
			current_typing_text += char
			typing_char_index += 1

		lore_text.text = current_typing_text

		# Sonido de typing (muy sutil)
		if typing_char_index % 3 == 0:  # Cada 3 caracteres
			AudioManager.play_ui_sound("button_click", -20.0, 2.0)
	else:
		typing_timer.stop()

func _cycle_lore_text():
	"""
	Cambia al siguiente texto de lore
	"""
	current_lore_index = (current_lore_index + 1) % lore_texts.size()
	_start_typing_text(lore_texts[current_lore_index])

func _on_play_pressed():
	"""
	Inicia el juego
	"""
	AudioManager.play_ui_sound("button_click")

	# Verificar si es primera vez
	var save_data = PlayerDataManager.load_game()
	if save_data.is_empty() or not save_data.get("has_played_before", false):
		# Primera vez - mostrar tutorial primero
		_show_tutorial()
	else:
		# Juego normal
		_start_game()

func _show_tutorial():
	"""
	Muestra el tutorial para nuevos jugadores
	"""
	# Cargar escena de tutorial si no está cargada
	if not tutorial_overlay:
		var tutorial_scene = load("res://ui/TutorialOverlay.tscn")
		if tutorial_scene:
			tutorial_overlay = tutorial_scene.instantiate()
			tutorial_overlay.tutorial_completed.connect(_on_tutorial_completed)
			tutorial_overlay.tutorial_skipped.connect(_on_tutorial_completed)
			add_child(tutorial_overlay)

	if tutorial_overlay:
		tutorial_overlay.show_tutorial()
		hide_main_buttons()

func _on_tutorial_completed():
	"""
	Callback cuando el tutorial termina
	"""
	show_main_buttons()
	_start_game()

func _start_game():
	"""
	Inicia el juego cargando la escena principal
	"""
	# Fade out
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.5)
	await tween.finished

	# Cargar escena principal
	get_tree().change_scene_to_file("res://scenes/Main.tscn")

func _on_settings_pressed():
	"""
	Abre el menú de configuración
	"""
	AudioManager.play_ui_sound("button_click")

	# Cargar escena de settings si no está cargada
	if not settings_panel:
		var settings_scene = load("res://ui/SettingsMenu.tscn")
		if settings_scene:
			settings_panel = settings_scene.instantiate()
			settings_panel.back_requested.connect(_on_settings_back)
			add_child(settings_panel)

	if settings_panel:
		settings_panel.show_menu()
		hide_main_buttons()

func _on_credits_pressed():
	"""
	Abre la pantalla de créditos
	"""
	AudioManager.play_ui_sound("button_click")

	# Cargar escena de créditos si no está cargada
	if not credits_panel:
		var credits_scene = load("res://ui/CreditsScreen.tscn")
		if credits_scene:
			credits_panel = credits_scene.instantiate()
			credits_panel.back_requested.connect(_on_credits_back)
			add_child(credits_panel)

	if credits_panel:
		credits_panel.show_credits()
		hide_main_buttons()

func _on_quit_pressed():
	"""
	Sale del juego
	"""
	AudioManager.play_ui_sound("button_click")

	# Pequeño delay antes de salir
	await get_tree().create_timer(0.2).timeout
	get_tree().quit()

func _on_settings_back():
	"""
	Callback cuando se cierra el menú de configuración
	"""
	show_main_buttons()

func _on_credits_back():
	"""
	Callback cuando se cierran los créditos
	"""
	show_main_buttons()

func hide_main_buttons():
	"""
	Oculta los botones principales del menú
	"""
	$MenuContainer/ButtonsPanel.hide()
	$MenuContainer/TitleContainer.hide()
	$MenuContainer/LorePanel.hide()

func show_main_buttons():
	"""
	Muestra los botones principales del menú
	"""
	$MenuContainer/ButtonsPanel.show()
	$MenuContainer/TitleContainer.show()
	$MenuContainer/LorePanel.show()
	play_button.grab_focus()

func _setup_tooltips():
	"""
	Configura tooltips para los botones del menú
	"""
	play_button.tooltip_text = "Iniciar el juego (ENTER)"
	settings_button.tooltip_text = "Configurar audio, video y accesibilidad"
	credits_button.tooltip_text = "Ver créditos del juego"
	quit_button.tooltip_text = "Salir del juego (ESC desde menú principal)"

func _input(event):
	"""
	Manejo de input para atajos de teclado
	"""
	if event.is_action_pressed("ui_cancel"):
		# ESC para salir
		if settings_panel and settings_panel.visible:
			_on_settings_back()
			settings_panel.hide_menu()
		elif credits_panel and credits_panel.visible:
			_on_credits_back()
			credits_panel.hide_credits()
