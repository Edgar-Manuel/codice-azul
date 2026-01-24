extends BaseNPC
## Remy - El Reflejo
## Aparece en números primos y refleja acciones del jugador de hace 3 días

@export var reflection_day: int = 3  # Día de sesión que refleja

var pixelation_material: ShaderMaterial
var pixelation_tween: Tween

func _ready():
	super._ready()
	npc_id = "remy_reflection"
	npc_name = "Remy"
	dialogue_style = "echo"

	# Cargar material de pixelación
	pixelation_material = load("res://materials/pixelation_material.tres").duplicate()

	print("[Remy] El Reflejo inicializado")

func generate_dialogue() -> String:
	"""
	Remy repite acciones del jugador de hace 3 días
	"""
	var past_day = PlayerDataManager.days_since_first_launch - reflection_day

	if past_day < 0:
		return "Espero. Como tú. Aún no hay suficiente pasado para reflejar."

	var old_action = PlayerDataManager.get_action_from_day(past_day)

	if old_action and old_action.has("exploration_ratio"):
		var exploration = old_action["exploration_ratio"]
		var pause = old_action["avg_pause_duration"]

		var dialogue = "Hace %d días, tú... " % reflection_day

		if exploration > 0.7:
			dialogue += "exploraste mucho. "
		elif exploration < 0.3:
			dialogue += "apenas te moviste. "
		else:
			dialogue += "caminaste con cautela. "

		if pause > 10.0:
			dialogue += "Y te detuviste %d segundos en promedio. " % int(pause)
		else:
			dialogue += "Casi sin detenerte. "

		dialogue += "\n\nYo también. Somos el mismo archivo con diferente timestamp."

		return dialogue

	return "Hace %d días... no recuerdo. O no estabas aquí. ¿Existías ya?" % reflection_day

func on_player_proximity():
	"""
	Cuando el jugador se acerca, pixelizar la cara para mostrar la suya
	"""
	super.on_player_proximity()
	_pixelate_face()

func _pixelate_face():
	"""
	Aplica shader de pixelización para revelar la cara del jugador
	"""
	if not mesh_instance or not pixelation_material:
		return

	print("[Remy] Pixelizando cara para revelar reflejo del jugador")

	# Aplicar material de pixelación
	mesh_instance.material_override = pixelation_material

	# Animar pixelación de 0 a 1 en 2 segundos
	if pixelation_tween:
		pixelation_tween.kill()

	pixelation_tween = create_tween()
	pixelation_tween.tween_property(pixelation_material, "shader_parameter/pixelation_amount", 1.0, 2.0)
	pixelation_tween.set_ease(Tween.EASE_IN_OUT)
	pixelation_tween.set_trans(Tween.TRANS_CUBIC)
