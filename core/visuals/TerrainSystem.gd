class_name TerrainSystem
extends Node3D
## TerrainSystem - Valle procedural del río
## Genera chunks de terreno con colisión real (el suelo CSG anterior no tenía
## colisión: el jugador solo podía sostenerse sobre puentes), excava el lecho
## del río, esparce vegetación instanciada (MultiMesh) y mantiene la lámina
## de agua siguiendo al jugador.

const CHUNK_LENGTH := 60.0     # metros a lo largo del río (Z)
const CHUNK_WIDTH := 180.0     # metros a lo ancho del valle (X)
const QUAD_SIZE := 1.5         # resolución de la malla

# Perfil del río (compartido con shaders/water.gdshader)
const RIVER_INNER := 4.0
const RIVER_OUTER := 9.0
const RIVER_DEPTH := 1.2
const WATER_LEVEL := -0.35

const CHUNKS_AHEAD := 3
const CHUNKS_BEHIND := 1

var _noise_meadow := FastNoiseLite.new()
var _noise_hills := FastNoiseLite.new()
var _chunks: Dictionary = {}          # index -> Node3D
var _terrain_material: ShaderMaterial
var _water_plane: MeshInstance3D
var _player: Node3D
var _update_timer := 0.0


func _ready():
	# Semilla determinista por jugador: el valle es "su" valle
	var world_seed := 47
	if PlayerDataManager and not PlayerDataManager.player_seed.is_empty():
		world_seed = PlayerDataManager.player_seed.hash()

	_noise_meadow.seed = world_seed
	_noise_meadow.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise_meadow.frequency = 0.035
	_noise_meadow.fractal_octaves = 3

	_noise_hills.seed = world_seed + 1
	_noise_hills.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise_hills.frequency = 0.012
	_noise_hills.fractal_octaves = 4

	_terrain_material = ShaderMaterial.new()
	_terrain_material.shader = load("res://shaders/terrain.gdshader")
	_terrain_material.set_shader_parameter("water_level", WATER_LEVEL)

	_create_water_plane()

	_player = get_tree().get_first_node_in_group("player")

	# Chunks iniciales alrededor del origen
	_update_chunks(0.0)
	print("[TerrainSystem] Valle procedural inicializado (seed %d)" % world_seed)


func _process(delta):
	if not _player:
		_player = get_tree().get_first_node_in_group("player")
		return

	var pz = _player.global_position.z

	# La lámina de agua sigue al jugador (el shader trabaja en espacio mundo,
	# así que el desplazamiento es invisible)
	if _water_plane:
		_water_plane.position.z = pz

	_update_timer += delta
	if _update_timer >= 1.0:
		_update_timer = 0.0
		_update_chunks(pz)


func get_height(x: float, z: float) -> float:
	"""
	Altura del terreno en un punto. Función pura: usable antes de que el
	chunk exista (para posicionar casas, NPCs, vegetación...).
	"""
	var ax = absf(x)
	var riverbed = -RIVER_DEPTH * (1.0 - smoothstep(RIVER_INNER, RIVER_OUTER, ax))
	var meadow = _noise_meadow.get_noise_2d(x, z) * 0.7 \
		* smoothstep(RIVER_OUTER - 1.0, RIVER_OUTER + 6.0, ax)
	var hills = smoothstep(30.0, 85.0, ax) \
		* (_noise_hills.get_noise_2d(x * 0.6, z * 0.6) * 0.5 + 0.5) * 16.0
	return riverbed + meadow + hills


func get_normal(x: float, z: float) -> Vector3:
	var e := 0.75
	return Vector3(
		get_height(x - e, z) - get_height(x + e, z),
		2.0 * e,
		get_height(x, z - e) - get_height(x, z + e)
	).normalized()


func _update_chunks(player_z: float):
	var center := int(floor(player_z / CHUNK_LENGTH))
	var wanted := {}
	for i in range(center - CHUNKS_BEHIND, center + CHUNKS_AHEAD + 1):
		wanted[i] = true
		if not _chunks.has(i):
			_chunks[i] = _build_chunk(i)

	for index in _chunks.keys():
		if not wanted.has(index):
			_chunks[index].queue_free()
			_chunks.erase(index)


func _build_chunk(index: int) -> Node3D:
	var chunk := Node3D.new()
	chunk.name = "Chunk_%d" % index
	var z0 := index * CHUNK_LENGTH

	# --- Malla del terreno ---
	var cols := int(CHUNK_WIDTH / QUAD_SIZE)
	var rows := int(CHUNK_LENGTH / QUAD_SIZE)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	for r in range(rows + 1):
		for c in range(cols + 1):
			var x := -CHUNK_WIDTH * 0.5 + c * QUAD_SIZE
			var z := z0 + r * QUAD_SIZE
			st.set_normal(get_normal(x, z))
			st.set_uv(Vector2(x, z) * 0.125)
			st.add_vertex(Vector3(x, get_height(x, z), z))

	var stride := cols + 1
	for r in range(rows):
		for c in range(cols):
			var i := r * stride + c
			st.add_index(i)
			st.add_index(i + 1)
			st.add_index(i + stride)
			st.add_index(i + 1)
			st.add_index(i + stride + 1)
			st.add_index(i + stride)

	var mesh := st.commit()
	mesh.surface_set_material(0, _terrain_material)

	var mesh_instance := MeshInstance3D.new()
	mesh_instance.mesh = mesh
	# Estático: el terreno contribuye a la iluminación global (SDFGI)
	mesh_instance.gi_mode = GeometryInstance3D.GI_MODE_STATIC
	chunk.add_child(mesh_instance)

	# --- Colisión (trimesh de la misma malla) ---
	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	col.shape = mesh.create_trimesh_shape()
	body.add_child(col)
	chunk.add_child(body)

	# --- Vegetación ---
	_scatter_vegetation(chunk, index, z0)

	add_child(chunk)
	return chunk


