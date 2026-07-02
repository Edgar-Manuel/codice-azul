extends Node
## AudioManager - Sistema centralizado de audio
## Gestiona música ambiental, efectos de sonido y transiciones

signal music_changed(track_name: String)
signal volume_changed(bus_name: String, volume: float)

# Audio buses
const BUS_MASTER = "Master"
const BUS_MUSIC = "Music"
const BUS_SFX = "SFX"
const BUS_UI = "UI"
const BUS_AMBIENT = "Ambient"

# Music tracks por bioma (y pantallas)
var music_tracks = {
	"menu_theme": "res://audio/music/menu_theme.ogg",
	"Delta de los Primeros Pasos": "res://audio/music/delta_hopeful.ogg",
	"Cataratas del Silencio": "res://audio/music/waterfalls_silent.ogg",
	"Pantano de las Cartas Sin Enviar": "res://audio/music/swamp_regretful.ogg",
	"Isla del Debug": "res://audio/music/debug_glitch.ogg",
	"Presa Protocolo 47": "res://audio/music/dam_threatening.ogg"
}

# Sound effects
var sfx_library = {
	# UI sounds
	"typing": "res://audio/sfx/typing.wav",
	"letter_open": "res://audio/sfx/letter_open.wav",
	"letter_close": "res://audio/sfx/letter_close.wav",
	"button_click": "res://audio/sfx/button_click.wav",

	# Protocol47 sounds
	"glitch": "res://audio/sfx/glitch.wav",
	"deletion": "res://audio/sfx/deletion.wav",
	"warning": "res://audio/sfx/warning.wav",
	"override_success": "res://audio/sfx/override_success.wav",
	"override_fail": "res://audio/sfx/override_fail.wav",

	# World sounds
	"footstep_grass": "res://audio/sfx/footstep_grass.wav",
	"footstep_wood": "res://audio/sfx/footstep_wood.wav",
	"water_ambient": "res://audio/sfx/water_ambient.wav",
	"bridge_cross": "res://audio/sfx/bridge_cross.wav",
	"door_open": "res://audio/sfx/door_open.wav",

	# NPC sounds
	"npc_appear": "res://audio/sfx/npc_appear.wav",
	"npc_speak": "res://audio/sfx/npc_speak.wav"
}

# Audio players
@onready var music_player: AudioStreamPlayer = $MusicPlayer
@onready var ambient_player: AudioStreamPlayer = $AmbientPlayer
@onready var sfx_pool: Node = $SFXPool
@onready var ui_pool: Node = $UIPool

var current_music_track: String = ""
var music_transition_duration: float = 2.0
var is_transitioning: bool = false

# Volume settings (0.0 a 1.0)
var master_volume: float = 1.0
var music_volume: float = 0.7
var sfx_volume: float = 0.8
var ui_volume: float = 0.6
var ambient_volume: float = 0.5

func _ready():
	# El audio sigue sonando con el juego en pausa (menú de pausa)
	process_mode = Node.PROCESS_MODE_ALWAYS

	_setup_audio_buses()
	_create_audio_pools()
	_load_settings()

	print("[AudioManager] Sistema de audio inicializado")

func _setup_audio_buses():
	"""
	Configura los buses de audio
	"""
	# En Godot 4.2, los buses se configuran en el editor
	# Aquí solo ajustamos volúmenes
	_set_bus_volume(BUS_MASTER, master_volume)
	_set_bus_volume(BUS_MUSIC, music_volume)
	_set_bus_volume(BUS_SFX, sfx_volume)
	_set_bus_volume(BUS_UI, ui_volume)
	_set_bus_volume(BUS_AMBIENT, ambient_volume)

func _create_audio_pools():
	"""
	Crea pools de AudioStreamPlayers para SFX y UI
	"""
	# Pool de SFX (10 players)
	for i in 10:
		var player = AudioStreamPlayer.new()
		player.name = "SFX_%d" % i
		player.bus = BUS_SFX
		sfx_pool.add_child(player)

	# Pool de UI (5 players)
	for i in 5:
		var player = AudioStreamPlayer.new()
		player.name = "UI_%d" % i
		player.bus = BUS_UI
		ui_pool.add_child(player)

