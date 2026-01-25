extends Control
## CreditsScreen - Pantalla de créditos del juego

signal back_requested

@onready var credits_text: RichTextLabel = $Panel/ScrollContainer/CreditsText
@onready var back_button: Button = $Panel/BackButton
@onready var scroll_container: ScrollContainer = $Panel/ScrollContainer

var auto_scroll_speed: float = 30.0  # Pixels per second
var is_auto_scrolling: bool = false
var scroll_timer: Timer

func _ready():
	hide()

	# Conectar botón
	back_button.pressed.connect(_on_back_pressed)

	# Configurar timer de auto-scroll
	scroll_timer = Timer.new()
	scroll_timer.wait_time = 0.016  # ~60 FPS
	scroll_timer.one_shot = false
	scroll_timer.timeout.connect(_auto_scroll_step)
	add_child(scroll_timer)

	# Generar contenido de créditos
	_generate_credits_content()

func show_credits():
	"""
	Muestra la pantalla de créditos
	"""
	show()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	back_button.grab_focus()

	# Resetear scroll
	scroll_container.scroll_vertical = 0
	is_auto_scrolling = true
	scroll_timer.start()

func hide_credits():
	"""
	Oculta la pantalla de créditos
	"""
	hide()
	is_auto_scrolling = false
	scroll_timer.stop()

func _generate_credits_content():
	"""
	Genera el contenido de los créditos en formato BBCode
	"""
	var content = """[center]
[font_size=48][color=#B0D0FF]CODICE AZUL[/color][/font_size]

[font_size=24][i]Un juego para enviarte cartas a ti mismo[/i][/font_size]

[font_size=18]v0.1.0-prealpha[/font_size]

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

[font_size=32][color=#B0D0FF]CONCEPTO Y DISEÑO[/color][/font_size]

[font_size=20]
Edgar Manuel
[i]Creador Original[/i]
[/font_size]

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

[font_size=32][color=#B0D0FF]DESARROLLO[/color][/font_size]

[font_size=20]
Edgar Manuel
[i]Programación Principal[/i]

Claude (Anthropic)
[i]Asistencia en Desarrollo[/i]
[/font_size]

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

[font_size=32][color=#B0D0FF]NARRATIVA[/color][/font_size]

[font_size=20]
Sistema de Cartas
[i]100+ plantillas de cartas poéticas[/i]

NPCs
[i]Remy, Mara, Silas[/i]
[i]Personajes que cuestionan la memoria[/i]

Protocol47
[i]El antagonista invisible[/i]
[/font_size]

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

[font_size=32][color=#B0D0FF]SISTEMAS[/color][/font_size]

[font_size=20]
Generación Procedural
[i]Autopista infinita basada en seeds[/i]

Exportación/Importación
[i]Casas Doradas compartibles via QR[/i]

Eventos Especiales
[i]Kilómetros primos, Fibonacci, potencias de 2[/i]

Sistema de Logros
[i]35 achievements en 9 categorías[/i]
[/font_size]

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

[font_size=32][color=#B0D0FF]TECNOLOGÍA[/color][/font_size]

[font_size=20]
Motor de Juego
[i]Godot Engine 4.2.1[/i]

Lenguaje
[i]GDScript[/i]

Renderizado
[i]Godot Mobile Renderer[/i]

Audio
[i]Godot AudioServer[/i]
[/font_size]

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

[font_size=32][color=#B0D0FF]AUDIO[/color][/font_size]

[font_size=20]
Música
[i]Placeholders - A reemplazar[/i]

Efectos de Sonido
[i]Placeholders - A reemplazar[/i]

Diseño de Audio
[i]Edgar Manuel[/i]
[/font_size]

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

[font_size=32][color=#B0D0FF]AGRADECIMIENTOS ESPECIALES[/color][/font_size]

[font_size=20]
A todos los jugadores
[i]Que se atreven a caminar por autopistas infinitas[/i]

A la comunidad de Godot
[i]Por crear herramientas libres y poderosas[/i]

A los que olvidan
[i]Y a los que recuerdan[/i]
[/font_size]

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

[font_size=32][color=#B0D0FF]FILOSOFÍA DEL PROYECTO[/color][/font_size]

[font_size=18][i]
"En un mundo que borra constantemente,
cada acto de recordar es resistencia.

CODICE AZUL no es solo un juego.
Es un experimento sobre la memoria digital,
sobre qué elegimos preservar,
y sobre el peso emocional de lo que dejamos atrás.

Protocol47 representa la entropía,
el olvido inevitable.
Pero tú, jugador, eres la memoria.

Cada carta que generas,
cada casa que guardas,
cada decisión de override,
es un acto de preservación.

Este es un juego sobre caminar,
pero también sobre detenerse.
Sobre avanzar,
pero también sobre mirar atrás.

Gracias por jugar.
Gracias por recordar."
[/i][/font_size]

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

[font_size=24][color=#B0D0FF]
© 2025 Edgar Manuel
CODICE AZUL
[/color][/font_size]

[font_size=16]
Hecho con [color=#FF6B6B]♥[/color] y Godot Engine
[/font_size]


[font_size=12][color=#606060]
Presiona ESC o haz clic en "Volver" para regresar
[/color][/font_size]
[/center]"""

	credits_text.text = content

func _auto_scroll_step():
	"""
	Step de auto-scroll
	"""
	if not is_auto_scrolling:
		return

	var scroll_delta = auto_scroll_speed * scroll_timer.wait_time
	scroll_container.scroll_vertical += int(scroll_delta)

	# Si llegó al final, resetear
	var max_scroll = scroll_container.get_v_scroll_bar().max_value
	if scroll_container.scroll_vertical >= max_scroll:
		await get_tree().create_timer(2.0).timeout
		scroll_container.scroll_vertical = 0

func _on_back_pressed():
	"""
	Vuelve al menú principal
	"""
	AudioManager.play_ui_sound("button_click")
	hide_credits()
	emit_signal("back_requested")

func _input(event):
	"""
	Manejo de input
	"""
	if not visible:
		return

	# ESC para volver
	if event.is_action_pressed("ui_cancel"):
		_on_back_pressed()

	# Pausar auto-scroll con cualquier tecla o movimiento de mouse
	if event is InputEventKey or event is InputEventMouseMotion:
		if event is InputEventMouseMotion:
			# Solo pausar si el mouse se mueve significativamente
			if event.relative.length() > 5.0:
				is_auto_scrolling = false
		else:
			is_auto_scrolling = false

	# Reanudar auto-scroll con SPACE
	if event is InputEventKey and event.pressed and event.keycode == KEY_SPACE:
		is_auto_scrolling = not is_auto_scrolling
