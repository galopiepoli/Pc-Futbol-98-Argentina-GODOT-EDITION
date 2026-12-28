extends RefCounted

const TACTICAS = ["Equilibrada", "Ofensiva", "Defensiva"]
const DATA = "res://local_assets/clubes.json"
const ATACANTES = [9, 12, 13, 14, 16, 17]
const Gestion = preload("res://gestion.gd")
const Fixture98 = preload("res://fixture_98.gd")
const Formaciones = preload("res://formaciones.gd")
const JORNADAS := 19
const TORNEOS := ["Apertura 1998", "Clausura 1999"]

var clubes: Dictionary = {}
var calendario: Array = []
var resultados: Array = []
var historial: Array = []
var tabla: Dictionary = {}
var tabla_apertura: Dictionary = {}
var tabla_anual: Dictionary = {}
var clausura := false
var club_id := 0
var semilla := 0
var tactica := 0
var titulares: Array = []
var gestion := Gestion.new()
var gestiones_pendientes: Array = []
var calendario_historico := true
var formaciones := Formaciones.new()
var formacion := Formaciones.CLUB
var posiciones_editadas: Dictionary = {}


func cargar_clubes() -> bool:
	formaciones.cargar()
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	if not data is Array or data.size() != 20:
		return false
	var loaded := {}
	for club: Dictionary in data:
		if club.jugadores.size() < 11:
			return false
		loaded[int(club.id)] = club
	if loaded.size() != 20:
		return false
	clubes = loaded
	return true


func iniciar(id: int, nueva_semilla: int, historico: bool = true) -> void:
	club_id = id
	semilla = nueva_semilla
	tactica = 0
	formacion = Formaciones.CLUB
	posiciones_editadas = {}
	calendario_historico = historico
	calendario = Fixture98.FECHAS.duplicate(true) if historico else _calendario(clubes.keys())
	resultados.clear()
	historial.clear()
	clausura = false
	tabla = _tabla_vacia()
	tabla_apertura = {}
	tabla_anual = _tabla_vacia()
	gestiones_pendientes.clear()
	gestion = Gestion.new()
	gestion.iniciar(clubes)
	titulares = once_original(id)


func _tabla_vacia() -> Dictionary:
	var filas := {}
	for id: int in clubes:
		filas[id] = {"id": id, "pts": 0, "pj": 0, "pg": 0, "pe": 0, "pp": 0, "gf": 0, "gc": 0}
	return filas


func puede_iniciar_clausura() -> bool:
	return not clausura and resultados.size() == JORNADAS


func iniciar_clausura() -> bool:
	if not puede_iniciar_clausura():
		return false
	tabla_apertura = tabla
	tabla = _tabla_vacia()
	calendario.append_array(Fixture98.clausura(calendario))
	clausura = true
	return true


static func rotulo_fecha(fecha: int, breve: bool = false) -> String:
	var numero := fecha % JORNADAS + 1
	if breve:
		return "%s · %02d" % ["Clausura" if fecha >= JORNADAS else "Apertura", numero]
	return "%s · fecha %02d" % [TORNEOS[1 if fecha >= JORNADAS else 0], numero]


func plantilla(id: int) -> Array:
	var jugadores: Array = gestion.planteles[id].duplicate()
	jugadores.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var orden_a := int(a.orden) if int(a.orden) > 0 else 999
		var orden_b := int(b.orden) if int(b.orden) > 0 else 999
		return orden_a < orden_b if orden_a != orden_b else int(a.id) < int(b.id))
	return jugadores


func once_original(id: int) -> Array:
	return plantilla(id).slice(0, 11).map(func(j: Dictionary) -> int: return int(j.id))


func nombre(id: int) -> String:
	return clubes[id].nombre


func cruce_propio(fecha: int) -> Array:
	if fecha >= 0 and fecha < calendario.size():
		for partido: Array in calendario[fecha]:
			if club_id in partido:
				return partido
	return []


