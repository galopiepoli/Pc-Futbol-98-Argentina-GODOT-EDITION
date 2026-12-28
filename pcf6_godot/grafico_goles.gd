extends Control

const SERIES := [Color("78e0fb"), Color("f7d367"), Color("f492ae")]
const GRILLA := Color("3b5876")
const TEXTO := Color("aac0d8")

var datos: Array = []


func actualizar(series: Array) -> void:
	datos = series
	queue_redraw()


func _draw() -> void:
	if datos.is_empty():
		return
	var fuente := get_theme_default_font()
	var area := Rect2(30.0, 12.0, size.x - 46.0, size.y - 38.0)
	var fechas: int = datos[0].fechas.size()
	var maximo := 1
	for serie: Dictionary in datos:
		maximo = maxi(maximo, serie.goles)
	var niveles := mini(maximo, 4)
	for i in range(niveles + 1):
		var etiqueta := roundi(float(i * maximo) / niveles)
		var y := area.end.y - area.size.y * float(etiqueta) / maximo
		draw_line(Vector2(area.position.x, y), Vector2(area.end.x, y), GRILLA)
		draw_string(fuente, Vector2(4.0, y + 4.0), str(etiqueta), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 12, TEXTO)
	draw_string(fuente, Vector2(area.position.x - 5.0, size.y - 6.0), "0", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 12, TEXTO)
	draw_string(fuente, Vector2(area.end.x - 48.0, size.y - 6.0), "Fecha %d" % fechas, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 12, TEXTO)
	for i in range(datos.size()):
		var puntos := PackedVector2Array([Vector2(area.position.x, area.end.y)])
		var acumulado := 0
		for f in range(fechas):
			acumulado += datos[i].fechas[f]
			puntos.append(Vector2(area.position.x + area.size.x * float(f + 1) / fechas,
				area.end.y - area.size.y * float(acumulado) / maximo))
		draw_polyline(puntos, SERIES[i], 2.0, true)
		draw_circle(puntos[puntos.size() - 1], 3.0, SERIES[i], true, -1.0, true)
