class_name MeshFactory
extends RefCounted
## MeshFactory - Construye mallas procedurales reutilizables (árboles, rocas,
## hierba, juncos) sin assets externos. Las mallas se generan una sola vez
## y se comparten entre todos los MultiMesh del terreno.

static var _pine_mesh: ArrayMesh = null
static var _rock_mesh: ArrayMesh = null
static var _grass_mesh: ArrayMesh = null
static var _reed_mesh: ArrayMesh = null


static func get_pine_tree() -> ArrayMesh:
	if _pine_mesh:
		return _pine_mesh

	var mesh = ArrayMesh.new()

	# Tronco
	var trunk = CylinderMesh.new()
	trunk.top_radius = 0.14
	trunk.bottom_radius = 0.22
	trunk.height = 1.8
	trunk.radial_segments = 7
	trunk.rings = 1
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.append_from(trunk, 0, Transform3D(Basis.IDENTITY, Vector3(0, 0.9, 0)))
	st.commit(mesh)

	# Copa: tres conos apilados
	var st2 = SurfaceTool.new()
	st2.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cone_specs = [
		# [radio, altura, y_centro]
		[1.45, 2.0, 2.3],
		[1.05, 1.7, 3.4],
		[0.62, 1.3, 4.4],
	]
	for spec in cone_specs:
		var cone = CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = spec[0]
		cone.height = spec[1]
		cone.radial_segments = 8
		cone.rings = 1
		st2.append_from(cone, 0, Transform3D(Basis.IDENTITY, Vector3(0, spec[2], 0)))
	st2.commit(mesh)

	# Materiales: corteza y follaje (el color de instancia tinta el follaje)
	var bark = StandardMaterial3D.new()
	bark.albedo_color = Color(0.23, 0.16, 0.10)
	bark.roughness = 0.95
	mesh.surface_set_material(0, bark)

	var leaves = StandardMaterial3D.new()
	leaves.albedo_color = Color(1, 1, 1)
	leaves.vertex_color_use_as_albedo = true  # tinte por instancia del MultiMesh
	leaves.roughness = 0.9
	mesh.surface_set_material(1, leaves)

	_pine_mesh = mesh
	return _pine_mesh


static func get_rock() -> ArrayMesh:
	if _rock_mesh:
		return _rock_mesh

	var sphere = SphereMesh.new()
	sphere.radius = 0.5
	sphere.height = 0.8  # ligeramente achatada
	sphere.radial_segments = 7
	sphere.rings = 4

	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.append_from(sphere, 0, Transform3D(Basis.IDENTITY, Vector3(0, 0.25, 0)))

	var mesh = ArrayMesh.new()
	st.commit(mesh)

	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(0.42, 0.42, 0.46)
	mat.roughness = 0.92
	mesh.surface_set_material(0, mat)

	_rock_mesh = mesh
	return _rock_mesh


static func get_grass_tuft() -> ArrayMesh:
	if _grass_mesh:
		return _grass_mesh
	_grass_mesh = _build_blades(7, 0.05, 0.30, 0.14)

	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(1, 1, 1)
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.95
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_grass_mesh.surface_set_material(0, mat)
	return _grass_mesh


static func get_reed() -> ArrayMesh:
	if _reed_mesh:
		return _reed_mesh
	_reed_mesh = _build_blades(4, 0.035, 1.1, 0.10)

	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(1, 1, 1)
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.9
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_reed_mesh.surface_set_material(0, mat)
	return _reed_mesh


static func _build_blades(count: int, width: float, height: float, spread: float) -> ArrayMesh:
	"""
	Construye un manojo de briznas (triángulos finos inclinados al azar).
	Normales hacia arriba para que se sombreen como el suelo (truco estándar
	para vegetación low-poly sin parecer cartón).
	"""
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng = RandomNumberGenerator.new()
	rng.seed = 4747  # determinista: la malla es compartida

	for i in count:
		var angle = (TAU / count) * i + rng.randf_range(-0.4, 0.4)
		var base = Vector3(cos(angle), 0, sin(angle)) * rng.randf_range(0.0, spread)
		var lean = Vector3(rng.randf_range(-0.25, 0.25), 0, rng.randf_range(-0.25, 0.25))
		var h = height * rng.randf_range(0.7, 1.3)
		var dir = Vector3(cos(angle + PI * 0.5), 0, sin(angle + PI * 0.5)) * width

		st.set_normal(Vector3.UP)
		st.add_vertex(base - dir)
		st.set_normal(Vector3.UP)
		st.add_vertex(base + dir)
		st.set_normal(Vector3.UP)
		st.add_vertex(base + lean + Vector3(0, h, 0))

	var mesh = ArrayMesh.new()
	st.commit(mesh)
	return mesh