func partido_propio(fecha: int) -> Dictionary:
	if fecha >= 0 and fecha < resultados.size():
		for partido: Dictionary in resultados[fecha]:
			if club_id == partido.local or club_id == partido.visitante:
				return partido
	return {}


func clasificacion(vista: String = "actual") -> Array:
	var base := tabla
	match vista:
		"apertura": base = tabla_apertura if clausura else tabla
		"anual": base = tabla_anual
	var filas := base.values()
	filas.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a.pts != b.pts:
			return a.pts > b.pts
		if a.gf - a.gc != b.gf - b.gc:
			return a.gf - a.gc > b.gf - b.gc
		if a.gf != b.gf:
			return a.gf > b.gf
		return nombre(a.id).nocasecmp_to(nombre(b.id)) < 0)
	return filas


func promedios() -> Array:
	var filas: Array = []
	for id: int in tabla_anual:
		var base: Vector2i = Fixture98.HISTORIAL[id]
		var anual: Dictionary = tabla_anual[id]
		filas.append({"id": id, "pts": base.x + int(anual.pts), "pj": base.y + int(anual.pj), "estado": ""})
	filas.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a.pj == 0 or b.pj == 0:
			if a.pj != b.pj:
				return a.pj > b.pj
		else:
			var dif := _comparar_promedio(a, b)
			if dif != 0:
				return dif > 0
		return nombre(a.id).nocasecmp_to(nombre(b.id)) < 0)
	var con_promedio := filas.filter(func(f: Dictionary) -> bool: return f.pj > 0)
	if con_promedio.size() >= 3:
		var corte := con_promedio.size() - 2
		var limite: Dictionary = con_promedio[corte]
		var empate := _comparar_promedio(con_promedio[corte - 1], limite) == 0
		var final := clausura and resultados.size() == calendario.size()
		for i in range(con_promedio.size()):
			var fila: Dictionary = con_promedio[i]
			if empate and _comparar_promedio(fila, limite) == 0:
				fila.estado = "Desempate pendiente" if final else "Igualado en el corte"
			elif i >= corte:
				fila.estado = "Descenso" if final else "Zona de descenso"
	return filas


static func _comparar_promedio(a: Dictionary, b: Dictionary) -> int:
	return a.pts * b.pj - b.pts * a.pj


func goleadores() -> Array:
	var filas := {}
	for f in range(resultados.size()):
		for partido: Dictionary in resultados[f]:
			for gol: Dictionary in partido.goles:
				if gol.id == 0:
					continue
				var clave := Vector2i(gol.origen, gol.id)
				if not filas.has(clave):
					var por_fecha := PackedInt32Array()
					por_fecha.resize(resultados.size())
					filas[clave] = {"clave": clave, "club": gestion.club_actual(clave.x, clave.y), "nombre": gol.jugador,
						"goles": 0, "fechas": por_fecha}
				var fila: Dictionary = filas[clave]
				fila.goles += 1
				var fechas: PackedInt32Array = fila.fechas
				fechas[f] += 1
				fila.fechas = fechas
	var orden := filas.values()
	orden.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a.goles != b.goles:
			return a.goles > b.goles
		var nombres: int = a.nombre.nocasecmp_to(b.nombre)
		if nombres != 0:
			return nombres < 0
		return a.clave.x < b.clave.x if a.clave.x != b.clave.x else a.clave.y < b.clave.y)
	return orden