func _scatter_vegetation(chunk: Node3D, index: int, z0: float):
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("veg_%d_%d" % [index, _noise_meadow.seed])

	# Pinos: laderas y pradera exterior
	var tree_transforms: Array[Transform3D] = []
	var tree_colors: Array[Color] = []
	for i in 42:
		var x = _side(rng) * rng.randf_range(14.0, 82.0)
		var z = z0 + rng.randf_range(0.0, CHUNK_LENGTH)
		var s = rng.randf_range(0.8, 1.5)
		var basis = Basis(Vector3.UP, rng.randf_range(0.0, TAU)) \
			.scaled(Vector3(s, s * rng.randf_range(0.9, 1.2), s))
		tree_transforms.append(Transform3D(basis, Vector3(x, get_height(x, z) - 0.08, z)))
		# Tinte del follaje: del verde pino al verde azulado del juego
		tree_colors.append(Color(0.10, 0.24, 0.13).lerp(Color(0.12, 0.26, 0.24), rng.randf()))
	_add_multimesh(chunk, MeshFactory.get_pine_tree(), tree_transforms, tree_colors)

	# Rocas: dispersas, escala no uniforme para variedad
	var rock_transforms: Array[Transform3D] = []
	for i in 22:
		var x = _side(rng) * rng.randf_range(6.5, 85.0)
		var z = z0 + rng.randf_range(0.0, CHUNK_LENGTH)
		var basis = Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(
			rng.randf_range(0.4, 1.8), rng.randf_range(0.3, 1.2), rng.randf_range(0.4, 1.8)))
		rock_transforms.append(Transform3D(basis, Vector3(x, get_height(x, z) - 0.1, z)))
	_add_multimesh(chunk, MeshFactory.get_rock(), rock_transforms, [])

	# Hierba: densa cerca del corredor del jugador
	var grass_transforms: Array[Transform3D] = []
	var grass_colors: Array[Color] = []
	for i in 380:
		var x = _side(rng) * rng.randf_range(8.0, 30.0)
		var z = z0 + rng.randf_range(0.0, CHUNK_LENGTH)
		var s = rng.randf_range(0.8, 1.6)
		var basis = Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(s, s, s))
		grass_transforms.append(Transform3D(basis, Vector3(x, get_height(x, z) - 0.02, z)))
		grass_colors.append(Color(0.20, 0.34, 0.13).lerp(Color(0.30, 0.42, 0.18), rng.randf()))
	_add_multimesh(chunk, MeshFactory.get_grass_tuft(), grass_transforms, grass_colors)

	# Juncos: en la línea del agua
	var reed_transforms: Array[Transform3D] = []
	var reed_colors: Array[Color] = []
	for i in 64:
		var x = _side(rng) * rng.randf_range(6.6, 7.8)
		var z = z0 + rng.randf_range(0.0, CHUNK_LENGTH)
		var s = rng.randf_range(0.7, 1.3)
		var basis = Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(s, s, s))
		reed_transforms.append(Transform3D(basis, Vector3(x, get_height(x, z) - 0.05, z)))
		reed_colors.append(Color(0.28, 0.36, 0.16).lerp(Color(0.34, 0.40, 0.22), rng.randf()))
	_add_multimesh(chunk, MeshFactory.get_reed(), reed_transforms, reed_colors)


func _side(rng: RandomNumberGenerator) -> float:
	return 1.0 if rng.randf() < 0.5 else -1.0


func _add_multimesh(chunk: Node3D, mesh: Mesh, transforms: Array, colors: Array):
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not colors.is_empty()
	mm.mesh = mesh
	mm.instance_count = transforms.size()

	for i in transforms.size():
		mm.set_instance_transform(i, transforms[i])
		if mm.use_colors:
			mm.set_instance_color(i, colors[i])

	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	chunk.add_child(mmi)


func _create_water_plane():
	var plane := PlaneMesh.new()
	plane.size = Vector2(16.0, 280.0)
	plane.subdivide_width = 20
	plane.subdivide_depth = 120

	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/water.gdshader")
	mat.set_shader_parameter("river_inner", RIVER_INNER)
	mat.set_shader_parameter("river_outer", RIVER_OUTER)
	mat.set_shader_parameter("river_depth", RIVER_DEPTH)
	mat.set_shader_parameter("water_level", WATER_LEVEL)

	_water_plane = MeshInstance3D.new()
	_water_plane.name = "WaterPlane"
	_water_plane.mesh = plane
	_water_plane.material_override = mat
	_water_plane.position = Vector3(0, WATER_LEVEL, 0)
	_water_plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_water_plane)
