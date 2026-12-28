extends SceneTree

const Liga = preload("res://liga.gd")
const Escena = preload("res://main.tscn")

var fallos := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, detalle: String) -> void:
	if not ok:
		fallos += 1
		printerr(detalle)


func _run() -> void:
	var liga := Liga.new()
	if not liga.cargar_clubes():
		printerr("No se pudo importar la base de clubes.")
		quit(1)
		return
	_temporada(liga)
	_gestion(liga)
	_formacion(liga)
	await _interfaz()
	print("Apertura 98: temporada, caja, formaciones, guardado e integración 3D. Fallos: %d." % fallos)
	quit(1 if fallos else 0)


func _temporada(liga: RefCounted) -> void:
	liga.iniciar(1816, 1998)
	_check(liga.calendario.size() == 19, "Se esperaban 19 jornadas.")
	_check(liga.cruce_propio(0) == [1580, 1816] and liga.cruce_propio(11) == [2025, 1816],
		"El fixture histórico de Boca no coincide en las fechas 1 o 12.")
	var parejas := {}
	var locales := {}
	for fecha: Array in liga.calendario:
		var participantes := {}
		_check(fecha.size() == 10, "Se esperaban 10 partidos por jornada.")
		for cruce: Array in fecha:
			var clave := Vector2i(mini(cruce[0], cruce[1]), maxi(cruce[0], cruce[1]))
			_check(not parejas.has(clave), "Se repitió un cruce.")
			parejas[clave] = true
			participantes[cruce[0]] = true
			participantes[cruce[1]] = true
			locales[cruce[0]] = locales.get(cruce[0], 0) + 1
		_check(participantes.size() == 20, "No todos los clubes jugaron en una jornada.")
	_check(parejas.size() == 190, "Calendario incompleto.")
	for id: int in liga.clubes:
		_check(locales.get(id, 0) in [9, 10], "Localías desequilibradas para el club %d." % id)
	var original: Array = liga.once_original(1816)
	_check(original.size() == 11, "Faltan titulares.")
	if original.size() != 11:
		return
	liga.titulares.pop_back()
	_check(not liga.jugar(), "Se disputó una fecha con diez titulares.")
	liga.titulares = original
	for f in range(19):
		liga.tactica = f % 3
		_check(liga.jugar(), "La jornada %d no se pudo simular." % (f + 1))
		for partido: Dictionary in liga.resultados[f]:
			var cuenta_local := 0
			for evento: Dictionary in partido.goles:
				if evento.club == partido.local:
					cuenta_local += 1
				_check(evento.minuto >= 1 and evento.minuto <= 90, "Minuto de gol inválido.")
			_check(cuenta_local == partido.gl and partido.goles.size() == partido.gl + partido.gv,
				"El marcador no coincide con los goles.")
	_check(not liga.jugar(), "Se disputó una fecha después del final.")
	var goles_favor := 0
	var goles_contra := 0
	var victorias := 0
	var derrotas := 0
	for fila: Dictionary in liga.clasificacion():
		_check(fila.pj == 19 and fila.pg + fila.pe + fila.pp == 19, "Partidos incoherentes en la tabla.")
		_check(fila.pts == 3 * fila.pg + fila.pe, "Puntos incoherentes en la tabla.")
		goles_favor += fila.gf
		goles_contra += fila.gc
		victorias += fila.pg
		derrotas += fila.pp
	_check(goles_favor == goles_contra and victorias == derrotas, "La tabla global no cuadra.")
	var goles_ranking := 0
	var anterior := goles_favor
	for fila: Dictionary in liga.goleadores():
		var total := 0
		for goles: int in fila.fechas:
			total += goles
		_check(total == fila.goles and fila.goles > 0 and fila.goles <= anterior,
			"La clasificación de goleadores no coincide con el historial.")
		goles_ranking += fila.goles
		anterior = fila.goles
	_check(goles_ranking == goles_favor, "El ranking perdió goles del torneo.")
	var copia := Liga.new()
	copia.cargar_clubes()
	var data: Variant = JSON.parse_string(JSON.stringify(liga.snapshot()))
	_check(copia.restaurar(data), "No se pudo restaurar la campaña.")
	_check(copia.resultados == liga.resultados and copia.clasificacion() == liga.clasificacion(),
		"La campaña restaurada no coincide con la original.")
	data.historial[0].titulares[0] = data.historial[0].titulares[1]
	_check(not copia.restaurar(data), "Se cargó una alineación con titulares duplicados.")
	_check(copia.resultados.size() == 19, "La carga inválida modificó el estado actual.")