func _load_settings():
	"""
	Carga configuración de audio guardada
	"""
	if FileAccess.file_exists("user://audio_settings.save"):
		var file = FileAccess.open("user://audio_settings.save", FileAccess.READ)
		if file:
			var data = JSON.parse_string(file.get_as_text())
			file.close()

			if data:
				master_volume = data.get("master_volume", 1.0)
				music_volume = data.get("music_volume", 0.7)
				sfx_volume = data.get("sfx_volume", 0.8)
				ui_volume = data.get("ui_volume", 0.6)
				ambient_volume = data.get("ambient_volume", 0.5)

				_setup_audio_buses()

func save_settings():
	"""
	Guarda configuración de audio
	"""
	var data = {
		"master_volume": master_volume,
		"music_volume": music_volume,
		"sfx_volume": sfx_volume,
		"ui_volume": ui_volume,
		"ambient_volume": ambient_volume
	}

	var file = FileAccess.open("user://audio_settings.save", FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data))
		file.close()

func play_music(biome_name: String, fade_in: bool = true):
	"""
	Reproduce música según el bioma
	"""
	if biome_name == current_music_track and music_player.playing:
		return

	var track_path = music_tracks.get(biome_name, "")
	if track_path.is_empty():
		print("[AudioManager] No hay música para bioma: %s" % biome_name)
		return

	# Verificar si el archivo existe
	if not FileAccess.file_exists(track_path):
		print("[AudioManager] Archivo de música no encontrado: %s (placeholder activo)" % track_path)
		current_music_track = biome_name
		emit_signal("music_changed", biome_name)
		return

	# Cargar el archivo de audio
	var audio_stream = load(track_path)
	if not audio_stream:
		print("[AudioManager] Error al cargar música: %s" % track_path)
		return

	print("[AudioManager] Reproduciendo música: %s" % biome_name)

	if fade_in and music_player.playing:
		_fade_to_track(track_path, biome_name)
	else:
		music_player.stream = audio_stream
		music_player.play()
		current_music_track = biome_name
		emit_signal("music_changed", biome_name)

func _fade_to_track(track_path: String, track_name: String):
	"""
	Transición suave entre tracks
	"""
	if is_transitioning:
		return

	is_transitioning = true

	# Fade out actual
	var tween = create_tween()
	tween.tween_property(music_player, "volume_db", -80, music_transition_duration)
	tween.finished.connect(func():
		# Cargar nuevo track
		if FileAccess.file_exists(track_path):
			var audio_stream = load(track_path)
			if audio_stream:
				music_player.stream = audio_stream
				music_player.play()

				# Fade in nuevo track
				music_player.volume_db = -80
				var fade_in_tween = create_tween()
				fade_in_tween.tween_property(music_player, "volume_db", linear_to_db(music_volume), music_transition_duration)

		current_music_track = track_name
		is_transitioning = false
		emit_signal("music_changed", track_name)
	)

func stop_music(fade_out: bool = true):
	"""
	Detiene la música
	"""
	if fade_out:
		var tween = create_tween()
		tween.tween_property(music_player, "volume_db", -80, music_transition_duration)
		tween.finished.connect(func():
			music_player.stop()
			current_music_track = ""
		)
	else:
		music_player.stop()
		current_music_track = ""

func play_sfx(sfx_name: String, pitch_variation: float = 0.0, volume_db: float = 0.0):
	"""
	Reproduce un efecto de sonido.
	pitch_variation se acota a [0, 0.5]: varios llamadores pasaban valores
	de 1.5-3.0 que producían pitch <= 0 (inválido) o sonidos absurdos.
	"""
	pitch_variation = clampf(pitch_variation, 0.0, 0.5)
	var sfx_path = sfx_library.get(sfx_name, "")
	if sfx_path.is_empty():
		print("[AudioManager] SFX no encontrado en biblioteca: %s" % sfx_name)
		return

	# Verificar si el archivo existe
	if not FileAccess.file_exists(sfx_path):
		# No hacer print cada vez, solo la primera vez sería ideal
		# Para no spam el console en producción
		return

	# Buscar player disponible en el pool
	var player = _get_available_player(sfx_pool)
	if player:
		# Cargar y reproducir audio real
		var audio_stream = load(sfx_path)
		if audio_stream:
			player.stream = audio_stream
			player.volume_db = volume_db
			# Clamp: con variaciones grandes el pitch podía ser <= 0,
			# lo que es inválido para el motor de audio
			player.pitch_scale = maxf(0.1, 1.0 + randf_range(-pitch_variation, pitch_variation))
			player.play()
		else:
			print("[AudioManager] Error al cargar SFX: %s" % sfx_path)

