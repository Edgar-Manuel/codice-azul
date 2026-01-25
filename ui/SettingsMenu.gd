extends Control
## SettingsMenu - Menú de configuración del juego

signal back_requested

@onready var master_volume_slider: HSlider = $Panel/VBoxContainer/AudioSection/MasterVolumeContainer/MasterVolumeSlider
@onready var master_volume_label: Label = $Panel/VBoxContainer/AudioSection/MasterVolumeContainer/ValueLabel
@onready var music_volume_slider: HSlider = $Panel/VBoxContainer/AudioSection/MusicVolumeContainer/MusicVolumeSlider
@onready var music_volume_label: Label = $Panel/VBoxContainer/AudioSection/MusicVolumeContainer/ValueLabel
@onready var sfx_volume_slider: HSlider = $Panel/VBoxContainer/AudioSection/SFXVolumeContainer/SFXVolumeSlider
@onready var sfx_volume_label: Label = $Panel/VBoxContainer/AudioSection/SFXVolumeContainer/ValueLabel

@onready var fullscreen_checkbox: CheckBox = $Panel/VBoxContainer/VideoSection/FullscreenContainer/FullscreenCheckbox
@onready var vsync_checkbox: CheckBox = $Panel/VBoxContainer/VideoSection/VsyncContainer/VsyncCheckbox

@onready var text_size_slider: HSlider = $Panel/VBoxContainer/AccessibilitySection/TextSizeContainer/TextSizeSlider
@onready var text_size_label: Label = $Panel/VBoxContainer/AccessibilitySection/TextSizeContainer/ValueLabel
@onready var high_contrast_checkbox: CheckBox = $Panel/VBoxContainer/AccessibilitySection/HighContrastContainer/HighContrastCheckbox

@onready var tutorial_button: Button = $Panel/VBoxContainer/ButtonsContainer/TutorialButton
@onready var back_button: Button = $Panel/VBoxContainer/ButtonsContainer/BackButton
@onready var reset_button: Button = $Panel/VBoxContainer/ButtonsContainer/ResetButton

# Confirm dialog (cargar dinámicamente)
var confirm_dialog: Control = null
# Tutorial overlay (cargar dinámicamente)
var tutorial_overlay: Control = null

# Configuración por defecto
const DEFAULT_SETTINGS = {
	"master_volume": 0.8,
	"music_volume": 0.7,
	"sfx_volume": 0.8,
	"fullscreen": false,
	"vsync": true,
	"text_size": 1.0,
	"high_contrast": false
}

var current_settings: Dictionary = {}

func _ready():
	hide()

	# Conectar señales de controles
	master_volume_slider.value_changed.connect(_on_master_volume_changed)
	music_volume_slider.value_changed.connect(_on_music_volume_changed)
	sfx_volume_slider.value_changed.connect(_on_sfx_volume_changed)

	fullscreen_checkbox.toggled.connect(_on_fullscreen_toggled)
	vsync_checkbox.toggled.connect(_on_vsync_toggled)

	text_size_slider.value_changed.connect(_on_text_size_changed)
	high_contrast_checkbox.toggled.connect(_on_high_contrast_toggled)

	tutorial_button.pressed.connect(_on_tutorial_pressed)
	back_button.pressed.connect(_on_back_pressed)
	reset_button.pressed.connect(_on_reset_pressed)

	# Configurar tooltips
	_setup_tooltips()

	# Cargar configuración guardada
	_load_settings()

func show_menu():
	"""
	Muestra el menú de configuración
	"""
	show()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	back_button.grab_focus()

func hide_menu():
	"""
	Oculta el menú de configuración
	"""
	hide()

