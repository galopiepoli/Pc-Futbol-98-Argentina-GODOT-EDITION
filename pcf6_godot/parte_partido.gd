extends RefCounted

enum { RESULTADO, RESUMEN, HIGHLIGHTS, VISIONADO, INTERACTIVO }

const MODOS := ["Resultado", "Resumen", "Highlights", "Visionado", "Interactivo"]
const ICONOS := ["conresul", "conresum", "conhigh", "convisio", "coninter"]
const DESCRIPCIONES := [
	"Marcador final, goleadores y tarjetas.",
	"Crónica de goles, faltas y tarjetas, con repeticiones de los goles.",
	"Selección de tiros y goles, con una repetición de cada jugada.",
	"Mirá el encuentro completo. La computadora controla los dos equipos.",
	"Manejá a los jugadores de tu club durante el encuentro.",
]


static func cronica(partido: Dictionary, listas: Dictionary, semilla: int, incluir_simulados: bool = true) -> Array[Dictionary]:
	var eventos: Array[Dictionary] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = semilla
	for gol: Dictionary in partido.goles:
		var evento := gol.duplicate()
		evento.tipo = "Gol"
		evento.lado = 0 if gol.club == partido.local else 1
		evento.trayecto = _trayecto(rng, evento.lado, true)
		eventos.append(evento)
	for lado in range(2 if incluir_simulados else 0):
		var club: int = partido.local if lado == 0 else partido.visitante
		var plantilla: Array = listas.get(club, [])
		if plantilla.is_empty():
			continue
		var amonestados := {}
		for _i in range(rng.randi_range(5, 9)):
			var j: Dictionary = plantilla[rng.randi_range(0, plantilla.size() - 1)]
			var minuto := rng.randi_range(5, 90)
			eventos.append({"tipo": "Falta", "minuto": minuto, "club": club, "jugador": j.nombre})
			if not amonestados.has(j.id) and rng.randf() < 0.30:
				amonestados[j.id] = true
				eventos.append({"tipo": "Amarilla", "minuto": minuto, "club": club, "jugador": j.nombre})
		for i in range(rng.randi_range(4, 8)):
			var j: Dictionary = plantilla[rng.randi_range(0, plantilla.size() - 1)]
			var tipo: String = ["Remate desviado", "Atajada", "Remate al palo"][i % 3]
			var camino := _trayecto(rng, lado, false)
			match tipo:
				"Remate desviado": camino[1].y = 5.7 if camino[1].y > 0 else -5.7
				"Atajada": camino[1].x = 44.2 if lado == 0 else -44.2
				"Remate al palo": camino[1].y = 3.66
			eventos.append({"tipo": tipo, "minuto": rng.randi_range(3, 90), "club": club,
				"jugador": j.nombre, "lado": lado, "trayecto": camino})
	# Godot's sort is not stable, so explicitly break ties by the order of insertion.
	for i in range(eventos.size()):
		eventos[i].orden = i
	eventos.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a.minuto < b.minuto if a.minuto != b.minuto else a.orden < b.orden)
	return eventos


static func _trayecto(rng: RandomNumberGenerator, lado: int, gol: bool) -> Array[Vector2]:
	var giro := 1.0 if lado == 0 else -1.0
	return [Vector2(rng.randf_range(30.0, 40.0) * giro, rng.randf_range(-13.0, 13.0)),
		Vector2((48.0 if gol else 47.0) * giro, rng.randf_range(-3.3, 3.3))]


static func mostrar(evento: Dictionary, modo: int) -> bool:
	match modo:
		RESULTADO: return evento.tipo in ["Gol", "Amarilla"]
		RESUMEN: return evento.tipo in ["Gol", "Falta", "Amarilla"]
		HIGHLIGHTS: return evento.tipo in ["Gol", "Atajada", "Remate al palo"]
	return evento.tipo == "Gol"