func _gestion(liga: RefCounted) -> void:
	var bo := 1816
	var ri := 2025
	liga.iniciar(bo, 1998, false)
	liga.jugar()
	var v1: Dictionary = liga.snapshot().duplicate(true)
	v1.version = 1
	v1.erase("historico")
	v1.erase("gestiones")
	v1.historial[0].erase("gestiones")
	var copia := Liga.new()
	copia.cargar_clubes()
	_check(copia.restaurar(JSON.parse_string(JSON.stringify(v1))) and copia.resultados == liga.resultados
		and not copia.calendario_historico, "Falló la migración del guardado de la versión 1.")
	liga.iniciar(bo, 1998)
	var caja_inicial: int = liga.gestion.caja[bo]
	var total_plantillas: int = liga.plantilla(bo).size() + liga.plantilla(ri).size()
	var ingresos_river: int = liga.gestion.caja[ri]
	var jugador: Dictionary = liga.plantilla(ri).back()
	var precio: int = liga.gestion.precio_pedido(jugador)
	var oferta := {"tipo": "comprar", "origen": ri, "jugador": int(jugador.id), "importe": precio - 1000,
		"sueldo": int(jugador.sueldo), "contrato": 2}
	_check(not liga.gestionar(oferta).is_empty() and liga.gestion.caja[bo] == caja_inicial,
		"Una oferta rechazada modificó la caja.")
	oferta.importe = precio
	_check(liga.gestionar(oferta).is_empty(), "Se rechazó una oferta válida.")
	_check(liga.gestion.caja[bo] == caja_inicial - precio and liga.gestion.caja[ri] == ingresos_river + precio,
		"El pago no se debitó y acreditó correctamente.")
	_check(liga.gestion.jugador(ri, int(jugador.id)).is_empty() and liga.gestion.jugador(bo, int(jugador.id)).contrato == 2
		and liga.plantilla(bo).size() + liga.plantilla(ri).size() == total_plantillas,
		"Los planteles no reflejan el traspaso.")
	_check(liga.gestionar({"tipo": "entrada", "precio": 22}).is_empty(), "No se actualizó la entrada.")
	var plantilla: Array = liga.titulares
	plantilla[10] = int(jugador.id)
	_check(not liga.jugar([{"minuto": 3, "club": 9999, "id": 3}]), "Se registró un gol ajeno al partido.")
	_check(liga.jugar([{"minuto": 18, "club": bo, "id": int(jugador.id)}]), "Se rechazó un gol válido del fichaje.")
	var propio: Dictionary = liga.partido_propio(0)
	_check(propio.gv == 1 and propio.gl == 0 and propio.goles[0].jugador == jugador.nombre,
		"El marcador interactivo no es el registrado por la liga.")
	var mercado: Dictionary = liga.gestion.cotizacion_venta(bo, jugador)
	var antes_venta: int = liga.gestion.caja[bo]
	_check(liga.gestionar({"tipo": "vender", "jugador": int(jugador.id)}).is_empty(), "Falló una venta válida.")
	_check(liga.gestion.caja[bo] == antes_venta + mercado.importe and int(jugador.id) not in liga.titulares and liga.titulares.size() == 11,
		"La venta no se pagó o no se sustituyó al titular vendido.")
	var ledger: Array = liga.gestion.movimientos[bo]
	var balance := caja_inicial
	for mov: Dictionary in ledger:
		balance += int(mov.importe)
		_check(balance == mov.saldo, "El saldo del libro mayor no concilia.")
	_check(balance == liga.gestion.caja[bo], "La caja no concilia con sus movimientos.")
	_check(copia.restaurar(JSON.parse_string(JSON.stringify(liga.snapshot()))) and copia.resultados == liga.resultados
		and copia.gestion.caja == liga.gestion.caja and copia.gestion.planteles == liga.gestion.planteles,
		"El guardado no conservó marcador, traspasos o caja.")
	for i in range(14):
		liga.jugar()
	_check(not liga.gestionar(oferta).is_empty(), "El mercado no cerró a tiempo.")


