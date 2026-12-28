extends Node3D

const LARGO := 47.0
const ANCHO := 29.0
const ARCO := 3.66


func construir() -> void:
	var verde := material(Color("387748"))
	var claro := material(Color("468751"))
	var blanco := material(Color("e1e9ce"))
	var hormigon := material(Color("293b50"))
	var asientos := material(Color("516778"))
	var banda := material(Color("202c3a"))
	var red := material(Color("9aaeb2"))
	var cesped := [_cesped("0hierba1", claro), _cesped("0hierba2", verde)]
	_caja(Vector3(0, -0.40, 0), Vector3(121, 0.7, 85), banda)
	_caja(Vector3(0, -0.14, 0), Vector3(104, 0.23, 71), verde)
	for i in range(12):
		var paso := LARGO / 6.0
		var tramo := PlaneMesh.new()
		tramo.size = Vector2(paso, ANCHO * 2.0)
		objeto(self, tramo, Vector3(-LARGO + paso * (i + 0.5), 0, 0), cesped[i % 2])
	_rect(Vector2(-LARGO, -ANCHO), Vector2(LARGO, ANCHO), blanco)
	_linea(Vector2(0, -ANCHO), Vector2(0, ANCHO), blanco)
	_curva(Vector2.ZERO, 8.0, 0, TAU, blanco)
	_caja(Vector3(0, 0.035, 0), Vector3(0.38, 0.065, 0.38), blanco)
	for lado in [-1.0, 1.0]:
		for medida: Vector2 in [Vector2(14, 17), Vector2(5.4, 8.4)]:
			var interior: float = lado * (LARGO - medida.x)
			_rect(Vector2(lado * LARGO, -medida.y), Vector2(interior, medida.y), blanco)
		var penal := Vector2(lado * (LARGO - 10), 0)
		_caja(Vector3(penal.x, 0.035, 0), Vector3(0.35, 0.065, 0.35), blanco)
		_curva(penal, 7.8, 2.11 if lado > 0 else -1.03, 4.17 if lado > 0 else 1.03, blanco)
		var x: float = LARGO * lado
		_caja(Vector3(x, 2.5, 0), Vector3(0.18, 0.18, ARCO * 2.0 + 0.18), blanco)
		for z in [-ARCO, ARCO]:
			_caja(Vector3(x, 1.25, z), Vector3(0.18, 2.5, 0.18), blanco)
			_caja(Vector3(x + lado * 1.8, 1.25, z), Vector3(0.11, 2.5, 0.11), red)
			for alto in [0.2, 0.8, 1.4, 2.0, 2.5]:
				_caja(Vector3(x + lado * 0.9, alto, z), Vector3(1.8, 0.045, 0.045), red)
		for alto in [0.2, 0.6, 1.0, 1.4, 1.8, 2.2, 2.5]:
			_caja(Vector3(x + lado * 1.8, alto, 0), Vector3(0.045, 0.045, ARCO * 2.0), red)
		for i in range(-7, 8):
			_caja(Vector3(x + lado * 1.8, 1.25, i * ARCO / 7.0), Vector3(0.045, 2.5, 0.045), red)
		for i in range(5):
			var y := 0.37 + i * 0.46
			var z: float = lado * (36.0 + i * 1.25)
			_caja(Vector3(0, y, z), Vector3(110, y * 2.0, 1.25), hormigon)
			_caja(Vector3(0, y * 2.0, z), Vector3(107, 0.15, 0.75), asientos)
			_caja(Vector3(lado * (54.0 + i), y, 0), Vector3(1, y * 2.0, 68), hormigon)
		for z in [-ANCHO, ANCHO]:
			_caja(Vector3(x, 0.85, z), Vector3(0.08, 1.7, 0.08), blanco)
			_caja(Vector3(x + lado * 0.24, 1.6, z), Vector3(0.48, 0.29, 0.075), material(Color("f8ca59")))
	for i in range(14):
		var panel := material(Color("244d65") if i % 2 == 0 else Color("c1d1c8"))
		_caja(Vector3(-46 + i * 7, 0.55, -33), Vector3(6.55, 0.8, 0.24), panel)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-57, -29, 0)
	sol.light_energy = 1.12
	add_child(sol)
	var entorno := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("34485b")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("ebf3fd")
	e.ambient_light_energy = 0.56
	entorno.environment = e
	add_child(entorno)


func _linea(a: Vector2, b: Vector2, mat: StandardMaterial3D) -> void:
	var centro := (a + b) / 2.0
	var linea := _caja(Vector3(centro.x, 0.025, centro.y), Vector3(a.distance_to(b), 0.045, 0.13), mat)
	linea.rotation.y = -(b - a).angle()


func _rect(a: Vector2, b: Vector2, mat: StandardMaterial3D) -> void:
	_linea(a, Vector2(b.x, a.y), mat)
	_linea(Vector2(b.x, a.y), b, mat)
	_linea(b, Vector2(a.x, b.y), mat)
	_linea(Vector2(a.x, b.y), a, mat)


func _curva(centro: Vector2, radio: float, desde: float, hasta: float, mat: StandardMaterial3D) -> void:
	for i in range(32):
		var a := lerpf(desde, hasta, float(i) / 32.0)
		var b := lerpf(desde, hasta, float(i + 1) / 32.0)
		_linea(centro + Vector2.from_angle(a) * radio, centro + Vector2.from_angle(b) * radio, mat)


func _caja(pos: Vector3, medidas: Vector3, mat: StandardMaterial3D) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = medidas
	return objeto(self, m, pos, mat)


static func objeto(padre: Node3D, malla: Mesh, pos: Vector3, mat: Material) -> MeshInstance3D:
	var inst := MeshInstance3D.new()
	inst.mesh = malla
	inst.material_override = mat
	inst.position = pos
	padre.add_child(inst)
	return inst


static func material(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.92
	return mat


func _cesped(nombre: String, repuesto: StandardMaterial3D) -> StandardMaterial3D:
	var ruta := "res://local_assets/simulador/%s.png" % nombre
	if not ResourceLoader.exists(ruta):
		return repuesto
	var mat := material(Color("ffffff") if nombre.ends_with("1") else Color("e4eadb"))
	mat.albedo_texture = load(ruta) as Texture2D
	mat.uv1_scale = Vector3(2, 14, 1)
	return mat
