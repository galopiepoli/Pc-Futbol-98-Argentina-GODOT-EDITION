extends RefCounted

const RUTA := "res://local_assets/simulador/recorrido.json"

var claves: Array = []


func cargar() -> void:
	if not FileAccess.file_exists(RUTA):
		return
	var datos: Variant = JSON.parse_string(FileAccess.get_file_as_string(RUTA))
	if not datos is Array or datos.size() < 2:
		return
	for clave: Array in datos:
		claves.append([_mundo(clave[0]), _mundo(clave[1])])


func fotograma(segundos: float) -> Array:
	if claves.size() < 2:
		return []
	var ultima := float(claves.size() - 1)
	var ciclo := fposmod(segundos * 9.0, ultima * 2.0)
	var muestra := ultima - absf(ultima - ciclo)
	var indice := mini(claves.size() - 2, floori(muestra))
	var a: Array = claves[indice]
	var b: Array = claves[indice + 1]
	var fraccion := muestra - float(indice)
	return [a[0].lerp(b[0], fraccion), a[1].lerp(b[1], fraccion)]


static func _mundo(p: Array) -> Vector3:
	return Vector3(float(p[0]) * 0.87, float(p[2]) * 0.87, float(p[1]) * 0.77)