func _formacion(liga: RefCounted) -> void:
	liga.iniciar(1816, 1998)
	_check(liga.formaciones.predefinidas.size() >= 14 and liga.formaciones.clubes.has("1816"),
		"Faltan formaciones de referencia o el dibujo original de Boca.")
	var inicial: Array = liga.dibujo(1816)
	liga.elegir_formacion("3-5-2")
	var elegido: Array = liga.dibujo(1816)
	_check(liga.formacion == "3-5-2" and elegido.size() == 11 and elegido != inicial,
		"La selección no cambió el dibujo táctico.")
	var ids: Array = elegido.map(func(slot: Dictionary) -> int: return int(slot.jugador.id))
	ids.sort()
	var titulares: Array = liga.titulares.duplicate()
	titulares.sort()
	_check(ids == titulares, "Cambiar de esquema alteró la nómina del once.")
	var original: Vector2 = elegido[9].ata
	var destino := Vector2(0.81, 0.22)
	liga.mover_posicion(9, "ata", destino)
	var ficha: Dictionary = liga.ficha_3d()
	var dibujo_en_cancha: Array = ficha.dibujo_local if ficha.local == 1816 else ficha.dibujo_visita
	_check(dibujo_en_cancha[9].ata.is_equal_approx(destino) and dibujo_en_cancha[9].def == elegido[9].def
		and not destino.is_equal_approx(original), "Se perdió el movimiento ofensivo antes de entrar a cancha.")
	var copia := Liga.new()
	copia.cargar_clubes()
	_check(copia.restaurar(JSON.parse_string(JSON.stringify(liga.snapshot()))) and copia.formacion == "3-5-2"
		and copia.dibujo(1816)[9].ata.is_equal_approx(destino), "El guardado no conservó la formación y su ajuste.")


func _boton_en(nodo: Node, texto: String) -> Button:
	if nodo is Button and (nodo.text == texto or nodo.tooltip_text == texto):
		return nodo
	for hijo: Node in nodo.get_children():
		var boton := _boton_en(hijo, texto)
		if boton != null:
			return boton
	return null


func _pulsar(nodo: Node, texto: String) -> bool:
	var boton := _boton_en(nodo, texto)
	if boton == null or boton.disabled:
		_check(false, "Botón ausente o desactivado: " + texto)
		return false
	boton.pressed.emit()
	return true


func _checks_en(nodo: Node) -> Array[CheckBox]:
	var checks: Array[CheckBox] = []
	if nodo is CheckBox:
		checks.append(nodo)
	for hijo: Node in nodo.get_children():
		checks.append_array(_checks_en(hijo))
	return checks


func _interfaz() -> void:
	var app := Escena.instantiate()
	var ruta := "user://test-apertura-%d.json" % OS.get_process_id()
	app.ruta_partida = ruta
	root.add_child(app)
	await process_frame
	if _pulsar(app, "Empezar Apertura"):
		_pulsar(app, "Plantel")
		_pulsar(app, "Restaurar once")
		if _pulsar(app, "Elegir formación"):
			await process_frame
			var selector := app.find_child("SelectorFormacion", true, false) as OptionButton
			_check(selector != null and selector.item_count >= 15, "Falta el selector de formaciones en Plantel.")
			if selector != null:
				for i in range(selector.item_count):
					if selector.get_item_text(i) == "4-3-3":
						selector.select(i)
						selector.item_selected.emit(i)
						break
			_check(app.liga.formacion == "4-3-3", "El selector no aplicó el 4-3-3.")
			_pulsar(app, "Volver")
		if _pulsar(app, "Ver contrario"):
			await process_frame
			var rival := app.find_child("CampoRival", true, false)
			_check(rival != null and rival.rival.size() == 11 and rival.dibujo.size() == 11,
				"No se superpusieron las dos formaciones en Ver contrario.")
			_pulsar(app, "Volver")
		_pulsar(app, "Caja")
		_pulsar(app, "Aplicar")
		_pulsar(app, "Fichajes")
		_pulsar(app, "Vender")
		_pulsar(app, "Posiciones")
		if _modo(app, "Visionado"):
			var campo: Node3D = app.partido_3d
			await process_frame
			_check(campo.jugadores.size() == 22 and campo.camara.is_current() and not campo.interactivo and not campo.anillo.visible,
				"Visionado no abrió el estadio como espectador.")
			var cambio := InputEventKey.new()
			cambio.physical_keycode = KEY_F7
			cambio.pressed = true
			campo._unhandled_key_input(cambio)
			_check(campo.vista == 1, "No se pudo cambiar de cámara en Visionado.")
			if not campo.recorrido.claves.is_empty():
				cambio.physical_keycode = KEY_F10
				campo._unhandled_key_input(cambio)
				_check(campo.camara_cd and campo.camara.projection == Camera3D.PROJECTION_PERSPECTIVE,
					"No se aplicó el recorrido original del CD.")
				campo._unhandled_key_input(cambio)
			var captura := OS.get_environment("PCF6_CAPTURA_3D")
			if not captura.is_empty() and DisplayServer.get_name() != "headless":
				await RenderingServer.frame_post_draw
				_check(root.get_texture().get_image().save_png(captura) == OK, "No se pudo guardar la captura 3D.")
			campo._pausar()
			_pulsar(campo, "Abandonar sin registrar")
			await process_frame
			_check(app.liga.resultados.is_empty(), "Abandonar el estadio hizo avanzar la liga.")
		_modo(app, "Resultado")
		_check(app.liga.resultados.size() == 1 and app.tab == 2, "No se mostraron los resultados.")
		_check(_boton_en(app, "Repetición") == null, "Resultado ofreció una repetición.")
		_pulsar(app, "Volver al calendario")
		_pulsar(app, "Goleadores")
		var checks := _checks_en(app)
		_check(checks.size() == app.liga.goleadores().size(), "Faltan goleadores en pantalla.")
		for i in range(mini(4, checks.size())):
			checks[i].button_pressed = true
		_check(app.comparados.size() == mini(3, checks.size()), "No se respetó el límite de comparación.")
		await process_frame
		_pulsar(app, "Guardar")
		app._portada()
		_pulsar(app, "Cargar partida")
		_check(app.liga.resultados.size() == 1 and app.tab == 0, "No se reanudó la campaña guardada.")
		_modo(app, "Resumen")
		_check(app.liga.resultados.size() == 2, "Resumen no registró la fecha.")
		_pulsar(app, "Volver al calendario")
		if _modo(app, "Highlights") and _pulsar(app, "Repetición"):
			await process_frame
			var replay := app.get_node_or_null("RepeticionPartido") as AcceptDialog
			_check(replay != null and replay.visible, "No se abrió la repetición de Highlights.")
			if replay != null:
				replay.confirmed.emit()
			await process_frame
		_pulsar(app, "Volver al calendario")
		if _modo(app, "Interactivo"):
			await _partido(app)
	app.queue_free()
	await process_frame
	if FileAccess.file_exists(ruta):
		DirAccess.remove_absolute(ruta)