func jugar(goles_3d: Variant = null, cambios_3d: Variant = []) -> bool:
	var fecha := resultados.size()
	if fecha >= calendario.size() or titulares.size() != 11:
		return false
	var interactivo := {}
	if goles_3d != null:
		interactivo = _marcador_manual(fecha, goles_3d, cambios_3d)
		if interactivo.is_empty():
			return false
	var partidos: Array = []
	for i in range(calendario[fecha].size()):
		var cruce: Array = calendario[fecha][i]
		var partido := interactivo if not interactivo.is_empty() and club_id in cruce else _simular(cruce[0], cruce[1], fecha, i)
		for filas: Dictionary in [tabla, tabla_anual]:
			_actualizar_tabla(filas[partido.local], partido.gl, partido.gv)
			_actualizar_tabla(filas[partido.visitante], partido.gv, partido.gl)
		partidos.append(partido)
	gestion.liquidar(fecha, partidos, tabla)
	var registro := {"tactica": tactica, "titulares": titulares.duplicate(), "gestiones": gestiones_pendientes.duplicate(true)}
	registro["formacion"] = formacion
	registro["posiciones"] = posiciones_editadas.duplicate(true)
	if goles_3d != null:
		registro["goles_3d"] = goles_3d.duplicate(true)
		registro["cambios_3d"] = interactivo.cambios.duplicate(true)
	historial.append(registro)
	gestiones_pendientes.clear()
	resultados.append(partidos)
	return true


func snapshot() -> Dictionary:
	return {"version": 2, "club": club_id, "semilla": semilla, "tactica": tactica, "historico": calendario_historico,
		"titulares": titulares, "historial": historial, "gestiones": gestiones_pendientes,
		"formacion": formacion, "posiciones": posiciones_editadas, "clausura": clausura}


func restaurar(data: Variant) -> bool:
	if not data is Dictionary or not _entero(data.get("version"), 1, 2) or not _entero(data.get("club"), 1, 100000):
		return false
	var id := int(data.club)
	if not clubes.has(id) or not _entero(data.get("semilla"), 0, 2147483647):
		return false
	var fechas: Variant = data.get("historial")
	var pasar: Variant = data.get("clausura", false)
	if not pasar is bool or not fechas is Array or fechas.size() > (JORNADAS * 2 if pasar else JORNADAS) \
			or (pasar and (data.version != 2 or fechas.size() < JORNADAS)):
		return false
	var copia: RefCounted = get_script().new()
	copia.clubes = clubes
	copia.formaciones = formaciones
	copia.iniciar(id, int(data.semilla), data.get("historico", false) == true)
	var nueva_version: bool = data.version == 2
	for fecha: Variant in fechas:
		if pasar and copia.puede_iniciar_clausura() and not copia.iniciar_clausura():
			return false
		if not fecha is Dictionary or not copia._restaurar_fase(fecha, nueva_version, true):
			return false
	if pasar and copia.puede_iniciar_clausura() and not copia.iniciar_clausura():
		return false
	if not copia._restaurar_fase(data, nueva_version, false):
		return false
	for campo in [&"calendario", &"resultados", &"historial", &"tabla", &"tabla_apertura", &"tabla_anual", &"clausura", &"club_id", &"semilla", &"tactica",
			&"titulares", &"gestion", &"gestiones_pendientes", &"calendario_historico", &"formacion", &"posiciones_editadas"]:
		set(campo, copia.get(campo))
	return true


func _restaurar_fase(data: Dictionary, nueva: bool, jugar_fecha: bool) -> bool:
	if nueva:
		var ops: Variant = data.get("gestiones")
		if not ops is Array or ops.size() > 256:
			return false
		for op: Variant in ops:
			if not gestionar(op).is_empty():
				return false
	var validos := plantilla(club_id).map(func(j: Dictionary) -> int: return int(j.id))
	if not _config_valida(data, validos, jugar_fecha):
		return false
	_ajustes(data)
	return not jugar_fecha or jugar(data.get("goles_3d") if nueva else null, data.get("cambios_3d", []) if nueva else [])


