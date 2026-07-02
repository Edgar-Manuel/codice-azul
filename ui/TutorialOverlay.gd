extends Control
## TutorialOverlay - Sistema de tutorial paso a paso

signal tutorial_completed
signal tutorial_skipped

@onready var tutorial_panel: PanelContainer = $TutorialPanel
@onready var step_title: Label = $TutorialPanel/VBoxContainer/StepTitle
@onready var step_description: RichTextLabel = $TutorialPanel/VBoxContainer/StepDescription
@onready var step_counter: Label = $TutorialPanel/VBoxContainer/StepCounter
@onready var next_button: Button = $TutorialPanel/VBoxContainer/ButtonsContainer/NextButton
@onready var skip_button: Button = $TutorialPanel/VBoxContainer/ButtonsContainer/SkipButton
@onready var prev_button: Button = $TutorialPanel/VBoxContainer/ButtonsContainer/PrevButton

var current_step: int = 0
var tutorial_steps: Array[Dictionary] = []

func _ready():
	hide()

	# Conectar botones
	next_button.pressed.connect(_on_next_pressed)
	skip_button.pressed.connect(_on_skip_pressed)
	prev_button.pressed.connect(_on_prev_pressed)

	# Definir pasos del tutorial
	_define_tutorial_steps()

func _define_tutorial_steps():
	"""
	Define los pasos del tutorial
	"""
	tutorial_steps = [
		{
			"title": "Bienvenido a CODICE AZUL",
			"description": """[center]Este es un juego sobre [color=#B0D0FF]caminar[/color], [color=#B0D0FF]recordar[/color], y [color=#B0D0FF]escribirte cartas a ti mismo[/color].

No hay enemigos. No hay game over.
Solo una autopista azul infinita y las decisiones que tomes sobre qué merece ser recordado.[/center]"""
		},
		{
			"title": "Controles Básicos",
			"description": """[center][color=#FFD700]MOVIMIENTO[/color]
[b]W A S D[/b] o [b]Flechas[/b]: Mover al jugador
[b]Mouse[/b]: Controlar la cámara
[b]Shift[/b]: Correr
[b]ESC[/b]: Menú de pausa
[b]F5[/b]: Guardar partida

El juego avanza mientras caminas hacia adelante.
Cada 10 metros = 1 kilómetro en el HUD.[/center]"""
		},
		{
			"title": "Sistema de Cartas",
			"description": """[center]Mientras caminas, el juego [color=#B0D0FF]genera cartas automáticamente[/color] basadas en tus acciones:
• Cruzar puentes
• Descubrir casas
• Hablar con NPCs
• Alcanzar kilómetros especiales

Las cartas [color=#FFD700]aparecen en pantalla automáticamente[/color]
con efecto de máquina de escribir.
Puedes cerrarlas (ESC) o saltarte la animación (Espacio).

Cada carta es única y poética.[/center]"""
		},
		{
			"title": "Protocol47 - El Olvido",
			"description": """[center][color=#FF6B6B]Protocol47[/color] es el sistema que [b]borra las casas azules[/b] que encuentras.

Cada cierto tiempo, Protocol47 selecciona una casa al azar y la elimina.
Esto es inevitable. Es la entropía del mundo.

[color=#FFD700]Pero tú puedes resistir.[/color]

Aprenderás cómo en los siguientes pasos.[/center]"""
		},
		{
			"title": "Terminal y Save Override",
			"description": """[center]La [color=#B0D0FF]Terminal de Protocol47[/color] está siempre visible.
[b]F1[/b] la minimiza/expande y [b]~[/b] enfoca la línea de comandos.

Comandos disponibles:
• [b]save[/b]: Forzar guardado manual
• [b]status[/b] / [b]stats[/b]: Ver estadísticas
• [b]override <id>[/b]: Intentar salvar una entidad marcada
• [b]help[/b]: Ver lista completa de comandos

Cuando Protocol47 marca una casa para borrado, usa [color=#FFD700]override[/color] para intentar protegerla.
Tu [color=#FF6B6B]afinidad con Protocol47[/color] influye en la probabilidad de éxito.[/center]"""
		},
		{
			"title": "NPCs - Los Habitantes del Río",
			"description": """[center]En tu camino encontrarás NPCs:

[color=#FFD700]Remy[/color] - El Reflejo
Aparece en kilómetros primos
Refleja lo que hiciste hace 3 días

[color=#B0D0FF]Mara[/color] - La Carta Anónima
Aparece tras pausas largas, cada 100 km
Entrega cartas de otros carteros (pulsa E para recibirlas)

[color=#C0C0C0]Silas[/color] - El Puente que Habla
Aparece en potencias de 2
Mide el peso emocional de tu viaje

Acércate a ellos para interactuar.[/center]"""
		},
		{
			"title": "Casas Doradas - Exportar e Importar",
			"description": """[center]Puedes [color=#FFD700]exportar casas[/color] que descubras:

Presiona [b]P[/b] cerca de una casa para exportarla.
Se generará un [color=#B0D0FF]código QR en formato texto[/color] que puedes compartir.

Las casas exportadas se vuelven [color=#FFD700]DORADAS[/color] y son [b]inmunes a Protocol47[/b].

Presiona [b]I[/b] para importar casas de otros jugadores.
Las casas importadas también aparecen doradas en tu río.[/center]"""
		},
		{
			"title": "Objetivos y Logros",
			"description": """[center]El juego rastrea [color=#FFD700]25 logros[/color] en categorías como:
• Exploración y distancia
• Puentes y casas
• Cartas generadas
• Resistencia a Protocol47
• Tiempo de juego y NPCs
• Eventos especiales

No hay presión. Los logros se desbloquean naturalmente mientras juegas.

Revisa tus estadísticas con el comando [b]stats[/b] de la terminal.[/center]"""
		},
		{
			"title": "Filosofía del Juego",
			"description": """[center][i]"Caminar es recordar.
Recordar es resistir."[/i]

CODICE AZUL es un juego sobre [color=#B0D0FF]memoria digital[/color] y [color=#B0D0FF]decisiones[/color].

No hay forma "correcta" de jugar:
• Puedes caminar sin parar
• Puedes detenerte en cada casa
• Puedes usar Save Override en todo
• Puedes dejar que Protocol47 borre libremente

[color=#FFD700]Cada decisión cuenta.
Cada carta es un registro.
Cada kilómetro es tuyo.[/color]

¡Disfruta el viaje![/center]"""
		},
		{
			"title": "¡Listo para Empezar!",
			"description": """[center][color=#FFD700]El tutorial ha terminado.[/color]

Puedes revisar esta información en cualquier momento desde:
• Menú Principal → [i]Ajustes[/i] → [i]Ver Tutorial[/i]
• En partida: [b]F12[/b] muestra los atajos de teclado

[b]Consejo final:[/b]
No tengas prisa. Este juego se disfruta [i]caminando[/i], no corriendo.

[color=#B0D0FF]Presiona "Comenzar" para iniciar tu viaje.[/color][/center]"""
		}
	]

