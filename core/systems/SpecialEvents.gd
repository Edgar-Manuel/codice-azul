class_name SpecialEvents
extends Node
## SpecialEvents - Sistema de Eventos Especiales
## Detecta y genera eventos en kilómetros importantes

signal special_event_triggered(event_type: String, km: int, data: Dictionary)

# Fibonacci sequence cache (up to km 1000)
const FIBONACCI_SEQUENCE = [
	0, 1, 1, 2, 3, 5, 8, 13, 21, 34, 55, 89, 144, 233, 377, 610, 987
]

# Track which events have been triggered
var triggered_events: Dictionary = {}  # {km: [event_types]}

func _ready():
	print("[SpecialEvents] Sistema de eventos especiales inicializado")

func check_for_special_events(km: int) -> Array:
	"""
	Verifica si un kilómetro tiene eventos especiales
	Retorna: Array de Dictionaries con eventos detectados
	"""
	var events = []

	# Evitar duplicados
	if triggered_events.has(km):
		return events  # Ya se procesaron eventos para este km

	# Verificar cada tipo de evento
	if is_prime_km(km):
		events.append(_create_event("prime_kilometer", km))

	if is_fibonacci_km(km):
		events.append(_create_event("fibonacci_kilometer", km))

	if is_power_of_two_km(km):
		events.append(_create_event("power_of_two", km))

	if is_century_mark(km):
		events.append(_create_event("century_mark", km))

	if is_perfect_square(km):
		events.append(_create_event("perfect_square", km))

	# Verificar eventos basados en hora
	var time_events = _check_time_based_events(km)
	events.append_array(time_events)

	# Marcar kilómetro como procesado
	if not events.is_empty():
		triggered_events[km] = events.map(func(e): return e["type"])
		_track_special_km_types(events)

	return events

func _track_special_km_types(events: Array):
	"""
	Cuenta cuántos TIPOS distintos de kilómetro especial ha descubierto el
	jugador (stat 'special_kms_found', usado por el logro Buscador de
	Patrones, que antes era inalcanzable porque nadie incrementaba el stat)
	"""
	const PATTERN_TYPES = ["prime_kilometer", "fibonacci_kilometer", "power_of_two", "century_mark", "perfect_square"]
	for event in events:
		var type = event["type"]
		if type in PATTERN_TYPES and not PlayerDataManager.get_stat("special_km_type_%s" % type, false):
			PlayerDataManager.set_stat("special_km_type_%s" % type, true)
			PlayerDataManager.increment_stat("special_kms_found", 1)

func _create_event(type: String, km: int) -> Dictionary:
	"""
	Crea un diccionario de evento
	"""
	var event = {
		"type": type,
		"kilometer": km,
		"timestamp": Time.get_unix_time_from_system(),
		"data": _get_event_data(type, km)
	}

	emit_signal("special_event_triggered", type, km, event["data"])
	return event

func _get_event_data(type: String, km: int) -> Dictionary:
	"""
	Genera datos específicos para cada tipo de evento
	"""
	var data = {}

	match type:
		"prime_kilometer":
			data["message"] = "Número primo alcanzado. Los lugares solitarios tienen algo especial."
			data["bonus"] = "Remy aparece"

		"fibonacci_kilometer":
			data["message"] = "Secuencia de Fibonacci. La naturaleza matemática del río se revela."
			data["bonus"] = "Patrón natural detectado"

		"power_of_two":
			data["message"] = "Potencia de 2. El código binario subyacente emerge."
			data["bonus"] = "Silas aparece"

		"century_mark":
			data["message"] = "Has alcanzado el km %d. Un logro considerable." % km
			data["bonus"] = "Milestone alcanzado"

		"perfect_square":
			data["message"] = "Cuadrado perfecto. La simetría es reconfortante."
			data["bonus"] = "Geometría perfecta"

		"midnight_walk":
			data["message"] = "Medianoche. El río no distingue día de noche."
			data["bonus"] = "Caminata nocturna"

		"dawn_arrival":
			data["message"] = "Amanecer. La primera luz toca el agua."
			data["bonus"] = "Despertar temprano"

	return data

func _check_time_based_events(km: int) -> Array:
	"""
	Verifica eventos basados en la hora actual
	"""
	var events = []
	var time_dict = Time.get_time_dict_from_system()
	var hour = time_dict["hour"]

	# Medianoche (00:00)
	if hour == 0:
		events.append(_create_event("midnight_walk", km))

	# Amanecer (05:00 - 07:00)
	if hour >= 5 and hour <= 7:
		events.append(_create_event("dawn_arrival", km))

	return events

func is_prime_km(km: int) -> bool:
	"""
	Verifica si el kilómetro es un número primo
	"""
	if km < 2:
		return false
	if km == 2:
		return true
	if km % 2 == 0:
		return false

	var i = 3
	while i * i <= km:
		if km % i == 0:
			return false
		i += 2

	return true

func is_fibonacci_km(km: int) -> bool:
	"""
	Verifica si el kilómetro está en la secuencia de Fibonacci
	"""
	return km in FIBONACCI_SEQUENCE

func is_power_of_two_km(km: int) -> bool:
	"""
	Verifica si el kilómetro es potencia de 2
	"""
	if km <= 0:
		return false
	return (km & (km - 1)) == 0

func is_century_mark(km: int) -> bool:
	"""
	Verifica si el kilómetro es múltiplo de 100
	"""
	return km > 0 and km % 100 == 0

func is_perfect_square(km: int) -> bool:
	"""
	Verifica si el kilómetro es un cuadrado perfecto
	"""
	if km < 0:
		return false
	var sqrt_km = int(sqrt(km))
	return sqrt_km * sqrt_km == km

func generate_event_letter(event: Dictionary) -> void:
	"""
	Genera una carta basada en un evento especial
	"""
	var letter_system = get_node_or_null("/root/Main/LetterSystem")
	if not letter_system:
		return

	var action = {
		"type": event["type"],
		"kilometer": event["kilometer"],
		"event_data": event["data"],
		"timestamp": event["timestamp"]
	}

	letter_system.register_action(action)
	print("[SpecialEvents] Carta generada para evento: %s en km %d" % [event["type"], event["kilometer"]])

func get_event_summary(km: int) -> String:
	"""
	Retorna un resumen de eventos especiales para un kilómetro
	"""
	var summary_parts = []

	if is_prime_km(km):
		summary_parts.append("Primo")
	if is_fibonacci_km(km):
		summary_parts.append("Fibonacci")
	if is_power_of_two_km(km):
		summary_parts.append("2^n")
	if is_perfect_square(km):
		summary_parts.append("n²")
	if is_century_mark(km):
		summary_parts.append("Centenario")

	if summary_parts.is_empty():
		return ""

	return " | ".join(summary_parts)

func get_all_triggered_events() -> Dictionary:
	"""
	Retorna todos los eventos que han sido activados
	"""
	return triggered_events.duplicate()

func clear_event_history():
	"""
	Limpia el historial de eventos
	"""
	triggered_events.clear()
	print("[SpecialEvents] Historial de eventos limpiado")

func get_next_special_km(current_km: int, max_search: int = 50) -> int:
	"""
	Encuentra el próximo kilómetro especial SIN disparar sus eventos
	(antes usaba check_for_special_events, que los marcaba como procesados
	y generaba cartas por adelantado)
	"""
	for km in range(current_km + 1, current_km + max_search):
		if not get_event_summary(km).is_empty():
			return km

	return -1  # No encontrado en rango