func gestionar(op: Variant) -> String:
	var fecha := resultados.size()
	if fecha >= calendario.size():
		return "El torneo ya terminó."
	if not op is Dictionary or gestiones_pendientes.size() >= 256:
		return "No se pudo realizar esa operación."
	var registro := {}
	var error := ""
	match op.get("tipo"):
		"entrada":
			if not _entero(op.get("precio"), Gestion.PRECIO_MIN, Gestion.PRECIO_MAX):
				return "El precio de entrada no es válido."
			var precio := int(op.precio)
			if gestion.entradas[club_id] == precio:
				return ""
			gestion.entradas[club_id] = precio
			registro = {"tipo": "entrada", "precio": precio}
		"comprar":
			if not _entero(op.get("jugador"), 1, 65535) or not _entero(op.get("origen"), 1, 100000) \
					or not _entero(op.get("importe"), 1, 50000000) or not _entero(op.get("sueldo"), 1, 100000) \
					or not _entero(op.get("contrato"), 1, 4):
				return "Las condiciones de la oferta no son válidas."
			registro = {"tipo": "comprar", "jugador": int(op.jugador), "origen": int(op.origen), "importe": int(op.importe),
				"sueldo": int(op.sueldo), "contrato": int(op.contrato)}
			error = gestion.comprar(club_id, registro.origen, registro.jugador, registro.importe, registro.sueldo, registro.contrato, fecha)
		"vender":
			if not _entero(op.get("jugador"), 1, 65535):
				return "La oferta no es válida."
			registro = {"tipo": "vender", "jugador": int(op.jugador)}
			error = gestion.vender(club_id, registro.jugador, fecha)
			if error.is_empty() and titulares.has(registro.jugador):
				titulares.erase(registro.jugador)
				for candidato: int in once_original(club_id):
					if candidato not in titulares:
						titulares.append(candidato)
						break
		_:
			return "No se reconoce esa operación."
	if error.is_empty():
		gestiones_pendientes.append(registro)
	return error


func ficha_3d() -> Dictionary:
	var cruce := cruce_propio(resultados.size())
	if cruce.is_empty() or titulares.size() != 11:
		return {}
	return {"local": cruce[0], "visitante": cruce[1], "mi_club": club_id,
		"nombre_local": nombre(cruce[0]), "nombre_visita": nombre(cruce[1]), "estadio": clubes[cruce[0]].estadio,
		"plantilla_local": _alineacion(cruce[0]), "plantilla_visita": _alineacion(cruce[1]), "tactica": tactica,
		"dibujo_local": dibujo(cruce[0]), "dibujo_visita": dibujo(cruce[1]),
		"banco": plantilla(club_id).filter(func(j: Dictionary) -> bool: return int(j.id) not in titulares)}


func dibujo(club: int) -> Array:
	var clave := formacion if club == club_id else Formaciones.CLUB
	var esquema := formaciones.esquema(club, clave, posiciones_editadas if club == club_id else {})
	var orden := formaciones.ordenar(_alineacion(club), esquema, clave == Formaciones.CLUB)
	for i in range(esquema.size()):
		esquema[i].jugador = orden[i] if orden[i] != null else {}
	return esquema


func elegir_formacion(clave: String) -> void:
	if formaciones.valida(clave) and clave != formacion:
		formacion = clave
		posiciones_editadas.clear()


func mover_posicion(i: int, fase: String, pos: Vector2) -> void:
	if i < 0 or i > 10 or fase not in ["def", "ata"]:
		return
	var clave := str(i)
	if not posiciones_editadas.has(clave):
		posiciones_editadas[clave] = {}
	if formaciones.esquema(club_id, formacion)[i].rol == 1:
		pos.x = formaciones.esquema(club_id, formacion)[i][fase].x
	pos = pos.clamp(Vector2.ZERO, Vector2.ONE)
	posiciones_editadas[clave][fase] = [pos.x, pos.y]


