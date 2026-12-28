extends RefCounted

const RUTA := "res://local_assets/formaciones.json"
const CLUB := "club"
const ROLES := ["—", "ARQ", "LD", "LI", "LIB", "CI", "CD", "MD", "ID", "DC", "MCO", "MI", "ED", "MP", "EI", "MCD", "MPD", "MPI", "II"]
const BASE := [Vector3(0.04, 0.50, 1), Vector3(0.19, 0.85, 2), Vector3(0.16, 0.65, 6), Vector3(0.16, 0.35, 5), Vector3(0.19, 0.15, 3), Vector3(0.38, 0.85, 7), Vector3(0.34, 0.65, 15), Vector3(0.38, 0.35, 10), Vector3(0.38, 0.15, 11), Vector3(0.56, 0.64, 9), Vector3(0.56, 0.36, 9)]

var predefinidas: Dictionary = {}
var clubes: Dictionary = {}


func cargar() -> void:
	var datos: Variant = JSON.parse_string(FileAccess.get_file_as_string(RUTA)) if FileAccess.file_exists(RUTA) else null
	if datos is Dictionary:
		predefinidas = _leer_tabla(datos.get("predefinidas", {}))
		clubes = _leer_tabla(datos.get("clubes", {}))
	if predefinidas.is_empty():
		predefinidas["4-4-2"] = _base()


func nombre(clave: String) -> String:
	return "Por defecto del club" if clave == CLUB else clave


func valida(clave: Variant) -> bool:
	return clave is String and (clave == CLUB or predefinidas.has(clave))


func esquema(club: int, clave: String, ajustes: Dictionary = {}) -> Array:
	var posiciones: Array = clubes.get(str(club), []) if clave == CLUB else predefinidas.get(clave, [])
	if posiciones.is_empty():
		posiciones = _base()
	var salida := posiciones.duplicate(true)
	for indice: String in ajustes:
		var i := int(indice)
		if i < 0 or i >= salida.size():
			continue
		for fase: String in ajustes[indice]:
			var punto := _v2(ajustes[indice][fase])
			salida[i][fase] = punto
			salida[i].zona = Rect2(salida[i].zona).expand(punto)
	return salida


func ordenar(once: Array, posiciones: Array, original: bool) -> Array:
	var alineados := []
	alineados.resize(11)
	var libres := once.duplicate()
	if original:
		for i in range(11):
			for j: Dictionary in libres:
				if int(j.orden) == i + 1:
					alineados[i] = j
					libres.erase(j)
					break
	# Reserve the natural position first, then alternate roles, then formation line.
	for nivel in range(4):
		for i in range(11):
			if alineados[i] != null:
				continue
			var rol: int = posiciones[i].rol
			for j: Dictionary in libres:
				var puesto := int(j.puesto)
				var alternos: Array = j.get("roles", [])
				if (nivel == 0 and puesto == rol) or (nivel == 1 and alternos.any(func(x: Variant) -> bool: return int(x) == rol)) \
						or (nivel == 2 and linea(puesto) == linea(rol)) or nivel == 3:
					alineados[i] = j
					libres.erase(j)
					break
	return alineados


static func linea(puesto: int) -> int:
	if puesto == 1:
		return 0
	if puesto in [2, 3, 4, 5, 6]:
		return 1
	return 3 if puesto in [9, 12, 13, 14, 16, 17] else 2


static func _leer_tabla(tabla: Dictionary) -> Dictionary:
	var salida := {}
	for key: String in tabla:
		var filas: Variant = tabla[key]
		if not filas is Array or filas.size() != 11:
			continue
		var pos := []
		for fila: Dictionary in filas:
			var z: Array = fila.zona
			var defensa := _v2(fila.def)
			var ataque := _v2(fila.ata)
			var zona := Rect2(float(z[0]), float(z[1]), float(z[2]), float(z[3])).intersection(Rect2(0, 0, 1, 1))
			pos.append({"rol": clampi(int(fila.rol), 0, 18), "def": defensa, "ata": ataque, "zona": zona.expand(defensa).expand(ataque)})
		salida[key] = pos
	return salida


static func _v2(arr: Array) -> Vector2:
	return Vector2(clampf(float(arr[0]), 0, 1), clampf(float(arr[1]), 0, 1))


static func _base() -> Array:
	var resultado: Array = []
	for v: Vector3 in BASE:
		var defensa := Vector2(v.x, v.y)
		var ataque := defensa + Vector2(0.16 if int(v.z) != 1 else 0.0, 0)
		resultado.append({"rol": int(v.z), "def": defensa, "ata": ataque, "zona": Rect2(defensa - Vector2(0.03, 0.10), Vector2(0.23, 0.20))})
	return resultado
