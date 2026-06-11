extends Node3D
## BaseNPC - Clase base para todos los NPCs
## Define comportamiento común y API para NPCs especializados

class_name BaseNPC

signal dialogue_started(npc_id: String)
signal dialogue_ended(npc_id: String)
signal npc_met(npc_id: String)

@export var npc_id: String = ""
@export var npc_name: String = "NPC"
@export var dialogue_style: String = "normal"  # normal, echo, postal, cryptic
@export var can_be_deleted: bool = true  # Protocol47 puede borrarlo

var _age: int = 0  # Días de sesión desde creación
var _player_has_met: bool = false
var _dialogue_active: bool = false
var _last_interaction_time: float = 0.0

@onready var visual: Node3D = get_node_or_null("Visual")
@onready var mesh_instance: MeshInstance3D = get_node_or_null("Visual/MeshInstance3D")
@onready var area: Area3D = $Area3D

var _bob_time: float = 0.0

func _ready():
	add_to_group("npcs")
	_connect_signals()
	# Desincronizar la flotación entre NPCs
	_bob_time = randf() * TAU
	print("[BaseNPC] %s (%s) creado" % [npc_name, npc_id])

func _process(delta):
	# Flotación sutil: los habitantes del río no pisan del todo el suelo
	if visual:
		_bob_time += delta
		visual.position.y = sin(_bob_time * 1.4) * 0.06 + 0.04
		visual.rotation.y = sin(_bob_time * 0.35) * 0.10

func _connect_signals():
	"""
	Conecta señales del Area3D
	"""
	if area:
		area.body_entered.connect(_on_body_entered)
		area.body_exited.connect(_on_body_exited)

func _on_body_entered(body):
	"""
	Detecta cuando el jugador se acerca
	"""
	if body.is_in_group("player"):
		on_player_proximity()

		if not _player_has_met:
			_player_has_met = true
			if not PlayerDataManager.npcs_met.has(npc_id):
				PlayerDataManager.npcs_met.append(npc_id)
				# Registrar stat para achievements (npc_met_remy, npc_met_silas, etc.)
				PlayerDataManager.set_stat("npc_met_%s" % npc_id, true)

			# Sonido de aparición de NPC
			AudioManager.play_sfx("npc_appear")

			emit_signal("npc_met", npc_id)

func _on_body_exited(body):
	"""
	Detecta cuando el jugador se aleja
	"""
	if body.is_in_group("player"):
		on_player_leaves()

func on_player_proximity():
	"""
	Override en clases hijas para comportamiento personalizado
	"""
	print("[BaseNPC] Jugador cerca de %s" % npc_name)
	start_dialogue()

func on_player_leaves():
	"""
	Override en clases hijas
	"""
	print("[BaseNPC] Jugador se aleja de %s" % npc_name)
	end_dialogue()

func start_dialogue():
	"""
	Inicia diálogo con el NPC
	"""
	if _dialogue_active:
		return

	_dialogue_active = true
	_last_interaction_time = Time.get_unix_time_from_system()

	# Sonido de NPC hablando
	AudioManager.play_sfx("npc_speak")

	var dialogue = generate_dialogue()
	print("[%s] %s" % [npc_name, dialogue])

	emit_signal("dialogue_started", npc_id)

	# Mostrar en el UI de diálogo (subtítulos)
	get_tree().call_group("dialogue_ui", "show_dialogue", npc_name, dialogue)

func end_dialogue():
	"""
	Termina el diálogo
	"""
	if not _dialogue_active:
		return

	_dialogue_active = false
	get_tree().call_group("dialogue_ui", "hide_dialogue")
	emit_signal("dialogue_ended", npc_id)

func generate_dialogue() -> String:
	"""
	Genera diálogo del NPC
	Override en clases hijas para diálogos personalizados
	"""
	return "Hola, soy %s." % npc_name

func get_npc_id() -> String:
	"""
	Retorna el ID del NPC
	"""
	return npc_id

func get_age() -> int:
	"""
	Retorna la edad del NPC en días de sesión
	"""
	return _age

func increment_age():
	"""
	Incrementa la edad del NPC
	"""
	_age += 1

func on_letter_received(letter: Dictionary):
	"""
	Llamado cuando el NPC recibe una carta
	Override en clases hijas
	"""
	print("[BaseNPC] %s recibió carta: %s" % [npc_name, letter.get("id", "unknown")])