func _marcador_manual(fecha: int, eventos: Variant, cambios: Variant) -> Dictionary:
	var cruce := cruce_propio(fecha)
	if cruce.is_empty() or not eventos is Array or eventos.size() > 100 or not cambios is Array or cambios.size() > 3:
		return {}
	var partido := {"local": cruce[0], "visitante": cruce[1], "gl": 0, "gv": 0, "goles": [],
		"once": {cruce[0]: _alineacion(cruce[0]), cruce[1]: _alineacion(cruce[1])}, "en_campo": true, "cambios": []}
	var intervalos := {}
	for id: int in titulares:
		intervalos[id] = Vector2i(1, 90)
	var reloj := 1
	for cambio: Variant in cambios:
		if not cambio is Dictionary or not _entero(cambio.get("minuto"), reloj, 90) or \
				not _entero(cambio.get("sale"), 1, 65535) or not _entero(cambio.get("entra"), 1, 65535):
			return {}
		var sale := int(cambio.sale)
		var entra := int(cambio.entra)
		if not intervalos.has(sale) or intervalos.has(entra) or gestion.jugador(club_id, entra).is_empty() or \
				partido.cambios.any(func(c: Dictionary) -> bool: return c.sale == sale):
			return {}
		reloj = int(cambio.minuto)
		intervalos[sale] = Vector2i(intervalos[sale].x, reloj)
		intervalos[entra] = Vector2i(reloj, 90)
		partido.cambios.append({"minuto": reloj, "sale": sale, "entra": entra})
	var ultimo := 1
	for gol: Variant in eventos:
		if not gol is Dictionary or not _entero(gol.get("minuto"), ultimo, 90) or not _entero(gol.get("club"), 1, 100000) \
				or not _entero(gol.get("id"), 0, 65535):
			return {}
		var id := int(gol.id)
		var club := int(gol.club)
		if club not in cruce:
			return {}
		ultimo = int(gol.minuto)
		var autor := {"id": 0, "nombre": "En contra", "origen": club}
		if id != 0:
			if club == club_id:
				var intervalo: Vector2i = intervalos.get(id, Vector2i(91, 0))
				if ultimo < intervalo.x or ultimo > intervalo.y:
					return {}
				autor = gestion.jugador(club, id)
			else:
				var opciones: Array = partido.once[club].filter(func(j: Dictionary) -> bool: return int(j.id) == id)
				if opciones.is_empty():
					return {}
				autor = opciones[0]
		if club == cruce[0]:
			partido.gl += 1
		else:
			partido.gv += 1
		partido.goles.append(_gol(ultimo, club, autor))
	return partido


static func _gol(minuto: int, club: int, autor: Dictionary) -> Dictionary:
	return {"minuto": minuto, "club": club, "id": int(autor.id), "jugador": autor.nombre, "origen": int(autor.origen)}


func _ajustes(data: Dictionary) -> void:
	tactica = int(data.tactica)
	titulares = data.titulares.map(func(id: Variant) -> int: return int(id))
	formacion = data.get("formacion", Formaciones.CLUB)
	posiciones_editadas = data.get("posiciones", {}).duplicate(true)


func _config_valida(data: Variant, ids: Array, completa: bool) -> bool:
	if not data is Dictionary or not _entero(data.get("tactica"), 0, TACTICAS.size() - 1):
		return false
	if not formaciones.valida(data.get("formacion", Formaciones.CLUB)) or not _posiciones_validas(data.get("posiciones", {})):
		return false
	var lista: Variant = data.get("titulares")
	if not lista is Array or lista.size() > 11 or (completa and lista.size() != 11):
		return false
	var vistos := {}
	for id: Variant in lista:
		if not _entero(id, 0, 65535) or int(id) not in ids or vistos.has(int(id)):
			return false
		vistos[int(id)] = true
	return true


static func _posiciones_validas(datos: Variant) -> bool:
	if not datos is Dictionary or datos.size() > 11:
		return false
	for clave: Variant in datos:
		if not clave is String or not clave.is_valid_int() or str(int(clave)) != clave or int(clave) not in range(11):
			return false
		if not datos[clave] is Dictionary or datos[clave].size() > 2:
			return false
		for fase: Variant in datos[clave]:
			var arr: Variant = datos[clave][fase]
			if fase not in ["def", "ata"] or not arr is Array or arr.size() != 2:
				return false
			for x: Variant in arr:
				if not (x is int or x is float) or not (x >= 0 and x <= 1):
					return false
	return true