func _load_settings():
	"""
	Carga la configuración guardada o usa valores por defecto
	"""
	var save_data = PlayerDataManager.load_game()
	current_settings = save_data.get("settings", DEFAULT_SETTINGS.duplicate())

	# Aplicar configuración a los controles
	master_volume_slider.value = current_settings.get("master_volume", DEFAULT_SETTINGS["master_volume"])
	music_volume_slider.value = current_settings.get("music_volume", DEFAULT_SETTINGS["music_volume"])
	sfx_volume_slider.value = current_settings.get("sfx_volume", DEFAULT_SETTINGS["sfx_volume"])

	fullscreen_checkbox.button_pressed = current_settings.get("fullscreen", DEFAULT_SETTINGS["fullscreen"])
	vsync_checkbox.button_pressed = current_settings.get("vsync", DEFAULT_SETTINGS["vsync"])

	text_size_slider.value = current_settings.get("text_size", DEFAULT_SETTINGS["text_size"])
	high_contrast_checkbox.button_pressed = current_settings.get("high_contrast", DEFAULT_SETTINGS["high_contrast"])

	# Aplicar configuración al juego
	_apply_settings()

func _save_settings():
	"""
	Guarda la configuración actual
	"""
	PlayerDataManager.save_data["settings"] = current_settings
	PlayerDataManager.save_game()

func _apply_settings():
	"""
	Aplica la configuración actual al juego
	"""
	# Audio
	_apply_audio_settings()

	# Video
	_apply_video_settings()

	# Accesibilidad
	_apply_accessibility_settings()

func _apply_audio_settings():
	"""
	Aplica configuración de audio
	"""
	var master_db = linear_to_db(current_settings.get("master_volume", 0.8))
	var music_db = linear_to_db(current_settings.get("music_volume", 0.7))
	var sfx_db = linear_to_db(current_settings.get("sfx_volume", 0.8))

	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Master"), master_db)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), music_db)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SFX"), sfx_db)

	# Actualizar labels
	master_volume_label.text = "%d%%" % (current_settings.get("master_volume", 0.8) * 100)
	music_volume_label.text = "%d%%" % (current_settings.get("music_volume", 0.7) * 100)
	sfx_volume_label.text = "%d%%" % (current_settings.get("sfx_volume", 0.8) * 100)

func _apply_video_settings():
	"""
	Aplica configuración de video
	"""
	# Fullscreen
	var fullscreen = current_settings.get("fullscreen", false)
	if fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)

	# VSync
	var vsync = current_settings.get("vsync", true)
	if vsync:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)
	else:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)

func _apply_accessibility_settings():
	"""
	Aplica configuración de accesibilidad
	"""
	# Text size (global scale)
	var text_size = current_settings.get("text_size", 1.0)
	text_size_label.text = "%d%%" % (text_size * 100)

	# High contrast - Aplicar a través del Theme system
	var high_contrast = current_settings.get("high_contrast", false)
	if Theme:
		Theme.set_high_contrast(high_contrast)

func _on_master_volume_changed(value: float):
	"""
	Callback cuando cambia el volumen maestro
	"""
	current_settings["master_volume"] = value
	_apply_audio_settings()
	_save_settings()

	# Reproducir sonido de prueba
	AudioManager.play_ui_sound("button_click")

func _on_music_volume_changed(value: float):
	"""
	Callback cuando cambia el volumen de música
	"""
	current_settings["music_volume"] = value
	_apply_audio_settings()
	_save_settings()

func _on_sfx_volume_changed(value: float):
	"""
	Callback cuando cambia el volumen de SFX
	"""
	current_settings["sfx_volume"] = value
	_apply_audio_settings()
	_save_settings()

	# Reproducir sonido de prueba
	AudioManager.play_ui_sound("button_click")

func _on_fullscreen_toggled(toggled: bool):
	"""
	Callback cuando se cambia el modo fullscreen
	"""
	current_settings["fullscreen"] = toggled
	_apply_video_settings()
	_save_settings()

	AudioManager.play_ui_sound("button_click")

func _on_vsync_toggled(toggled: bool):
	"""
	Callback cuando se cambia VSync
	"""
	current_settings["vsync"] = toggled
	_apply_video_settings()
	_save_settings()

	AudioManager.play_ui_sound("button_click")

