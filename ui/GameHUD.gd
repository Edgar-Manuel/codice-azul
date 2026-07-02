extends Control
## GameHUD - Head-Up Display principal
## Muestra información básica: km, bioma, stats

@onready var km_label: Label = $MarginContainer/VBoxContainer/KmLabel
@onready var biome_label: Label = $MarginContainer/VBoxContainer/BiomeLabel
@onready var stats_label: Label = $MarginContainer/VBoxContainer/StatsLabel
@onready var hint_label: Label = $MarginContainer/VBoxContainer/HintLabel

var current_km: int = 0
var current_biome: String = ""

func _ready():
	# Conectar con RiverGenerator
	RiverGenerator.biome_changed.connect(_on_biome_changed)

	print("[GameHUD] HUD inicializado")

func _process(_delta):
	# Actualizar km en tiempo real
	current_km = PlayerDataManager.current_km
	km_label.text = "km %d" % current_km

	# Actualizar stats
	_update_stats()

func _update_stats():
	"""
	Actualiza estadísticas mostradas
	"""
	var playtime_mins = int(PlayerDataManager.playtime_seconds / 60)
	var hours = playtime_mins / 60
	var mins = playtime_mins % 60

	stats_label.text = "Puentes: %d | Casas: %d | Tiempo: %02d:%02d" % [
		PlayerDataManager.bridges_crossed,
		PlayerDataManager.houses_unlocked,
		hours,
		mins
	]

func _on_biome_changed(biome_name: String, km: int):
	"""
	Actualiza el nombre del bioma
	"""
	set_biome_name(biome_name)

	# Mostrar hint temporal
	_show_hint("Entraste a: %s" % biome_name, 3.0)

func set_biome_name(biome_name: String):
	"""
	Fija el nombre del bioma sin hint (usado por Main para el bioma inicial:
	antes el label quedaba vacío hasta el primer cambio de bioma, en el km 47)
	"""
	current_biome = biome_name
	biome_label.text = biome_name

var _hint_tween: Tween = null

func _show_hint(text: String, duration: float = 2.0):
	"""
	Muestra un hint temporal
	"""
	hint_label.text = text
	hint_label.modulate.a = 1.0

	# Matar el tween anterior: si llegaban dos hints seguidos, el fade
	# del primero seguía activo y hacía parpadear el segundo
	if _hint_tween and _hint_tween.is_valid():
		_hint_tween.kill()

	_hint_tween = create_tween()
	_hint_tween.tween_interval(duration)
	_hint_tween.tween_property(hint_label, "modulate:a", 0.0, 0.5)

func show_notification(text: String, duration: float = 2.0):
	"""
	Muestra una notificación personalizada
	"""
	_show_hint(text, duration)