static func _entero(value: Variant, low: int, high: int) -> bool:
	return (value is int or value is float) and value >= low and value <= high and value == floor(value)


static func _calendario(ids: Array) -> Array:
	var rueda := ids.duplicate()
	if rueda.size() % 2:
		rueda.append(0)
	var fechas: Array = []
	for fecha in range(rueda.size() - 1):
		var cruces: Array = []
		@warning_ignore("integer_division")
		for i in range(rueda.size() / 2):
			var a: int = rueda[i]
			var b: int = rueda[rueda.size() - 1 - i]
			if a != 0 and b != 0:
				cruces.append([a, b] if (fecha % 2 == 0 if i == 0 else i % 2 != 0) else [b, a])
		var ultimo: int = rueda.pop_back()
		rueda.insert(1, ultimo)
		fechas.append(cruces)
	return fechas


static func _actualizar_tabla(fila: Dictionary, gf: int, gc: int) -> void:
	fila.pj += 1
	fila.gf += gf
	fila.gc += gc
	if gf > gc:
		fila.pg += 1
		fila.pts += 3
	elif gf == gc:
		fila.pe += 1
		fila.pts += 1
	else:
		fila.pp += 1


func _alineacion(id: int) -> Array:
	var ids := titulares if id == club_id else once_original(id)
	return plantilla(id).filter(func(j: Dictionary) -> bool: return int(j.id) in ids)


func _nivel(jugadores: Array) -> float:
	var total := 0.0
	var arquero := false
	for jugador: Dictionary in jugadores:
		total += 62.0 if jugador.media == null else float(jugador.media)
		arquero = arquero or int(jugador.puesto) == 1
	return total / maxf(float(jugadores.size()), 1.0) - (0.0 if arquero else 8.0)


func _goleador(jugadores: Array, rng: RandomNumberGenerator) -> Dictionary:
	var candidatos := jugadores.filter(func(j: Dictionary) -> bool: return int(j.puesto) in ATACANTES)
	if candidatos.is_empty() or rng.randf() < 0.28:
		candidatos = jugadores.filter(func(j: Dictionary) -> bool: return int(j.puesto) != 1)
	if candidatos.is_empty():
		candidatos = jugadores
	return candidatos[rng.randi_range(0, candidatos.size() - 1)]


func _simular(local: int, visita: int, fecha: int, index: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = semilla * 1024 + fecha * 32 + index
	var plantilla_l := _alineacion(local)
	var plantilla_v := _alineacion(visita)
	var diferencia := (_nivel(plantilla_l) - _nivel(plantilla_v)) / 22.0
	var xg_l := 1.43 * exp(diferencia)
	var xg_v := 1.00 * exp(-diferencia)
	var ataque: float = [1.0, 1.22, 0.78][tactica]
	var riesgo: float = [1.0, 1.14, 0.85][tactica]
	if local == club_id:
		xg_l *= ataque
		xg_v *= riesgo
	elif visita == club_id:
		xg_v *= ataque
		xg_l *= riesgo
	var p_l := clampf(xg_l, 0.22, 4.0) / 90.0
	var p_v := clampf(xg_v, 0.22, 4.0) / 90.0
	var goles: Array = []
	var gl := 0
	var gv := 0
	for minuto in range(1, 91):
		if rng.randf() < p_l:
			gl += 1
			var autor := _goleador(plantilla_l, rng)
			goles.append(_gol(minuto, local, autor))
		if rng.randf() < p_v:
			gv += 1
			var autor := _goleador(plantilla_v, rng)
			goles.append(_gol(minuto, visita, autor))
	return {"local": local, "visitante": visita, "gl": gl, "gv": gv, "goles": goles,
		"once": {local: plantilla_l, visita: plantilla_v}}