func _on_text_size_changed(value: float):
	"""
	Callback cuando cambia el tamaño de texto
	"""
	current_settings["text_size"] = value
	_apply_accessibility_settings()
	_save_settings()

func _on_high_contrast_toggled(toggled: bool):
	"""
	Callback cuando se cambia el modo de alto contraste
	"""
	current_settings["high_contrast"] = toggled
	_apply_accessibility_settings()
	_save_settings()

	AudioManager.play_ui_sound("button_click")

func _on_back_pressed():
	"""
	Vuelve al menú principal
	"""
	AudioManager.play_ui_sound("button_click")
	hide_menu()
	emit_signal("back_requested")

func _on_reset_pressed():
	"""
	Resetea la configuración a valores por defecto
	"""
	AudioManager.play_ui_sound("button_click")

	# Cargar ConfirmDialog si no existe
	if not confirm_dialog:
		var confirm_scene = load("res://ui/ConfirmDialog.tscn")
		if confirm_scene:
			confirm_dialog = confirm_scene.instantiate()
			confirm_dialog.confirmed.connect(_on_reset_confirmed)
			add_child(confirm_dialog)

	if confirm_dialog:
		confirm_dialog.show_dialog(
			"¿Restaurar valores por defecto?",
			"Se perderán todos los ajustes actuales.\nEsta acción no se puede deshacer.",
			"Restaurar",
			"Cancelar"
		)

func _on_reset_confirmed():
	"""
	Usuario confirmó el reset de configuración
	"""
	current_settings = DEFAULT_SETTINGS.duplicate()
	_load_settings()
	_save_settings()

	print("[SettingsMenu] Configuración reseteada a valores por defecto")

func _on_tutorial_pressed():
	"""
	Muestra el tutorial del juego
	"""
	AudioManager.play_ui_sound("button_click")

	# Cargar tutorial overlay si no está cargado
	if not tutorial_overlay:
		var tutorial_scene = load("res://ui/TutorialOverlay.tscn")
		if tutorial_scene:
			tutorial_overlay = tutorial_scene.instantiate()
			tutorial_overlay.tutorial_completed.connect(_on_tutorial_finished)
			tutorial_overlay.tutorial_skipped.connect(_on_tutorial_finished)
			add_child(tutorial_overlay)

	if tutorial_overlay:
		tutorial_overlay.show_tutorial()
		hide_menu()

func _on_tutorial_finished():
	"""
	Callback cuando el tutorial termina desde settings
	"""
	show_menu()

func _setup_tooltips():
	"""
	Configura tooltips para todos los elementos UI
	"""
	# Audio tooltips
	master_volume_slider.tooltip_text = "Controla el volumen general del juego (afecta música y efectos)"
	music_volume_slider.tooltip_text = "Controla el volumen de la música de fondo por bioma"
	sfx_volume_slider.tooltip_text = "Controla el volumen de efectos de sonido (pasos, puertas, UI)"

	# Video tooltips
	fullscreen_checkbox.tooltip_text = "Cambia entre modo ventana y pantalla completa"
	vsync_checkbox.tooltip_text = "Sincroniza FPS con tu monitor (reduce screen tearing)"

	# Accessibility tooltips
	text_size_slider.tooltip_text = "Ajusta el tamaño global del texto (80% - 150%)"
	high_contrast_checkbox.tooltip_text = "Activa colores de alto contraste para mejor accesibilidad (WCAG AAA)"

	# Buttons tooltips
	tutorial_button.tooltip_text = "Ver de nuevo el tutorial del juego con todos los controles y mecánicas"
	back_button.tooltip_text = "Volver al menú principal (ESC)"
	reset_button.tooltip_text = "Restaurar todos los ajustes a valores por defecto (requiere confirmación)"

func _input(event):
	"""
	Manejo de input para cerrar con ESC
	"""
	if visible and event.is_action_pressed("ui_cancel"):
		_on_back_pressed()
