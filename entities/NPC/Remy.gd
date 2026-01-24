extends BaseNPC
## Remy - El Reflejo
## Aparece en números primos y refleja acciones del jugador de hace 3 días

@export var reflection_day: int = 3  # Día de sesión que refleja

func _ready():
	super._ready()
	npc_id = "remy_reflection"
	npc_name = "Remy"
	dialogue_style = "echo"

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
	if mesh_instance and mesh_instance.material_override:
		# TODO: Aplicar shader de pixelización
		print("[Remy] Pixelizando cara para revelar reflejo del jugador")

		# Por ahora, solo cambiar color a más brillante
		var mat = mesh_instance.material_override as StandardMaterial3D
		if mat:
			mat.emission_enabled = true
			mat.emission = Color(0.5, 0.5, 1.0)
			mat.emission_energy = 0.5