func _modo(app: Node, nombre: String) -> bool:
	return _pulsar(app, "Comenzar partido…") and _pulsar(app, nombre) and _pulsar(app, "Sacar")


func _partido(app: Node) -> void:
	var campo: Node3D = app.partido_3d
	var previas: int = app.liga.resultados.size()
	campo.espera = 0
	for i in range(540):
		campo._physics_process(1.0 / 60.0)
	var equipo: int = campo.equipo_usuario
	var giro: float = campo._sentido(equipo)
	campo._reanudar(equipo, Vector2(giro * 42, 1.4), "", 0.0)
	for j: Dictionary in campo.jugadores:
		if j.equipo != equipo:
			j.pos = Vector2(-25 * giro, 22)
	var golpe := InputEventKey.new()
	golpe.physical_keycode = KEY_X
	golpe.pressed = true
	var cuenta: int = campo.goles.size()
	campo._unhandled_key_input(golpe)
	_check(campo.dueno == campo.activo and campo.inicio_tiro >= 0.0, "El botón no cargó el tiro.")
	golpe.pressed = false
	campo._unhandled_key_input(golpe)
	for i in range(20):
		if campo.goles.size() == cuenta:
			campo._balon_suelto(1.0 / 60.0)
	_check(campo.goles.size() == cuenta + 1, "Un tiro válido no cruzó la línea de gol en el 3D.")
	await process_frame
	campo.espera = 0.0
	campo.tiempo = 89.99
	campo._physics_process(1.0 / 60.0)
	_check(campo.paso_segundo and campo.direccion == -1.0 and campo.pausa, "No apareció el entretiempo.")
	_pulsar(campo, "Confirmar cambio")
	_check(campo.cambios.size() == 1, "No se hizo la sustitución en el entretiempo.")
	_pulsar(campo, "Sacar en el segundo tiempo")
	campo.espera = 0.0
	campo.tiempo = 179.99
	campo._physics_process(1.0 / 60.0)
	_pulsar(campo, "Registrar resultado y volver")
	await process_frame
	_check(app.liga.resultados.size() == previas + 1 and app.liga.partido_propio(previas).goles.size() == cuenta + 1,
		"El botón de fin de partido no incorporó el resultado 3D.")
	var copia := Liga.new()
	copia.cargar_clubes()
	_check(copia.restaurar(JSON.parse_string(JSON.stringify(app.liga.snapshot()))) and copia.resultados == app.liga.resultados,
		"El guardado no pudo reconstruir el partido con sustituciones.")