func show_tutorial():
	"""
	Muestra el tutorial desde el principio
	"""
	current_step = 0
	show()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_update_step_display()

func hide_tutorial():
	"""
	Oculta el tutorial
	"""
	hide()

func _update_step_display():
	"""
	Actualiza la UI con el paso actual
	"""
	if current_step < 0 or current_step >= tutorial_steps.size():
		return

	var step = tutorial_steps[current_step]

	step_title.text = step["title"]
	step_description.text = step["description"]
	step_counter.text = "Paso %d de %d" % [current_step + 1, tutorial_steps.size()]

	# Actualizar estado de botones
	prev_button.disabled = (current_step == 0)

	# Último paso: cambiar texto del botón
	if current_step == tutorial_steps.size() - 1:
		next_button.text = "Comenzar Juego"
	else:
		next_button.text = "Siguiente →"

	# Focus en botón siguiente
	next_button.grab_focus()

func _on_next_pressed():
	"""
	Avanza al siguiente paso
	"""
	AudioManager.play_ui_sound("button_click")

	if current_step < tutorial_steps.size() - 1:
		current_step += 1
		_update_step_display()
	else:
		# Último paso: completar tutorial
		_complete_tutorial()

func _on_prev_pressed():
	"""
	Retrocede al paso anterior
	"""
	AudioManager.play_ui_sound("button_click")

	if current_step > 0:
		current_step -= 1
		_update_step_display()

func _on_skip_pressed():
	"""
	Salta el tutorial
	"""
	AudioManager.play_ui_sound("button_click")

	# Emitir SOLO tutorial_skipped: antes se emitían skipped Y completed,
	# y quien conectara ambos (MainMenu) arrancaba el juego dos veces
	_complete_tutorial(false)
	emit_signal("tutorial_skipped")

func _complete_tutorial(emit_completed: bool = true):
	"""
	Marca el tutorial como completado
	"""
	# Marcar en save data
	PlayerDataManager.save_data["tutorial_completed"] = true
	PlayerDataManager.save_data["has_played_before"] = true
	PlayerDataManager.save_game()

	hide_tutorial()
	if emit_completed:
		emit_signal("tutorial_completed")

func _input(event):
	"""
	Manejo de input para navegación con teclado
	"""
	if not visible:
		return

	if event.is_action_pressed("ui_accept"):
		_on_next_pressed()
	elif event.is_action_pressed("ui_cancel"):
		if current_step > 0:
			_on_prev_pressed()
		else:
			_on_skip_pressed()