func play_ui_sound(sfx_name: String, volume_db: float = 0.0, pitch_variation: float = 0.0):
	"""
	Reproduce sonido de UI
	"""
	play_sfx(sfx_name, pitch_variation, volume_db)

func play_ambient(ambient_name: String, loop: bool = true):
	"""
	Reproduce sonido ambiental (agua, viento, etc.)
	"""
	var ambient_path = ""
	
	# Mapear nombre a archivo
	match ambient_name:
		"water", "river":
			ambient_path = "res://audio/sfx/water_ambient.wav"
		_:
			ambient_path = "res://audio/sfx/%s.wav" % ambient_name
	
	# Verificar si el archivo existe
	if not FileAccess.file_exists(ambient_path):
		print("[AudioManager] Ambient no encontrado: %s" % ambient_path)
		return
	
	# Cargar y reproducir
	var audio_stream = load(ambient_path)
	if audio_stream and ambient_player:
		ambient_player.stream = audio_stream
		# Configurar loop: OGG/MP3 exponen 'loop', WAV usa 'loop_mode'
		# (has_method("set_loop") siempre era false y el ambiente no loopeaba)
		if "loop" in audio_stream:
			audio_stream.loop = loop
		elif audio_stream is AudioStreamWAV:
			if loop:
				audio_stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
				var bytes_per_sample = 2 if audio_stream.format == AudioStreamWAV.FORMAT_16_BITS else 1
				var channels = 2 if audio_stream.stereo else 1
				audio_stream.loop_begin = 0
				audio_stream.loop_end = audio_stream.data.size() / (bytes_per_sample * channels)
			else:
				audio_stream.loop_mode = AudioStreamWAV.LOOP_DISABLED
		ambient_player.volume_db = linear_to_db(ambient_volume)
		ambient_player.play()
		print("[AudioManager] Ambient iniciado: %s (loop: %s)" % [ambient_name, loop])

func stop_ambient(fade_out: bool = true):
	"""
	Detiene el sonido ambiental
	"""
	if not ambient_player or not ambient_player.playing:
		return
	
	if fade_out:
		var tween = create_tween()
		tween.tween_property(ambient_player, "volume_db", -80, 1.0)
		tween.finished.connect(func(): ambient_player.stop())
	else:
		ambient_player.stop()

func set_ambient_volume(volume: float):
	"""
	Ajusta volumen de ambiente (0.0 a 1.0)
	"""
	ambient_volume = clamp(volume, 0.0, 1.0)
	if ambient_player:
		ambient_player.volume_db = linear_to_db(ambient_volume)

func _get_available_player(pool: Node) -> AudioStreamPlayer:
	"""
	Obtiene un AudioStreamPlayer disponible del pool
	"""
	for child in pool.get_children():
		if child is AudioStreamPlayer and not child.playing:
			return child

	# Si todos están ocupados, usar el primero
	return pool.get_child(0) as AudioStreamPlayer

func set_master_volume(volume: float):
	"""
	Ajusta volumen master (0.0 a 1.0)
	"""
	master_volume = clamp(volume, 0.0, 1.0)
	_set_bus_volume(BUS_MASTER, master_volume)
	emit_signal("volume_changed", BUS_MASTER, master_volume)

func set_music_volume(volume: float):
	"""
	Ajusta volumen de música (0.0 a 1.0)
	"""
	music_volume = clamp(volume, 0.0, 1.0)
	_set_bus_volume(BUS_MUSIC, music_volume)
	emit_signal("volume_changed", BUS_MUSIC, music_volume)

func set_sfx_volume(volume: float):
	"""
	Ajusta volumen de SFX (0.0 a 1.0)
	"""
	sfx_volume = clamp(volume, 0.0, 1.0)
	_set_bus_volume(BUS_SFX, sfx_volume)
	emit_signal("volume_changed", BUS_SFX, sfx_volume)

func _set_bus_volume(bus_name: String, volume: float):
	"""
	Ajusta volumen de un bus de audio
	"""
	var bus_index = AudioServer.get_bus_index(bus_name)
	if bus_index >= 0:
		var volume_db = linear_to_db(volume)
		AudioServer.set_bus_volume_db(bus_index, volume_db)

func mute_all(mute: bool = true):
	"""
	Silencia todo el audio
	"""
	AudioServer.set_bus_mute(AudioServer.get_bus_index(BUS_MASTER), mute)

func get_current_music_track() -> String:
	"""
	Retorna el track actual
	"""
	return current_music_track
